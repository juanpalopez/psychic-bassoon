---
type: decision
date: 2026-12-24
status: accepted
decided-by: owner on Claude's proposal
links: [#630, #663]
---
# Play the clips of the foes at 24 poses a second

## Context
The Goblin's new motion is keyed and baked at 24 poses a second, and `FoeClips` still showed 12.
Claude recommended 24; the owner chose the new motion on 2026-12-24.

## Decision
Foes with clips show every pose at 24 a second, each held until the next, never blended
(`render/foe_clips.gd`, `docs/art/STYLE.md` Movement). What else steps at 12 stays at 12.

## Alternatives considered
- Keep 12: half the keyed poses never show, so the blow and the fall read coarser.
- Blend between poses: it loses the stop-motion look and costs the shader two rows a vertex.

## Consequences
- A foe's clips are keyed and imported at 24 (`animation/fps`), or a pose shows early.
- The pose texture was already baked at 24, so memory and draw calls do not change.
