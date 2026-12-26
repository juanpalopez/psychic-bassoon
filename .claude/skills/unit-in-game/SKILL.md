---
name: unit-in-game
description: Put a finished unit, tower or prop model into Kingdom of the Fold - the GLB and its import settings, the CREDITS row, the view's constants, tests, captures and the pull request. Use it for step 9 of create-asset, or whenever someone asks to add, swap or replace a model in the Godot game, or a new model looks wrong, slides or stutters in the game though it looked right in Blender.
---

# Put a unit in the game

Read `create-asset` first when you come here directly: its shared rules (public repo, signed URLs, credits, never overwrite approved files), its gates and the meaning of `<art>` apply to this step.

Step 9 of `create-asset`. The owner has approved the clips; this step changes no shape, no motion and no sound.

- GLB in `godot/assets/models/`, a row in `assets/CREDITS.md` that names Tripo when it was used, and `pnpm check:assets` green. The asset folder has a size budget: check the room left before you start, not at the end.
- Tests: the clips a unit needs exist, death plays to its end and the unit then leaves, triangles are within the target. Goldens and `godot/sim` do not change for art.
- Captures at the closest zoom, the start zoom and the overview, next to units that already look right.
- 60 fps with 80 foes on the owner's phone is the hard limit. Triangle and size budgets are targets; a PR over one says why.
- At most 300 production lines, one unit per PR, then the usual adversarial review.
- Import file: `animation/fps=24` for every new unit, with a test on the clip lengths, because a wrong value resamples the clip and the feet slip.
- A model with its own painted map: set `gltf/embedded_image_handling=3` and `import_script/path="res://tools/compress_model_textures.gd"` in the import file (the defaults do neither), or the map is stored lossless and makes the download larger. A new picture in `assets/textures/paper` uses `compress/mode=1` with quality 0.9. `test_texture_storage.gd` checks both.
- Crowd foes: set the stride length in `FoesView` to the stride of the walk clip, because the view plays the walk by distance. A hero's clips play by time (`knight_model.gd`): the stride and length of the run clip must match the hero's speed. Look at the feet in the game either way.
- The sounds of its table are wired as `unit-sound` says, and the silent moments stay silent. While the sound files may not be committed, say so in the PR and leave the old sounds in place.
- Reimport after you copy a new GLB, or Godot shows the old one.
- A unit that fights is captured fighting: it faces its opponent, the item is in the hand and the shield is upright.
