# Cardboard Golem (`cardboardGolem`)

Type: boss. 850 hp, 0.42 cells a second, armour 6, cannot be blocked, lets out four Scrap Goblins at the moment it is defeated. Ticket #331.

Approved 2026-12-25, not in the game yet: speed 0.50, and the **Ink Slam** skill (#680, `docs/UNIT_ROSTER.md`).

- **Reads as:** a pile of shipping boxes that stood up. The biggest shape on the board: 2.5 Goblins tall, top-heavy, long arms with knuckles near the ground.
- **Paper idea:** every body part is a taped parcel box, and the crate on its upper back has something inside.
- **From above:** an open crate across the upper back and shoulders with its flaps standing up and bright purple ink pooled inside; wide pale tape crossing the tops of dark boxes; the head well forward of the chest so that both eyes show.
- **Head:** a small open box with two large, flat, bright cyan-white eyes on a dark inside.
- **Body:** boxes of different sizes with bevelled edges, a few faded stamps and arrows (no words, no brands), torn corners that show corrugation. Fists are two box stacks. It holds nothing.
- **Colours:** boxes dark kraft `#7a5333`, a few mid kraft `#9c6f45`, tape `#d9b679`, eyes `#bfefff`, ink `#8a45d6` in the crate.
- **Attitude:** slow, certain, does not notice guards.
- **Walk** (walk B, chosen by the owner, 2026-12-25): walks on its knuckles, one long clip of strides with a shoulder roll; the planted foot keeps moving back evenly, the boxes lag and settle.
- **Attack:** none. Nothing can hold it and neither guards nor the hero fight it, so the clip would never play.
- **Ink Slam** (slam A, chosen by the owner, 2026-12-25): rears back and hits the ground with both fists.
- **Hit:** a crate flap opens and shuts; no step back.
- **Death (2 to 2.5 s):** the crate flaps burst open in the first two or three poses, because the Goblins appear at that moment; then it trembles, the tape snaps and the boxes fall outward to both sides into a heap lower than a Goblin.

## Sound

Form and rules: `.claude/skills/unit-sound/SKILL.md`. Voices are wordless (owner, 2026-12-24).

| Moment | Sound | Cue | How often |
| --- | --- | --- | --- |
| Appears | a stack of boxes takes one deep step, tape creaks | spawn | once a boss wave |
| Walk | a padded box thud with a little sub-bass, a creak between steps | each foot or knuckle down | slow, one Golem at a time |
| Hit | a crate flap claps, quietly | flap shuts | open: only if the game plays the hit clip, and then at most once a second |
| Death | flaps burst open, tape snaps, boxes tumble outward and settle | burst in the first three poses, then the tremble, the tape, the heap (2 to 2.5 s) | once a boss wave |

- **Voice:** a deep, hollow box groan when it appears and as it breaks; nothing in between.
- **Silent:** attack (it has none).
- **Ink Slam sounds:** not designed yet.
- **Never like:** the Orc's crunch or the Thimble Mortar's impact: the Golem is deeper and slower than both.
- **Motion:** the owner chose walk B and slam A on 2026-12-25; the other greybox moves are not approved yet.
