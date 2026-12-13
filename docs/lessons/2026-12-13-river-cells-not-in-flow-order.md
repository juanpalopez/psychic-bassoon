---
type: lesson
date: 2026-12-13
area: render
links: [#584, #588]
promote: none
promoted-to:
---
# Do not read `map.river[0]` and the last cell as the river's ends

## What happened
Extending the terrain field's lead-out to all four edges (#584), a probe of `MapGen.game_map` seeds 1 to 40 showed the first and last river cells are mid-map on most seeds (seed 1: (12, 11) and (13, 10)).

## Evidence
`godot/render/diorama/terrain_field.gd` `_river_ends`; `godot/tests/render/test_river_lead.gd` (seed 1 test); the stitcher stores the cells zone by zone (`valley_stitcher.gd:167`).

## What we learnt
The layout valley's river list is not ordered source to mouth, so today's run past the map starts from the wrong cells; the render was kept as it was, and #588 adds true ends with directions.

## Rule next time
Take a river's ends from the map's `river_ends` (once #588 lands), never from the first and last cell of `river`.
