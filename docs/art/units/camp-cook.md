# Camp Cook (hero, not yet in `heroes.gd`)

Type: hero, support. Rations and Morale heals the guards nearby; the ladle hits foes; Boiling Stew Splash throws stew on the road, which damages and slows the foes in it. Tickets #631, #275 and #300. The hero has a design but is not playable yet; numbers come from the roster.

- **Reads as:** a round, wide friend in blue with a giant ladle. As tall as the Knight without the plume, wider, no shield.
- **Paper idea:** an apron folded from a stained recipe page and a tall chef's hat pleated like a cupcake case.
- **From above and behind:** a wide kingdom-blue band round the cream hat, blue shoulders and back, the apron's straps crossed behind, and a pot on the back.
- **Head:** big square friendly face, thick folded moustache, rosy card cheeks, the pleated hat leaning to one side.
- **Body:** barrel shape, kingdom-blue clothes, rolled-up cream sleeves, the cream apron in front, a small satchel with ration parcels, sturdy brown boots.
- **Back:** an open stew pot carried like a backpack, bright orange stew on top.
- **Holds:** a card ladle as long as the Cook's arm with a bowl as big as the head, dark handle and ochre rim, resting on the right shoulder.
- **Colours:** kingdom blue `#2f5cc0`, cream `#f3e3c0`, kraft `#b98a5a`, dark handle `#5a3a22`, ochre `#e0a23c`, stew `#d9662b`.
- **Attitude:** warm, loud, moves like someone who carries pots all day.
- **Idle:** stirs the pot over the shoulder, tastes. **Run:** a bouncy trot, hat and pot swing late.
- **Attack:** a backhand with the ladle. **Ability:** scoops from the pot, a big wind-up, and throws the stew at the road, where it lands as three pools in a row.
- **Fall:** sits down hard and tips onto one side, the hat pops off and rolls. **Rise:** pushes up and puts the hat back on.

## Sound

Form and rules: `.claude/skills/unit-sound/SKILL.md`. Voices are wordless (owner, 2026-12-24).

| Moment | Sound | Cue | How often |
| --- | --- | --- | --- |
| Selected or sent | two taps of the ladle on the pot | on the tap | when the player acts |
| Attack | a dull wooden ladle knock on card | contact frame | every 1.2 s in a fight |
| Boiling Stew Splash | a scoop, a whoosh, and three thick splats with a short sizzle | scoop, release, and each pool landing | every 20 s at most |
| Fall | a heavy padded sit-down, the pot clatters, the hat rolls | sits, tips over, hat lands | rare |
| Rise | card pops up, one proud ladle tap | hat back on | rare |

- **Voice:** warm and loud: a short hearty laugh for the ability, an "oof" in the fall. No words.
- **Silent:** idle stir, run, and Rations and Morale (a constant heal).
- **Never like:** the Kitchen Mess Tent, which has a lantern and rations but no ladle hits.
- **Motion:** greybox moves approved by the owner on 2026-12-25; the hero is not in the game.
