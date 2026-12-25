---
type: lesson
date: 2026-12-25
area: render
links: [#696, #97]
promote: none
promoted-to:
---
# On the Mobile renderer the draw counter counts objects

## What happened
The performance review found 456 objects drawn with the whole map in view, against a budget of 120
draws. Tower pips (120) and minimap dots (about 80) were never in the budget.

## Evidence
`render_forward_mobile.cpp` in Godot 4.7.2 sets `DRAW_CALLS_IN_FRAME` to `instances->size()`, and so
does its shadow pass. `draw_circle` is a polygon, and "Polygon's can't be batched"
(`renderer_canvas_render_rd.cpp`).

## What we learnt
The fps overlay's "draws" is a lower bound on a phone: a mesh with two surfaces counts once. Small
helper meshes and canvas circles add up faster than models do.

## Rule next time
Count an extra draw for each extra surface, give every new helper mesh an explicit `cast_shadow`, and
draw many equal canvas marks as rects of one texture.
