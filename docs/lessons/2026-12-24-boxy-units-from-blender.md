---
type: decision
date: 2026-12-24
status: accepted
decided-by: owner
links: [#330, #630]
---
# Model boxy units in Blender as separate pieces and take the surface from Tripo

## Context
The first Corrugated Orc came from Tripo parts whose pictures disagreed with the sheet, and the owner rejected it ("almost like a big cube"). The owner then asked for a contest: the same Orc from a Tripo body with rebuilt armour, and modelled completely in Blender.

## Decision
The owner preferred the Blender model. Boxy and folded units are modelled there from one consistent set of master pictures, as separate rigid pieces with pivots at the joints; the card surface comes from Tripo. The owner's key test is how the unit moves.

## Alternatives considered
- Tripo body cut down in Blender: about 98,000 triangles to 1,000 melted the folds.
- One welded mesh (the present Knight): the run and the fall look wrong, because the joints stretch.

## Consequences
- The `create-asset` skill carries the steps; `docs/lessons/2026-12-23-tripo-for-assets.md` still allows Tripo for everything else.
- The Orc has 1,938 triangles, over the target of 800 to 1,200 for a foe; it needs a check with 80 foes on the phone before it ships.
