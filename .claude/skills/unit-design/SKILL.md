---
name: unit-design
description: Design a unit, tower or prop for Kingdom of the Fold on paper - the brief, its critique, the reference sheet, and later the master pictures and part views that the model is built from. Use it for steps 1, 2, 3 and 5 of create-asset, or whenever someone asks for a character brief, a concept, a reference sheet, a turnaround, part pictures or an image prompt for this game.
---

# Design a unit

Read `create-asset` first when you come here directly: its shared rules (public repo, signed URLs, credits, never overwrite approved files), its gates and the meaning of `<art>` apply to this step.

Steps 1, 2, 3 and 5 of `create-asset`, which holds the order, the gates and the table of types. The greybox (step 4, `unit-animate`) comes between the sheet and the master pictures.

## Brief (step 1)

Read the unit's entry in `docs/UNIT_ROSTER.md`, its numbers in `godot/content/`, and `docs/art/STYLE.md`. Copy the headings of an existing brief in `docs/art/units/`. Speed, attack interval and special flags come from content, because the motion has to match what the sim does: a foe that covers 0.57 cells a second cannot run. The camera looks down at 55 degrees zoomed out and 40 zoomed in, so every brief has a "from above" line: hats, shoulders, backs and wing tops carry the design, faces and chests hardly show.

Choose the type from the table in `create-asset`. Write how each hand holds each item, and how the unit carries it at rest and on the move, because the greybox tests exactly that.

Write the clips the type needs, one line each, and next to them the unit's **sound table**: effects, voice, loops, and what stays silent. `unit-sound` holds the form and the rules. A brief without it is not finished, and when you show the owner the sheet at Gate A, show the moves and the sound table with it.

## Critique (step 2)

Start the `character-designer` agent with the briefs, all in one call when several units are made together, because the main risk is two units that read the same from far away. Fix every `must` finding in the brief. Tell the owner about any `must` you turn down.

## Sheet (step 3)

Use the prompt in `references/image-prompts.md`, with an approved sheet as the style picture. Look at the result yourself before anybody else sees it: right number of limbs, the same design in every view, props as in the brief, paper and not plastic. Regenerate a bad one; do not explain it away.

## Master pictures and parts (step 5)

Start only when the greybox is approved. If the greybox changed a proportion (a longer arm, a smaller shield), show the owner the change at gate B, then put it in the brief and in the master, so that the model gets the shape that can move.

The first Corrugated Orc failed here: its part pictures had thin arms and a box trunk that the sheet did not have, so the model came out "almost like a big cube". The pictures must agree with each other before anybody models from them.

1. **One master:** front, left and back of the whole figure, at one scale, in a relaxed pose with the arms about 30 degrees from the body and empty hands. **Edit the approved picture; do not redraw it.** A redraw drifts to a generic figure and loses the character the owner liked.
2. **The bare body**, by removing clothes and armour from the master. Then each piece of armour, clothing, shield and weapon alone.
3. A loose piece must keep the proportions it has on the full figure. When it does not, the master wins.
4. Look at every picture. Known faults: a "back" view with a face on it, a side view that is a copy of the front, legs that grow, and patterns or writing that disappear.

