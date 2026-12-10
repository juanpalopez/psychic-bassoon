# Valley variety baseline, 2026-12-10

The numbers of today's game board (the layout valley, 40 by 24, forked road) before any layout
library work (ticket #568, step 0 of the layout library in `docs/rfcs/2026-12-10-layout-library.md`,
PR #567). Every later layout or piece is judged against this table.

## How it was made

```bash
godot --headless --path godot -s tools/expressive_range.gd -- --n=1000 --from=1 > report.txt
godot --headless --path godot -s tools/measure_road_time.gd -- --n=300 --from=1 --speed=1
godot --headless --path godot -s tools/measure_road_time.gd -- --n=300 --from=1 --speed=0.5
```

`godot/tools/expressive_range.gd` builds `MapGen.game_map(seed)` for each seed and reads public
fields only; `ValleyLayout.generate` is called again for the template sequences and the diagonal
share. Its counting and hashing helpers are tested in `godot/tests/tools/test_expressive_range.gd`.
Retries per map are not reported: the attempt loop in `ValleyLayout.generate` is local and no
public field exposes it.

## Expressive range, seeds 1 to 1000

| Metric | Result |
| --- | --- |
| Distinct main road shapes (hash of the main route's cells) | 728 of 1000 |
| Distinct lower lane shapes | 836 of 1000 |
| Route template sequences | 4 |
| Lane template sequences | 1 (`sweep,bridge,sweep`, all 1000) |
| Road length, main route (cells) | 70 to 79: 101 seeds; 80 to 89: 899 |
| Diagonal share | 20 to 24 percent: 29; 25 to 29: 835; 30 to 34: 136 |
| Longest straight leg (steps) | 12 to 13: 3; 14 to 15: 342; 16 to 17: 601; 18 to 19: 54 |
| Sockets | 24: 43, 25: 157, 26: 261, 27: 300, 28: 170, 29: 59, 30: 8, 31: 2 |

Route template sequences (Outer March to Heartkeep order, as `ValleyLayout.route_segments`):

| Seeds | Sequence |
| --- | --- |
| 377 | `sweep,sweep,bridge,sweep,ridge_wrap,landmark,sweep` |
| 350 | `sweep,sweep,bridge,sweep,ridge_wrap,landmark,landmark` |
| 143 | `s_bend,sweep,bridge,sweep,ridge_wrap,landmark,sweep` |
| 130 | `s_bend,sweep,bridge,sweep,ridge_wrap,landmark,landmark` |

Reading: the shapes differ at cell level (728 hashes) but the structure is almost fixed: four
sequences, the same three middle pieces every time, one lane sequence, road length within 20
cells, diagonal share within 15 points. This is the variety the layout library has to widen.

Generation time (measured with `MapGen.game_map`, which cannot show a fallback): mean 2,139 ms, slowest 30,525 ms. These figures are unreliable: the machine was loaded (other Godot jobs running) and each seed built the layout twice. No budget may use them until a rerun on a quiet machine. The tool now times `MapGen.generate_layout_valley(seed, true)`, which returns null instead of falling back, and counts those seeds in its first line. Rerun with the fixed tool over seeds 1 to 300: the layout valley gave a map for every seed (0 fallbacks); seeds 301 to 1000 were not rerun with it, so the 1,000-seed tables above were measured through `MapGen.game_map` and a fallback there would have been counted as a layout map only if the layout itself also built. Not rerun on a quiet machine either: that rerun's mean was 611 ms and slowest 4,201 ms, which is itself one more unreliable figure. It still builds the layout a second time, because no public call returns both the layout and the map.

## Time under fire per lane, seeds 1 to 300

Run of `godot/tools/measure_road_time.gd` itself (unchanged), Scrap Goblin, ratios to the strip
valley's median centre-line time under fire of 63.9 s (strip valley at foe speed 1). The tool
prints the median and the minimum seed; it has no 5th percentile output, so none is given here.
The corrugatedOrc and cardboardGolem rows are identical in ratio. `--speed=0.5` is the layout
valley's `foe_pace` (0.5); `--speed=1` is the raw geometry.

| Measure | Lane | `--speed=1` median / min | `--speed=0.5` median / min |
| --- | --- | --- | --- |
| Centre line | main road | 0.014 / 0.000 | 0.027 / 0.000 |
| Centre line | lower lane | 0.014 / 0.000 | 0.027 / 0.000 |
| Centre line | shorter lane per seed | 0.014 / 0.000 | 0.027 / 0.000 |
| Band edge (road band 2.0 cells wide, the tool's default) | main road | 0.455 / 0.361 | 0.910 / 0.722 |
| Band edge | lower lane | 0.489 / 0.411 | 0.978 / 0.822 |

Gate (median within 0.90 to 1.10, no seed below 0.75), at `foe_pace` 0.5: band edge, main road
FAIL (median 0.910 passes, minimum 0.722 is below 0.75); band edge, lower lane PASS (0.978 / 0.822);
centre line FAIL on both (0.027).

Two surprises, for whoever reads this next:

- The centre-line ratio is near zero because towers on today's layout valley reach the road's
  centre line almost nowhere (the sockets sit outside the wide road band). The tool's gate was
  written against an earlier road; the band-edge measure is the one that still means something.
- At `foe_pace` 0.5 the main road's minimum seed (0.722) is below the 0.75 floor, so today's board
  does not meet the per-layout gate on its main road at the band edge.

Other numbers from the same run: main road length 77 to 86 cells (median 82), strip valley
path 96 to 184 cells (median 150), layout sockets median 27 (min 24, max 31).
