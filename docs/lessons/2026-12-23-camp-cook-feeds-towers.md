---
type: decision
date: 2026-12-23
status: superseded-by: 2026-12-26-camp-cook-stew-throw.md  # in part: the Hearty Helping active
decided-by: owner
links: [#631, #632, #275]
---
# Make the Camp Cook strengthen towers instead of throwing damaging stew

## Context
The GDD gave the Camp Cook Boiling Stew Splash, a burn and slow. The Kitchen Mess Tent's Gourmet Frenzy already has nearly the same skill, and the Knight already covers area damage.

## Decision
The Cook attacks with the ladle, heals guards nearby and, with Hearty Helping, feeds the 3 nearest towers for +35% damage. The kit is in `docs/GDD.md` section 6 and `docs/UNIT_ROSTER.md` H2; #631 builds it. The hero keeps the name Camp Cook.

## Alternatives considered
- Keep Boiling Stew Splash: repeats the Mess Tent's skill.
- Boost fire rate: repeats the Knight's Rally Cry.
- Order Up, one tapped tower at +75%: a clearer choice, but one more tap during a wave.

## Consequences
- The numbers are untested; tune them with headless runs.
- The skill may be pressed whenever it is ready; it is refused without a foe in a fed tower's reach, and a play test decides if that is enough.
- The player needs a hero choice before a run (#632), and the proposed War Writ overlaps.
