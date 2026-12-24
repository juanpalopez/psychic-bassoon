"""The Scrap Goblin (#157): low-poly body, rig, hooked scraper and four clips.

The body is a Tripo HD model made from the owner's character art (front, left and back views in a
T-pose, empty hands). This script cuts it down, bakes its colours into one map, rigs it, builds
the scraper from its picture and keys the clips walk, attack, hit and die at 24 fps (`motion.py`
plants the feet and sets the timing). The inputs
stay out of the repo (the art is the owner's): body.glb, and an art folder with scraper.png.

  blender -b --factory-startup --python-exit-code 1 --python unit_goblin.py -- \\
      body.glb art_folder scrap_goblin.glb 1450 512

It prints, per clip, the worst edge stretch, the scraper's overlaps with the body (all 0) and
its lowest point. In the game `FoeClips` (godot/render/foe_clips.gd) turns the clips into a pose
texture, so the whole crowd is one MultiMesh.
"""
import bpy,bmesh,os,sys,math,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode=True
from motion import keys,leg,foot,gait
from mathutils import Vector,Quaternion,Matrix
from mathutils.bvhtree import BVHTree
from mathutils.geometry import tessellate_polygon
hd,art,dst,TOTAL,TEX=sys.argv[sys.argv.index('--')+1:]; TOTAL=int(TOTAL); TEX=int(TEX)
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; S.render.fps=24; S.render.engine='CYCLES'; S.cycles.samples=1; S.view_settings.view_transform='Standard'
X_,Y_,Z_=Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1)); sin,cos,rad,pi=math.sin,math.cos,math.radians,math.pi
def only(ob):
    for x in bpy.data.objects: x.select_set(False)
    ob.select_set(True); bpy.context.view_layer.objects.active=ob
def ss(a,b,x): t=min(1,max(0,(x-a)/(b-a))); return t*t*(3-2*t)
def mat(name,img,uv):
    m=bpy.data.materials.new(name); m.use_nodes=True; n=m.node_tree; n.nodes.clear(); N=n.nodes.new
    u=N('ShaderNodeUVMap'); u.uv_map=uv; t=N('ShaderNodeTexImage'); t.image=img; e=N('ShaderNodeEmission'); q=N('ShaderNodeOutputMaterial')
    n.links.new(u.outputs[0],t.inputs[0]); n.links.new(t.outputs[0],e.inputs[0]); n.links.new(e.outputs[0],q.inputs[0]); return m
def target(ob,img):
    for m in ob.data.materials: t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=img; t.select=True; m.node_tree.nodes.active=t
def unwrap(ob,name,margin):
    only(ob); l=ob.data.uv_layers.new(name=name); ob.data.uv_layers.active=l; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=rad(60),island_margin=margin); bpy.ops.object.mode_set(mode='OBJECT')
# body
bpy.ops.import_scene.gltf(filepath=hd); H=[x for x in bpy.data.objects if x.type=='MESH'][0]; img=[n.image for n in H.data.materials[0].node_tree.nodes if n.type=='TEX_IMAGE'][0]
bm=bmesh.new(); bm.from_mesh(H.data); bm.transform(H.matrix_world); lo=min(v.co.z for v in bm.verts); bm.transform(Matrix.Translation((0,0,-lo))); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); hm=bpy.data.meshes.new('hd'); bm.to_mesh(hm); bm.free()
for x in list(bpy.data.objects): bpy.data.objects.remove(x)
hh=bpy.data.objects.new('hd',hm); S.collection.objects.link(hh); hm.materials.clear(); hm.materials.append(mat('hd',img,hm.uv_layers[0].name))
o=bpy.data.objects.new('goblin',hm.copy()); S.collection.objects.link(o); only(o); me=o.data
def cut(test,n):
    for x in me.vertices: x.select=False
    for x in me.edges: x.select=False
    c=0
    for q in me.polygons: q.select=test(q.center); c+=q.select
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_mode(type='FACE'); bpy.ops.mesh.decimate(ratio=n/c); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.quads_convert_to_tris(); bpy.ops.object.mode_set(mode='OBJECT')
isH=lambda c:c.z>.584; N=(TOTAL-66)*1.47; cut(lambda c:not isH(c),int(N*.60)); cut(isH,int(N*.40))
while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
unwrap(o,'src',.004); bt=bpy.data.images.new('bodytex',2048,2048); me.materials.clear(); me.materials.append(mat('body',bt,'src')); target(o,bt)
only(o); hh.select_set(True); bk=S.render.bake; bk.use_selected_to_active=True; bk.cage_extrusion=.02; bk.max_ray_distance=.06; bk.margin=8; bpy.ops.object.bake(type='EMIT'); bk.use_selected_to_active=False; bpy.data.objects.remove(hh)
W=[v.co.copy() for v in me.vertices]; print('BODY',len(me.polygons))
# rig
def mx(f): r=[w.x for w in W if f(w)]; return (min(r)+max(r))/2
def mz(f): r=[w.z for w in W if f(w)]; return (min(r)+max(r))/2
ax=mx(lambda w:abs(w.y)>.27 and w.z>.4); az=mz(lambda w:abs(w.y)>.27 and .4<w.z<.62); kx=mx(lambda w:.15<w.z<.22); print('AXES',round(ax,3),round(az,3),round(kx,3))
J={'Root':((0,0,0),None),'Pelvis':((0,0,.37),'Root'),'Spine':((0,0,.42),'Pelvis'),'Head':((0,0,.585),'Spine')}
J.update({'Hood':((-.02,0,.78),'Head'),'L_Ear':((-.06,.17,.75),'Head'),'R_Ear':((-.06,-.17,.75),'Head')})
for s,k in(('L_',1),('R_',-1)): J.update({s+'Upperarm':((ax,k*.115,az),'Spine'),s+'Forearm':((ax,k*.25,az),s+'Upperarm'),s+'Thigh':((kx,k*.068,.36),'Pelvis'),s+'Calf':((kx,k*.105,.232),s+'Thigh'),s+'Foot':((kx,k*.12,.125),s+'Calf')})
ad=bpy.data.armatures.new('rig'); arm=bpy.data.objects.new('GoblinRig',ad); S.collection.objects.link(arm); only(arm); bpy.ops.object.mode_set(mode='EDIT')
for n,(h,p) in J.items(): b=ad.edit_bones.new(n); b.head=h; b.tail=Vector(h)+Vector((0,0,.05)); b.parent=ad.edit_bones[p] if p else None
bpy.ops.object.mode_set(mode='OBJECT')
def weights(w):
    y=abs(w.y); s='L_' if w.y>0 else 'R_'
    if y>.112 and .43<w.z<(.65 if y>.2 else .592) and not(y<.14 and w.z<.49): 
        a=ss(.112,.135,y); b=ss(.235,.262,y); return {'Spine':1-a,s+'Upperarm':a*(1-b),s+'Forearm':b}
    if isH(w):
        e=ss(.17,.23,y) if w.z<.9 else 0; h=ss(.8,.93,w.z)*(1-ss(0,.1,w.x))
        return {'Head':1-e,s+'Ear':e} if e>0 else {'Head':1-h,'Hood':h}
    if w.z>.43: return {'Spine':1}
    if w.z>.385: return {'Pelvis':1}
    ly=.068+(.36-w.z)*.29; leg=math.hypot(w.x-kx,y-ly)
    if w.z>.226:
        if leg<.046 and w.z<.33: return {s+'Thigh':1}
        k=.75*(1-ss(.22,.38,w.z)); l=ss(-.05,.05,w.y); return {'Pelvis':1-k,'L_Thigh':k*l,'R_Thigh':k*(1-l)}
    if y<.055 and w.z>.14: k=.75; l=ss(-.05,.05,w.y); return {'Pelvis':1-k,'L_Thigh':k*l,'R_Thigh':k*(1-l)}
    f=1-ss(.118,.138,w.z); return {s+'Calf':1-f,s+'Foot':f}
for n in J: o.vertex_groups.new(name=n)
for i,w in enumerate(W):
    q=sorted(((v,n) for n,v in weights(w).items() if v>1e-3),reverse=True)[:2]; t=sum(v for v,_ in q)
    for v,n in q: o.vertex_groups[n].add([i],v/t,'REPLACE')
o.parent=arm; md=o.modifiers.new('rig','ARMATURE'); md.object=arm
RW={b.name:b.matrix_local.to_quaternion() for b in ad.bones}
for pb in arm.pose.bones: pb.rotation_mode='QUATERNION'
def turn(bn,f,*rots):
    q=Quaternion()
    for a,g in rots: q=Quaternion(a,rad(g))@q
    pb=arm.pose.bones[bn]; pb.rotation_quaternion=RW[bn].inverted()@q@RW[bn]
    if f is not None: pb.keyframe_insert('rotation_quaternion',frame=f)
def ev():
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); m=e.to_mesh(); r=[v.co.copy() for v in m.vertices]; e.to_mesh_clear(); return r
# the pose the scraper is built on
for bn,rots in(('Pelvis',((Y_,4.8),)),('Spine',((Y_,11.2),)),('Head',((Y_,-12),)),('R_Upperarm',((X_,58),(Y_,-22))),('R_Forearm',((Z_,52),)),('L_Upperarm',((X_,-58),(Y_,10))),('L_Forearm',((Z_,-34),))): turn(bn,None,*rots)
bpy.context.view_layer.update(); D=lambda n:arm.pose.bones[n].matrix@ad.bones[n].matrix_local.inverted(); NR=D('R_Forearm').copy()
# the legs: bone lengths, and the sole around the ankle
REST=[(J['L_'+n][0][0],J['L_'+n][0][2]) for n in('Thigh','Calf','Foot')]; ANKLE=REST[2][1]
HEEL=min(w.x for w in W if w.z<.03)-kx; TOE=max(w.x for w in W if w.z<.03)-kx
# the walk's stride: cells on the board (`FoesView.MODELS`) to model metres at the drawn size
CELLS=.53; TALL=.8*1.3; STRIDE=CELLS*max(w.z for w in W)/TALL; DUTY=.45; WALK=16
D0=dict(drop=-.04,sx=0,sy=0,ln=22,yw=0,hn=-16,hr=6,hy=0,hood=0,el=0,er=0,ra=60,rs=-24,re=50,la=56,ls=8,le=-36,lx=.04,lz=0,lp=0,rx=-.05,rz=0,rp=0,tip=0,roll=0)
def pose(f,feet=None,**k):
    p=dict(D0,**k)
    # feet: the two ankles (x from under the hip, z, pitch); keyed clips give the flat sole instead
    if feet is None: feet=[(x[0],x[1],p[s+'p']) for s in 'lr' for x in [foot(p[s+'x'],p[s+'p'],ANKLE,HEEL,TOE,p[s+'z'])]]
    turn('Root',f,(X_,p['roll']),(Y_,p['tip'])); rt=arm.pose.bones['Root']; rt.location=RW['Root'].inverted()@Vector((p['sx'],p['sy'],p['drop']))
    turn('Pelvis',f,(Y_,p['ln']*.3),(Z_,-p['yw']*.3)); turn('Spine',f,(Y_,p['ln']*.7),(Z_,p['yw']*1.3)); turn('Head',f,(X_,p['hr']),(Y_,p['hn']),(Z_,p['hy']))
    turn('Hood',f,(Y_,p['hood'])); turn('L_Ear',f,(X_,-p['el'])); turn('R_Ear',f,(X_,p['er']))
    turn('R_Upperarm',f,(X_,p['ra']),(Y_,p['rs'])); turn('R_Forearm',f,(Z_,p['re'])); turn('L_Upperarm',f,(X_,-p['la']),(Y_,p['ls'])); turn('L_Forearm',f,(Z_,p['le']))
    bpy.context.view_layer.update(); base=p['tip']+p['ln']*.3
    for S_,(x,z,pitch) in zip(('L_','R_'),feet):
        h=arm.pose.bones[S_+'Thigh'].head; th,kn,ft=leg((h.x,h.z),(kx+x,z),pitch,REST)
        turn(S_+'Thigh',f,(Y_,th-base)); turn(S_+'Calf',f,(Y_,kn)); turn(S_+'Foot',f,(Y_,ft))
    bpy.context.view_layer.update(); lo=min(v.z for v in ev())
    if lo<0: rt.location+=RW['Root'].inverted()@Vector((0,0,-lo))
    if f is not None: rt.keyframe_insert('location',frame=f)
acts={}
def clip(name,n,fn):
    arm.animation_data_create(); arm.animation_data.action=None
    for f in range(n+1): pose(f,**fn(f))
    a=arm.animation_data.action; a.name=name; acts[name]=(a,n)
# walk: a hunched scurry. Contact at 0 (left) and 8 (right): even frames, the only ones 12 a second shows, a dip on each, the body over the
# standing foot; the free arm swings wide, the scraper drags low; head, ears, hood come late.
def walk(f):
    u=f/WALK; w=lambda lag,k=1:cos(2*pi*k*(u-lag/WALK))
    feet=[gait(u+o,STRIDE,DUTY,.075,ANKLE,HEEL,TOE,-12,28) for o in(0,.5)]
    return dict(feet=feet,drop=-.047+.017*cos(4*pi*(u-DUTY/2))-.005*w(0),sy=.016*sin(2*pi*u+.15),
        ln=24+4*w(1,2),yw=9*w(0),hy=-7*w(2),hn=-18+5*w(3,2),hr=7+5*sin(2*pi*(u-.1)),hood=9*w(4,2)-3,el=12*w(4,2),er=9*w(5,2),
        ls=4+40*w(1),le=-38-20*w(3),la=52-6*w(1),rs=-16-9*w(2),ra=57+3*w(2,2),re=50+7*w(4))
clip('walk',WALK,walk)
# attack: a dip, the scraper hauled back and held, then down on frame 10 (`STRIKE_AT`), the
# front foot stamping as it lands; the body runs past the blow and settles.
WIND=dict(drop=-.015,sx=-.045,ln=2,yw=-30,hy=22,hn=-8,hr=2,ra=4,rs=-128,re=26,la=40,ls=-34,le=-30,lx=.08,lz=.07,lp=-12,hood=8)
HITP=dict(drop=-.09,sx=.11,ln=46,yw=32,hy=-10,hn=-22,hr=8,ra=48,rs=-68,re=4,la=60,ls=34,le=-20,lx=.13,rx=-.08,rp=22,hood=-10,el=-16,er=-14)
THRU=dict(HITP,drop=-.095,sx=.095,ln=46,yw=34,hy=-20,hn=-20,ra=47,rs=-42,re=30,ls=42,hood=20,el=14,er=18)
K=[(0,{},'s'),(4,dict(drop=-.07,ln=28,yw=4,rs=-10,hood=-4,el=6,er=4),'s'),(6,WIND,'out'),(8,dict(WIND,ln=-3,yw=-34,rs=-136,lz=.085,sx=-.055,hood=14,el=10,er=12),'s'),
   (10,HITP,'in'),(12,THRU,'out'),(14,dict(THRU,drop=-.08,ln=40,hood=-6,el=-6,er=-8),'s'),(16,dict(drop=-.045,sx=.04,ln=28,yw=8,rs=-20,lx=.09,lz=.045,hood=3),'s'),(20,{},'s')]
clip('attack',20,lambda f:keys(K,f,D0))
JOLT=dict(drop=-.02,sx=-.06,ln=-4,yw=14,hn=8,hy=16,hr=-8,ra=36,rs=-44,la=34,ls=-30,rx=-.11,hood=22,el=-18,er=-22)
clip('hit',8,lambda f:keys([(0,{},'s'),(2,JOLT,'out'),(4,dict(JOLT,sx=-.065,hood=-8,el=14,er=10),'s'),(8,{},'s')],f,D0))
# die: knocked back, the knees give, it folds up on itself and the hood drops over its face.
REEL=dict(drop=-.015,sx=-.07,ln=-12,yw=18,hn=16,hy=18,hr=-10,ra=24,rs=-46,re=30,la=22,ls=-52,le=-50,rx=-.13,rz=.05,rp=14,hood=20,el=-24,er=-28)
SAG=dict(drop=-.14,sx=-.04,sy=.025,ln=14,yw=-8,hn=16,hr=22,ra=66,rs=-16,re=44,la=70,ls=-6,le=-18,lx=.07,rx=-.13,hood=-6,el=8,er=12)
SLAM=dict(drop=-.235,sx=-.07,ln=62,yw=-10,hn=4,hr=18,ra=44,rs=-62,re=34,la=40,ls=-66,le=-22,lx=.09,rx=-.12,hood=-16,el=-22,er=-20)
FOLD=dict(SLAM,drop=-.255,sx=-.085,ln=96,hn=14,hr=14,ra=30,rs=-80,re=22,la=26,ls=-84,le=-12,hood=8,el=6,er=4)
END=dict(FOLD,ln=100,hn=24,hood=44,el=30,er=36)
K=[(0,{},'s'),(2,dict(REEL,rz=0,hood=-14,el=10,er=12),'out'),(4,REEL,'out'),(8,SAG,'s'),(10,SLAM,'in'),(12,FOLD,'in'),
   (14,dict(FOLD,drop=-.235,ln=90,hn=8,hood=-6,el=-18,er=-22),'out'),(16,dict(FOLD,hood=26,el=20,er=14),'in'),(20,END,'out')]
clip('die',20,lambda f:keys(K,f,D0))
# scraper: a folded hook with a painted face, on a boxed handle
A=lambda n:bpy.data.images.load(f'{art}/{n}.png'); px=lambda x,y:(x/1254,1-y/1254); k=.50/1190; inv=NR.inverted()
hv=[NR@w for w in W if w.y<-.375 and .4<w.z<.62]; hc=Vector([(min(v[i] for v in hv)+max(v[i] for v in hv))/2 for i in range(3)])
t=Vector((.90,-.22,.18)).normalized(); w0=(Z_-t*t.z).normalized(); bw=Quaternion(t,rad(-38))@w0; cn=t.cross(bw); P=[]
X=lambda x,y,d:hc+t*((930-y)*k)+bw*((x-745)*k)+cn*d
OUT=[(340,478),(328,278),(414,138),(574,30),(822,118),(888,416),(824,490),(670,478),(694,324),(594,214),(497,242),(424,314)]
tri=tessellate_polygon([[Vector((x,-y,0)) for x,y in OUT]]); c0=Vector((625,300))
def shr(p,f=.965): return px(c0.x+(p[0]-c0.x)*f,c0.y+(p[1]-c0.y)*f)
for s in(1,-1):
    for q in tri: P.append(([X(*OUT[i],.020*s) for i in q],[shr(OUT[i]) for i in q]))
for i in range(len(OUT)): a,b=OUT[i],OUT[(i+1)%len(OUT)]; P.append(([X(*a,.02),X(*a,-.02),X(*b,-.02),X(*b,.02)],[shr(a,.985),shr(a,.95),shr(b,.95),shr(b,.985)]))
def box(y0,y1,h,th,ends):
    for s in(1,-1):
        P.append(([X(745-h,y0,th*s),X(745+h,y0,th*s),X(745+h,y1,th*s),X(745-h,y1,th*s)],[px(745-h*.92,y0),px(745+h*.92,y0),px(745+h*.92,y1),px(745-h*.92,y1)]))
        P.append(([X(745+h*s,y0,th),X(745+h*s,y0,-th),X(745+h*s,y1,-th),X(745+h*s,y1,th)],[px(745-h*.3,y0),px(745+h*.3,y0),px(745+h*.3,y1),px(745-h*.3,y1)]))
    if ends: P.append(([X(745-h,y1,th),X(745+h,y1,th),X(745+h,y1,-th),X(745-h,y1,-th)],[px(745-h*.9,y1-20),px(745+h*.9,y1-20),px(745+h*.9,y1-70),px(745-h*.9,y1-70)])); P.append(([X(745-h,y0,th),X(745+h,y0,th),X(745+h,y0,-th),X(745-h,y0,-th)],[px(745-h*.9,y0+10),px(745+h*.9,y0+10),px(745+h*.9,y0+40),px(745-h*.9,y0+40)]))
box(470,1100,57,.022,False); box(1096,1218,78,.030,True)
m=bpy.data.meshes.new('scraper'); V=[];F=[];U=[]
for q in P: F.append(tuple(range(len(V),len(V)+len(q[0])))); V+=[inv@p for p in q[0]]; U+=q[1]
m.from_pydata(V,[],F); l=m.uv_layers.new(name='src')
for i,u in enumerate(U): l.data[i].uv=u
m.materials.append(mat('scr',A('scraper'),'src')); sc=bpy.data.objects.new('scraper',m); S.collection.objects.link(sc); bm=bmesh.new(); bm.from_mesh(m); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bmesh.ops.triangulate(bm,faces=bm.faces); bm.to_mesh(m); bm.free(); sc.vertex_groups.new(name='R_Forearm').add(list(range(len(m.vertices))),1,'REPLACE')
EE=[tuple(e.vertices) for e in me.edges]
nb=[tuple(q.vertices) for q in me.polygons if not any(W[v].y<-.2 and .43<W[v].z<.6 for v in q.vertices)]; sf=[tuple(q.vertices) for q in m.polygons]
for name,(a,n) in acts.items():
    arm.animation_data.action=a; arm.animation_data.action_slot=a.slots[0]; hit=[]; low=9; at=0
    for f in range(n+1): S.frame_set(f); M=D('R_Forearm'); vs=[M@v.co for v in m.vertices]; z=min(v.z for v in vs); at,low=(f,z) if z<low else (at,low); hit.append(len(BVHTree.FromPolygons(ev(),nb).overlap(BVHTree.FromPolygons(vs,sf))))
    e0=[(W[i]-W[j]).length for i,j in EE]; worst=0
    for f in range(n+1): S.frame_set(f); vv=ev(); worst=max(worst,max((vv[i]-vv[j]).length-e for (i,j),e in zip(EE,e0)))
    print('CLIP',name,'worst edge stretch',round(worst,3))
    print('CLIP',name,n,'scraper/body',hit,'lowest',round(low,3),'at frame',at)
S.frame_set(0); only(o); sc.select_set(True); bpy.ops.object.join(); me=o.data; unwrap(o,'atlas',.004); at=bpy.data.images.new('goblin_atlas',TEX,TEX); target(o,at); only(o); S.cycles.samples=8; bk.margin=3; bpy.ops.object.bake(type='EMIT'); at.pack()
me.uv_layers.remove(me.uv_layers['src']); me.materials.clear(); mt=bpy.data.materials.new('goblin'); mt.use_nodes=True; b=mt.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=1; b.inputs['Specular IOR Level'].default_value=.1
tx=mt.node_tree.nodes.new('ShaderNodeTexImage'); tx.image=at; mt.node_tree.links.new(tx.outputs[0],b.inputs['Base Color']); me.materials.append(mt)
for q in me.polygons: q.material_index=0; q.use_smooth=True
me.set_sharp_from_angle(angle=rad(30)); print('TOTAL tris',len(me.polygons),'bones',len(ad.bones))
arm.animation_data.action=None
for name,(a,n) in acts.items(): tr=arm.animation_data.nla_tracks.new(); tr.name=name; z=tr.strips.new(name,0,a); z.action_slot=a.slots[0]
bpy.ops.export_scene.gltf(filepath=dst,export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_image_format='JPEG',export_image_quality=85,export_optimize_animation_size=True)
