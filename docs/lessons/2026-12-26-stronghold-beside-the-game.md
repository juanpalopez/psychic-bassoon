---
type: decision
date: 2026-12-26
status: accepted
decided-by: owner on Claude's proposal
links: ["#721", "#722"]
---
# Build the open-valley redesign beside today's game, in `stronghold/` folders

## Context
Today's game feels static to the owner, who chose Thronefall and They Are Billions as references and saw a browser sketch: castle in the middle, open ground, walls, houses, days and nights. Today's sim ties foes, guards and range to a road.

## Decision
A greybox of the redesign lives in a `stronghold/` folder inside each layer, with its own state, commands and tick, in this public repo. Its one default speed is the faster one of the sketch (Scrap Goblin 2.1 and Knight 4.4 cells a second), with 1x, 2x and 3x on top. New rules are tried in the browser sketch first. CLAUDE.md, Working rules, carries it.

## Alternatives considered
- A new private repo: models, sounds and open unit PRs would need copying across, and CI minutes stop being free.
- Changing today's sim in place: it breaks the goldens and the game that ships while the redesign is still being tried.
- One top-level `godot/stronghold/`: the purity and boundary checks scan `sim`, `render` and `ui`.

## Consequences
- If the redesign becomes the game, the road rules are deleted and `stronghold` moves up; if not, its folders are deleted.
- Paper art for the open valley waits until the owner likes how it plays.
