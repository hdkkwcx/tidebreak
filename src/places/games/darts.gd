class_name Darts
extends RefCounted
## Darts as they are thrown at the Pilot's Rest: a board of twelve, three rounds of three, the higher sum wins.
## The board is a circle of radius 1 with y downwards. 12 is at the top.

const VALUES := [12, 5, 9, 3, 10, 1, 11, 4, 8, 2, 7, 6]
const ROUNDS := 3
const TRIPLE := Vector2(0.50, 0.60)
const DOUBLE := Vector2(0.90, 1.0)
const LAMP := 0.065  # the middle, 50
const RING := 0.15  # around it, 25
const BEST_SPOT := Vector2(0.0, -0.55)
const MOST_WINS := 2  # against the same person in a day

## spread: how far their darts stray, one standard deviation.
const RIVALS := {
	&"nell": {"name": "Nell", "about": "Splices wire all day. Good hands, no patience.", "stake": 10, "spread": 0.26},
	&"dow": {"name": "Dow", "about": "Tallies crates. Throws the way he counts.", "stake": 30, "spread": 0.17},
	&"wick": {"name": "Wick", "about": "Was here before the board was.", "stake": 80, "spread": 0.115},
}

var rival: StringName
var mine: Array[int] = []
var theirs: Array[int] = []
var stuck: Array[Vector2] = []  # darts in the board this round
var my_turn := true
var rng := RandomNumberGenerator.new()


static func worth(at: Vector2) -> int:
	var r := at.length()
	if r < LAMP:
		return 50
	if r < RING:
		return 25
	if r > DOUBLE.y:
		return 0
	var sector := posmod(roundi(atan2(at.x, -at.y) / (TAU / 12.0)), 12)
	var value: int = VALUES[sector]
	if r > TRIPLE.x and r < TRIPLE.y:
		return value * 3
	return value * 2 if r > DOUBLE.x else value


## How far her hand wanders. Practice steadies it, a drink does not.
static func sway(games_played: int, tipsy: bool) -> float:
	return lerpf(0.15, 0.085, clampf(games_played / 20.0, 0.0, 1.0)) * (1.7 if tipsy else 1.0)


## Where an unsteady hand is after so many seconds.
static func wander(time: float, size: float) -> Vector2:
	return Vector2(sin(time * 1.9) + 0.45 * sin(time * 4.3 + 1.0), cos(time * 2.3 + 0.7) + 0.45 * sin(time * 3.7)) * size * 0.72


func is_over() -> bool:
	return mine.size() >= ROUNDS * 3 and theirs.size() >= ROUNDS * 3


func throw_mine(at: Vector2) -> int:
	return _throw(mine, at + Vector2(rng.randfn(0.0, 0.018), rng.randfn(0.0, 0.018)))


func throw_theirs() -> int:
	var spread: float = RIVALS[rival].spread
	return _throw(theirs, BEST_SPOT + Vector2(rng.randfn(0.0, spread), rng.randfn(0.0, spread)))


func _throw(to: Array[int], at: Vector2) -> int:
	if stuck.size() >= 3:
		stuck.clear()
	stuck.append(at)
	var points := worth(at)
	to.append(points)
	if to.size() % 3 == 0:
		my_turn = not my_turn
	return points


static func total(of: Array[int]) -> int:
	var out := 0
	for points in of:
		out += points
	return out


## A draw goes to her: it is their board.
func won() -> bool:
	return total(mine) >= total(theirs)
