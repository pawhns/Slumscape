# Five Fat levels and five Fit levels -> MakeHuman shape targets. Level 1 = lean / untrained, level 5 = the extreme.
# Curves are eased so levels 4 and 5 change the silhouette the most (they are the rare, hard-earned states).
FAT={'stomach/stomach-pregnant-incr':1.0,'torso/torso-scale-depth-incr':0.7,'torso/torso-scale-horiz-incr':0.45,'hip/hip-scale-horiz-incr':0.55,
     'hip/hip-scale-depth-incr':0.5,'buttocks/buttocks-volume-incr':0.6,'neck/neck-double-more':1.0,'neck/neck-scale-horiz-more':0.5,'stomach/stomach-navel-down':0.4}
for s in 'lr':
    FAT.update({f'armslegs/{s}-upperarm-fat':0.9,f'armslegs/{s}-lowerarm-fat':0.6,f'armslegs/{s}-upperleg-fat':0.8,f'armslegs/{s}-lowerleg-fat':0.6})
FAT={k:v*2.2 for k,v in FAT.items()}    # MakeHuman sliders are subtle; game levels must read at 20 m
FAT['macrodetails/universal-male-young-averagemuscle-maxweight']=0.9           # push past the macro slider's max for levels 4-5
# Fit reads as athletic, not bodybuilder: shoulders, back and arms carry it; the waist is never pinched and the chest stays flat.
FIT={'macrodetails/universal-male-young-maxmuscle-averageweight':0.6,'torso/torso-muscle-dorsi-incr':1.3,'torso/torso-muscle-pectoral-incr':0.5,
     'torso/torso-scale-horiz-incr':0.4,'stomach/stomach-tone-incr':0.6,'neck/neck-scale-horiz-more':0.7}
for s in 'lr':
    FIT.update({f'armslegs/{s}-upperarm-muscle-incr':2.0,f'armslegs/{s}-lowerarm-muscle-incr':1.4,f'armslegs/{s}-upperleg-muscle-incr':1.2,f'armslegs/{s}-lowerleg-muscle-incr':0.9})
LEVEL=[0.0,0.18,0.4,0.68,1.0]          # level 1..5 -> target weight
MACRO_W=[0.2,0.45,0.65,0.85,1.0]; MACRO_M=[0.35,0.5,0.66,0.84,1.0]     # level -> MakeHuman weight / muscle macro
def body_targets(fat_level, fit_level, have):
    out=[]
    for table,lv in ((FAT,fat_level),(FIT,fit_level)):
        w=LEVEL[lv-1]
        for t,k in table.items():
            if w>0 and t in have: out.append((t,w*k))
    return out
