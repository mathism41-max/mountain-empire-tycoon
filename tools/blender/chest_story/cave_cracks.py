# Fissures du Mythique : lignes brisees posees sur le sol, la neige et les parois de la grotte (lancer de rayon sur le FBX).
import bpy,sys,json,math,random
from mathutils import Vector
from mathutils.bvhtree import BVHTree
a=sys.argv[sys.argv.index('--')+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=a[0])
S=.28
trees={}
for o in bpy.data.objects:
    if o.type!='MESH': continue
    n=o.name
    if not any(k in n for k in('Drift','Floor','Pedestal','Filet','Shell')): continue
    me=o.data; vs=[(o.matrix_world@v.co)/S for v in me.vertices]
    trees[n]=BVHTree.FromPolygons(vs,[tuple(p.vertices) for p in me.polygons])
def cast(orig,d,keys=None):
    best=None
    for n,t in trees.items():
        if keys and not any(k in n for k in keys): continue
        loc,nor,i,dist=t.ray_cast(orig,d)
        if loc and (best is None or dist<best[2]): best=(loc,nor,dist)
    return best
# verification orientation : hauteurs du sol
rng=random.Random(1207)
G=('Drift','Floor','Pedestal','Filet')
out=[]
def ground(x,y): 
    h=cast(Vector((x,y,12)),Vector((0,0,-1)),G); return h
def wall(ang,z):
    h=cast(Vector((0,0,z)),Vector((math.cos(ang),math.sin(ang),0)),('Shell',)); return h
branches=[]
N=13
for b in range(N):
    ang=(b+rng.uniform(-.22,.22))/N*2*math.pi
    r=4.9; pts=[]
    a0=ang
    while r<26:
        x,y=math.cos(a0)*r,math.sin(a0)*r
        h=ground(x,y)
        if h: pts.append((h[0],h[1]))
        w=wall(a0,2.5)
        if w and (w[0].xy.length-r)<2.2: break
        r+=rng.uniform(1.6,3.2); a0+=rng.uniform(-.3,.3)*5/max(r,5)
    # paroi
    wp=[]
    z=1.2; aw=a0
    top=rng.uniform(9,17)
    while z<top:
        h=wall(aw,z)
        if h: wp.append((h[0],h[1]))
        z+=rng.uniform(1.4,2.8); aw+=rng.uniform(-.07,.07)
    branches.append((pts,wp))
    # une fourche au sol
    if len(pts)>3:
        s=pts[len(pts)//2][0]; a1=math.atan2(s.y,s.x)+rng.choice((-1,1))*.0; r1=s.xy.length; f=[pts[len(pts)//2]]
        sgn=rng.choice((-1,1))
        for _ in range(3):
            r1+=rng.uniform(1.4,2.4); a1+=sgn*rng.uniform(1.2,2.0)/r1
            h=ground(math.cos(a1)*r1,math.sin(a1)*r1)
            if h: f.append((h[0],h[1]))
        branches.append((f,[]))
def pack(l): return [[round(c,2) for c in (*p,*n)] for p,n in l]
json.dump([{'floor':pack(f),'wall':pack(w)} for f,w in branches],open(a[1],'w'))
print('OK',len(branches),sum(len(f)+len(w) for f,w in branches)); print([ (round(ground(x,0)[0].z,2),round(ground(0,x)[0].z,2)) for x in (6,8,10,14,18,22)])
