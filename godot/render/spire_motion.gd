## How the Prism Spire moves (docs/art/units/prism-spire.md, approved by the owner on 2026-12-25):
## asleep it stands still with its crystal sunk and dark; as soon as its beam holds a foe the
## crystal pops up and the button turns, a round in 1.5 seconds; and when there has been no foe
## for a moment it runs down to an angle that shows all its bobbins. It follows a state, not
## shots, so quick kills restart nothing and it keeps its pace at 2x and 3x. Only numbers:
## `TowerView` puts them on the model.
class_name SpireMotion
extends RefCounted

enum Mode { ASLEEP, AWAKE, STOPPING }

## Poses a second: held, not blended, like the rest of the stop-motion.
const FPS := 12.0
## Degrees the button turns in a pose at full speed.
const SPIN := 20.0
## Degrees between two angles at which the four bobbins stand alike.
const HOME_STEP := 90.0
## The share of the full speed in the first poses after waking.
const SPEED_UP: Array[float] = [1.0 / 3.0, 2.0 / 3.0]
## Poses it turns on after its last foe, which also bridges the tick without a lock after a kill.
const HOLD := 10
## The last poses of the run-down, in degrees; before them it turns on at full speed.
const SLOW_DOWN: Array[float] = [18.0, 15.0, 12.0, 9.0, 4.0, 2.0]
## The crystal in the poses after waking: how far it is still sunk (1 is asleep), how far it jumps
## past its place (in cells) and how much it is stretched.
const POP: Array[Vector3] = [
	Vector3(0.5, 0.0, 1.0), Vector3(0.0, 0.18, 1.15), Vector3(0.0, -0.04, 0.97)
]
## The light goes out in this many steps.
const DIM_STEPS := 4.0
## Asleep, once in this many poses, the button turns a notch and back.
const NAP := 48
const NOTCH: Array[float] = [6.0, 12.0, 12.0, 12.0, 12.0, 6.0]

## Degrees the button has turned; it rests at any quarter, where its bobbins stand alike.
var turn := 0.0
## How far the crystal is sunk: 0 at work, 1 asleep.
var sunk := 1.0
## How far the crystal has jumped past its place, in cells, and how much it is stretched.
var jump := 0.0
var stretch := 1.0
## How bright crystal and threads are: 1 at work, 0 asleep.
var light := 0.0
## Counts the poses, for the light that runs up the threads.
var beat := 0
var mode := Mode.ASLEEP

var _time := 0.0
var _pose := 0
var _alone := 0
var _rest := 0.0
var _slow: Array[float] = []


## Moves on by `delta` seconds; `locked` says whether the beam holds a foe now.
func advance(delta: float, locked: bool) -> void:
	if locked:
		_alone = 0
		if mode != Mode.AWAKE:
			# the beam is there at once, so the first pose does not wait for the next step
			_enter(Mode.AWAKE)
			_time = 0.0
			_step()
			return
	_time += delta
	while _time >= 1.0 / FPS:
		_time -= 1.0 / FPS
		_step()


func _enter(next: Mode) -> void:
	mode = next
	_pose = 0


func _step() -> void:
	beat += 1
	match mode:
		Mode.ASLEEP:
			_nap()
		Mode.AWAKE:
			_work()
		Mode.STOPPING:
			_run_down()
	_pose += 1


func _nap() -> void:
	sunk = 1.0
	light = 0.0
	jump = 0.0
	var at := _pose % NAP - (NAP - NOTCH.size())
	turn = _rest + (NOTCH[at] if at >= 0 else 0.0)


func _work() -> void:
	var pop := POP[_pose] if _pose < POP.size() else Vector3(0.0, 0.0, 1.0)
	sunk = pop.x
	jump = pop.y
	stretch = pop.z
	light = 1.0
	turn = fposmod(turn + SPIN * (SPEED_UP[_pose] if _pose < SPEED_UP.size() else 1.0), 360.0)
	_alone += 1
	if _alone > HOLD:
		_slow = slow_down(turn)
		_enter(Mode.STOPPING)
		_pose = -1


func _run_down() -> void:
	turn = fposmod(turn + _slow[_pose], 360.0)
	var share := float(_pose + 1) / float(_slow.size())
	sunk = share * share
	light = 1.0 - floorf(share * DIM_STEPS) / DIM_STEPS
	jump = 0.0
	stretch = 1.0
	if _pose + 1 == _slow.size():
		_rest = fposmod(snappedf(turn, HOME_STEP), 360.0)
		turn = _rest
		_enter(Mode.ASLEEP)
		_pose = -1


## The degrees of each pose of a run-down from `from` that ends at a resting angle: full speed,
## then `SLOW_DOWN`, stretched a little so that the sum fits.
static func slow_down(from: float) -> Array[float]:
	var tail := 0.0
	for degrees in SLOW_DOWN:
		tail += degrees
	var rest := HOME_STEP - fposmod(from, HOME_STEP)
	while rest < tail:
		rest += HOME_STEP
	var poses: Array[float] = []
	while rest - SPIN >= tail:
		poses.append(SPIN)
		rest -= SPIN
	for degrees in SLOW_DOWN:
		poses.append(degrees * rest / tail)
	return poses
