"""The checks of the Corrugated Orc's clips (#330): how deep any part cuts into another at
every frame, and, on the exported file as the game reads it, the lowest point and foot slip.
"""
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

# Pairs that meet on purpose, in a place nobody can see: the joints of the puppet, what a fist
# holds, and card worn on card.
JOINTS={frozenset(p) for p in [
    ('head','trunk'),('head','L_upperarm'),('head','R_upperarm'),('L_upperarm','L_thigh'),('R_upperarm','R_thigh'),('trunk','belts'),('trunk','back_plate'),
    *[(s+a,b) for s in('L_','R_') for a,b in(
        ('upperarm','trunk'),('upperarm',s+'forearm'),('thigh','trunk'),('thigh',s+'foot'),('thigh','belts'),('thigh','skirt_up'))],
    ('R_forearm','club'),('L_forearm','shield'),
    ('belts','skirt_fl'),('belts','skirt_fr'),('belts','skirt_bk'),('back_plate','arrow'),
    ('trunk','skirt_up'),('belts','skirt_up'),('skirt_up','skirt_fl'),('skirt_up','skirt_fr'),('skirt_up','skirt_bk'),('trunk','skirt_fl'),('trunk','skirt_fr'),('trunk','skirt_bk'),
    ('skirt_fl','skirt_fr'),('skirt_fl','skirt_bk'),('skirt_fr','skirt_bk'),
]}
# how deep (model units) a part may sit in another before it counts as seen
SEEN=.008
RAYS=[Vector(v).normalized() for v in((.5377,.6131,.5782),(-.6931,.3217,.6449),(.2113,-.7741,-.5967))]

def shells(verts,faces):
    """The connected shells of one piece: a piece may be several that overlap."""
    top=list(range(len(verts)))
    def find(a):
        while top[a]!=a: top[a]=top[top[a]]; a=top[a]
        return a
    for f in faces:
        for v in f[1:]: top[find(v)]=find(f[0])
    out={}
    for f in faces: out.setdefault(find(f[0]),[]).append(f)
    return list(out.values())

def samples(verts,faces):
    P={}
    for f in faces:
        for i,a in enumerate(f):
            b=f[(i+1)%len(f)]; P[a]=verts[a]; P[(min(a,b),max(a,b))]=(verts[a]+verts[b])/2
        P[tuple(f)]=sum((verts[i] for i in f),Vector())/len(f)
    return list(P.values())

def crosses(tree,p,ray):
    n,at=0,p
    while n<64:
        hit=tree.ray_cast(at,ray)
        if hit[0] is None: break
        n+=1; at=hit[0]+ray*1e-5
    return n%2==1

def inside(tree,p):
    """Two of three rays say so: one that grazes an edge counts it twice."""
    return sum(crosses(tree,p,r) for r in RAYS)>1

def overlaps(pieces,frame):
    """{(a, b): depth} for every pair at one frame: the deepest any point of one is inside the
    other. `pieces` is {name: (rest verts, faces, shells, is_body)}; `frame` moves verts."""
    data={}
    for n,(_,faces,groups,_) in pieces.items():
        v=frame(n); lo=[min(p[i] for p in v) for i in range(3)]; hi=[max(p[i] for p in v) for i in range(3)]
        data[n]=([BVHTree.FromPolygons(v,g) for g in groups],samples(v,faces),lo,hi)
    out={}
    names=list(pieces)
    for i,a in enumerate(names):
        for b in names[i+1:]:
            if frozenset((a,b)) in JOINTS: continue
            A,B=data[a],data[b]
            if any(A[3][k]<B[2][k] or B[3][k]<A[2][k] for k in range(3)): continue
            worst=0.0
            for pts,other in((A[1],B),(B[1],A)):
                for p in pts:
                    if any(p[k]<other[2][k] or p[k]>other[3][k] for k in range(3)): continue
                    for t in other[0]:
                        near=t.find_nearest(p)
                        if near[3]>worst and inside(t,p): worst=near[3]
            if worst>0: out[(a,b)]=worst
    return out

def report_overlaps(clip,per_frame,csv):
    """Prints, per pair, the worst depth, its frame and how many frames are past `SEEN`."""
    pairs={}
    for f,found in enumerate(per_frame):
        for pair,d in found.items():
            pairs.setdefault(pair,[]).append((d,f)); csv.write(f'{clip},{f},{pair[0]},{pair[1]},{d:.4f}\n')
    seen={p:v for p,v in pairs.items() if max(v)[0]>SEEN}
    print(f'OVERLAP {clip}: {len(per_frame)} frames, {len(seen)} pairs deeper than {SEEN}')
    for p,v in sorted(seen.items(),key=lambda x:-max(x[1])[0]):
        d,f=max(v); print(f'OVERLAP {clip}: {p[0]} / {p[1]} worst {d:.3f} at frame {f}, past {SEEN} on {sum(x[0]>SEEN for x in v)} frames')

def exported(glb,stride):
    """The lowest point of every frame and the foot slip of the walk, on the file itself."""
    bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; S.render.fps=24
    bpy.ops.import_scene.gltf(filepath=glb)
    arm=[x for x in S.objects if x.type=='ARMATURE'][0]; ob=[x for x in S.objects if x.type=='MESH' and x.vertex_groups][0]
    ad=arm.animation_data_create()
    for t in list(ad.nla_tracks): ad.nla_tracks.remove(t)
    def posed():
        e=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); m=e.to_mesh(); r=[e.matrix_world@v.co for v in m.vertices]; e.to_mesh_clear(); return r
    ob.data.calc_loop_triangles(); print('GLB triangles',len(ob.data.loop_triangles),'bones',len(arm.data.bones),'materials',len(ob.data.materials))
    print('GLB vertex groups per vertex, most:',max(sum(g.weight>1e-3 for g in v.groups) for v in ob.data.vertices))
    names={g.index:g.name for g in ob.vertex_groups}
    soles=[i for i,v in enumerate(ob.data.vertices) if names[v.groups[0].group].endswith('_Foot')]
    for act in bpy.data.actions:
        ad.action=act; ad.action_slot=act.slots[0]; n=int(round(act.frame_range[1])); lows=[]; frames=[]
        for f in range(n+1):
            S.frame_set(f); v=posed(); frames.append(v); lows.append(min(p.z for p in v))
        print(f'LOWEST {act.name}: min {min(lows):.4f} at frame {lows.index(min(lows))}; per frame',' '.join(f'{x:.3f}' for x in lows))
        if act.name.startswith('walk'):
            travel=stride/n; drift=sorted(abs(now[i].x-was[i].x+travel) for was,now in zip(frames,frames[1:]) for i in soles if was[i].z<.006 and now[i].z<.006)
            print(f'SLIP walk: {len(drift)} sole samples, travel a frame {travel:.5f}, median slip {drift[len(drift)//2]:.5f}, 90th {drift[int(len(drift)*.9)]:.5f}, worst {drift[-1]:.5f}')
