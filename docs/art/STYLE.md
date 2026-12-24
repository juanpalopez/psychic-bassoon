# Art direction: Hand-Folded Fantasy

_Adopted by the owner on 2026-10-18 (#316, #317). Decision record: `docs/lessons/2026-10-18-hand-folded-fantasy.md`. It replaces the desk-top look (a board on a green cutting mat, a masking-tape road, desk clutter) of `docs/lessons/2026-10-17-papercraft-board-look.md`._

**In one line:** a stylised 3D papercraft diorama of a fantasy valley. The places are painterly, faceted low-poly; the people are chunky, squarish paper figures. The world is lit warm and the magic glows cool, with deep contact shadows, haze and a tilt-shift.

The kingdom is a world the Grand Crafter folded out of paper and card. There is no desk, cutting mat or table edge on screen. The lore stays the same: the Blot's purple ink still corrupts the paper folk (owner, 2026-10-18).

## The four rules

1. **Squarish, not voxel.** Characters and props are chunky blocks of folded card with bevelled, slightly soft edges and a few big planes. They are not cubes on a grid, they don't stack into pixels, and they are not smooth like clay.
2. **Painterly, not flat.** Surfaces get soft gradients: warm where the key light hits and cool where it doesn't. Light falls off across a face, and there is ambient occlusion in the creases. No toon bands, no cel steps, no flat fills. (A toon pass was tried on 2026-10-18 and rejected.)
3. **Paper, not plastic.** Everything is matte: rough card, kraft and cardboard, with fibre in the albedo, corrugation as real geometry on cliffs and edges, and fold lines and torn or cut edges where they read. Nothing is glossy or metallic, and there is no plastic specular. The only things that shine are water and magic. The Prism Spire's glass marble and the Blot's wet ink count as magic.
4. **Readable at gameplay distance.** At the overview zoom, silhouette and colour tell you the type of every foe, tower and hero. Detail that only shows close up is a bonus, never the only cue. If a model doesn't read, change the model, not this rule.

## The world (environments)

- **Shape.** The terrain is a valley in terraces: grassy shelves stepped down to the road, canyon walls folded from tall slabs of brown paper under one torn edge of corrugated card (owner, 2026-12-23), and a river in a gorge. Each top is one sheet of green paper under painted paper blades (`paper_ground.gdshader`; owner, 2026-12-23). The grass, road and rock come from painted tiles with mipmaps, so they do not shimmer far away; the palette still sets their colour (`tile_tone.gdshaderinc`). The faces are faceted and low-poly (big triangles, flat-shaded within a facet, soft between facets through vertex colour). The world carries on past the playable area and fades into haze. There is no edge, rim or plinth.
- **Road.** Painted flagstones of card on warm sand, with their own contact shade, between two raised curbs of corrugated card (owner, 2026-12-23). It curves through corners and over the terraces. Bridges are chunky card planks on side beams, with capped and rope-bound corner posts, a pale rail on short balusters and square legs over the gorge, with room for the guards who hold them.
- **River and sockets.** The river is strips of blue paper sliding downstream, with torn white paper at the banks. A socket is a round cork disc with a stitched edge and a pressed crown (owner, 2026-12-23).
- **Scatter.** Forest patches of faceted cone pines and round broadleaf trees, grey-brown boulders split into facets, dirt patches and grass tufts that sway as gusts cross the field (`breeze.gdshaderinc`, 12 poses a second). It is dense outside the play area and sparse beside the road. Props never cover a socket, the road or a bridge.
- **Water.** Light-to-deep blue with a soft sheen and white foam where it breaks. It is the one surface allowed to be glossy.

## The people (characters)

- **Proportions.** Chunky and squarish: big blocky heads and torsos, short limbs, simple faces (dot or slot eyes, a cut mouth), and parts that look folded and glued, with visible tabs and seams.
- **The cast** (from the owner's foe sheet and character references):
  - Scrap Goblin: green, ragged newsprint-and-card goblin.
  - Corrugated Orc: brown corrugated card, with a shield.
  - Cardboard Golem: a shipping box with cool glowing eyes.
  - Ink Shaman: purple and hooded, with a cool magic glow.
  - Razor Moth: origami, with crisp folded wings.
  - Knight of Cardboard (the hero): blue.
- **Movement.** Characters and projectiles step at 12 fps like stop-motion (the foes with clips at 24, each pose held and never blended, owner, 2026-12-24; the Knight is meant to as well, but his import still resamples to 30, #630; the Spool Guard, which shoots several times a second, blends its clips; owner, 2026-12-23), while the camera moves smoothly at 60.
- **Towers.** Towers keep their spool, tent, prism, thimble and kitchen forms, rebuilt in the same chunky card language. Each tier adds a visible part.

## Light, colour and atmosphere

- **Key light.** Warm amber sun, low to mid height, with soft long shadows. The sky fill is cool and pale.
- **Magic.** Cool cyan (and the Blot's purple) emissive, with a soft glow. Magic is the cool accent against the warm world; keep it rare enough to read.
- **Contact shading.** Strong ambient occlusion where things meet the ground, in creases and under overhangs: SSAO on desktop, baked into vertex colour on the phone.
- **Atmosphere.** Depth haze towards the horizon, height fog that settles in the canyons, and a gentle warm-highlight, cool-shadow grade. A tilt-shift depth of field keeps the play area sharp and softens the far side of the valley with a far blur. There is no near blur, because foes and towers stand up towards the camera and a near blur would catch them.

**Starting palette.** These are look-dev values. The shader uniforms and the Environment are the truth once the look is built.

| Use | sRGB |
| --- | --- |
| Grass, lit / dry / shade | `#637a33` / `#84803f` / `#465c2f` |
| Cliff card (kraft) / dark layer | `#a0683c` / `#5a3418` |
| Soil lip, deep shade | `#3e2b1c` |
| Road light / worn edge | `#d2b08a` / `#a88058` |
| Stone | `#9b8b78`, `#a89a86`, `#8c7b68` |
| Water light / deep | `#6bb0d6` / `#21598f` |
| Planks / rope | `#ad845a` / `#d6ba8a` |
| Sun / shade | `#ffd6a3` / `#a391c7` (a low golden sun and soft violet shade; owner, 2026-12-23) |
| Warm haze | `#9e8080` |
| Magic | cool cyan `#5ff0ff` (#327; it glows against the `#ffd6a3` light) and the Blot's purple (a model's own glow colour) |

## Materials

The shared shader family lives in `godot/render/paper/` (#327). `painted.gdshaderinc` holds the painted light every lit look includes: a custom `light()` that adds the sun's warmth (`light_warm`) on the sun-lit side and fills the shadow side cool (`shade_cool`, the sky), with wrap lighting and a smooth ramp instead of bands; no specular and no reflections; fibre and a broad wash in the albedo (on the model for anything that moves, so it does not crawl as a foe walks); a darker cut edge where a sheet turns away, and darker folds where the builder bakes them (a fold value in UV2 or a bake map: #324 to #326); and contact shading from the caller's baked value times a narrow darkening at the foot of upright faces (off for a model that hovers). `painted.gdshader` is the generic surface for terrain and props: vertex colour times `tint` times an optional `albedo_map`, with contact from the vertex alpha or a bake map's red and folds from UV2.x or the bake map's green. `painted_magic.gdshader` is the cool emissive variant for magic. The older looks (`paper_vc`, `craft_vc`, `paper_prop`, the card and desk looks) include the same light. Blender materials named `PK_Painted` and `PK_Magic` ask for the two new shaders; any other imported material becomes painted paper in its colour, or magic in its emission colour when it glows (`PaperLook`). The colours are `source_color` uniforms with this palette as their defaults.

## Renderers

The desktop build uses Forward+: SSAO, SSIL, depth and height fog from the Environment (no volumetric fog), glow and depth of field. The iOS build uses the Mobile renderer, which has no SSAO, SSIL or volumetric fog. To make up for it, the phone bakes contact shading into vertex colour (from #324 to #326), uses the same depth and height fog, and keeps glow and a lighter depth of field. Both must read as the same game; the phone may be softer and simpler, never a different style.

The light and post live in `main.tscn` (#95): the warm sun with soft shadows, the cool sky fill (ambient light), SSAO and SSIL, glow for the magic, depth fog towards the far edge and height fog that settles below the ground, ACES and a grade (contrast, saturation and a warm-highlight, cool-shadow colour-correction ramp from `post.py`'s split toning), and a tilt-shift depth of field. `DioramaLens` fits the depth of field and the depth fog to the camera on every zoom and pan: the ground from the bottom edge to 80% of the way up to the top edge stays sharp (no near blur: at a 20° field of view it would blur a foe standing in the play area), and the middle half stays clear of haze. `RenderQuality` is the quality setting: HIGH on a desktop keeps all of it; PHONE (the default on `mobile`, `ios` and `android`) turns off SSAO, SSIL and the sun's soft-shadow search and draws a lighter (60%), cheaper depth of field; LOW, for a device that still misses its frame budget, also drops the depth of field, the glow and the soft shadow filter. `--quality=low`, `--quality=phone` or `--quality=high` after `--` overrides the platform's level.

## What it is not

- It is not a desk-top diorama: no cutting mat, no tape road, no pencils or erasers, no table edge.
- It is not flat origami, cel shading or toon bands.
- It is not voxel or Minecraft-like.
- It is not glossy plastic or metal.
- It is not dark or desaturated: the world is warm and sunlit, and the Blot's corruption is the dark accent.

## Reference

- `docs/art/diorama/mock-24x16.jpg`: the look-dev mock (24x16 cells, before the owner chose 32x20). It shows the game on `main` at the time, then the mock zoomed out, at the game camera, and close in on the rope bridge.
- `docs/art/diorama/mock-early.jpg`: the first look-dev pass (terraces and cliffs).
- `assets-src/diorama_lookdev/`: the Blender script that built the mock (`diorama_lookdev.py`), the mock board (`board_large.py` and `board_large.json`) and the post pass (`post.py`, numpy). It covers marching-squares terraces, corrugated walls with a soil lip, road beds forced flat, and bridges along the road polyline over gorge spans. The post pass reads a multilayer EXR and applies depth fog, height fog, glow, ACES, the grade and a depth-based tilt-shift. Its values are the starting point for #95 and #327.
- The owner's character references (the green goblin, the blue knight, the foe sheet) are kept by the owner and are not in the repo. They may be used as input to Tripo (owner, 2026-12-23, `docs/lessons/2026-12-23-tripo-for-assets.md`) and to the image tools of Codex and Grok (owner, 2026-12-24, `docs/lessons/2026-12-24-codex-and-grok-images.md`); keep them, and the raw generated models, out of the public repo unless the owner says otherwise.

## Roster companion

The detailed tower, hero and enemy roster—including role identity, established versus proposed status, material cues, silhouette rules, upgrade branches, skills and art-sheet guidance—is maintained in [`docs/UNIT_ROSTER.md`](../UNIT_ROSTER.md). Keep every unit consistent with the rules above: squarish rather than voxel, painterly rather than flat, matte paper rather than plastic, and readable at gameplay distance. Proposed roster additions should not be treated as implemented content until they are added to the simulation and balance-tested.
