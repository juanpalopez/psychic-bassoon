---
type: decision
date: 2026-12-23
status: proposed
decided-by: owner on Claude's proposal
links: [#334]
---
# Allow Tripo bodies made from the owner's own art, for heroes and bosses

## Context
CLAUDE.md rules out AI mesh generators (owner, 2026-10-13: not good enough) and STYLE.md forbids the character references as generator input. The Knight was built as a trial that breaks both: Tripo HD from three T-pose views the owner made, then Blender for everything else. The owner asked for a PR of it on 2026-12-23.

## Decision
Proposed, and accepted only when the owner says so on the PR:
- Heroes and bosses may start from a Tripo body made from the owner's own art. The low-poly mesh, rig, held items and clips are still built in Blender.
- The Knight's clips play at 24 poses a second, not STYLE.md's 12 (the owner asked for more frames, 2026-12-23).

## Alternatives considered
- Tripo's own rig and walk: it bent the shield and fused the sword to the hand.
- A text prompt only: the Scrap Goblin made that way was "quite bad" (owner).

## Consequences
- On acceptance, CLAUDE.md, STYLE.md, PLAN.md and the review checklist change to match, and this record becomes `accepted`. Foes keep the old rule.
- If refused, the PR closes and the greybox Knight stays.
