---
type: decision
date: 2026-12-25
status: accepted
decided-by: owner on Claude's proposal
links: [#681, #682, #634, #635, #636, #680]
---
# Give the Shaman Ink Smoke, the Moth a heart cut and the Golem Ink Slam, and aim for a 33 minute game

## Context
In 30 bot games a Shaman lived about 9 s and its aura hardly mattered, Moths caused 61% of lost Heartstone health with no attack, and an Orc was the last foe in 74% of waves. Median length: 37.1 minutes for all games.

## Decision
`docs/GDD.md` section 7 and `docs/UNIT_ROSTER.md` carry the rules and numbers. All are starting values; *guess* marks untried ones. Not in the game yet.
- Ink Smoke replaces the aura: reach 3 cells, radius 1.3, 4 s; foes heal 5% a second and walk 25% faster; guards and heroes lose 8 health a second (*guess*, grows like foe blows, never the last point). Thrown for a reason (it or a foe within 3 cells is hurt and a spot exists), then a random wait, never on a fixed timer.
- Razor Moth hovers 1 cell from the Heartstone for 2.5 s, then cuts 1 health.
- Orc speed 0.75, health 110. Golem speed 0.50. Shaman health 120. Warchief speed 0.75, health 220 (*guess*).
- Ink Slam (*guess*): every 14 s; heroes within 2 cells slowed 30% for 3 s; nearest shooting tower within 3.5 cells blotted 4 s; guards not slowed. Control cap: one blot at a time, then 10 s safe; a slowed hero then 6 s safe.
- Goal: a full game takes 33 minutes (median of the bot games).

## Alternatives considered
- Smoke Shroud (slows a tower) or Choking Cloud (slows strikes): the first copies the Golem, the second is never seen without a hold.
- A loose timer or an ink meter for throws: throws at an empty road, or fills too fast.

## Consequences
- Goldens move with each balance change. The balance tool must measure length first (#682).
