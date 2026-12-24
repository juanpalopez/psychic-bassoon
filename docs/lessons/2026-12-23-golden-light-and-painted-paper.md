---
type: decision
date: 2026-12-23
status: accepted
decided-by: owner on Claude's proposal
links: [#95, #612]
---
# Light the valley with a low golden sun and cover the ground with painted paper

## Context
The models matched the owner's concept art, but the light and the flat ground did not.

## Decision
The owner approved a lower, stronger, warmer sun with soft violet shade and a warm haze. They asked for grass, road and road edges with painted depth, rock-like canyon walls and a single grass border. `docs/art/STYLE.md` carries it.

## Alternatives considered
- Patterns drawn in the shader only: flat up close, and they shimmer when zoomed out.
- Moving to another engine: the gap was light and texture, not Godot.

## Consequences
- Grass, road and rock use painted tiles with mipmaps; the palette still sets their colour (`tile_tone.gdshaderinc`).
- The owner allowed Codex for reference images. They were told that the painted tiles also come from Codex, and approved the look with them on 2026-12-24. Tripo or Blender make the models. The owner's reference art stays out of this public repo.
- The ground costs more to draw: the stack merges after review, and the frame rate is measured on the final stack.
