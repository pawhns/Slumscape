const http=require('http'),fs=require('fs'),path=require('path');const {chromium}=require('playwright');
const root=__dirname;const types={'.html':'text/html','.js':'text/javascript','.json':'application/json','.png':'image/png','.jpg':'image/jpeg'};
const server=http.createServer((q,r)=>{const p=path.join(root,decodeURIComponent(q.url.split('?')[0]));fs.readFile(p,(e,d)=>{if(e){r.writeHead(404);r.end();return;}r.writeHead(200,{'Content-Type':types[path.extname(p)]||'application/octet-stream'});r.end(d);});}).listen(8771);
const M={paper:'#d6cbb2',key:'#161a2c',spot:'#8f3424',fluoro:'#ff2f8e'};
const N={...M,night:true,paper:'#0b0a0d',key:'#b9b2a4',spot:'#d9782a'};
const set=process.argv[2]||'stills';
let shots=[
 ['01_day',{...M}], ['07_portrait',{...M,portrait:true}], ['08_portrait_night',{...N,portrait:true}], ['02_dusk',{...M,dusk:true,paper:'#d9c4a2',key:'#1c1828'}], ['03_night',{...N}],
 ['04_turn_back',{...M,turn:true,yaw:Math.PI}], ['05_closet',{closet:true,night:true,paper:'#0b0a0d',key:'#b6aec0',spot:'#6a4fd8',fluoro:'#ff3fd0'}],
 ['06_raw',{raw:true}],
];
if(set==='wardrobe'){ const L=[['o1_choke','o2_sleezy','o3_puffer','o4_quitter'],['o5_nero','o6_stripes','o7_noclue','o8_jacket'],['o9_flannel','o10_dockers','o11_wind','o12_leather'],['o13_velour','o14_bomber','o15_block','o16_enrun'],['o17_musk','o18_sudz','o19_greenflannel','o20_tuxwork']];
  shots=[]; L.forEach((l,i)=>{ shots.push([`w${i+1}_raw`,{lineup:l,raw:true}]); shots.push([`w${i+1}_print`,{...M,lineup:l}]); });
  for(const f of ['fp_sleezy','fp_puffer','fp_nero','fp_jacket','fp_flannel','fp_leather']){ shots.push([f+'_print',{...M,fp:f}]); shots.push([f+'_raw',{fp:f,raw:true}]); }
  shots.push(['gap_close',{lineup:['o2_sleezy','o3_puffer'],raw:true,gap:true}]); }
if(set==='faces'){ shots=[['faces_raw',{lineup:['o1_choke','o2_sleezy','o3_puffer','o4_quitter'],raw:true,faces:true}],['faces_print',{proc:true,paper:'#f2ece0',fluoro:'#ff2f8e',lineup:['o1_choke','o2_sleezy','o3_puffer','o4_quitter'],faces:true}],['faces2_raw',{lineup:['o5_nero','o6_stripes','o7_noclue','o8_jacket'],raw:true,faces:true}]]; }
if(set==='proc'){ const P={proc:true,paper:'#f2ece0',fluoro:'#ff2f8e'}; const PN={proc:true,paper:'#b8ab92',fluoro:'#ff2f8e',night:true};
  shots=[['p_day',{...P}],['p_portrait',{...P,portrait:true}],['p_close',{...P,portrait:true,close:true}],['p_night',{...PN}],['p_lineup',{...P,lineup:['o9_flannel','o10_dockers','o11_wind','o12_leather']}],['p_fp',{...P,fp:'fp_flannel'}],['p_dusk',{...P,dusk:true}]]; }
if(set==='facecu'){ const P={proc:true,paper:'#f2ece0',fluoro:'#ff2f8e'}; const L=['o5_nero','o8_jacket','o6_stripes','o12_leather']; shots=[];
  L.forEach((id,i)=>{ shots.push([`fc${i}_raw`,{lineup:L,face:i,raw:true}]); shots.push([`fc${i}_proc`,{...P,lineup:L,face:i}]); }); }
if(set==='facecub'){ const L=['o5_nero_b','o8_jacket_b','o6_stripes_b','o12_leather_b']; shots=[]; L.forEach((id,i)=>shots.push([`fcb${i}_raw`,{lineup:L,face:i,raw:true}])); }
if(set==='compare'){ const D={proc:true,paper:'#f2ece0',fluoro:'#ff2f8e'}, N={proc:true,paper:'#b8ab92',fluoro:'#ff2f8e',night:true};
  const V=[['street',{}],['portrait',{portrait:true}],['close',{portrait:true,close:true}],['lineup',{lineup:['o9_flannel','o10_dockers','o11_wind','o12_leather']}],['fp',{fp:'fp_flannel'}]];
  shots=[]; for(const [n,v] of V){ shots.push([`c_${n}_ps2`,{...D,...v,ps2:true}]); shots.push([`c_${n}_ink`,{...D,...v}]); }
  shots.push(['c_night_ps2',{...N,ps2:true}]); shots.push(['c_night_ink',{...N}]); }
if(set==='hybrid'){ const D={proc:true,hybrid:true,paper:'#f2ece0',fluoro:'#ff2f8e'}, N={proc:true,hybrid:true,paper:'#f2ece0',fluoro:'#ff2f8e',night:true};
  const V=[['street',{}],['portrait',{portrait:true}],['close',{portrait:true,close:true}],['lineup',{lineup:['o9_flannel','o10_dockers','o11_wind','o12_leather']}],['fp',{fp:'fp_flannel'}]];
  shots=V.map(([n,v])=>[`c_${n}_hyb`,{...D,...v}]); shots.push(['c_night_hyb',{...N}]); }
if(set==='grit'){ const D={proc:true,hybrid:true,grade:true,grit:1.0,paper:'#f2ece0',fluoro:'#ff2f8e'};
  const V=[['street',{}],['portrait',{portrait:true}],['close',{portrait:true,close:true}],['lineup',{lineup:['o9_flannel','o10_dockers','o11_wind','o12_leather']}],['fp',{fp:'fp_flannel'}],['night',{night:true}],['nportrait',{night:true,portrait:true}],['nclose',{night:true,portrait:true,close:true}]];
  shots=V.map(([n,v])=>[`g_${n}`,{...D,...v}]); }
if(set==='arms'){ const D={proc:true,hybrid:true,grade:true,grit:1.0,paper:'#f2ece0',fluoro:'#ff2f8e'}; shots=[['g_lineup',{...D,lineup:['o9_flannel','o10_dockers','o11_wind','o12_leather']}]]; }
if(set==='bodies'){ const D={proc:true,hybrid:true,grade:true,grit:1.0,paper:'#f2ece0',fluoro:'#ff2f8e'}; shots=[['bodies_fat',{...D,lineup:['fat1','fat2','fat3','fat4','fat5']}],['bodies_fit',{...D,lineup:['fat1','fit2','fit3','fit4','fit5']}],['bodies_both',{...D,lineup:['fat1','fat5','fit5','fat4fit4']}]]; }
if(set==='facefinal'){ const D={proc:true,hybrid:true,grade:true,grit:1.0,paper:'#f2ece0',fluoro:'#ff2f8e'}; const L=['o5_nero','o8_jacket','o6_stripes','o12_leather']; shots=[];
  L.forEach((id,i)=>{ shots.push([`ff${i}`,{...D,lineup:L,face:i}]); shots.push([`ffn${i}`,{...D,night:true,lineup:L,face:i}]); }); }
if(set==='belly'){ shots=[['belly_raw',{lineup:['fat5','fit5'],face:0,raw:true,belly:true}],['belly_raw2',{lineup:['fat5','fit5'],face:1,raw:true,belly:true}]]; }
if(set==='portraits'){ shots=[['07_portrait',{...M,portrait:true}],['09_portrait_raw',{portrait:true,raw:true}],['08_portrait_night',{...N,portrait:true}],['01_day',{...M}],['10_close',{...M,portrait:true,close:true}],['11_close_raw',{portrait:true,close:true,raw:true}]]; }
if(set==='turn'){ shots=[]; const n=150; for(let i=0;i<n;i++){ const t=i/(n-1); const e=t<0.5?2*t*t:1-Math.pow(-2*t+2,2)/2; const y=e*Math.PI*2;
  shots.push([`turn_day/f_${String(i).padStart(3,'0')}`,{...M,turn:true,yaw:y}]); } }
if(set==='turnnight'){ shots=[]; const n=150; for(let i=0;i<n;i++){ const t=i/(n-1); const e=t<0.5?2*t*t:1-Math.pow(-2*t+2,2)/2; const y=e*Math.PI*2;
  shots.push([`turn_night/f_${String(i).padStart(3,'0')}`,{...N,turn:true,yaw:y}]); } }
(async()=>{const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage({viewport:{width:1600,height:900}});p.on('pageerror',e=>console.log('pageerror',e.message));
p.on('console',m=>{const t=m.text(); if(!t.includes('GPU stall')) console.log('console',t.slice(0,400));});
await p.goto('http://localhost:8771/index.html'+(set==='hybrid'?'?bake=1':(set==='grit'||set==='arms'||set==='bodies'||set==='facefinal')?'?bake=ps2':''));await p.waitForFunction(()=>window.ready===true,null,{timeout:60000});
for(const d of ['renders','renders/turn_day','renders/turn_night']) fs.mkdirSync(path.join(root,d),{recursive:true});
for(const [n,c] of shots){const t=Date.now();await p.evaluate(c=>window.renderShot(c),c);await p.locator('canvas').screenshot({path:path.join(root,'renders',n+'.png')});console.log('shot',n,Date.now()-t,'ms');}
await b.close();server.close();})();
