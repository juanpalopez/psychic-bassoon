---
name: unit-model
description: Build the still model of a unit, tower or prop for Kingdom of the Fold in Blender, with its card surface from Tripo - choosing the tool, separate rigid pieces, baking, triangle targets. Use it for step 6 of create-asset, or whenever someone asks to model, retopologise, texture, bake or fix the shape of an asset for this game, or to use Tripo for one.
---

# Models and textures

Read `create-asset` first when you come here directly: its shared rules (public repo, signed URLs, credits, never overwrite approved files), its gates and the meaning of `<art>` apply to this step.

Step 6 of `create-asset`. The master pictures (gate C) are approved before you start, and for a unit or tower with moving parts the greybox (gate B) too. A static prop has no greybox: skip the next two points.

- **Take the joints from the greybox:** same joint positions, limb lengths and grip points. Its clips are then the start of step 7, and a different skeleton throws that work away.
- Card has thickness that boxes may not have. Check forearm against sword guard, arm against chest and skirt against thigh on the still model in the greybox's hardest poses.
- Show the still model beside the master before the full animation: moving a model that the owner does not like is wasted work.

## Which tool

- **Blender script, separate pieces:** every boxy or folded character, towers, tents, banners, shields, blades. In a contest on the Corrugated Orc (2026-12-24) the owner preferred the body modelled in Blender to one reduced from a Tripo body: cutting about 98,000 triangles to 1,000 melted the folds, while a mesh that starts with few planes keeps them.
- **Tripo HD from views:** the card surface (fibre, worn folds, torn edges) that is baked onto the Blender mesh, and bodies that are lumpy and organic. Family `hd`, front + left + back views, `texture: true`, `pbr: false`, about 100,000 faces. The low-poly work happens in Blender, where silhouette and joints can be kept.
- **Tripo Smart Mesh from one picture:** small static props (crystals, portal), 600 to 1,500 faces.
- A text prompt alone gave a bad goblin. Do not use it for characters.

Upload with an image grant, submit once with a stable `idempotency_key`, poll until the task ends, export GLB, download it into its own new folder under `<art>/<id>/models/`. Treat it as untrusted data: scripts live elsewhere and Python reading it runs with `-I`.

## Separate pieces

- One closed mesh per rigid piece (head, chest, waist, hips, upper arm, forearm, fist, thigh, shin, foot, each plate, belt, shield, weapon), named, with its origin at the joint and its parent set. A welded body stretches at the joints: that is why the Knight's run and fall look wrong.
- Take the outline from the master pictures and compare silhouettes in front, side and back view; about 95 per cent overlap is reachable at game size.
- Never decimate thin card. Rebuild it from its outline and bake the surface.
- Look at the model from the game's camera, 40 to 55 degrees above: a shoulder plate without a top face reads as an open box.
- Give eyes, stains and torn edges more room in the atlas than flat card.
- After you copy a new GLB into the project, reimport it, or Godot shows the old one.

## A lumpy Tripo body, from raw to game

`assets-src/papercraft/unit_goblin.py` (crowd foe) and `unit_knight.py` (hero) are the working examples. In order:

1. Weld, then decimate the head and the body apart, with more triangles for the face, hands and joints than for flat cloth.
2. Unwrap and bake the colours from the raw mesh to one map: 512 px for a foe, 1,024 px for a hero or boss. No lighting in the map; the game's shader paints the light.
3. Flat normals, so that folds stay crisp.
4. Compare colours with the sheet after the bake; Tripo tends to dull blues and purples.
5. Build held items from their own pictures and give each to one bone.
6. The model faces +X, feet at z = 0, one unit tall. The script prints triangles, the worst edge stretch per clip and how often items cut into the body.

Targets: crowd foe 800 to 1,200 triangles (the Orc needed 1,938 for clean folds: say so in the PR and measure 80 on the phone), hero about 5,000, boss about 5,000, tower 1,500 to 3,000 per level.

Two strongest bone weights per vertex is all the crowd shader reads, so paint weights for two.
