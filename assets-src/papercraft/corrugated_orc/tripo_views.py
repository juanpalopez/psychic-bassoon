import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from shot import *
for n in('body','chest_armour','belts_skirt','shoulder_plate','shield','club'):
    bpy.ops.wm.open_mainfile(filepath=f'{HERE}/tripo/{n}.blend'); s=bpy.context.scene; s.view_settings.view_transform='Standard'
    o=[o for o in s.objects if o.type=='MESH'][0]
    s.render.engine='BLENDER_WORKBENCH'; s.display.shading.light='FLAT'; s.display.shading.color_type='TEXTURE'; s.render.resolution_x=s.render.resolution_y=2400
    for v,d in(('px',(1,0,0)),('nx',(-1,0,0)),('py',(0,1,0)),('pz',(0,0,1))):
        cam(s,Vector(d)*4,(0,0,0),ortho=1.06); s.render.filepath=f'{HERE}/tripo/w_{n}_{v}.png'; bpy.ops.render.render(write_still=True)
print('OK')
