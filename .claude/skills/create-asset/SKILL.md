---
name: create-asset
description: Create or redo a game asset for Kingdom of the Fold, from idea to animated model in the game - foes, heroes, guards, bosses, towers and props. This is the main skill - it gives the order of the steps, the owner's gates and the shared rules, and sends each step to unit-design, unit-animate, unit-model, unit-sound or unit-in-game. Use it whenever someone asks for a new or better character, tower, prop, model, sheet, texture or animation, or says a unit looks dull, stiff or unfinished, even if they name only one step.
---

# Create an asset

One asset goes through nine steps. Each step leaves a file, so work can stop and carry on in another session. The owner approves the look at five gates; everything between gates runs without asking. Load the skill of the step you are on, not all of them.

| Step | Output | Skill | Who |
| --- | --- | --- | --- |
| 1 Brief | `docs/art/units/<id>.md`, with its sound table | `unit-design`, `unit-sound` | Opus |
| 2 Critique | findings in the brief | `unit-design` | `character-designer` agent |
| 3 Sheet | `<art>/<id>/sheet/<id>-sheet.png` | `unit-design` | Codex image tool |
| **Gate A** | the sheet, with the moves and the sound, voice and audio needs beside it | | owner |
| 4 Greybox motion | `<art>/<id>/greybox/`: an MP4 of every clip, made with plain boxes, plus its scripts and joint positions, the cue sheet and rough sounds on the video | `unit-animate`, `unit-sound` | Sonnet agent, Blender script |
| **Gate B** | how it moves and holds its items, the direction of its sound, and any proportion that had to change | | owner |
| 5 Masters and parts | `<art>/<id>/<version>/master_{front,left,back}.png` and `<version>/parts/*.png` | `unit-design` | Codex image tool |
| **Gate C** | the pictures, and any credits to spend | | owner |
| 6 Still model | a game GLB of separate pieces, and a picture beside the master | `unit-model` | Blender script; surface from Tripo |
| **Gate D** | the still model | | owner |
| 7 Rig and clips | GLB with clips, an MP4 of each clip, and the cue sheet measured again | `unit-animate` | Sonnet agent, Blender script |
| 8 Critique in motion | findings, then fixes; then the finished sounds on the clips | `unit-animate`, `unit-sound` | `character-designer` agent; sounds from ElevenLabs |
| **Gate E** | the clips with their sound, and a capture in the game | | owner |
| 9 Game | PR with GLB, sound triggers, CREDITS row, tests, captures | `unit-in-game`, `unit-sound` | Sonnet agent, then review |

**Why the greybox comes before the pictures and the model** (owner, 2026-12-24): the Knight's boxes showed a sword that ran on from the arm like a spike, and a guard pose with the elbow up at the shoulder. In boxes that is a changed script; in a finished model it is new pictures, a new model and perhaps new credits.

**Why sound is part of the unit** (owner, 2026-12-24): what a unit needs to be heard doing is defined with its sheet and its moves, and nothing is generated before the motion it belongs to is approved. The first test sounds came straight from prompts and did not fit.

Props without moving parts skip steps 4, 7 and 8 and gate B; gate E is then only the capture in the game.

**Towers start in Blender** (owner, 2026-12-24): brief, critique, then a greybox in real shapes and flat colours that settles the design, the colours, how it works (how it turns and reloads, and what may touch) and the motion, all at gate B. The pictures of steps 3 and 5 are drawn from the approved greybox. Show idle, fire and reload at the game's rates for levels I and III and at 3x speed, a full turn, two or three colour ways beside a tower that is in the game, all levels, and eight headings. The first Thimble Mortar sheets drew a loose spoon and a cradle that could not turn; only boxes showed it.

## Types

The type decides the rest pose, the clips and how the game draws the unit:

| Type | Rest pose | Clips | How the game draws it |
| --- | --- | --- | --- |
| Biped foe | arms 30 degrees out, empty hands | walk, attack, hit, die | crowd: poses baked in a texture (`FoeClips`) |
| Flyer | wings flat and spread, seen from above, front and side | fly, hit, die; attack only if content gives it damage | crowd |
| Boss | arms 30 degrees out, empty hands | walk, attack, hit, die, plus phase or summon | crowd path works; skinned node if it needs more bones |
| Hero | arms 30 degrees out, empty hands | idle, run, attack, ability, hit, fall, rise | skinned node (`knight_model.gd`) |
| Guard | arms 30 degrees out, empty hands | idle, walk, strike, fall, rise | skinned node |
| Tower | no rig; separate parts | idle, fire, reload | parts moved by code |
| Prop | none | none, or a shader | `MultiMesh` |

## Shared rules

- `<art>` is the owner's art folder outside the repo (`$KINGDOM_ART`, by default `~/code/kingdom-art`, with `foes/`, `heroes/`, `towers/`, `map/`). This repo is public: sheets, views and raw Tripo models never go into it. The art folder has no git, so never overwrite an approved file: a new pass gets a new folder. Working scripts, such as the greybox's, live there too, not in a scratch folder that a restart clears; the script that builds a shipped model is committed to `assets-src/`.
- Signed URLs, upload grants and object keys never go into files, logs or messages.
- Tripo credits are spent only after the owner agreed at Gate C. Tell the owner the estimate there.
- Look at every picture and video yourself before the owner sees it. Send videos as MP4 (H.264, yuv420p), because the owner often watches on a phone.
- When a pose or a shape is open, show two or three options side by side, with your choice and its weak point, instead of one result after another.
- A gate is passed only by the owner's own words. An agent's report is not an approval.

## Working on several units

Run steps 1 to 3 for a group together, then one Sonnet agent per unit for steps 4 and 7. Blender renders run one at a time. Keep Tripo calls in the main session, one at a time, each with a stable `idempotency_key`, because a repeated call without one is paid for twice.
