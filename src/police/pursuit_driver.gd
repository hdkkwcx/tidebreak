class_name PursuitDriver
extends RouteDriver
## Drives its parent patrol car after the suspect: along the roads while far away, straight at them when close.
## It only knows what the police know, so once the suspect is out of sight it goes to the last sighting and searches.

signal unload(car: Car)  # stopped near a suspect on foot; the game puts the crew on the street

const SIGHT := 85.0
const CLOSE := 38.0
const DISMOUNT := 15.0
const REPLAN := 1.4

## Everyone on duty, so traffic can make way.
static var active: Array[PursuitDriver] = []

var heat: Heat
var suspect: Node3D
var crew := 2
var sees := false
var arrived := false  # crew is out

var _look_wait := 0.0
var _search_at := Vector3.INF
var _done := false
var _siren: AudioStreamPlayer3D


func _ready() -> void:
	_car = get_parent() as Car
	_car.engine_on = true
	_car.beacons = true
	_look_wait = rng.randf() * 0.2
	active.append(self)
	_siren = AudioDirector.play_on(&"siren", _car)


func _exit_tree() -> void:
	active.erase(self)
	if is_instance_valid(_siren):
		AudioDirector.stop_on(_siren)
	if is_instance_valid(_car):
		_car.beacons = false


func _physics_process(delta: float) -> void:
	if _car.driver != null or _car.wrecked:
		_car.engine_on = false
		queue_free()
		return
	if _done:
		if heat.level == 0:
			_hold()
			return
		_done = false
		_car.beacons = true
		active.append(self)
		_siren = AudioDirector.play_on(&"siren", _car)
	_look(delta)
	var at := _car.global_position
	var goal := _goal()
	var apart := at.distance_to(goal)
	var fleeing: Car = _suspect_car() if not SchoolRule.covers(goal) else null  # nobody is rammed at the school
	if arrived and (fleeing == null or not sees) and apart < 70.0:
		_hold()
		return
	arrived = false

	if _back > 0.0:
		_reverse(delta)
		return
	var target := goal
	var limit := TOP_SPEED
	if sees and apart < CLOSE and absf(goal.y - at.y) < 2.5 + apart * 0.12:  # not through the parapet, at someone on another level
		if fleeing:
			# Aim where they will be, a little to one side to turn them rather than run up the bumper.
			var lead := clampf(apart / maxf(_car.speed, 8.0), 0.0, 0.8)
			target = goal + fleeing.linear_velocity * lead
			limit = maxf(fleeing.linear_velocity.length() + 4.0 + apart * 0.25, 7.0)
		else:
			limit = sqrt(2.0 * BRAKING * 0.7 * maxf(apart - DISMOUNT * 0.7, 0.0))
			if apart < DISMOUNT and absf(_car.speed) < 2.0:
				arrived = true
				unload.emit(_car)
				return
	else:
		_plan_wait -= delta
		if _plan_wait <= 0.0:
			_plan_wait = REPLAN
			_plan(goal)
		if apart < 14.0 and not sees:
			_search_at = _somewhere_near(heat.last_seen)
		target = _ahead(5.0 + maxf(_car.speed, 0.0) * 0.55)
		limit = minf(limit, _bend_speed())
	_steer_past(target, limit, delta)
	_check_stuck(delta)


func _look(delta: float) -> void:
	_look_wait -= delta
	if _look_wait > 0.0:
		return
	_look_wait = 0.2
	sees = heat.level > 0 and can_see(suspect.global_position + Vector3.UP * (Constable.showing(suspect) * 0.9 - 1.0), SIGHT)
	if sees:
		_search_at = Vector3.INF
		heat.spotted(suspect.global_position)


## Boxed in for good; someone else had better take the call.
func is_jammed() -> bool:
	return _tries >= 4 and not sees


func can_see(at: Vector3, reach: float) -> bool:
	var eyes := _car.global_position + Vector3.UP * 1.3
	var target := at + Vector3.UP
	if eyes.distance_to(target) > reach:
		return false
	return _car.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, target, 1)).is_empty()


func _suspect_car() -> Car:
	var theirs: Variant = suspect.get("car")
	return theirs as Car if is_instance_valid(theirs) else null


func _ignored() -> Array[RID]:
	var theirs := _suspect_car()
	return [theirs.get_rid()] if theirs else []


func _goal() -> Vector3:
	if sees:
		return suspect.global_position
	return _search_at if _search_at.is_finite() else heat.last_seen


func _somewhere_near(centre: Vector3) -> Vector3:
	var best := centre
	var near := graph.roads_near(centre, maxf(heat.search_radius(), 60.0))
	for attempt in 12 if not near.is_empty() else 0:
		var road := graph.roads[near[rng.randi_range(0, near.size() - 1)]]
		var junction := graph.junctions[road.a if rng.randf() < 0.5 else road.b]
		if junction.distance_to(centre) < maxf(heat.search_radius(), 60.0) and junction.distance_to(_car.global_position) > 25.0:
			return junction
	return best


## The hunt is over: siren and beacons off, park here.
func stand_down() -> void:
	if _done:
		return
	_done = true
	_car.beacons = false
	active.erase(self)
	AudioDirector.stop_on(_siren)
