# Build PS2-budget NPC kits from free MakeHuman assets (base mesh, morph targets, skins, clothes, shoes, hair, eyes, brows).
# Pipeline: morph (gender/race/muscle/weight/height) -> pose from A-pose to relaxed stand -> fit proxies -> hide covered skin
# -> texture-aware decimation -> downscaled textures -> JSON for the three.js prototype.
import numpy as np, json, sys, os, pymeshlab
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__))
D=os.environ.get('MH_DATA', os.path.join(HERE,'assets','makehuman-data','package','public','data'))
SRC=os.environ.get('MH_TARGET_LIST', os.path.join(HERE,'assets','makehuman-data','package','src','json','targets','target-list.json'))
OUT=os.environ.get('KIT_OUT', os.path.join(HERE,'..','..','prototype','npc'))
os.makedirs(OUT,exist_ok=True)

# ---------- base mesh (19158 verts incl. helpers), body faces with UVs, joint groups
V=[];VT=[];groups={};cur=None
for line in open(os.environ.get('MH_BASE_OBJ', os.path.join(HERE,'assets','base.obj'))):
    if line.startswith('v '): V.append([float(x) for x in line.split()[1:4]])
    elif line.startswith('vt '): VT.append([float(x) for x in line.split()[1:3]])
    elif line.startswith('g '): cur=line.split()[1]; groups.setdefault(cur,[])
    elif line.startswith('f '): groups[cur].append([tuple(int(a)-1 for a in t.split('/')[:2]) for t in line.split()[1:]])
V0=np.array(V,np.float32); VT=np.array(VT,np.float32)
def tris(fs):
    T=[];U=[]
    for f in fs:
        for a,b,c in ([f[0],f[1],f[2]],[f[0],f[2],f[3]]) if len(f)==4 else ([f[0],f[1],f[2]],):
            T.append([a[0],b[0],c[0]]); U.append([VT[a[1]],VT[b[1]],VT[c[1]]])
    return np.array(T),np.array(U)
BODY_T,BODY_UV=tris(groups['body'])
JG={g[6:]:sorted({v for f in fs for v,_ in f}) for g,fs in groups.items() if g.startswith('joint-')}

paths=sorted(json.load(open(SRC))['targets'].keys())
TB=np.memmap(D+'/targets/targets.bin',dtype=np.int16,mode='r').reshape(len(paths),len(V0),3)
def T(name): return TB[paths.index('data/targets/'+name+'.target')].astype(np.float32)*1e-3

def lerp3(x):  # 0..1 -> weights for min/average/max
    return {'min':max(0,1-2*x),'average':1-abs(2*x-1),'max':max(0,2*x-1)}
def morph(spec):
    V=V0.copy()
    for race,w in spec['race'].items(): V+=w*T(f'macrodetails/{race}-male-young')
    mw,ww=lerp3(spec['muscle']),lerp3(spec['weight'])
    for mk,a in mw.items():
        for wk,b in ww.items():
            if a*b>0: V+=a*b*T(f'macrodetails/universal-male-young-{mk}muscle-{wk}weight')
    h=spec['height']
    if h: V+=abs(h)*T('macrodetails/height/male-young-averagemuscle-averageweight-%sheight'%('max' if h>0 else 'min'))
    V+=0.5*T('macrodetails/proportions/male-young-averagemuscle-averageweight-idealproportions')
    return V

def smooth(e0,e1,x): t=np.clip((x-e0)/(e1-e0),0,1); return t*t*(3-2*t)
def rot(axis,ang):
    axis=np.array(axis,float); axis/=np.linalg.norm(axis); K=np.array([[0,-axis[2],axis[1]],[axis[2],0,-axis[0]],[-axis[1],axis[0],0]])
    return np.eye(3)+np.sin(ang)*K+(1-np.cos(ang))*K@K
def rot_between(u,v):
    u=u/np.linalg.norm(u); v=v/np.linalg.norm(v); ax=np.cross(u,v); n=np.linalg.norm(ax)
    return np.eye(3) if n<1e-8 else rot(ax/n, np.arctan2(n, u@v))
def apply(P,w,pivot,R): Q=(P-pivot)@R.T+pivot; return P+(Q-P)*w[:,None]
def pose(V,X=None,fp=False):
    J={k:V[idx].mean(0) for k,idx in JG.items()}
    if X is not None: V=X
    P=V.copy()
    for s in [1,-1]:
        sd='l' if s>0 else 'r'; sh,el,ha=J[f'{sd}-shoulder'],J[f'{sd}-elbow'],J[f'{sd}-hand']
        lat=(V[:,0]-0)*s; y=V[:,1]; hipy=J[f'{sd}-knee'][1]
        along=((V-el)@(ha-el))/np.linalg.norm(ha-el)
        latE=(el[0]*s)-0.9; latS=sh[0]*s
        wfa=smooth(-0.3,0.25,along)*smooth(latE,latE+0.4,lat)*(y>hipy+0.1)
        warm=smooth(latS-0.45,latS+0.25,lat)*np.maximum((y>J['spine-2'][1]).astype(float),smooth(latE,latE+0.3,lat)*(y>hipy+0.1))
        if fp:   # first-person stance: upper arms down and a little forward, forearms bent forward, hands toward the middle
            L=np.linalg.norm(ha-el); tw=wfa*np.clip(along/L,0,1)
            P=apply(P,tw,el,rot(ha-el,s*1.3))           # pronate: palms toward the floor
            pv=sh+np.array([-0.15*s,0,0]); Rz=rot([0,0,1],-s*0.62)
            P=apply(P,warm,pv,Rz); el2=(el-pv)@Rz.T+pv
            P=apply(P,wfa,el2,rot([1,0,0],-1.2)); P=apply(P,wfa,el2,rot([0,1,0],-s*0.4))
            P=apply(P,warm,sh,rot([1,0,0],-0.3))
        else:
            # relaxed stand: upper arm hangs about 9 degrees off vertical, elbow soft and slightly forward,
            # hand resting beside the thigh with the palm turned in
            pv=sh+np.array([-0.06*s,-0.05,0])
            Ru=rot_between(el-sh, np.array([s*0.155,-1.0,0.02]))
            P=apply(P,warm,pv,Ru); el2=(el-pv)@Ru.T+pv; ha2=(ha-pv)@Ru.T+pv
            Rf=rot_between(ha2-el2, np.array([s*0.05,-1.0,0.22]))
            P=apply(P,wfa,el2,Rf)
            L=np.linalg.norm(ha-el); tw=wfa*np.clip(along/L,0,1)
            fa=(ha2-el2)@Rf.T; P=apply(P,tw,el2,rot(fa,-s*0.35))   # small twist so the palm faces the thigh
        hip=J[f'{sd}-upper-leg']; wl=((V[:,0]*s)>0.05)*smooth(hip[1]-0.1,hip[1]-1.1,y)
        P=apply(P,wl,hip,rot([0,0,1],-s*0.1))
    return P, J['ground'][1]

def load_proxy(path):
    d=json.load(open(D+'/proxies/'+path))
    n=len(d['vertices'])//3
    refs=np.array(d['ref_vIdxs']); w=np.array(d['weights'],np.float32); off=np.array(d['offsets'],np.float32)
    uvs=np.array(d['uvs'][0],np.float32).reshape(-1,2); F=d['faces']; i=0; Tr=[];Uv=[]
    while i<len(F):
        t=F[i]; i+=1; q=t&1; nv=4 if q else 3
        vi=F[i:i+nv]; i+=nv
        if t&2: i+=1
        if t&4: i+=1
        ui=None
        if t&8: ui=F[i:i+nv]; i+=nv
        if t&16: i+=1
        if t&32: i+=nv
        if t&64: i+=1
        if t&128: i+=nv
        for a,b,c in ([0,1,2],[0,2,3]) if q else ([0,1,2],):
            Tr.append([vi[a],vi[b],vi[c]]); Uv.append([uvs[ui[a]],uvs[ui[b]],uvs[ui[c]]] if ui else [[0,0]]*3)
    mats=[m.get('mapDiffuse') for m in d['materials']]
    return dict(refs=refs,w=w,off=off,T=np.array(Tr),UV=np.array(Uv,np.float32),dir=os.path.dirname(path),tex=mats)
def fit(px,Vm): return (px['w'][:,:,None]*Vm[px['refs']]).sum(1)+px['off']

def decimate(P,Tr,UV,target):
    if len(Tr)<=target: return P,Tr,UV
    # go through an OBJ with a material so every face carries a texture index (the texture-aware filter needs it)
    import tempfile; td=tempfile.mkdtemp(); Image.new('RGB',(4,4)).save(td+'/t.png')
    open(td+'/m.mtl','w').write('newmtl m\nmap_Kd t.png\n')
    with open(td+'/m.obj','w') as f:
        f.write('mtllib m.mtl\n'); f.writelines('v %f %f %f\n'%tuple(p) for p in P)
        f.writelines('vt %f %f\n'%tuple(u) for u in UV.reshape(-1,2)); f.write('usemtl m\n')
        f.writelines('f %d/%d %d/%d %d/%d\n'%(t[0]+1,3*i+1,t[1]+1,3*i+2,t[2]+1,3*i+3) for i,t in enumerate(Tr))
    ms=pymeshlab.MeshSet(); ms.load_new_mesh(td+'/m.obj'); ms.meshing_remove_unreferenced_vertices()
    ms.meshing_decimation_quadric_edge_collapse_with_texture(targetfacenum=int(target),qualitythr=0.6,preserveboundary=True,boundaryweight=2.0,optimalplacement=True,preservenormal=True,planarquadric=True)
    m=ms.current_mesh(); return m.vertex_matrix().astype(np.float32),m.face_matrix(),m.wedge_tex_coord_matrix().reshape(-1,3,2).astype(np.float32)

def pack(P,Tr,UV):   # unique (vertex, uv) pairs -> indexed arrays for three.js
    key={};pos=[];uv=[];idx=[]
    for f,uf in zip(Tr,UV):
        for v,u in zip(f,uf):
            k=(int(v),round(float(u[0]),4),round(float(u[1]),4))
            if k not in key: key[k]=len(pos); pos.append(P[v]); uv.append(u)
            idx.append(key[k])
    return np.round(np.array(pos),4).flatten().tolist(),np.round(np.array(uv),4).flatten().tolist(),idx

def tex(src,dst,size,alpha=False):
    im=Image.open(src); im=im.convert('RGBA' if alpha else 'RGB'); im.thumbnail((size,size),Image.LANCZOS); im.save(dst)

def build(cid,spec):
    od=f'{OUT}/{cid}'; os.makedirs(od,exist_ok=True)
    Vm=morph(spec); Pd,gy=pose(Vm)
    skinX=lambda X: pose(Vm,X)[0]   # clothes are fitted in A-pose, then posed with the same weights as the body
    toM=lambda Q: (Q-np.array([0,gy,0],np.float32))*0.1
    P=toM(Pd)
    pieces=[]
    # clothes first, so covered skin can be removed
    cloth=[]
    for path,budget,size,alpha in spec['wear']:
        px=load_proxy(path); C=toM(skinX(fit(px,Vm))); cloth.append((px,C,budget,size,alpha))
    # hide body faces under clothing: a body vertex sits behind the nearest garment surface
    from scipy.spatial import cKDTree
    hide=np.zeros(len(P),bool)
    for px,C,_,_,_ in cloth:
        if 'hair' in px['dir'] or 'eye' in px['dir']: continue
        n=np.zeros_like(C); a,b,c=C[px['T'][:,0]],C[px['T'][:,1]],C[px['T'][:,2]]; fn=np.cross(b-a,c-a)
        for k in range(3): np.add.at(n,px['T'][:,k],fn)
        n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
        d,j=cKDTree(C).query(P,k=1); behind=((P-C[j])*n[j]).sum(1)<0.004
        hide|=(d<0.05)&behind
    bt=BODY_T[~hide[BODY_T].all(1)]; bu=BODY_UV[~hide[BODY_T].all(1)]
    bp,btr,buv=decimate(P,bt,bu,spec.get('bodyTris',1600))
    skin=f"{D}/skins/{spec['skin']}"; sj=json.load(open(skin)); tex(os.path.dirname(skin)+'/'+sj['mapDiffuse'],f'{od}/skin.jpg',512)
    pieces.append(dict(name='body',tex='skin.jpg',alpha=False,**dict(zip(['pos','uv','idx'],pack(bp,btr,buv)))))
    for px,C,budget,size,alpha in cloth:
        cp,ct,cu=decimate(C,px['T'],px['UV'],budget)
        nm=os.path.basename(px['dir']); t=[x for x in px['tex'] if x]; tname=f'{nm}.png'
        texsrc=D+'/proxies/'+px['dir']+'/'+(spec.get('eyetex') if 'eyes' in px['dir'] else t[0])
        tex(texsrc,f'{od}/{tname}',size,alpha)
        pieces.append(dict(name=nm,tex=tname,alpha=alpha,**dict(zip(['pos','uv','idx'],pack(cp,ct,cu)))))
    json.dump(dict(id=cid,pieces=pieces),open(f'{od}/kit.json','w'))
    print(cid,'tris',{p['name']:len(p['idx'])//3 for p in pieces},'hidden verts',int(hide.sum()))

KITS={
 'jacket':dict(race={'caucasian':0.4,'african':0.4,'asian':0.2},muscle=0.55,weight=0.55,height=0.2,skin='young_caucasian_male/young_caucasian_male.json',
   wear=[('clothes/male_casualsuit05/male_casualsuit05.json',2600,256,False),('clothes/shoes03/shoes03.json',500,128,False),('hair/short02/short02.json',700,256,True),
         ('eyebrows/eyebrow001/eyebrow001.json',200,128,True),('eyes/Low-Poly/Low-Poly.json',200,64,False)],eyetex='textures/brown_eye.png'),
 'flannel':dict(race={'african':1.0},muscle=0.6,weight=0.45,height=0.4,skin='young_african_male/young_african_male.json',
   wear=[('clothes/male_casualsuit03/male_casualsuit03.json',2600,256,False),('clothes/shoes05/shoes05.json',500,128,False),('hair/short04/short04.json',700,256,True),
         ('eyebrows/eyebrow001/eyebrow001.json',200,128,True),('eyes/Low-Poly/Low-Poly.json',200,64,False)],eyetex='textures/brown_eye.png'),
 'work':dict(race={'caucasian':1.0},muscle=0.5,weight=0.8,height=-0.2,skin='middleage_caucasian_male/middleage_caucasian_male.json',
   wear=[('clothes/male_worksuit01/male_worksuit01.json',2600,256,False),('clothes/shoes01/shoes01.json',500,128,False),('hair/short01/short01.json',700,256,True),
         ('eyebrows/eyebrow001/eyebrow001.json',200,128,True),('eyes/Low-Poly/Low-Poly.json',200,64,False)],eyetex='textures/brown_eye.png'),
}
if __name__=='__main__':
    for k in (sys.argv[1:] or KITS): build(k,KITS[k])
