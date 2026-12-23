---
type: decision
date: 2026-12-23
status: accepted
decided-by: owner
links: [#609, #313]
---
# Lower and closer camera, bigger characters

## Context
With animated characters in the game the owner said the camera's angle and size "doesn't let appreciate characters". The pitch was 62 to 56 degrees (#313).

## Decision
- The pitch runs from 55 degrees zoomed out to 40 zoomed in, the closest zoom shows 150 px cells, and a run starts at zoom 0.65 or closer (owner, 2026-12-23, after comparing four setups).
- Every walking unit is drawn 1.3 times its size (`UnitSize.DRAWN`). Drawing only: the sim's radius, reach and speed stay.

## Alternatives considered
- A lower pitch alone: bodies show, but they stay small. Size matters more than the angle.

## Consequences
- The start view shows less of the map; the minimap and panning make up for it.
- The overview draws more scenery (211 draw calls, 215k triangles with 15 towers on a Mac); #97 measures it on the iPhone.
