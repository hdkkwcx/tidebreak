class_name Deadweight
extends RefCounted
## The arcade game Deadweight: crates swing past on a crane and have to be set down so that the barge stays level.
## x runs along the barge from -HALF to HALF, heights count from its deck.

const TITLE := "DEADWEIGHT"
const HALF := 46.0
const REACH := 50.0  # how far the crane swings to either side
const TALL := 7.0  # of a crate
const FULL := 16  # crates on a barge
const HIGHEST := 5  # crates on top of each other
const FALL := 0.42
const TO_BEAT := 1800

var crates: Array[Dictionary] = []  # x, half, layer, weight
var weight := 1  # of the crate on the hook
var crane := 0.0
var falling := {}  # x, half, weight, left
var tilt := 0.0  # in shares of what the barge can take; 1 is over
var barges := 0
var strikes := 0
var score := 0
var time := 0.0
var over := false
var patience := 6.0  # seconds until the crane man lets go by himself
var rng := RandomNumberGenerator.new()

var _phase := 0.0


func _init(random_seed := 0) -> void:
	if random_seed:
		rng.seed = random_seed
	else:
		rng.randomize()
	_next()


static func half_of(heavy: int) -> float:
	return [0.0, 4.5, 6.0, 7.5][heavy]


## How far the load leans to one side, in shares of what the barge can take.
func lean() -> float:
	var moment := 0.0
	for crate in crates:
		moment += crate.x * crate.weight
	return moment / (170.0 - 14.0 * minf(barges, 5))


## Returns "", "set", "splash", "full", "drop" or "over".
func step(delta: float, _steer := 0.0, press := false) -> String:
	if over:
		return ""
	time += delta
	_phase += delta * (1.25 + 0.16 * minf(barges, 6))
	crane = sin(_phase) * REACH
	tilt = lerpf(tilt, lean() + 0.05 * sin(time * 1.7), 1.0 - exp(-3.0 * delta))
	if absf(tilt) >= 1.0:
		over = true
		return "over"
	if not falling.is_empty():
		falling.left -= delta
		return _land() if falling.left <= 0.0 else ""
	patience -= delta
	if press or patience <= 0.0:
		falling = {"x": crane, "half": half_of(weight), "weight": weight, "left": FALL}
		return "drop"
	return ""


## The layer a crate would come to lie on.
func layer_at(x: float, half: float) -> int:
	var out := 0
	for crate in crates:
		if absf(crate.x - x) < crate.half + half - 0.8:
			out = maxi(out, crate.layer + 1)
	return out


func _land() -> String:
	var crate := falling
	falling = {}
	var layer := layer_at(crate.x, crate.half)
	_next()
	if absf(crate.x) > HALF or layer >= HIGHEST:
		strikes += 1
		if strikes >= 3:
			over = true
			return "over"
		return "splash"
	crates.append({"x": crate.x, "half": crate.half, "layer": layer, "weight": crate.weight})
	score += 10 * crate.weight + 4 * layer
	if crates.size() >= FULL:
		score += 150 + roundi(250.0 * (1.0 - minf(absf(lean()), 1.0)))
		barges += 1
		crates.clear()
		tilt = 0.0
		return "full"
	return "set"


func _next() -> void:
	weight = [1, 1, 2, 2, 3][rng.randi() % 5]
	patience = maxf(6.0 - 0.5 * barges, 3.0)


static func tickets(points: int) -> int:
	return points / 45
