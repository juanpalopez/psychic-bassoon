---
name: create-asset
description: Create or redo a game asset for Kingdom of the Fold, from idea to animated model in the game - foes, heroes, guards, bosses, towers and props. Covers the design brief and its critique, the reference sheet, the part views, the Tripo or Blender model, textures, rig, animation (deaths included) and the Godot hook-up. Use it whenever someone asks for a new or better character, tower, prop, model, sheet, texture or animation, or says a unit looks dull, stiff or unfinished, even if they name only one step.
---

# Create an asset

One asset goes through eight steps. Each step leaves a file, so work can stop and carry on in another session. The person who owns the game approves the look at four gates; everything between gates runs without asking.

| Step | Output | Who |
| --- | --- | --- |
| 1 Brief | `docs/art/units/<id>.md` | Opus |
| 2 Critique | findings in the brief | `character-designer` agent |
| 3 Sheet | `<art>/<id>/sheet/<id>-sheet.png` | Codex image tool |
| **Gate A** | owner approves the sheet | owner |
| 4 Masters | `<art>/<id>/v2/master_{front,left,back}.png` and `v2/parts/*.png` | Codex image tool |
| **Gate B** | owner approves the pictures and any credits to spend | owner |
| 5 Model | a game GLB of separate pieces, and a still picture beside the master | Blender script; surface from Tripo |
| **Gate C** | owner approves the still model | owner |
| 6 Rig and clips | GLB with clips, and an MP4 of each clip | Sonnet agent, Blender script |
| 7 Critique in motion | findings, then fixes | `character-designer` agent |
| **Gate D** | owner approves the clips and an in-game capture | owner |
| 8 Game | PR with GLB, CREDITS row, tests, captures | Sonnet agent, then review |

`<art>` is the owner's art folder outside the repo (`$KINGDOM_ART`, by default `~/code/kingdom-art`, with `foes/`, `heroes/`, `towers/`, `map/`). This repo is public: sheets, views and raw Tripo models never go into it. Signed URLs, upload grants and object keys never go into files, logs or messages.

## 1 Brief

Read the unit's entry in `docs/UNIT_ROSTER.md`, its numbers in `godot/content/`, and `docs/art/STYLE.md`. Copy the headings of an existing brief in `docs/art/units/`. Speed, attack interval and special flags come from content, because the motion has to match what the sim does: a foe that covers 0.57 cells a second cannot run. The camera looks down at about 60 degrees, so every brief has a "from above" line: hats, shoulders, backs and wing tops carry the design, faces and chests hardly show.

Choose the type; it decides the rest:

| Type | Rest pose | Clips | How the game draws it |
| --- | --- | --- | --- |
| Biped foe | arms 30 degrees out, empty hands | walk, attack, hit, die | crowd: poses baked in a texture (`FoeClips`) |
| Flyer | wings flat and spread, seen from above, front and side | fly, hit, die; attack only if content gives it damage | crowd |
| Boss | arms 30 degrees out, empty hands | walk, attack, hit, die, plus phase or summon | crowd path works; skinned node if it needs more bones |
| Hero | arms 30 degrees out, empty hands | idle, run, attack, ability, hit, fall, rise | skinned node (`knight_model.gd`) |
| Guard | arms 30 degrees out, empty hands | idle, walk, strike, fall, rise | skinned node |
| Tower | no rig; separate parts | idle, fire, reload | parts moved by code |
| Prop | none | none, or a shader | `MultiMesh` |

## 2 Critique

Start the `character-designer` agent with the briefs, all in one call when several units are made together, because the main risk is two units that read the same from far away. Fix every `must` finding in the brief. Tell the owner about any `must` you turn down.

## 3 Sheet

Use the prompt in `references/image-prompts.md`, with an approved sheet as the style picture. Look at the result yourself before anybody else sees it: right number of limbs, the same design in every view, props as in the brief, paper and not plastic. Regenerate a bad one; do not explain it away.

## 4 Master pictures and parts

The first Corrugated Orc failed here: its part pictures had thin arms and a box trunk that the sheet did not have, so the model came out "almost like a big cube". The pictures must agree with each other before anybody models from them.

1. **One master:** front, left and back of the whole figure, at one scale, in a relaxed pose with the arms about 30 degrees from the body and empty hands. **Edit the approved picture; do not redraw it.** A redraw drifts to a generic figure and loses the character the owner liked.
2. **The bare body**, by removing clothes and armour from the master. Then each piece of armour, clothing, shield and weapon alone.
3. A loose piece must keep the proportions it has on the full figure. When it does not, the master wins.
4. Look at every picture. Known faults: a "back" view with a face on it, a side view that is a copy of the front, legs that grow, and patterns or writing that disappear.

## 5 Model and texture

Read `references/models.md`. Short version: boxy and folded units are modelled in Blender as separate rigid pieces from the master outlines, and Tripo supplies the card surface. Tripo builds the body only for lumpy, organic shapes. Show the still model beside the master before any animation: moving a model that the owner does not like is wasted work.

## 6 and 7 Rig, clips and motion critique

Read `references/animation.md` before setting a single key. It holds the rules that came from "the animation needs to look more natural", and what a death must do.

## 8 Game

- GLB in `godot/assets/models/`, a row in `assets/CREDITS.md` that names Tripo when it was used, and `node scripts/check-assets.mjs` green. The asset folder has a size budget: check the room left before you start, not at the end.
- Tests: the clips a unit needs exist, death plays to its end and the unit then leaves, triangles are within the target. Goldens and `godot/sim` do not change for art.
- Captures at the closest zoom, the start zoom and the overview, next to units that already look right.
- 60 fps with 80 foes on the owner's phone is the hard limit. Triangle and size budgets are targets; a PR over one says why.
- At most 300 production lines, one unit per PR, then the usual adversarial review.

## Working on several units

Run steps 1 to 3 for a group together, and then one Sonnet agent per unit for step 6. Keep Tripo calls in the main session, one at a time, each with a stable `idempotency_key`, because a repeated call without one is paid for twice. Tell the owner the credit estimate at Gate B.
