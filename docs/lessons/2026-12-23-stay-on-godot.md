---
type: decision
date: 2026-12-23
status: accepted
decided-by: owner on Claude's proposal
links: [#316]
---
# Stay on Godot; close the look gap with art, not a new engine

## Context
The owner suspected Godot limits the visuals. One bridge frame of `feat/painted-tiles` (35a295b3) was rebuilt in Unreal 5.9 with the same meshes, surface patterns and camera, then both engines got the same new props and purple lights (`docs/art/godot-unreal-look-test.jpg`).

## Decision
No migration. The two engines look nearly equal with the same art. Unreal adds crisper shadows and warmer bounce light on cliffs; Godot's purple glow looked better. What the target look still lacks is content: taller stacked cliffs, a waterfall, dense props at the frame edges, bigger crowds, spell effects and warmer evening light.

## Alternatives considered
- Move to Unreal: a rewrite of the sim, shaders, UI and tests for a small gain that a phone build may not keep.

## Consequences
- The test was one still frame on a Mac with Unreal's desktop lighting (Lumen, virtual shadows), tuned only briefly. It says nothing about phone frame rate or look.
- Look again if the final art misses 60 fps on the iPhone 15 Pro and Unreal proves faster on the same scene, or if the game moves to realistic lighting on PC or console.
