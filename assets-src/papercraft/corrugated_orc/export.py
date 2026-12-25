import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from shot import *
bpy.ops.wm.open_mainfile(filepath=f'{HERE}/out/'+os.environ.get('UVB','game_uv.blend')); s=bpy.context.scene
tex=sys.argv[-2]; out=sys.argv[-1]
gm=bpy.data.materials.new('orc_card'); gm.use_nodes=True; nt=gm.node_tree; b=nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=.95; b.inputs['Specular IOR Level'].default_value=.1
t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(tex); nt.links.new(t.outputs[0],b.inputs['Base Color']); gm.use_backface_culling=False
for o in s.objects:
    if o.type=='MESH':
        o.data.materials.clear(); o.data.materials.append(gm)
        for f in o.data.polygons: f.material_index=0; f.use_smooth=False
        for k in('wp','par'): del o[k]
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',use_selection=True,export_yup=True,export_animations=False,export_image_format='AUTO'); print('OK glb',os.path.getsize(out))
