class_name FieldDriver
extends RouteDriver
## Drives a garrison vehicle: round the base while all is quiet, after her while the alarm is on, and never off the island.
## Close to her the men get out; whoever stays aboard an armoured car fires its gun.

const CLOSE := 45.0
const DISMOUNT := 17.0
const PATROL_SPEED := 9.0
const STAND_OFF := 26.0  # an armoured car keeps this far away
const GUN_RANGE := 75.0
const GUN_DAMAGE := 7.0

var garrison: Garrison
var stops: Array[Vector3] = []  ## Its round, when nothing is wrong.
var crew := 2
var armed := false
var sees := false

var _stop := 0
var _look_wait := 0.0
var _gun: Weapon
var _burst := 0
var _shot_wait := 2.5


func _ready() -> void:
	_car = get_parent() as Car
	_car.engine_on = true
	graph = garrison.base.game.graph
	if armed:
		_gun = Weapon.make(&"rifle")
		_gun.damage = GUN_DAMAGE
		_gun.reserve = 99999


## Begins its round with a stop that lies ahead: turning first, it would back off the ground that is loaded, and wait there.
## False if every way soon leads to where no ground is loaded: it would stand there for as long as she stays.
func set_out() -> bool:
	for i in stops.size():
		_stop = i
		_plan(stops[i])
		if stops[i].distance_to(_car.global_position) > 40.0 and (_ahead(12.0) - _car.global_position).dot(-_car.global_basis.z) > 6.0 \
				and [20.0, 40.0, 60.0].all(func(on: float) -> bool: return garrison.base.is_solid.call(_ahead(on))):
			return true
	_stop = 0
	return false


func _physics_process(delta: float) -> void:
	if _car.driver != null or _car.wrecked:
		_car.engine_on = false
		queue_free()
		return
	var alarm := garrison.state == Garrison.State.ALARM
	_look(delta)
	if armed and alarm:
		_shoot(delta)
	if _back > 0.0:
		_reverse(delta)
		return
	var goal := _goal()
	var apart := _car.global_position.distance_to(goal)
	if not alarm and stops.is_empty() or alarm and not garrison.is_on_base(goal):
		_hold()
		return
	top_speed = 24.0 if alarm else PATROL_SPEED
	if not alarm and apart < 14.0:
		_stop = (_stop + 1) % stops.size()
		_plan_wait = 0.0
		return
	var target := goal
	var limit := top_speed
	if alarm and sees and apart < CLOSE:
		var near := STAND_OFF if armed else DISMOUNT * 0.7
		limit = sqrt(2.0 * BRAKING * 0.7 * maxf(apart - near, 0.0))
		if apart < (STAND_OFF + 6.0 if armed else DISMOUNT) and absf(_car.speed) < 2.0:
			_let_out()
			_hold()
			return
	else:
		_plan_wait -= delta
		if _plan_wait <= 0.0:
			_plan_wait = 1.6 if alarm else 6.0
			_plan(goal)
		target = _ahead(5.0 + maxf(_car.speed, 0.0) * 0.55)
		limit = minf(limit, _bend_speed())
	_steer_past(target, limit, delta)
	_check_stuck(delta)


func _goal() -> Vector3:
	if garrison.state == Garrison.State.ALARM:
		return garrison.last_seen
	return stops[_stop] if not stops.is_empty() else _car.global_position


func _ignored() -> Array[RID]:
	var theirs := garrison.base.game.player.car
	return [theirs.get_rid()] if theirs else []


func _look(delta: float) -> void:
	_look_wait -= delta
	if _look_wait > 0.0:
		return
	_look_wait = 0.2
	var player := garrison.base.game.player
	var eyes := _car.global_position + Vector3.UP * (2.4 if armed else 1.6)
	var to := player.global_position + Vector3.UP * (Constable.showing(player) * 0.8)
	var reach := garrison.sight * 1.6
	sees = false
	if garrison.interest(eyes.distance_to(to)) <= 0.0 or eyes.distance_to(to) > reach:
		return
	var skip: Array[RID] = [_car.get_rid()]
	sees = _car.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, to, 1, skip)).is_empty()
	if sees and garrison.state == Garrison.State.CALM and eyes.distance_to(to) < reach * 0.4 and (to - eyes).dot(-_car.global_basis.z) > 0.0:
		garrison.challenge(null)


func _let_out() -> void:
	while crew > 0:
		crew -= 1
		var side := 1.0 if crew % 2 == 0 else -1.0
		var at := _car.global_transform * Vector3(side * (_car.body_size.x * 0.5 + 0.8), 0.3, 0.4)
		garrison.step_out(at)
	if not armed:
		Occupant.remove(_car).queue_free()
		_car.engine_on = false
		queue_free()


## The gun on the roof fires in short bursts, and not well: somebody has to turn it by hand.
func _shoot(delta: float) -> void:
	_shot_wait -= delta
	_gun.tick(delta)
	var player := garrison.base.game.player
	var from := _car.global_transform * Vector3(0, 2.75, -1.1)
	var to := player.global_position + Vector3.UP * (Constable.showing(player) * 0.6) - from
	if not sees or to.length() > GUN_RANGE or player.health.dead or _shot_wait > 0.0:
		return
	if _burst <= 0:
		_burst = rng.randi_range(3, 5)
	if _gun.loaded == 0:
		_gun.loaded = _gun.magazine
	if not _gun.try_fire():
		return
	_burst -= 1
	_shot_wait = 0.16 if _burst > 0 else rng.randf_range(2.2, 3.6)
	var pace := player.car.linear_velocity.length() if player.car else player.velocity.length()
	var miss := 0.022 + to.length() * 0.0007 + pace * 0.0028
	var aim := to.normalized() + Vector3(rng.randfn(0, miss), rng.randfn(0, miss * 0.7), rng.randfn(0, miss))
	var traces := Ballistics.fire(_gun, _car.get_world_3d().direct_space_state, from, aim, _car, rng, 1.0, [_car.get_rid()])
	Events.noise_made.emit(from, _gun.noise, _car)
	Events.shot_fired.emit(from + aim.normalized() * 1.4, traces, _gun.id)
