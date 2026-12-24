class_name Dispatch
extends Node3D
## Sends the constabulary after Ines: officers on foot, patrol cars with crews, and road blocks at the higher heat levels.

const ON_FOOT: Array[int] = [0, 1, 2, 3, 4, 5]
const CARS: Array[int] = [0, 1, 2, 3, 4, 5]
const MOST_OFFICERS := 12
const FOOT_RING := Vector2(38.0, 85.0)
const CAR_RING := Vector2(85.0, 210.0)
const BLOCK_RANGE := Vector2(110.0, 190.0)
const BLOCK_WAIT := 28.0
const LOST := 330.0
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

var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _car_wait := 0.0
var _block_wait := 8.0


func _physics_process(delta: float) -> void:
	_wait -= delta
	_car_wait -= delta
	if heat.level >= 4:
		_block_wait -= delta
	if _wait > 0.0:
		return
	_wait = INTERVAL
	_recycle()
	if heat.level == 0:
		return
	if on_duty() < ON_FOOT[heat.level] + _crews_out() * 2 and on_duty() < MOST_OFFICERS:
		_send_on_foot()
	if _car_wait <= 0.0 and patrols() < CARS[heat.level] and _send_car():
		_car_wait = CAR_INTERVAL
	if heat.level >= 4 and _block_wait <= 0.0 and _block_road():
		_block_wait = BLOCK_WAIT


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


func _crews_out() -> int:
	var count := 0
	for car in cars:
		var driver := driver_of(car)
		count += int(driver != null and driver.arrived)
	return count


func _recycle() -> void:
	var here := player.global_position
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


func _send_on_foot() -> void:
	if footpaths.is_empty():
		return
	for attempt in 24:
		var path := footpaths[_rng.randi_range(0, footpaths.size() - 1)]
		if path.size() < 2:
			continue
		var segment := _rng.randi_range(1, path.size() - 1)
		var spot := path[segment - 1].lerp(path[segment], _rng.randf())
		var distance := spot.distance_to(player.global_position)
		if distance < FOOT_RING.x or distance > FOOT_RING.y or in_view.call(spot) or not is_ready.call(spot):
			continue
		_place_constable(spot)
		return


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
	for attempt in 30:
		var id := _rng.randi_range(0, graph.roads.size() - 1)
		var road := graph.roads[id]
		if road.length < 20.0:
			continue
		var along := _rng.randf_range(8.0, road.length - 8.0)
		var spot := graph.lane_transform(id, true, 0, along)
		var distance := spot.origin.distance_to(player.global_position)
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
	car.transform = spot.translated(Vector3.UP * 0.3)
	add_child(car)
	cars.append(car)
	return car


func _seat_officer(car: Car) -> void:
	var officer: CharacterModel = make_uniform.call()
	if officer:
		Occupant.seat(car, officer)


func _is_clear(at: Vector3, room: float) -> bool:
	for node in get_tree().get_nodes_in_group("cars"):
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
		_place_constable(car.global_transform * Vector3(side * (car.body_size.x * 0.5 + 0.6), 0.2, 0.0))
	AudioDirector.play_at(&"car_door_open", car.global_position)


## Two cars across the road ahead of a fleeing car, with officers behind them.
func _block_road() -> bool:
	var theirs := player.get("car") as Car
	if theirs == null or theirs.linear_velocity.length() < 8.0:
		return false
	var ahead := theirs.linear_velocity.normalized()
	for attempt in 30:
		var id := _rng.randi_range(0, graph.roads.size() - 1)
		var road := graph.roads[id]
		if road.length < 40.0:
			continue
		var along := _rng.randf_range(16.0, road.length - 16.0)
		var spot := graph.lane_transform(id, true, 0, along)
		var offset := spot.origin - theirs.global_position
		if offset.length() < BLOCK_RANGE.x or offset.length() > BLOCK_RANGE.y or ahead.dot(offset.normalized()) < 0.8:
			continue
		var centre := spot.origin - spot.basis.x * road.lane_width * 0.5
		if in_view.call(centre) or not is_ready.call(centre) or not _is_clear(centre, 12.0):
			continue
		var away := spot.basis.z * signf(spot.basis.z.dot(offset))
		for side: float in [-1.0, 1.0]:
			var across := Transform3D(Basis.looking_at(spot.basis.x * side, Vector3.UP).rotated(Vector3.UP, side * 0.25), centre + spot.basis.x * side * 2.7)
			var car := _place_car(across)
			car.handbrake = true
			car.beacons = true
			if on_duty() < MOST_OFFICERS:
				_place_constable(across.origin + away * 3.2)
		return true
	return false
