# Wardrobe: mix-and-match outfits on MakeHuman bodies. Items are either free MakeHuman garments (optionally split
# into top/bottom at the waist) or garments generated from the body (garments.py) with painted parody-brand prints.
import sys, os, json, numpy as np
sys.argv=[sys.argv[0]]+sys.argv[1:]
from mhkit import *
import garments as G
import faces as FX
import bodytypes as BT
TGT=T
from PIL import ImageDraw

# ---------- prints (parody apparel + in-world brands)
def p_choke(d,fx,S):
    G.text_center(d,fx,S*0.38,'Choke-a-Cola',22,(250,246,236),G.FONT); G.text_center(d,fx,S*0.44,'NOW WITH FIZZ ROCKS',11,(250,246,236),G.FONTC)
def p_sleezy(d,fx,S):
    G.text_center(d,fx,S*0.30,'MR.',22,(240,214,120),G.FONT); G.text_center(d,fx,S*0.37,'SLEEZY',34,(240,214,120),G.FONT,outline=(60,10,20))
    G.text_center(d,fx,S*0.43,'23 flavors',12,(240,214,120),G.FONTC)
def p_noclue(d,fx,S):
    G.text_center(d,fx,S*0.34,'NO CLUE',38,(20,20,20),G.FONT); G.text_center(d,fx,S*0.41,'LIFE IS A GAME. I DIDN\'T READ THE RULES.',8,(20,20,20),G.FONTC)
def p_pulse(d,fx,S):
    d.ellipse((fx-46,S*0.26,fx+46,S*0.44),outline=(255,60,140),width=5); G.text_center(d,fx,S*0.35,'98.3',26,(255,60,140)); G.text_center(d,fx,S*0.47,'THE PULSE',14,(255,255,255),G.FONTC)
def p_tony(d,fx,S):
    G.text_center(d,fx-60,S*0.22,"BIG TONY'S",13,(250,240,210),G.FONT); G.text_center(d,fx-60,S*0.25,'PIZZA',13,(250,240,210),G.FONT)
def p_quitter(d,fx,S):
    G.text_center(d,fx,S*0.32,'QUITTERS',30,(235,235,230),G.FONT,outline=(20,20,40)); G.text_center(d,fx,S*0.39,'PORT CARVER',13,(235,235,230),G.FONTC)
def p_crummy(d,fx,S):
    G.text_center(d,fx,S*0.34,'ABERCRUMMY',24,(30,40,60),G.FONT); G.text_center(d,fx,S*0.39,'& FITCH  est. 1892',11,(30,40,60),G.FONTC)
def p_sudz(d,fx,S):
    G.text_center(d,fx,S*0.30,'SUDZ',40,(250,250,250),G.FONT,outline=(20,40,120)); G.text_center(d,fx,S*0.38,'LIGHT',22,(20,40,120)); G.text_center(d,fx,S*0.44,'WHASSUP WITH YOUR LIVER',9,(20,40,120),G.FONTC)
def p_blockhead(d,fx,S):
    d.rectangle((fx+20,S*0.20,fx+80,S*0.27),fill=(30,40,120)); G.text_center(d,fx+50,S*0.235,'BLOCKHEAD',9,(250,210,40),G.FONTC)
def p_jersey(d,fx,S):
    G.text_center(d,fx,S*0.26,'DOCKERS',22,(250,250,250),G.FONT,outline=(20,20,20)); G.text_center(d,fx,S*0.42,'23',90,(250,250,250),G.FONT,outline=(20,20,20))
def p_enrun(d,fx,S):
    G.text_center(d,fx-60,S*0.22,'ENRUN',13,(250,240,120)); G.text_center(d,fx-60,S*0.25,'POWER & LIGHT',7,(250,240,120),G.FONTC)
def p_musk(d,fx,S):
    G.text_center(d,fx,S*0.32,'MUSK',44,(20,20,20),G.FONT); G.text_center(d,fx,S*0.40,"THEY'LL SMELL YOU COMING",10,(20,20,20),G.FONTC)
def cap_sudz(d,cx,cy): G.text_center(d,cx,cy,"SUDZ",20,(20,40,120))
def cap_genie(d,cx,cy): G.text_center(d,cx,cy,"GreenGenie",18,(40,120,50))
def cap_tony(d,cx,cy): G.text_center(d,cx,cy,"TONY'S",22,(250,240,210))
def cap_pc(d,cx,cy): G.text_center(d,cx,cy,"PC",40,(235,235,230),outline=(20,20,20))

GEN = {   # garment id -> builder params
 'tee_choke':   dict(slot='top',kind='tee',col=(178,26,30),print_=p_choke,thick=0.07,sleeve=0.32,hemDrop=1.0,drape=0.22,budget=1300),
 'tee_noclue':  dict(slot='top',kind='tee',col=(226,224,216),print_=p_noclue,thick=0.07,sleeve=0.34,hemDrop=1.2,drape=0.3,budget=1300),
 'tee_pulse':   dict(slot='top',kind='tee',col=(26,26,30),print_=p_pulse,thick=0.07,sleeve=0.36,hemDrop=1.4,drape=0.35,budget=1300),
 'hoodie_sleezy':dict(slot='top',kind='hoodie',col=(96,20,36),print_=p_sleezy,thick=0.18,sleeve=0.98,hemDrop=0.9,drape=0.25,hood=True,cuff=0.02,budget=1800),
 'hoodie_grey': dict(slot='top',kind='hoodie',col=(128,128,126),thick=0.18,sleeve=0.98,hemDrop=0.9,drape=0.25,hood=False,neckDrop=0.1,budget=1700),
 'puffer_black':dict(slot='top',kind='puffer',col=(30,32,36),thick=0.32,quilt=0.12,sleeve=0.97,hemDrop=0.8,drape=0.12,neckDrop=-0.15,smooth=6,budget=1900),
 'puffer_navy': dict(slot='top',kind='puffer',col=(30,40,78),thick=0.32,quilt=0.12,sleeve=0.97,hemDrop=0.8,drape=0.12,neckDrop=-0.15,smooth=6,budget=1900),
 'track_quitter':dict(slot='top',kind='track',col=(24,46,108),print_=p_quitter,thick=0.12,sleeve=0.98,hemDrop=0.7,drape=0.1,neckDrop=-0.1,budget=1600),
 'polo_tony':   dict(slot='top',kind='polo',col=(176,30,30),print_=p_tony,thick=0.07,sleeve=0.34,hemDrop=0.9,drape=0.2,neckDrop=-0.05,budget=1300),
 'longsleeve_crummy':dict(slot='top',kind='longsleeve',col=(196,206,214),print_=p_crummy,thick=0.08,sleeve=0.97,hemDrop=1.0,drape=0.2,budget=1400),
 'jeans_baggy': dict(slot='legs',kind='jeans',col=(58,82,124),thick=0.14,flare=0.42,budget=1300),
 'jeans_black': dict(slot='legs',kind='jeans',col=(34,36,40),thick=0.12,flare=0.3,budget=1300),
 'cargo_khaki': dict(slot='legs',kind='cargo',col=(118,108,78),thick=0.16,flare=0.36,budget=1300),
 'track_pants': dict(slot='legs',kind='track',col=(24,24,28),thick=0.12,flare=0.22,cuffTight=0.16,budget=1200),
 'shorts_jorts':dict(slot='legs',kind='shorts',col=(70,98,140),thick=0.16,flare=0.5,length=0.55,budget=900),
 'khakis':      dict(slot='legs',kind='khaki',col=(170,150,110),thick=0.11,flare=0.18,budget=1200),
 'flannel_red': dict(slot='top',kind='plaid',col=(156,38,34),thick=0.1,sleeve=0.97,hemDrop=1.1,drape=0.3,neckDrop=-0.05,budget=1500),
 'flannel_green':dict(slot='top',kind='plaid',col=(48,86,58),thick=0.1,sleeve=0.97,hemDrop=1.1,drape=0.3,neckDrop=-0.05,budget=1500),
 'jersey_dockers':dict(slot='top',kind='jersey',col=(20,80,60),print_=p_jersey,thick=0.07,sleeve=0.04,hemDrop=1.5,drape=0.4,budget=1000),
 'windbreaker': dict(slot='top',kind='windbreaker',col=(110,30,120),thick=0.14,sleeve=0.97,hemDrop=0.8,drape=0.2,neckDrop=-0.12,budget=1600),
 'leather_brown':dict(slot='top',kind='leather',col=(30,28,30),thick=0.15,sleeve=0.97,hemDrop=0.75,drape=0.1,neckDrop=-0.15,budget=1700),
 'velour_navy': dict(slot='top',kind='velour',col=(36,40,96),thick=0.12,sleeve=0.98,hemDrop=0.8,drape=0.12,neckDrop=-0.1,budget=1600),
 'bomber_olive':dict(slot='top',kind='bomber',col=(80,88,56),thick=0.2,sleeve=0.97,hemDrop=0.7,drape=0.05,neckDrop=-0.1,budget=1700),
 'tee_sudz':    dict(slot='top',kind='tee',col=(236,236,232),print_=p_sudz,thick=0.07,sleeve=0.34,hemDrop=1.2,drape=0.3,budget=1300),
 'tee_musk':    dict(slot='top',kind='tee',col=(214,190,60),print_=p_musk,thick=0.07,sleeve=0.34,hemDrop=1.1,drape=0.25,budget=1300),
 'polo_blockhead':dict(slot='top',kind='polo',col=(240,206,40),print_=p_blockhead,thick=0.07,sleeve=0.34,hemDrop=0.9,drape=0.2,neckDrop=-0.05,budget=1300),
 'work_enrun':  dict(slot='top',kind='longsleeve',col=(70,84,110),print_=p_enrun,thick=0.1,sleeve=0.97,hemDrop=0.9,drape=0.15,neckDrop=-0.05,budget=1400),
 'velour_pants':dict(slot='legs',kind='track',col=(36,40,96),thick=0.12,flare=0.2,cuffTight=0.12,budget=1200),
 'sweats_grey': dict(slot='legs',kind='sweats',col=(132,132,130),thick=0.14,flare=0.18,cuffTight=0.2,budget=1200),
 'carpenter':   dict(slot='legs',kind='carpenter',col=(92,120,158),thick=0.16,flare=0.45,budget=1300),
 'cargo_shorts':dict(slot='legs',kind='cargo',col=(70,72,58),thick=0.16,flare=0.45,length=0.58,budget=900),
 'bucket_black':dict(slot='head',kind='bucket',col=(30,30,30),thick=0.12,ring=0.55,budget=500),
 'trucker_sudz':dict(slot='head',kind='trucker',col=(20,40,120),logo=cap_sudz,thick=0.1,brim=0.75,budget=500),
 'cap_genie':   dict(slot='head',kind='cap',col=(230,230,226),logo=cap_genie,thick=0.1,brim=0.75,budget=500),
 'beanie_black':dict(slot='head',kind='beanie',col=(28,28,30),thick=0.14,slouch=0.25,budget=500),
 'beanie_orange':dict(slot='head',kind='beanie',col=(204,96,30),thick=0.14,slouch=0.1,budget=500),
 'cap_tony':    dict(slot='head',kind='cap',col=(176,30,30),logo=cap_tony,thick=0.1,brim=0.75,budget=500),
 'cap_pc':      dict(slot='head',kind='cap',col=(24,46,108),logo=cap_pc,thick=0.1,brim=0.75,budget=500),
}

CHARS={
 'A':dict(seed=11,look=dict(stubble=0.8,beardDensity=0.5,hair=(52,38,30),lip=(170,92,88)),race={'caucasian':0.5,'african':0.3,'asian':0.2},muscle=0.55,weight=0.5,height=0.2,skin='young_caucasian_male/young_caucasian_male.json',hair='hair/short02/short02.json'),
 'B':dict(seed=22,look=dict(stubble=1.0,beardDensity=0.7,hair=(20,16,14),lip=(110,62,58)),race={'african':1.0},muscle=0.6,weight=0.45,height=0.4,skin='young_african_male/young_african_male.json',hair='hair/short04/short04.json'),
 'C':dict(seed=33,look=dict(stubble=0.35,beardDensity=0.4,hair=(24,22,22),lip=(176,104,96)),race={'asian':0.8,'caucasian':0.2},muscle=0.5,weight=0.5,height=0.6,skin='young_asian_male/young_asian_male.json',hair='hair/short03/short03.json'),
}
SHOES={'white':'clothes/shoes05/shoes05.json','blue':'clothes/shoes06/shoes06.json','boots':'clothes/shoes03/shoes03.json','brown':'clothes/shoes01/shoes01.json','beater':'clothes/shoes02/shoes02.json'}

def mh_piece(path, Vm, part, R):
    px=load_proxy(path); A=fit(px,Vm)
    if part:
        cy=A[px['T']][:,:,1].mean(1); keep=cy>R['waistY']-0.3 if part=='top' else cy<=R['waistY']-0.3
        px=dict(px,T=px['T'][keep],UV=px['UV'][keep])
    return px, A

def build_outfit(cid, char, items, fp=False):
    od=f'{OUT}/{cid}'; os.makedirs(od,exist_ok=True)
    ch=CHARS[char]; Vm=morph(ch)
    if 'fat' in ch:
        have={p.replace('data/targets/','').replace('.target','') for p in paths}
        for t,wt in BT.body_targets(ch['fat'],ch['fit'],have): Vm=Vm+wt*TGT(t)
    NOFACE=os.environ.get('NOFACE')
    if not NOFACE:
        for t,wt in FX.face_targets(paths, ch['seed']): Vm=Vm+wt*TGT(t)
    Pd,gy=pose(Vm,fp=fp)
    J={k:Vm[idx].mean(0) for k,idx in JG.items()}; R=G.body_frame(Vm,BODY_T,J)
    toM=lambda Q:(Q-np.array([0,gy,0],np.float32))*0.1; skinX=lambda X: toM(pose(Vm,X,fp=fp)[0]); P=toM(Pd)
    wear=[]   # (name, A-pose verts, T, UV, image-or-path, budget, size, alpha, isHairOrEye)
    has_head=False
    for it in items:
        if it[0]=='gen':
            g=GEN[it[1]]; img=(G.tex_hat(g['kind'],g['col'],g.get('logo')) if g['slot']=='head' else
                               G.tex_legs(g['kind'],g['col']) if g['slot']=='legs' else G.tex_top(g['kind'],g['col'],g.get('print_')))
            m=G.make(it[1],Vm,BODY_T,R,img=img,**{k:v for k,v in g.items() if k not in ('kind','col','print_','logo','budget')})
            wear.append((it[1],m['A'],m['T'],m['UV'],img,g['budget'],256,False,False,m['edge'])); has_head|=g['slot']=='head'
        else:
            _,path,part,budget=it; px,A=mh_piece(path,Vm,part,R); nm=os.path.basename(px['dir'])+(('_'+part) if part else '')
            from collections import Counter
            ec=Counter(tuple(sorted(e)) for f in px['T'] for e in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0]))); edge=np.zeros(len(A),bool)
            for (a_,b_),c_ in ec.items():
                if c_==1: edge[a_]=edge[b_]=True
            wear.append((nm,A,px['T'],px['UV'],D+'/proxies/'+px['dir']+'/'+[t for t in px['tex'] if t][0],budget,256 if 'shoes' not in path else 128,False,False,None if 'shoes' in path else edge))
    extras=[('eyebrow001','eyebrows/eyebrow001/eyebrow001.json',200,128,True,None),('eyes','eyes/Low-Poly/Low-Poly.json',200,128,False,'textures/brown_eye.png'),('eyelashes','eyelashes/Eyelashes01/Eyelashes01.json',150,128,True,None)]
    if not has_head: extras.insert(0,('hair',ch['hair'],700,256,True,None))
    for nm,path,b,sz,al,tx in extras:
        px=load_proxy(path); A=fit(px,Vm); src=D+'/proxies/'+px['dir']+'/'+(tx or [t for t in px['tex'] if t][0])
        if nm=='eyes':      # brighter sclera and a catchlight: dead flat eyes are the main source of the uncanny stare
            from PIL import ImageDraw as _D, ImageEnhance as _E
            ei=Image.open(src).convert('RGB'); ei=_E.Brightness(ei).enhance(1.12); W_,H_=ei.size; dd=_D.Draw(ei)
            for cx,cy in ((0.29,0.70),(0.70,0.285)):     # iris centres in MakeHuman's eye texture
                x0,y0=W_*(cx-0.035),H_*(cy-0.04); r_=W_*0.013; dd.ellipse((x0-r_,y0-r_,x0+r_,y0+r_),fill=(252,252,246))
            src=f'{od}/_eye_src.png'; ei.save(src)
        wear.append((nm,A,px['T'],px['UV'],src,b,sz,al,True,None))
    posed=[(w, skinX(w[1])) for w in wear]
    from scipy.spatial import cKDTree
    hide=np.zeros(len(P),bool); raw_cover=np.zeros(len(P),int)
    for w,C in posed:
        if w[8]: continue
        T=w[2]; n=np.zeros_like(C); a,b,c=C[T[:,0]],C[T[:,1]],C[T[:,2]]; fn=np.cross(b-a,c-a)
        for k in range(3): np.add.at(n,T[:,k],fn)
        used=np.unique(T); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
        tree=cKDTree(C[used]); d,j=tree.query(P,k=1); j=used[j]
        covered=(d<0.05)&(((P-C[j])*n[j]).sum(1)<0.004)
        raw_cover+=covered.astype(int)
        if w[9] is not None and w[9].any():   # skin within 6 cm of a cuff, hem or collar stays, so open ends never show daylight
            de,_=cKDTree(C[w[9]]).query(P,k=1); covered&=(de>0.06)|(P[:,1]<0.5)   # not at the ankles: shoes cover those
        hide|=covered
    hide|=raw_cover>=2          # where two garments overlap (tee over jeans), the skin under both is never needed
    del raw_cover
    hide|=P[:,1]<0.11            # feet are always inside shoes
    keep=~hide[BODY_T].all(1); hm=FX.split_head(BODY_T,BODY_UV,Vm,J) if not NOFACE else np.zeros(len(BODY_T),bool)
    bp,btr,buv=decimate(P,BODY_T[keep&~hm],BODY_UV[keep&~hm],(2600 if fp else 1000)+(1100 if NOFACE else 0))
    sj=json.load(open(f"{D}/skins/{ch['skin']}")); skinsrc=os.path.dirname(f"{D}/skins/{ch['skin']}")+'/'+sj['mapDiffuse']; tex(skinsrc,f'{od}/skin.jpg',512)
    pieces=[dict(name='body',tex='skin.jpg',alpha=False,**dict(zip(['pos','uv','idx'],pack(bp,btr,buv))))]
    if not NOFACE:
      himg,huv=FX.paint_head(skinsrc,Vm,BODY_T[hm],BODY_UV[hm],J,ch['look'],seed=ch['seed']); himg.save(f'{od}/head.jpg',quality=92)
      hp,ht,hu=decimate(P,BODY_T[hm],huv,1100 if not fp else 300)
      pieces.append(dict(name='head',tex='head.jpg',alpha=False,**dict(zip(['pos','uv','idx'],pack(hp,ht,hu)))))
    for w,C in posed:
        nm,A,T,UV,img,budget,size,alpha,_,_=w
        used=np.unique(T); remap=-np.ones(len(C),int); remap[used]=np.arange(len(used))
        cp,ct,cu=decimate(C[used],remap[T],UV,budget)
        tname=f'{nm}.png'
        if isinstance(img,str): tex(img,f'{od}/{tname}',size,alpha)
        else: im=img.copy(); im.thumbnail((size,size),Image.LANCZOS); im.save(f'{od}/{tname}')
        pieces.append(dict(name=nm,tex=tname,alpha=alpha,double=not isinstance(img,str),**dict(zip(['pos','uv','idx'],pack(cp,ct,cu)))))
    eye=toM(pose(Vm,np.array([J['l-eye'],J['r-eye']]),fp=fp)[0]).mean(0)
    json.dump(dict(id=cid,eye=np.round(eye,4).tolist(),pieces=pieces),open(f'{od}/kit.json','w'))
    print(cid,'tris',sum(len(p['idx'])//3 for p in pieces),{p['name']:len(p['idx'])//3 for p in pieces})

OUTFITS={
 'o1_choke':   ('A',[('gen','tee_choke'),('gen','jeans_baggy'),('mh',SHOES['white'],None,450)]),
 'o2_sleezy':  ('B',[('gen','hoodie_sleezy'),('gen','track_pants'),('mh',SHOES['blue'],None,450)]),
 'o3_puffer':  ('C',[('gen','puffer_black'),('gen','cargo_khaki'),('mh',SHOES['boots'],None,450),('gen','beanie_black')]),
 'o4_quitter': ('B',[('gen','track_quitter'),('gen','jeans_black'),('mh',SHOES['white'],None,450),('gen','cap_pc')]),
 'o5_tony':    ('A',[('gen','polo_tony'),('gen','khakis'),('mh',SHOES['beater'],None,450),('gen','cap_tony')]),
 'o6_stripes': ('C',[('mh','clothes/male_casualsuit03/male_casualsuit03.json','top',1500),('gen','shorts_jorts'),('mh',SHOES['blue'],None,450)]),
 'o7_noclue':  ('A',[('gen','tee_noclue'),('gen','cargo_khaki'),('mh',SHOES['brown'],None,450),('gen','beanie_orange')]),
 'o8_jacket':  ('B',[('mh','clothes/male_casualsuit05/male_casualsuit05.json','top',1800),('gen','jeans_baggy'),('mh',SHOES['boots'],None,450)]),
 'o9_flannel':  ('B',[('gen','flannel_red'),('gen','carpenter'),('mh',SHOES['boots'],None,450),('gen','trucker_sudz')]),
 'o10_dockers': ('C',[('gen','jersey_dockers'),('gen','sweats_grey'),('mh',SHOES['white'],None,450)]),
 'o11_wind':    ('A',[('gen','windbreaker'),('gen','track_pants'),('mh',SHOES['blue'],None,450),('gen','bucket_black')]),
 'o12_leather': ('B',[('gen','leather_brown'),('gen','jeans_black'),('mh',SHOES['brown'],None,450)]),
 'o13_velour':  ('C',[('gen','velour_navy'),('gen','velour_pants'),('mh',SHOES['white'],None,450)]),
 'o14_bomber':  ('A',[('gen','bomber_olive'),('gen','cargo_khaki'),('mh',SHOES['boots'],None,450),('gen','beanie_black')]),
 'o15_block':   ('B',[('gen','polo_blockhead'),('gen','khakis'),('mh',SHOES['beater'],None,450),('gen','cap_genie')]),
 'o16_enrun':   ('C',[('gen','work_enrun'),('gen','carpenter'),('mh',SHOES['boots'],None,450)]),
 'o17_musk':    ('A',[('gen','tee_musk'),('gen','cargo_shorts'),('mh',SHOES['white'],None,450)]),
 'o18_sudz':    ('B',[('gen','tee_sudz'),('gen','jeans_baggy'),('mh',SHOES['blue'],None,450),('gen','beanie_orange')]),
 'o19_greenflannel':('C',[('gen','flannel_green'),('gen','jeans_baggy'),('mh',SHOES['brown'],None,450),('gen','bucket_black')]),
 'o20_tuxwork': ('A',[('mh','clothes/male_worksuit01/male_worksuit01.json',None,2400),('mh',SHOES['boots'],None,450),('gen','cap_pc')]),
 'fp_flannel':  ('A',[('gen','flannel_red'),('gen','carpenter'),('mh',SHOES['boots'],None,450)]),
 'fp_leather':  ('A',[('gen','leather_brown'),('gen','jeans_black'),('mh',SHOES['brown'],None,450)]),
 'fp_sleezy':  ('A',[('gen','hoodie_sleezy'),('gen','track_pants'),('mh',SHOES['blue'],None,450)]),
 'fp_puffer':  ('A',[('gen','puffer_navy'),('gen','jeans_baggy'),('mh',SHOES['boots'],None,450)]),
 'fp_tony':    ('A',[('gen','polo_tony'),('gen','khakis'),('mh',SHOES['beater'],None,450)]),
 'fp_jacket':  ('A',[('mh','clothes/male_casualsuit05/male_casualsuit05.json','top',1800),('gen','jeans_black'),('mh',SHOES['white'],None,450)]),
}
if __name__=='__main__':
    ids=sys.argv[1:] or list(OUTFITS)
    for k in ids: c,items=OUTFITS[k]; build_outfit(k,c,items,fp=k.startswith('fp_'))
    allk=sorted(set(json.load(open(OUT+'/index.json')) if os.path.exists(OUT+'/index.json') else [])|set(ids)|{'jacket','flannel','work'})
    json.dump(allk,open(OUT+'/index.json','w'))
