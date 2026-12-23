---
type: lesson
date: 2026-12-23
area: render
links: ['#620']
promote: none
promoted-to:
---
# Convert an instance colour from sRGB in a custom shader before writing ALBEDO

## What happened
The health bars' MultiMesh instance colours drew washed out: a saturated green showed as pale cream.

## Evidence
`godot/render/paper/foe_bar.gdshader` wrote `ALBEDO = COLOR.rgb`; captures before and after on #620.

## What we learnt
An instance colour reaches a custom spatial shader unconverted, so sRGB values are read as linear.

## Rule next time
In a custom shader, convert sRGB instance colours to linear (or use a `source_color` uniform) and check the colour in a windowed capture.
