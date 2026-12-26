"""The Knight of Cardboard (#334): low-poly body, rig, shield, sword, cape and six clips.

This builds the first Knight (#334). The shipped GLB is a newer model (assets/CREDITS.md): do not
overwrite it with this one.

Inputs, kept by the owner and not in the repo: the body GLB generated in Tripo from the
owner's own T-pose views, and a folder with sword.png, shield.png, shback.png, cape.png and
front.png (the owner's art). Run with Blender 5.2:

  blender -b --factory-startup --python-exit-code 1 --python unit_knight.py -- \\
      body.glb art_folder knight_of_cardboard.glb

The model faces +X. It prints the overlap counts of the shield and the sword with the body.
"""
import bpy,bmesh,sys,math,numpy as np
from mathutils import Vector,Matrix,Quaternion
from mathutils.bvhtree import BVHTree
hd,art,dst=sys.argv[sys.argv.index('--')+1:]; END=20
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; S.render.fps=24; S.render.engine='CYCLES'; S.cycles.samples=1; S.view_settings.view_transform='Standard'
X_,Y_,Z_=Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1)); sin,cos,rad=math.sin,math.cos,math.radians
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
# --- body: simplify the HD mesh, bake its colours down
bpy.ops.import_scene.gltf(filepath=hd); H=[x for x in bpy.data.objects if x.type=='MESH'][0]; img=[n.image for n in H.data.materials[0].node_tree.nodes if n.type=='TEX_IMAGE'][0]
bm=bmesh.new(); bm.from_mesh(H.data); bm.transform(H.matrix_world); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); hm=bpy.data.meshes.new('hd'); bm.to_mesh(hm); bm.free()
for x in list(bpy.data.objects): bpy.data.objects.remove(x)
hh=bpy.data.objects.new('hd',hm); S.collection.objects.link(hh); hm.materials.clear(); hm.materials.append(mat('hd',img,hm.uv_layers[0].name))
o=bpy.data.objects.new('knight',hm.copy()); S.collection.objects.link(o); only(o); me=o.data
def cut(test,n):
    for x in me.vertices: x.select=False
    for x in me.edges: x.select=False
    c=0
    for q in me.polygons: q.select=test(q.center); c+=q.select
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_mode(type='FACE'); bpy.ops.mesh.decimate(ratio=n/c); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.quads_convert_to_tris(); bpy.ops.object.mode_set(mode='OBJECT')
isH=lambda c:c.z>.655 and (abs(c.y)<.125 or c.z>.69)
cut(lambda c:not isH(c),2950); cut(isH,1550)
while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
unwrap(o,'src',.004); bt=bpy.data.images.new('bodytex',2048,2048); me.materials.clear(); me.materials.append(mat('body',bt,'src')); target(o,bt)
only(o); hh.select_set(True); bk=S.render.bake; bk.use_selected_to_active=True; bk.cage_extrusion=.012; bk.max_ray_distance=.04; bk.margin=6; bpy.ops.object.bake(type='EMIT'); bk.use_selected_to_active=False; bpy.data.objects.remove(hh)
def blue(im):
    a=np.array(im.pixels[:],dtype=np.float32).reshape(-1,4); m=(a[:,2]>.35)&(a[:,2]>a[:,0]*1.7)&(a[:,2]>a[:,1]*1.4); return a,m,np.median(a[m][:,:3],0)
_,_,want=blue(bpy.data.images.load(art+'/front.png')); a,m,have=blue(bt); print('BLUE body',have.round(3),'art',want.round(3)); q=np.clip((a[:,2]-np.maximum(a[:,0],a[:,1]))/.25,0,1)[:,None]; a[:,:3]=np.clip(a[:,:3]*(1+q*(want/have-1)),0,1); bt.pixels[:]=a.ravel(); bt.update()
W=[v.co.copy() for v in me.vertices]; print('BODY',len(me.polygons))
# --- rig
def mx(f): r=[w.x for w in W if f(w)]; return (min(r)+max(r))/2
ax=mx(lambda w:.3<abs(w.y)<.36 and w.z>.5); az_=.603; lx=mx(lambda w:.14<w.z<.17); kx=mx(lambda w:.195<w.z<.215); back=min(w.x for w in W if .47<w.z<.6 and abs(w.y)<.09); print('AXES arm x',round(ax,3),'leg x',round(lx,3),'back x',round(back,3))
J={'Root':((0,0,0),None),'Pelvis':((0,0,.42),'Root'),'Spine':((0,0,.45),'Pelvis'),'Head':((0,0,.65),'Spine'),'Cape1':((back-.012,0,.63),'Spine'),'Cape2':((back-.03,0,.45),'Cape1')}
for s,k in(('L_',1),('R_',-1)): J.update({s+'Pad':((ax,k*.135,az_),'Spine'),s+'Upperarm':((ax,k*.14,az_),'Spine'),s+'Forearm':((ax,k*.256,az_),s+'Upperarm'),s+'Hand':((ax,k*.405,az_),s+'Forearm'),s+'Thigh':((kx,k*.10,.33),'Pelvis'),s+'Calf':((kx,k*.122,.203),s+'Thigh'),s+'Foot':((lx,k*.14,.075),s+'Calf')})
ad=bpy.data.armatures.new('rig'); arm=bpy.data.objects.new('KnightRig',ad); S.collection.objects.link(arm); only(arm); bpy.ops.object.mode_set(mode='EDIT')
for n,(h,p) in J.items(): b=ad.edit_bones.new(n); b.head=h; b.tail=Vector(h)+Vector((0,0,.05)); b.parent=ad.edit_bones[p] if p else None
bpy.ops.object.mode_set(mode='OBJECT')
def weights(w):
    y=abs(w.y); s='L_' if w.y>0 else 'R_'
    if y>.125 and w.z>.5 and not(w.z>.69 and y<.2):
        if y<.212 and math.hypot(w.x-ax,w.z-az_)>.058 and w.z>.56: return {s+'Pad':1}
        a=ss(.135,.155,y); b=ss(.246,.266,y); c=ss(.396,.412,y); return {'Spine':1-a,s+'Upperarm':a*(1-b),s+'Forearm':b*(1-c),s+'Hand':c}
    if w.z>.65: return {'Head':1}
    if w.z>.44: k=ss(.44,.46,w.z); return {'Pelvis':1-k,'Spine':k}
    if w.z>.218:
        if w.z<.285 and y>.06 and math.hypot(w.x-kx,y-.115)<.062: return {s+'Thigh':1}
        k=ss(.40,.27,w.z) if False else 1-ss(.27,.40,w.z); k*=.8; l=ss(-.05,.05,w.y); return {'Pelvis':1-k,'L_Thigh':k*l,'R_Thigh':k*(1-l)}
    k=ss(.188,.218,w.z); f=1-ss(.066,.084,w.z); return {s+'Thigh':k,s+'Calf':(1-k)*(1-f),s+'Foot':(1-k)*f}
for n in J: o.vertex_groups.new(name=n)
for i,w in enumerate(W):
    for n,q in weights(w).items():
        if q>1e-3: o.vertex_groups[n].add([i],q,'REPLACE')
o.parent=arm; md=o.modifiers.new('rig','ARMATURE'); md.object=arm
RW={b.name:b.matrix_local.to_quaternion() for b in ad.bones}
for pb in arm.pose.bones: pb.rotation_mode='QUATERNION'
def turn(bn,f,*rots):
    q=Quaternion()
    for a,g in rots: q=Quaternion(a,rad(g))@q
    pb=arm.pose.bones[bn]; pb.rotation_quaternion=RW[bn].inverted()@q@RW[bn]
    if f is not None: pb.keyframe_insert('rotation_quaternion',frame=f)
def arms(f,s_):
    turn('R_Pad',f,(X_,26)); turn('L_Pad',f,(X_,-24)); turn('R_Upperarm',f,(X_,64),(Y_,8+10*s_)); turn('L_Upperarm',f,(X_,-71),(Y_,-14-3*s_)); turn('R_Forearm',f,(Z_,24)); turn('L_Forearm',f,(Z_,-14))
arms(None,0); bpy.context.view_layer.update(); D=lambda n:arm.pose.bones[n].matrix@ad.bones[n].matrix_local.inverted()
NL,NR=D('L_Forearm').copy(),D('R_Hand').copy(); lift=(NR.to_quaternion().inverted()@Y_).normalized()
def ev():
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); m=e.to_mesh(); r=[e.matrix_world@v.co for v in m.vertices]; e.to_mesh_clear(); return r
feet=[i for i,w in enumerate(W) if w.z<.05]
for f in range(END+1):
    ph=2*math.pi*f/END
    for side,p_ in(('R_',ph),('L_',ph+math.pi)):
        s_,c_=sin(p_),cos(p_); th=-(36*s_+4); kn=10+46*max(0,cos(p_+.5)); P_=-18*max(0,s_)**2+32*max(0,-s_)**2+15*max(0,c_)**2
        turn(side+'Thigh',f,(Y_,th)); turn(side+'Calf',f,(Y_,kn)); turn(side+'Foot',f,(Y_,P_-th-kn))
    s_=sin(ph); arms(f,s_); turn('R_Hand',f,(lift,-14*abs(s_))); turn('Spine',f,(Y_,5),(Z_,5*s_)); turn('Head',f,(Y_,-4),(Z_,-4*s_)); turn('Cape1',f,(Y_,16+4*cos(2*ph))); turn('Cape2',f,(Y_,16+8*cos(2*ph-1)))
    turn('Root',f); rt=arm.pose.bones['Root']; rt.location=(0,0,0); bpy.context.view_layer.update(); V=ev(); lo=min(V[i].z for i in feet); rt.location=RW['Root'].inverted()@Vector((0,0,-lo+.035*abs(s_)**3)); rt.keyframe_insert('location',frame=f)
RUN=arm.animation_data.action; RUN.name='run'
# --- attack: overhead wind-up, strike with a lunge, follow-through, recover (24 fps)
ATK=24; HIT=11
#  frame: arm-out arm-swing elbow wrist | shield-swing | yaw lean | R thigh,knee  L thigh,knee | step | cape | ease
KEY=[(0, 64,   8,24,  0, -14,  0, 5,   8,10,  -8,10, .00,16,'s'),
     (7, 40,-150,50,-18, -34,-26,-6,  14,18,  -6,14,-.03,10,'s'),
     (9, 38,-158,54,-24, -36,-30,-8,  16,22, -10,22,-.04, 8,'s'),
     (11,56, -78,14, 14, -10, 10,12,  26,10, -36,36, .08,14,'in'),
     (13,70, -44, 6, 20,   0, 24,18,  30, 8, -40,42, .11,24,'out'),
     (16,70, -40, 8, 19,  -2, 22,16,  29,10, -38,40, .11,22,'s'),
     (24,64,   8,24,  0, -14,  0, 5,   8,10,  -8,10, .00,16,'s')]
def at(f):
    for a,b in zip(KEY,KEY[1:]):
        if f<=b[0]:
            t=(f-a[0])/(b[0]-a[0]); t={'s':t*t*(3-2*t),'in':t*t,'out':1-(1-t)**2}[b[-1]]; return [x+(y-x)*t for x,y in zip(a[1:-1],b[1:-1])]
arm.animation_data.action=None
for f in range(ATK+1):
    ao,sw,el,wr,sh,yw,ln,rt_,rk,lt,lk,st,cp_=at(f)
    turn('R_Pad',f,(X_,26*ao/64),(Y_,.35*min(0,sw))); turn('R_Upperarm',f,(X_,ao),(Y_,sw)); turn('R_Forearm',f,(Z_,el)); turn('R_Hand',f,(lift,wr))
    turn('L_Pad',f,(X_,-24)); turn('L_Upperarm',f,(X_,-71),(Y_,sh)); turn('L_Forearm',f,(Z_,-14))
    turn('Spine',f,(Y_,ln),(Z_,yw)); turn('Head',f,(Y_,-.7*ln),(Z_,-.75*yw)); turn('Cape1',f,(Y_,cp_)); turn('Cape2',f,(Y_,cp_))
    for side,th,kn in(('R_',rt_,rk),('L_',lt,lk)): turn(side+'Thigh',f,(Y_,th)); turn(side+'Calf',f,(Y_,kn)); turn(side+'Foot',f,(Y_,-(th+kn)*(1 if side=='L_' else .45)))
    turn('Root',f); rt=arm.pose.bones['Root']; rt.location=(0,0,0); bpy.context.view_layer.update(); V=ev(); lo=min(V[i].z for i in feet); rt.location=RW['Root'].inverted()@Vector((st,0,-lo)); rt.keyframe_insert('location',frame=f)
ATT=arm.animation_data.action; ATT.name='attack'
# --- idle, Blade Whirl, fall and rise: every bone keyed by one posing function
def pose(f,ao=64,sw=8,el=24,wr=0,la=-71,sh=-14,le=-14,yw=0,ln=5,hy=0,hn=-4,rth=-8,rk=10,lth=8,lk=10,cp=16,spin=0,tip=0,up=0,st=0,flat=1):
    turn('R_Pad',f,(X_,26*ao/64),(Y_,.35*min(0,sw))); turn('R_Upperarm',f,(X_,ao),(Y_,sw)); turn('R_Forearm',f,(Z_,el)); turn('R_Hand',f,(lift,wr))
    turn('L_Pad',f,(X_,-24)); turn('L_Upperarm',f,(X_,la),(Y_,sh)); turn('L_Forearm',f,(Z_,le))
    turn('Spine',f,(Y_,ln),(Z_,yw)); turn('Head',f,(Y_,hn),(Z_,hy)); turn('Cape1',f,(Y_,cp)); turn('Cape2',f,(Y_,cp*.8))
    for side,th,kn in(('R_',rth,rk),('L_',lth,lk)): turn(side+'Thigh',f,(Y_,th)); turn(side+'Calf',f,(Y_,kn)); turn(side+'Foot',f,(Y_,-(th+kn)*flat))
    turn('Root',f,(Y_,tip),(Z_,spin)); rt=arm.pose.bones['Root']; rt.location=(0,0,0); bpy.context.view_layer.update(); lo=min(v.z for v in ev())
    rt.location=RW['Root'].inverted()@Vector((st,0,up-lo)); rt.keyframe_insert('location',frame=f)
def mix(a,b,t): return {k:a[k]+(b[k]-a[k])*t for k in a}
def clip(name): arm.animation_data.action=None; return name
def done(name): a=arm.animation_data.action; a.name=name; return a
IDL,WHL,FAL,RIS=48,16,24,20
clip('idle')
for f in range(IDL+1):
    p=2*math.pi*f/IDL; b=sin(p); pose(f,ao=64-1.5*b,sw=8+2*b,wr=-5*b,la=-71+1.5*b,sh=-14-2*b,ln=4+1.8*b,yw=2*sin(p-.6),hn=-3-1.5*b,hy=7*sin(p-1.2),rth=-8-1.2*b,rk=10+2.4*b,lth=8-1.2*b,lk=10+2.4*b,cp=13+4*sin(p-.9))
IDLE=done('idle')
clip('whirl')
for f in range(WHL+1):
    t=f/WHL; out=ss(0,.15,t)*(1-ss(.82,1,t)); u=ss(0,1,t); pose(f,ao=64-46*out,sw=8-6*out,el=24-60*out,wr=16*out,sh=-14+4*out,ln=5+9*out,spin=360*(.35*t+.65*u),rth=-8-10*out,rk=10+16*out,lth=8+6*out,lk=10+16*out,cp=16+34*out,up=.05*sin(math.pi*t))
WHIRL=done('whirl')
N0=dict(ao=64,sw=8,el=24,wr=0,la=-71,sh=-14,yw=0,ln=5,hy=0,hn=-4,rth=-8,rk=10,lth=8,lk=10,cp=16,tip=0,up=0,st=0,flat=1)
HITP=dict(N0,ao=48,sw=-30,wr=-10,la=-52,yw=14,ln=-14,hy=-10,hn=-12,rth=-24,rk=30,lth=10,lk=16,cp=4,tip=-10,st=-.05)
AIR=dict(HITP,ao=30,sw=-20,wr=10,la=-46,ln=-6,hn=8,tip=-52,rth=-34,rk=26,lth=-20,lk=22,flat=.4,st=-.14,cp=2,up=.02)
LIE=dict(N0,ao=34,sw=2,el=10,wr=14,la=-50,sh=-6,yw=0,ln=0,hy=14,hn=0,rth=-10,rk=14,lth=2,lk=6,flat=.2,tip=-88,st=-.30,cp=0,up=.035)
BNC=dict(LIE,rth=-22,rk=18,lth=-12,lk=12,up=.075,tip=-85)
def path(keys,f):
    for a,b in zip(keys,keys[1:]):
        if f<=b[0]: t=(f-a[0])/(b[0]-a[0]); return mix(a[1],b[1],{'s':t*t*(3-2*t),'in':t*t,'out':1-(1-t)**2}[b[2]])
clip('fall')
for f in range(FAL+1): pose(f,**path([(0,N0,'s'),(4,HITP,'out'),(9,AIR,'in'),(12,LIE,'in'),(14,BNC,'out'),(17,LIE,'in'),(24,LIE,'s')],f))
FALL=done('fall')
CRO=dict(N0,ao=60,sw=-10,ln=26,hn=-14,rth=-62,rk=84,lth=-14,lk=70,flat=.8,cp=10,tip=0,st=0)
clip('rise')
for f in range(RIS+1): pose(f,**path([(0,dict(CRO,up=.0),'s'),(6,CRO,'s'),(13,dict(N0,ln=-3,ao=50,sw=-24,hn=-8,cp=26,up=.05),'out'),(20,N0,'in')],f))
RISE=done('rise')
def use(a): arm.animation_data.action=a; arm.animation_data.action_slot=a.slots[0]
# --- loose parts, built in the neutral pose then carried back to rest
def part(name,polys,imgs,bone,inv,idx=None):
    m=bpy.data.meshes.new(name); V=[];F=[];U=[]
    for q in polys: F.append(tuple(range(len(V),len(V)+len(q[0])))); V+=[inv@p for p in q[0]]; U+=q[1]
    m.from_pydata(V,[],F); l=m.uv_layers.new(name='src')
    for i,u in enumerate(U): l.data[i].uv=u
    for i,im in enumerate(imgs): m.materials.append(mat(name+str(i),im,'src'))
    for i,q in enumerate(polys): m.polygons[i].material_index=q[2] if len(q)>2 else 0
    b=bpy.data.objects.new(name,m); S.collection.objects.link(b); bm=bmesh.new(); bm.from_mesh(m); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bmesh.ops.triangulate(bm,faces=bm.faces); bm.to_mesh(m); bm.free()
    if isinstance(bone,str): b.vertex_groups.new(name=bone).add(list(range(len(m.vertices))),1,'REPLACE')
    print('PART',name,len(m.polygons)); return b
A=lambda n:bpy.data.images.load(f'{art}/{n}.png'); px=lambda x,y:(x/1254,1-y/1254)
allp=[tuple(q.vertices) for q in me.polygons]; isA=[abs(w.y)>.15 and w.z>.5 for w in W]; isR=[isA[i] and W[i].y<0 for i in range(len(W))]; isL=[isA[i] and W[i].y>0 for i in range(len(W))]
FB=[q for q in allp if not any(isA[v] for v in q)]; FL=[q for q in allp if any(isL[v] for v in q)]; poses=[]
def grab(a,n):
    use(a); out=[]
    for f in range(n+1): S.frame_set(f); V=ev(); out.append((BVHTree.FromPolygons(V,FB),BVHTree.FromPolygons(V,FL),D('L_Forearm').copy(),D('R_Hand').copy()))
    return out
pr,pa=grab(RUN,END),grab(ATT,ATK); poses=pr
def hits(polys,k,t,inv):
    V=[];F=[]
    for q in polys: F.append(tuple(range(len(V),len(V)+len(q[0])))); V+=[inv@p for p in q[0]]
    return [len(BVHTree.FromPolygons([q[k]@v for v in V],F).overlap(q[t])) for q in poses],min((q[k]@v).z for q in poses for v in V)
iL,iR=NL.inverted(),NR.inverted()
# shield
n=Vector((.88,.47,0)).normalized(); r=Z_.cross(n); e0,h0=NL@Vector(J['L_Forearm'][0]),NL@Vector(J['L_Hand'][0]); g=(e0+h0)/2; fd=(h0-e0).normalized(); k=.48/1196
Fo=[(626,30),(1050,272),(1013,800),(626,1222),(240,800),(200,272)]; Fi=[(626,130),(965,325),(935,765),(626,1105),(318,765),(288,325)]; Bo=[(73,5),(4,43),(15,135),(63.5,194),(113,138),(120,43)]
def shield(off):
    c=g+n*off+Vector((.0,0,.05)); X=lambda q,d:c+r*((q[0]-626)*k)+Z_*((626-q[1])*k)+n*d; u=lambda q,t=.985:px(626+(q[0]-626)*t,626+(q[1]-626)*t); P=[]
    a=[X(q,.020) for q in Fo]; b=[X(q,.024) for q in Fi]; z=[X(q,.010) for q in Fi]; bb=[X(q,-.018) for q in Fo]; t=X((626,480),.028); w=X((626,860),.026)
    for i in range(6):
        j=(i+1)%6; P+=[([a[i],a[j],b[j],b[i]],[u(Fo[i]),u(Fo[j]),u(Fi[j],1),u(Fi[i],1)]),([b[i],b[j],z[j],z[i]],[u(Fi[i],1.03),u(Fi[j],1.03),u(Fi[j],1),u(Fi[i],1)]),([a[i],bb[i],bb[j],a[j]],[u(Fo[i]),u(Fo[i],.93),u(Fo[j],.93),u(Fo[j])])]
    ut,uw=px(626,480),px(626,860)
    for q in((5,0,t,0),(0,1,t,0),(2,3,w,0),(3,4,w,0)): P.append(([z[q[0]],z[q[1]],q[2]],[u(Fi[q[0]],1),u(Fi[q[1]],1),ut if q[2] is t else uw]))
    P+=[([z[1],z[2],w,t],[u(Fi[1],1),u(Fi[2],1),uw,ut]),([z[4],z[5],t,w],[u(Fi[4],1),u(Fi[5],1),ut,uw]),(bb,[((63+(q[0]-63)*.96)/126,1-(99+(q[1]-99)*.96)/200) for q in Bo],1)]; return P,c
for off in [.05+.005*i for i in range(22)]:
    P,c=shield(off); hb,lo=hits(P,2,0,iL); ha,_=hits(P,2,1,iL)
    if sum(hb)+sum(ha)==0: break
print('SHIELD off',round(off,2),'body',sum(hb),'arm',sum(ha),'lowest',round(lo,3)); SH=P; extra=[part('shield',P,[A('shield'),A('shback')],'L_Forearm',iL)]
nv=[NL@W[i] for i in range(len(W)) if isL[i] and .29<W[i].y<.37]; ctr=sum(nv,Vector())/len(nv); ctr+=fd*((g-ctr).dot(fd)); R=max(((v-ctr)-fd*(v-ctr).dot(fd)).length for v in nv)*1.03; nn=(n-fd*n.dot(fd)).normalized(); sd=fd.cross(nn); dep=(c-n*.018-ctr).dot(n)/max(.3,nn.dot(n))+.004
path=[(R,dep),(R,-.35*R),(.5*R,-R),(-.5*R,-R),(-R,-.35*R),(-R,dep)]; sv=(1-80/200,1-97/200); P=[]
sec=lambda q,t,h:ctr+sd*(q[0]*(1+t))+nn*(q[1]*(1+t) if q[1]<0 else q[1])+fd*h
for a,b in zip(path,path[1:]):
    for t0,h0_,t1,h1 in((0,-.022,0,.022),(.09,-.022,.09,.022),(0,-.022,.09,-.022),(0,.022,.09,.022)): P.append(([sec(a,t0,h0_),sec(b,t0,h0_),sec(b,t1,h1),sec(a,t1,h1)],[(.62,sv[0]),(.76,sv[0]),(.76,sv[1]),(.62,sv[1])]))
extra.append(part('strap',P,[A('shback')],'L_Forearm',iL))
# sword
hv=[NR@W[i] for i in range(len(W)) if isR[i] and W[i].y<-.415]; hc=Vector([(min(v[i] for v in hv)+max(v[i] for v in hv))/2 for i in range(3)]); t=Vector((.84,-.12,-.40)).normalized(); w0=(Z_-t*t.z).normalized(); bw=Quaternion(t,rad(20))@w0; cn=t.cross(bw); k=.52/1214; P=[]
X=lambda x,y,d:hc+t*((988-y)*k)+bw*((x-625)*k)+cn*d
def prism(secs,th):
    for s in(1,-1):
        for (y0,a),(y1,b) in zip(secs,secs[1:]):
            P.append(([X(625-a,y0,th*s),X(625+a,y0,th*s),X(625+b,y1,th*s),X(625-b,y1,th*s)],[px(625-a*.96,y0),px(625+a*.96,y0),px(625+b*.96,y1),px(625-b*.96,y1)]))
            P.append(([X(625+s*a,y0,th),X(625+s*a,y0,-th),X(625+s*b,y1,-th),X(625+s*b,y1,th)],[px(625+s*a*.94,y0),px(625+s*a*.7,y0),px(625+s*b*.7,y1),px(625+s*b*.94,y1)]))
    for i,(y,a) in((1,secs[0]),(-1,secs[-1])): P.append(([X(625-a,y,th),X(625+a,y,th),X(625+a,y,-th),X(625-a,y,-th)],[px(625-a*.9,y+6*i),px(625+a*.9,y+6*i),px(625+a*.9,y+30*i),px(625-a*.9,y+30*i)]))
for s in(1,-1):
    h=.017*s
    for e in(1,-1): P+=[([X(625,720,h),X(625+e*68,720,h),X(625+e*68,205,h),X(625,130,h)],[px(625,600),px(625+e*66,600),px(625+e*66,205),px(625,140)]),([X(625+e*68,720,h),X(625+e*124,720,0),X(625+e*124,205,0),X(625+e*68,205,h)],[px(625+e*70,680),px(625+e*118,680),px(625+e*118,208),px(625+e*70,208)]),([X(625,130,h),X(625+e*68,205,h),X(625+e*124,205,0),X(625,18,0)],[px(625,130),px(625+e*68,200),px(625+e*118,205),px(625,30)])]
    dm=[(625,592),(745,735),(625,872),(505,735)]
    for i in range(4): a,b=dm[i],dm[(i+1)%4]; P.append(([X(*a,.027*s),X(*b,.027*s),X(625,735,.040*s)],[px(625+(a[0]-625)*.95,735+(a[1]-735)*.95),px(625+(b[0]-625)*.95,735+(b[1]-735)*.95),px(625,735)]))
prism([(704,205),(800,232),(812,95),(868,95)],.026); prism([(868,70),(1108,70)],.024); prism([(1108,100),(1172,100),(1232,48)],.030)
hb,lo=hits(P,3,0,iR); print('SWORD body',sum(hb),'lowest',round(lo,3)); SW=P; poses=pa; a_,l_=hits(SH,2,0,iL); b_,m_=hits(SW,3,0,iR); print('ATTACK shield/body',a_,round(l_,3),'sword/body',b_,round(m_,3))
for nm_,ac_,n_ in(('idle',IDLE,IDL),('whirl',WHIRL,WHL),('fall',FALL,FAL),('rise',RISE,RIS)):
    poses=grab(ac_,n_); a_,l_=hits(SH,2,0,iL); b_,m_=hits(SW,3,0,iR); print('CLIP',nm_,'shield/body',sum(a_),round(l_,3),'sword/body',sum(b_),round(m_,3))
def tr(P_,inv,m): 
    V=[];F=[]
    for q in P_: F.append(tuple(range(len(V),len(V)+len(q[0])))); V+=[m@(inv@p) for p in q[0]]
    return BVHTree.FromPolygons(V,F)
print('ATTACK sword/shield',[len(tr(SH,iL,q[2]).overlap(tr(SW,iR,q[3]))) for q in pa],'sword/left arm',[len(tr(SW,iR,q[3]).overlap(q[1])) for q in pa])
extra.append(part('sword',P,[A('sword')],'R_Hand',iR))
# cape: folded sheet cut to the torn hem of the art
ci=A('cape'); wd,ht=ci.size; a=np.array(ci.pixels[:],dtype=np.float32).reshape(ht,wd,-1)[::-1,:,:3]; bg=np.median(a[:6].reshape(-1,3),0); mk=np.abs(a-bg).sum(2)>.18
edge=[(14,404,848),(74,358,892),(300,310,940),(600,230,1018),(900,142,1106),(1085,88,1160)]; cols=[0,.09,.2,.3,.4,.5,.6,.7,.8,.91,1]; fold=[.030,.012,-.010,-.022,-.006,0,-.006,-.022,-.010,.012,.030]
ed=lambda y:[np.interp(y,[q[0] for q in edge],[q[i] for q in edge]) for i in(1,2)]; hem=[]; tops=[]
for c_ in cols:
    l,r_=ed(1085); x=l+(r_-l)*c_; x=min(max(x,l+14),r_-14); hem.append(max(np.where(mk[:,int(x)])[0])-10); x0=min(max(404+444*c_,418),834); tops.append(min(np.where(mk[:,int(x0)])[0])+12)
rows=[.0,.18,.38,.6,.8,1]; k=.43/1230; cz=.645; G=[]
for t_ in rows:
    row=[]
    for i,c_ in enumerate(cols):
        y=tops[i]+t_*(hem[i]-tops[i]); l,r_=ed(min(y,1085)); l+=13; r_-=13; x=l+(r_-l)*c_; z=cz-(y-18)*k; row.append((Vector((back-.014-.02*t_+fold[i]*(.45+.9*t_),-(x-626)*k,z)),px(x,y)))
    G.append(row)
P=[]
for off,s in((0,1),(.007,-1)):
    for a_,b_ in zip(G,G[1:]):
        for i in range(len(cols)-1): q=[a_[i],a_[i+1],b_[i+1],b_[i]]; P.append(([p+Vector((off,0,0)) for p,_ in q],[u for _,u in q]))
rim=[r_[0] for r_ in G]+G[-1][1:]+[r_[-1] for r_ in G[-2::-1]]
for a_,b_ in zip(rim,rim[1:]): P.append(([a_[0],b_[0],b_[0]+Vector((.007,0,0)),a_[0]+Vector((.007,0,0))],[a_[1],b_[1],b_[1],a_[1]]))
cp=part('cape',P,[ci],None,Matrix()); g1,g2,g0=(cp.vertex_groups.new(name=x) for x in('Cape1','Cape2','Spine'))
for v in cp.data.vertices: q=1-ss(.36,.52,v.co.z); top=ss(.60,.64,v.co.z); g2.add([v.index],q,'REPLACE'); g0.add([v.index],top,'REPLACE'); g1.add([v.index],max(0,1-q-top),'REPLACE')
extra.append(cp)
# --- one mesh, one atlas
S.frame_set(0); only(o)
for x in extra: x.select_set(True)
bpy.context.view_layer.objects.active=o; bpy.ops.object.join(); me=o.data; unwrap(o,'atlas',.003); at=bpy.data.images.new('knight_atlas',1024,1024); target(o,at); only(o); bk.margin=4; bpy.ops.object.bake(type='EMIT'); at.pack()
me.uv_layers.remove(me.uv_layers['src']); me.materials.clear(); m=bpy.data.materials.new('knight'); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=1; b.inputs['Metallic'].default_value=0; b.inputs['Specular IOR Level'].default_value=.1
t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=at; m.node_tree.links.new(t.outputs[0],b.inputs['Base Color']); me.materials.append(m)
for q in me.polygons: q.material_index=0; q.use_smooth=True
me.set_sharp_from_angle(angle=rad(25)); print('TOTAL tris',len(me.polygons),'bones',len(ad.bones))
arm.animation_data.action=None
for a_ in(RUN,ATT,IDLE,WHIRL,FALL,RISE):
    k_=arm.animation_data.nla_tracks.new(); k_.name=a_.name; z_=k_.strips.new(a_.name,0,a_); z_.action_slot=a_.slots[0]
bpy.ops.export_scene.gltf(filepath=dst,export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_image_format='JPEG',export_image_quality=65,export_optimize_animation_size=True,export_optimize_animation_keep_anim_armature=False)


def pack(path):
    """Stores the skin weights as bytes and the UVs as shorts (core glTF types): a third smaller."""
    import json, struct
    b = open(path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); body = b[28 + n:]
    views = [body[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']] for v in j['bufferViews']]
    for prim in (p for m in j['meshes'] for p in m['primitives']):
        for name, i in prim['attributes'].items():
            a = j['accessors'][i]
            if a['componentType'] != 5126 or not name.startswith(('WEIGHTS', 'TEXCOORD')): continue
            assert not a.get('byteOffset') and 'byteStride' not in j['bufferViews'][a['bufferView']]
            v = np.frombuffer(views[a['bufferView']], '<f4').reshape(a['count'], -1)
            if name.startswith('WEIGHTS'):
                w = np.floor(v / v.sum(1, keepdims=True) * 255 + .5).astype(int); w[np.arange(len(w)), w.argmax(1)] += 255 - w.sum(1)
                views[a['bufferView']] = w.astype('u1').tobytes(); a['componentType'] = 5121
            else:
                assert v.min() >= 0 and v.max() <= 1
                views[a['bufferView']] = np.floor(v * 65535 + .5).astype('<u2').tobytes(); a['componentType'] = 5123
            a['normalized'] = True; a.pop('min', None); a.pop('max', None)
    out = b''
    for v, data in zip(j['bufferViews'], views):
        v['byteOffset'] = len(out); v['byteLength'] = len(data); out += data + b'\0' * (-len(data) % 4)
    j['buffers'][0]['byteLength'] = len(out); t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4)
    open(path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(out)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(out), b'BIN\0') + out)


pack(dst)
