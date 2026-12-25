---
type: decision
date: 2026-12-25
status: accepted
decided-by: owner on Claude's proposal
links: [#681, #682, #634, #635, #636, #680]
---
# Give the Shaman Ink Smoke, the Moth a heart cut and the Golem Ink Slam, and aim for a 33 minute game

## Context
Today's numbers, from the approved proposal's 30 bot games (small samples on throwaway copies): a Shaman lives about 9 s, Moths cause 61% of lost Heartstone health with no attack, and an Orc is last in 74% of waves. The baseline on #682 is the number to trust once it is there.

## Decision
`docs/UNIT_ROSTER.md` carries the numbers; `docs/GDD.md` section 7 carries the rules and defers to it. All are starting values; *guess* marks untried ones. Only Orc and Golem are in the game (#683).
- Ink Smoke replaces the aura: reach 3 cells, radius 1.3, 4 s; foes (not Golem, Moths, Shamans) heal 5% a second and walk 25% faster; guards and heroes lose 8 health a second (*guess*, never the last point). Thrown for a reason (it or a foe within 3 cells hurt and a spot exists), then a random wait, never on a timer.
- Razor Moth hovers 1 cell from the Heartstone for 2.5 s, then cuts 1 health; towers can shoot it; only Flash Freeze holds it (later Lantern Flare too).
- Orc speed 0.75, health 110 (fallback 100, used in #683: at 110 one bot build won 2 of 16). Golem speed 0.50. Shaman health 120. Warchief 0.75, 220 (*guess*). Rewards unchanged.
- Ink Slam (*guess*): every 14 s; heroes within 2 cells slowed 30% for 3 s; a tower within 3.5 cells blotted 4 s; guards not slowed. Control cap: one blot at a time, then 10 s safe; a slowed hero then 6 s safe.
- Goal: 33 minutes (median of the bot games); 34 or less passes a sweep. Rewards and cap: from the approved proposal.

## Alternatives considered
- Smoke Shroud or Choking Cloud (one copies the Golem, one needs a hold to be seen); a loose timer or ink meter (empty road, fills too fast).

## Consequences
- Goldens move with each balance change. The proposal's 20 games gave a median of 37.1 minutes today and 32.6 with the new numbers.
