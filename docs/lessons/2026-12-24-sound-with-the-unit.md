---
type: decision
date: 2026-12-24
status: accepted
decided-by: owner
links: [#300, #630, #669]
promote: skill
---
# Define a unit's sound with its sheet and moves, and generate it after the motion

## Context
Four test sounds were made in ElevenLabs straight from prompts, and the owner turned them down. The owner then asked to "align audio generation to our animation plan" and said: "As we define the sheets of the roaster and movements, we should also define the sfx/voice/audio needs".

## Decision
A brief has a sound table (effects, voice, loops, silent moments). Rough sounds made in code go on the greybox video, and ElevenLabs is used only after the clips are settled. Voices are wordless. `unit-sound` holds the work, `create-asset` the order, `docs/art/units/` the tables.

## Alternatives considered
- Generate all 37 effects as one batch: lengths and hits would not match clips that do not exist yet.
- Spoken hero lines, or no voices: the owner chose wordless voices.

## Consequences
- No new gate: the owner hears the rough sound at Gate B and the finished one at Gate E.
- Blows need a cue from the view, because the sim sends no event per blow.
- Generated files stay out of this public repo until their licence question is settled.
