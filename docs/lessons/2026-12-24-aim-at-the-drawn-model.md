---
type: lesson
date: 2026-12-24
area: render
links: [#333, #674]
promote: none
promoted-to:
---
# When a model's height or footprint changes, check every effect that aims at a fixed point on it

## What happened
The still Razor Moth replaced a 1.04 tall greybox. Shots and beams kept ending at y 0.52 and passed
under most Moths; the review found it, the tests and captures did not.

## Evidence
`godot/render/shots_view.gd`, `BODY_HEIGHT`; reviewer probe: `shot_y=0.520000 under_model=18/30`.

## What we learnt
A number that fits every greybox hides a dependency on the models' size. Captures with no tower firing cannot show it.

## Rule next time
When a model's height or footprint changes, check every effect that aims at a fixed point on it.
