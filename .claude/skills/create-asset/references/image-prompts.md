# Image prompts (Codex image tool)

Run in a new empty folder with the style picture copied in. One image per run; about one to two minutes each; up to three at once.

```bash
codex exec --skip-git-repo-check -s workspace-write -C "$dir" -i "$dir/style.png" -o "$dir/last.txt" "<prompt>" < /dev/null
```

`< /dev/null` matters: without it the run can wait for input for ever. Wrap it in a time limit. Only the owner's own art or pictures made for this game may be the style picture, never third-party art.

## Sheet

> Use your built-in image generation tool once to make one landscape image, then save it in the current directory as `<id>-sheet.png`. Do nothing else. The attached sheet is the style and layout to match: a papercraft game character sheet on cream paper. New character: **<name>**, <one-line role>. <Body, proportions against the Goblin and the Knight>. <Head and face>. <Clothes and materials>. <Weapon or props>. <Palette with hex values>. Panels: large hero pose at the left; turnaround (front, three-quarter, side, rear); head and expressions (idle, attack, hurt); each held item from the front and the side; parts taken apart; material close-ups; and a small row with three key poses: <attack wind-up>, <attack hit>, <defeated>. Handmade look: thick matt card, visible fibre, folded planes, corrugated edges where the card is cut, bevelled chunky shapes, no plastic, no metal shine. The same design in every panel. Few and short labels.

## Body view

> … make one square image, save it as `<view>.png`. The attached sheet shows the character. Draw only this character, <front | left side | back> view, exact orthographic view at chest height, T-pose with arms straight out to the sides, legs a little apart, **empty open hands or fists, no weapon, no shield, no cape**, whole body in frame with a margin, plain light grey background, flat even light, no ground shadow, no text. Same proportions, colours and details as the sheet.

Give the approved front view as a second picture when you make the left and back views; it keeps them in step.

## Item view

> … only the <item>, front view, straight on, whole item in frame, upright, plain light grey background, flat even light, no hand, no text.

## Problems seen before

- A sheet as the only input for a model: Tripo tries to build the whole page. Crop or make separate views.
- "Left" and "right" get swapped. Look for the asymmetric detail (pouch, patch, torn ear) and check it.
- Paper drifts to plastic or wood: name "matt card, visible fibre, corrugated cut edge" again.
- Textures: Codex makes better flat card tiles than Tripo does.
