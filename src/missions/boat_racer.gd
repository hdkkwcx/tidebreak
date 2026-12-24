class_name BoatRacer
extends Node
## A rival at the helm in the boat race: from buoy to buoy, off the rocks, and quicker or slower as the race stands.

const SHALLOW := 1.4

var line: RaceLine
var skill := 1.0
var lane := 0.0  # metres to the right of the line he keeps
var waiting := true
var progress := 0.0
var her_progress := func() -> float: return 0.0
var finished := false

var _boat: Boat
var _heading := Vector3.FORWARD
var _room := 1.0
var _wait := 0.0
var _slow := 0.0
var _back := 0.0


func _ready() -> void:
	_boat = get_parent() as Boat
	_boat.engine_on = true
	_wait = randf() * 0.1


func _physics_process(delta: float) -> void:
	if waiting or _boat.wrecked:
		_boat.throttle = 0.0
		return
	progress = line.find(_boat.global_position, progress)
	finished = finished or progress > line.length - 6.0
	if _back > 0.0:
		_back -= delta
		_boat.throttle = 0.0
		_boat.brake = 1.0
		_boat.steer = -_boat.steer
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.1
		var spot := line.at(minf(progress + 10.0 + maxf(_boat.speed, 0.0) * 1.15, line.length)) if not finished else line.at(line.length).translated_local(Vector3(0, 0, -80))
		_heading = _boat.clear_way(spot * Vector3(lane, 0, 0) - _boat.global_position, SHALLOW)
		_room = _boat.clear_water(_heading, SHALLOW)
	var off := (-_boat.global_basis.z).signed_angle_to(_heading, Vector3.UP)
	var lead: float = progress - her_progress.call()
	var power := skill * lerpf(1.05, 0.80, smoothstep(-60.0, 110.0, lead))
	if absf(off) > 0.7:
		power = minf(power, 0.6)
	power = minf(power, lerpf(0.35, 1.0, _room))
	_boat.throttle = clampf(power, 0.0, 1.0) if not finished else 0.25
	_boat.brake = 0.0
	_boat.steer = clampf(-off * 1.9, -1.0, 1.0)
	_slow = _slow + delta if absf(_boat.speed) < 1.2 and not finished else 0.0
	if _slow > 2.5:
		_slow = 0.0
		_back = 2.0
