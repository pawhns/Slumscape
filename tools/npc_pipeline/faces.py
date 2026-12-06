# Face refinement for PS2 "face scan" heads:
#  - random face-shape morphs per character (nose, mouth, chin, cheeks, eyes, brow, ears, jaw)
#  - the head gets its own texture: the head island of the skin atlas, cropped and enlarged 2x,
#    then painted with baked key light, socket shadow, lip tint, cheek colour, pores and stubble,
#    all placed from the 3D face (so it fits every morph)
import numpy as np, json
from PIL import Image, ImageDraw, ImageFilter

FACE_CATS=('nose','mouth','chin','cheek','eyes','head','forehead','eyebrows','ears','neck')
def face_targets(paths, seed, n=16):
    rng=np.random.default_rng(seed)
    cands=[p for p in paths if p.split('/')[2] in FACE_CATS and 'expression' not in p]
    pick=rng.choice(len(cands),n,replace=False)
    return [(cands[i].replace('data/targets/','').replace('.target',''), float(rng.uniform(0.15,0.85))) for i in pick]

ISLAND=(0.625,0.17,0.995,0.84)   # u0,v0,u1,v1 of the head island in the MakeHuman skin atlas
def split_head(BODY_T, BODY_UV, V, J):
    cy=V[BODY_T][:,:,1].mean(1); u=BODY_UV[:,:,0]; v=BODY_UV[:,:,1]
    inside=(u.min(1)>ISLAND[0])&(u.max(1)<ISLAND[2])&(v.min(1)>ISLAND[1])&(v.max(1)<ISLAND[3])
    return inside&(cy>J['neck'][1]-0.6)

def vertex_normals(V,T):
    n=np.zeros_like(V); a,b,c=V[T[:,0]],V[T[:,1]],V[T[:,2]]; fn=np.cross(b-a,c-a)
    for k in range(3): np.add.at(n,T[:,k],fn)
    return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-9)

def paint_head(skin_path, Vm, T, UV, J, look, W=256, H=512, seed=0):
    """T,UV: head faces and their atlas UVs. Returns (PIL texture, remapped UVs)."""
    u0,v0,u1,v1=ISLAND
    sk=Image.open(skin_path).convert('RGB'); S=sk.size[0]
    crop=sk.crop((int(u0*S),int((1-v1)*S),int(u1*S),int((1-v0)*S))).resize((W,H),Image.BICUBIC)
    UVn=np.stack([(UV[...,0]-u0)/(u1-u0),(UV[...,1]-v0)/(v1-v0)],-1)
    # face frame from joints
    eL,eR,mo,jw=J['l-eye'],J['r-eye'],J['mouth'],J['jaw']; ec=(eL+eR)/2
    N=vertex_normals(Vm,T)
    P=Vm-ec; ey=0.0; my=mo[1]-ec[1]; jy=jw[1]-ec[1]; fz=eL[2]-ec[2]
    x,y,z=P[:,0],P[:,1],P[:,2]; front=np.clip((N[:,2]+0.25)/0.6,0,1)
    sm=lambda e0,e1,t: np.clip((t-e0)/(e1-e0),0,1)**2*(3-2*np.clip((t-e0)/(e1-e0),0,1))
    L=np.array([-0.45,0.55,0.70]); L/=np.linalg.norm(L)
    light=0.62+0.55*np.clip(N@L,0,1) - 0.18*np.clip(-N[:,1],0,1)              # baked key light, under-plane shadow
    lips=np.exp(-((x/0.30)**2+((y-my)/0.11)**2))*front
    sock=np.maximum(np.exp(-(((x-(eL[0]-ec[0]))/0.28)**2+((y+0.05)/0.2)**2)), np.exp(-(((x-(eR[0]-ec[0]))/0.28)**2+((y+0.05)/0.2)**2)))*front
    cheek=(np.exp(-(((np.abs(x)-0.45)/0.25)**2+((y+0.42)/0.25)**2)) + 0.6*np.exp(-((x/0.15)**2+((y+0.3)/0.15)**2)))*front
    beard=sm(my+0.22,my+0.08,y)*sm(jy-0.75,jy-0.3,y)*(1-sm(0.75,1.0,np.abs(x)))
    beard=np.maximum(beard, sm(-0.15,-0.35,y)*sm(-1.05,-0.8,y)*sm(0.55,0.7,np.abs(x))*(z>-0.9))   # sideburns
    beard*= 1-0.85*np.exp(-((x/0.27)**2+((y-my)/0.075)**2))                                     # not on the lips
    # rasterise per-vertex fields into the head texture
    def field(vals,blur=2.5):
        im=Image.new('F',(W,H),0); d=ImageDraw.Draw(im)
        for f,uv in zip(T,UVn):
            d.polygon([(a*W,(1-b)*H) for a,b in uv], fill=float(vals[f].mean()))
        from scipy.ndimage import gaussian_filter
        return gaussian_filter(np.asarray(im,dtype=np.float32),blur)
    cov=Image.new('L',(W,H),0); dc=ImageDraw.Draw(cov)
    for uv in UVn: dc.polygon([(a*W,(1-b)*H) for a,b in uv],fill=255)
    A=np.asarray(crop).astype(float)
    rng=np.random.default_rng(seed)
    Lf=field(light,3); A*=Lf[...,None]
    A*=(1-0.14*field(sock))[...,None]          # gentle socket shade: heavier reads as bruised
    lf=field(lips); A=A*(1-lf[...,None]*0.35)+lf[...,None]*0.35*np.array(look['lip'])
    cf=field(cheek,4); A[...,0]*=1+0.10*cf; A[...,1]*=1-0.03*cf
    pores=np.asarray(Image.fromarray((rng.normal(128,40,(H,W))).clip(0,255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7))).astype(float)
    A*=(1+(pores[...,None]-128)/128*0.06)
    if look.get('stubble',0)>0:
        bf=field(beard,2)*look['stubble']
        dots=(rng.random((H,W))<0.55).astype(float)*rng.uniform(0.5,1,(H,W))
        dots=np.asarray(Image.fromarray((dots*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.5))).astype(float)/255
        a=np.clip(bf*(0.35+0.65*dots),0,1)*look.get('beardDensity',0.55)
        A=A*(1-a[...,None])+a[...,None]*np.array(look['hair'])
    A=np.clip(A,0,255).astype(np.uint8); img=Image.fromarray(A)
    # bleed colour past the island edges so filtering never pulls in the atlas background
    bg=img.filter(ImageFilter.GaussianBlur(6)); img=Image.composite(img,bg,cov.filter(ImageFilter.MaxFilter(5)))
    return img, UVn.astype(np.float32)
