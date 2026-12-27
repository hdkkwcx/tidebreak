class_name RideFeel
extends RefCounted
## How a drive feels to whoever, or whatever, is carried: 1 is a pleasure, 0 is the end of it. It falls with hard braking, bends
## taken too fast and knocks, and a passenger comes round again while nothing happens.

const SMOOTH := 0.12  # seconds over which the forces are evened out, so that a bump is no bend
const KNOCK_APART := 0.5  # seconds: one collision reports many contacts
const KNOCK_FROM := 1.6  # metres per second of change; below that it is a kerb

var level := 1.0
var tender := 1.0  # how much more it minds than others
var mends := 0.0045  # a second
var brakes := 6.0  # m/s2 that are still pleasant
var bends := 5.6
var worst := &""  # what it minded last: brake, bend, knock or late
var knocks := 0
var forces := Vector2.ZERO  # sideways, and back against the way it drives, in m/s2

var _car: Car
var _before := Vector3.ZERO
var _began := false
var _quiet := 0.0
var _hit := 0.0


func watch(car: Car) -> void:
	leave()
	_car = car
	_began = false
	forces = Vector2.ZERO
	car.impact.connect(_on_impact)


func leave() -> void:
	if is_instance_valid(_car) and _car.impact.is_connected(_on_impact):
		_car.impact.disconnect(_on_impact)
	_car = null


func _on_impact(strength: float, _at: Vector3) -> void:
	_hit = maxf(_hit, strength)


## One tick of the drive. Returns what it minded just now, or nothing.
func step(delta: float) -> StringName:
	if not is_instance_valid(_car):
		return &""
	var now := _car.linear_velocity
	if not _began:
		_began = true
		_before = now
	var push := (now - _before) / delta
	_before = now
	return feel(Vector2(push.dot(_car.global_basis.x), push.dot(_car.global_basis.z)), delta)


## The same with the forces given.
func feel(push: Vector2, delta: float) -> StringName:
	forces = forces.lerp(push.limit_length(14.0), 1.0 - exp(-delta / SMOOTH))
	_quiet -= delta
	var minded := &""
	var before := level
	if _hit > KNOCK_FROM and _quiet <= 0.0:
		_quiet = KNOCK_APART
		knocks += 1
		level -= clampf((_hit - KNOCK_FROM) * 0.035 + 0.04, 0.0, 0.35) * tender
		minded = &"knock"
	_hit = 0.0
	var over := [maxf(forces.y - brakes, 0.0), maxf(absf(forces.x) - bends, 0.0)]
	level -= (over[0] + over[1]) * 0.012 * tender * delta
	if minded == &"" and maxf(over[0], over[1]) > 0.0:
		minded = &"brake" if over[0] > over[1] else &"bend"
	level = clampf(level, 0.0, 1.0)
	if level >= before:
		level = minf(level + mends * delta, 1.0)
	elif minded != &"":
		worst = minded
	return minded


## Someone kept waiting minds that as well.
func wait(share: float) -> void:
	level = maxf(level - share, 0.0)
	worst = &"late"


func in_words() -> String:
	return "At ease" if level > 0.85 else "Content" if level > 0.65 else "Holding on" if level > 0.4 else "Pale" if level > 0.15 else "Wants to get out"
