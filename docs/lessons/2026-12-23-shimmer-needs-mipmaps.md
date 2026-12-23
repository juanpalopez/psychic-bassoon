---
type: lesson
date: 2026-12-23
area: render
links: [#615, #612]
promote: none
promoted-to:
---
# Look at the overview zoom and sweep the seeds before calling a ground look done

## What happened
The owner saw everything shimmer when zoomed out, and the new cliffs went over the terrain's triangle cap.

## Evidence
`project.godot` had no anti-aliasing setting and `paper_noise.png.import` had `mipmaps/generate=false`. The cliffs passed the few seeds of `test_diorama.gd`, but layout seed 124 had 42,953 triangles of 40,000 in the sweep.

## What we learnt
Patterns computed per pixel have no smaller version to fall back on far away, and a texture has one only when its import asks for it. Triangles are spent mostly past the board, where detail is too small to see.

## Rule next time
Turn mipmaps on for every ground texture, capture the overview as well as the close view, and run the `test_diorama_sweep_*` scripts before splitting the work into PRs.
