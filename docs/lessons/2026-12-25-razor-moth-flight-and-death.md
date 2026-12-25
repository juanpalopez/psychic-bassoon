---
type: decision
date: 2026-12-25
status: accepted
decided-by: owner
links: [#333]
---
# The Razor Moth flies with slow, even flaps and falls like a leaf

## Context
The Moth's flight and death were each shown to the owner as variants of a prototype.

## Decision
Flight B (slow, even flaps) and death B (it falls like a leaf). Carried by the clips in
`godot/assets/models/enemies/razor_moth.glb` and checked in `godot/tests/render/test_foe_stills.gd`.

## Alternatives considered
- The other flight and death variants: not chosen by the owner.

## Consequences
- The Moth has no attack clip; it cannot be held, so none is played. An attack waits for a design.
