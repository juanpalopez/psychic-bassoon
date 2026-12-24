---
type: decision
date: 2026-12-24
status: accepted
decided-by: owner
links: [#639, #641, #643, #648]
---
# Allow the image tools of Codex and Grok

## Context
The painted ground tiles and the reference sheets come from the image tool in Codex, and the rules named only Tripo. Asked on 2026-12-24 whether Codex may also make ground textures, the owner answered: "yes you can also use grok headless and compare when needed. If needed you may also ask for animation for reference."

## Decision
Codex and Grok may make reference pictures, animation references and painted textures (CLAUDE.md, Assets; `docs/REVIEW-CHECKLIST.md`). A texture made on the owner's account counts as the owner's own, and its row in `assets/CREDITS.md` names the tool. Models still come from Blender and Tripo.

## Alternatives considered
- Reference pictures only: the ground tiles would have to be made again.

## Consequences
- The owner's reference art, sheets and references stay out of this public repo; only finished tiles ship.
- On the first try (2026-12-24) Grok's headless mode stopped at a permission prompt and made no picture, so Codex makes them for now.
