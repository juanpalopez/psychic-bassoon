---
type: rfc
date: 2026-12-10
status: accepted
links: [#404, #460, #323, #277, #553, #554]
---
# RFC: a layout library for the valley

## Status and decision sought

**Status:** Accepted (owner, 2026-12-10: "we can start with the RFC implementation"; the answers to the open questions are in section 11). The owner decided the frame on 2026-12-10 (`docs/lessons/2026-12-10-layout-library-first.md`): layouts come before the segment library; four layouts to start and a couple more later; a layout picks its regions and their order, and the 3 by 2 grid is not fixed; the spawn may be on any edge; each layout decides how its fork's lanes compare; layouts and their variations may add pieces that enrich the map.

**Was sought:** agreement on the layout file (section 3), the region kits (section 4), the piece interface and the first pieces (section 5), the four layouts (section 6) and the PR plan (section 9). No code changes with this memo.

## 1. Why

The layout valley "still looks pretty much the same with every seed" (owner, 2026-10-25). The cause is measured: the spawn and the Heartstone never move, so the overall road shape is fixed (4 template sequences over 300 seeds; `docs/rfcs/2026-10-23-longer-valley-road.md`, section 5). The research points the same way: Enter the Gungeon gets the variety its players notice from 4 to 8 authored layouts per stage, each "designed around a specific feature", and Age of Empires II keeps one map type in one data script that a fixed pipeline runs (`docs/research/procedural-map-generation.md`, section 11).

## 2. What is fixed in code today

| What | Where | Fixed how |
|---|---|---|
| The six rectangles and their places | `ValleyLayout._draw` (`godot/sim/map/valley/valley_layout.gd:265`) | Two vertical cuts and three horizontal ones, written out as six `Rect2i` |
| Spawn and Heartstone edges | `layout_rules.gd` `SPAWN_ROWS`, `END_ROWS` | West edge, east edge |
| The gates between regions | `_draw`, with `MEADOW_GATE`, `RIDGE_GATE_REACH`, `RIDGE_EXIT_ROWS`, `HEARTKEEP_GATE` | One hand-written rule per pair |
| The river | `TOP_X`, `BOTTOM_X`, `_draw_river` | Top edge to bottom edge |
| The fork | `_draw`: `Region.SUNKEN_MEADOW` and `Region.BLUEWATER_CROSSING` by index | Meadow entry to Crossing exit |
| Which class draws which region | `ValleyLayout.sections()` | A list of six, in order |
| Road options by region | `route_rules.gd` `ALLOWED`, indexed by region id | One or two sequences each |
| The hero's start and reach | `HeroGraph` (`ValleyPlan.Id.SUNKEN_MEADOW`, `results.size() != ValleyPlan.Id.size()`), `HERO_CAPS` | Six results, the Meadow as the start |
| The feeder | `AncientFoldRegion` | Top right corner of the board |
| The road-order index standing for the kind | `LAYOUT.ROLES`, `ValleyLayout.STRAIGHT_GROUPS`, `problems()` and `_fork_problems` ("dry" is `slot.id != Region.BLUEWATER_CROSSING`), `route_composer.gd:59` and `:84` | Written in `Region` indices |
| One river, one crossing, a north bank | `_crossing_rows`, `BluewaterCrossingRegion._span`, `CROSSING_DROP`, `CROSSING_BEND_ROOM`, `ValleyLayout.river`, `Slot.river` | "Turn north", "the row below" |
| The order of random draws | `_draw`: the cuts (left, right, three ys), the spawn row, the Meadow gate, `ridge_x`, the river loop (up to `RIVER_TRIES`), the Crossing row, the Ridge exit, the Heartkeep gate, the end row, then `RouteComposer.compose`, all on one stream, and again on each of `MAX_ATTEMPTS` retries | Gates are drawn both before and after the river, and the river loop reads three of them |
| The measuring tools | `godot/tools/measure_road_time.gd`, `dump_valley_json.gd`, `print_valley.gd`, `probe_road_room.gd`, the balance tools | They call `ValleyLayout.generate` and `sections()` for the one layout |

What is already general: `ValleyPlan.Slot` (a rectangle, an entry, an exit, a role, a spine, a river, a branch), `SegmentFitter` (turns and mirrors a template to any gate pair), `ValleyStitcher` (draws a failing section again and merges), `ValleyChecks`, and one random stream per section and attempt (`ValleyLayout.rng_for`, `Streams.VALLEY_LAYOUT_SECTION`: 2000 plus 100 per zone, so seven or eight zones fit before the next range). The layout library keeps all of these.

## 3. The layout file

A layout is one data file in `godot/content/valley/layouts/` (for example `river_bend.gd`), read by `ValleyLayout`. The pipeline stays in code, as an Age of Empires II script's sections do. **Places, jitters and ranges are whole cells on the 40 by 24 board, not percent** (review of #567): today's variation is drawn in cells (`_jitter` is the base plus `next_int(3) - 1`, a range is `low + next_int(high - low + 1)`), a row cut of 11 of 24 is 45.83 %, and a percent range would change the argument of `next_int` and so every later draw. The board size is fixed (section 11), so percent buys nothing.

| Part | Holds |
|---|---|
| `id`, `feature` | The key and one line naming what the player sees at the overview zoom |
| `board` | Columns and rows (40 by 24 for every layout; owner, 2026-12-10) |
| `cuts` | A tree of cuts that divides the board into zones: each cut is an axis, a place and a jitter in cells, and what lies on each side (a zone or another cut). Nested cuts always tile the board, so no zone overlaps or leaves a hole |
| `zones` | Per zone: its name, its kit (section 4), and the kit's options |
| `road` | The zone names in road order. A zone not in the list is off the road (ground and sockets only) |
| `gates` | Per pair of neighbours on the road: where on their shared border the road may cross (a range of cells along the border) and the inset from its corners |
| `spawn`, `heartstone` | The spawn's edge and range; the Heartstone's zone and place (on an edge or inside the zone) |
| `rivers` | One or more rivers, each with its source and mouth (edge and range), waypoints it must pass (for a bend), wobble and width |
| `fork` | The gate where the lanes split, the gate where they meet, and `lanes`: `equal` or `short_long`; or none |
| `feeder` | The edge and range it starts from and the zone where it joins |
| `pieces` | The pieces this layout may place, each with a zone, a chance and its options (section 5) |
| `labels` | Variations drawn once per map from the layout's stream and read by later steps (for example `bend_north` or `bend_south`) |
| `mirror` | Which flips are allowed: left to right, top to bottom, both. A flip transforms the layout's data before any draw, so a flipped map is generated, not a finished map turned over. Code that assumes a direction (`_inward`, "turn north", the lower lane "below") must take it from the layout first; step 4 audits this, and a layout allows no flip until its flips pass the gates |
| `tuning` | `foe_pace`, `hero_start` (a zone), `hero_caps`, `max_straight`, the socket total. Measured per layout, never copied from another |

Today's `layout_rules.gd` numbers that describe the 3 by 2 shape move into `layouts/valley.gd`; the ones that are rules for every layout (`LANE_GAP`, `LANE_RUN`, `BLOCK_MARGIN`, `MAX_ATTEMPTS`) stay.

**The pipeline, in order:** pick the layout and its flips, cut the zones, place the gates the river depends on, draw the river, place the other gates, place the pieces that reserve ground, compose the road and the fork's lanes, run each zone's kit (ground, sockets), place the feeder, stitch, check.

**The order of random draws is part of a layout** (review of #567). Everything up to the composed road shares one stream, drawn again on each retry, so one draw more or fewer moves every map. Three rules follow:

1. A layout lists its draws in order (`draws`: each cut, gate and river by name). `valley` lists exactly today's order (section 2), which is neither a depth-first walk of its cut tree nor "river, then gates". The code walks the list; it never derives the order from the tree.
2. Pieces, labels and the layout pick draw from their own derived streams and never from the shared one, so a piece that is off or absent changes nothing.
3. A step that cannot keep `valley`'s draws in order stops and reports; it does not re-record goldens.

## 4. Regions become kits

A kit is what a region is today without its fixed place: the ground rules, the socket rules, the road options and its own checks (`ValleySection.generate`, `socket_range`, `reserved`, `extra_problems`). The six region classes become six kits; a layout uses any of them, in any order, and may use a kit twice (two Crossings for a river crossed twice) or not at all.

| Kit | Feature | Needs from the layout |
|---|---|---|
| Outer March | Low, flat ground, forest at the edges | Nothing |
| Sunken Meadow | A large open walkable area, boulder clusters | Nothing; a good `hero_start` |
| Bluewater Crossing | The river and a bridge per lane, bank sockets | The river through its zone, level approaches |
| Broken Ridge | A plateau with one high socket | Room for the plateau ring beside the road |
| Ancient Fold | Ruins, and the feeder's join | The feeder ending in its zone |
| Heartkeep Approach | The rise around the Heartstone | The Heartstone in its zone; last on the road |

**Rules for every layout:** exactly one Heartkeep Approach, last on the road; at least one river and one feeder (owner, 2026-12-10); a Bluewater Crossing in every zone where the road crosses a river; one zone where the feeder joins (the Ancient Fold in round 1; the join can become a piece later, so that any zone can host it). The fork is optional (owner, 2026-12-10): a layout without one has a single road, and the hero crosses the river on the road's bridge, which needs its own check in the hero graph. The board is 40 by 24 for every layout.

**What changes in code:** `ValleyLayout.sections()` is built from the layout's zones; `RouteComposer` and `ALLOWED` are keyed by kit, not by index; `HeroGraph` takes the start zone and the caps from the layout and stops assuming six results; the fork reads its two gates from the layout. The kits' own generation code changes little: they already work on a `Slot`.

## 5. Pieces

A piece is a small authored feature that a layout may place: a footprint in cells, an anchor rule (which zone, and beside the road, on the river, on high ground or free), what it needs, the layers it writes (heights, walkable, region, sockets, reserved cells), and a chance. Pieces are placed before the road when they reserve ground the road must go round, and after it when they attach to the road. This is "place the important piece first and build around it" (research memo, section 4.2).

Each piece is data plus one small class, tested alone (it fits, it never cuts the walkable ground in two, it never covers the road band) and under the triangle caps in `test_diorama.gd`.

**Round 1: terrain only, no change to how the sim plays**

| Piece | What it is | Why |
|---|---|---|
| Watchtower knoll | One high socket on a small hill beside a long stretch of road | A second "best spot" outside the Ridge; one per map |
| Ruined keep | A large ruin (about 5 by 5) with a wall line and a socket inside | Replaces the 2 by 2 rock blocks as the Fold's landmark |
| River island | Ground inside a split of the river, with one socket, reached by the hero | A landmark at the crossings |
| Lake | The river widens off the road | Breaks the river's even width |
| Switchback | The unused `HOOK` and `U_TURN` templates allowed in a zone | A longer road in a small area (#460) |

**Round 2: gameplay, each with its own ticket, tests, a balance sweep and golden changes that the owner approves**

| Piece | What it is | Ticket |
|---|---|---|
| Guarded bridge | Guard posts that hold foes on a bridge | #323 |
| Hazards | Foil rivers, tape strips, PVA puddles | #277 |
| Gatehouse | A pass between cliffs where the road band narrows to one cell | new |
| Ford | The road wades a shallow stretch and foes slow | new |
| Mid-map feeder gate | The second spawn source starts inside the map. It needs the owner to change a rule first: CLAUDE.md and `docs/lessons/2026-10-16-second-spawn-source.md` have the second source join the main road from its own spawn | new |

The new names are placeholders. Each needs a GDD entry and a display name in `godot/content` before it ships.

## 6. The four layouts

Sketches are 40 by 24 boards drawn small: `>` the spawn, `H` the Heartstone, `#` the road, `~` the river, `=` a bridge, `f` the feeder. They show the intended shape; the PR that adds a layout measures it and may move things.

### 6.1 Valley (today's)

```
>###. .####. f
   #. .#  #. \
.###  .#  ####.
.#~~~~~#.    #.
.#=====#.    ##H
.#=====#.
```

- **Feature:** the long road from west to east with the Ridge in the middle.
- **Zones:** all six, in today's order. **Fork:** `equal`. **Pieces:** watchtower knoll (March or Heartkeep), ruined keep (Fold).
- Moving it into a layout file must not change one cell of any map (section 8).

### 6.2 River bend

```
>####.    ~~~~~~~
    #. f  ~     ~
    ####==~  H  ~
    #.    ~  #  ~
    #.    ~~~=~~~
    ##########
```

- **Feature:** the river bends round the Heartstone, and the only ways in are two bridges.
- **Zones:** Outer March, Ancient Fold, Sunken Meadow, two Bluewater Crossings, Heartkeep Approach (no Ridge). **River:** enters and leaves on the east side through waypoints that make the bend.
- **Fork:** `short_long`. The short lane crosses the near arm of the bend; the long lane goes round to the far arm.
- **Pieces:** river island, lake, guarded bridge on the short lane (round 2).

### 6.3 Spiral

```
     >
.#########.
.#       #.   f
.# H###  #.  /
.#    #  #. /
~=~~~~#~~=~~~~
.######  #.
```

- **Feature:** foes enter from the top edge and the road winds inward to a Heartstone near the centre.
- **Zones:** Outer March, Broken Ridge, Bluewater Crossing, Sunken Meadow, Heartkeep Approach in the middle; the Ancient Fold for the feeder. **River:** from the west edge to the east edge.
- **Fork:** `short_long` at the river. **Pieces:** watchtower knoll at the centre, switchback, gatehouse (round 2).
- The longest road of the four in the same area, so the layout most likely to need a faster `foe_pace`. The lane rule (5 cells) limits how tight the spiral can be on 24 rows; the first PR measures whether it fits.

### 6.4 Twin rivers (owner, 2026-12-10)

```
>###. ~~   .####. ~~
   #. ~~ f .#  #. ~~
   ###==####.  ##==##.
   #. ~~        . ~~ #.
   ###==#########==###H
      ~~          ~~
```

- **Feature:** two rivers cut the board into three bands, and the road crosses both.
- **Zones:** Outer March, a Bluewater Crossing on each river, the Sunken Meadow or the Broken Ridge between them, the Ancient Fold for the feeder, Heartkeep Approach.
- **Fork:** to be measured. A fork over one river gives three bridges and a fork over both gives four; the first PR measures which fits the lane rule and the triangle caps (each forked crossing adds about 1,000 road bed triangles, and the cap had to be defended for one fork: RFC 2026-10-23, section 11).
- **Pieces:** river island, ruined keep between the rivers.
- It needs a second river in the layout file (`river` becomes a list), which no other layout needs. It is the heaviest of the four on the Crossing kit and the render budget, so it is built last.

**Shapes:** four layouts with their allowed flips give about 10 to 14 overall shapes (an estimate; some flips will look alike). Layouts are picked with equal weight, and the same layout is not drawn twice in a row for one player (a render-side rule on the next seed offered, not a sim rule).

## 7. Checks and gates for each layout

A layout merges only when it passes these over seeds 1..300 and 3001..3300, with every allowed flip:

- **Stitch:** every seed builds, with no fallback to the strip valley.
- **`ValleyChecks`:** all of today's (road, sockets, bends, high ground, feeder, lanes, hero graph), unchanged.
- **Time under fire:** the median of each lane within 0.90 to 1.10 of the strip valley's 63.9 s at the layout's own `foe_pace`, and no seed below 0.75 (RFC 2026-10-23, section 7). A `short_long` fork is judged on the average of its lanes, with the short lane no lower than 0.75 (owner, 2026-12-10).
- **Sockets:** 24 to 31 in total.
- **Generation time:** the mean no more than a quarter above today's layout, measured in the same run (#553 moves generation off the main thread; this gate stays).
- **Render:** terrain and road beds under 40,000 triangles, scenery under 32,000 (`test_diorama.gd`), on 30 seeds (`docs/lessons/2026-10-25-test-render-on-more-seeds-than-pass.md`).
- **Bot:** the five bot profiles clear the run at a rate close to today's layout (#554 tracks today's tempo problem; a layout must not make it worse). The balance tools play the default board today; step 4 gives them a layout id.
- **Variety:** the expressive-range report (distinct road shapes over 1,000 seeds, and the histograms of the research memo's section 7) rises with each layout added. It is built first and gives today's baseline.

**Not yet shown for today's layout:** the pace lesson gives medians only (0.91 and 0.98 of the strip valley at `foe_pace` 0.5). Whether the worst seed of `valley` is at or above 0.75 is unknown. Step 0's baseline reports the minimum and the 5th percentile per lane; if `valley` fails its own gate, the gate or the layout is fixed before any flip is judged by it.

## 8. Determinism and goldens

- The layout and its flips come from a new derived stream (`deriveRng`), never the map stream. Each zone keeps its own stream (`ValleyPlan.section_rng`), keyed by the zone's place in the layout.
- **Until the switch, nothing a player sees changes.** The default board keeps drawing `valley`, and the PRs that move today's layout into data prove it: the same map, cell for cell, for seeds 1..300 and 3001..3300 (a hash of the grid, routes, curves, sockets and layers), and no golden changes.
- New layouts are reached only by a debug flag (`--layout=river_bend --seed=7`), as `--strip-valley` is today.
- **The switch** (the seed picks among the layouts on the game board) changes what every seed plays. It is one deep-tier PR with a decision record, re-recorded goldens that the owner approves, and the CLAUDE.md changes. The frozen fixtures and the strip valley's goldens are not touched.
- The mapping from a seed to a layout becomes part of the sim's version for the leaderboard: adding a layout later changes what a seed plays, so it bumps `SIM_VERSION` once that exists (#303, Phase 8; it is not in the code today).

## 9. PR plan

Each PR is under 300 production lines, has its tests and leaves `main` releasable. Sonnet implements; the picker and the switch are deep tier.

| Step | Work | Proof |
|---|---|---|
| 0 | Expressive-range report (`godot/tools/`): seeds 1..1000, road-shape count and histograms; time under fire per lane with its minimum and 5th percentile | Baseline numbers committed as a doc |
| 1 | The layout file and `layouts/valley.gd`; `_draw` cuts the zones from the cut tree | Maps identical on the seed sets |
| 2 | Gates, spawn, Heartstone and river read from the layout | Maps identical |
| 3 | Kits unbound from ids, as a stack of three: (a) `ROLES`, `STRAIGHT_GROUPS`, the "dry" tests and `ALLOWED` keyed by kit; (b) `HeroGraph` start and caps from the layout, any number of zones; (c) the fork's gates from the layout, and a layout with no fork | Maps identical after each; a test builds a five-zone toy layout |
| 4 | The picker and `--layout=`, with `MapGen`, `Game.create`, `measure_road_time` and the balance tools taking a layout id; then the flips, after an audit of the code that assumes a direction | Default board unchanged; each flip passes section 7 or is not allowed |
| 5 | Camera opening view, minimap and edge indicators for a spawn on any edge (logic extracted, test first) | Screenshots for each edge |
| 6 | The piece interface and the watchtower knoll, off by default | The piece's own tests; maps identical with it off |
| 7 | River from any edge and through waypoints; two Crossings in one layout; `rivers` as a list in `ValleyLayout` and `Slot` (needed by Twin rivers) | A test layout with a bend |
| 8 to 10 | River bend, Spiral, Twin rivers (with the second river): one PR or a short stack each, behind the flag | Section 7's gates; the report rises |
| 11 | The ruined keep and the river island, one PR each (owner, 2026-12-10); the lake and the switchback later | Their tests and the render caps |
| 12 | The switch: the seed picks the layout on the game board | Goldens re-recorded, owner approval, CLAUDE.md |
| Later | Round 2 pieces (#323, #277 and the new tickets); the owner's segment library; two more layouts | |

Steps 0, 5 and 6 do not depend on the others and can run beside steps 1 to 4. The owner plays each new layout on the iPhone with the flag before step 12.

## 10. Risks

- **The refactor is the largest in this area since the board flip.** Steps 1 to 3 touch `ValleyLayout._draw`, `RouteComposer`, `HeroGraph` and the fork. The cell-for-cell proof is what keeps it safe; a step that cannot keep maps identical stops and comes back.
- **Each layout is its own tuning job:** sockets, hero caps, `foe_pace`, `max_straight`. The fork alone took a run of PRs (#481 to #521). Four layouts is real work; that is why the gates are fixed before the first one.
- **Balance splits four ways.** Waves are tuned on one road today. The time-under-fire gate holds the layouts close to each other, but the bot runs must confirm it.
- **The spiral and the diagonal may not fit** the lane rule on 40 by 24. Each layout's first PR measures the fit before building the rest, as the fork's JOG taught (`docs/lessons/2026-10-24-measure-templates-before-fixing-a-plan.md`).
- **Render:** a river from a side edge, a spawn on the top edge and scenery past the map (`TerrainField.MARGIN`) assume today's shape in places not yet audited. Step 5 and step 7 include that audit.
- **Sameness inside one layout remains** until the segment library and the labels land. Four layouts make four maps, each still close to itself.

## 11. The owner's answers (2026-12-10)

1. **The fourth layout is Twin rivers** (section 6.4), not corner to corner, which stays a candidate for the next round.
2. **Names:** Valley, River bend, Spiral and Twin rivers are working names (ids `valley`, `riverBend`, `spiral`, `twinRivers`); display names and lore come later in the GDD.
3. **The fork is optional.** A layout may have a single road.
4. **Every layout has a river and a feeder.**
5. **A `short_long` fork** is judged on the average of its lanes within 0.90 to 1.10, with the short lane no lower than 0.75.
6. **After the watchtower knoll:** the ruined keep and the river island. Their GDD names are still open.
7. **Layouts have equal weight, and the same layout is not offered twice in a row** (a rule outside the sim, on the next seed offered).
8. **The board is 40 by 24 for every layout.**

Still open: the GDD names of the pieces; how Twin rivers forks (measured in its first PR); and whether "no repeat" applies to the shared daily seed (#314), where every player must get the same map.
