# Thimble Mortar (`thimbleMortar`)

Type: tower. Slow ground splash, cannot hit flyers. 0.7 / 0.8 / 0.95 shots a second at levels I / II / III, range 2.8 / 3.1 / 3.5 cells, blast 0.95 / 1.15 / 1.35 cells. Stands on a 2x2 socket. Replaces the model of October 2026. The owner approved the greybox on 2026-12-25; the model, its shader and its clips are built.

- **Reads as:** a fat grey thimble tipped back in a wide card cradle, with a big round mouth. Squat and heavy, where the Spool Guard is a round drum with a wide bow and the Prism Spire is a thin column.
- **Paper idea:** a sewing thimble as big as a cannon that spins on a giant shirt button and rocks back like a seesaw to catch its next paper ball from a matchbox.
- **From above:** the round mouth with its thick pale rim, dark inside with a cream ball in it, held between two pale corrugated edges. From behind, the domed end and its dimples. These carry the design; the sides of the base hardly show.
- **Barrel:** unmistakably a thimble: dull grey card, matt, no metal shine, as wide at the mouth as it is long, narrowing to 75 percent at the back and closed by a shallow dome. Pressed dimples, few and large: three rows of about eight, each an eighth of the barrel wide. The rim is a raised rolled ring, a seventh of the mouth wide, a shade lighter.
- **Rest angle:** 68 degrees above level, so that the dimples show below the rim from the front and the mouth still shows from behind.
- **Turning:** the base never moves. On it lies a dark round collar, and on the collar a big shirt button in dull cream, almost as wide as the base. Everything above stands on the button, inside its edge, and turns with it; nothing else touches the base. The turning circle has a radius of 0.81, or 1.01 at the size of level III: the socket's half width is 1, so only a corner of the matchbox passes over its edge, by 0.01.
- **Cradle:** two thick wooden cheeks with rounded tops, bound with red thread, standing on the button. The barrel hangs between them on two short pencil stubs that do not cross its inside. The cheeks end below the rim, because grey has to dominate.
- **Base:** a low, square plank box with four corner posts and a sewn cream patch with the blue crown, like the Spool Guard's. Square, so it does not look like the Spool Guard's drum.
- **Loader:** no spoon (owner, 2026-12-24). Each cheek runs back into a broad post with a knee, one thick piece; a back beam and a plank below it tie the two sides, with red thread round the joints (owner, 2026-12-24: the first frame looked fragile). The beam carries a short trough across behind the barrel. A blue matchbox closes its higher end and feeds it. The next ball waits behind the middle of the barrel, held by a low card lip that it hops over.
- **Friend's mark:** the crown patch, the matchbox, and a small blue pennant on the left arm.
- **Height:** at rest nothing rises above the rim. The game takes the point where the ball leaves, and the place of the level pips, from the top of the model.
- **Tiers:** every level is 12 percent bigger, as today, and adds one part that shows from above. I: as above. II: a narrow blue band round the barrel and blue card caps on the cheeks, because the band hides from the front. III: the caps turn gold, and a low gold card crown sits behind the rim, which stays grey. All levels are one mesh: a code in the second UV says which parts belong to which level, and `craft_sheet.gdshader` folds the others away, so a level costs no draw call.
- **Colours:** thimble `#8d8f8c`, dimples `#6c6f6d`, rim `#c3c2b8`, cradle kraft `#a0683c`, corrugated edge `#e2bd85`, wood `#ad845a`, balls cream `#efe6cf`, blue `#2f5596`, button `#c4a877`, gold `#d9a441` (level III; the pencil stubs are yellow at every level).
- **Attitude:** a grumpy old cannon that takes its time and is proud of every shot.

## Moves

The sim tells the game about a shot at the moment it is fired, not before. So the wind-up cannot come before the shot: the tower rests ready to fire, the ball leaves on the first frame, and the slow part is the recoil and the reload. Level III fires every 1.05 s, and every 0.92 s near the Knight (Rally Cry), so fire and reload together take at most 0.88 s (21 frames at 24 a second).

- **Idle (loop, 4 s):** loaded, at the rest angle. The barrel settles on its axle as if breathing, the pennant follows late, and once in a loop the cradle turns a few degrees and back, looking for work. That turn needs its own part under the aim pivot, which no clip moves.
- **Fire (frames 0 to 4):** the ball is gone on frame 0. The barrel kicks down and back, everything on the button tips back 5 degrees over its rear edge, a cream paper puff shows for three frames, and the base stays still.
- **Reload (frames 4 to 21):** 4 to 10 the barrel rocks backward until its mouth faces the trough; 10 to 13 the ball hops over the lip and drops in, while the next one rolls out of the matchbox; 13 to 17 the barrel swings forward again; 17 to 21 it overshoots a little and settles. Ends on the rest pose.
- **At 2x and 3x speed** shots come every 0.3 to 0.7 s. `TowerView` plays every shot faster then, with the poses still held, so the reload is always seen.
- **Aim:** the button and everything on it turn to the target; no clip moves that pivot.
- **Hit, death:** none. Towers are not attacked.
- **Tried in boxes** (`docs/art/greybox/thimble-mortar-mechanism.jpg`): over the whole shot the barrel touches nothing but its two pencil stubs.

## Sound

Voices are wordless (owner, 2026-12-24), and a tower has none.

| Moment | Sound | Cue | How often |
| --- | --- | --- | --- |
| Fire | a low, hollow "toomp" of a thick card tube with a soft puff of fibre, and a dull thimble knock under it, without a ring; the body is over in 0.17 s, a soft tail by 0.3 s; four variations | frame 0, the ball leaves | up to 1.1 a second for each tower |
| Impact | a low, soft, padded "flump", 4 to 6 dB under the kill snap it often falls together with, and no confetti rustle; at most 0.3 s; four variations | the ball is drawn landing, 0.33 s after the shot at normal speed. The game starts this sound at the landing, on the clock that holds back the hit (`HitHold`); it is not part of the fire sound | after every shot |

- **Voice:** none.
- **Silent:** idle, aiming, the pennant, and the reload: it is quiet, it repeats after every shot, and it would take one of the eight shared voices. Built, upgraded and sold use the sounds every tower shares.
- **Never like:** the Spool Guard's wooden snap (higher and drier), the Orc's club (harder, no hollow ring), the Golem's steps (deeper and slower), the bright thimble clink of a falling guard, or the paper tear of a foe reaching the Heartstone.
- **Length:** fire and impact together stay under 0.8 s, so at normal speed one tower does not overlap itself. At 3x it does.
- **Made:** on 2026-12-25 from ElevenLabs takes, in two directions. The owner picked B, the padded puff, over A, the hollow tube, on 2026-12-25. The files stay out of this public repo: the licence allows them inside the game, not as loose files (owner, 2026-12-25: they go in a private repo, and the build adds them).
- **The game needs, in the sound PR:** a choice between variations, a sound at the landing, and a priority so that a crowd of shots does not push out rarer sounds. Today `SoundMap` has one sound for each tower and none for a landing.

## Critique (2026-12-24)

The `character-designer` agent asked for changes to the first brief: the thimble shape, the rest angle, a loader that can reach, the clip at 2x and 3x speed, and the sounds. It has not seen the loader above, which replaced the spoon after the owner's notes. One finding was turned down: it wanted no thimble sound at all, because a falling guard already has a thimble clink. The GDD names muted thimble clinks for the mortar, so a dull low knock stays under the shot.

The same agent then judged the design greybox. Done: a bigger barrel on a darker button, the steeper rest angle, a kick that starts at its extreme on frame 0, bigger paper balls, a quieter level III, fewer triangles. Turned down: a gate that flaps open, because it is another moving part a few pixels high.

## Greybox (2026-12-24)

The owner asked for a Blender greybox that settles design, colours, practicality and animation before any picture. The owner approved the second, sturdier version on 2026-12-25; the scripts, the film and the board are in the art folder. Measured in the second, sturdier version:

- Turning radius 0.79, 0.89 and 0.98 at levels I to III, against the socket's half width of 1.
- Over idle, fire and reload, at half frames, the barrel touches only its pencil stubs.
- About 3,900 triangles; the final model has to come down to 3,000. It needs five separate parts (foot, turning part, barrel, two balls), where today's towers have about three.

## Final model (2026-12-25)

The owner asked to go from the approved greybox straight to the final model and its shader, without a new sheet or master pictures.

![The three levels, and the shot at level III, drawn by the game](../thimble-mortar-model.jpg)

- 2,273 triangles with the parts of all three levels, against the 3,000 limit; five parts, of which the two balls share a mesh. The Mobile renderer draws each part, so a Mortar costs 6 draw calls with its base's shadow, against 4 for the old model and the Spool Guard (counted with 20 of each; Forward+ batches them to 7 against 6 for all 20). If the iPhone check (#691) finds that too many, fold the waiting ball into the turning part. No texture of its own: it wears the Spool Guard's sheet, with two new tiles (grey card, and grey card with dimples).
- The paper ball grows with the level (owner, 2026-12-25): its radius is 0.125, 0.145 and 0.165 at levels I to III, on top of the 12% that the whole tower grows a level; the ball in flight is 0.18, 0.22 and 0.26 cells. The barrel stays as it is. The loader is built for the biggest ball, and a smaller one lies on a thicker floor. Measured again: the head's turning radius is 0.81 at level I and 1.01 at level III, and the barrel still touches only its pencil stubs.
- The paper puff is part of the barrel's mesh; `TowerView` spreads it for three frames after a shot.
- The `character-designer` agent judged the model and asked for colour changes only. Done: a lighter, neutral thimble, a darker button, a paler gold, whiter balls, a higher hop of the ball. Turned down: a longer pennant, because it would leave the turning circle.

## Sheet studies (2026-12-24)

Three sheets drawn with the ElevenLabs image tool (a trial agreed by the owner) are studies, not approved. The final model was built from the greybox instead.
