class_name Sentry
extends Guard
## A guard on his rounds. He notices Ines by degrees: sooner when she is near, upright, quick or loud. Half noticed, he
## stops and comes to look; fully noticed, he raises the alarm and everyone on watch fights as an ordinary Guard.

signal alarmed

enum Watch { ROUNDS, LOOKING, ALARM }

const SIGHT_RANGE := 15.0
const HALF_CONE := deg_to_rad(56)
const NEAR := 1.5  # he feels someone this close whichever way he faces
const JOG_HEARD := 6.5
const SPRINT_HEARD := 12.0
const HEARD_LIMIT := 0.7  # a noise alone makes him look, but never gives her away
const CURIOUS := 0.45  # noticed this much, he stops to look
const CALM := 0.12
const FADE := 0.28  # per second out of sight
const STROLL := 1.35

var rounds: Array[Vector3] = []
var watched: Callable = func(_at: Vector3) -> bool: return true  ## Whether anyone may be challenged at a spot: the street is free to all.
var others: Array[Sentry] = []
var gloom := 1.0  ## How well he makes someone out in this light. Less than 1 in a dark room, and only for who keeps low.
var sight := SIGHT_RANGE  ## How far he makes somebody out who stands in plain view.
var watch := Watch.ROUNDS
var notice := 0.0

var _stop := 0
var _pause := 0.0
var _look_at := Vector3.INF
var _peek := 0.0
var _gain := 0.0
var _turned := 0.0


func _ready() -> void:
	super()
	Events.noise_made.connect(_on_noise)


func _physics_process(delta: float) -> void:
	if watch == Watch.ALARM or mood == Mood.DOWN:
		super(delta)
		return
	_peek -= delta
	if _peek <= 0.0:  # a ray, so not every tick
		_peek = 0.1
		_gain = _noticing()
	notice = clampf(notice + (_gain if _gain > 0.0 else -FADE) * delta, 0.0, 1.0)
	if _gain > 0.0:
		_look_at = suspect.global_position
	_listen(delta)
	if notice >= 1.0:
		raise_alarm()
		return
	if watch == Watch.ROUNDS and notice > CURIOUS:
		watch = Watch.LOOKING
	elif watch == Watch.LOOKING and notice < CALM:
		watch = Watch.ROUNDS
		_look_at = Vector3.INF
	if watch == Watch.LOOKING and _look_at.is_finite():
		var offset := _flat(_look_at - global_position)
		_move(_look_at if offset.length() > 2.2 and notice > 0.6 else Vector3.INF, STROLL, delta)
		_face(offset, delta * 0.5)
	else:
		_walk_rounds(delta)


func _walk_rounds(delta: float) -> void:
	if rounds.is_empty():
		_move(Vector3.INF, 0.0, delta)
		return
	if _pause > 0.0:
		_pause -= delta
		_turned += delta
		_move(Vector3.INF, 0.0, delta)
		rotation.y += sin(_turned * 1.7) * 0.55 * delta  # a look to either side
		return
	var goal := rounds[_stop]
	_move(goal, STROLL, delta)
	if _flat(goal - global_position).length() < 0.8:
		_stop = (_stop + 1) % rounds.size()
		_pause = rng.randf_range(1.6, 3.2)
		_turned = 0.0


## How fast she is being noticed by eye, per second. 0 when he cannot see her.
func _noticing() -> float:
	if not watched.call(suspect.global_position):
		return 0.0
	for fallen in others:
		if is_instance_valid(fallen) and fallen.mood == Mood.DOWN and _sees_spot(fallen.global_position + Vector3.UP * 0.3, 11.0):
			return 4.0  # a man on the floor needs no explaining
	var head := suspect.global_position + Vector3.UP * showing(suspect) * 0.9
	var away := head.distance_to(global_position + Vector3.UP * 1.65)
	if away < NEAR and not _is_quiet():
		return 2.5
	if not _sees_spot(head, sight):
		return 0.0
	var low := showing(suspect) < 1.4
	return rate(away, low, _pace(), sight) * (gloom if low else 1.0)


## Noticed per second at a distance, by posture and speed.
static func rate(away: float, low: bool, pace: float, reach := SIGHT_RANGE) -> float:
	var out := lerpf(2.4, 0.22, clampf(sqrt(away / reach), 0.0, 1.0))
	return out * (0.55 if low else 1.0) * (1.6 if pace > 5.0 else 1.0)


func _sees_spot(at: Vector3, reach: float) -> bool:
	var eyes := global_position + Vector3.UP * 1.65
	var way := at - eyes
	if way.length() > reach or _flat(-global_basis.z).angle_to(_flat(way)) > HALF_CONE:
		return false
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, at, 1)).is_empty()


func _pace() -> float:
	var speed: Variant = suspect.get("velocity")
	return Vector2(speed.x, speed.z).length() if speed is Vector3 else 0.0


func _is_quiet() -> bool:
	return showing(suspect) < 1.4 and _pace() < 2.2


## Quick feet draw his eye.
func _listen(delta: float) -> void:
	var pace := _pace()
	var reach := SPRINT_HEARD if pace > 5.0 else (JOG_HEARD if pace > 2.6 else 0.0)
	if reach > 0.0 and notice < HEARD_LIMIT and watched.call(suspect.global_position) and global_position.distance_to(suspect.global_position) < reach:
		notice = minf(notice + (0.9 + FADE) * delta, HEARD_LIMIT)
		_look_at = suspect.global_position


func _on_noise(at: Vector3, radius: float, source: Node) -> void:
	if watch == Watch.ALARM or mood == Mood.DOWN or source != suspect or global_position.distance_to(at) > radius:
		return
	if radius > 30.0:
		raise_alarm()  # a shot
	else:
		notice = maxf(notice, HEARD_LIMIT)
		_look_at = at


func raise_alarm() -> void:
	if watch == Watch.ALARM or mood == Mood.DOWN:
		return
	watch = Watch.ALARM
	notice = 1.0
	heat.last_seen = suspect.global_position
	alarmed.emit()


## One blow from behind is enough for a man who suspects nothing.
func take_damage(info: DamageInfo) -> void:
	if watch != Watch.ALARM and info.attacker == suspect:
		if info.kind == &"blunt" and notice < CURIOUS + 0.2 and _flat(info.direction).normalized().dot(-global_basis.z) > 0.2:
			info.amount = 500.0
			super(info)
			return
		super(info)
		raise_alarm()
		return
	super(info)


func _on_died(info: DamageInfo) -> void:
	notice = 0.0
	super(info)
