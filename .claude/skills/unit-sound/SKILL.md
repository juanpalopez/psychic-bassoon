---
name: unit-sound
description: Design and make the sounds of a unit, tower or prop for Kingdom of the Fold - its effects, voice and loops, defined with the brief and the sheet, sketched on the greybox motion, and generated in ElevenLabs only when the clips are settled. Use it in steps 1, 4, 8 and 9 of create-asset, or whenever someone asks for a sound effect, a voice, a unit's audio needs or an ElevenLabs prompt, or says a sound does not fit what is seen.
---

# Give a unit its sound

Read `create-asset` first when you come here directly: its shared rules, its gates and the meaning of `<art>` apply to this step.

The owner's rules (2026-12-24): sound follows the animation, and a unit's sound, voice and audio needs are defined together with its sheet and its movements. The first test sounds were made from prompts alone, before anyone had looked at the clips, and the owner turned them down.

**No motion, no sound.** Every sound belongs to a clip or a game event that exists. The Golem and the Razor Moth have no attack clip, so they have no attack sound. Do not generate a sound for a unit whose motion is not approved.

| Step of `create-asset` | What happens to the sound |
| --- | --- |
| 1 Brief | the "Sound" table: what the unit needs, and what it does not |
| 2 Critique | the `character-designer` agent reads that table too |
| 3 Sheet, Gate A | the owner sees the table beside the sheet |
| 4 Greybox, Gate B | the cue sheet, and rough sounds made in code on the greybox video |
| 7 Clips | the cue sheet is measured again on the real clips |
| 8 Critique in motion | when the fixes are in: generate, assemble, put on the clip video |
| Gate E | the owner hears the finished sounds with the clips |
| 9 Game | files, triggers, tests and a capture with sound |

## Sound table (step 1)

Go through the clips that the unit's type has in `create-asset`, one by one, and through the game events that concern it (built, upgraded, sold, appears, leaks, ability). For each, write a row or leave it out on purpose:

- **Moment:** the clip or event.
- **Sound:** what is heard, in materials that the unit is made of (GDD, section 11: thread, thimbles, card, glass, stamps).
- **Cue:** the point in the clip where it starts or lands, such as "half of the clip" or "shield lands".
- **How often:** from content: shots or blows a second, and how many of this unit are on the board. This decides the length and the loudness.

Then three lines: **Voice** (wordless: grunts, chatter, hums and breaths, never words in any language; its character and when it is heard, or none; owner, 2026-12-24), **Silent** (moments left out, and why), and **Never like** (what it must not be mistaken for, another unit's sound included).

Rules for the table:

- A sound that repeats is shorter than the time between two repeats, with room to spare. The Spool Guard fires 4.5 times a second at level III, and 5.2 near the Knight (Rally Cry), so its shot is at most 0.15 s.
- Crowd foes have no footsteps. Bosses and heroes may.
- A foe's death is its clearest sound, because it tells the player that the target is done.
- A blow and the hit it causes are one sound, not two.
- An unknown is written as open, not guessed.

## Cue sheet (steps 4 and 7)

The motion script already knows the frames. Print them next to the clips: clip, length, and the frame and second of every cue (foot down, wind-up, contact, release, reload, body lands, loose part settles). Save it as `<art>/<id>/greybox/cues.md` in step 4, and measure it again in `<art>/<id>/<version>/cues.md` in step 7. Clips run at 24 frames a second, so one frame is 0.042 s.

## Sketch (step 4)

Make two or three rough directions in code (noise, plucks, filters; no credits), place them on the cues of the greybox video, and render the MP4 with sound. Add one passage at the real rate with several units and the music under it, because a sound that is pleasant once can grate at three a second. The owner picks a direction at Gate B, together with the motion.

When the clips were approved before this skill existed, sketch on those clips instead.

## Generate and assemble (after step 8)

A prop without moving parts skips that step: its sound, if it has one, is made after Gate D and heard at Gate E.

1. One ElevenLabs prompt for each layer, one sound per prompt, in the materials of the table. Describe what is heard, not what is seen. Four takes each.
2. Measure the takes before you download them: length, peak, start of the attack, main frequencies. Throw out takes that are nearly silent or start cut off.
3. Place the best layers on the times of the cue sheet. The hit of the sound falls on the contact frame, so a wind-up sound starts before it.
4. Make three or four variations of every sound that repeats. Start a foe's voice at about half a second, 10 dB under the blow or the fall, and on one in three of them. These numbers come from the Corrugated Orc: the owner found a full-second groan on every death too much, and asked for a softer attack grunt (2026-12-24).
5. Put the result on the clip video and in the busy passage, next to the sketch the owner picked. A tool can measure a sound but not judge it, so say that nobody has listened to it yet.

If a clip changes later, measure its cues again and move the layers. A new generation is needed only when the length or the material changed.

## In the game (step 9)

- `godot/render/sound_map.gd` maps game events to sounds. Use an event when the sim sends one (tower fired, foe killed, guard fell).
- A build with the private sounds plays one of their numbered variations for the moments named in `SoundMap.PRIVATE_*` (`godot/render/private_sounds.gd`), and the public sound otherwise. To wire a new one, add its row there; blows and a shell's landing have no trigger yet.
- Attack and strike clips loop and the sim sends no event per blow, so a blow's sound starts from the clip: the view plays it when the clip passes its cue. The Prism Spire's beam sends no event either; its hum follows the state of the beam. The sim does not change for a sound.
- `audio_player.gd` has 11 voices and plays the same effect at most once in 60 ms. A crowd shares one blow sound. Deaths and their grunts have 3 of the voices to themselves; otherwise it has no priorities: a new sound takes the next voice of its group in turn, whatever plays there. Deaths and warnings must win over blows and shots, so the first PR that adds blow sounds adds that rule.
- The loop of a beam or an aura stops when the state ends, and every sound stops with mute.
- Capture a real wave with sound for the owner.

## Licence

- Use the owner's paid ElevenLabs account. Its terms allow the effects in a game, but forbid offering them as isolated files, and this repo is public. **Never commit a generated sound here**, effect or music. Keep takes in `<art>/<id>/sound/`; the picked files go to `sfx/` of the private repository `juanpalopez/kingdom-of-the-fold-audio`, named `sfx_<unit>_<moment>_<variation>.ogg`, or `sfx_<moment>_<variation>.ogg` for a sound of no unit, with the variation a number from 1. The ledger of prompts and credits goes there too. The iPhone script and the release workflow take the effects from the commit of that repository pinned in `.sounds-version`, so a new sound needs the pin moved, and then `pnpm update:private-sounds` to rebuild the hash list that keeps the sounds out of this repo (owner, 2026-12-25, `docs/lessons/2026-12-25-private-sounds-in-builds.md`).
- For a voice, use a designed or library voice that the account may use. Never clone or imitate a real person.
