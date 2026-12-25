# Prism Spire (`prismSpire`)

Type: tower. One beam of magic that ignores the Orc's and the Golem's armour, reaches flyers and stays on its foe until it falls or leaves. 34 / 68 / 132 damage a second at levels I / II / III, range 2.3 / 2.6 / 2.9 cells, 100 Buttons to build. Stands on a 2x2 socket. Replaces the model of October 2026, from scratch (owner, 2026-12-25).

**What is wrong with today's tower** (seen in the model and the code, 2026-12-25):

- It never reacts. The sim sends no event for a beam, so the `fire` clip and the glass chime that exist are never played: it looks the same asleep and at work.
- The beam leaves from 80 percent of the model's height, which is the paper crown, a quarter of a cell under the marble.
- The marble is the smallest thing on the tower, held by wires a pixel wide. The biggest thing is a plain tube.
- All three levels draw the same beam, though level III hurts four times as much as level I.
- The wizard's hat of stars and the paper clips belong to no other tower. The new Spool Guard and Mortar share wood, red thread, a crown patch and a part that clearly turns.

## Look

The owner chose this mix from six inspiration boards on 2026-12-25: the folded body and the paper bud of the "Origami Obelisk", and the "Bobbin Loom" whose threads of different colours make the colour of the crystal and which spins while it attacks.

- **Reads as:** a solid blue folded obelisk with a merry-go-round of coloured thread bobbins on top, and over them one big cyan crystal. The tallest tower: the Spool Guard is a round drum with a wide bow, the Mortar a squat barrel with a hole.
- **Paper idea:** a shirt button as a merry-go-round. A bobbin stands on a peg in each of its holes, and the threads run up and spin their colours into the crystal: blue and green make cyan.
- **From above:** the brown button, the bobbins as coloured dots round the edge, and the crystal in the middle.
- **Body:** one folded sheet with eight sides, a little over half as wide at the top as at the bottom, and half of the tower's height. Mostly blue, each side with one sharp crease down its middle, and a long creased cream diamond on every second side. No stripes, because the Guard Tent has them, and no window or pennants.
- **Foot:** a low eight-sided wooden plinth and four thick wooden braces with a band of red thread high round the body. A sewn cream patch with the blue crown stands on the front panel. It has to look as if you could lean on it.
- **Turning:** the feeling of "hilanderas", women spinning thread (owner, 2026-12-25, after the first film in the game). Body, foot, column, bud and crystal never move. On the body lies a dark collar, and on it a big shirt button of mid-brown wood with four large dark holes, three quarters as wide as the foot, so that the body shows under it. Brown, because a white bobbin has to stand out on it. The button turns round the column with the bobbins and their threads, and each bobbin turns on its own peg.
- **Bobbins:** short and fat, a pale wooden disc below and above, the thread between them in one plain colour, which also shows on top. They stand at the very rim, an eighth of the tower's height, or they vanish on a phone.
- **Threads:** one from the side of each bobbin, drawn tight to the foot of the column and wound up round it, nearly once, into the bud. They are wound so that they seem to climb while the button turns. Thick twisted yarn, 0.08 of a cell. Dull and greyed asleep; at work a bright band runs up each one in its own colour and turns cyan at the top, so that the thread is seen to feed the crystal.
- **Crystal:** one cut crystal, taller than wide, six sides, few and large facets, solid and not see-through, a quarter of the tower's height. It stands on a wooden column in the middle of the button, in a bud of four thick, blunt card petals in blue and cream. At work it is cyan, glows, throws light on the inside of the petals and has a soft halo that fades out about as wide as the button; asleep it is dark teal, a quarter smaller, and only its top third shows.
- **Friend's mark:** the crown patch and the blue panels.
- **Height:** 2.7 at level I and 3.3 at level III, as today and no more, because a tall tower hides the road behind it from this camera.
- **Tiers:** each level is 12 percent bigger, as today, and fills a hole of the button. I: a blue and a green bobbin, opposite each other, and two empty holes. II: a cream-white third. III: a gold fourth. So the player can count the level on the tower, and sees that there is room for more. The beam is a laser (owner, 2026-12-25): straight and thin, with a white-hot core and a sharp blue edge, 0.075, 0.10 and 0.13 cells thick at levels I to III.
- **Tier IV (not part of this work):** the same tower with other threads. Ice blue and white for the Cryo-Origami Spire, violet and ink for the Blot Singularity, and the crystal takes that colour. Before that, no thread is red or violet, because blue and red make violet, the colour of the Blot.
- **Colours:** blue card `#2f5596`, cream `#efe6cf`, wood `#a8703f`, button `#8a5f38`, collar and holes `#3a2a20`, red thread of the band `#b3382c`, bobbins blue `#2f6fd0`, green `#3f9a5a`, white `#f4efe2` and gold `#d9a441`, crystal `#5ff0ff` with `#c9fbff` only on the edges and one top facet, asleep `#24606b` without glow.
- **Attitude:** a quiet spinner who only comes alive when there is colour to spin.

## Moves

The sim reports no shot. The game reads which foe the tower is locked on, and damage starts in the same instant as the lock. So nothing can charge up before the beam: the beam is there on frame 0, thin, and swells. At level III a Scrap Goblin lasts 0.15 s, so locks can change six times a second, and nothing may restart with each new foe.

The top does not aim. The beam leaves the crystal in any direction, up to a Razor Moth as well as down to an Orc, and the spinning top says "at work" from every side.

- **Asleep (loop, 4 s):** the button stands still, the crystal sits low in the bud, dull and dark (a breath of light can come later). Once in a loop the button turns a small notch and back. It always rests at a quarter turn, two bobbins in front and two behind, so that the level can be counted.
- **Wake (frames 0 to 6, 24 a second):** frame 0 the beam touches the foe (at its full thickness for now; starting at a third of it and swelling is still to do), crystal and threads light up; frame 2 the crystal has popped up over the petals, 0.18 of a cell past its rest and stretched, and the beam is at full thickness; frame 4 it dips a little under; frame 6 it is at rest, while the button gathers speed.
- **Spin (loop):** the button turns one round in 1.5 s, in held poses, 12 a second, so 20 degrees each. That is slow enough for the eye to follow one gold bobbin. The bobbins turn on their pegs twice as fast, the other way. The light runs up the threads into the crystal, by the shader.
- **New foe:** nothing on the tower changes, only the beam moves over. A small four-pointed star marks where it hits, as part of the beam's mesh.
- **Back to sleep (about 20 frames):** when there has been no foe for 0.8 s, the button runs down to the next quarter that it can reach softly, the crystal sinks into the bud, slowly first, and the light goes out in four steps.
- **At 2x and 3x speed:** the clips follow a state, not a shot, so they keep their own time.
- **Hit, death:** none. Towers are not attacked.
- **Tested in the greybox (2026-12-25):** level III reaches 0.93 of a cell from its middle (limit 1) and is 3.3 tall; the boxes have 1,100 to 1,500 triangles. The beam leaves from the tip of the crystal. It clears the bobbins for an Orc 1.4, 1.7 and 1.9 cells away at levels I, II and III, and the petals from 2.0, 2.4 and 2.8. Nearer than that its glow brushes a petal in passing.

## Sound

A tower has no voice.

| Moment | Sound | Cue | How often |
| --- | --- | --- | --- |
| Wake | one small wooden click as the button starts, under 0.1 s, and on it a short glass-rim chime that rises; 0.4 s together; three variations | frame 0 | at most once for each tower in 0.8 s, because it needs the sleep before it; Spires that wake together share one |
| Beam | a soft hum of a wet finger on a glass rim, with a tiny wooden tick of a bobbin at every quarter turn (0.375 s) and a slow swell, as a seamless loop, with its strength between 400 and 1,200 Hz so that a phone can play it | fades in over 0.2 s behind the chime, and out over 0.3 s when the last beam ends | long; one loop for all Spires, about 2 dB louder with two or more, 6 dB quieter after 3 s without a new wake, never louder than a kill |

- **Silent:** asleep, each new foe, and the run-down.
- **Never like:** an electric buzz, a sewing machine's rattle, the Ink Shaman's low hum (deeper and rough), or the Spool Guard's wooden snap.
- **The game needs:** a trigger from the state of the beam, a loop that stops with pause, mute and the end of a run, and a place of its own beside the eight shared voices.
- **Open:** the pitch, so that the hum does not fight the three music tracks.

## What the game needs

- `TowerView` has to follow the lock of a beam tower: wake, spin, sleep. Today it only acts on a shot.
- When a foe falls, the sim drops the lock until the next tick. The view has to hold the beam's swell and the spin through that gap, so that only a wake from sleep starts thin.
- The beam starts at a point named by the model (the tip of the crystal), not at 80 percent of the height.
- The beam's thickness by level. Its colour: a white and cyan core; today a rainbow is most of it.
- Bobbins and threads by level in one mesh, as the Thimble Mortar shows its parts by level.
- Three meshes: foot, body, column and bud; the turning button with bobbins and threads; and the crystal, with one material each; only the foot casts a shadow. A full late board is already over the budget of 120 draw calls, so no further moving parts. At most 3,000 triangles.

## Active play (open)

The owner wants the game to feel active, closer to an RTS than to a tower defense that plays itself (2026-12-25). The critique of the whole game decides what that means; no rule changes here. Today this is the most passive tower: it picks its own foe, and before tier IV the player only builds and upgrades it. The design leaves room for one simple order: tap the Spire, then a foe, and the beam stays on that foe. It fits, because this tower is the answer to single armoured foes, and the beam already shows whom it burns. It would need a new command in the sim.

## Critique (2026-12-25)

**First version**, a lighthouse of rolled blue paper. The `character-designer` agent asked for a sturdy lantern with shutters instead of a thin fan, a button that shows the turning, a part for level II and a beam that starts above the rims. The owner then asked for inspiration boards and chose the mix above. What the critique found still holds: awake and asleep must look different, the crystal needs a dark or plain ground behind it, and the view must bridge the gap after a kill.

**This version:** change first. All six findings are in the brief and in the rough block-out, `docs/art/greybox/prism-spire-blockout.jpg` (from the left: levels I, II and III at work, level I asleep, levels II and III turned): a darker and smaller button with the bobbins at its rim, a blue body with diamonds instead of stripes, a crystal that sinks when it sleeps, thicker threads with a running light, a crystal that stays cyan, and a hum that steps back after 3 s.

**Greybox motion:** change first, for widths, angles and timing, not for the design. Done: a thinner beam from the tip of the crystal, a fixed resting angle, a softer way to sleep, a clearer pop on waking, longer threads, bigger petals and a star where the beam hits.

**In the game, with the spinning threads:** change first, all done: threads that climb the column in a steep spiral instead of lying round it like hoops, a running light that is clearly seen, a halo that stays over the button, a smaller star at the foe, and a crystal that is smaller asleep.
