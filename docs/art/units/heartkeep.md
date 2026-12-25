# Heartkeep (the Heartstone's castle)

Type: landmark, with moving parts. It stands where the road ends, in place of today's red paper heart on a stone. The rules do not change: 20 Heartstone health, the same 2x2 block, a foe that gets there takes its `leak` (1 to 6) and is gone. The GDD already calls this place the Heartkeep, "a small, readable fortified castle whose health is represented by its glowing heart crystal" (section 2); the game never had the castle. The owner asked for "a bit more elaborated castle" after seeing the Pop-up Castle board (2026-12-25).

**What is wrong with today's Heartstone** (seen in the model and the code, 2026-12-25):

- It is one fixed piece of 92 triangles. It looks the same with 20 health and with 1; only the number in the HUD moves.
- A foe that arrives simply disappears. Nothing at the end of the road answers it.
- It is 1.8 cells wide, less than some towers, so what the player defends looks less important than what defends it.

## Look

- **Reads as:** a white and blue castle standing up out of an open storybook, with a big red heart on its highest tower.
- **Paper idea:** the kingdom is a pop-up book. The castle unfolds when the book opens, and the kingdom is lost when the book shuts.
- **From above:** a cream rectangle with a green painted page, four blue pointed roofs at the corners and the red heart in the middle. No tower has that outline: they are round or square and stand on a single foot.
- **The camera sees its back.** The road comes from the left and the camera is turned 30 degrees, so the gate's face looks away from the player. The near side and the east end carry the design: low walls there, the two lower turrets in front and the two high ones behind, the curved page ends and the gold corners.
- **Book:** a dark blue cover with gold corners, two thick blocks of pages that curve down into the fold, with three or four thick dark lines along their cut edges. It is as thick as a terrace step is high, so it is a building's base and not a flat plate.
- **Road:** it runs through the gate into the fold of the book. The gatehouse stands on the edge of the 2x2 block, where foes disappear today, so now they go in through a gate.
- **Keep:** a wide eight-sided tower with blue stripes, low stone merlons and a gold cup on top. It stands towards the east end, so that all four turrets have clear ground round them. **Heart:** the red folded heart the player knows, larger than today's and the only red thing on the castle, turned to the camera, its whole point above the merlons. It stays red: the HUD's heart is red, and cyan belongs to the Prism Spire.
- **Four turrets:** six-sided, blue roofs, a cream flag with a blue stripe on each. Each one stands for five health.
- **Size:** 4.6 cells along the road and 5 across, about 4 high to the top of the heart. The rules keep the 2x2 block; the book lies beyond the map's last column, where nothing can be built or walked, so it takes no socket and no road.
- **Friend's mark:** the crown on the gate and, in gold, on the book's cover.
- **Colours:** card `#efe6cf`, stone card `#cbbd9f`, roofs, stripes and cover `#2f5596`, eaves `#24427a`, pages `#e6d8b8` with `#8f744a` between them, painted grass `#7d9440`, wood `#ad845a`, heart `#e8291c`, gold `#d9a441`.
- **Attitude:** a small proud castle that would like you to know that it is in a book.

## Moves

Everything follows the health number, so the look is right after any jump, and it can go back up if a rule ever heals the Heartstone.

- **Opens (start of a run, 2.5 s):** the shut book stands on its spine, falls open, the keep and walls rise, then the turrets one after the other, and the heart pops up last. The player can already build; nothing waits for it.
- **Idle:** the heart beats once a second, two poses larger. Flags sway in the shader.
- **A foe gets in:** the heart shrinks and springs back (5 poses), and the turret nearest to losing its health shakes. At most twice a second, so a crowd does not make it stutter.
- **15, 10 and 5 health:** one turret leans and folds. A torn cream stump stays, with the blue roof lying outward on the page. At 15 the near one by the gate goes, at 10 the far one at the east end, at 5 the far one by the gate; the near one at the east end stands until the end. A Golem takes 6, so two can fall together, 0.2 s apart.
- **5 health or less:** one turret left, and the heart beats twice as fast.
- **0, the run is lost (1.8 s):** in the first 0.3 s the heart turns grey and drops, then the last turret folds, the keep and walls fold flat, and the book claps shut with a big gold crown on the cover that the camera sees. The game over panel comes after it.
- **The run is won:** the flags jump and paper confetti comes out of the turrets.
- **Reduce motion:** no shake and no confetti; the turrets still fold.
- **Folding:** the greybox flattens parts by scaling them. The model needs real hinges only where they show: roof onto drum, drum onto page.

## Sound

No voice.

| Moment | Sound | Cue | How often |
| --- | --- | --- | --- |
| Opens | a heavy cover falls open, a run of stiff card flaps, one warm low wooden note as the heart pops up; 2 s | cover lands, each turret up, heart up | once a run |
| A foe gets in | one dull knock on a thick book, under 0.3 s; three variations | the heart is smallest | at most twice a second |
| A turret folds | card creaks, then a flat slap; 0.5 s | the roof lands on the page | three times a run; the last turret has none, so that the book's clap stands alone |
| 5 health | three soft low thuds, then silence | the heart's beats | once a run |
| Lost | a big book claps shut, then paper dust; 1.5 s | covers meet | once a run |
| Won | a short flutter of flags and confetti under the win music | flags jump | once a run |

- **Silent:** the heartbeat (beside the three thuds above), and the opening when the castle is off screen.
- **Never like:** a shot of the Thimble Mortar (a hollow thump), or a foe's death.

## What the game needs

- `Board` draws one fixed mesh for the Heartstone. A view of its own has to follow `heartstone_health` and the end of the run; it only reads, so the simulation does not change.
- The ground past the map's last column rises in terraces and would bury the book. The terrain has to stay level under it, and the scenery has to keep off it (tried in a copy of the game for the pictures).
- The start camera shows the spawn, not the Heartstone, so the opening is only seen when the camera goes there, or when a short look at the castle is added to the start. Open.
- About 5,000 triangles and at most 8 draws: two book halves, castle, four turrets (one shared mesh, so they can be one draw), heart. There is one Heartkeep on the board, not twenty. The rough version has 2,800 triangles.
- The Knight starts, and stands up again after a fall, on the last cell of the road (column 39), which is in the open, 0.7 cells in front of the gate (checked on maps 1, 2 and 5). The gate opens towards him.
- The box stays as the stand-in when the file is missing.

## Other directions

- **Crown Keep:** a village inside a giant gold paper crown. The boldest outline, and the crown is the kingdom's mark, but the gold wall hides most of the houses, and gold is what level III towers use.
- **Lantern Keep:** a round paper lantern with 20 windows, one goes dark for each health lost. Exact, but the windows are too small to count on a phone, and the roof covers what is alive about it.

## Critique (2026-12-25)

The `character-designer` agent judged this brief and the first block-out: the book is the best of the three directions, change it first. An open book fits the world as spools and thimbles do; what is banned is a table edge or a stand that only displays things.

- **Done:** the keep moved to the east end, because it hid the far turret; a larger heart with no other red near it; the gate wider and its roof lower; heavier lines on the pages; the falling order in writing, and stumps instead of flat stars; no endless heartbeat sound; the grey heart first when the run is lost; the crown on the near cover.
- **For the model:** the ground and the grass come right up to the cover, without a gap.
- **Kept apart:** the Prism Spire came from the same set of boards. The book belongs to the Heartkeep alone; no tower stands on one.
