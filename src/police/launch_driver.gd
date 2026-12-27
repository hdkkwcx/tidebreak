class_name LaunchDriver
extends Node
## Steers its parent police launch after the suspect over open water, keeps it off the rocks and lets a gunner fire from the deck.
## Like the patrol cars it only knows what the police know: the last sighting, until someone sees her again.

signal arrested

const SIGHT := 78.0
const TOLD := 190.0  # how far off they make her out while they still know where to look
const CLOSE := 34.0
const SHALLOW := 1.7  # it draws too much for less
const SHOT_RANGE := 40.0
const GRAB := 8.0
const GRAB_TIME := 4.5

static var active: Array[LaunchDriver] = []

var heat: Heat
var suspect: Node3D
var gunner: CharacterModel
var rng := RandomNumberGenerator.new()
var sees := false
var told := false  ## Sent straight to a fresh sighting. Ends once they have come near.
## Share of full power while close behind her, so that she can shake it off.
var pace := 0.70

var _boat: Boat
var _look_wait := 0.0
var _steer_wait := 0.0
var _heading := Vector3.FORWARD
var _search := Vector3.INF
var _slow_for := 0.0
var _chased := 0.0
var _room := 1.0  # clear water on the chosen heading
var _back := 0.0
var _grab := 0.0
var _burst := 0
var _shot_wait := 3.0
var _aimed := 0.0
var _gun := Weapon.make(&"pistol")
var _in_hand: WeaponModel
var _siren: AudioStreamPlayer3D
var _done := false


func _ready() -> void:
	_boat = get_parent() as Boat
	_boat.engine_on = true
	_boat.beacons = true
	_heading = -_boat.global_basis.z
	_look_wait = rng.randf() * 0.2
	_gun.reserve = 9999
	active.append(self)
	_siren = AudioDirector.play_on(&"siren", _boat)


func _exit_tree() -> void:
	active.erase(self)
	if is_instance_valid(_siren):
		AudioDirector.stop_on(_siren)


## The search is over: lamps off, and out to sea.
func stand_down() -> void:
	if _done:
		return
	_done = true
	_boat.beacons = false
	if gunner:
		gunner.aim(false)
	if is_instance_valid(_siren):
		AudioDirector.stop_on(_siren)


func _physics_process(delta: float) -> void:
	if _boat.driver != null or _boat.wrecked:
		_boat.engine_on = false
		_boat.beacons = false
		_boat.throttle = 0.0
		queue_free()
		return
	if _done and heat.level > 0:
		_done = false
		_boat.beacons = true
		_siren = AudioDirector.play_on(&"siren", _boat)
	var at := _boat.global_position
	if _back > 0.0:
		_back -= delta
		_drive(0.0, 1.0, -_boat.steer)
		return
	_watch(delta)
	var goal := _goal()
	var apart := Vector2(goal.x - at.x, goal.z - at.z).length()
	_steer_wait -= delta
	if _steer_wait <= 0.0:
		_steer_wait = 0.1
		_heading = _boat.clear_way(goal - at, SHALLOW, suspect.get("car"))
		_room = _boat.clear_water(_heading, SHALLOW, suspect.get("car"))
	var off := (-_boat.global_basis.z).signed_angle_to(_heading, Vector3.UP)
	var power := 1.0
	if sees and apart < CLOSE:
		var theirs := _their_speed().length()
		# Close in, match her and draw alongside instead of ramming.
		power = pace if theirs > 6.0 else clampf((apart - GRAB * 0.7) / 26.0, 0.0, 0.5)
	elif not sees and apart < 20.0:
		power = 0.35
	if absf(off) > 1.1:
		power = minf(power, 0.55)
	# Rocks and shoals make the helmsman ease off: the place to lose him.
	power = minf(power, lerpf(0.3, 1.0, _room))
	# A long chase wears them down, or going round in circles would never end.
	_chased += delta if sees else 0.0
	power *= lerpf(1.0, 0.62, smoothstep(18.0, 65.0, _chased))
	var brake := 0.0
	if power < 0.05 and _boat.speed > 1.5:
		brake = 0.6
	_drive(power, brake, clampf(-off * 1.7, -1.0, 1.0))
	_slow_for = _slow_for + delta if power > 0.4 and absf(_boat.speed) < 1.2 else 0.0
	if _slow_for > 2.0:
		_slow_for = 0.0
		_back = 2.2
	if not _done:
		_shoot(delta)
		_try_arrest(delta)


func _drive(throttle: float, brake: float, steer: float) -> void:
	_boat.throttle = throttle
	_boat.brake = brake
	_boat.steer = steer


func _their_speed() -> Vector3:
	var car := suspect.get("car") as Car
	return car.linear_velocity if car else suspect.get("velocity") as Vector3


func _watch(delta: float) -> void:
	_look_wait -= delta
	if _look_wait > 0.0:
		return
	_look_wait = 0.2
	var eye := _boat.global_position + Vector3.UP * 2.6
	var to := suspect.global_position + Vector3.UP * 0.9
	var apart := eye.distance_to(to)
	sees = heat.level > 0 and not _done and apart < (TOLD if told else SIGHT)
	if apart < SIGHT * 0.75:
		told = false
	if sees:
		var skip: Array[RID] = [_boat.get_rid()]
		if suspect is CollisionObject3D:
			skip.append((suspect as CollisionObject3D).get_rid())
		var hit := _boat.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, to, 1, skip))
		sees = hit.is_empty()
	if sees:
		heat.spotted(suspect.global_position)
		_search = Vector3.INF


func _goal() -> Vector3:
	var at := _boat.global_position
	if _done:
		var island := Vector3(WorldMap.BAY.x, 0, 300.0) if at.x < 1700.0 else Vector3(SkelmarMap.MIDDLE.x, 0, SkelmarMap.MIDDLE.y) if at.x < 5950.0 else Vector3(SollenMap.MIDDLE.x, 0, clampf(at.z, SollenMap.MIDDLE.y - 1000.0, SollenMap.MIDDLE.y + 1000.0))
		return at + (at - island).normalized() * 200.0
	if sees:
		var apart := at.distance_to(suspect.global_position)
		var goal := suspect.global_position + _their_speed() * clampf(apart / 18.0, 0.0, 2.2)
		if apart < CLOSE:  # beside her, not up her stern
			var ahead := _their_speed()
			if ahead.length() > 4.0:
				var side := ahead.normalized().cross(Vector3.UP)
				goal += side * signf(side.dot(at - suspect.global_position)) * 6.5
		return goal
	if _search == Vector3.INF or Vector2(_search.x - at.x, _search.z - at.z).length() < 18.0:
		var way := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, heat.search_radius() * 0.6)
		_search = heat.last_seen if _search == Vector3.INF else heat.last_seen + Vector3(way.x, 0, way.y)
	return _search


func _shoot(delta: float) -> void:
	_shot_wait -= delta
	_gun.tick(delta)
	if gunner == null:
		return
	var to := suspect.global_position + Vector3.UP * 0.4 - gunner.global_position - Vector3.UP * 1.4
	var ready := heat.level >= 3 and sees and to.length() < SHOT_RANGE
	_aimed = _aimed + delta if ready else 0.0
	if ready:
		if _in_hand == null:
			_in_hand = WeaponModel.give(gunner, &"pistol")
		gunner.global_rotation.y = lerp_angle(gunner.global_rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-7.0 * delta))
	gunner.aim(ready, atan2(to.y, Vector2(to.x, to.z).length()))
	if not ready or _aimed < 0.9 or _shot_wait > 0.0:
		return
	if _burst <= 0:
		_burst = rng.randi_range(2, 3)
	if _gun.loaded == 0:
		_gun.loaded = _gun.magazine
	if not _gun.try_fire():
		return
	_burst -= 1
	_shot_wait = 0.42 if _burst > 0 else rng.randf_range(3.0, 4.8)
	var from := gunner.global_position + Vector3.UP * 1.42 + to.normalized() * 0.6
	var miss := 0.036 + to.length() * 0.0010 + _their_speed().length() * 0.0016  # a deck is no steady place to shoot from
	var aim := to.normalized() + Vector3(rng.randfn(0, miss), rng.randfn(0, miss * 0.7), rng.randfn(0, miss))
	var traces := Ballistics.fire(_gun, _boat.get_world_3d().direct_space_state, from, aim, _boat, rng, 1.0, [_boat.get_rid()])
	gunner.fire()
	Events.noise_made.emit(from, _gun.noise, _boat)
	Events.shot_fired.emit(_in_hand.muzzle() if _in_hand else from, traces, _gun.id)


## Drifting or swimming beside a launch for a few seconds ends in handcuffs.
func _try_arrest(delta: float) -> void:
	var near := sees and _boat.global_position.distance_to(suspect.global_position) < GRAB + 1.5 and suspect.global_position.y < 2.0
	_grab = _grab + delta if near and _their_speed().length() < 1.8 else 0.0
	if _grab > GRAB_TIME:
		_grab = 0.0
		arrested.emit()
