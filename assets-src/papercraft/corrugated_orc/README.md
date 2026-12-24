# Corrugated Orc build scripts

These built `godot/assets/models/enemies/corrugated_orc.glb`: shapes and card by script in
Blender, card surface from Tripo parts, rig and clips by script, then three passes on the GLB.

## Inputs (not in this repo)

- `$KINGDOM_ART`: the art folder. Step 2 reads six Tripo parts in `foes/corrugated-orc/`, and
  stops if one is missing: `v2/models/raw/<name>/<name>.glb` for `body`, `chest_armour`,
  `belts_skirt` and `shoulder_plate`, and `models/raw/<name>/<name>.glb` for `shield` and `club`.
- `$ORC_WORK`: a work folder (default `$KINGDOM_ART/foes/corrugated-orc/work`). Before step 1 it
  needs `tex/{olive,brown,tan}.png` (card swatches) and
  `ref/{master_front,master_back,master_left,shield,club}.png` (the approved pictures).
  No script here makes these two sets.

## Order

`B` is `blender -b --factory-startup -noaudio --python-exit-code 1 -P`, `W` is the work folder.

| Step | Command | Writes |
| --- | --- | --- |
| 1 | `B game.py` | `W/out/game_uv.blend` (shapes from `orc.py`, hidden faces cut, UVs) |
| 2 | `B tripo_import.py` | `W/tripo/<part>.blend` |
| 3 | `B tripo_views.py` | `W/tripo/w_*.png` (flat views of the Tripo parts) |
| 4 | `B v3_swatch.py` | `W/tex_v3/*.png` |
| 5 | `B v3_uv.py` | `W/out/v3_uv.blend` (UVs for the 512 px map) |
| 6 | `B v3_bake.py -- col`, then `-- id` | `W/out/v3_{col,id}.npy` |
| 7 | `B v3_post.py` | `W/v3/orc_v3_{512,1024}.png` |
| 8 | `UVB=v3_uv.blend B export.py -- W/v3/orc_v3_512.png orc_game.glb` | the still model |
| 9 | `B anim.py -- orc_game.glb rigged.glb overlaps.csv` | rig and the clips walk, attack, hit, die |
| 10 | `python3 map_webp.py W/v3/orc_v3_512.png orc.webp`, then `python3 repack.py rigged.glb packed.glb orc.webp` | the map as WebP (needs `cwebp`), then a smaller GLB |
| 11 | `python3 hold.py packed.glb held.glb` | the shield fixed to the forearm in every clip |
| 12 | `B pose.py -- held.glb corrugated_orc.glb packed.glb` | the shield upright in the attack |

A new run of step 9 loses the two fixes, so run 10 to 12 again after it.

The other files are modules: `shot.py`, `orc_checks.py`, `glb.py`, `pieces.py`, `write.py`,
`angle.py`, and `../motion.py` for the clips.

Checked with Blender 5.2 and cwebp 1.6.0: `map_webp.py` on the art folder's 512 px PNG gave the
shipped map byte for byte, and steps 9 to 12 gave the shipped GLB byte for byte. Steps 1 to 8 ran
through and gave 1,938 triangles; their 512 px PNG differs from the art folder's by at most 2 of
255 per channel, so a full run from step 1 does not give the shipped bytes.
