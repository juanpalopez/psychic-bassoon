# Lessons and decisions

Short records so later runs do not relearn the same thing. Decisions record what the owner chose; lessons record what a task taught.

## Naming
`docs/lessons/YYYY-MM-DD-<kebab-slug>.md`, for example `2026-10-14-canvaslayer-overlay-sizing.md`. One topic per file. Copy `TEMPLATE-decision.md` or `TEMPLATE-lesson.md`.

## Index (newest first; add a row in the same PR as the entry)
| Date | Type | Title | Area | Promote | Promoted to |
| --- | --- | --- | --- | --- | --- |
| 2026-12-27 | decision | Reserve all rights to the code and art while the repo stays public | process | none | CLAUDE.md, LICENSE |
| 2026-12-27 | decision | Select and let go of the hero from a HUD button, and teach the hero in the intro | ui | none | CLAUDE.md |
| 2026-12-26 | lesson | Share built maps in a test script, and refresh the test times when shards drift apart | ci | none | docs/lessons/2026-12-26-refresh-gut-times.md |
| 2026-12-26 | decision | In the open valley, build anywhere in real time and fight swarms | sim | none | docs/lessons/2026-12-26-build-anywhere-in-real-time.md |
| 2026-12-26 | decision | Build the open-valley redesign beside today's game, in `stronghold/` folders | process | none | docs/lessons/2026-12-26-stronghold-beside-the-game.md |
| 2026-12-26 | lesson | Godot stores a new model's painted map lossless | assets | ci-check | godot/tests/render/test_texture_storage.gd |
| 2026-12-26 | decision | Make the Camp Cook's special skill a big stew throw, not feeding towers | sim | none | GDD.md, UNIT_ROSTER.md, docs/art/units/camp-cook.md |
| 2026-12-26 | decision | Stop a foe's wind-up only by a freeze or the hero, and strike nobody while casting | sim | none | UNIT_ROSTER.md |
| 2026-12-26 | lesson | Do not count on a Tripo texture run to add detail to a low-triangle card model | render | none | docs/lessons/2026-12-26-tripo-texture-flat-on-low-poly.md |
| 2026-12-26 | lesson | Fix only the overlaps a player sees, and keep the approved shapes | render | none | docs/lessons/2026-12-26-fix-only-visible-overlaps.md |
| 2026-12-26 | lesson | Give a painted map embedded in a GLB its mipmaps | render | none | docs/lessons/2026-12-26-glb-map-has-no-mipmaps.md |
| 2026-12-25 | decision | Make the Prism Spire a folded obelisk whose coloured threads spin and power the crystal | assets | none | docs/art/units/prism-spire.md |
| 2026-12-25 | lesson | Run the CI game-time command after a change to foe numbers | ci | none | |
| 2026-12-25 | lesson | On the Mobile renderer the draw counter counts objects | render | none | |
| 2026-12-25 | lesson | Import an animated GLB with the animation optimizer off | assets | ci-check | godot/tests/render/test_glb_imports.gd |
| 2026-12-25 | decision | Give the Shaman Ink Smoke, the Moth a heart cut and the Golem Ink Slam, and aim for a 33 minute game | sim | none | GDD.md, UNIT_ROSTER.md |
| 2026-12-25 | decision | Use the chosen moves of the Shaman, Moth, Golem and Camp Cook | assets | none | docs/art/units/ |
| 2026-12-25 | decision | Keep the ElevenLabs sounds in a private repo and copy them into builds | assets | none | CLAUDE.md |
| 2026-12-24 | decision | Give the layout valley fewer sockets, placed where the road is bare | sim | none | |
| 2026-12-24 | lesson | When a model's height or footprint changes, check every effect that aims at a fixed point on it | render | none | |
| 2026-12-24 | lesson | Keep every script a shipped model needs in the art folder, then commit it with the model | harness | none | |
| 2026-12-24 | decision | Define a unit's sound with its sheet and moves, and generate it after the motion | assets | skill | `.claude/skills/unit-sound/`, `.claude/skills/create-asset/`, GDD.md |
| 2026-12-24 | decision | Settle a tower's design, colours, working and motion in Blender before drawing it | assets | skill | `.claude/skills/create-asset/` |
| 2026-12-24 | decision | Animate a unit in boxes before drawing or modelling it | assets | skill | `.claude/skills/create-asset/`, `.claude/skills/unit-animate/` |
| 2026-12-24 | decision | Keep held items aligned and gripped in every clip | assets | skill | `.claude/skills/unit-animate/references/clips.md` |
| 2026-12-24 | decision | Allow the image tools of Codex and Grok | assets | checklist | CLAUDE.md, docs/REVIEW-CHECKLIST.md |
| 2026-12-24 | decision | Review light at low and deep at high effort, on the newest models | harness | none | CLAUDE.md, docs/REVIEW-CHECKLIST.md |
| 2026-12-24 | decision | Play the clips of the foes at 24 poses a second | render | none | docs/art/STYLE.md |
| 2026-12-24 | decision | Model boxy units in Blender as separate pieces and take the surface from Tripo | assets | skill | `.claude/skills/create-asset/`, `.claude/skills/unit-model/` |
| 2026-12-23 | lesson | Convert an instance colour from sRGB in a custom shader before writing ALBEDO | render | none | |
| 2026-12-23 | lesson | Format the changed files, not the whole Godot folder | tooling | none | |
| 2026-12-23 | decision | Give foe groups a captain with one skill, the Orc Warchief first | sim | none | GDD.md, UNIT_ROSTER.md |
| 2026-12-23 | decision | Make the third hero a wizard, the reworked Lantern Scribe | sim | none | GDD.md, UNIT_ROSTER.md |
| 2026-12-23 | decision | The Camp Cook makes towers stronger instead of throwing damaging stew (superseded in part by 2026-12-26-camp-cook-stew-throw) | sim | none | GDD.md, UNIT_ROSTER.md |
| 2026-12-23 | decision | Model hard-edged things in Blender and cover them from one sheet cut from the art | assets | none | docs/lessons/2026-12-23-hard-models-in-blender.md |
| 2026-12-23 | lesson | Make an attack clip shorter than the time between two attacks | render | none | docs/lessons/2026-12-23-shot-clip-shorter-than-its-rate.md |
| 2026-12-23 | decision | Stay on Godot; close the look gap with art, not a new engine | render | none | PLAN.md |
| 2026-12-23 | decision | Light the valley with a low golden sun and cover the ground with painted paper | render | none | docs/art/STYLE.md |
| 2026-12-23 | lesson | Look at the overview zoom and sweep the seeds before calling a ground look done | render | none | |
| 2026-12-23 | decision | Lower and closer camera, and characters drawn 1.3 times their size | render | none | CLAUDE.md, PLAN.md |
| 2026-12-23 | decision | Accept Tripo for models and assets in general, finished in Blender | assets | none | CLAUDE.md, STYLE.md, PLAN.md, docs/REVIEW-CHECKLIST.md |
| 2026-12-10 | decision | Build the layout library before the segment library; spawn on any edge; lanes per layout | sim | none | |
| 2026-10-25 | lesson | Run a render test over 30 seeds before trusting the handful it lists | render | none | |
| 2026-10-25 | lesson | A rule checked per section misses the segment only the stitch makes | sim | none | |
| 2026-10-24 | lesson | Import on one thread, and name a stripped Godot crash from the strings its frames reference | tooling | script | godot/project.godot, scripts/run-gut-parallel.sh, scripts/mutate.py |
| 2026-10-24 | decision | Measure a ground foe's distance to the road band's edge through one combat seam, off until the band is switched on | sim | none | |
| 2026-10-24 | lesson | Fit the real templates to the real gates before fixing a plan, and let the fit decide the shape | sim | none | |
| 2026-10-24 | lesson | A second lane starves every rule that assumed one road | sim | none | |
| 2026-10-24 | decision | Fix #469 with a reach of about 2.7 plus a render-side clip, and hold the other map calls | sim | none | |
| 2026-10-24 | decision | Fork the road over the river, widen it and grow the layout valley to 40 by 24 | sim | none | CLAUDE.md, docs/rfcs/2026-10-23-longer-valley-road.md |
| 2026-10-24 | lesson | Send every GUT run through the parallel runner, whatever the test selection | ci | script | scripts/run-gut-parallel.sh, scripts/run-gut-parallel.test.ts |
| 2026-10-25 | lesson | Reaching the second lane costs the first one blocks until the strip gets one more | sim | none | |
| 2026-10-25 | decision | The layout valley forks into two lanes that foes and the hero both cross | sim | none | CLAUDE.md, docs/rfcs/2026-10-23-longer-valley-road.md |
| 2026-10-25 | decision | Switch the layout valley's road band on at 2.0 cells, not 2.4, for the generation cost | sim | none | |
| 2026-10-25 | decision | Foes walk the layout valley at half their content speed (FOE_PACE 0.5) | sim | none | #460 |
| 2026-10-25 | decision | The default board is the layout valley (40 by 24, pace 0.5); one golden re-record, Knight skills in | sim | none | CLAUDE.md |
| 2026-10-23 | decision | Opus designs and mentors; Haiku and Sonnet implement | harness | none | CLAUDE.md |
| 2026-10-23 | decision | Start every run on the game board with the Knight, moved by a command anywhere walkable | sim | none | CLAUDE.md |
| 2026-10-22 | decision | Prototype hero movement and bridge tactics on a fixed seed of the generated valley | sim | none | docs/rfcs/2026-10-22-strategic-hero-movement-and-bridges.md, GDD |
| 2026-10-22 | lesson | Measure the room a wider road takes before fixing a clearance in a ticket | sim | none | |
| 2026-10-21 | decision | Lay the six sections out as 2D regions and walk a smooth spline road through them | sim | none | CLAUDE.md |
| 2026-10-22 | decision | Build the valley's roads from a library of tested segment templates joined at ports | sim | none | CLAUDE.md |
| 2026-10-21 | decision | Review a stack with one reviewer per PR, in parallel, sharing notes | review | none | CLAUDE.md, docs/REVIEW-CHECKLIST.md, .claude/commands/review-stack.md |
| 2026-10-21 | lesson | Push a new commit after retargeting a PR to main, never just rerun its checks | ci | none | |
| 2026-10-20 | decision | Generate the valley from six fixed sections, each with its own recipe and random stream | sim | none | CLAUDE.md (in #389) |
| 2026-10-20 | decision | Build from a bar along the bottom row, not from a menu floating by the socket | ui | none | CLAUDE.md |
| 2026-10-19 | decision | Rename the game Kingdom of the Fold and dress it in the new design system | docs | none | CLAUDE.md |
| 2026-10-19 | lesson | Push release tags from the owner's clone, not from a cloud session | harness | checklist | docs/REVIEW-CHECKLIST.md, CLAUDE.md |
| 2026-10-19 | lesson | Build the iPhone app outside any iCloud-synced folder | tooling | script | scripts/ios-run.sh |
| 2026-10-18 | decision | Budget the frame at 200k triangles, with 40k for the terrain and 32k for the scenery | render | none | CLAUDE.md, PLAN.md |
| 2026-10-18 | lesson | Stop only the job you started, never every process that matches a pattern | harness | none | |
| 2026-10-18 | decision | Keep each PR to at most 300 changed lines of production code | ci | ci-check | scripts/check-pr-size.mjs, .github/workflows/pr-checks.yml |
| 2026-10-18 | lesson | Place a map feature through a chosen anchor with a search, not by rejection sampling | sim | none | |
| 2026-10-18 | lesson | Check native exports on Linux: every desktop preset and the iOS Xcode project export there | ci | ci-check | .github/workflows/ci.yml, scripts/check-desktop-export.sh |
| 2026-10-18 | lesson | Never read MultiMesh instance transforms back in a headless test | render | checklist | docs/REVIEW-CHECKLIST.md |
| 2026-10-18 | lesson | Give a mechanic test the board it was written on | sim | checklist | docs/REVIEW-CHECKLIST.md |
| 2026-10-18 | decision | Cap the scripted bot at 15 towers and move the CI game and the win test to valley seeds | balance | none | |
| 2026-10-18 | lesson | Measure screen sizes in tests with a SubViewport, never from the headless window | harness | none | |
| 2026-10-18 | decision | Adopt the Hand-Folded Fantasy look and drop the desk-top framing | render | none | |
| 2026-10-18 | decision | Ship natively on iOS and desktop and drop the web build | infra | none | |
| 2026-10-18 | decision | Play on a 32x20 valley with curved routes, guarded bridges and a movable hero | sim | none | |
| 2026-10-18 | decision | Build the towers, the guard and the Camp Cook as stop-motion papercraft models | render | none | |
| 2026-10-17 | decision | Draw the road as masking tape and dress the board in the papercraft look (superseded by 2026-10-18-hand-folded-fantasy) | render | none | |
| 2026-10-16 | decision | Skip graphify for now | tooling | none | |
| 2026-10-16 | lesson | Keep reusable tools in the repo, not in the shared scratchpad | harness | script | scripts/balance_wins.py, scripts/run-gut.sh |
| 2026-10-16 | lesson | Run the whole GUT suite before every push | ci | script | scripts/run-gut.sh |
| 2026-10-15 | decision | Allow SIL OFL 1.1 fonts in godot/assets, for fonts only | assets | none | CLAUDE.md |
| 2026-10-15 | decision | Offer Auto start: the next wave starts by itself after a cleared wave | ui | none | GDD |
| 2026-10-16 | decision | Add a second spawn source that merges into the main road after wave 10 | sim | none |  |
| 2026-10-16 | decision | Build tier 4 as content data plus two commands, one tower pair per PR | sim | none |  |
| 2026-10-16 | decision | Record lessons and decisions at the end of relevant tasks | harness | none | CLAUDE.md |
| 2026-10-16 | lesson | Derive the pan limit from the ground footprint, not from a share of the board | render | none |  |
| 2026-10-16 | lesson | Keep tests on content constants, not copies of balance numbers | balance | checklist |  |
| 2026-10-15 | lesson | Run long Godot jobs in the background and read their log file | harness | skill |  |
| 2026-10-15 | lesson | Merge one PR at a time when each should deploy | ci | command |  |
| 2026-10-14 | lesson | Size a Control under a CanvasLayer from the viewport, not anchors | ui | checklist |  |
| 2026-10-14 | lesson | Keep commit subjects at most 72 characters and use an allowed scope | ci | ci-check |  |

## Write one when
- A CI check, a tool or the harness surprised you (red CI on a passing local run, a hang, a platform quirk).
- A review finding repeats something an earlier review already flagged.
- The owner took a decision that is not yet in CLAUDE.md, the GDD or PLAN.md.
- A number was chosen from a balance sweep. Keep the table in BALANCE.md and record the choice and its reason here.
- A workaround cost more than 15 minutes, or a wrong assumption about Godot or GDScript cost a rework.

## Do not write one when
- The fact is already in CLAUDE.md, REVIEW-CHECKLIST.md, BALANCE.md or a code comment. Link to it instead.
- It is a plain bug fix whose regression test already explains it.
- It is a preference with no evidence, or a one-off that cannot happen again.

## Rules
- The final message of every task lists the entries it wrote (path and one line each), or says "Lessons: none".
- Refer to an entry from the PR body and never edit an accepted decision. Supersede it with a new one; the only edit allowed to the old entry is setting its `status` to `superseded-by: <file>`.
- An entry with `promote` set to anything other than `none` stays open until `promoted-to` is filled in.

## Promoting a lesson
Promote a lesson when it has happened twice, or when one failure was costly. Pick the cheapest form that a machine enforces:
1. **ci-check / script**: if a tool can detect it, write `scripts/check-<name>.mjs` with a Vitest test next to it (as `check-sim-purity` and `check-render-boundary` already do) and wire it into `ci`. Then remove the matching line from REVIEW-CHECKLIST.md so reviewers stop paying for it.
2. **checklist**: if it needs judgement, add one line to `docs/REVIEW-CHECKLIST.md`. If it is a working rule, add it to CLAUDE.md too, and keep the two files in step.
3. **command / skill / agent / hook**: if it is a repeated multi-step procedure, write `.claude/commands/<name>.md` (one prompt) or `.claude/skills/<name>/SKILL.md` (steps plus scripts); a role that keeps coming back becomes an agent in `.claude/agents/`; something that must happen on every tool call or session start becomes a hook.
4. **mode**: a named way of working for a kind of task (for example a balance mode: which agents run the sweeps, which files may change, which checks must pass, what to write at the end), kept as a skill or a command that sets those rules for the session.
5. **mcp / plugin**: an MCP server when the task needs a tool that talks to an outside system (the board, a build farm, a device), and a plugin only when several skills, hooks, agents and servers ship together.
6. Fill in `promoted-to`, update the index row, and use the commit type `ci`, `docs` or `chore`, referencing the lesson file.
| 2026-10-25 | lesson | Test a HUD control inside its real node tree, not only its pure functions | ui | checklist | docs/REVIEW-CHECKLIST.md |
| 2026-12-13 | lesson | Do not read the first and last river cell as the river's ends | render | none | docs/lessons/2026-12-13-river-cells-not-in-flow-order.md |
