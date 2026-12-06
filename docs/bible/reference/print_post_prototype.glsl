// Print Run v3 prototype: two full-screen passes (three.js / WebGL GLSL) as JS ShaderMaterial definitions.
// PASS 1 (plates) fits each pixel to the district inks and finds linework.
// PASS 2 (print) prints flat tints per tone step, with stabilized anti-aliased dots only in the transition bands.
// Reference for porting to Godot (see 10_art_direction.md).

const common = `
float hash(vec2 p){ p = fract(p*vec2(123.34, 456.21)); p += dot(p, p+45.32); return fract(p.x*p.y); }
float vnoise(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
  return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x), f.y); }
float fbm(vec2 p){ float a=0.5, s=0.; for(int i=0;i<4;i++){ s+=a*vnoise(p); p*=2.03; a*=0.5; } return s; }
`;

// PASS 1: plates. Fit each pixel to the district inks (two-ink separation), plus fluoro and linework.
const plates = new THREE.ShaderMaterial({
  uniforms:{ tColor:{value:rtColor.texture}, tDepth:{value:rtColor.depthTexture}, tNormal:{value:rtNormal.texture}, tFluoro:{value:rtFluoro.texture},
    res:{value:new THREE.Vector2(W,H)}, paper:{value:new THREE.Color()}, keyInk:{value:new THREE.Color()}, spotInk:{value:new THREE.Color()},
    blackStock:{value:0}, near:{value:0.1}, far:{value:300}, lineScale:{value:1} },
  vertexShader: fsVert,
  fragmentShader: `precision highp float; varying vec2 vUv;
  uniform sampler2D tColor, tDepth, tNormal, tFluoro; uniform vec2 res; uniform vec3 paper, keyInk, spotInk;
  uniform float blackStock, near, far, lineScale;
  ${common}
  float lin(float d){ float z=d*2.-1.; return (2.*near*far)/(far+near-z*(far-near)); }
  vec3 printed(float k, float s){
    if(blackStock < 0.5) return paper * mix(vec3(1.), spotInk, s) * mix(vec3(1.), keyInk, k);   // subtractive overprint
    return 1. - (1.-paper) * (1. - keyInk*k) * (1. - spotInk*s);                                   // light inks on black stock
  }
  vec2 separate(vec3 target){
    // coarse search then refine: find the coverages of the two inks whose overprint best matches the target
    vec2 best = vec2(0.); float be = 1e9;
    for(int i=0;i<=8;i++) for(int j=0;j<=8;j++){
      vec2 c = vec2(float(i),float(j))/8.; vec3 d = printed(c.x,c.y)-target;
      float e = dot(d*d, vec3(0.30,0.59,0.11)) + 0.35*dot(d,d);
      if(e<be){ be=e; best=c; } }
    vec2 b0 = best;
    for(int i=-3;i<=3;i++) for(int j=-3;j<=3;j++){
      vec2 c = clamp(b0 + vec2(float(i),float(j))/48., 0., 1.); vec3 d = printed(c.x,c.y)-target;
      float e = dot(d*d, vec3(0.30,0.59,0.11)) + 0.35*dot(d,d);
      if(e<be){ be=e; best=c; } }
    return best;
  }
  void main(){
    vec3 col = pow(max(texture2D(tColor, vUv).rgb, 0.), vec3(1./2.2));
    vec2 ks = separate(col);
    float fl = texture2D(tFluoro, vUv).r;
    // linework: depth (relative) + normal discontinuities, thickness constant on a 1080p scale
    vec2 px = lineScale / res;
    float dc = lin(texture2D(tDepth, vUv).r);
    float e = 0.;
    vec3 nc = texture2D(tNormal, vUv).rgb*2.-1.;
    for(int i=0;i<4;i++){
      vec2 o = (i==0)?vec2(px.x,0.):(i==1)?vec2(-px.x,0.):(i==2)?vec2(0.,px.y):vec2(0.,-px.y);
      float dd = lin(texture2D(tDepth, vUv+o).r);
      e = max(e, smoothstep(0.035, 0.09, abs(dd-dc)/dc));
      vec3 nn = texture2D(tNormal, vUv+o).rgb*2.-1.;
      e = max(e, smoothstep(0.25, 0.6, 1.-dot(nc,nn)) * 0.8);
    }
    e *= 1. - smoothstep(18., 45., dc);
    gl_FragColor = vec4(ks.x, ks.y, fl, e);
  }`, depthTest:false, depthWrite:false });

// PASS 2: print. Rotated dot screens anchored to the view sphere, cell-centre sampling, merging dots, AA, misregistration, paper.
const print = new THREE.ShaderMaterial({
  uniforms:{ tPlates:{value:rtPlates.texture}, res:{value:new THREE.Vector2(W,H)},
    paper:{value:new THREE.Color()}, keyInk:{value:new THREE.Color()}, spotInk:{value:new THREE.Color()}, fluoroInk:{value:new THREE.Color()},
    blackStock:{value:0}, misreg:{value:1.}, density:{value:180.}, invProj:{value:new THREE.Matrix4()}, proj:{value:new THREE.Matrix4()},
    camAng:{value:new THREE.Vector2()}, pxPerRad:{value:1}, cellPx:{value:6}, stable:{value:1}, mode:{value:0}, steps:{value:3}, band:{value:0.3}, grain:{value:0.5} },
  vertexShader: fsVert,
  fragmentShader: `precision highp float; varying vec2 vUv;
  uniform sampler2D tPlates; uniform vec2 res; uniform vec3 paper, keyInk, spotInk, fluoroInk;
  uniform float blackStock, misreg, density, stable, steps, band, grain; uniform int mode;
  uniform vec2 camAng; uniform float pxPerRad, cellPx;
  ${common}
  // screen uv -> grid coords on the view sphere (yaw, pitch) so the screen stays pinned to the world while the camera turns
  // Flat screen grid shifted by the camera's yaw and pitch: dots stay pinned to the world while the camera turns
  // (the Obra Dinn goal) without the curvature a full sphere mapping causes at wide field of view.
  vec2 toGrid(vec2 uv){ vec2 sp = (uv-0.5)*res; if(stable > 0.5) sp += camAng*pxPerRad; return sp / cellPx; }
  vec2 fromGrid(vec2 g){ vec2 sp = g*cellPx; if(stable > 0.5) sp -= camAng*pxPerRad; return sp/res + 0.5; }
  mat2 rot(float a){ float s=sin(a), c=cos(a); return mat2(c,-s,s,c); }
  float smin(float a, float b, float k){ float h = clamp(0.5+0.5*(b-a)/k, 0., 1.); return mix(b,a,h) - k*h*(1.-h); }
  // one ink plate: returns ink amount 0..1 at this pixel
  float dots(vec2 uv, int ch, float ang, float gain){
    vec2 g = rot(ang) * toGrid(uv);
    vec2 cell = floor(g);
    float field = 10.;
    for(int i=-1;i<=1;i++) for(int j=-1;j<=1;j++){
      vec2 id = cell + vec2(float(i),float(j));
      vec2 ctr = id + 0.5 + (vec2(hash(id), hash(id+17.3))-0.5)*0.10;          // slight press jitter
      vec2 suv = fromGrid(rot(-ang) * ctr);
      vec4 p = texture2D(tPlates, clamp(suv, 0.001, 0.999));
      float cov = (ch==0)?p.x:(ch==1)?p.y:p.z;
      cov = clamp(cov + gain*cov*(1.-cov), 0., 1.);                             // dot gain curve
      float q = cov * steps; float tq = fract(q);                                // only the transition band between flat tints gets dots
      cov = clamp((tq - (1. - band)) / band, 0., 1.);
      float rad = sqrt(cov) * 0.60;
      if(cov < 0.12){ rad = (hash(id+3.1) < cov/0.12) ? 0.22 : 0.; }            // stochastic: tiny dots drop out
      float rough = (fbm(g*2.7 + float(ch)*11.) - 0.5) * 0.16;                  // ragged ink edges
      float d = length(g - ctr) + rough - rad;
      field = smin(field, d, 0.12);                                             // neighbouring dots merge like wet ink
    }
    float w = fwidth(field) * 0.9 + 1e-4;
    return 1. - smoothstep(-w, w, field);
  }
  // flat tint per tone step + dots in the narrow band between steps (screenprint poster look)
  float plate(vec2 uv, int ch, float ang, float gain){
    vec4 p = texture2D(tPlates, uv);
    float cov = (ch==0)?p.x:(ch==1)?p.y:p.z;
    cov = clamp(cov + gain*cov*(1.-cov), 0., 1.);
    float q = cov * steps;
    float lo = floor(q);
    float t = fract(q);
    float soft = fwidth(q) * 1.5 + 1e-4;
    float d = dots(uv, ch, ang, gain);
    float inBand = smoothstep(1. - band - soft, 1. - band + soft, t);
    return clamp((lo + d * inBand) / steps, 0., 1.);
  }
  void main(){
    vec2 uv = vUv;
    vec4 base = texture2D(tPlates, uv);
    if(mode == 1){ gl_FragColor = vec4(base.rgb, 1.); return; }
    vec2 vpx = 1. / res * (res.y/900.);
    vec2 offS = vec2(1.6, -1.0) * misreg * vpx * 1.4;
    vec2 offF = vec2(-1.2, 1.5) * misreg * vpx * 1.4;
    float k = plate(uv, 0, 0.785, 0.10);
    float s = plate(uv + offS, 1, 0.262, 0.12);
    float f = plate(uv + offF, 2, 1.309, 0.35);
    float line = texture2D(tPlates, uv + vec2(fbm(uv*res/9.)-0.5)*vpx*0.6).a;
    line *= 0.75 + 0.25*step(0.25, fbm(uv*res/30.));                            // only slight photocopy breakup
    // riso-style uneven ink laydown and paper fibre
    float inkDen = 1. - grain*0.12*fbm(uv*res/320.);
    float starve = 1.;
    vec2 fp = uv*res;
    float fibre = fbm(vec2(fp.x/1.4, fp.y/7.)) * 0.55 + fbm(fp/3.) * 0.45;
    vec3 col;
    if(blackStock < 0.5){
      vec3 pap = paper * (1. - grain*0.06*fibre) * (0.98 + 0.02*fbm(uv*res/400.));
      col = pap;
      col *= mix(vec3(1.), spotInk, s * inkDen * 0.92);
      col *= mix(vec3(1.), keyInk, k * inkDen * starve * 0.95);
      col = mix(col, fluoroInk * mix(vec3(1.), spotInk, s*0.25), f * 0.96);
      col *= mix(vec3(1.), keyInk, line * 0.9);
    } else {
      vec3 pap = paper + vec3(0.02)*fibre;
      col = 1. - (1.-pap) * (1. - keyInk * k * inkDen * starve) * (1. - spotInk * s * inkDen);
      col = mix(col, fluoroInk, f * 0.97);
    }
    gl_FragColor = vec4(col, 1.);
  }`, depthTest:false, depthWrite:false });

