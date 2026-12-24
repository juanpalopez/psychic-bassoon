# Sounds of the units without a brief

The sound tables of the units whose brief in this folder is not written yet. When a unit gets its brief, its part moves there. Form and rules: `.claude/skills/unit-sound/SKILL.md`. Voices are wordless (owner, 2026-12-24).

Clip lengths are those of the models in the game on 2026-12-24. Only the Scrap Goblin's are from the new motion; the others change when their greybox is approved, so nothing is generated for them before that.

## Scrap Goblin (`scrapGoblin`)

New clips are in the game (#663): walk 0.67 s, attack 0.83 s, die 0.83 s.

| Moment | Sound | Cue | How often |
| --- | --- | --- | --- |
| Attack | a crisp tick and a quick dry scrape of the card scraper | contact, at half of the clip (0.42 s) | every 0.8 s while held; a held group shares one sound, at most four a second |
| Death | a sharp tap, then the paper folds up in three quick snaps and the hood flops over | hit at 0 s; snaps at 0.33, 0.42 and 0.50 s, the last one lowest; hood at 0.65 s | the most frequent death; the tap answers the kill at once, the folds follow the body. At most 0.75 s, inside the 0.83 s clip: it may overlap itself, which the owner heard in a group of ten before picking it. Proposal for the PR that adds it: at most three copies at once, and only the tap for a death beyond that |

- **Voice:** a short raspy grunt ("urk") as it is hit, in about one death in three.
- **Direction:** "Crisp" and the grunt, picked by the owner on 2026-12-24.
- **Silent:** walk (a crowd) and hit (the clip is not played; the lean is enough).
- **Never like:** scissors. Today every foe dies with the same scissor snap.

## Knight of Cardboard (`knight`)

His six greybox clips wait for the owner (#630). Today: run 0.83 s, attack 1 s, whirl 0.67 s, fall 1 s, rise 0.83 s.

| Moment | Sound | Cue | How often |
| --- | --- | --- | --- |
| Selected or sent | card plates settle, a pin pushes into cork at the spot | on the tap | when the player acts |
| Run | soft card footfalls | each foot down | quiet; only one Knight is on the board |
| Attack | a short swish, then a card blade slaps thick card | the slap on contact (0.46 s today) | once a second in a fight |
| Blade Whirl | one broad turning whoosh with light slaps | follows the turn; slaps only when foes are hit | every 15 s at most |
| Fall | one knee, then armour folds flat, the shield lands | knee, body, shield | rare, and it must be heard |
| Rise | folds snap upright, one firm stamp | feet planted | rare |

- **Voice:** short, dignified effort sounds for the whirl and the fall. No words.
- **Silent:** idle, hit, and Rally Cry (it is always on).
- **Never like:** metal. His armour is card.

## Guard of the Guard Tent

Today: strike 0.67 s, fall 1 s, rise 0.67 s.

| Moment | Sound | Cue | How often |
| --- | --- | --- | --- |
| Strike | a light toothpick poke on card | contact frame | once a second for each guard; shared by all, quiet |
| Fall | a small card figure topples | body lands | often in a hard wave |

- **Voice:** none; there are too many of them.
- **Silent:** idle, walk and rise (the tent's flap covers the return).
- **Never like:** the Knight: smaller, higher and quieter.

## Towers

No tower has gone through the new steps yet (#300). Built, upgraded and sold use one shared set for all towers.

### Spool Guard (`spoolGuard`)

| Moment | Sound | Cue | How often |
| --- | --- | --- | --- |
| Fire | the wooden snap the owner picked (sketch B), with a puff of air | release of the dart | 3 to 4.5 a second for each tower, 5.2 near the Knight, so at most 0.15 s |

- **Silent:** idle wobble and reload. There is no time for a reload sound between two shots; a tiny tick may be part of the shot.
- **Never like:** a gun, a real bow or a cartoon boing.

### Thimble Mortar (`thimbleMortar`)

| Moment | Sound | Cue | How often |
| --- | --- | --- | --- |
| Fire | a hollow thimble pop, then the cradle rocks | release, then recoil | 0.7 to 0.95 a second |
| Impact | a dull thud and a scatter of paper scraps | the shell lands | the same; it is louder than the shot |
| Reload | a soft card creak | the barrel dips | the same; very quiet, only if the clip shows it |

- **Never like:** an explosion.

### Prism Spire (`prismSpire`)

| Moment | Sound | Cue | How often |
| --- | --- | --- | --- |
| Beam starts | a short rising glass chime | energy gathers, before the beam | at each new fight, not at each new target |
| Beam | a soft wet-glass hum, as a loop | while the beam is on | long; one loop for all Spires |

- **Silent:** the crown turning.
- **Never like:** the Ink Shaman's low hum, or a laser.

### Guard Tent (`guardTent`)

| Moment | Sound | Cue | How often |
| --- | --- | --- | --- |
| Deploy | a paper door flap whips open | the flap opens | when built, and at each return after 4 to 6 s |

### Kitchen Mess Tent (`messTent`)

| Moment | Sound | Cue | How often |
| --- | --- | --- | --- |
| Serve | a small pot lid lifts, a low bubble | the lid opens | open: the game does not play this clip today, so there is no sound until it does |

- **Silent:** the aura, because it is always on.

## Later units

The Lantern Scribe (#636), the Orc Warchief (#634), the Goblin Boss (#635), the tier 4 abilities (#286) and the proposed towers and foes get their table with their brief. Already settled by the GDD: a captain's skill has a wind-up with a warning sound, and the Goblin Boss blows a horn.
