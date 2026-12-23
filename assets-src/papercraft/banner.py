"""The purple crown banner that hangs on the cliffs (#621), from the owner's picture.

It looks along Blender's -y (Godot's +z), its bar's middle is the origin and it hangs down 1 m.

  Blender -b --factory-startup -P banner.py -- <out folder>
"""
import sys

import bpy

OUT = sys.argv[-1]
PURPLE, FOLD, SHADE = (0.27, 0.06, 0.50), (0.36, 0.09, 0.62), (0.20, 0.04, 0.39)
GOLD, GOLD_LIGHT, GOLD_DARK = (1.0, 0.60, 0.06), (1.0, 0.78, 0.18), (0.80, 0.40, 0.03)
WOOD, WOOD_DARK = (0.42, 0.16, 0.06), (0.24, 0.08, 0.03)

verts, faces, colours = [], [], []


def face(points, colour):
    """One flat card facing the viewer: (x, z, how far it stands out)."""
    start = len(verts)
    verts.extend((x, -out, z) for x, z, out in points)
    faces.append(tuple(range(start, start + len(points))))
    colours.append(colour)


def box(x0, x1, z0, z1, out0, out1, colour, dark):
    face([(x0, z0, out1), (x1, z0, out1), (x1, z1, out1), (x0, z1, out1)], colour)
    face([(x0, z1, out1), (x1, z1, out1), (x1, z1, out0), (x0, z1, out0)], colour)
    face([(x0, z0, out0), (x1, z0, out0), (x1, z0, out1), (x0, z0, out1)], dark)
    face([(x0, z0, out0), (x0, z0, out1), (x0, z1, out1), (x0, z1, out0)], dark)
    face([(x1, z0, out1), (x1, z0, out0), (x1, z1, out0), (x1, z1, out1)], dark)


# the cloth's outline (gold), then the purple inside it, folded in three panels
W, T, B, V = 0.31, -0.05, -0.86, -0.77
face([(-W, B, 0.05), (-W + 0.05, -1.0, 0.05), (0, V, 0.05), (0, T, 0.05), (-W, T, 0.05)], GOLD)
face([(W, B, 0.05), (W, T, 0.05), (0, T, 0.05), (0, V, 0.05), (W - 0.05, -1.0, 0.05)], GOLD_DARK)
w, t, b, v, o = 0.262, -0.095, -0.85, -0.715, 0.062
face([(-w, b, o), (-w + 0.035, -0.925, o), (-0.1, -0.805, o + 0.012), (-0.1, t, o + 0.012), (-w, t, o)], SHADE)
face([(-0.1, -0.805, o + 0.012), (0, v, o + 0.012), (0.1, -0.805, o + 0.012), (0.1, t, o + 0.012), (-0.1, t, o + 0.012)], FOLD)
face([(w, b, o), (w, t, o), (0.1, t, o + 0.012), (0.1, -0.805, o + 0.012), (w - 0.035, -0.925, o)], PURPLE)
# the folded crown
c, p = 0.085, 0.115
face([(-0.15, -0.52, c), (0, -0.52, c), (0, -0.44, p), (-0.105, -0.475, p)], GOLD_DARK)
face([(0, -0.52, c), (0.15, -0.52, c), (0.105, -0.475, p), (0, -0.44, p)], GOLD_DARK)
face([(-0.15, -0.52, c), (-0.105, -0.475, p), (-0.2, -0.34, c)], GOLD)
face([(-0.105, -0.475, p), (-0.078, -0.42, c), (-0.2, -0.34, c)], GOLD_LIGHT)
face([(-0.105, -0.475, p), (0, -0.44, p), (0, -0.29, c), (-0.078, -0.42, c)], GOLD_LIGHT)
face([(0, -0.44, p), (0.105, -0.475, p), (0.078, -0.42, c), (0, -0.29, c)], GOLD)
face([(0.105, -0.475, p), (0.2, -0.34, c), (0.078, -0.42, c)], GOLD_LIGHT)
face([(0.105, -0.475, p), (0.15, -0.52, c), (0.2, -0.34, c)], GOLD)
# the bar, its end blocks and the two loops
box(-0.38, 0.38, -0.028, 0.028, 0.02, 0.09, WOOD, WOOD_DARK)
for x in (-0.4, 0.4):
    box(x - 0.045, x + 0.045, -0.045, 0.045, 0.0, 0.11, WOOD, WOOD_DARK)
for x in (-0.2, 0.2):
    box(x - 0.045, x + 0.045, -0.12, 0.036, 0.03, 0.105, FOLD, SHADE)

bpy.ops.wm.read_factory_settings(use_empty=True)
mesh = bpy.data.meshes.new("banner")
mesh.from_pydata(verts, [], faces)
paint = mesh.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
for poly, colour in zip(mesh.polygons, colours):
    for loop in poly.loop_indices:
        paint.data[loop].color = (*colour, 1.0)
mesh.materials.append(bpy.data.materials.new("PK_Painted"))
thing = bpy.data.objects.new("banner", mesh)
bpy.context.scene.collection.objects.link(thing)
print("TRIS banner", sum(len(p.vertices) - 2 for p in mesh.polygons))
bpy.ops.export_scene.gltf(filepath=OUT + "/banner.glb", export_format="GLB",
                          export_vertex_color="NAME", export_vertex_color_name="Col",
                          export_all_vertex_colors=False)
