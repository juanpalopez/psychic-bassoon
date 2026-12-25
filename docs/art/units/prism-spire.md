# Prism Spire (`prismSpire`)

Type: tower. One beam of magic that ignores the Orc's and the Golem's armour, reaches flyers and stays on its foe until it falls or leaves. 34 / 68 / 132 damage a second at levels I / II / III, range 2.3 / 2.6 / 2.9 cells, 100 Buttons to build. Stands on a 2x2 socket. Replaces the model of October 2026, from scratch (owner, 2026-12-25).

**What is wrong with today's tower** (seen in the model and the code, 2026-12-25):

- It never reacts. The sim sends no event for a beam, so the `fire` clip and the glass chime that exist are never played: it looks the same asleep and at work.
- The beam leaves from 80 percent of the model's height, which is the paper crown, a quarter of a cell under the marble.
- The marble is the smallest thing on the tower, held by wires a pixel wide. The biggest thing is a plain tube.
- All three levels draw the same beam, though level III hurts four times as much as level I.
- The wizard's hat of stars and the paper clips belong to no other tower. The new Spool Guard and Mortar share wood, red thread, a crown patch and a part that clearly turns.

## Look

- **Reads as:** a stepped blue lighthouse with one big cyan jewel in a lantern of card shutters. The only tall tower: the Spool Guard is a round drum with a wide bow, the Mortar a squat barrel with a hole.
- **Paper idea:** one long strip of blue card, rolled up tight and then pushed up from the middle, so the roll climbs in steps, as a rolled paper strip does in your fingers. Its cream cut edge is one unbroken line that winds from the foot to the lantern.
- **From above:** a cream six-sided spiral, the jewel in the middle, and three panels round its back that show where the tower is looking.
- **Body:** three turns of the roll with six flat folded sides. The ledge rises a little along every side, so the turns are one spiral and never three separate rings. The card is as thick as a plank. No window, no stars.
- **Foot:** a low six-sided wooden plinth, 1.4 wide, and three thick wooden braces against the roll, each bound with red thread. None stands at the front, which carries a sewn cream patch with the blue crown. It has to look as if you could lean on it.
- **Turning:** the roll and the foot never move. On the roll lies a dark collar, and on it a big round button in dull cream with four holes, wider than the top of the roll, as on the other two shooting towers. Cup, jewel and shutters stand on the button and turn with it.
- **Cup:** a square block of thick folded card that holds the lowest part of the jewel, with one blunt snout at the front, bound with red thread, that points at the foe.
- **Jewel:** one cut crystal, taller than wide, six sides, few and large facets, solid and not see-through. About a quarter of the tower's height. Bright cyan at work, dull teal asleep. Nothing floats, and there is no wire.
- **Lantern:** three panels as thick as the ledges: a back wall fixed to the cup and a shutter hinged on each side of it. Dark blue inside, so that only the jewel is cyan, with a thick cream rim. Asleep, the shutters stand forward along the jewel and box it in on three sides; at work they swing wide like wings. The jewel's tip stands above the rim, so it shows from behind too.
- **Friend's mark:** the crown patch and the blue roll.
- **Height:** 2.35 at level I and 2.9 at level III, less than today's 2.7 and 3.3, because a tall tower hides the road behind it from this camera.
- **Tiers:** each level is 12 percent bigger, as today, and adds parts to the lantern, because it shows from above. I: plain cream rims. II: two fat blue knobs on the hinges, standing over the rim. III: the knobs and the rims turn gold. The beam grows with the level as well: 1, 1.4 and 1.8 times as thick.
- **Colours:** blue card `#2f5596`, shutters inside `#24427a`, cut edge and rims cream `#efe6cf`, wood `#ad845a`, kraft `#a0683c`, button `#c4a877`, thread red `#b3382c`, collar `#3a2a20`, jewel `#5ff0ff` with `#c9fbff` edges, asleep `#2f8f9a`, knobs `#2f6fd0`, gold `#d9a441` (level III only).
- **Attitude:** a proud lighthouse keeper who dozes behind closed shutters and throws them open when there is work.

## Moves

The sim reports no shot. The game reads which foe the tower is locked on, and damage starts in the same instant as the lock. So nothing can charge up before the beam: the beam is there on frame 0, thin, and swells. At level III a Scrap Goblin lasts 0.15 s, so locks can change six times a second, and nothing may restart with each new foe.

- **Asleep (loop, 4 s):** shutters forward, the jewel dull, breathing in light. The head turns a notch, waits, turns back, like a lighthouse that looks for work. That turn has its own part under the aim pivot.
- **Wake (frames 0 to 6, 24 a second):** frame 0 the beam touches the foe at a third of its thickness, the jewel is bright and the shutters are already half open; frame 2 they are open past their rest and the beam is at full thickness; frame 4 the jewel dips in its cup from the push; frame 6 all settle.
- **Beam (loop, 1 s):** the shutters tremble a little, and light climbs the cream edge of the roll from the foot to the lantern, once a second. The shader does this.
- **New foe:** only the head turns, in three held poses (0.25 s), and then follows the foe in steps of 12 a second. The shutters stay open. The beam starts high on the jewel, over the cup and the rims, so it is right while the head still turns.
- **Back to sleep (12 frames):** when there has been no foe for 0.8 s, the shutters close and the light sinks down the roll.
- **At 2x and 3x speed:** the clips follow a state, not a shot, so they keep their own time.
- **Hit, death:** none. Towers are not attacked.
- **To test in the greybox:** the beam against cup and shutters for near foes and all headings; the open shutters at level III inside the socket's half width of 1; whether the light on the spiral shows at phone size.

## Sound

A tower has no voice.

| Moment | Sound | Cue | How often |
| --- | --- | --- | --- |
| Wake | one small wooden click as the shutters open, under 0.1 s, and on it a short glass-rim chime that rises; 0.4 s together; three variations | frame 0 | at most once for each tower in 0.8 s, because it needs the sleep before it; Spires that wake together share one |
| Beam | a soft hum of a wet finger on a glass rim, as a seamless loop, with its strength between 400 and 1,200 Hz so that a phone can play it | fades in over 0.2 s behind the chime, and out over 0.3 s when the last beam ends | long; one loop for all Spires, a little louder with two or more, never louder than a kill |

- **Silent:** asleep, the head turning, each new foe, and back to sleep.
- **Never like:** a laser, an electric buzz, the Ink Shaman's low hum (deeper and rough), or the Razor Moth's flutter of stiff paper.
- **The game needs:** a trigger from the state of the beam, a loop that stops with pause, mute and the end of a run, and a place of its own beside the eight shared voices.
- **Open:** the pitch, so that the hum does not fight the three music tracks.

## What the game needs

- `TowerView` has to follow the lock of a beam tower: wake, turn to the foe, sleep. Today it only acts on a shot.
- When a foe falls, the sim drops the lock until the next tick. The view has to hold the beam's swell and the open shutters through that gap, so that only a wake from sleep starts thin.
- The beam starts at a point named by the model (high on the jewel), not at 80 percent of the height.
- The beam's thickness by level. Its colours: a white and cyan core with a thin rainbow at the edge, because cyan is the colour of friendly magic; today the rainbow is most of it.
- Parts by level in one mesh, as the Thimble Mortar does.
- At most 3,000 triangles and five meshes (foot with roll, head, two shutters, jewel), plus empty pivots for the aim and for the look-round. The jewel is solid, so it needs no see-through layer.
- Tier IV keeps the body and changes jewel and lantern: frost-white petals for the Cryo-Origami Spire, crooked violet panels for the Blot Singularity. Not part of this work.

## Active play (open)

The owner wants the game to feel active, closer to an RTS than to a tower defense that plays itself (2026-12-25). The critique of the whole game decides what that means; no rule changes here. Today this is the most passive tower: it picks its own foe, and before tier IV the player only builds and upgrades it. The design leaves room for one simple order: tap the Spire, then a foe, and the beam stays on that foe. It fits, because this tower is the answer to single armoured foes, and the snout, the shutters and the beam already show whom it burns. It would need a new command in the sim.

## Critique (2026-12-25)

The rough block-out after the fixes is `docs/art/greybox/prism-spire-blockout.jpg` (from the left: level I at work, asleep, seen from behind, level III at work).

The `character-designer` agent judged the first brief and a rough block-out: change first. That version had an open fan of thin pleated card behind the jewel.

- **Done:** the fan became the lantern with shutters (it looked fragile, had no clear job, and awake and asleep were nearly the same picture); dark blue behind the jewel, which had vanished against cream; the button and the snout, because nothing else showed the turning; a true spiral instead of rings; three turns instead of four and a narrower foot with braces beside the patch; a part for level II; a beam that starts above the cup; a click instead of a flick of card.
- **Changed:** it wanted the beam to start at the very tip of the jewel. It starts high on the jewel, so that the light still comes out of the crystal; the greybox checks that it clears the rims.
- **Changed:** it wanted the shutters to wrap the jewel until only the tip shows. They leave the front open, because the jewel is what makes the tower a Prism Spire, also when it sleeps.
