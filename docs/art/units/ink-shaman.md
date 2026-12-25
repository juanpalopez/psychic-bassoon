# Ink Shaman (`inkShaman`)

Type: biped foe, support. 60 hp, 0.9 cells a second, heals and speeds up foes within 1.6 cells. A weak blow every 1.2 s. Ticket #332.

Approved 2026-12-25, not in the game yet: 120 hp, and the thrown **Ink Smoke** replaces the aura (`docs/UNIT_ROSTER.md`). It winds up for 1 s with the bottle glowing, then throws.

- **Reads as:** a cream ring round a dark violet hood, with a big glowing bottle held high: the one to kill first. Taller than the Goblin, half as wide as the Orc.
- **Paper idea:** a robe of six broad folded paper panels that has soaked up ink from the hem, so it goes from blue-violet to wet dark purple at the bottom.
- **From above:** a wide, stiff, folded cream paper collar like a ruff round the whole hood. This is what sets it apart from the plum hood of the Goblin.
- **Head:** a tall square-folded hood standing upright (not leaning back), a flat cream mask that juts out of the hood and tips up, with one big ink tear.
- **Body:** long folded sleeves, no feet to be seen, torn hem.
- **Holds:** a thick crooked staff (right hand) that raises an ink bottle as big as its head above and to the side of the hood; bright violet ink, cream label, hanging so that it can swing.
- **Colours:** robe `#4f3a86`, wet hem `#2a1846`, collar and mask cream `#ead9b8`, staff kraft `#8a623c`, bottle ink `#c58cff`.
- **Attitude:** calm, sure of itself, hums.
- **Walk** (chosen by the owner, 2026-12-25): glides in the long robe, with no legs; the bottle on the staff glows. The panels trail, the bottle swings late, the staff taps every second step.
- **Attack:** a short poke with a flick of the bottle at half of the clip.
- **Hit:** folds back at the waist.
- **Death:** the hood sinks, the robe panels hinge outward and lie flat like petals over a purple puddle, the mask lands on top, face up. The puddle is part of the mesh, parked under the ground on its own bone until then.

## Sound

Form and rules: `.claude/skills/unit-sound/SKILL.md`. Voices are wordless (owner, 2026-12-24).

| Moment | Sound | Cue | How often |
| --- | --- | --- | --- |
| Attack | a small wet flick of ink | at half of the clip | every 1.2 s while held |
| Heal aura | a soft bottle swish with a low hum, as a quiet loop | while a Shaman is on the board; one loop for all of them | constant, so very quiet |
| Death | an ink bottle tips and glugs, paper panels sink, the mask taps down last | hood sinks, panels open, mask lands | a few a wave |

- **Voice:** a calm, closed-mouth hum, which is also the aura; it breaks off in the death, so the player hears that the healing stopped.
- **Silent:** walk (the staff taps are left out, because the hum already says where it is) and hit.
- **Never like:** the Prism Spire's hum, which is bright glass; this one is low and breathy.
- **Ink Smoke sounds:** not designed yet. The aura loop and the hum's link to the aura go when the smoke replaces it.
- **Motion:** the owner chose the glide and the glowing bottle on 2026-12-25; the other greybox moves are not approved yet.
