# Join a unit's pieces into one mesh and one material for the game.
# blender -b --factory-startup --python-exit-code 1 -P prep.py -- <source glb> <out glb> <kind>
# kind: shaman, golem or moth. The source GLBs are in the owner's art folder, not in this repo.
# Also writes <out glb>.png, the map before it is encoded. The map is named after <out glb>, so
# name it as in godot/assets/models/enemies to get the shipped bytes.
import bpy, os, sys, math, numpy as np
from mathutils import Matrix, Vector
src, dst, kind = sys.argv[sys.argv.index('--') + 1:]
src, dst = os.path.abspath(src), os.path.abspath(dst)  # Blender reads a bare path from /
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
bpy.context.view_layer.update()
obs = {o.name.split('.')[0]: o for o in bpy.context.scene.objects if o.type == 'MESH'}

def turn(o, axis, deg):  # about a world axis, as the artist's render script poses it
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = Matrix.Rotation(math.radians(deg), 4, Vector(axis)).to_quaternion() @ o.rotation_quaternion

if kind == 'shaman':
    bpy.data.objects.remove(obs.pop('puddle'))  # only the death shows it
    turn(obs['upper_arm_L'], (1, 0, 0), -14)    # the empty arm relaxes, as approved
    turn(obs['upper_arm_L'], (0, 1, 0), -6)
    bpy.context.view_layer.update()

# the one map: the card material's picture
card = [m for m in bpy.data.materials if m.name.endswith('_card')][0]
image = [n for n in card.node_tree.nodes if n.type == 'TEX_IMAGE'][0].image
size = image.size[0]
pixels = np.array(image.pixels[:], np.float32).reshape(size, size, 4)

# shine per loop: 0 for card, more where the model glows
eye_uv = None
for name, o in obs.items():
    me = o.data
    if not me.uv_layers:
        me.uv_layers.new(name='UVMap')
        eye_uv = o
    else:
        me.uv_layers[0].name = 'UVMap'

if eye_uv is not None:  # the eyes have no uv: give them a swatch of their colour in a free block
    used = np.zeros((size, size), bool)
    for o in obs.values():
        if o is eye_uv:
            continue
        uv = o.data.uv_layers[0].uv
        for f in o.data.polygons:
            p = np.array([uv[i].vector[:] for i in f.loop_indices]) * size
            lo = np.clip(np.floor(p.min(0)).astype(int) - 2, 0, size)
            hi = np.clip(np.ceil(p.max(0)).astype(int) + 2, 0, size)
            used[lo[1]:hi[1], lo[0]:hi[0]] = True
    block = 16
    free = [(x, y) for y in range(0, size, block) for x in range(0, size, block) if not used[y:y + block, x:x + block].any()]
    assert free, 'no free block for the eyes'
    x, y = free[0]
    eye = [n for n in bpy.data.materials if n.name.endswith('eye_glow')][0].node_tree.nodes['Principled BSDF']
    lin = np.array(eye.inputs['Emission Color'].default_value[:3])
    srgb = np.where(lin > .0031308, 1.055 * lin ** (1 / 2.4) - .055, lin * 12.92)
    pixels[y:y + block, x:x + block, :3] = srgb
    pixels[y:y + block, x:x + block, 3] = 1
    for d in eye_uv.data.uv_layers[0].uv:
        d.vector = ((x + block / 2) / size, (y + block / 2) / size)
    print('OK eye swatch', x, y, srgb.round(3))

for name, o in obs.items():
    me = o.data
    shine = np.zeros(len(me.polygons))
    for f in me.polygons:
        m = me.materials[f.material_index].name
        if 'eye_glow' in m:
            shine[f.index] = 0.6
        elif 'ink_glow' in m:
            shine[f.index] = 0.3
    if kind != 'moth':
        col = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER')
        for f in me.polygons:
            for i in f.loop_indices:
                col.data[i].color = (1, 1, 1, 1 - shine[f.index])
        me.color_attributes.active_color = col
        me.color_attributes.render_color_index = 0

# the pictures carry no metadata: write the pixels into a fresh image
fresh = bpy.data.images.new('map', size, size, alpha=False)
fresh.pixels = pixels.ravel().tolist()
fresh.filepath_raw = dst + '.png'
fresh.file_format = 'PNG'
fresh.save()
loaded = bpy.data.images.load(dst + '.png')
loaded.name = {'shaman': 'ink_shaman', 'golem': 'cardboard_golem', 'moth': 'razor_moth'}[kind]

mat = bpy.data.materials.new(loaded.name)
mat.use_nodes = True
nt = mat.node_tree
b = nt.nodes['Principled BSDF']
b.inputs['Roughness'].default_value = .95
b.inputs['Specular IOR Level'].default_value = .1
t = nt.nodes.new('ShaderNodeTexImage')
t.image = loaded
nt.links.new(t.outputs[0], b.inputs['Base Color'])
mat.use_backface_culling = False
for o in obs.values():
    o.data.materials.clear()
    o.data.materials.append(mat)
    for f in o.data.polygons:
        f.material_index = 0

# bake every piece's place into its points, face -Y (the game's +Z), stand on 0. Only the height is
# moved: the piece's middle stays where the source file has it
spin = Matrix.Rotation(math.radians(-90), 4, 'Z')
world = {n: o.matrix_world.copy() for n, o in obs.items()}
for n, o in obs.items():
    o.data = o.data.copy()
for n, o in obs.items():
    o.parent = None
    o.matrix_world = Matrix.Identity(4)
    o.data.transform(spin @ world[n])
    if world[n].determinant() < 0:
        o.data.flip_normals()
for o in list(bpy.context.scene.objects):
    if o.type != 'MESH':
        bpy.data.objects.remove(o)
bpy.ops.object.select_all(action='DESELECT')
for o in obs.values():
    o.select_set(True)
first = next(iter(obs.values()))
bpy.context.view_layer.objects.active = first
bpy.ops.object.join()
one = bpy.context.view_layer.objects.active
one.name = loaded.name
one.data.name = loaded.name
for k in list(one.keys()):
    del one[k]
low = min(v.co.z for v in one.data.vertices)
one.data.transform(Matrix.Translation((0, 0, -low)))
p = [v.co for v in one.data.vertices]
one.data.calc_loop_triangles()
print('OK', kind, 'tris', len(one.data.loop_triangles), 'size', [round(max(v[i] for v in p) - min(v[i] for v in p), 4) for i in range(3)])
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', use_selection=True, export_yup=True,
    export_animations=False, export_extras=False, export_image_format='WEBP', export_image_quality=90,
    export_vertex_color='ACTIVE' if kind != 'moth' else 'NONE', export_all_vertex_colors=False,
    export_active_vertex_color_when_no_material=True)
