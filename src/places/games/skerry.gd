class_name Skerry
extends RefCounted
## The arcade game Skerry: a ferry finds its way through rocks. Low rocks only show, and only hurt, at low water.
## The field is WIDE by HIGH; y grows downwards, and the ferry stays near the bottom.

const TITLE := "SKERRY"
const WIDE := 100.0
const HIGH := 140.0
const FERRY_Y := 118.0
const FERRY := Vector2(3.2, 5.5)  # half its size
const SPEED := 62.0  # sideways
const ROW := 27.0
const TIDE := 9.0  # seconds from one high water to the next
const LAMP := 25
const TO_BEAT := 1500  # Pim's own

var x := WIDE * 0.5
var hulls := 3
var score := 0
var over := false
var rocks: Array[Dictionary] = []  # at, r, low
var lamps: Array[Vector2] = []
var gaps: Array[Vector2] = []  # the way through each row: x and y of its middle
var time := 0.0
var safe := 0.0  # seconds without harm after a knock
var rng := RandomNumberGenerator.new()

var _far := 0.0
var _until_row := 0.0
var _gap := WIDE * 0.5
var _lamps_taken := 0


func _init(random_seed := 0) -> void:
	if random_seed:
		rng.seed = random_seed
	else:
		rng.randomize()


func pace() -> float:
	return minf(32.0 + time * 0.42, 84.0)


## 1 at high water, -1 at low.
func water() -> float:
	return cos(time * TAU / TIDE)


func low_rocks_show() -> bool:
	return water() < 0.0


## steer runs from -1 to 1. Returns "", "lamp", "knock" or "sunk".
func step(delta: float, steer: float, _press := false) -> String:
	if over:
		return ""
	time += delta
	safe = maxf(safe - delta, 0.0)
	x = clampf(x + clampf(steer, -1.0, 1.0) * SPEED * delta, FERRY.x, WIDE - FERRY.x)
	var down := pace() * delta
	_far += down
	_until_row -= down
	for rock in rocks:
		rock.at.y += down
	for i in lamps.size():
		lamps[i].y += down
	for i in gaps.size():
		gaps[i].y += down
	rocks = rocks.filter(func(rock: Dictionary) -> bool: return rock.at.y < HIGH + 12.0)
	gaps = gaps.filter(func(gap: Vector2) -> bool: return gap.y < FERRY_Y + 12.0)
	if _until_row <= 0.0:
		_until_row += ROW
		_row(-10.0)
	var happened := ""
	for i in range(lamps.size() - 1, -1, -1):
		if absf(lamps[i].x - x) < 6.0 and absf(lamps[i].y - FERRY_Y) < 8.0:
			lamps.remove_at(i)
			_lamps_taken += 1
			happened = "lamp"
		elif lamps[i].y > HIGH + 5.0:
			lamps.remove_at(i)
	if safe <= 0.0:
		for rock in rocks:
			if rock.low and not low_rocks_show():
				continue
			var off := Vector2(maxf(absf(rock.at.x - x) - FERRY.x, 0.0), maxf(absf(rock.at.y - FERRY_Y) - FERRY.y, 0.0))
			if off.length() < rock.r * 0.86:
				hulls -= 1
				safe = 1.8
				happened = "knock"
				if hulls <= 0:
					over = true
					happened = "sunk"
				break
	score = int(_far * 0.5) + _lamps_taken * LAMP
	return happened


## A row of rocks with a way through that can be reached from the last one.
func _row(y: float) -> void:
	var reach := SPEED * 0.58 * ROW / pace()
	_gap = clampf(_gap + rng.randf_range(-reach, reach), 16.0, WIDE - 16.0)
	var half := lerpf(17.0, 11.5, clampf(time / 80.0, 0.0, 1.0))
	gaps.append(Vector2(_gap, y))
	for side: float in [-1.0, 1.0]:
		var at := _gap + side * half
		while at > -4.0 and at < WIDE + 4.0:
			var r := rng.randf_range(3.5, 7.5)
			at += side * r
			if rng.randf() < 0.78:
				rocks.append({"at": Vector2(at, y + rng.randf_range(-4.0, 4.0)), "r": r, "low": rng.randf() < 0.4})
			at += side * (r + rng.randf_range(0.0, 7.0))
	if rng.randf() < 0.55:
		lamps.append(Vector2(clampf(_gap + rng.randf_range(-0.5, 0.5) * half, 6.0, WIDE - 6.0), y))


static func tickets(points: int) -> int:
	return points / 50
