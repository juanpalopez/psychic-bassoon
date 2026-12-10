---
type: decision
date: 2026-12-10
status: accepted
decided-by: owner
links: [#404, #460]
---
# Build the layout library before the segment library

## Context
The layout valley "still looks pretty much the same with every seed" (owner, 2026-10-25). The spawn and the Heartstone never move, so the overall road shape is fixed (4 template sequences over 300 seeds, `docs/rfcs/2026-10-23-longer-valley-road.md`, section 5). Enter the Gungeon gets its variety from 4 to 8 authored layouts per stage (`docs/research/procedural-map-generation.md`, section 11).

## Decision
- **Layouts first.** The layout library is built before the owner's segment library (it ends the hold of 2026-10-25, which was said in conversation and has no record); segments fill a layout's regions later.
- **Four layouts to start, then a couple more:** Valley (today's), River bend, Spiral and Twin rivers (working names). Each has one named feature that shows at the overview zoom.
- **A layout picks its regions and their order** (not all six; the 3 by 2 grid is not fixed) and may add pieces that enrich the map: the unbuilt ones (#323, #277, set pieces) and new ones. This supersedes `2026-10-20-sectioned-valley.md` in part: the fixed order and places go, the six sections stay as kits, and the strip valley keeps that decision.
- **Every layout has a river and a feeder; the fork is optional; the board is 40 by 24; the spawn may be on any edge.** Layouts have equal weight and the same one is not offered twice in a row.
- **Each layout decides its fork's lanes.** A short and long fork is judged on the lanes' average (0.90 to 1.10 of the strip valley's time under fire), the short lane no lower than 0.75.
- The design is `docs/rfcs/2026-12-10-layout-library.md` (accepted 2026-12-10); a layout is data in `godot/content/valley/layouts/`.

## Alternatives considered
- Segments first, or the spawn on the west edge only: more pieces inside one fixed shape still read as the same map.

## Consequences
- CLAUDE.md's camera and six-section lines change in the PR that switches the game board; the expressive-range report comes first, so variety has a number.
