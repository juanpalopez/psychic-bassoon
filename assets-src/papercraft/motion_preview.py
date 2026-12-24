"""Frames of one clip of a unit's GLB as the game plays it, for GIFs and contact sheets (#630):
the side on the left, the game's camera (60 degrees above) on the right, the body travelling
over a ruled road so a sliding foot shows.

  blender -b --factory-startup --python-exit-code 1 --python motion_preview.py -- \\
      unit.glb clip out_folder seconds cycle_seconds speed rate

`cycle_seconds` is how long one round of the clip takes in the game (the stride over the speed
for a walk, the clip's own length otherwise; negative for a clip that stops on its last pose),
`speed` how fast the body goes (model metres a second) and `rate` the poses a second.
"""
import bpy,sys,math
from mathutils import Vector
glb,clip,out,seconds,cycle,speed,rate=sys.argv[sys.argv.index('--')+1:]
seconds,cycle,speed,rate=float(seconds),float(cycle),float(speed),float(rate)
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; S.render.fps=24
bpy.ops.import_scene.gltf(filepath=glb)
arm=[x for x in S.objects if x.type=='ARMATURE'][0]
for x in [x for x in S.objects if x.type=='MESH' and not x.vertex_groups]: bpy.data.objects.remove(x)
act=[a for a in bpy.data.actions if a.name==clip or a.name.startswith(clip+'_')][0]
ad=arm.animation_data_create()
for t in list(ad.nla_tracks): ad.nla_tracks.remove(t)
ad.action=act; ad.action_slot=act.slots[0]; last=act.frame_range[1]
def paint(name,col):
    m=bpy.data.materials.new(name); m.diffuse_color=col; return m
def quad(x0,x1,y0,y1,z,m):
    me=bpy.data.meshes.new('q'); me.from_pydata([(x0,y0,z),(x1,y0,z),(x1,y1,z),(x0,y1,z)],[],[(0,1,2,3)]); me.materials.append(m)
    S.collection.objects.link(bpy.data.objects.new('q',me))
light,dark=paint('light',(.55,.47,.36,1)),paint('dark',(.40,.33,.25,1))
for i in range(-20,40): quad(i*.25,(i+1)*.25,-1.6,1.6,-.004,light if i%2 else dark)
S.render.engine='BLENDER_WORKBENCH'; sh=S.display.shading; sh.light='STUDIO'; sh.color_type='TEXTURE'; sh.show_shadows=True
S.display.light_direction=(.3,-.4,.85); S.view_settings.view_transform='Standard'; S.view_settings.exposure=1.1
S.world=bpy.data.worlds.new('w'); S.world.color=(.33,.40,.50)
cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; co=bpy.data.objects.new('c',cam); S.collection.objects.link(co); S.camera=co
S.render.resolution_x=S.render.resolution_y=360
n=int(round(seconds*24)); span=speed*seconds
for i in range(n):
    t=i/24; at=math.floor(t*rate+1e-4)/rate
    frame=(at/abs(cycle)%1.0)*last if cycle>0 else min(at/abs(cycle),1.0)*last
    S.frame_set(int(frame+.5)); arm.location.x=speed*t-span/2
    for name,pitch in(('side',12),('game',60)):
        p=math.radians(pitch); look=Vector((0,0,.45)); look.x=.05; d=Vector((0,-math.cos(p),math.sin(p)))
        co.location=look+d*6; co.rotation_euler=(math.radians(90-pitch),0,0); cam.ortho_scale=max(1.4,span+1.0) if speed else 1.9
        S.render.filepath=f'{out}/{name}{i:03d}.png'; bpy.ops.render.render(write_still=True)
