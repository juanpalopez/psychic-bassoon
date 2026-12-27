---
type: decision
date: 2026-12-27
status: accepted
decided-by: owner
links: [#764]
---
# Heroes recover health slowly, and faster near the Heartstone

## Context
A standing Knight never healed, so falling (15 s) was the only way back to full health.

## Decision
Once no blow has cost health for a while, a standing hero recovers a share of its full health a
second, a larger share near the Heartstone (`recovery` in `godot/content/heroes.gd`, per hero;
GDD section 6). The start numbers are proposed, not yet tuned.

## Alternatives considered
- Keep falling as the only heal: what the owner asked to change.

## Consequences
- Replay goldens in which a foe strikes the Knight change.
- For today's game only; the Stronghold test has its own rule (#753).
