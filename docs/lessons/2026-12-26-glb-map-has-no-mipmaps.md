---
type: lesson
date: 2026-12-26
area: render
links: [#334]
promote: none
promoted-to:
---
# Give a painted map embedded in a GLB its mipmaps

## What happened
The Knight's stitches sparkled as noise at game size, though `painted_map` samples with
`filter_linear_mipmap`.

## Evidence
`albedo_texture.get_image().has_mipmaps()` was `false` for the map inside the GLB.
`tools/compress_model_textures.gd` now makes them before it compresses the Knight's map.

## What we learnt
A mipmap filter does nothing for a texture that has none, and nothing logs it.

## Rule next time
Add a model with a painted map that sparkles to `MIPMAPPED` (the foes are not evaluated).
