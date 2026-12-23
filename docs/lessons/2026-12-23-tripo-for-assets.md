---
type: decision
date: 2026-12-23
status: accepted
decided-by: owner
links: [#334]
---
# Accept Tripo for models and assets in general

## Context
AI mesh generators were ruled out on 2026-10-13 (Meshy: not good enough), and STYLE.md kept the character references out of any generator. The Knight was built as a trial that broke both rules: a Tripo body from three T-pose views the owner made, then Blender for the rest. It is the best Knight so far.

## Decision
- **Tripo is accepted for models and assets in general** (owner, 2026-12-23: "starting now we accept tripo, we will be using for models and assets in general"), foes included. The owner's own art may be its input. CLAUDE.md, STYLE.md, PLAN.md, the review checklist and `assets/CREDITS.md` now say so.
- **Budgets are flexible** (owner, same day: "we will be flexible with budget"): unit triangles, textures and the asset size are targets, and a PR that goes over says why. 60 fps with 80 foes on the owner's phone stays the hard limit.
- What does not change: a CREDITS row (it names Tripo), and no third-party characters, brands or likenesses as a reference.
- The Knight's clips play at 24 poses a second; other characters keep 12.

## Alternatives considered
- Tripo's own rig and walk: it bent the shield and fused the sword to the hand, so rig, held items and clips stay in Blender.
- A text prompt only: the Scrap Goblin made that way was "quite bad" (owner). T-pose views with empty hands work.

## Consequences
- The owner's references and the raw Tripo models stay out of the public repo unless the owner says otherwise.
- Foes at 800 to 1,200 triangles are untested with this recipe; the Scrap Goblin is next.
