"""Rig and animate the rigid-part Orc: everything is found by piece name and pivot.

  blender -b --factory-startup --python-exit-code 1 -P anim.py -- in.glb out.glb [overlaps.csv]
"""
import bpy,bmesh,os,sys,math
_here=os.path.dirname(os.path.abspath(__file__))
sys.path[:0]=[_here,os.path.dirname(_here)]; sys.dont_write_bytecode=True  # motion.py is one folder up
from motion import keys,gait,leg
import orc_checks
from mathutils import Vector as V,Matrix
from mathutils.bvhtree import BVHTree
args=sys.argv[sys.argv.index('--')+1:]; src,dst=args[:2]; csv=args[2] if len(args)>2 else os.devnull
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; S.render.fps=24
bpy.ops.import_scene.gltf(filepath=src); bpy.context.view_layer.update()
rad,cos,sin,pi=math.radians,math.cos,math.sin,math.pi
def T(v): return Matrix.Translation(v)
def R(d,a): return Matrix.Rotation(rad(d),4,a)
def about(p,m): return T(p)@m@T(-V(p))

# ---------------------------------------------------------------- pieces in world space
obs={o.name:o for o in S.objects if o.type=='MESH'}
PIV={n:o.matrix_world.translation.copy() for n,o in obs.items()}
for o in obs.values():
    o.data=o.data.copy(); o.data.transform(o.matrix_world)
for o in obs.values(): o.parent=None; o.matrix_world=Matrix()
for o in [o for o in S.objects if o.type!='MESH']: bpy.data.objects.remove(o)

def select(l,a):
    for x in S.objects: x.select_set(False)
    for x in l: x.select_set(True)
    bpy.context.view_layer.objects.active=a

# the skirt into its strips: every island its own piece and bone
def split_skirt():
    ob=obs.pop('skirt'); bm=bmesh.new(); bm.from_mesh(ob.data); bm.verts.ensure_lookup_table()
    top=list(range(len(bm.verts)))
    def f(a):
        while top[a]!=a: top[a]=top[top[a]]; a=top[a]
        return a
    at={}
    for v in bm.verts:
        j=at.setdefault(tuple(round(c,4) for c in v.co),v.index); top[f(v.index)]=f(j)
    for e in bm.edges: top[f(e.verts[0].index)]=f(e.verts[1].index)
    isl={}
    for v in bm.verts: isl.setdefault(f(v.index),set()).add(v.index)
    bm.free()
    def centre(ids): return sum((ob.data.vertices[i].co for i in ids),V())/len(ids)
    # the ring under the belts is the widest island; the others are strips, numbered round
    ring=max(isl,key=lambda k:len(isl[k]))
    order=sorted((k for k in isl if k!=ring),key=lambda k:math.atan2(centre(isl[k]).y,centre(isl[k]).x))
    names={ring:'skirt_ring'}; names.update({k:f'strip_{i:02d}' for i,k in enumerate(order)})
    for k,n in names.items():
        o=ob.copy(); o.data=ob.data.copy(); o.name=n; S.collection.objects.link(o)
        b=bmesh.new(); b.from_mesh(o.data); b.verts.ensure_lookup_table()
        bmesh.ops.delete(b,geom=[v for v in b.verts if v.index not in isl[k]],context='VERTS'); b.to_mesh(o.data); b.free()
        obs[n]=o; co=[v.co for v in o.data.vertices]; c=sum(co,V())/len(co); hi=max(p.z for p in co)
        up=[p for p in co if p.z>hi-.01]; PIV[n]=sum(up,V())/len(up) if n!='skirt_ring' else PIV['skirt']
    bpy.data.objects.remove(ob)
split_skirt()
STRIPS=sorted(n for n in obs if n.startswith('strip_'))
REST={n:[v.co.copy() for v in o.data.vertices] for n,o in obs.items()}
FACES={n:[list(p.vertices) for p in o.data.polygons] for n,o in obs.items()}

def closed(o):
    b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b,verts=b.verts,dist=1e-4)
    bmesh.ops.holes_fill(b,edges=[e for e in b.edges if len(e.link_faces)==1],sides=0)
    bmesh.ops.recalc_face_normals(b,faces=b.faces); b.verts.ensure_lookup_table(); b.verts.index_update()
    v=[x.co.copy() for x in b.verts]; f=[[x.index for x in q.verts] for q in b.faces]
    left=sum(1 for e in b.edges if len(e.link_faces)!=2); b.free()
    if left: print('NOT CLOSED',o.name,left)
    return v,f
SHUT={n:closed(o) for n,o in obs.items()}
def shut(D,n): return [D[n]@p for p in SHUT[n][0]]
PARTS={n:orc_checks.shells(*SHUT[n]) for n in SHUT}
def hits(D,a,b):
    va,vb=shut(D,a),shut(D,b)
    if BVHTree.FromPolygons(va,SHUT[a][1]).overlap(BVHTree.FromPolygons(vb,SHUT[b][1])): return True
    # a small shell (an ear, a knuckle) can sit wholly inside the other with no face crossing
    for x,y,n,m in((va,vb,a,b),(vb,va,b,a)):
        trees=[BVHTree.FromPolygons(y,g) for g in PARTS[m]]
        if any(orc_checks.inside(t,x[g[0][0]]) for g in PARTS[n] for t in trees): return True
    return False

def deep(D,a,b):
    """The overlap check's own measure for one pair."""
    return orc_checks.overlaps({n:(SHUT[n][0],SHUT[n][1],PARTS[n],False) for n in(a,b)},lambda n:shut(D,n))

# ---------------------------------------------------------------- rig
PARENT={'hips':'root','waist':'hips','chest':'waist','chest_armour':'chest','belts':'waist','head':'chest','skirt_ring':'hips'}
PARENT.update({n:'hips' for n in STRIPS})
for s in 'LR':
    PARENT.update({f'upper_arm_{s}':'chest',f'forearm_{s}':f'upper_arm_{s}',f'fist_{s}':f'forearm_{s}',f'shoulder_plate_{s}':f'upper_arm_{s}',
                   f'thigh_{s}':'hips',f'shin_{s}':f'thigh_{s}',f'foot_{s}':f'shin_{s}'})
PARENT.update(club='fist_R',shield='forearm_L')
missing=set(obs)^set(PARENT); assert not missing,f'pieces and rig differ: {missing}'
ad=bpy.data.armatures.new('rig'); arm=bpy.data.objects.new('OrcRig',ad); S.collection.objects.link(arm)
select([arm],arm); bpy.ops.object.mode_set(mode='EDIT')
def bone(n):
    if n in ad.edit_bones: return ad.edit_bones[n]
    b=ad.edit_bones.new(n); h=V() if n=='root' else PIV[n]; b.head=h; b.tail=h+V((0,0,.05))
    if n!='root': b.parent=bone(PARENT[n])
    return b
for n in PARENT: bone(n)
bpy.ops.object.mode_set(mode='OBJECT')
RL={b.name:b.matrix_local.copy() for b in ad.bones}
for pb in arm.pose.bones: pb.rotation_mode='QUATERNION'

# ---------------------------------------------------------------- the pose
HIP={s:PIV[f'thigh_{s}'] for s in 'LR'}; KNEE={s:PIV[f'shin_{s}'] for s in 'LR'}; ANK={s:PIV[f'foot_{s}'] for s in 'LR'}
WR=PIV['fist_R']; WL=PIV['fist_L']
def centre(n): lo=[min(p[i] for p in REST[n]) for i in range(3)]; hi=[max(p[i] for p in REST[n]) for i in range(3)]; return (V(lo)+V(hi))/2
SHC=centre('shield'); TIP=max(REST['club'],key=lambda p:p.x); CLUB_AXIS=(V((TIP.x,WR.y,WR.z))-WR).normalized()
SOLE=[p for p in REST['foot_L']]; HEEL=min(p.x for p in SOLE)-ANK['L'].x; TOE=max(p.x for p in SOLE)-ANK['L'].x

def moved(D,n): return [D[n]@p for p in REST[n]]
def lowest(D,names): return min(p.z for n in names for p in moved(D,n))

D0=dict(dx=0,dy=0,dz=-.012,hp=2,hyw=0,hr=0,cp=4,cy=0,cr=0,np=0,ny=0,   # body; np, ny the head in the world
        rp=-8,ra=7,ry=0,re=-24,club=34,cw=-6,ground=0,                  # club arm
        lp=-26,la=4,ly=-20,le=-58,sy=-4,sp=4,sox=.085,soy=-.02,soz=.02,  # shield arm and shield
        plL=0,plR=0,drop_shield=0,pauls=0,
        lfx=.02,lfz=0,lfp=0,rfx=-.02,rfz=0,rfp=0,lfy=0,rfy=0)

def solve(p,feet=None,extra=None):
    D={'root':Matrix()}
    D['hips']=T((p['dx'],p['dy'],p['dz']))@about(PIV['hips'],R(p['hyw'],'Z')@R(p['hr'],'X')@R(p['hp'],'Y'))
    D['waist']=D['hips']@about(PIV['waist'],R(p['cy']*.5,'Z')@R(p['cp']*.5,'Y')@R(p['cr']*.5,'X'))
    D['chest']=D['waist']@about(PIV['chest'],R(p['cy']*.5,'Z')@R(p['cp']*.5,'Y')@R(p['cr']*.5,'X'))
    D['chest_armour']=D['chest']; D['belts']=D['waist']; D['skirt_ring']=D['hips']
    # the head is keyed in the world: it stays steady over a turning body
    neck=D['chest']@PIV['head']
    D['head']=T(neck)@R(p['ny']+.5*p['cy'],'Z')@R(p['np'],'Y')@T(-PIV['head'])
    for s,k,sd in(('L','l',1),('R','r',-1)):
        u=f'upper_arm_{s}'; f=f'forearm_{s}'; h=f'fist_{s}'
        # the arm swings out further until it is clear of the head and of its own plate
        n=f'shoulder_plate_{s}'
        for wide in range(0,41,4):
            turn=R(sd*p[k+'y'],'Z')@R(p[k+'p'],'Y')@R(sd*(p[k+'a']+wide),'X')
            D[u]=D['chest']@about(PIV[u],turn); D[f]=D[u]@about(PIV[f],R(p[k+'e'],'Y')); D[h]=D[f]
            # the plate rides the shoulder, takes only part of the arm's swing, and lifts off
            # outwards and up far enough to miss the head
            part=Matrix().to_quaternion().slerp(turn.to_quaternion(),.3).to_matrix().to_4x4()
            base=D['chest']@about(PIV[u],part@R(sd*p['pl'+s]*.25,'X'))
            out=(D['chest'].to_3x3()@V((0,sd,0))).normalized()
            for k2 in range(0,22):
                D[n]=T(out*(.004*k2+p['pl'+s]*.0005)+V((0,0,.0012*k2+p['pl'+s]*.0007)))@base
                if not (hits(D,n,'head') or max(deep(D,n,'head').values(),default=0)>.008): break
            if not (hits(D,u,'head') or hits(D,f,'head') or hits(D,n,'head') or max(deep(D,n,'head').values(),default=0)>.008): break
    # the fist turns so the club lies where the clip says, in the world
    wr=D['forearm_R']@WR
    def club_turn(pitch):
        want=V((cos(rad(pitch))*cos(rad(p['cw'])),cos(rad(pitch))*sin(rad(p['cw'])),-sin(rad(pitch))))
        now=(D['forearm_R'].to_3x3()@CLUB_AXIS).normalized()
        return T(wr)@now.rotation_difference(want).to_matrix().to_4x4()@T(-wr)@D['forearm_R']
    pitch=p['club']
    if p['ground']>0:
        a=-30.0
        while a<89 and min((club_turn(a)@v).z for v in REST['club'])>.004: a+=1.5
        pitch=pitch+(a-pitch)*p['ground']
    # a swing that passes under the floor on its way up is carried on until it clears
    for d in [0]+[k*s for k in range(2,120,2) for s in(1,-1)]:
        if min((club_turn(pitch+d)@v).z for v in REST['club'])>=-.001: pitch+=d; break
    D['fist_R']=D['club']=club_turn(pitch)
    # a club that would cut its own upper arm turns about the wrist until it clears
    for k2 in [0]+[k*s for k in range(8,65,8) for s in(-1,1)]:
        turned=T(wr)@R(k2,'Z')@T(-wr)@D['club']
        if not hits(dict(D,club=turned),'club','upper_arm_R'): D['fist_R']=D['club']=turned; break
    wl=D['fist_L']@WL
    yawm=R(p['hyw']+p['cy'],'Z')
    at=wl+yawm@V((p['sox'],p['soy'],p['soz']))
    D['shield']=T(at)@R(p['sy'],'Z')@R(p['sp'],'Y')@R(-90,'Z')@T(-SHC)
    for i,(s,k) in enumerate((('L','l'),('R','r'))):
        hip=D['hips']@HIP[s]
        if feet: x,z,fp=feet[i]; y=ANK[s].y
        else: x,z,fp,y=p[k+'fx'],ANK[s].z+p[k+'fz'],p[k+'fp'],ANK[s].y+p[k+'fy']
        target=V((x,y,z))
        dy,dz=target.y-hip.y,target.z-hip.z
        roll=math.degrees(math.atan2(dy,-dz)); down=math.hypot(dy,dz)
        rest=((HIP[s].x,HIP[s].z),(KNEE[s].x,KNEE[s].z),(ANK[s].x,ANK[s].z))
        th,cf,_=leg((hip.x,hip.z),(target.x,hip.z-down),fp,rest)
        D[f'thigh_{s}']=T(hip)@R(roll,'X')@R(th,'Y')@T(-HIP[s])
        D[f'shin_{s}']=D[f'thigh_{s}']@about(KNEE[s],R(cf,'Y'))
        D[f'foot_{s}']=T(target)@R(fp,'Y')@T(-ANK[s])
    for n in STRIPS: D[n]=D['hips']
    if extra: extra(p,D)
    return D

# ---------------------------------------------------------------- the skirt: thighs push the strips
def strip_frame(n):
    c=centre(n); out=V((c.x,c.y,0)).normalized(); return out,V((0,0,-1)).cross(out).normalized()
SF={n:strip_frame(n) for n in STRIPS}
def strip_pose(D,n,a):
    out,axis=SF[n]; return D['hips']@about(PIV[n],Matrix.Rotation(rad(a),4,axis))
def strip_clear(D,n,trees):
    v=moved(D,n)
    if min(p.z for p in v)<.004: return False
    t=BVHTree.FromPolygons(shut(D,n),SHUT[n][1])
    return not any(t.overlap(o) for o in trees)
def skirt(poses,params,loop):
    need={n:[] for n in STRIPS}
    for D,p in zip(poses,params):
        trees=[BVHTree.FromPolygons(shut(D,m),SHUT[m][1]) for m in('thigh_L','thigh_R','shin_L','shin_R','foot_L','foot_R')]
        lean=p['hp']
        for n in STRIPS:
            # hanging straight down, then as far out as the leg asks
            base=max(-6.0,min(75.0,lean*SF[n][0].x))
            found=None
            for k in range(0,29):
                a=base+4*k
                D[n]=strip_pose(D,n,a)
                if strip_clear(D,n,trees): found=a; break
            need[n].append(base if found is None else found)
    N=len(poses)
    for n in STRIPS:
        a=need[n]; out=a[:]
        for _ in range(3 if loop else 1):
            prev=out[-2] if loop else out[0]
            for f in range(N):
                ahead=a[(f+1)%(N-1)] if loop else a[min(N-1,f+1)]
                # opens a frame early, falls back slowly
                prev=max(a[f],.5*(prev+ahead) if ahead>prev else prev-(prev-a[f])*.3); out[f]=prev
        if loop: out[-1]=out[0]
        for f,D in enumerate(poses): D[n]=strip_pose(D,n,out[f])

# ---------------------------------------------------------------- clips
CELLS=.57; HEIGHT=1.2*1.3
TOP=max(p.z for v in REST.values() for p in v)-min(p.z for v in REST.values() for p in v)
STRIDE=CELLS*TOP/HEIGHT; DUTY=.62; WALK=48
def walk_feet(f):
    u=f/WALK
    return [gait(u+o,STRIDE,DUTY,.085,ANK['L'].z,HEEL,TOE,-10,20) for o in(0,.5)]
def walk(f):
    u=f/WALK; c=lambda lag=0,k=1:cos(2*pi*k*(u-lag/WALK)); s=lambda lag=0,k=1:sin(2*pi*k*(u-lag/WALK))
    bob=cos(4*pi*(u-.075))
    p=dict(D0,dz=-.033-.016*bob,dy=.042*sin(2*pi*(u-.06)),hr=-6*sin(2*pi*(u-.06)),hyw=-11*c(1),cy=15*c(2),
        hp=2+2*c(2,2),cp=6+3*c(5,2),cr=8*sin(2*pi*(u-.1)),np=5+2.5*c(7,2),ny=1.5*s(6),
        rp=-6-17*c(5),re=-22-10*c(8),ra=8+2*c(6,2),club=36+8*c(9),cw=-8,
        lp=-27+5*c(5),le=-60+5*c(7,2),sy=-4+5*c(5),sp=4+3*c(8,2),soz=.02+.008*c(6,2),
        plL=3+6*max(0,c(8,2)),plR=3+6*max(0,c(9,2)))
    return p,walk_feet(f)

def keyed(K):
    def at(f):
        p=keys(K,f,D0)
        return p,None
    return at
# attack: a dip, the club hoisted behind the head, held, down on the ground at 20, a heavy way back
SET=dict(lfx=.09,rfx=-.075)
READY=dict(SET)
DIP=dict(SET,dz=-.045,dx=.01,hp=8,cp=12,cy=10,np=10,rp=16,re=-30,ra=12,club=55,lp=-30,sy=-2)
WIND=dict(SET,dz=-.022,dx=-.04,hp=-6,cp=-12,cy=-26,np=-4,ny=-4,rp=-152,ra=-24,ry=0,re=-40,club=232,cw=-6,lp=-42,la=8,le=-55,ly=-8,sy=14,sox=.11,plR=18,plL=2)
HELD=dict(WIND,dx=-.05,cp=-16,cy=-28,rp=-162,re=-55,club=244,lp=-46,plR=20)
BLOW=dict(SET,dz=-.085,dx=.055,hp=17,cp=25,cy=20,np=17,rp=-78,ra=10,ry=8,re=-6,club=40,cw=2,ground=1,lp=-6,la=20,le=-46,ly=-6,sy=34,sox=.07,soy=.04,plL=10,plR=14)
CRUSH=dict(BLOW,dz=-.095,hp=19,cp=29,cy=23,np=23,rp=-72,re=-4,plL=20,plR=24)
REB=dict(BLOW,dz=-.078,hp=16,cp=23,np=12,rp=-80,re=-12,plL=2,plR=4)
HEAVE=dict(SET,dz=-.05,hp=8,cp=12,cy=4,np=14,rp=-34,re=-30,club=58,ground=0,lp=-22,le=-55,sy=4)
OVER=dict(SET,dz=-.006,cp=0,np=1,rp=-2,re=-20,club=28)
K=[(0,READY,'s'),(6,DIP,'s'),(9,dict(DIP,rp=-60,ra=26,re=-45,club=140,cw=-38,cp=2,cy=-10),'s'),(13,WIND,'out'),(17,HELD,'s'),(20,BLOW,'hit'),(22,CRUSH,'out'),(24,REB,'s'),(28,REB,'s'),(33,HEAVE,'s'),(37,OVER,'s'),(40,READY,'s')]
attack=keyed(K)
JOLT=dict(dx=-.035,dz=-.028,hp=-5,cp=-11,cy=9,np=-16,ny=7,rp=10,ra=17,re=-34,club=20,lp=-44,le=-66,la=9,sy=8,sp=-10,plL=17,plR=17)
BACK=dict(dx=.008,dz=-.018,hp=4,cp=10,cy=-2,np=10,rp=-14,re=-22,lp=-24,sp=7,plL=-2,plR=-2)
hit=keyed([(0,{},'s'),(2,JOLT,'out'),(3,dict(JOLT,np=-10,plL=10,plR=12),'s'),(6,BACK,'s'),(8,dict(D0,cp=3,np=-2),'s'),(10,{},'s')])

# die: the shield drops flat first, the knees fold, the body goes forward onto its jaw
ROCK=dict(dx=-.03,dz=-.02,hp=-6,cp=-10,cy=8,np=-18,ny=5,rp=8,ra=16,re=-30,lp=-52,la=16,le=-35,sy=20,drop_shield=.3,plL=8,plR=8,lfx=.04,rfx=-.03)
LETGO=dict(dx=-.015,dz=-.06,hp=4,cp=6,np=6,rp=-4,ra=18,re=-20,club=45,lp=-30,la=22,le=-20,drop_shield=1,lfx=.04,rfx=-.03)
KNEES=dict(LETGO,dx=-.02,dz=-.135,hp=20,cp=16,np=20,ny=4,rp=-16,re=-30,ra=24,la=28,lp=-18,club=30,cw=-30,pauls=.05,lfx=-.02,rfx=-.09,lfz=.0,rfz=.0,lfp=10,rfp=24)
FALL=dict(KNEES,dx=.03,dz=-.21,hp=50,cp=22,np=30,rp=-78,re=-28,ra=34,lp=-78,la=38,le=-30,club=8,cw=-35,pauls=.3,plL=20,plR=20,lfx=-.13,rfx=-.18,lfz=-.012,rfz=-.012,lfp=40,rfp=50)
DOWN=dict(FALL,dx=.07,dz=-.275,hp=68,cp=14,np=30,ny=8,rp=-140,re=-24,ra=40,lp=-136,la=44,le=-26,club=4,cw=-45,pauls=.8,lfx=-.2,rfx=-.22,lfz=-.02,rfz=-.02,lfp=62,rfp=68,lfy=.015,rfy=-.015)
BOUNCE=dict(DOWN,dz=-.24,hp=61,np=18,re=-34,le=-36,pauls=.95)
LIE=dict(DOWN,hp=70,cp=14,np=34,ny=11,pauls=1)
K=[(0,{},'s'),(3,ROCK,'out'),(6,LETGO,'s'),(9,KNEES,'in'),(12,FALL,'in'),(15,DOWN,'in'),(17,BOUNCE,'out'),(19,LIE,'in'),(22,dict(LIE,dz=-.255,np=27),'out'),(25,LIE,'s'),(30,LIE,'s')]
def flat_shield():
    return T((.40,.56,.022))@R(14,'Z')@R(90,'X')@T(-SHC)
def plate_down(sd):
    n=f'shoulder_plate_{"L" if sd>0 else "R"}'; c=centre(n)
    m=T((.10,sd*.57,.2))@R(sd*12,'Z')@R(-sd*62,'X')@T(-c)
    return T((0,0,-min((m@p).z for p in REST[n])))@m
def mix(a,b,t,hop=0.0):
    la,qa,_=a.decompose(); lb,qb,_=b.decompose()
    return Matrix.LocRotScale(la.lerp(lb,t)+V((0,0,hop*sin(pi*min(1,t)))),qa.slerp(qb,t),None)
def die(f):
    p=keys(K,f,D0)
    p['drop_shield']=min(1.0,(f/6.0)**2); return p,None
LOOSE=('shield','shoulder_plate_L','shoulder_plate_R')
def die_extra(f):
    def fn(p,D):
        for s in 'LR': pass
        # the legs and the rest of him each stop on the ground; once down he lies on it
        legs=[n for n in REST if n.startswith(('foot_','shin_','thigh_'))]
        body=[n for n in REST if n not in LOOSE and n not in legs and not n.startswith('strip_')]
        low=lowest(D,body)
        lift=-low if low<0 else (-low*min(1,(f-13)/2) if f>13 and f not in(17,18) else 0)
        if lift:
            for b in D:
                if b!='root' and b not in legs: D[b]=T((0,0,lift))@D[b]
        low=lowest(D,legs)
        if low<0:
            for b in legs: D[b]=T((0,0,-low))@D[b]
        t=p['drop_shield']
        D['shield']=mix(D['shield'],flat_shield(),t)
        if f in(7,8): D['shield']=T((0,0,.035 if f==7 else .012))@D['shield']
        k=p['pauls']
        for s,sd in(('L',1),('R',-1)):
            n=f'shoulder_plate_{s}'
            if k>0:
                kk=max(0,(k-.05)/.95); D[n]=mix(D[n],plate_down(sd),kk,.1)
            # they land, then rock on an edge and lie still
            since=f-(18 if sd>0 else 19)
            if since>0 and f<30:
                rock=22*math.exp(-since/4.5)*abs(sin(since*pi/4))
                c0=D[n]@centre(n); D[n]=T(c0)@R(sd*rock,'X')@T(-c0)@D[n]
        # the club arm comes down until it rests on the ground
        arm_r=('upper_arm_R','forearm_R','fist_R','club'); w=max(0,min(1,(f-12)/5))
        if w:
            sh=D['chest']@PIV['upper_arm_R']; along=D['fist_R']@WR-sh; axis=along.cross(V((0,0,-1))).normalized()
            for k2 in range(0,60):
                turn=T(sh)@Matrix.Rotation(rad(k2*w),4,axis)@T(-sh)
                if min((turn@q).z for m in arm_r for q in moved(D,m))<=.001: break
            for m in arm_r: D[m]=turn@D[m]
        for n in LOOSE:
            z=lowest(D,[n])
            if z<0: D[n]=T((0,0,-z))@D[n]
    return fn

CLIPS={'walk':(WALK,walk),'attack':(40,attack),'hit':(10,hit),'die':(30,die)}
acts={}; all_poses={}
for name,(n,fn) in CLIPS.items():
    poses=[]; params=[]
    for f in range(n+1):
        p,feet=fn(f)
        D=solve(p,feet,die_extra(f) if name=='die' else None)
        if name!='die':
            # nothing under the road
            low=lowest(D,['club','shield'])
            if low<0 and name!='walk': D['shield']=T((0,0,max(0,-lowest(D,['shield']))))@D['shield']
        poses.append(D); params.append(p)
    skirt(poses,params,name=='walk')
    all_poses[name]=poses
    arm.animation_data_create(); arm.animation_data.action=None; last={}
    for f,D in enumerate(poses):
        for b,m in D.items():
            if b=='root': continue
            par=D[PARENT[b]]; local=RL[b].inverted()@par.inverted()@m@RL[b]
            loc,rot,_=local.decompose()
            if b in last and rot.dot(last[b])<0: rot.negate()
            last[b]=rot.copy(); pb=arm.pose.bones[b]; pb.location=loc; pb.rotation_quaternion=rot
            pb.keyframe_insert('location',frame=f); pb.keyframe_insert('rotation_quaternion',frame=f)
    a=arm.animation_data.action; a.name=name; acts[name]=a
    print('CLIP',name,n,'frames',round(n/24,3),'s')

# ---------------------------------------------------------------- overlaps, every frame
def pair(a,b): return frozenset((a,b))
ON=set()
for b,p in PARENT.items():
    if p!='root': ON.add(pair(b,p))
TRUNK=['hips','waist','chest','chest_armour','belts','skirt_ring']
ON|={pair(a,b) for a in TRUNK for b in TRUNK if a!=b}
ON|={pair(a,b) for a in STRIPS for b in STRIPS+TRUNK if a!=b}
for s in 'LR':
    ON|={pair(*x) for x in((f'thigh_{s}','skirt_ring'),(f'thigh_{s}','hips'),(f'upper_arm_{s}','chest_armour'),(f'upper_arm_{s}','chest'),
        (f'shoulder_plate_{s}','chest_armour'),(f'shoulder_plate_{s}','chest'),(f'thigh_{s}',f'foot_{s}'),
        (f'shin_{s}','hips'),(f'shin_{s}','skirt_ring'),(f'shin_{s}','waist'),(f'thigh_{s}','waist'),(f'thigh_{s}','belts'))}
ON|={pair('head','chest'),pair('head','chest_armour'),pair('shield','fist_L'),pair('shield','forearm_L'),pair('club','fist_R'),pair('club','forearm_R')}
orc_checks.JOINTS=ON
with open(csv,'w') as out:
    out.write('clip,frame,part,other,depth\n')
    pieces={n:(SHUT[n][0],SHUT[n][1],orc_checks.shells(*SHUT[n]),False) for n in REST}
    rest_found=orc_checks.overlaps(pieces,lambda n:SHUT[n][0])
    orc_checks.report_overlaps('rest',[rest_found],out)
    for name,poses in all_poses.items():
        orc_checks.report_overlaps(name,[orc_checks.overlaps(pieces,lambda n,D=D:shut(D,n)) for D in poses],out)

# ---------------------------------------------------------------- one mesh and the export
for n,o in obs.items():
    o.vertex_groups.clear(); o.vertex_groups.new(name=n).add(list(range(len(o.data.vertices))),1,'REPLACE')
S.frame_set(0); arm.animation_data.action=None
for pb in arm.pose.bones: pb.location=(0,0,0); pb.rotation_quaternion=(1,0,0,0)
meshes=list(obs.values()); select(meshes,meshes[0]); bpy.ops.object.join(); o=meshes[0]; o.name='orc'; o.data.name='orc'
mats=o.data.materials
if len({m.name.split('.')[0] for m in mats})==1:
    for q in o.data.polygons: q.material_index=0
    while len(mats)>1: mats.pop(index=1)
o.parent=arm; o.modifiers.new('rig','ARMATURE').object=arm
o.data.calc_loop_triangles(); print('TOTAL tris',len(o.data.loop_triangles),'bones',len(ad.bones),'materials',len(mats),'stride model',round(STRIDE,4),'cells',CELLS)
for name,a in acts.items():
    tr=arm.animation_data.nla_tracks.new(); tr.name=name; z=tr.strips.new(name,0,a); z.action_slot=a.slots[0]
bpy.ops.export_scene.gltf(filepath=dst,export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_optimize_animation_size=True)
