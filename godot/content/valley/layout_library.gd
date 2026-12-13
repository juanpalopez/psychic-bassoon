## The layouts the valley can be drawn from (#572, `docs/rfcs/2026-12-10-layout-library.md`): every
## layout file by id, and the ids a seed picks from on the game board. A new layout is added to
## `ALL` first and reached by the debug flag (`--layout=<id>`); it joins `ON_BOARD` only in the
## switch, which changes what every seed plays.
extends RefCounted

const VALLEY := preload("res://content/valley/layouts/valley.gd")

## The layout a bad id falls back to when the seed's pick is not wanted (the first on the board).
const ALL := {&"valley": VALLEY.DATA}
## The layouts a seed picks from on the game board, in a fixed order (the pick indexes it).
const ON_BOARD: Array[StringName] = [&"valley"]
