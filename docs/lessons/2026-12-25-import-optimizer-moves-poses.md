---
type: lesson
date: 2026-12-25
area: assets
links: [#333, #631, #699]
promote: ci-check
promoted-to: godot/tests/render/test_glb_imports.gd
---
# Godot's import optimizer moves an animated model off the poses Blender baked

## What happened
Imported animations are thinned by default. The Camp Cook's poses moved by up to 170 mm (measured in
the Cook's own work); the Razor
Moth's by up to 10 mm, the Scrap Goblin's by 36 mm and the Corrugated Orc's by 22 mm (model units).

## Evidence
Vertices posed from the imported clips against the GLB's own keys, every 24 fps frame. Moth with
`optimizer/enabled` on: die 10.3 mm, walk 2.3 mm; off: 0.0 mm on every frame.

## What we learnt
The GLB is not what plays. A film of the model in Blender does not show what the game draws; a chain
of rigid pieces comes apart (the Cook's right hand left his arm; `test_cook_hero_model.gd` holds it).

## Rule next time
An animated GLB imports with the animation optimizer off (`optimizer/enabled: false`).
