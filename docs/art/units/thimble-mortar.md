# Thimble Mortar (`thimbleMortar`)

Type: tower. Slow ground splash, cannot hit flyers. 0.7 / 0.8 / 0.95 shots a second at levels I / II / III, range 2.8 / 3.1 / 3.5 cells, blast 0.95 / 1.15 / 1.35 cells. Stands on a 2x2 socket. Replaces the model of October 2026.

- **Reads as:** a fat grey thimble tipped back in a wide card cradle, with a big round mouth. Squat and heavy, where the Spool Guard is a round drum with a wide bow and the Prism Spire is a thin column.
- **Paper idea:** a sewing thimble as big as a cannon, held in a cradle folded from one thick box flap, and loaded by a lolly-stick spoon that flips crumpled paper balls into its mouth.
- **From above:** the round mouth with its thick pale rim, dark inside with a cream ball in it, held between two pale corrugated edges. From behind, the domed end and its dimples. These carry the design; the sides of the base hardly show.
- **Barrel:** unmistakably a thimble: dull grey card, matt, no metal shine, as wide at the mouth as it is long, narrowing to 75 percent at the back and closed by a shallow dome. Pressed dimples, few and large: three rows of about eight, each an eighth of the barrel wide, and more on the dome. The rim is a raised rolled ring, a seventh of the mouth wide, a shade lighter.
- **Rest angle:** 55 degrees above level, so that the rim shows at least as a crescent from every heading.
- **Cradle:** two thick kraft cheeks with rounded tops that end below the rim, corrugated cut edge outward, on a low turntable. A pencil axle runs through both cheeks and the barrel; its ends stick out. The barrel is as wide as the cradle allows, because grey has to dominate.
- **Base:** a low, square card plinth with only slightly cut corners. Large cuts would make it look round, like the Spool Guard's drum.
- **Loader:** a lolly-stick spoon on a chunky post at axle height behind the barrel, with a real bowl and a handle at least a sixth of the barrel wide. An open tray beside it holds three paper balls, each a third of the mouth wide. Post, spoon and tray stand on the turntable, so they turn with the barrel.
- **Friend's mark:** a small kingdom-blue pennant, a quarter of the barrel wide, on a pin at the rear corner of the cradle.
- **Height:** at rest nothing rises above the rim. The game takes the point where the ball leaves, and the place of the level pips, from the top of the model.
- **Tiers:** every level is 12 percent bigger, as today, and adds one part that shows from above. I: barrel, cradle, spoon. II: two narrow blue straps over the barrel. III: gold card crown teeth behind the pale rim, not over it, and a second tray of balls. Grey stays the main colour, or it starts to look like the blue and gold rings of the Prism Spire. The game cannot show parts by level yet; that is a small change in `TowerView`, in its own PR.
- **Colours:** thimble `#8d8f8c`, dimples `#6c6f6d`, rim `#c3c2b8`, cradle kraft `#a0683c`, corrugated edge `#e2bd85`, wood `#ad845a`, balls cream `#efe6cf`, blue `#2f5596`, gold `#d9a441` (level III only).
- **Attitude:** a grumpy old cannon that takes its time and is proud of every shot.

## Moves

The sim tells the game about a shot at the moment it is fired, not before. So the wind-up cannot come before the shot: the tower rests ready to fire, the ball leaves on the first frame, and the slow part is the recoil and the reload. Level III fires every 1.05 s, and every 0.92 s near the Knight (Rally Cry), so fire and reload together take at most 0.88 s (21 frames at 24 a second).

- **Idle (loop, 4 s):** loaded, at the rest angle. The barrel settles on its axle as if breathing, the pennant follows late, and once in a loop the cradle turns a few degrees and back, looking for work. That turn needs its own part under the aim pivot, which no clip moves.
- **Fire (frames 0 to 7):** the ball is gone on frame 0. The barrel kicks down and back into the cradle and holds for two frames; the cheeks spread a little, the plinth stays still, and the pennant whips forward.
- **Reload (frames 7 to 21):** 7 to 11 the barrel swings up to vertical and no further; 11 to 14 the spoon flips over the rear rim; 14 to 16 the ball is seen falling in; 16 to 19 the barrel drops back and the spoon returns; 19 to 21 one small bounce. Ends on the rest pose.
- **At 2x and 3x speed** shots come every 0.3 to 0.7 s. The game speeds up only the clips that blend, so today a stepped clip would restart before the reload is seen. This clip has to be hurried too, with its poses still held: a small change in `TowerView`.
- **Aim:** the turntable turns to the target; no clip moves it.
- **Hit, death:** none. Towers are not attacked.
- **Open, to be tried in boxes:** how the ball gets in. A: the spoon behind the barrel, as above. B: the barrel tips forward and scoops a ball from a tray in front. C: a paper chute at the back drops a ball in from above. A is the first choice; its weak point is that the spoon is thin seen from far away.

## Sound

Voices are wordless (owner, 2026-12-24), and a tower has none.

| Moment | Sound | Cue | How often |
| --- | --- | --- | --- |
| Fire | a low, hollow "toomp" of a thick card tube with a soft puff of fibre, and a dull thimble knock under it; at most 0.3 s | frame 0, the ball leaves | up to 1.1 a second for each tower |
| Impact | a dull padded "flump" with a few flecks of confetti; at most 0.35 s | the ball is drawn landing, 0.33 s after the shot at normal speed. The game starts this sound at the landing; it is not part of the fire sound | after every shot |

- **Voice:** none.
- **Silent:** idle, aiming, the pennant, and the reload: it is quiet, it repeats after every shot, and it would take one of the eight shared voices. Built, upgraded and sold use the sounds every tower shares.
- **Never like:** the Spool Guard's wooden snap (higher and drier), the Orc's club (harder, no hollow ring), the Golem's steps (deeper and slower), the bright thimble clink of a falling guard, or the paper tear of a foe reaching the Heartstone.
- **Length:** fire and impact together stay under 0.8 s, so at normal speed one tower does not overlap itself. At 3x it does.
- **Motion:** greybox not made yet, so no sound is made yet.

## Critique (2026-12-24)

The `character-designer` agent asked for changes: the thimble shape, the rest angle, a loader that can reach, the clip at 2x and 3x speed, and the sounds. All are in the text above, with one difference. It wanted no thimble sound at all, because a falling guard already has a thimble clink. The GDD names muted thimble clinks for the mortar, so a dull low knock stays under the shot.

## Sheet (2026-12-24)

First sheet drawn with the ElevenLabs image tool (trial agreed by the owner), waiting for Gate A. Where the sheet and this brief differ, the brief holds:

- The barrel is too straight and reads a little as a pot. It narrows to 75 percent and ends in a dome, with the dimples in regular rows.
- In FIRE the barrel leans the wrong way. The ball leaves away from the spoon.
- The spoon hangs from the cheek in the small views. It belongs on its own post.
- Level II shows one strap instead of two, and the crown of level III stands too high.
