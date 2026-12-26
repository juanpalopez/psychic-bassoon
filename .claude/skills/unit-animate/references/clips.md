# Animation that looks natural

The world is stop-motion paper, but stiff is not a style. Plain sine swings and symmetric poses read as a robot. These rules fix the usual causes.

## Before keying

Write one line of character for the motion ("tired heavy worker who leans into every step") and get the numbers from content: speed, attack interval, blockable, flying.

- **Feet must not slide.** Stride length × scale × steps per second equals the speed in the game. `FoesView` already plays the walk by distance travelled, so slows and speed-ups fit; what must match is the stride length of the clip and the view's stride constant for that unit.
- The blow lands when the sim deals damage. Wind-up and recovery fit inside the attack interval.

## Every clip

1. **Weight first.** Hips move over the standing foot, drop on contact and rise when passing. Shoulders turn against the hips.
2. **Contact, down, passing, up:** key these four poses for each leg. Heel meets the ground first, toe leaves last. Do not drive legs with one sine.
3. **Overlap.** Hood, ears, cape, skirt, satchel and head follow the body two to four frames late and settle after it. Nothing starts and stops on the same frame.
4. **Uneven timing.** Slow in, fast through, slow out. Hold the wind-up and the hit a little longer than feels right.
5. **Break the mirror.** One arm swings wider, the head tilts, the weapon hand hangs lower.
6. **Arcs, not lines,** for hands, head and weapon.
7. **Loops close:** first and last frame match in pose and speed.
8. Key at 24 frames a second. The game plays foes with clips at 24 too, each pose held, never blended. Set `animation/fps=24` in the import file of every new unit and turn the animation optimizer off (`godot/assets/models/heroes/knight_of_cardboard.glb.import` shows both).

By type: a swarm foe scurries (quick short steps, bobbing head); a bruiser drops his weight on each step and the plates settle after; a caster glides with trailing robes; a flyer folds wings fast on the down beat, the body rises and sinks against them; a boss is slow with long holds.

## Death

Every foe and hero has one, and it is part of the design, not a fall-over at the end.

- Three beats: **hit** (2 to 4 frames, away from the blow), **losing it** (stagger, knees, wings crumple; 8 to 14 frames), **settle** (weight lands, one small bounce, loose parts settle last).
- It is a paper death that fits the unit: the Goblin folds up and its hood drops over it; the Orc's plates come apart; the Shaman runs out as ink and the empty robe sinks; the Moth crumples and spirals down; the Golem bursts at the seams, because the sim lets Goblins out there.
- No blood, no gore.
- Readable from far away within half a second: the silhouette goes from tall to flat, so a player knows that target is done.
- Total 0.7 to 1.2 s for a crowd foe, up to 2.5 s for a boss. Bodies leave soon after; a crowd of corpses costs frames and hides the road.
- A hero falls and stays down (`fall`), and later gets up (`rise`): `rise` starts on the last pose of `fall`. Falling is dignified, on one knee first.

## What the crowd view can and cannot do

- Bones move and turn; they do not scale. Two bones per vertex, one mesh, one map. Nothing pulses or glows alone: swing it or paint it bright.
- To make something appear (a puddle, a goblin inside a crate), model it, park it under the ground on its own bone and move it up.
- One walk clip plays per stride length walked, and the game board halves foe speed. Give slow foes long clips with evenly moving feet; a hold in a walk makes the feet slide.
- The blow of an attack clip sits at half of the clip.
- The lowest point of the rest pose stands on the road. A flyer's height lives in its root bone.
- A foe that content says cannot be blocked, or does no damage, never plays an attack. The Golem has damage in its content but cannot be held, so it has no attack clip either.

## Held items

The owner's rule (2026-12-24): weapons and accessories stay aligned with the hands and gripped while idle, moving, attacking and falling, and a unit that attacks or is attacked looks at its opponent.

How we meet it (working limits from the Orc and the Knight, not the owner's numbers):

- The view turns foes, guards and heroes to their opponent (`FoeFacing`); the clip keeps the blow and the shield straight ahead.
- The handle runs through the middle of the closed fist. A shield has its strap on the forearm and its handle in the fist. Hand and item each have a named grip point.
- The item follows the hand (a shield: the forearm) and has no keys of its own: a child of it in Blender, weighted to its bone in the one mesh for the game. If it looks wrong, change the arm.
- A shield stays upright and faces the foe through the attack, and does not cover the eyes. In a fall it ends on the ground, not hovering over the chest.
- Items stay in the hand to the end of a fall. The one exception is a death whose brief says the item is dropped: it then has a bone of its own from the frame of release, and the grip is measured up to that frame.
- Measure every frame of every clip: at most 1 percent of the unit's height between the two grip points, at most 5 degrees off the angle the item has in the hand at rest, and no item, fist or forearm inside the body, the head or the ground. If the arm cannot avoid the chest, change the proportions.
- Look at a close-up strip of each hand for each clip.

## Boxy units are puppets

Pieces are rigid, one bone per vertex, and nothing bends. Turn at the joints, let plates and skirt strips follow late on their own bones, and check on every frame that no piece passes through another except the pairs listed on purpose. When a pose cannot avoid it, the shape is wrong: fix the model, not the pose.

What worked on the Orc and the Knight (2026-12-24):

- **Skirt strips** follow the angle of the thigh next to them: measure the smallest angle that clears the leg, for each strip, before animating. A strip opens only as far as its thigh needs in that frame and falls back at once. The centre strip gets a small late swing of its own; driven by the thighs it stands out in front like a plank.
- **A run is upright:** a lean of 8 degrees at most, real knee lift, and the arms well away from the trunk. Crouching and leaning read as "very weird".
- **A fall ends long and flat.** Hit, a step back, one knee, then down, with the shield flat beside the body. A body that folds into a ball reads as a lump from the game camera.
- **Short legs hide the steps** from above. Exaggerate the shoulder roll and the shift of weight, because those are what the player sees.
- Join the pieces into one skinned mesh with one material for the game: 42 nodes would be 42 draw calls.

## Checks

- Contact sheet of every second frame, from the side and from the game's camera, plus an MP4 at real speed (H.264, yuv420p, side view and game camera next to each other), because the owner often watches on a phone.
- Printed numbers: foot slip over a stride, lowest point (nothing under the ground), item overlaps with the body (0 wanted), worst edge stretch.
- The import setting `animation/fps` matches the rate of the clip; a wrong value resamples it and the feet slip.
- In-game capture walking, fighting and dying, then the motion critique (step 8).
