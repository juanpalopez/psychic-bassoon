---
type: lesson
date: 2026-12-23
area: render
links: [#613]
promote: none
promoted-to:
---
# Make an attack clip shorter than the time between two attacks

## What happened
The owner said the Spool Guard looked strange when it attacked and suspected the 12 fps. The steps were only part of it.

## Evidence
`godot/content/towers.gd` gives it 3.0, 3.6 and 4.5 shots a second; its `fire` clip was 12 frames at 12 a second, a full second. `TowerView.fire` restarts the clip on every shot, so only its first four frames were ever seen and the string was never drawn again.

## What we learnt
The clip was judged alone in Blender, never at the rate the game plays it. The first fix then lost its last keys: the exporter keeps whole frames only, so keys at fractions of a 12 fps frame left the dart 10% short (found in the review of #614). Keys held at 60 fps then baked the steps back in, while the tracks still said LINEAR (found in the second review).

## Rule next time
Check an attack clip against the fastest rate in the content, put its keys on whole frames, and test that its last key is the rest pose, and sample a blended clip between two keys instead of reading its flag.
