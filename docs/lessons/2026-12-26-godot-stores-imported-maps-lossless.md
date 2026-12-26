---
type: lesson
date: 2026-12-26
area: assets
links: [#708, #719]
promote: ci-check
promoted-to: godot/tests/render/test_texture_storage.gd
---
# Godot stores a new model's painted map lossless

## What happened
The exported game file had grown to 20.3 MB. Almost half was maps and paper pictures that come from
lossy files and were stored lossless.

## Evidence
The knight's map is 233 KB in its GLB and made a 2.9 MB scene. A new GLB with the default settings
gets `gltf/embedded_image_handling=1`, which extracts the map with `compress/mode=0` (564 KB for the
Scrap Goblin's), and the first version of the test let it through.

## What we learnt
Both ways of importing a map keep it lossless, so a test must ask for the class it wants.

## Rule next time
Import a model with a painted map with `gltf/embedded_image_handling=3` and the import script
`tools/compress_model_textures.gd`, and a colour picture with `compress/mode=1` at quality 0.9.
