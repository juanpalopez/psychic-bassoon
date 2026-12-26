---
type: decision
date: 2026-12-26
status: proposed
decided-by: Claude (within ticket scope)
links: [#684, #718]
---
# Stop a foe's wind-up only by a freeze or the hero, and strike nobody while casting

## Context
The deep review of #718 raised cases the ticket does not cover. Claude (Opus, design) answered them. The owner has not seen these rules.

## Decision
`docs/UNIT_ROSTER.md` (Wind-ups) carries the rules: full rest after a cancel, 14 s act to act for Ink Slam, a flag per skill for the hero's hold, a guard's hold never stops a skill, no fire in the tick of release, no strikes while casting, and a fixed spot under an Ink Vortex.

## Alternatives considered
- Any hold blocks the start: a foe held by a Guard Tent would never cast.
- Fire as soon as the foe is free: the player could not see it coming.

## Consequences
- Which value Ink Slam's flag takes is still to be asked of the owner.
- A skill adds its arm in `FoeSkills.user_for`.
