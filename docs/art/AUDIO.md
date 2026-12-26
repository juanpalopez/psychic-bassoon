# Audio direction and the game's own sounds

Sound direction for Kingdom of the Fold (GDD section 11): the mix, what the files measure today, the sounds that belong to no unit, the music and the engine work they need. It is read by the `audio-designer` agent (`.claude/agents/audio-designer.md`).

The sounds of units, towers and props are **not** listed here. Their tables are in `docs/art/units/` (a unit's brief, or `sounds.md`), and `.claude/skills/unit-sound/SKILL.md` says how they are designed, sketched, generated and put in the game.

## Direction

Everything sounds like something on a craft table: paper, card, thread, rubber band, wood, thimble, glass rim. Friends are bright and tonal (marimba, glass), foes are dull, torn and wet with ink. Voices are wordless (owner, 2026-12-24). No blade-on-flesh and no blood; a foe falls apart like a model. Each sound must be recognised with the screen covered, on a phone speaker, which plays little below about 300 Hz: every thud needs a crackle or click above it. Sounds heard hundreds of times are short, soft and without a long pitched tail.

## Where sound files live

| Sounds | Where | Credits |
| --- | --- | --- |
| The public set: the owner's greybox effects and the music | `godot/assets/audio/`, committed | a row each in `assets/CREDITS.md` |
| Effects made with ElevenLabs | `sfx/` in the private repository `juanpalopez/kingdom-of-the-fold-audio`; never in this one | its README |
| Generated music, and the ledger of prompts and credits | the same private repository; never in this one | its README |

An effect's name is `sfx_<unit>_<moment>_<variation>.ogg`, or `sfx_<moment>_<variation>.ogg` for a sound of no unit. The variation is a number from 1.

The effects were made on the owner's paid account. ElevenLabs' sound effects terms allow them inside a game but not as separate files, so this public repository cannot hold them; generated music follows the same rule. `scripts/ios-run.sh` (iPhone builds) and the release workflow copy the effects in from the commit of the private repository pinned in `.sounds-version`; any other local run or export has them only after `scripts/add-private-sounds.sh`. So a new sound needs the pin moved, and the public set stays as the fallback (owner, 2026-12-25, `docs/lessons/2026-12-25-private-sounds-in-builds.md`).

## Mix

| Layer | What | Level of the file (mean, `volumedetect`; peak at most -1 dBFS) | Priority |
| --- | --- | --- | --- |
| Alert | Heartstone hit, boss, wave and run results | about -15 dB | never cut off |
| Actions | taps, building, hero, spells | about -18 dB | before Combat |
| Combat | fire, hits, deaths, guards | about -21 dB | throttled, first to drop; deaths win over blows |
| Music | three loops | -16 LUFS in the file, played at -8 dB (`render/audio_player.gd`) | under all of these; duck 4 dB under an Alert |

## What the public files measure

Measured with ffmpeg on 2026-12-24; nobody has listened, so every verdict is provisional until the owner has.

| File | Mean, full band | Mean above 300 Hz | Reading |
| --- | ---: | ---: | --- |
| `stamp_thud_boss_step` | -14.5 dB | -47.1 dB | almost silent on a phone |
| `stamp_ui_confirm` | -16.9 dB | -34.9 dB | very weak on a phone |
| `twang_thimble_mortar` | -15.5 dB | -30.3 dB | weak on a phone |
| `twang_spool_guard` | -16.0 dB | -25.1 dB | loses about 9 dB |
| the other eight | -14.0 to -21.9 dB | within 7 dB of full | carry through |

- `glass_chime_prism` never plays in a game: the Prism Spire is a beam and emits no `TOWER_FIRED`.
- `glass_chime_spell` has a file but no key in `render/sound_map.gd`.

## Sounds that belong to no unit

Proposals; none has been made. `T` is appended to each prompt marked `+ T`: "Dry close-up craft-table foley, no music, no voice, no reverb tail." The three jingles take `J` instead: "A short game jingle in D, played on small acoustic instruments, no vocals, no long reverb tail." D matches the music replacement loops below; the key of today's tracks was not measured, so check by ear.

| Key | Trigger | Length in game (s) | Layer | Today | Prompt |
| --- | --- | ---: | --- | --- | --- |
| `paper_tear_short` | Heartstone hit (`FOE_LEAKED`); mapped | 0.7 | Alert | a plain tear, not a warning | Sharp urgent paper rip followed by one low warning glass knock, clear and alarming, not harsh. + T |
| `cardstock_fold` | `WAVE_LAUNCHED`; mapped | 0.6 | Actions | raise about 3 dB | Stiff cardstock sheet folded twice with a firm crease and a small wooden block knock. + T |
| `wave_cleared` | `WAVE_CLEARED`; silent, map change | 1.4 | Alert | none | Short cheerful marimba three-note rise with a light paper confetti rustle. + J |
| `run_won` | `GAME_WON`; silent, map change | 3.5 | Alert | none | Triumphant little craft fanfare on marimba, pizzicato strings and tin whistle, paper confetti at the end. + J |
| `run_lost` | `GAME_OVER`; silent, map change | 2.5 | Alert | none | Gentle descending marimba and low string pizzicato, a paper structure slowly folding flat, wistful. + J |
| `stamp_ui_confirm` | `TOWER_BUILT` and `TOWER_UPGRADED`; mapped | 0.3 | Actions | very weak on a phone | One crisp office rubber stamp on card over a wooden table, sharp clicky slap. + T |
| `ui_tap` | no event; `pressed` signals in `ui/` | 0.06 | Actions | none | Derived: the start of the `stamp_ui_confirm` take, 6 dB lower. |
| `metal_snap` | `COMMAND_REJECTED`; mapped | 0.3 | Actions | a refusal should not be a metal snap | Two soft dull knocks of a fingertip on hollow cardboard, friendly refusal. + T |
| `paper_tear` | `TOWER_SOLD`; mapped | 0.45 | Actions | keep | Slow single tear of thick craft paper. + T |
| `glass_chime_spell` | tower abilities (`ABILITY_USED`); silent, map change | 1.3 | Actions | keep, wire it up | Bright rising glass rim chime with a sweeping paper swirl, magical and short. + T |
| `valley_ambience` | no event; UI or render change | 10, loop | Combat | none | Quiet paper valley ambience, soft breeze through card leaves, distant stream, seamless loop. + T |

`WAVE_CLEARED` and `GAME_WON` arrive in the same tick on the last wave: play only `run_won`. `test_sound_map.gd` asserts `WAVE_CLEARED` is silent and changes with the mapping.

## Engine work (not present today)

`render/audio_player.gd` has 11 voices (3 for deaths, 8 for the rest, each group taken in turn), a 60 ms gap per key, no per-sound volume, no pitch variation, no priority, no looping effects, no music cross-fade, no ducking, and only a mute. In this order:

1. Per-key volume, random pitch (about 6%) and volume (2 dB).
2. Priority by layer, so combat cannot cut off an Alert.
3. Looping effect voices (Prism hum, later the Shaman's hum and ambience).
4. The map, render and UI triggers marked above and in the unit tables.
5. Music cross-fade and ducking.

## Music

| Track | Length | Integrated, range, true peak | Level at start / end of the loop (2 s mean) |
| --- | ---: | --- | --- |
| `tier1_planning` | 160.1 s | -15.2 LUFS, 10.2 LU, -0.9 dBTP | -23.6 / -29.1 dB |
| `tier2_wave` | 168.7 s | -15.9 LUFS, 6.5 LU, -1.0 dBTP | -31.4 / -16.5 dB |
| `tier3_boss` | 170.0 s | -17.2 LUFS, 7.5 LU, -1.0 dBTP | -23.3 / -16.6 dB |

- **Loop points.** Planning joins quietly. Wave and boss go from a loud ending to a quieter start (15 dB and 7 dB). The script joins the loop continuously, so this is probably how the tracks themselves end and begin, not a bad splice. Their last-to-first sample step (0.137 and 0.103) is larger than 99% of steps inside the track (0.096 and 0.069), which is only a weak hint of a click. Needs a listen.
- **How they are heard.** `set_music` starts the new track from zero with no fade, so every wave opens on the same quiet intro and most of each track is probably rarely reached.
- **Size.** The music is 5.8 of the 5.9 MB of public audio.
- **Verdict.** Replacing them is **not worth the credits yet**. Length and loudness are sound (2 LU apart), and the faults above are fixed for nothing by a cross-fade, resume position and a re-cut with `assets-src/audio/make_music_loops.sh` using a longer `TAIL_CUT`, so the loop ends before the loud close. Replace them if the owner dislikes how they sound, or wants three layers in one key and tempo that cross-fade mid-bar, which these were not made for (key and tempo were not measured).

**Replacement, if wanted.** Three loops of 90 s: D minor, 96 BPM, 4/4, so 36 bars is exactly 90 s. A model may not hold key or tempo, so check each take before buying the next. About 900 credits a minute as read on 2026-12-24: 1,350 a loop, 4,050 for the three. Music has its own licence terms; read them before shipping a track. A generated track goes to the private sound repository, not here.

| Key | Prompt |
| --- | --- |
| `tier1_planning` | Instrumental loop, D minor, 96 BPM, 4/4. Calm handmade fantasy: plucked acoustic strings, marimba, soft paper rustles as percussion. Light and patient, no vocals, no intro, no ending, seamless loop. |
| `tier2_wave` | Instrumental loop, D minor, 96 BPM, 4/4, same theme as a calm planning tune. Cardboard box percussion, pizzicato strings, lively woodwinds. Busy and playful, mid-range left open for effects, no vocals, no intro, no ending, seamless loop. |
| `tier3_boss` | Instrumental loop, D minor, 96 BPM, 4/4, same theme. Heavy cardboard drums, small brass section, low strings, urgent but not frightening, no vocals, no intro, no ending, seamless loop. |
