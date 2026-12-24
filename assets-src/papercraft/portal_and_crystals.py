"""The portal and the purple crystals (#621), from their coloured low-poly meshes.

Joins a door disc with its own UVs to the portal, so the game can draw the moving ink on it, and
brightens the crystals' purple. The meshes come from the owner's pictures through Tripo and are
kept outside the repo.

  Blender -b --factory-startup -P portal_and_crystals.py -- <mesh folder> <out folder>
"""
import bpy, sys, math
from mathutils import Vector
A,OUT=sys.argv[-2]+'/',sys.argv[-1]
def load(n):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=A+n+'_vc.glb')
    o=[x for x in bpy.context.scene.objects if x.type=='MESH'][0]; bpy.context.view_layer.objects.active=o; o.select_set(True); return o
def save(n): bpy.ops.export_scene.gltf(filepath=OUT+'/'+n+'.glb',export_format='GLB',export_vertex_color='NAME',export_vertex_color_name='Col',export_all_vertex_colors=False)
o=load('portal'); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
me=o.data; bb=[Vector(c) for c in o.bound_box]; d=[max(b[i] for b in bb)-min(b[i] for b in bb) for i in range(3)]; print('PORTAL size',[round(x,3) for x in d],[a.name for a in me.color_attributes])
if me.color_attributes[0].name!='Col': me.color_attributes[0].name='Col'
thin=0 if d[0]<d[1] else 1; h=d[2]
hits=[]
for s in (1,-1):
    f=Vector((0,0,h*.45)); f[thin]=s*3; v=Vector((0,0,0)); v[thin]=-s
    ok,p,nrm,i=o.ray_cast(f,v); hits.append((s,ok,round(p[thin],3)))
print('door',thin,hits)
s,_,at=hits[0]
def add(vs,fs,name):
    m=bpy.data.meshes.new(name); m.from_pydata(vs,[],fs); c=m.color_attributes.new('Col','FLOAT_COLOR','CORNER')
    for x in c.data: x.color=(1,1,1,1)
    ob=bpy.data.objects.new(name,m); bpy.context.scene.collection.objects.link(ob)
    want=Vector((0,0,0)); want[thin]=s
    if m.polygons[0].normal.dot(want)<0: m.flip_normals()
    mm=bpy.data.materials.new(name); m.materials.append(mm); return ob
def disc():
    vs=[];fs=[];n=20
    c=Vector((0,0,h*.42)); c[thin]=at+s*.01; vs.append(c)
    for k in range(n):
        a=2*math.pi*k/n; p=Vector((0,0,h*.42+math.sin(a)*h*.45)); p[1-thin]=math.cos(a)*.34; p[thin]=at+s*.01; vs.append(p)
    for k in range(n): fs.append((0,1+k,1+(k+1)%n))
    ob=add(vs,fs,'door'); m=ob.data; m.materials.clear(); m.materials.append(bpy.data.materials.new('PK_PortalDoor'))
    uv=m.uv_layers.new(name='UVMap')
    for l in m.loops:
        q=m.vertices[l.vertex_index].co; uv.data[l.index].uv=(q[1-thin]/.68+.5,(q.z-h*.42)/(h*.9)+.5)
    return ob
obs=[disc()]
for x in obs: x.select_set(True)
bpy.context.view_layer.objects.active=o; bpy.ops.object.join(); print('TRIS portal',sum(len(p.vertices)-2 for p in o.data.polygons),[m.name for m in o.data.materials]); save('portal')
o=load('crystals'); me=o.data; c=me.color_attributes[0]; c.name='Col'
for x in c.data:
    r,g,b,a=x.color
    if b>g*1.8: x.color=(min(1,r*1.25+.02),g*1.6+.012,min(1,b*1.75+.03),a)
bb=[Vector(q) for q in o.bound_box]; print('CRYSTALS size',[round(max(b[i] for b in bb)-min(b[i] for b in bb),3) for i in range(3)]); save('crystals')
