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
var make_look := func() -> Node3D: return null

var cars: Array[Car] = []
var people: Array[Pedestrian] = []

var _wait := 0.0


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
	if graph and cars.size() < max_cars and not graph.roads.is_empty():
		_spawn_car()
	if people.size() < max_people and not footpaths.is_empty():
		_spawn_person()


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


## Vehicles hurt the people they hit, by how fast they were going.
func _run_over() -> void:
	for node in get_tree().get_nodes_in_group("cars"):
		var car := node as Car
		if car.linear_velocity.length() < 3.0:
			continue
		var inverse := car.global_transform.affine_inverse()
		for person in people:
			if person.mood == Pedestrian.Mood.DOWN or person.global_position.distance_squared_to(car.global_position) > 16.0:
				continue
			var local := inverse * person.global_position
			if absf(local.x) < car.body_size.x * 0.5 + 0.35 and absf(local.z) < car.body_size.z * 0.5 + 0.4:
				var pace := car.linear_velocity.length()
				person.take_damage(DamageInfo.make(pace * pace * 0.45, &"vehicle", person.global_position, car.linear_velocity / pace, car.driver))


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


func _spawn_car() -> void:
	var id := rng.randi_range(0, graph.roads.size() - 1)
	var road := graph.roads[id]
	if road.length < TrafficDriver.INSET * 3.0:
		return
	var from_a := rng.randf() < 0.5
	var lane := rng.randi_range(0, road.lanes - 1)
	var along := rng.randf_range(TrafficDriver.INSET, road.length - TrafficDriver.INSET)
	var spot := graph.lane_transform(id, from_a, lane, along)
	if not _in_ring(spot.origin, car_ring) or _in_view(spot.origin):
		return
	for node in get_tree().get_nodes_in_group("cars"):
		if (node as Node3D).global_position.distance_to(spot.origin) < 14.0:
			return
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
	cars.append(car)


func _on_stranded(car: Car) -> void:
	# Never remove a car while someone is looking at it.
	if not _in_view(car.global_position) or car.global_position.distance_to(focus.global_position) > car_ring.y:
		cars.erase(car)
		car.queue_free()


func _spawn_person() -> void:
	var path := footpaths[rng.randi_range(0, footpaths.size() - 1)]
	if path.size() < 2:
		return
	var segment := rng.randi_range(1, path.size() - 1)
	var spot := path[segment - 1].lerp(path[segment], rng.randf())
	if not _in_ring(spot, people_ring) or _in_view(spot):
		return
	var person := Pedestrian.new()
	person.rng.seed = rng.randi()
	person.path = path
	person.step = segment
	person.model = make_look.call()
	person.position = spot + Vector3.UP * 0.1
	add_child(person)
	people.append(person)


func _in_ring(at: Vector3, ring: Vector2) -> bool:
	var distance := at.distance_to(focus.global_position)
	return distance >= ring.x and distance <= ring.y


func _in_view(at: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or at.distance_to(camera.global_position) > 160.0:
		return false
	return camera.is_position_in_frustum(at + Vector3.UP)
