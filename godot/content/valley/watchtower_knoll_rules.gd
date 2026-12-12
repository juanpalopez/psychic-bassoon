## Numbers for the watchtower knoll (#574, `docs/rfcs/2026-12-10-layout-library.md`, section 5):
## one high socket on a small hill beside a long stretch of road. A placeholder name until the
## GDD has an entry; the id is the key a layout lists under `pieces`.
extends RefCounted

const ID := &"watchtowerKnoll"
## The terrace of the socket and of the ring of ground around it (the hill's foot), and how many
## cells wide that ring is. The ring stays walkable, so the hero climbs from the road to the hill.
const SOCKET_LEVEL := 2
const RING_LEVEL := 1
const RING := 1
## The road is long beside the hill: at least this many cells of the centre line lie within this
## many cells of the socket's centre (a straight stretch, not a bend).
const ROAD_CELLS := 8
const ROAD_REACH := 6.0
## The board never holds more sockets than this with the knoll (24 to 31 on the layout valley;
## the six regions place 22 to 30 on their own).
const SOCKET_TOTAL_MAX := 31
## Anchors tried for one map, in the order the piece's stream shuffles them, before the map is
## built without the knoll.
const TRIES := 8
## The kinds of zone that cannot hold a knoll (`ValleyPlan.Id`): the Broken Ridge (1) has a high
## block of its own and its check wants exactly one.
const REFUSED_KITS: Array[int] = [1]
