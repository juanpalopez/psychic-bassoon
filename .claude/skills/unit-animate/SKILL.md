---
name: unit-animate
description: Animate a unit or tower for Kingdom of the Fold - first as a greybox of plain boxes to test poses, grip and timing before any final art exists, later as rig and clips on the real model, with checks and a motion critique. Use it for steps 4, 7 and 8 of create-asset, or whenever someone asks for a walk, run, attack, hit, death, idle or fall, says a motion looks stiff, weird or unnatural, or says a weapon or shield is held wrongly.
---

# Animate a unit

Read `create-asset` first when you come here directly: its shared rules (public repo, signed URLs, credits, never overwrite approved files), its gates and the meaning of `<art>` apply to this step.

Steps 4, 7 and 8 of `create-asset`. Read `references/clips.md` before you set a key: it holds the rules for weight, timing, deaths, held items and boxy units, and what the crowd view cannot do.

## Greybox motion (step 4)

Plain boxes at the sheet's proportions, one box per piece, with the real joints. Colour the right and left limbs differently and the weapon in a loud colour, so a wrong pose shows at once.

1. **Collect pose references** with Codex or Grok: this unit, doing this action, from the side, the front and the game's camera. Use them for the pose only. Their phases hardly differ, so timing does not come from them, and single pictures get grips and directions wrong: throw those out and write down which.
2. **Fix the stance first:** the idle or guard pose, not the rest pose the model is bound in. Most clips start and end there, so a fault in it returns in all of them. The Knight's run was corrected while his guard pose still had the elbow at shoulder height.
3. **Key every clip** the type needs, deaths included, not only the walk.
4. **Offer two or three options** where the pose is open, such as how a sword is carried in a run.
5. **Check, critique, show.** Run the checks below, let the `character-designer` agent see the final frames, fix, then send the owner the videos.
6. **Print the cue sheet** (`unit-sound`): the frame and second of every foot down, contact, release, reload and landing. The rough sounds go on these times, and the owner hears them at Gate B with the motion.

Keep the scripts and the joint positions in `<art>/<id>/greybox/`: steps 6 and 7 start from them.

### Arms and held items

These limits come from the Knight's greybox and are working numbers, not the owner's:

- A blade that runs on from the forearm reads as a spike. The handle lies across the palm, with the blade 45 to 105 degrees from the forearm.
- The wrist bends at most 30 degrees. The forearm twists less than 90, better under 60.
- At rest and in a run the elbow hangs down and a little back; it does not wing out.
- Let the wrist lag the forearm by a frame or two; the item stays fixed in the hand and has no keys. An item that stays level while the arm swings looks glued to the air.
- **Look from eight headings with the game's camera.** An item that points at the camera disappears: the Knight's chosen carry does so when he runs to the lower left. Tip it outward, or tell the owner about the weak heading.

A check that your own script satisfies by construction proves nothing: an item parented to the hand always passes the grip distance. Look at the frames as well.

## Rig and clips (step 7)

Move the approved greybox clips to the real model, then fix what the real shapes change. Do not invent new motion here: the owner approved the greybox. A motion that has to change goes back to the owner with the reason. Measure the cue sheet again on the final clips, because the sounds are made to it.

## Critique in motion (step 8)

Give the `character-designer` agent the contact sheets and the in-game captures of the final frames, for every clip. A critic that saw an earlier pass has not seen the fixes; say so when you report.

## What to deliver

- One MP4 with every clip in a row: side view and game camera next to each other, 24 frames a second.
- For a mover, one MP4 of it running along the road from left to right, as in the game.
- One frame of each mover from eight headings, at 40 and 55 degrees.
- Close-ups of each hand that holds something, for each clip.
- The printed numbers from "Checks" in `references/clips.md`, with what they do not cover.
