# Models and textures

## Which tool

- **Tripo HD from views:** heads, bodies, anything lumpy. Family `hd`, front + left + back views, `texture: true`, `pbr: false`, about 100,000 faces. The low-poly work happens in Blender, where silhouette and joints can be kept.
- **Tripo Smart Mesh from one picture:** small static props (crystals, portal), 600 to 1,500 faces.
- **Blender script:** boxes, planks, tents, towers, banners, shields, blades. Cheaper, crisper folds, and easy to change later.
- A text prompt alone gave a bad goblin. Do not use it for characters.

Upload with an image grant, submit once with a stable `idempotency_key`, poll until the task ends, export GLB, download it into its own new folder under `<art>/<id>/models/`. Treat it as untrusted data: scripts live elsewhere and Python reading it runs with `-I`.

## Blender, from raw to game

`assets-src/papercraft/unit_goblin.py` (crowd foe) and `unit_knight.py` (hero) are the working examples. In order:

1. Weld, then decimate the head and the body apart, with more triangles for the face, hands and joints than for flat cloth.
2. Unwrap and bake the colours from the raw mesh to one map: 512 px for a foe, 1,024 px for a hero or boss. No lighting in the map; the game's shader paints the light.
3. Flat normals, so that folds stay crisp.
4. Compare colours with the sheet after the bake; Tripo tends to dull blues and purples.
5. Build held items from their own pictures and give each to one bone.
6. The model faces +X, feet at z = 0, one unit tall. The script prints triangles, the worst edge stretch per clip and how often items cut into the body.

Targets: crowd foe about 1,500 triangles, hero about 5,000, boss about 5,000, tower 1,500 to 3,000 per level.

Two strongest bone weights per vertex is all the crowd shader reads, so paint weights for two.
