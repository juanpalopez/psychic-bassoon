## The plain colours of the stronghold greybox, one place to change them until it gets paper.
class_name GreyboxPalette
extends RefCounted

## Open ground by area, in the order of the valley map's `AREAS`.
const AREAS: Array[Color] = [
	Color("8fae4e"), Color("84803f"), Color("9b8b78"), Color("7d9a4b"), Color("6f9a6a")
]
const CLIFF := Color("42542b")
const CLIFF_SIDE := Color("5a3418")
const RIVER := Color("3f78a8")
const BRIDGE := Color("ad845a")
const CHOSEN := Color("ffd45c")
const WALL := Color("d8c7a3")
const HOUSE := Color("ead9b0")
const ROOF := Color("b5533c")
const CASTLE := Color("ded7c5")
const CASTLE_ROOF := Color("2f5da0")
## The ring under the foe the Knight goes after.
const TARGET := Color("ff5c4d")
## The ground a new building would take: free, and not.
const FITS := Color(0.35, 0.9, 0.45, 0.55)
const BLOCKED := Color(1.0, 0.3, 0.25, 0.55)
const STAKES := Color("8a5a34")
