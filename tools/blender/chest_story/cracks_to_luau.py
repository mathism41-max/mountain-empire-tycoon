# Transforme cracks.json (cave_cracks.py) en src/shared/Config/ChestCracks.luau. Blender (x, y, z) -> Roblox (x, z, -y).
import json,sys,io
d=json.load(open(sys.argv[1]))
L=["--!strict","-- ChestCracks : lignes des fissures du coffre Mythique posées sur le sol et les parois de la grotte (studs, repère de la grotte). FICHIER GÉNÉRÉ par tools/blender/chest_story (cave_cracks.py puis cracks_to_luau.py), ne pas modifier à la main. Propriétaire : lead-luau-developer.","-- floor : x, y, z à la suite ; wall : x, y, z, nx, ny, nz à la suite (normale de la paroi, vers la grotte).","","export type Branch = { floor: { number }, wall: { number } }","","local ChestCracks: { Branch } = table.freeze({"]
n=0
f=lambda v:('%.2f'%(v+0.0)).rstrip('0').rstrip('.').replace('-0','0') if abs(v)<.005 else ('%.2f'%v).rstrip('0').rstrip('.')
for b in d:
    fl=[(p[0],p[2],-p[1]) for p in b['floor']]
    wl=[]
    for p in b['wall']:
        q=(p[0],p[2],-p[1]); m=(p[3],p[5],-p[4])
        if m[0]*q[0]+m[2]*q[2]>0: m=tuple(-c for c in m)
        wl.append(q+m)
    if max(p[2] for p in fl)<-8: continue   # derrière la caméra
    if wl and wl[0][2]<-4: wl=[]
    n+=max(0,len(fl)-1)+max(0,len(wl)-1)
    L.append("\t{ floor = { %s }, wall = { %s } },"%(", ".join(f(c) for p in fl for c in p),", ".join(f(c) for p in wl for c in p)))
L+=["}) :: any","","return ChestCracks",""]
io.open('src/shared/Config/ChestCracks.luau','w',encoding='utf-8',newline='\n').write("\n".join(L)); print('segments',n)
