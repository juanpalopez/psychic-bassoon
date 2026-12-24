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
16 to 20 left 41% of the road out of reach (26% before) and the bot won 11 of 40 (21 before).

## Decision
18 to 20 sockets per map; each block is the candidate covering the most bare road
(`sim/map/valley/section_spread.gd`, numbers in `content/valley/*_region_rules.gd`). On 200 seeds
25% of the road is bare. This re-records `tests/goldens/replays.json`.

## Alternatives considered
- Plain fewer sockets: left too much road bare.
- New foe or economy numbers: left out of this change.

## Consequences
- The game gets easier for the bot (54 of 80 wins against 37); harder waves are a separate balance task.
- Some seeds now get another layout, because a draw is accepted by test-building its regions.
