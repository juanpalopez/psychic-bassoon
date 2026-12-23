"""The Scrap Goblin (#157): low-poly body, rig, hooked scraper and four clips.

The body is a Tripo HD model made from the owner's character art (front, left and back views in a
T-pose, empty hands). This script cuts it down, bakes its colours into one map, rigs it, builds
the scraper from its picture and keys the clips walk, attack, hit and die at 24 fps. The inputs
stay out of the repo (the art is the owner's): body.glb, and an art folder with scraper.png.

  blender -b --factory-startup --python-exit-code 1 --python unit_goblin.py -- \\
      body.glb art_folder scrap_goblin.glb 1450 512

It prints, per clip, the worst edge stretch, the scraper's overlaps with the body (all 0) and
its lowest point. In the game `FoeClips` (godot/render/foe_clips.gd) turns the clips into a pose
texture, so the whole crowd is one MultiMesh.
"""
import bpy,bmesh,sys,math,numpy as np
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
for s,k in(('L_',1),('R_',-1)): J.update({s+'Upperarm':((ax,k*.115,az),'Spine'),s+'Forearm':((ax,k*.25,az),s+'Upperarm'),s+'Thigh':((kx,k*.068,.36),'Pelvis'),s+'Calf':((kx,k*.105,.232),s+'Thigh'),s+'Foot':((kx,k*.12,.125),s+'Calf')})
ad=bpy.data.armatures.new('rig'); arm=bpy.data.objects.new('GoblinRig',ad); S.collection.objects.link(arm); only(arm); bpy.ops.object.mode_set(mode='EDIT')
for n,(h,p) in J.items(): b=ad.edit_bones.new(n); b.head=h; b.tail=Vector(h)+Vector((0,0,.05)); b.parent=ad.edit_bones[p] if p else None
bpy.ops.object.mode_set(mode='OBJECT')
def weights(w):
    y=abs(w.y); s='L_' if w.y>0 else 'R_'
    if y>.112 and .43<w.z<(.65 if y>.2 else .592) and not(y<.14 and w.z<.49): 
        a=ss(.112,.135,y); b=ss(.235,.262,y); return {'Spine':1-a,s+'Upperarm':a*(1-b),s+'Forearm':b}
    if isH(w): return {'Head':1}
    if w.z>.43: return {'Spine':1}
    if w.z>.385: return {'Pelvis':1}
    ly=.068+(.36-w.z)*.29; leg=math.hypot(w.x-kx,y-ly)
    if w.z>.226:
        if leg<.046 and w.z<.33: return {s+'Thigh':1}
        k=.75*(1-ss(.22,.38,w.z)); l=ss(-.05,.05,w.y); return {'Pelvis':1-k,'L_Thigh':k*l,'R_Thigh':k*(1-l)}
    if y<.055: k=.75; l=ss(-.05,.05,w.y); return {'Pelvis':1-k,'L_Thigh':k*l,'R_Thigh':k*(1-l)}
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
D0=dict(ln=16,yw=0,hn=-12,hy=0,hr=0,ra=58,rs=-22,re=52,la=58,ls=10,le=-34,rt=0,rk=8,lt=0,lk=8,rf=0,lf=0,tip=0,roll=0,spin=0,up=0,st=0)
def pose(f,**k):
    p=dict(D0,**k); turn('Pelvis',f,(Y_,p['ln']*.3)); turn('Spine',f,(Y_,p['ln']*.7),(Z_,p['yw'])); turn('Head',f,(X_,p['hr']),(Y_,p['hn']),(Z_,p['hy']))
    turn('R_Upperarm',f,(X_,p['ra']),(Y_,p['rs'])); turn('R_Forearm',f,(Z_,p['re'])); turn('L_Upperarm',f,(X_,-p['la']),(Y_,p['ls'])); turn('L_Forearm',f,(Z_,p['le']))
    for s in 'rl': S_=s.upper()+'_'; th=p[s+'t']; kn=p[s+'k']; turn(S_+'Thigh',f,(Y_,th-p['ln']*.3)); turn(S_+'Calf',f,(Y_,kn)); turn(S_+'Foot',f,(Y_,p[s+'f']-th-kn))
    turn('Root',f,(X_,p['roll']),(Y_,p['tip']),(Z_,p['spin'])); rt=arm.pose.bones['Root']; rt.location=(0,0,0); bpy.context.view_layer.update(); lo=min(v.z for v in ev())
    rt.location=RW['Root'].inverted()@Vector((p['st'],0,p['up']-lo))
    if f is not None: rt.keyframe_insert('location',frame=f)
def keys(K,f):
    for a,b in zip(K,K[1:]):
        if f<=b[0]:
            t=(f-a[0])/(b[0]-a[0]); t={'s':t*t*(3-2*t),'in':t*t,'out':1-(1-t)**2}[b[2]]; A,B_=dict(D0,**a[1]),dict(D0,**b[1]); return {k:A[k]+(B_[k]-A[k])*t for k in A}
pose(None); D=lambda n:arm.pose.bones[n].matrix@ad.bones[n].matrix_local.inverted(); NR=D('R_Forearm').copy()
acts={}
def clip(name,n,fn):
    arm.animation_data_create(); arm.animation_data.action=None
    for f in range(n+1): pose(f,**fn(f))
    a=arm.animation_data.action; a.name=name; acts[name]=(a,n)
def walk(f):
    ph=2*pi*f/18; s=sin(ph); d={}
    for k,p in(('r',ph),('l',ph+pi)):
        a,c=sin(p),cos(p); d[k+'t']=-(34*a+6); d[k+'k']=12+46*max(0,cos(p+.5)); d[k+'f']=-16*max(0,a)**2+30*max(0,-a)**2+12*max(0,c)**2
    return dict(d,ln=18+2*cos(2*ph),yw=8*s,hy=-6*s,hr=5*s,hn=-13+3*cos(2*ph+.6),rs=-24+14*s,la=54,ls=12+26*s,le=-38,up=.03*abs(s)**3)
clip('walk',18,walk)
R=dict(rt=8,rk=14,lt=-12,lk=14)
clip('attack',20,lambda f:keys([(0,R,'s'),(5,dict(R,ln=2,yw=-26,hy=18,hn=-8,ra=6,rs=-120,re=22,ls=-30,st=-.03,rt=14,rk=24,lt=-10,lk=20),'out'),(7,dict(R,ln=0,yw=-30,hy=20,hn=-8,ra=2,rs=-128,re=22,ls=-32,st=-.04,rt=16,rk=26,lt=-12,lk=22),'s'),(9,dict(R,ln=30,yw=18,hy=-10,hn=-24,ra=56,rs=-52,re=28,ls=26,st=.09,rt=26,rk=8,lt=-38,lk=40),'in'),(11,dict(R,ln=38,yw=28,hy=-16,hn=-26,ra=60,rs=-44,re=30,ls=34,st=.11,rt=30,rk=6,lt=-42,lk=46),'out'),(14,dict(R,ln=34,yw=24,hy=-14,hn=-24,ra=60,rs=-46,re=32,ls=30,st=.10,rt=28,rk=8,lt=-38,lk=42),'s'),(20,R,'s')],f))
clip('hit',8,lambda f:keys([(0,{},'s'),(2,dict(ln=-10,hn=14,hy=16,yw=14,ra=40,rs=-40,la=36,ls=-20,rt=-10,rk=24,lt=8,lk=18,st=-.05,tip=-8),'out'),(8,{},'s')],f))
FLY=dict(ln=-14,hn=20,ra=24,rs=-50,re=20,la=20,ls=-40,le=-20,rt=-46,rk=40,lt=-30,lk=24,rf=-20,lf=-20,tip=-48,spin=50,st=-.10,up=.10)
LIE=dict(ln=-2,hn=4,hr=0,ra=22,rs=0,re=14,la=26,ls=0,le=-18,rt=-8,rk=16,lt=6,lk=4,rf=20,lf=30,tip=-86,spin=110,st=-.16,up=0)
clip('die',18,lambda f:keys([(0,{},'s'),(2,dict(ln=-12,hn=18,hy=14,ra=38,rs=-40,la=36,ls=-24,tip=-12,st=-.04),'out'),(6,FLY,'out'),(10,LIE,'in'),(12,dict(LIE,rt=-26,lt=-14,up=.035),'out'),(14,LIE,'in'),(18,LIE,'s')],f))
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
    arm.animation_data.action=a; arm.animation_data.action_slot=a.slots[0]; hit=[]; low=9
    for f in range(n+1): S.frame_set(f); M=D('R_Forearm'); vs=[M@v.co for v in m.vertices]; low=min(low,min(v.z for v in vs)); hit.append(len(BVHTree.FromPolygons(ev(),nb).overlap(BVHTree.FromPolygons(vs,sf))))
    e0=[(W[i]-W[j]).length for i,j in EE]; worst=0
    for f in range(n+1): S.frame_set(f); vv=ev(); worst=max(worst,max((vv[i]-vv[j]).length-e for (i,j),e in zip(EE,e0)))
    print('CLIP',name,'worst edge stretch',round(worst,3))
    print('CLIP',name,n,'scraper/body',hit,'lowest',round(low,3))
S.frame_set(0); only(o); sc.select_set(True); bpy.ops.object.join(); me=o.data; unwrap(o,'atlas',.004); at=bpy.data.images.new('goblin_atlas',TEX,TEX); target(o,at); only(o); S.cycles.samples=8; bk.margin=3; bpy.ops.object.bake(type='EMIT'); at.pack()
me.uv_layers.remove(me.uv_layers['src']); me.materials.clear(); mt=bpy.data.materials.new('goblin'); mt.use_nodes=True; b=mt.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=1; b.inputs['Specular IOR Level'].default_value=.1
tx=mt.node_tree.nodes.new('ShaderNodeTexImage'); tx.image=at; mt.node_tree.links.new(tx.outputs[0],b.inputs['Base Color']); me.materials.append(mt)
for q in me.polygons: q.material_index=0; q.use_smooth=True
me.set_sharp_from_angle(angle=rad(30)); print('TOTAL tris',len(me.polygons),'bones',len(ad.bones))
arm.animation_data.action=None
for name,(a,n) in acts.items(): tr=arm.animation_data.nla_tracks.new(); tr.name=name; z=tr.strips.new(name,0,a); z.action_slot=a.slots[0]
bpy.ops.export_scene.gltf(filepath=dst,export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_image_format='JPEG',export_image_quality=85,export_optimize_animation_size=True)
