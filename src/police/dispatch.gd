class_name Dispatch
extends Node3D
## Sends the constabulary after Ines: officers on foot, patrol cars with crews, and road blocks at the higher heat levels.
## Out on the water they send launches instead.

const ON_FOOT: Array[int] = [0, 1, 2, 3, 4, 5]
const CARS: Array[int] = [0, 1, 2, 3, 4, 5]
const LAUNCHES: Array[int] = [0, 1, 1, 2, 3, 3]
const MOST_OFFICERS := 12
const FOOT_RING := Vector2(38.0, 85.0)
const CAR_RING := Vector2(85.0, 210.0)
const BLOCK_RANGE := Vector2(110.0, 190.0)
const BLOCK_WAIT := 28.0
const LAUNCH_RING := Vector2(130.0, 215.0)
const LAUNCH_INTERVAL := 12.0
const LAUNCH_RELIEF := 55.0  # before another takes the place of one she has lost
const LOST := 330.0
const LOW := 25.0  # metres up, below which officers on foot are still of use against a helicopter
const HIGH := 160.0  # and patrol cars
const INTERVAL := 0.4
const CAR_INTERVAL := 3.0

signal arrested

var graph: RoadGraph
var footpaths: Array[PackedVector3Array] = []
var heat: Heat
var player: Node3D
var in_view := func(_at: Vector3) -> bool: return false
var make_uniform := func() -> CharacterModel: return null
## The city says whether the ground at a place is solid yet.
var is_ready := func(_at: Vector3) -> bool: return true

var constables: Array[Constable] = []
var cars: Array[Car] = []
var launches: Array[Car] = []

var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _car_wait := 0.0
var _block_wait := 8.0
var _launch_wait := 0.0
var _launches_sent := 0
var _paths_near: Array[PackedVector3Array] = []
var _paths_from := Vector3.INF
var _paths_known := 0


func _physics_process(delta: float) -> void:
	_wait -= delta
	_car_wait -= delta
	_launch_wait -= delta
	if heat.level >= 4:
		_block_wait -= delta
	if _wait > 0.0:
		return
	_wait = INTERVAL
	_recycle()
	if heat.level == 0:
		_launches_sent = 0
		_launch_wait = 0.0
		return
	if at_sea():
		if _launch_wait <= 0.0 and launches.size() < LAUNCHES[heat.level] and _send_launch():
			_launches_sent += 1
			_launch_wait = LAUNCH_INTERVAL if _launches_sent < LAUNCHES[heat.level] else LAUNCH_RELIEF
		return
	var craft := player.get("car") as Aircraft
	if craft and craft.over_water and craft.clearance > LOW:
		return  # neither cars nor launches catch up with her out there
	var up := craft.clearance if craft else 0.0
	if up < LOW and on_duty() < ON_FOOT[heat.level] + _crews_out() * 2 and on_duty() < MOST_OFFICERS:
		_send_on_foot()
	if up > HIGH:
		return
	if _car_wait <= 0.0 and patrols() < CARS[heat.level] and _send_car():
		_car_wait = CAR_INTERVAL
	if up < LOW and heat.level >= 4 and _block_wait <= 0.0 and _block_road():
		_block_wait = BLOCK_WAIT


## Whether she is out on the water, where nobody on land can follow.
func at_sea() -> bool:
	return player.get("car") is Boat or player.get("on_deck") != null or player.get("swimming") == true and Sea.depth(player.global_position.x, player.global_position.z) > 3.0


## Officers still on their feet.
func on_duty() -> int:
	return constables.filter(func(c: Constable) -> bool: return c.mood != Constable.Mood.DOWN).size()


## Patrol cars still being driven by the police.
func patrols() -> int:
	return cars.filter(func(c: Car) -> bool: return driver_of(c) != null).size()


static func driver_of(car: Car) -> PursuitDriver:
	for child in car.get_children():
		if child is PursuitDriver and not child.is_queued_for_deletion():
			return child
	return null


## Everyone goes home, after an arrest or a night in hospital.
func stand_down() -> void:
	for constable in constables:
		if is_instance_valid(constable):
			constable.queue_free()
	constables.clear()
	for car in cars:
		if is_instance_valid(car) and car.driver == null:
			car.queue_free()
	cars.clear()
	for launch in launches:
		if is_instance_valid(launch) and launch.driver == null:
			launch.queue_free()
	launches.clear()


## A race takes the streets: patrol cars left over from a chase go if they are in the way, and with each those who got out of it.
## Never while the police want her.
func make_way_for_race(meets: Callable) -> void:
	if heat.level > 0:
		return
	for car: Variant in cars.duplicate():  # one may have been deleted a moment before, which a loop with a type does not survive
		if not is_instance_valid(car) or not meets.call(car):
			continue
		cars.erase(car)
		car.queue_free()
		for constable: Variant in constables.duplicate():
			if is_instance_valid(constable) and constable.came_in == car and constable.mood != Constable.Mood.DOWN:  # an ambulance sees to those
				constables.erase(constable)
				constable.queue_free()


func _crews_out() -> int:
	var count := 0
	for car in cars:
		var driver := driver_of(car)
		count += int(driver != null and driver.arrived)
	return count


func _recycle() -> void:
	var here := Aircraft.below(player)
	for i in range(constables.size() - 1, -1, -1):
		var constable := constables[i]
		var gone := not is_instance_valid(constable)
		if gone or constable.global_position.distance_to(here) > FOOT_RING.y * 1.6 or (heat.level == 0 and not in_view.call(constable.global_position)):
			if not gone:
				constable.queue_free()
			constables.remove_at(i)
	for i in range(cars.size() - 1, -1, -1):
		if not is_instance_valid(cars[i]):
			cars.remove_at(i)
			continue
		var car := cars[i]
		if car.driver != null:
			cars.remove_at(i)  # taken; it belongs to the player now
			continue
		var apart := car.global_position.distance_to(here)
		var driver := driver_of(car)
		if heat.level == 0 and driver:
			driver.stand_down()
		if (apart > LOST or (heat.level == 0 and apart > 45.0) or (driver == null and apart > 90.0) or (driver and driver.is_jammed())) and not in_view.call(car.global_position):
			car.queue_free()
			cars.remove_at(i)


	_recycle_launches(here)


func _recycle_launches(here: Vector3) -> void:
	for i in range(launches.size() - 1, -1, -1):
		var launch := launches[i]
		if not is_instance_valid(launch):
			launches.remove_at(i)
			continue
		if launch.driver != null:
			launches.remove_at(i)  # taken; it belongs to the player now
			continue
		var helm := helm_of(launch)
		if heat.level == 0 and helm:
			helm.stand_down()
		var apart := launch.global_position.distance_to(here)
		if launch.wrecked and apart < 90.0 and launch.flooded < 9.0:
			continue
		if apart > LOST or (heat.level == 0 and apart > 60.0 and not in_view.call(launch.global_position)) or launch.wrecked or apart > 230.0 and not in_view.call(launch.global_position):
			launch.queue_free()
			launches.remove_at(i)


static func helm_of(launch: Car) -> LaunchDriver:
	for child in launch.get_children():
		if child is LaunchDriver and not child.is_queued_for_deletion():
			return child
	return null


## A launch with a helmsman and a gunner comes from open water, out of sight if there is such a place.
func _send_launch() -> bool:
	for attempt in 40:
		var way := Vector2.from_angle(_rng.randf() * TAU)
		var out := _rng.randf_range(LAUNCH_RING.x, LAUNCH_RING.y)
		var spot := player.global_position + Vector3(way.x, 0, way.y) * out
		spot.y = 0.0
		if attempt < 28 and in_view.call(spot) or Sea.depth(spot.x, spot.z) < 4.0 or not _is_clear(spot, 25.0) or not _is_open_water(spot):
			continue
		var launch := Boat.create(&"warden") as Boat
		var ahead := (heat.last_seen - spot) * Vector3(1, 0, 1)
		launch.transform = Transform3D(Basis.looking_at(ahead.normalized(), Vector3.UP), spot + Vector3.DOWN * launch.spec.draft)
		add_child(launch)
		launch.linear_velocity = ahead.normalized() * 10.0
		launches.append(launch)
		_seat_officer(launch)
		var helm := LaunchDriver.new()
		helm.heat = heat
		helm.suspect = player
		helm.rng.seed = _rng.randi()
		helm.told = heat.unseen_for < 6.0
		helm.arrested.connect(arrested.emit)
		helm.gunner = make_uniform.call()
		if helm.gunner:
			launch.add_child(helm.gunner)
			helm.gunner.position = Vector3(0.62, 0.78, 1.55)
			helm.gunner.move(0.0)
		launch.add_child(helm)
		return true
	return false


## Nothing solid, a skerry or the ferry, where a launch is to appear.
func _is_open_water(at: Vector3) -> bool:
	var room := SphereShape3D.new()
	room.radius = 9.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = room
	query.transform.origin = at + Vector3.UP * 2.0
	query.collision_mask = 0b101
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _send_on_foot() -> void:
	if _paths_from.distance_to(Aircraft.below(player)) > 30.0 or _paths_known != footpaths.size():
		_find_paths()
	if _paths_near.is_empty():
		return
	for attempt in 24:
		var path := _paths_near[_rng.randi_range(0, _paths_near.size() - 1)]
		if path.size() < 2:
			continue
		var segment := _rng.randi_range(1, path.size() - 1)
		var spot := path[segment - 1].lerp(path[segment], _rng.randf())
		var distance := spot.distance_to(Aircraft.below(player))
		if distance < FOOT_RING.x or distance > FOOT_RING.y or in_view.call(spot) or not is_ready.call(spot) or SollenMap.off_shore(spot) <= 0.0:
			continue
		_place_constable(spot)
		return


## The footpaths officers could come along, out of all there are on both islands.
func _find_paths() -> void:
	_paths_from = Aircraft.below(player)
	_paths_known = footpaths.size()
	_paths_near.clear()
	for path in footpaths:
		for at in path:
			if at.distance_to(_paths_from) < FOOT_RING.y + 45.0:
				_paths_near.append(path)
				break


func _place_constable(spot: Vector3) -> Constable:
	var constable := Constable.new()
	constable.heat = heat
	constable.suspect = player
	constable.rng.seed = _rng.randi()
	constable.model = make_uniform.call()
	if heat.level >= 5:
		constable.weapon = Weapon.make(&"rifle")
	constable.position = spot + Vector3.UP * 0.1
	constable.arrested.connect(arrested.emit)
	add_child(constable)
	constables.append(constable)
	return constable


func _send_car() -> bool:
	var near := graph.roads_near(Aircraft.below(player), CAR_RING.y)
	if near.is_empty():
		return false
	for attempt in 30:
		var id := near[_rng.randi_range(0, near.size() - 1)]
		var road := graph.roads[id]
		if road.length < 20.0 or graph.barred.has(id):  # the air base sees to itself
			continue
		var along := _rng.randf_range(8.0, road.length - 8.0)
		var spot := graph.lane_transform(id, true, 0, along)
		var distance := spot.origin.distance_to(Aircraft.below(player))
		if distance < CAR_RING.x or distance > CAR_RING.y:
			continue
		# Arrive facing the right way.
		if (-spot.basis.z).dot(heat.last_seen - spot.origin) < 0.0:
			spot = graph.lane_transform(id, false, 0, road.length - along)
		if in_view.call(spot.origin) or not is_ready.call(spot.origin) or not _is_clear(spot.origin, 9.0):
			continue
		var car := _place_car(spot)
		car.linear_velocity = -spot.basis.z * 9.0
		var driver := PursuitDriver.new()
		driver.graph = graph
		driver.heat = heat
		driver.suspect = player
		driver.rng.seed = _rng.randi()
		driver.unload.connect(_on_unload)
		car.add_child(driver)
		_seat_officer(car)
		return true
	return false


func _place_car(spot: Transform3D) -> Car:
	var car := Car.create(&"patrol")
	if spot.origin.x > PortMaren.FAR_SIDE:
		car.town = VehicleModel.TOWN
	car.transform = spot.translated(Vector3.UP * 0.3)
	add_child(car)
	cars.append(car)
	return car


func _seat_officer(car: Car) -> void:
	var officer: CharacterModel = make_uniform.call()
	if officer:
		Occupant.seat(car, officer)


func _is_clear(at: Vector3, room: float) -> bool:
	for node in get_tree().get_nodes_in_group("vehicles"):
		if (node as Node3D).global_position.distance_to(at) < room:
			return false
	return true


func _on_unload(car: Car) -> void:
	var officer := Occupant.remove(car)
	if officer:
		officer.queue_free()
	for side: float in [-1.0, 1.0]:
		if on_duty() >= MOST_OFFICERS:
			return
		_place_constable(car.global_transform * Vector3(side * (car.body_size.x * 0.5 + 0.6), 0.2, 0.0)).came_in = car
	GameAudio.door(car, true)


## Two cars across the road ahead of a fleeing car, with officers behind them.
func _block_road() -> bool:
	var theirs := player.get("car") as Car
	if theirs == null or theirs.linear_velocity.length() < 8.0:
		return false
	var ahead := theirs.linear_velocity.normalized()
	var near := graph.roads_near(theirs.global_position, BLOCK_RANGE.y)
	if near.is_empty():
		return false
	for attempt in 30:
		var id := near[_rng.randi_range(0, near.size() - 1)]
		var road := graph.roads[id]
		if road.length < 40.0:
			continue
		var along := _rng.randf_range(16.0, road.length - 16.0)
		var spot := graph.lane_transform(id, true, 0, along)
		var offset := spot.origin - theirs.global_position
		if offset.length() < BLOCK_RANGE.x or offset.length() > BLOCK_RANGE.y or ahead.dot(offset.normalized()) < 0.8:
			continue
		var centre := spot.origin - spot.basis.x * road.lane_width * 0.5
		if in_view.call(centre) or not is_ready.call(centre) or not _is_clear(centre, 12.0) or SchoolRule.is_off_limits(centre):
			continue
		_bar(Transform3D(spot.basis, centre), spot.basis.z * signf(spot.basis.z.dot(offset)))
		return true
	return false


## Two patrol cars nose to nose across a road, and officers on the far side of them.
func _bar(at: Transform3D, away: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		var across := Transform3D(Basis.looking_at(at.basis.x * side, Vector3.UP).rotated(Vector3.UP, side * 0.25), at.origin + at.basis.x * side * 2.7)
		var car := _place_car(across)
		car.handbrake = true
		car.beacons = true
		if on_duty() < MOST_OFFICERS:
			_place_constable(across.origin + away * 3.2).came_in = car


## Bars a given spot, such as the end of the bridge, unless cars stand there. `away` points to the side the officers take.
func bar(at: Transform3D, away: Vector3) -> bool:
	if not is_ready.call(at.origin) or not _is_clear(at.origin, 8.0):
		return false
	_bar(at, away)
	_block_wait = BLOCK_WAIT
	return true
