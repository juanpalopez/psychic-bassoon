---
type: lesson
date: 2026-12-23
area: tooling
links: ['#620']
promote: none
promoted-to:
---
# Format the changed files, not the whole Godot folder

## What happened
`(cd godot && gdformat .)`, as CLAUDE.md lists it, rewrote the vendored GUT files under `addons/gut`.

## Evidence
gdformat output: `reformatted ./addons/gut/gut.gd` (and the rest of the folder); CI checks a file list instead (`.github/workflows/ci.yml`, step "Format and lint").

## What we learnt
The documented local command reaches vendored code that CI never checks.

## Rule next time
Run `gdformat` and `gdlint` on the files you changed; if you ran it on `.`, restore `godot/addons` before committing.
