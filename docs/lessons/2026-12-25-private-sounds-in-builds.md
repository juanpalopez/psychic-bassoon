---
type: decision
date: 2026-12-25
status: accepted
decided-by: owner
links: [#694]
promote: none
---
# Keep the ElevenLabs sounds in a private repo and copy them into builds

## Context
The sound effects were made on the owner's paid ElevenLabs account. Its sound effects terms allow them inside a game but not as separate files (<https://elevenlabs.io/sound-effects-terms>, read on 2026-12-25), and this repository is public.

## Decision
The picked files, generated music and the ledger of prompts and credits live in the private repository `juanpalopez/kingdom-of-the-fold-audio`. Local builds and public releases are to copy the sounds in from a pinned commit of it (#694). The sounds committed here stay as the fallback. CLAUDE.md (Assets), `docs/art/AUDIO.md` and `unit-sound` carry it.

## Alternatives considered
- Commit them here: the files would be offered on their own.
- Keep them out of releases: players would never hear them.

## Consequences
- A build without access to the private repository still works, with the public sounds.
- The release build needs a read-only credential for the private repository (#694).
