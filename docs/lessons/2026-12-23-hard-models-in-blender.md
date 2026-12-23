---
type: decision
date: 2026-12-23
status: accepted
decided-by: owner
links: [#613]
---
# Model hard-edged things in Blender and cover them from one sheet cut from the art

## Context
Tripo is accepted for models and assets (2026-12-23-tripo-for-assets.md). The Spool Guard is all planks, discs and beams, with parts that move. The owner asked whether Blender would be better for it, with Tripo for the textures.

## Decision
- The tower is modelled in Blender from the owner's art.
- Its materials are patches cut from that art into one 512 px sheet (`textures/paper/craft_sheet.png`), laid along the grain of each piece. Other towers can use the same sheet.

## Alternatives considered
- A Tripo texture pass on the Blender model (one paid pass, on the base): fair wood, but it dropped the crown, smeared the thread and painted the blue pennants red.
- Vertex colours with the craft shader: the owner found the look strange beside the Knight and the goblin.

## Consequences
- Tripo stays the way to make soft, organic shapes. The art itself stays out of the public repo.
