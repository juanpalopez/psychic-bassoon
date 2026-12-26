---
type: lesson
date: 2026-12-25
area: ci
links: [#683, #709]
promote: none
promoted-to:
---
# Run the CI game-time command after a change to foe numbers

## What happened
The faster Orc and Golem (#683) passed the tests of the numbers but would have failed CI: the "Headless game time budget" step requires a game of at least a set length, and seed 7 ended sooner.

## Evidence
`.github/workflows/ci.yml`, "Headless game time budget": `guardMix 7` ended at 19.9 minutes against a lower bound of 20.0 (now 18.0).

## What we learnt
The step checks time by playing one seeded game, so its length bound depends on the balance numbers.

## Rule next time
After a change to foe or tower numbers, run the command of the "Headless game time budget" step locally.
