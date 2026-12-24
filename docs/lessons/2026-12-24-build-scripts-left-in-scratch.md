---
type: lesson
date: 2026-12-24
area: harness
links: [#330]
promote: none
promoted-to:
---
# Keep every script a shipped model needs in the art folder, then commit it with the model

## What happened
The Orc's last passes on the GLB (repack, shield hold, attack pose) imported or ran five scripts
that lived only in a session's scratch folder, and two named that folder by its full path.

## Evidence
`postfix/pose.py` in the art folder: `exec(open('/private/tmp/.../face/pieces.py').read())`.

## What we learnt
The art folder held the entry scripts, so it looked complete; a restart would have lost the rest.

## Rule next time
Before a model's PR, run its build chain from a copy of the committed scripts alone.
