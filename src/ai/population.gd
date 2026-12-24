class_name Population
extends Node3D
## Keeps traffic and pedestrians around the focus. Spawns out of view and recycles whatever falls behind.

@export var max_cars := 26
@export var max_people := 60
@export var car_ring := Vector2(70.0, 210.0)  # spawn distance, nearest and furthest
@export var people_ring := Vector2(28.0, 95.0)
@export var interval := 0.15

var graph: RoadGraph
var footpaths: Array[PackedVector3Array] = []
var signals := TrafficSignals.new()
var focus: Node3D
var rng := RandomNumberGenerator.new()

## Replaced by the game with ones that pick real models.
var make_car := func() -> Car: return Car.new()
var make_look := func() -> CharacterModel: return null

var cars: Array[Car] = []
var people: Array[Pedestrian] = []

var _wait := 0.0
var _near_roads := PackedInt32Array()
var _near_steps: Array[Vector2i] = []  # footpath index, segment index
var _surveyed_at := Vector3.INF
var _path_boxes: Array[AABB] = []  # the room round each footpath from which its people can be met

const ATTEMPTS := 10
const SURVEY_STEP := 18.0


func _ready() -> void:
	signals.graph = graph


func _physics_process(delta: float) -> void:
	signals.time += delta
	_run_over()
	_wait -= delta
	if focus == null or _wait > 0.0:
		return
	_wait = interval
	_recycle()
	if not _surveyed_at.is_finite() or _surveyed_at.distance_to(focus.global_position) > SURVEY_STEP:
		_survey()
	for attempt in ATTEMPTS:
		if cars.size() < max_cars and not _near_roads.is_empty() and _spawn_car():
			break
	for attempt in ATTEMPTS:
		if people.size() < max_people and not _near_steps.is_empty() and _spawn_person():
			break


## Lists the roads and footpath segments that reach the spawn rings, so no time is wasted on the rest of the island.
func _survey() -> void:
	_surveyed_at = focus.global_position
	_near_roads.clear()
	_near_steps.clear()
	if graph:
		for id in graph.roads_near(_surveyed_at, car_ring.y):
			if graph.shut.has(id):
				continue
			var points := graph.roads[id].points
			for i in range(1, points.size()):
				if _segment_distance(points[i - 1], points[i]) < car_ring.y:
					_near_roads.append(id)
					break
	for p in range(_path_boxes.size(), footpaths.size()):
		var box := AABB(footpaths[p][0], Vector3.ZERO)
		for at in footpaths[p]:
			box = box.expand(at)
		_path_boxes.append(box.grow(people_ring.y))
	for p in footpaths.size():
		if not _path_boxes[p].has_point(_surveyed_at):
			continue
		for i in range(1, footpaths[p].size()):
			if _segment_distance(footpaths[p][i - 1], footpaths[p][i]) < people_ring.y:
				_near_steps.append(Vector2i(p, i))


func _segment_distance(a: Vector3, b: Vector3) -> float:
	return Geometry3D.get_closest_point_to_segment(_surveyed_at, a, b).distance_to(_surveyed_at)


## Everyone near a spot who can actually see it, police first. Used by Heat.
func witnesses(at: Vector3, reach: float) -> Array:
	var seen: Array = []
	for officer in get_tree().get_nodes_in_group("police"):
		if officer.has_method("can_see") and officer.can_see(at, reach * 1.5):
			seen.append(officer)
	for person in people:
		if person.can_see(at, reach):
			seen.append(person)
	return seen


## People struck by moving vehicles. Checked just ahead of contact, while the car still has its speed.
func _run_over() -> void:
	var walkers := get_tree().get_nodes_in_group("pedestrians")
	for group: StringName in [&"police", &"guards", &"player"]:
		walkers.append_array(get_tree().get_nodes_in_group(group))
	for node in get_tree().get_nodes_in_group("cars"):
		var car := node as Car
		if car.linear_velocity.length() < 3.0:
			continue
		var inverse := car.global_transform.affine_inverse()
		for person: Node3D in walkers:
			if person.global_position.distance_squared_to(car.global_position) > 20.0 or person.get("car") != null:
				continue
			var local := inverse * person.global_position
			if absf(local.x) < car.body_size.x * 0.5 + 0.35 and absf(local.z) < car.body_size.z * 0.5 + 0.45 and absf(local.y) < 1.6:
				car.damage.run_over(person, car.linear_velocity)


func _recycle() -> void:
	for i in range(cars.size() - 1, -1, -1):
		var car := cars[i]
		if not is_instance_valid(car):
			cars.remove_at(i)
		elif car.driver == null and car.global_position.distance_to(focus.global_position) > car_ring.y * 1.25:
			cars.remove_at(i)
			car.queue_free()
	for i in range(people.size() - 1, -1, -1):
		if people[i].global_position.distance_to(focus.global_position) > people_ring.y * 1.3:
			people[i].queue_free()
			people.remove_at(i)


func _spawn_car() -> bool:
	var id := _near_roads[rng.randi_range(0, _near_roads.size() - 1)]
	var road := graph.roads[id]
	if road.length < TrafficDriver.INSET * 3.0:
		return false
	var from_a := rng.randf() < 0.5
	var lane := rng.randi_range(0, road.lanes - 1)
	var along := rng.randf_range(TrafficDriver.INSET, road.length - TrafficDriver.INSET)
	var spot := graph.lane_transform(id, from_a, lane, along)
	if not _in_ring(spot.origin, car_ring) or _in_view(spot.origin):
		return false
	for node in get_tree().get_nodes_in_group("cars"):
		if (node as Node3D).global_position.distance_to(spot.origin) < 14.0:
			return false
	var car: Car = make_car.call()
	car.transform = spot.translated(Vector3.UP * 0.3)
	add_child(car)
	car.linear_velocity = -spot.basis.z * road.speed_limit * 0.6
	var driver := TrafficDriver.new()
	driver.graph = graph
	driver.signals = signals
	driver.pace = rng.randf_range(0.82, 1.05)
	driver.rng.seed = rng.randi()
	car.add_child(driver)
	driver.start(id, from_a, lane, along)
	driver.stranded.connect(_on_stranded.bind(car))
	var person: CharacterModel = make_look.call()
	if person:
		Occupant.seat(car, person)
	cars.append(car)
	return true


func _on_stranded(car: Car) -> void:
	# Never remove a car while someone is looking at it.
	if not _in_view(car.global_position) or car.global_position.distance_to(focus.global_position) > car_ring.y:
		cars.erase(car)
		car.queue_free()


func _spawn_person() -> bool:
	var pick := _near_steps[rng.randi_range(0, _near_steps.size() - 1)]
	var path := footpaths[pick.x]
	var segment := pick.y
	var spot := path[segment - 1].lerp(path[segment], rng.randf())
	if not _in_ring(spot, people_ring) or _in_view(spot):
		return false
	var person := Pedestrian.new()
	person.rng.seed = rng.randi()
	person.path = path
	person.step = segment
	person.model = make_look.call()
	person.position = spot + Vector3.UP * 0.1
	add_child(person)
	people.append(person)
	return true


## Someone dragged from their car lands beside it and runs. A calm one gets out on the pavement side and walks on.
func turn_out(car: Car, model: CharacterModel, calm := false) -> void:
	var person := Pedestrian.new()
	person.rng.seed = rng.randi()
	person.model = model
	model.transform = Transform3D.IDENTITY
	var side := car.global_transform * Vector3((car.body_size.x * 0.5 + 1.5) * (1.0 if calm else -1.0), 0.3, 1.2)
	person.position = side
	if not footpaths.is_empty() and not _near_steps.is_empty():
		var nearest := _near_steps[0]
		var best := INF
		for step in _near_steps:
			var gap := footpaths[step.x][step.y].distance_squared_to(side)
			if gap < best:
				best = gap
				nearest = step
		person.path = footpaths[nearest.x]
		person.step = nearest.y
	add_child(person)
	people.append(person)
	if not calm:
		person.flee(car.global_position)


func _in_ring(at: Vector3, ring: Vector2) -> bool:
	var distance := at.distance_to(focus.global_position)
	return distance >= ring.x and distance <= ring.y


func _in_view(at: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or at.distance_to(camera.global_position) > 160.0:
		return false
	return camera.is_position_in_frustum(at + Vector3.UP)
