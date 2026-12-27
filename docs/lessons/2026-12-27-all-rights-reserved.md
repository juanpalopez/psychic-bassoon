---
type: decision
date: 2026-12-27
status: accepted
decided-by: owner
links: [#768]
promote: none
---
# Reserve all rights to the code and art while the repo stays public

## Context
The repository is public and its code was under MIT, which lets anyone copy, change and sell it. The game is going to the App Store. Going private was weighed the same day: on GitHub it makes Actions a paid service (about 16,900 job minutes from 20 to 27 December) and closes the Releases downloads.

## Decision
The repository stays public and `LICENSE` reserves all rights. Claude chose the wording and the form (all rights reserved); the owner asked for the change of license. `CLAUDE.md` (Assets) carries the rule.

## Alternatives considered
- Keep MIT: anyone may ship the game's code as their own.
- A private repository: costs money for Actions, and testers lose the downloads.

## Consequences
- Copies published before the change keep MIT, and the tower models of the Three.js game stay CC0 (`assets/CREDITS.md`); neither can be taken back.
- GUT, the fonts and the CC0 packs keep their own licences.
- An outside contributor would now need a written agreement before their code is merged.
