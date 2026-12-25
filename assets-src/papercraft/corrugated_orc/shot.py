import bpy,sys,os,math
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import orc
from mathutils import Vector
HERE=orc.HERE
def clean():
    bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene
    s.view_settings.view_transform='Standard'; return s
def cam(s,loc,tgt,ortho=None,lens=None):
    c=bpy.data.cameras.new('c'); o=bpy.data.objects.new('c',c); s.collection.objects.link(o); o.location=loc
    o.rotation_euler=(Vector(tgt)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); s.camera=o
    if ortho: c.type='ORTHO'; c.ortho_scale=ortho
    else: c.angle=math.radians(lens or 20)
    return o
CY=(1085-565.5)/1057
VIEWS={'front':((5,.5/1057,CY),(0,.5/1057,CY)),'left':((-7.5/1057,5,CY),(-7.5/1057,0,CY)),'back':((-5,.5/1057,CY),(0,.5/1057,CY))}
def sil(s,obs_vis,out,view):
    s.render.engine='BLENDER_WORKBENCH'; s.render.film_transparent=True; s.display.shading.light='FLAT'; s.display.shading.color_type='SINGLE'; s.display.shading.single_color=(1,1,1); s.display.render_aa='OFF'
    s.render.resolution_x=1391; s.render.resolution_y=1131; s.render.filepath=out; cam(s,*VIEWS[view],ortho=1391/1057); bpy.ops.render.render(write_still=True)
def lights(s,strength=1.0):
    w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=.33*strength
def sun(s,rot,e,ang=25,parent=None):
    l=bpy.data.lights.new('s','SUN'); l.energy=e; l.angle=math.radians(ang); o=bpy.data.objects.new('s',l); o.rotation_euler=[math.radians(a) for a in rot]; s.collection.objects.link(o)
    if parent: o.parent=parent
    return o
def cycles(s,n=24):
    s.render.engine='CYCLES'; s.cycles.samples=n; s.cycles.use_denoising=True; s.cycles.max_bounces=3; s.render.film_transparent=True
    try:
        p=bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type='METAL'; p.get_devices()
        for d in p.devices: d.use=True
        s.cycles.device='GPU'
    except Exception as e: print('cpu',e)
ARM={'chest_armour','belts','skirt','shoulder_plate_R','shoulder_plate_L'}
PROP={'shield','club'}
