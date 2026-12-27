# Asset credits

Every file in `godot/assets/` is listed here with its source and licence. CI (`pnpm check:assets`) fails when a file there is missing from this list, when this list names a file that is gone, or when a row does not say CC0 or `Owned by the owner (all rights reserved)` (fonts may also say `SIL OFL 1.1`). Allowed sources: CC0 packs (the licence was confirmed from the licence file inside the downloaded pack) and the owner's own models, which the owner owns and does not dedicate to the public domain (the row says `Owned by the owner (all rights reserved)`; the code is all rights reserved too, see `LICENSE`). Models and assets generated with Tripo on the owner's account are allowed and count as the owner's own (owner, 2026-12-23, `docs/lessons/2026-12-23-tripo-for-assets.md`); their row names Tripo as a source.

## Models

The greybox draws primitives, except the owner's models below. When a model is added, add a row for it here, as a table line that starts with the file path in backticks (path relative to `godot/assets/`, then source, licence and edits).

| File | Source | Licence | Edits |
| --- | --- | --- | --- |
| `models/enemies/scrap_goblin.glb` | Original, the owner (Scrap Goblin, 1,508 triangles, 17 bones, clips walk, attack, hit, die; body generated with Tripo from the owner's own character art, then low-poly, rig, scraper and clips in Blender with Claude, `assets-src/papercraft/unit_goblin.py`) | Owned by the owner (all rights reserved) | drawn by `render/foes_view.gd` |
| `models/enemies/corrugated_orc.glb` | Original, the owner (papercraft Corrugated Orc, 1,938 triangles, over the 800 to 1,200 target to keep its folds clean, 38 rigid bones, clips walk, attack, hit, die; modelled in Blender with Claude, card surface from Tripo on the owner's account; map and animation data repacked smaller; scripts in `assets-src/papercraft/corrugated_orc/`) | Owned by the owner (all rights reserved) | drawn by `render/foes_view.gd` |
| `models/enemies/cardboard_golem.glb` | Original, the owner (papercraft Cardboard Golem, 4,662 triangles, one 1,024 px map, still with no clips yet; shapes and paint by script in Blender with Claude; those scripts are in the owner's art folder, not in this repo; pieces joined for the game by `assets-src/papercraft/still_conversion/prep.py`) | Owned by the owner (all rights reserved) | drawn by `render/foes_view.gd` |
| `models/enemies/razor_moth.glb` | Original, the owner (origami Razor Moth, 760 triangles, under the 800 to 1,200 target, one 512 px map, 12 bones, one weight a vertex, flight, hit and death clips at 24 poses a second, no attack; shapes, rig and clips in Blender with Claude by scripts in the owner's art folder, not in this repo, card surface from Tripo on the owner's account) | Owned by the owner (all rights reserved) | drawn by `render/foes_view.gd` |
| `models/enemies/ink_shaman.glb` | Original, the owner (papercraft Ink Shaman, 1,304 triangles, over the 800 to 1,200 target to keep the robe strips and the bottle, one 512 px map, still with no clips yet; shapes in Blender with Claude by scripts in the owner's art folder, not in this repo, card surface from Tripo on the owner's account; pieces joined for the game by `assets-src/papercraft/still_conversion/prep.py`) | Owned by the owner (all rights reserved) | drawn by `render/foes_view.gd` |
| `models/heroes/knight_of_cardboard.glb` | Original, the owner (Knight of Cardboard, 6,208 triangles, over the 3,000 to 5,000 target to keep 42 separate rigid pieces, 43 bones, one 1,024 px map, clips idle, run, attack, whirl, fall, rise; Blender model scripted with Claude; its paint is partly from a Tripo texture run on the owner's account and partly from pictures made with Codex on the owner's account from the owner's art; the build scripts are in the owner's private art folder, whose private backup is approved) | Owned by the owner (all rights reserved) | drawn by `render/knight_model.gd` |
| `models/heroes/camp_cook.glb` | Original, the owner (papercraft Camp Cook, 1,395 triangles, 3 parts, clips idle, walk, attack, splash, fall, rise; `assets-src/papercraft/unit_camp_cook.py`) | Owned by the owner (all rights reserved) | not used yet (the hero is not in the game) |
| `models/heroes/camp_cook_hero.glb` | Original, the owner (Camp Cook, scripted with Claude, card swatches from the owner's Tripo account; 5,692 triangles, over the 3,000 to 5,000 of a boss that a hero counts as, mostly the head with its face and hair (about 2,000) and the hands with separate fingers, not yet reduced; one 1024 px map, 22 bones, clips idle, run, attack, splash, fall, rise) | Owned by the owner (all rights reserved) | not in a normal game yet: the Cook is not a hero in the sim (#631) |
| `models/heroes/camp_cook_food.glb` | Original, the owner (the Camp Cook's thrown food, cut from the same model; no texture of its own) | Owned by the owner (all rights reserved) | not in a normal game yet (#631) |
| `models/towers/spool_guard.glb` | Original, the owner (papercraft Spool Guard, 2,109 triangles, 3 parts, clips idle, fire, covered from `textures/paper/craft_sheet.png`; `assets-src/papercraft/tower_spool_guard.py`) | Owned by the owner (all rights reserved) | drawn by `render/tower_view.gd` |
| `models/towers/thimble_mortar.glb` | Original, the owner (papercraft Thimble Mortar, 2,273 triangles, 5 parts, clips idle, fire, covered from `textures/paper/craft_sheet.png`; `assets-src/papercraft/tower_thimble_mortar.py`) | Owned by the owner (all rights reserved) | drawn by `render/tower_view.gd` |
| `models/towers/prism_spire.glb` | Original, the owner (papercraft Prism Spire, 2,568 triangles, 3 parts, no clips, covered from `textures/paper/spire_sheet.png`; `assets-src/papercraft/tower_prism_spire.py`) | Owned by the owner (all rights reserved) | drawn by `render/tower_view.gd` |
| `models/towers/guard_tent.glb` | Original, the owner (papercraft Guard Tent, 711 triangles, 3 parts, clips idle, deploy; `assets-src/papercraft/tower_guard_tent.py`) | Owned by the owner (all rights reserved) | drawn by `render/tower_view.gd` |
| `models/towers/kitchen_mess_tent.glb` | Original, the owner (papercraft Kitchen Mess Tent, 1,555 triangles, 3 parts, clips idle, serve; `assets-src/papercraft/tower_mess_tent.py`) | Owned by the owner (all rights reserved) | drawn by `render/tower_view.gd` |
| `models/units/guard.glb` | Original, the owner (papercraft guard of the Guard Tent, 672 triangles, 3 parts, clips idle, strike, fall, rise; `assets-src/papercraft/unit_guard.py`) | Owned by the owner (all rights reserved) | drawn by `render/guards_view.gd` |
| `models/towers/heartstone.glb` | Original, the owner (papercraft origami Heartstone, 92 triangles, static; `assets-src/papercraft/godot_kit.py`) | Owned by the owner (all rights reserved) | drawn by `render/board.gd` |
| `models/terrain/overlay_bridge_deck.glb` | Original, the owner (greybox terrain piece) | Owned by the owner (all rights reserved) | none |
| `models/terrain/overlay_bridge_rail.glb` | Original, the owner (greybox terrain piece) | Owned by the owner (all rights reserved) | none |
| `models/terrain/overlay_socket_built_2x2.glb` | Original, the owner (greybox terrain piece) | Owned by the owner (all rights reserved) | none |
| `models/terrain/overlay_socket_empty_2x2.glb` | Original, the owner (papercraft pencil circle, `assets-src/papercraft/godot_kit.py`) | Owned by the owner (all rights reserved) | drawn by `render/board.gd` |
| `models/terrain/terrain_foil_river.glb` | Original, the owner (greybox terrain piece) | Owned by the owner (all rights reserved) | none |
| `models/terrain/portal.glb` | Original, the owner (the Blot's stone portal, from the owner's picture through Tripo), `assets-src/papercraft/portal_and_crystals.py` | Owned by the owner (all rights reserved) | drawn by `render/landmarks.gd` |
| `models/terrain/crystals.glb` | Original, the owner (purple paper crystals, from the owner's picture through Tripo), `assets-src/papercraft/portal_and_crystals.py` | Owned by the owner (all rights reserved) | drawn by `render/landmarks.gd` |
| `models/terrain/banner.glb` | Original, the owner (purple crown banner, from the owner's picture, scripted with Claude), `assets-src/papercraft/banner.py` | Owned by the owner (all rights reserved) | drawn by `render/banners.gd` |
| `models/terrain/decor_tree_pine.glb` | Original, the owner (papercraft folded pine tree), `assets-src/papercraft/godot_kit.py` | Owned by the owner (all rights reserved) | drawn by `render/board.gd` |
| `models/terrain/decor_tree_round.glb` | Original, the owner (papercraft folded round tree), `assets-src/papercraft/godot_kit.py` | Owned by the owner (all rights reserved) | drawn by `render/board.gd` |
| `models/terrain/decor_shrub.glb` | Original, the owner (papercraft folded leaves), `assets-src/papercraft/godot_kit.py` | Owned by the owner (all rights reserved) | drawn by `render/board.gd` |
| `models/terrain/decor_grass.glb` | Original, the owner (papercraft grass fringe), `assets-src/papercraft/godot_kit.py` | Owned by the owner (all rights reserved) | drawn by `render/board.gd` |
| `models/terrain/decor_flowers.glb` | Original, the owner (papercraft flowers), `assets-src/papercraft/godot_kit.py` | Owned by the owner (all rights reserved) | drawn by `render/board.gd` |
| `models/terrain/decor_pins.glb` | Original, the owner (papercraft push pins), `assets-src/papercraft/godot_kit.py` | Owned by the owner (all rights reserved) | drawn by `render/board.gd` |
| `models/terrain/decor_scrap.glb` | Original, the owner (papercraft newspaper scrap), `assets-src/papercraft/godot_kit.py` | Owned by the owner (all rights reserved) | drawn by `render/board.gd` |
| `audio/music/music_tier1_planning.ogg` | Original, the owner (music track "Papercraft Tower Defense", generated by the owner, trimmed and cross-faded into a loop with `assets-src/audio/make_music_loops.sh`) | Owned by the owner (all rights reserved) | wav to ogg (stereo Vorbis q2), seamless loop |
| `audio/music/music_tier2_wave.ogg` | Original, the owner (music track "Toy Soldiers March (Take 2)", generated by the owner, trimmed and cross-faded into a loop with `assets-src/audio/make_music_loops.sh`) | Owned by the owner (all rights reserved) | wav to ogg (stereo Vorbis q2), seamless loop |
| `audio/music/music_tier3_boss.ogg` | Original, the owner (music track "Ink Corruption Boss Battle", generated by the owner, trimmed and cross-faded into a loop with `assets-src/audio/make_music_loops.sh`) | Owned by the owner (all rights reserved) | wav to ogg (stereo Vorbis q2), seamless loop |
| `audio/sfx/sfx_cardstock_fold.ogg` | Original, the owner (greybox sound effect, generated by the owner, converted from wav to ogg) | Owned by the owner (all rights reserved) | wav to ogg (Vorbis q4) |
| `audio/sfx/sfx_glass_chime_prism.ogg` | Original, the owner (greybox sound effect, generated by the owner, converted from wav to ogg) | Owned by the owner (all rights reserved) | wav to ogg (Vorbis q4) |
| `audio/sfx/sfx_glass_chime_spell.ogg` | Original, the owner (greybox sound effect, generated by the owner, converted from wav to ogg) | Owned by the owner (all rights reserved) | wav to ogg (Vorbis q4) |
| `audio/sfx/sfx_metal_snap.ogg` | Original, the owner (greybox sound effect, generated by the owner, converted from wav to ogg) | Owned by the owner (all rights reserved) | wav to ogg (Vorbis q4) |
| `audio/sfx/sfx_paper_tear.ogg` | Original, the owner (greybox sound effect, generated by the owner, converted from wav to ogg) | Owned by the owner (all rights reserved) | wav to ogg (Vorbis q4) |
| `audio/sfx/sfx_paper_tear_short.ogg` | Original, the owner (greybox sound effect, generated by the owner, converted from wav to ogg) | Owned by the owner (all rights reserved) | wav to ogg (Vorbis q4) |
| `audio/sfx/sfx_scissor_snap.ogg` | Original, the owner (greybox sound effect, generated by the owner, converted from wav to ogg) | Owned by the owner (all rights reserved) | wav to ogg (Vorbis q4) |
| `audio/sfx/sfx_stamp_thud_boss_step.ogg` | Original, the owner (greybox sound effect, generated by the owner, converted from wav to ogg) | Owned by the owner (all rights reserved) | wav to ogg (Vorbis q4) |
| `audio/sfx/sfx_stamp_ui_confirm.ogg` | Original, the owner (greybox sound effect, generated by the owner, converted from wav to ogg) | Owned by the owner (all rights reserved) | wav to ogg (Vorbis q4) |
| `audio/sfx/sfx_thimble_clink.ogg` | Original, the owner (greybox sound effect, generated by the owner, converted from wav to ogg) | Owned by the owner (all rights reserved) | wav to ogg (Vorbis q4) |
| `audio/sfx/sfx_twang_spool_guard.ogg` | Original, the owner (greybox sound effect, generated by the owner, converted from wav to ogg) | Owned by the owner (all rights reserved) | wav to ogg (Vorbis q4) |
| `audio/sfx/sfx_twang_thimble_mortar.ogg` | Original, the owner (greybox sound effect, generated by the owner, converted from wav to ogg) | Owned by the owner (all rights reserved) | wav to ogg (Vorbis q4) |
| `models/ui/messenger_crow.glb` | Original, the owner (greybox Messenger Crow, 438 triangles, static) | Owned by the owner (all rights reserved) | none |

## Textures

Generated with numpy for the papercraft shaders in `render/paper/` (seamless noise and cut marks; `assets-src/papercraft/textures.py`).

| File | Source | Licence | Edits |
| --- | --- | --- | --- |
| `textures/paper/paper_noise.png` | Original, the owner (seamless paper fibre, blotch, speck and crinkle noise) | Owned by the owner (all rights reserved) | read by `render/paper_look.gd` |
| `textures/paper/craft_sheet.png` | Original, the owner (wood, thread, card, parchment and paint patches cut from the owner's own Spool Guard concept art, and grey card with the thimble's dimples painted by the script; `assets-src/papercraft/craft_sheet.py`) | Owned by the owner (all rights reserved) | drawn by `render/paper/craft_sheet.gdshader` |
| `textures/paper/spire_sheet.png` | Original, the owner (card, wood, thread, rope and parchment patches cut from the Prism Spire's reference sheet, a picture made with Codex on the owner's account; `assets-src/papercraft/spire_sheet.py`) | Owned by the owner (all rights reserved) | drawn by `render/paper/craft_sheet.gdshader` |
| `textures/paper/river.png` | Original, the owner (tileable torn blue paper, generated for the owner with the image tool in Codex after the owner's own concept art) | Owned by the owner (all rights reserved) | resized to 512 px; the river in `render/paper/water.gdshader` |
| `textures/paper/waterfall.png` | Original, the owner (tileable strips of cut blue paper, generated for the owner with the image tool in Codex after the owner's own concept art) | Owned by the owner (all rights reserved) | resized to 512 px; `render/paper/waterfall.gdshader` |
| `textures/paper/grass.webp` | Original, the owner (tileable painted paper grass, generated for the owner with the image tool in Codex after the owner's own concept art) | Owned by the owner (all rights reserved) | resized to 512 px; shades the palette in `render/paper/paper_ground.gdshader` |
| `textures/paper/road.webp` | Original, the owner (tileable painted card flagstones, generated for the owner with the image tool in Codex after the owner's own concept art) | Owned by the owner (all rights reserved) | resized to 512 px; shades the palette in `render/paper/road_bed.gdshader` |
| `textures/paper/rock.webp` | Original, the owner (tileable painted folded paper rock, generated for the owner with the image tool in Codex after the owner's own concept art) | Owned by the owner (all rights reserved) | resized to 512 px; shades the palette in `render/paper/paper_ground.gdshader` |
| `textures/paper/card_edge.webp` | Original, the owner (torn edge of layered card, generated for the owner with the image tool in Codex after the owner's own concept art) | Owned by the owner (all rights reserved) | ends blended so it repeats, resized to 1024 by 256 px; read by `render/paper/road_bed.gdshader`, `paper_ground.gdshader` and `socket_disc.gdshader` |
| `textures/paper/socket.webp` | Original, the owner (stitched cork disc with a pressed crown, generated for the owner with the image tool in Codex after the owner's own concept art) | Owned by the owner (all rights reserved) | resized to 512 px; read by `render/paper/socket_disc.gdshader` |
| `textures/paper/plank.png` | Original, the owner (tileable painted card grain for the bridge planks, generated for the owner with the image tool in Codex after the owner's own concept art) | Owned by the owner (all rights reserved) | resized to 512 px; shades the palette in `render/paper/card_plank.gdshader` |

## Fonts

The HUD's two typefaces. Fonts may be SIL OFL 1.1 as well as CC0 (owner decision, 2026-10-15); the OFL lets a game embed them, and the licence texts are kept in `assets/licenses/`.

| File | Source | Licence | Edits |
| --- | --- | --- | --- |
| `fonts/BricolageGrotesque.ttf` | Bricolage Grotesque, The Bricolage Grotesque Project Authors, from github.com/google/fonts (`ofl/bricolagegrotesque`, variable font) | SIL OFL 1.1 (`assets/licenses/OFL-BricolageGrotesque.txt`) | renamed from `BricolageGrotesque[opsz,wdth,wght].ttf` |
| `fonts/PatrickHand-Regular.ttf` | Patrick Hand, Patrick Wagesreiter, from github.com/google/fonts (`ofl/patrickhand`) | SIL OFL 1.1 (`assets/licenses/OFL-PatrickHand.txt`) | none |

## HUD icons

Drawn as SVG for the papercraft HUD (Claude Design canvas "Papercraft Kingdom Defense · HUD"), made with Claude for the owner like the owner's Blender models.

| File | Source | Licence | Edits |
| --- | --- | --- | --- |
| `icons/auto.svg` | Original, the owner (HUD icon, drawn with Claude) | Owned by the owner (all rights reserved) | none |
| `icons/close.svg` | Original, the owner (HUD icon, drawn with Claude) | Owned by the owner (all rights reserved) | none |
| `icons/coin.svg` | Original, the owner (HUD icon, drawn with Claude) | Owned by the owner (all rights reserved) | none |
| `icons/flag.svg` | Original, the owner (HUD icon, drawn with Claude) | Owned by the owner (all rights reserved) | none |
| `icons/hero_knight.png` | Original, the owner (HUD portrait, rendered from the Knight model `models/heroes/knight_of_cardboard.glb`) | Owned by the owner (all rights reserved) | 192 px, mipmaps |
| `icons/heart.svg` | Original, the owner (HUD icon, drawn with Claude) | Owned by the owner (all rights reserved) | none |
| `icons/menu.svg` | Original, the owner (HUD icon, drawn with Claude) | Owned by the owner (all rights reserved) | none |
| `icons/pause.svg` | Original, the owner (HUD icon, drawn with Claude) | Owned by the owner (all rights reserved) | none |
| `icons/play.svg` | Original, the owner (HUD icon, drawn with Claude) | Owned by the owner (all rights reserved) | none |
| `icons/tower_guard_tent.svg` | Original, the owner (HUD icon, drawn with Claude) | Owned by the owner (all rights reserved) | none |
| `icons/tower_mess_tent.svg` | Original, the owner (HUD icon, drawn with Claude) | Owned by the owner (all rights reserved) | none |
| `icons/tower_prism_spire.svg` | Original, the owner (HUD icon, drawn with Claude) | Owned by the owner (all rights reserved) | none |
| `icons/tower_spool_guard.svg` | Original, the owner (HUD icon, drawn with Claude) | Owned by the owner (all rights reserved) | none |
| `icons/tower_thimble_mortar.svg` | Original, the owner (HUD icon, drawn with Claude) | Owned by the owner (all rights reserved) | none |

## App icon

| File | Source | Licence | Edits |
| --- | --- | --- | --- |
| `app/icon.png` | Original, the owner (placeholder app icon: a folded red paper heart on kraft card, 1024 px, drawn with Claude) | Owned by the owner (all rights reserved) | the iOS and desktop icon (`config/icon`, the iOS preset) |

## History: assets of the Three.js game

The Three.js game (tag `web-three-final`) shipped these, all removed from the tree with it. They are listed so the credit survives, and any of them that returns needs a row above.

- Kenney [Castle Kit 2.0](https://kenney.nl/assets/castle-kit), [Mini Dungeon 2.0](https://kenney.nl/assets/mini-dungeon) and [Tower Defense Kit 2.1](https://kenney.nl/assets/tower-defense-kit) by Kenney (kenney.nl): CC0 1.0 (`License.txt` in each pack).
- The `scrapline/` towers (Ballista, Catapult, Frost Spire and Storm Spire, three levels each) are original work: the owner generated them with Claude and Blender (`assets-src/blender/towers.py`) and dedicates them to the public domain under CC0 1.0.
