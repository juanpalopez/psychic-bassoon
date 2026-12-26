## The diorama ground's colours (docs/art/STYLE.md, starting palette), which the terrain
## builders bake into vertex colours. The look-dev values; the shaders in this folder light them.
class_name TerrainPalette
extends RefCounted

## Grass: lit, dry and in shade.
const GRASS := Color("637a33")
const GRASS_DRY := Color("84803f")
const GRASS_SHADE := Color("465c2f")
## The forest floor (darker, cooler grass), dirt beside the road and grey-brown stone.
const FOREST_FLOOR := Color("42542b")
const DIRT := Color("9a7444")
const STONE := Color("9b8b78")
## The soft shadow under a flying foe.
const FLYER_SHADOW := Color("0d0818")
## The cliffs: kraft card, its dark layers, the soil lip and the grass at the top of the lip.
const KRAFT := Color("a0683c")
const KRAFT_DARK := Color("5a3418")
const SOIL := Color("3e2b1c")
const LIP_GRASS := Color("74803a")
## The floor of the gorge under the water.
const GORGE_BED := Color("4a3a2a")
## The road bed (#325): sand and its worn edge, the joints between its flagstones and the
## paper lip's outer face. `RoadBedBuilder` hands them to `road_bed.gdshader`.
const ROAD := Color("d2b08a")
const ROAD_EDGE := Color("b98a5a")
const ROAD_JOINT := Color("b08d67")
## The bridges: mid brown card planks and the shadow between them, the darker side beams and
## legs, the posts, the pale caps and rails, and the rope bindings.
const PLANK := Color("ad845a")
const PLANK_GAP := Color("3e2a1a")
const PLANK_DARK := Color("8c623e")
const PLANK_PALE := Color("d8bd8d")
const POST := Color("9e6e45")
const ROPE := Color("d6ba8a")
const TRESTLE := Color("785234")
## The scenery's props (#326): cone pines and their shade, broadleaf crowns and their shade,
## trunks, shrubs, boulders (three stones), dirt patches fading to dry grass at the edge, and
## grass blades green at the root and dry at the tip.
const PINE := Color("6f9a3a")
const PINE_SHADE := Color("335f33")
const PINE_TIP := Color("a9c046")
const BROADLEAF := Color("6f8a3c")
const BROADLEAF_SHADE := Color("486030")
const TRUNK := Color("6b4a2e")
const SHRUB := Color("5c7a38")
const STONES: Array[Color] = [Color("9b8b78"), Color("a89a86"), Color("8c7b68")]
const DIRT_PATCH := Color("8c7150")
const DIRT_PATCH_EDGE := Color("8f8c4c")
const GRASS_BLADE := Color("647f36")
const GRASS_TIP := Color("a5ad5c")
## The hero's placeholder body and the cyan of its selection ring, target marker and walk line.
const HERO_BODY := Color(0.95, 0.8, 0.25)
const HERO_SHADE := Color(0.13, 0.09, 0.06, 0.55)
const HERO_RING := Color(0.2, 0.9, 0.9, 0.8)
const HERO_TARGET := Color(0.2, 0.9, 0.9, 0.5)
const HERO_PATH := Color(0.2, 0.9, 0.9, 0.9)
## The steam over the Camp Cook's pot.
const STEAM := Color("f6ecd6", 0.55)
