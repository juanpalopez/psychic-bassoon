---
type: decision
date: 2026-12-24
status: accepted
decided-by: owner, 2026-12-24, on Claude's proposal
links: ["#661"]
---
# Give the layout valley fewer sockets, placed where the road is bare

## Context
The owner found 24 to 31 sockets too many ("Let's remove the sockets and adjust placement"). Plain
16 to 20 left 41% of the road out of reach (26% before).

## Decision
18 to 20 sockets per map, each the candidate covering the most bare road
(`sim/map/valley/section_spread.gd`); the Heartkeep's first covers its last 8 road cells
(`HEART_STRETCH`), the merge keeps 3, and a main road run of over 15 bare cells is drawn again
(`MAIN_BARE_RUN_MAX`). This re-records `tests/goldens/replays.json`.

## Consequences
- The bot finds the game easier: 55 of 80 wins against 37, at a 216,000 tick limit. New foe or
  economy numbers are left out; harder waves are a separate balance task.
- Games are longer (median 36.6 minutes against 31.3): 61 of 80 run past 54,000 ticks (48 before)
  and 5 are won inside it (6). The longest bare run grows from 11 cells to 15.
- Some seeds get another layout, because a draw is accepted by test-building its regions.
