## The numbers of the stronghold redesign, from the browser sketch the owner played
## (2026-12-26). Speeds are in cells a second, times in seconds, reaches in cells.
extends RefCounted

const NIGHTS := 10
const FIRST_DAY_SECONDS := 60.0
const DAY_SECONDS := 40.0
const START_BUTTONS := 120
## Starting the night early pays one Button for this many seconds left of the day.
const EARLY_NIGHT_SECONDS := 3.0

## What the castle pays every morning, and the share of its health it gets back.
const CASTLE_PAY := 30
const CASTLE_MENDS := 0.25

## What a built cell adds to a way through it (`FlowField`: a step costs 10), and what it adds for
## the Knight, who walks through walls but round everything else.
const BUILT_PRICE := 30
const SOLID_PRICE := 400
## The player builds anywhere on open ground, but not this near a cave or right beside the castle.
const CAVE_ROOM := 5
const CASTLE_ROOM := 1
## Every house after the first costs this much more, so that Buttons do not run away.
const DEARER_HOUSE := 4
## One upgrade of a wall takes this many pieces that touch, the nearest first.
const WALL_RUN := 8
## The share of its first cost that a removed building gives back.
const PAID_BACK := 0.5

## By type: the side of its square in cells, its cost to build and to upgrade, and its health at
## each level. A house also pays every morning; a wall hurts what strikes it by `thorns`; what
## shoots is in `SHOOTERS`. `flat` ones are walked over: stakes hurt who stands on them by
## `pierces` a second and wear off by as much. A Mess Tent gives the Knight, guards and hurt
## buildings within `cares` cells `mends` health a second.
const BUILDINGS := {
	&"castle":
	{"name": "Castle", "size": 3, "cost": [0, 80, 140], "hp": [800, 1200, 1800], "reach": 2.5},
	&"wall":
	{"name": "Wall", "size": 1, "cost": [2, 4, 7], "hp": [120, 260, 500], "thorns": [2, 4, 8]},
	&"house":
	{
		"name": "House",
		"size": 2,
		"cost": [20, 30, 50],
		"hp": [70, 100, 140],
		"pay": [10, 17, 26],
		"reach": 1.4
	},
	&"spoolGuard":
	{"name": "Spool Guard", "size": 2, "cost": [25, 35, 60], "hp": [120, 180, 260], "reach": 1.4},
	&"thimbleMortar":
	{
		"name": "Thimble Mortar",
		"size": 2,
		"cost": [40, 50, 80],
		"hp": [140, 200, 280],
		"reach": 1.4
	},
	&"prismSpire":
	{"name": "Prism Spire", "size": 2, "cost": [35, 45, 70], "hp": [120, 180, 260], "reach": 1.4},
	&"guardTent":
	{"name": "Guard Tent", "size": 2, "cost": [40, 55, 90], "hp": [160, 240, 360], "reach": 1.4},
	&"stakes":
	{
		"name": "Stakes",
		"size": 1,
		"cost": [3, 5, 8],
		"hp": [60, 130, 260],
		"flat": true,
		"pierces": [8, 14, 24]
	},
	&"messTent":
	{
		"name": "Mess Tent",
		"size": 2,
		"cost": [30, 40, 65],
		"hp": [120, 180, 260],
		"reach": 1.4,
		"cares": [4.0, 4.5, 5.0],
		"mends": [8, 13, 20]
	},
}

const FOES := {
	&"scrapGoblin":
	{
		"hp": 10.0,
		"speed": 2.1,
		"damage": 3.0,
		"interval": 0.8,
		"radius": 0.28,
		"raids": true,
		"sight": 4.5,
		"drops": 1
	},
	&"corrugatedOrc":
	{
		"hp": 130.0,
		"speed": 1.15,
		"damage": 20.0,
		"interval": 1.4,
		"radius": 0.45,
		"raids": false,
		"sight": 0.0,
		"drops": 4
	},
}
## A foe goes after a Knight within its `sight`. One they struck does so for `ANGRY_SECONDS`, from
## as far as `ANGRY_SIGHT`. It looks for them every `LOOK_TICKS` ticks. `drops` is what it pays.
const ANGRY_SECONDS := 5.0
const ANGRY_SIGHT := 7.0
const LOOK_TICKS := 6
## How far to its side a foe comes at the Knight, as a share of the way still left.
const SURROUND := 0.6
## How much stronger foes are each night after the first.
const HP_PER_NIGHT := 0.1
const DAMAGE_PER_NIGHT := 0.05

## How strong each night's raid is, spent on foes by their price. It swells to a horde every few
## nights and then lets the player breathe; the last night is the largest.
const SWARMS: Array[float] = [20.0, 30.0, 54.0, 45.0, 72.0, 120.0, 90.0, 130.0, 180.0, 280.0]
const FOE_PRICE := {&"scrapGoblin": 1.0, &"corrugatedOrc": 5.0}
## Orcs come from this night on; each foe is one with a chance that grows to `ORC_MOST`.
const FIRST_ORC_NIGHT := 2
const ORC_BASE := 0.06
const ORC_PER_NIGHT := 0.025
const ORC_MOST := 0.3
## From these nights on a raid comes from two and from three sides at once.
const TWO_SIDES_FROM := 3
const THREE_SIDES_FROM := 7
## A raid comes in this many groups, over `RAID_SECONDS + night * RAID_SECONDS_PER_NIGHT`.
const GROUPS := 6
const RAID_SECONDS := 14.0
const RAID_SECONDS_PER_NIGHT := 0.8
const GROUP_SPREAD := 1.8

## How far off the middle of a cell a foe walks at most, and how strongly a crowd spreads.
const WALK_SPREAD := 0.35
const CROWD_PUSH := 0.25

## Buildings (but not the castle or stakes), the Knight and guards heal by this share of their
## health a second, once nobody struck them for `HEAL_WAIT` seconds.
const HEAL_WAIT := 5.0
const BUILDINGS_HEAL := 0.02
const UNITS_HEAL := 0.05

## The Knight: the player sends them anywhere, and they strike every foe in reach by themselves.
## Sent after a foe they stop `stand_off` from its edge, look for a new way round cliffs every
## `look_again` seconds, and when it falls go on to the next foe within `next_foe` cells.
## So they do on their own when they stand without an order. A blow holds them for `plants` seconds.
const KNIGHT := {
	"hp": 260.0,
	"damage": 20.0,
	"interval": 0.6,
	"reach": 1.7,
	"speed": 4.4,
	"stand_off": 1.0,
	"next_foe": 5.0,
	"plants": 0.25,
	"look_again": 0.5,
	"back_after": 10.0,
	"whirl_damage": 60.0,
	"whirl_reach": 3.0,
	"whirl_wait": 8.0,
	"hp_per_castle_level": 0.35,
	"damage_per_castle_level": 0.45,
}
## Where the Knight starts and comes back, in cells.
const KNIGHT_HOME := Vector2(34.5, 25.0)
## A foe strikes the Knight or a guard from this far, plus its own radius.
const KNIGHT_GAP := 0.9

## Each of the three guards of a Guard Tent, by its level: they go after foes within `sight` of
## their post, and a fallen one is back after a while.
const GUARD := {
	"hp": [45.0, 80.0, 140.0],
	"damage": [7.0, 12.0, 20.0],
	"interval": 0.7,
	"reach": 0.9,
	"speed": 2.8,
	"sight": 5.0,
	"back_after": 14.0,
}

## What shoots: damage and range by level. `splash` also hurts foes this near the target, `slows`
## holds them back for so many seconds.
const SHOOTERS := {
	&"castle": {"damage": [7, 13, 22], "interval": 0.5, "range": [6.0, 6.5, 7.0], "splash": 0.0},
	&"spoolGuard":
	{"damage": [9, 16, 28], "interval": 0.4, "range": [5.0, 5.5, 6.0], "splash": 0.0},
	&"thimbleMortar":
	{"damage": [24, 42, 70], "interval": 1.8, "range": [6.0, 6.5, 7.0], "splash": 1.6},
	&"prismSpire":
	{"damage": [5, 9, 15], "interval": 0.9, "range": [5.0, 5.5, 6.0], "splash": 1.4, "slows": 1.5},
}
## How fast a slowed foe walks, and how long the stakes hold one that got off them.
const SLOWED := 0.5
const STAKES_HOLD := 0.3
