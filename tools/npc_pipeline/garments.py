# Garments generated from the MakeHuman body itself: a region of the A-pose body pushed out along its normals,
# smoothed so anatomy doesn't show, given its own UVs and a painted fabric texture. Because every garment vertex
# is "body vertex + offset", garments follow any morph and pose exactly like the body does.
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
FONT='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'; FONTC='/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf'

def smooth(e0,e1,x): t=np.clip((x-e0)/((e1-e0) if e1!=e0 else 1e-6),0,1); return t*t*(3-2*t)

def body_frame(V, BODY_T, J):
    """per-vertex measures on the A-pose body (decimetre units)"""
    n=np.zeros_like(V); a,b,c=V[BODY_T[:,0]],V[BODY_T[:,1]],V[BODY_T[:,2]]; fn=np.cross(b-a,c-a)
    for k in range(3): np.add.at(n,BODY_T[:,k],fn)
    n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
    R=dict(n=n, y=V[:,1])
    arm=np.zeros(len(V)); tarm=np.zeros(len(V)); armang=np.zeros(len(V)); side=np.sign(V[:,0])
    for s in [1,-1]:
        sd='l' if s>0 else 'r'; sh,el,ha=J[f'{sd}-shoulder'],J[f'{sd}-elbow'],J[f'{sd}-hand']
        lat=V[:,0]*s; latS=sh[0]*s; latE=el[0]*s-0.9; kn=J[f'{sd}-knee'][1]
        w=smooth(latS-0.45,latS+0.25,lat)*np.maximum((V[:,1]>J['spine-2'][1]).astype(float),smooth(latE,latE+0.3,lat)*(V[:,1]>kn+0.1))
        m=(w>0.5)&(lat>0)
        L1=np.linalg.norm(el-sh); L2=np.linalg.norm(ha-el)
        t1=((V-sh)@(el-sh))/L1**2; t2=((V-el)@(ha-el))/L2**2
        t=np.where(t1<1, t1*L1/(L1+L2), (L1+np.clip(t2,0,None)*L2)/(L1+L2))
        ax=(ha-sh)/np.linalg.norm(ha-sh); up=np.array([0,0,1.]); up=up-ax*(up@ax); up/=np.linalg.norm(up); rt=np.cross(ax,up)
        r=V-sh; ang=np.arctan2(r@up, r@rt*s)
        arm[m]=s; tarm[m]=t[m]; armang[m]=ang[m]
    R.update(arm=arm, tarm=tarm, armang=armang, side=side)
    # leg parameter: 0 at hip, 1 at ankle
    hipY=(J['l-upper-leg'][1]+J['r-upper-leg'][1])/2; ankY=(J['l-ankle'][1]+J['r-ankle'][1])/2
    R['tleg']=(hipY-V[:,1])/(hipY-ankY); R['hipY']=hipY; R['ankY']=ankY
    R['neckY']=J['neck'][1]; R['waistY']=J['pelvis'][1]+0.35*(J['spine-3'][1]-J['pelvis'][1])+0.25
    R['headZ']=J['head'][2]; R['eyeY']=J['l-eye'][1]; R['eyeZ']=J['l-eye'][2]; R['headTop']=J['head-2'][1]
    return R

def laplacian(P, T, keep, it=4, k=0.5):
    nb=[[] for _ in range(len(P))]
    for a,b,c in T: nb[a]+= [b,c]; nb[b]+=[a,c]; nb[c]+=[a,b]
    P=P.copy()
    for _ in range(it):
        Q=P.copy()
        for i,l in enumerate(nb):
            if l and not keep[i]: P[i]=Q[i]*(1-k)+k*Q[l].mean(0)
    return P

def shell(V, BODY_T, BODY_UVT, R, sel, thick, smooth_it=4):
    """faces of the body whose three vertices are selected, offset outward; returns compact mesh in A-pose."""
    F=BODY_T[sel[BODY_T].all(1)]
    used=np.unique(F); remap=-np.ones(len(V),int); remap[used]=np.arange(len(used))
    P=V[used]+R['n'][used]*thick[used][:,None]; Tn=remap[F]
    # boundary vertices stay put while smoothing so hems keep their line
    from collections import Counter
    ec=Counter(tuple(sorted(e)) for f in Tn for e in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0])))
    bnd=np.zeros(len(P),bool)
    for (a,b),c in ec.items():
        if c==1: bnd[a]=bnd[b]=True
    P=laplacian(P,Tn,bnd,it=smooth_it)
    # smoothing pulls the shell inward over bellies and chests; never let it sit closer than 60% of its thickness to the body
    B=V[used]; N=R['n'][used]; d=((P-B)*N).sum(1); need=0.75*thick[used]+0.012
    P=P+N*np.maximum(need-d,0)[:,None]
    shell.bnd=bnd; shell.used=used
    return P, Tn, used

# ---------- UVs
def uv_top(P, used, R, hemY, sleeve):
    y=R['y'][used]; arm=R['arm'][used]!=0
    ang=np.arctan2(P[:,0],P[:,2])                      # 0 = front
    u=np.where(arm, 0.67+0.33*((R['armang'][used]/(2*np.pi)+0.5)), 0.33+ang/(2*np.pi)*0.66)
    v=np.where(arm, 1-np.clip(R['tarm'][used]/max(sleeve,1e-3),0,1), np.clip((y-hemY)/(R['neckY']-hemY),0,1.15)/1.15)
    return np.stack([u,v],1)
def uv_legs(P, used, R, topY):
    s=np.where(P[:,0]>=0,1,-1); cx=np.where(s>0,0.25,0.75)
    lx=P[:,0]-s*0.95
    ang=np.arctan2(lx*s,P[:,2]); u=cx+ang/(2*np.pi)*0.5
    v=1-np.clip((topY-R['y'][used])/(topY-R['ankY']),0,1)
    return np.stack([u,v],1)
def uv_head(P, used, R):
    ang=np.arctan2(P[:,0],P[:,2]); u=0.5+ang/(2*np.pi)
    v=np.clip((R['y'][used]-R['eyeY'])/(R['headTop']-R['eyeY']+0.3),0,1)
    return np.stack([u,v],1)

def wedge(T,UV):  # per-face-corner UVs, fixing the wrap seam on cylinders
    W=UV[T].copy()
    for f in W:
        us=f[:,0]
        if us.max()-us.min()>0.5: f[:,0]=np.where(us<0.5, us+1, us) if (us<0.5).sum()<2 else np.where(us>0.5,us-1,us)
    return W

# ---------- textures (painted at 512, shrunk to PS2 size later)
def fabric(size, col, grain=10, weave=None, seed=0):
    rng=np.random.default_rng(seed)
    a=np.ones((size,size,3))*np.array(col,float)
    a+=rng.normal(0,grain,(size,size,1))
    if weave=='denim':
        yy,xx=np.mgrid[0:size,0:size]; a+=((xx+yy)%4<2)[...,None]*8; a[...,2]+=6
    if weave=='fleece': a+=np.asarray(Image.fromarray(rng.normal(0,18,(size,size)).astype(np.float32)).filter(ImageFilter.GaussianBlur(1.2)))[...,None] if False else 0
    im=Image.fromarray(np.clip(a,0,255).astype(np.uint8)); return im.filter(ImageFilter.GaussianBlur(0.6))
def folds(im, strength=26, seed=1, horizontal=False):
    rng=np.random.default_rng(seed); w,h=im.size; ov=Image.new('L',(w,h),128); d=ImageDraw.Draw(ov)
    for _ in range(26):
        x=rng.uniform(0,w); y=rng.uniform(0,h); L=rng.uniform(30,110); c=int(128+rng.choice([-1,1])*rng.uniform(20,55))
        if horizontal: d.line([(x,y),(x+L,y+rng.uniform(-8,8))],fill=c,width=int(rng.uniform(3,9)))
        else: d.line([(x,y),(x+rng.uniform(-10,10),y+L)],fill=c,width=int(rng.uniform(3,9)))
    ov=ov.filter(ImageFilter.GaussianBlur(6)); a=np.asarray(im).astype(float)*(1+(np.asarray(ov).astype(float)[...,None]-128)/128*strength/100)
    return Image.fromarray(np.clip(a,0,255).astype(np.uint8))
def shaped_folds(im, kind, seed=0, strength=1.0):
    """Fold shading placed where real clothes crease: drape at the hem, tension from the armpits, bunching at
    elbows and cuffs (tops); whiskers at the hips, knee creases and stacking at the ankle (legs)."""
    rng=np.random.default_rng(seed+5); w,h=im.size; ov=Image.new('L',(w,h),128); d=ImageDraw.Draw(ov)
    def crease(x0,y0,x1,y1,wd,dark=True):
        c=int(128-rng.uniform(28,52)) if dark else int(128+rng.uniform(18,34)); d.line([(x0,y0),(x1,y1)],fill=c,width=int(wd))
        hl=int(128+rng.uniform(14,26)); d.line([(x0+wd*0.9,y0+wd*0.4),(x1+wd*0.9,y1+wd*0.4)],fill=hl,width=max(1,int(wd*0.6)))   # lit lip of the fold
    if kind=='top':
        for _ in range(9):                                             # drape: long soft verticals in the lower torso
            x=rng.uniform(0,0.66*w); y=rng.uniform(0.55*h,0.75*h); crease(x,y,x+rng.uniform(-8,8),h,rng.uniform(5,9))
        for sx in (0.165,0.495):                                        # tension folds fanning from the armpits
            for _ in range(3):
                x=sx*w+rng.uniform(-6,6); y=rng.uniform(0.18*h,0.3*h); crease(x,y,x+rng.choice([-1,1])*rng.uniform(25,50),y+rng.uniform(40,70),rng.uniform(3,6))
        for band in ((0.45,0.58),(0.86,0.99)):                           # elbow and cuff bunching on the sleeves
            for _ in range(6):
                y=rng.uniform(band[0]*h,band[1]*h); x=rng.uniform(0.67*w,0.95*w); crease(x,y,x+rng.uniform(20,40),y+rng.uniform(-6,6),rng.uniform(3,6))
    else:
        for cx in (0.25,0.75):
            for _ in range(4):                                         # whiskers at the hips
                y=rng.uniform(0.06*h,0.16*h); x=cx*w+rng.uniform(-30,30); crease(x,y,x+rng.uniform(18,34)*np.sign(x-cx*w+0.1),y+rng.uniform(4,10),rng.uniform(2,4),dark=False)
            for _ in range(4):                                         # knee creases
                y=rng.uniform(0.44*h,0.56*h); x=cx*w+rng.uniform(-50,30); crease(x,y,x+rng.uniform(25,50),y+rng.uniform(-5,5),rng.uniform(3,6))
            for _ in range(7):                                         # stacking at the ankle
                y=rng.uniform(0.84*h,0.99*h); x=cx*w+rng.uniform(-60,40); crease(x,y,x+rng.uniform(30,60),y+rng.uniform(-8,8),rng.uniform(4,8))
    ov=ov.filter(ImageFilter.GaussianBlur(3.5))
    a=np.asarray(im).astype(float)*(1+(np.asarray(ov).astype(float)[...,None]-128)/128*0.55*strength)
    return Image.fromarray(np.clip(a,0,255).astype(np.uint8))
def stitch(d, y, x0, x1, col, gap=6):
    for x in range(int(x0),int(x1),gap): d.line([(x,y),(x+3,y)],fill=col,width=1)
def rib(d, box, col, step=4):
    x0,y0,x1,y1=box
    for x in range(int(x0),int(x1),step): d.line([(x,y0),(x,y1)],fill=col,width=1)
def text_center(d, cx, cy, s, size, fill, font=FONT, outline=None, maxw=118):
    f=ImageFont.truetype(font,size); bb=d.textbbox((0,0),s,font=f); w,h=bb[2]-bb[0],bb[3]-bb[1]
    while w>maxw and size>6:                     # prints never wrap round the sides of the torso
        size-=1; f=ImageFont.truetype(font,size); bb=d.textbbox((0,0),s,font=f); w,h=bb[2]-bb[0],bb[3]-bb[1]
    if outline: d.text((cx-w/2,cy-h/2),s,font=f,fill=fill,stroke_width=2,stroke_fill=outline)
    else: d.text((cx-w/2,cy-h/2),s,font=f,fill=fill)

S=512
def tex_top(kind, col, print_=None, seed=0):
    im=fabric(S,col,grain=7 if kind!='puffer' else 5,seed=seed); im=folds(im,10,seed); im=shaped_folds(im,'top',seed, 0.6 if kind in ('puffer','leather') else 1.0); d=ImageDraw.Draw(im)
    dk=tuple(int(c*0.6) for c in col); lt=tuple(min(255,int(c*1.25)) for c in col)
    fx=0.33*S   # front centre column of the torso
    if kind in ('tee','hoodie','longsleeve','polo'):
        d.line([(0.165*S,0),(0.165*S,S)],fill=dk,width=2); d.line([(0.495*S,0),(0.495*S,S)],fill=dk,width=2)    # side seams
    if kind=='hoodie':
        rib(d,(0,S-26,0.66*S,S),dk); rib(d,(0.67*S,S-0,S,S-30),dk)                                          # hem rib
        d.rounded_rectangle((fx-60,S-150,fx+60,S-60),12,outline=dk,width=3)                                  # kangaroo pocket
        d.line([(fx-8,40),(fx-12,120)],fill=(230,230,225),width=3); d.line([(fx+8,40),(fx+12,120)],fill=(230,230,225),width=3)  # drawstrings
        rib(d,(0.67*S,0,S,22),dk)
    if kind=='tee' or kind=='polo': d.rectangle((0.67*S,0,S,16),fill=dk)
    if kind=='polo':
        d.polygon([(fx-40,S*0.02),(fx,S*0.14),(fx+40,S*0.02)],fill=dk); d.line([(fx,S*0.14),(fx,S*0.28)],fill=dk,width=3)
        for yy in (0.20,0.24): d.ellipse((fx-4,S*yy-4,fx+4,S*yy+4),fill=(235,235,230))
    if kind=='track':
        for xx in (0.67+0.33*0.25, 0.67+0.33*0.75):
            d.rectangle((xx*S-10,0,xx*S-4,S),fill=(235,235,230)); d.rectangle((xx*S+4,0,xx*S+10,S),fill=(235,235,230))
        d.line([(fx,0),(fx,S)],fill=(40,40,40),width=4); d.rectangle((0,S-18,0.66*S,S),fill=dk); rib(d,(0.67*S,S-0,S,S-24),dk)
        d.rectangle((fx-90,0,fx+90,24),fill=dk)
    if kind=='puffer':
        for i in range(0,S,44): d.line([(0,i),(S,i)],fill=dk,width=4); d.line([(0,i+10),(S,i+10)],fill=lt,width=6)
        d.line([(fx,0),(fx,S)],fill=(30,30,30),width=6); d.rectangle((0,S-22,0.66*S,S),fill=dk)
    if kind=='longsleeve': rib(d,(0.67*S,0,S,20),dk)
    if kind=='plaid':
        a=np.asarray(im).astype(float); yy,xx=np.mgrid[0:S,0:S]
        band=lambda q,w,p: ((q%p)<w).astype(float)
        m=np.clip(0.55*band(xx,22,64)+0.55*band(yy,22,64)+0.25*band(xx+30,6,64)+0.25*band(yy+30,6,64),0,1)
        a=a*(1-0.55*m[...,None]); im=Image.fromarray(np.clip(a,0,255).astype(np.uint8)); im=folds(im,18,seed); d=ImageDraw.Draw(im)
        d.line([(fx,0),(fx,S)],fill=dk,width=3)
        for yy_ in range(40,S,70): d.ellipse((fx-4,yy_-4,fx+4,yy_+4),fill=(220,214,200))
        d.rectangle((fx-70,S*0.22,fx-30,S*0.32),outline=dk,width=3)
    if kind=='jersey':
        d.rectangle((0,0,0.66*S,14),fill=(235,235,230)); G=ImageFont.truetype(FONT,120)
        d.rectangle((0.165*S-6,0,0.165*S+6,S),fill=(235,235,230)); d.rectangle((0.495*S-6,0,0.495*S+6,S),fill=(235,235,230))
    if kind=='windbreaker':
        d.polygon([(0,S*0.35),(0.66*S,S*0.35),(0.66*S,S*0.55),(fx,S*0.62),(0,S*0.55)],fill=(230,226,214)); d.polygon([(0.67*S,S*0.3),(S,S*0.3),(S,S*0.45),(0.67*S,S*0.45)],fill=(230,226,214))
        d.line([(fx,0),(fx,S)],fill=(30,30,30),width=4); rib(d,(0.67*S,S-0,S,S-22),dk); d.rectangle((0,S-16,0.66*S,S),fill=dk)
    if kind=='leather':
        rng=np.random.default_rng(seed); a=np.asarray(im).astype(float)
        grain_=np.asarray(Image.fromarray(rng.normal(128,40,(S,S)).clip(0,255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))).astype(float)
        a*= (1+(grain_[...,None]-128)/128*0.12)
        xs=np.arange(S)[None,:]; sheen=np.zeros((S,S))
        for c_ in (0.1,0.27,0.4,0.56,0.74,0.9):                          # vertical sheen where light catches the hide
            sheen+=np.exp(-((xs/S-c_)/0.018)**2)*rng.uniform(0.4,1.0)
        a+= sheen[...,None]*np.array([46,44,48])
        im=Image.fromarray(np.clip(a,0,255).astype(np.uint8)); d=ImageDraw.Draw(im)
        st=(110,96,84)
        for x in (0.10*S,0.56*S): d.line([(x,0),(x,S)],fill=(14,12,12),width=2); stitch(d,0,0,0,st)
        d.line([(fx,0),(fx,S)],fill=(170,164,150),width=3); d.line([(fx-3,0),(fx-3,S)],fill=(12,10,10),width=2)   # zip
        d.polygon([(fx-72,0),(fx,S*0.22),(fx+72,0)],fill=dk); d.line([(fx-72,0),(fx,S*0.22),(fx+72,0)],fill=(12,10,10),width=2)   # collar
        for x in (fx-72,fx+48):
            d.rectangle((x,S*0.52,x+24,S*0.6),outline=(12,10,10),width=2); d.line([(x+3,S*0.53),(x+21,S*0.53)],fill=st,width=1)   # pocket welts
        d.rectangle((0,S-24,0.66*S,S),fill=dk); stitch(d,S-26,0,0.66*S,st)
        d.rectangle((0.67*S,S-20,S,S),fill=dk)
    if kind=='velour':
        for xx in (0.165, 0.495): d.rectangle((xx*S-5,0,xx*S+5,S),fill=(235,226,200))
        for xx in (0.67+0.33*0.25,0.67+0.33*0.75): d.rectangle((xx*S-5,0,xx*S+5,S),fill=(235,226,200))
        d.line([(fx,0),(fx,S)],fill=(200,190,160),width=3); rib(d,(0,S-18,0.66*S,S),dk); rib(d,(0.67*S,S-0,S,S-20),dk)
    if kind=='bomber':
        rib(d,(0,S-40,0.66*S,S),dk,step=5); rib(d,(0.67*S,S-0,S,S-40),dk,step=5); rib(d,(fx-90,0,fx+90,30),dk,step=5)
        d.line([(fx,0),(fx,S)],fill=(40,40,36),width=5); d.rectangle((0.67*S+0.33*S*0.6,S*0.12,0.67*S+0.33*S*0.85,S*0.22),outline=dk,width=3)
    # hem and cuff construction: a turned hem with a double row of stitching
    hk=tuple(int(c*0.78) for c in col); st=tuple(min(255,int(c*0.55+90)) for c in col)
    if kind not in ('hoodie','track','velour','bomber','puffer','windbreaker'):
        d.rectangle((0,S-12,0.66*S,S),fill=hk); stitch(d,S-14,0,0.66*S,st); stitch(d,S-5,0,0.66*S,st)
        d.rectangle((0.67*S,S-10,S,S),fill=hk); stitch(d,S-12,0.67*S,S,st)
    if print_: print_(d, fx, S)
    return im
def tex_legs(kind, col, seed=0):
    im=fabric(S,col,grain=9,weave='denim' if kind in ('jeans','shorts','carpenter') else None,seed=seed); im=folds(im,6,seed,horizontal=True); im=shaped_folds(im,'legs',seed); d=ImageDraw.Draw(im)
    dk=tuple(int(c*0.62) for c in col)
    for cx in (0.25,0.75):
        if kind in ('jeans','shorts','cargo','khaki','carpenter'):
            for ox in (-0.25,0.25): d.line([(cx*S+ox*S*0.5*0.9,0),(cx*S+ox*S*0.5*0.9,S)],fill=(196,160,96) if kind in ('jeans','shorts','carpenter') else dk,width=2)  # outseams
        if kind in ('jeans','shorts'): d.arc((cx*S-50,S*0.02,cx*S+10,S*0.16),20,110,fill=(196,160,96),width=2)
        if kind=='cargo':
            for ox in (-0.25,0.25): d.rectangle((cx*S+ox*S*0.45-26,S*0.38,cx*S+ox*S*0.45+26,S*0.58),outline=dk,width=4); d.line([(cx*S+ox*S*0.45-26,S*0.42),(cx*S+ox*S*0.45+26,S*0.42)],fill=dk,width=3)
        if kind=='sweats': rib(d,(cx*S-0.25*S,S-30,cx*S+0.25*S,S),dk)
        if kind=='carpenter':
            x=cx*S+0.25*S*0.45; d.rectangle((x-6,S*0.18,x+6,S*0.34),outline=dk,width=3); d.rectangle((x-22,S*0.3,x+22,S*0.48),outline=(196,160,96),width=2)
        if kind=='track':
            for ox in (-0.25,0.25):
                x=cx*S+ox*S*0.45; d.rectangle((x-9,0,x-3,S),fill=(235,235,230)); d.rectangle((x+3,0,x+9,S),fill=(235,235,230))
            rib(d,(cx*S-0.25*S,S-22,cx*S+0.25*S,S),dk)
    d.rectangle((0,0,S,14),fill=dk)
    return im
def tex_hat(kind, col, logo=None):
    im=fabric(256,col,grain=6); d=ImageDraw.Draw(im); dk=tuple(int(c*0.6) for c in col)
    if kind=='beanie':
        rib(d,(0,0,256,256),dk,step=5); d.rectangle((0,0,256,70),fill=tuple(int(c*0.85) for c in col)); rib(d,(0,0,256,70),dk,step=5)
    if kind=='bucket':
        for y in range(30,256,22): d.line([(0,y),(256,y)],fill=dk,width=1)
        if logo: logo(d,128,190)
    if kind=='trucker':
        for x in range(0,256,6):
            for y in range(0,150,6): d.rectangle((x,y,x+2,y+2),fill=dk)
        d.rectangle((90,150,166,256),fill=(235,232,222))
        if logo: logo(d,128,205)
    if kind=='cap':
        for x in (64,128,192): d.line([(x,0),(x,256)],fill=dk,width=2)
        if logo: logo(d,128,190)
    return im

# ---------- the garment builders: return dict(A=positions(A-pose,dm), T=faces, UV=wedge uvs, img=PIL texture, name)
def hem_rim(P, T, UV, nb, bnd, depth):
    """Give open edges thickness: duplicate each boundary vertex pushed inward along the surface normal and
    stitch a band, so a hem reads as folded cloth instead of a paper-thin edge."""
    n=np.zeros_like(P); a,b,c=P[T[:,0]],P[T[:,1]],P[T[:,2]]; fn=np.cross(b-a,c-a)
    for k in range(3): np.add.at(n,T[:,k],fn)
    n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
    from collections import Counter
    ec=Counter(); od={}
    for f in T:
        for i,j in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0])): ec[tuple(sorted((i,j)))]+=1; od[(i,j)]=True
    edges=[(i,j) for (i,j) in od if ec[tuple(sorted((i,j)))]==1 and i<nb and j<nb]
    if not edges: return P,T,UV
    vs=sorted({v for e in edges for v in e}); new={v:len(P)+k for k,v in enumerate(vs)}
    P=np.vstack([P,P[vs]-n[vs]*depth]); UV=np.vstack([UV,UV[vs]])
    T=np.vstack([T,[[j,i,new[i]] for i,j in edges],[[j,new[i],new[j]] for i,j in edges]])
    return P,T,UV

def make(name, V, BODY_T, R, **o):
    y=R['y']; arm=R['arm']!=0; n=len(V)
    if o['slot']=='top':
        hem=R['waistY']-o.get('hemDrop',0.9); sleeve=o.get('sleeve',0.97)
        neck=R['neckY']-o.get('neckDrop',0.25)
        sel=((~arm)&(y>hem)&(y<neck)) | (arm&(R['tarm']<sleeve))
        if o.get('hood'):
            sel|= (y>=neck-0.2)&(y<R['headTop']+0.5)&(V[:,2]<R['eyeZ']-0.55)&(~arm)
        th=np.full(n,o['thick'],np.float32)
        if o.get('hood'): th+= np.where(y>R['neckY'],0.22,0)*smooth(R['neckY'],R['neckY']+0.6,y)
        if o.get('quilt'): th+= o['quilt']*np.abs(np.sin((y-hem)*np.pi/o.get('quiltStep',1.1)))*(~arm) + o['quilt']*np.abs(np.sin(R['tarm']*np.pi*7))*arm
        th+= o.get('drape',0.15)*smooth(hem+1.6,hem,y)*(~arm)               # loose toward the hem
        th+= o.get('cuff',0.06)*smooth(sleeve*0.6,sleeve,R['tarm'])*arm      # sleeves open toward the cuff
        th-= o.get('cuffGrip',0.85 if sleeve>0.9 else 0.5)*th*smooth(sleeve-0.12,sleeve,R['tarm'])*arm   # sleeve ends close onto the arm
        th=np.maximum(th, (0.11*smooth(R['hipY']-0.9,R['hipY']-0.3,y)*smooth(R['waistY']+0.9,R['waistY']+0.3,y)*(~arm)).astype(np.float32))
        P,T,used=shell(V,BODY_T,None,R,sel,th,smooth_it=o.get('smooth',5))
        b=shell.bnd&(R['arm'][used]==0)&(P[:,1]<(hem+R['neckY'])/2); P[b,1]=hem-0.05
        UV=uv_top(P,used,R,hem,sleeve)
    elif o['slot']=='legs':
        top=R['waistY']+o.get('rise',0.1); bottom=o.get('length',1.0)
        sel=(~arm)&(y<top)&(R['tleg']<bottom)
        tl=np.clip(R['tleg'],0,1)
        th=o['thick']+o.get('flare',0.2)*tl**1.3
        if o.get('cuffTight'): th-= o['cuffTight']*smooth(0.85,1.0,tl)
        th = th*(1-smooth(R['hipY']-0.6,R['hipY']+0.2,y)) + 0.03*smooth(R["hipY"]-0.6,R["hipY"]+0.2,y)   # snug waistband: tops always sit outside the jeans
        P,T,used=shell(V,BODY_T,None,R,sel,np.maximum(th,0.05).astype(np.float32),smooth_it=o.get('smooth',5))
        b=shell.bnd&(P[:,1]<R['hipY']-1.0); P[b,1]=R['hipY']-min(bottom,1.0)*(R['hipY']-R['ankY'])-0.05
        UV=uv_legs(P,used,R,top)
    elif o['slot']=='head':
        hy=R['eyeY']+o.get('brow',0.32)
        sel=(y>hy)&(~arm)&(V[:,1]>R['neckY']+0.4)
        th=np.full(n,o['thick'],np.float32)+o.get('slouch',0)*smooth(hy+0.6,R['headTop']+0.3,y)
        P,T,used=shell(V,BODY_T,None,R,sel,th,smooth_it=3)
        UV=uv_head(P,used,R)
        if o.get('ring'):        # bucket hat: a sloped brim all the way round
            ring_y=hy+0.05; sel_pts=V[sel]; cz=(sel_pts[:,2].max()+sel_pts[:,2].min())/2; rx=np.ptp(sel_pts[:,0])/2+0.15; rz=np.ptp(sel_pts[:,2])/2+0.15
            k=24; a=np.linspace(0,2*np.pi,k,endpoint=False)
            inner=np.stack([np.sin(a)*rx,np.full(k,ring_y),cz+np.cos(a)*rz],1); outer=np.stack([np.sin(a)*(rx+o['ring']),np.full(k,ring_y-0.35),cz+np.cos(a)*(rz+o['ring'])],1)
            base=len(P); P=np.vstack([P,inner,outer]); T=np.vstack([T,[[base+i,base+k+i,base+(i+1)%k] for i in range(k)],[[base+(i+1)%k,base+k+i,base+k+(i+1)%k] for i in range(k)]])
            UV=np.vstack([UV,np.stack([a/(2*np.pi),np.full(k,0.04)],1),np.stack([a/(2*np.pi),np.full(k,0.0)],1)])
        if o.get('brim'):        # peaked cap: a flat bill in front of the brow
            fz=V[sel][:,2].max(); cx=0; by=hy+0.12
            ring=[(np.sin(a)*0.95, by - 0.15*np.cos(a)**2, fz-0.25+np.cos(a)*o['brim']) for a in np.linspace(-np.pi/2,np.pi/2,9)]
            base=len(P); P=np.vstack([P,[(0,by+0.02,fz-0.4)],ring]); T=np.vstack([T,[[base,base+1+i,base+2+i] for i in range(8)]])
            UV=np.vstack([UV,[[0.5,0.02]]*(1+len(ring))])
    if o['slot'] in ('top','legs'):
        P,T,UV=hem_rim(P,T,UV,len(shell.used),shell.bnd, 0.12 if o['slot']=='top' else 0.1)
    W=wedge(T,UV)
    nb=len(shell.used); edge=np.zeros(len(P),bool); edge[:nb]=shell.bnd
    return dict(edge=edge,name=name,A=P.astype(np.float32),T=T,UV=W.astype(np.float32),img=o['img'],slot=o['slot'])
