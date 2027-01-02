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
var make_car_of := func(_mix: StringName) -> Car: return make_car.call()
var make_look_of := func(_role: StringName) -> CharacterModel: return make_look.call()
var life := DailyLife.new()
var indoors := func() -> Array: return []  # those behind counters and at tables, who see what is done there
var is_wet := func(_at: Vector3) -> bool: return false  # whether a place lies in the water

var cars: Array[Car] = []
var people: Array[Pedestrian] = []

var _wait := 0.0
var _here: Vector3:  # where the streets are filled around: her place, or what lies under her in the air
	get: return Aircraft.below(focus)
var _near_roads := PackedInt32Array()
var _near_steps: Array[Vector2i] = []  # footpath index, segment index
var _surveyed_at := Vector3.INF
var _spots: Dictionary[int, Pedestrian] = {}  # who holds a spot, by its ticket
var _doors: Array = []
var _path_boxes: Array[AABB] = []  # the room round each footpath from which its people can be met

const AWAITED := &"awaited"  # meta on whoever an ambulance or a fire engine is coming for: they stay until it is over
const LIES := &"lies"  # meta on a motorcycle whose rider came off: since when
const LEFT_LYING := 40.0  # seconds before such a one is fetched, once nobody looks
const ATTEMPTS := 10
const SETS_OFF := 0.6  # share of the speed limit at which a car appears
const SURVEY_STEP := 18.0
const SPOT_REACH := 115.0
const TOO_HIGH := 130.0
const UNNOTICED := 62.0  # from here on nobody sees that someone was not there before
const FROM_DOOR := 0.3  # share of the people who come out of a house rather than along the street
const DOOR_NEAR := 7.0
const CORNER := 14.0  # how far apart two pavements may end for someone to walk on from one to the other


func _ready() -> void:
	signals.graph = graph
	Events.rider_thrown.connect(_on_rider_thrown)


func _physics_process(delta: float) -> void:
	signals.time += delta
	_run_over()
	_wait -= delta
	if focus == null or _wait > 0.0:
		return
	_wait = interval
	_recycle()
	if not _surveyed_at.is_finite() or _surveyed_at.distance_to(_here) > SURVEY_STEP:
		_survey()
	life.district = life.district_at.call(_here)
	var most_people := roundi(max_people * life.people())
	var most_cars := roundi(max_cars * life.cars())
	# A school is full whatever its district is like: room for those with a place there, and as many in the streets as ever.
	var gathered := maxi(most_people, roundi(max_people * SchoolRule.crowd(_here, life.hour, life.day)))
	if DailyLife.PEOPLE.has(life.district):
		_thin_out(gathered, most_cars)
	if _take_spots(gathered):
		return
	if gathered > most_people:
		most_people = mini(most_people + _spots.size(), max_people)
	if focus.global_position.y - _here.y > TOO_HIGH:
		most_people = 0  # nobody can be made out from up there
	for attempt in ATTEMPTS:
		if cars.size() < most_cars and not _near_roads.is_empty() and _spawn_car():
			break
	for attempt in ATTEMPTS:
		if people.size() < most_people and not _near_steps.is_empty() and _spawn_person():
			break


## Lists the roads and footpath segments that reach the spawn rings, so no time is wasted on the rest of the island.
func _survey() -> void:
	_surveyed_at = _here
	_near_roads.clear()
	_near_steps.clear()
	_doors = life.doors_near.call(_surveyed_at, people_ring.y)
	if graph:
		for id in graph.roads_near(_surveyed_at, car_ring.y):
			if not graph.is_open(id):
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


## The hour has turned and fewer are about than there were: one at a time goes, where nobody looks.
func _thin_out(most_people: int, most_cars: int) -> void:
	if people.size() > most_people:
		for person in people:
			if person.mood == Pedestrian.Mood.STROLL and not _in_view(person.global_position):
				people.erase(person)
				person.queue_free()
				break
	if cars.size() > most_cars:
		for car in cars:
			if is_instance_valid(car) and car.driver == null and not car.has_meta(AWAITED) and not _in_view(car.global_position):
				cars.erase(car)
				car.queue_free()
				break


## Fills the benches, stalls and stops near by whose hour it is, and empties those whose hour has passed. True if someone was placed.
func _take_spots(most: int) -> bool:
	for ticket: int in _spots.keys():
		if not is_instance_valid(_spots[ticket]) or _spots[ticket].is_queued_for_deletion() or _spots[ticket].pose == &"" and _spots[ticket].goes == &"":
			_spots.erase(ticket)
	for at: DailyLife.Spot in life.spots_near.call(_here, SPOT_REACH):
		var open: bool = at.open(life.hour, life.day, life.wet) and not life.is_deserted.call(at.at.origin)
		var holder: Pedestrian = _spots.get(at.ticket)
		if holder:
			if not open and not _noticed(at.at.origin):
				_spots.erase(at.ticket)
				people.erase(holder)
				holder.queue_free()
			continue
		if not open or people.size() >= maxi(most, 12) or _noticed(at.at.origin) or at.at.origin.distance_to(_here) < 8.0:
			continue
		var person := Pedestrian.new()
		person.rng.seed = at.ticket
		person.pose = at.clip
		person.model = make_look_of.call(at.role)
		person.transform = at.at
		if at.goes != &"":
			person.path = at.way
			person.goes = at.goes
			person.rest = at.rest
			person.pose = &""
			person.position += Vector3.UP * 0.1
			person.gone.connect(func(who: Pedestrian) -> void:
				people.erase(who)
				who.queue_free())
		add_child(person)
		if at.goes != &"":
			person.stroll_pace = at.pace * person.rng.randf_range(0.92, 1.08)
		people.append(person)
		_spots[at.ticket] = person
		return true
	return false


## Where someone at the end of a pavement goes on to: round the corner or over the street. [path, step, backwards], or empty.
func onward(path: PackedVector3Array, at_end: bool, rng_of: RandomNumberGenerator) -> Array:
	var here := path[-1] if at_end else path[0]
	var choices: Array[Array] = []
	var seen := {}
	for near in _near_steps:
		if seen.has(near.x) or footpaths[near.x] == path:
			continue
		seen[near.x] = true
		var other := footpaths[near.x]
		if other[0].distance_to(here) < CORNER and _is_dry_between(here, other[0]):
			choices.append([other, 0, false])
		if other[-1].distance_to(here) < CORNER and _is_dry_between(here, other[-1]):
			choices.append([other, other.size() - 1, true])
	return [] if choices.is_empty() else choices[rng_of.randi_range(0, choices.size() - 1)]


## The way to run from danger: straight on, or along the water's edge where the next steps would lead into it. Zero: nowhere to go.
func dry_way(from: Vector3, way: Vector3) -> Vector3:
	var ahead := Vector3(way.x, 0, way.z).normalized()
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4, 2.2, -2.2]:
		var run := ahead.rotated(Vector3.UP, turn)
		if not is_wet.call(from + run * 0.8) and not is_wet.call(from + run * 2.0) and not is_wet.call(from + run * 3.4):
			return run
	return Vector3.ZERO if not is_wet.call(from) else ahead


## Whether one can walk straight from one place to another without falling into a canal or a dock.
func _is_dry_between(a: Vector3, b: Vector3) -> bool:
	var steps := ceili(a.distance_to(b) / 1.5)
	for i in range(1, steps):
		if is_wet.call(a.lerp(b, float(i) / steps)):
			return false
	return true


## A door someone on this stretch of pavement may turn in at.
func door_by(at: Vector3) -> Vector3:
	for door: Transform3D in _doors:
		if door.origin.distance_squared_to(at) < DOOR_NEAR * DOOR_NEAR and _is_dry_between(at, door.origin):
			return door.origin
	return Vector3.INF


func _segment_distance(a: Vector3, b: Vector3) -> float:
	return Geometry3D.get_closest_point_to_segment(_surveyed_at, a, b).distance_to(_surveyed_at)


## Everyone near a spot who can actually see it, police first. Used by Heat.
func witnesses(at: Vector3, reach: float) -> Array:
	var seen: Array = []
	for officer in get_tree().get_nodes_in_group("police"):
		if officer.has_method("can_see") and officer.can_see(at, reach * 1.5):
			seen.append(officer)
	for person: Pedestrian in people + indoors.call():
		if is_instance_valid(person) and person.can_see(at, reach):
			seen.append(person)
	return seen


## People struck by moving vehicles. Checked just ahead of contact, while the car still has its speed.
func _run_over() -> void:
	var walkers := get_tree().get_nodes_in_group("pedestrians")
	for group: StringName in [&"police", &"guards", &"player"]:
		walkers.append_array(get_tree().get_nodes_in_group(group))
	# Nobody the school's rule protects is ever struck. They get out of the way.
	var wards := walkers.filter(SchoolRule.spares)
	if not wards.is_empty():
		walkers = walkers.filter(func(person: Node) -> bool: return not SchoolRule.spares(person))
	for node in get_tree().get_nodes_in_group("vehicles"):
		var car := node as Car
		if car.linear_velocity.length() < 3.0:
			continue
		for person in wards:
			var way := SchoolRule.way_out(person.global_position, car)
			if way != Vector3.ZERO:
				person.jump_aside(way)
		var inverse := car.global_transform.affine_inverse()
		var reach := maxf(20.0, pow(car.body_size.z * 0.5 + 1.5, 2.0))  # the ends of a long one are far from its middle
		for person: Node3D in walkers:
			if person.global_position.distance_squared_to(car.global_position) > reach or person.get("car") != null or person.get("aboard") == car:
				continue
			var local := inverse * person.global_position
			if absf(local.x) < car.body_size.x * 0.5 + 0.35 and absf(local.z) < car.body_size.z * 0.5 + 0.45 and absf(local.y) < 1.6:
				car.damage.run_over(person, car.linear_velocity)


func _recycle() -> void:
	for i in range(cars.size() - 1, -1, -1):
		var car := cars[i]
		if not is_instance_valid(car):
			cars.remove_at(i)
		elif car.driver == null and not car.has_meta(AWAITED) and car.global_position.distance_to(_here) > car_ring.y * 1.25:
			cars.remove_at(i)
			car.queue_free()
		elif car.has_meta(LIES):
			if car.driver:
				car.remove_meta(LIES)
			elif signals.time - float(car.get_meta(LIES)) > LEFT_LYING and not _in_view(car.global_position):
				cars.remove_at(i)
				car.queue_free()
	for i in range(people.size() - 1, -1, -1):
		if not is_instance_valid(people[i]):
			people.remove_at(i)
		elif not people[i].has_meta(AWAITED) and people[i].global_position.distance_to(_here) > people_ring.y * 1.3:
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
	if not _in_ring(spot.origin, car_ring) or _in_view(spot.origin) or _too_late_for_race(id, from_a, along):
		return false
	for node in get_tree().get_nodes_in_group("vehicles"):
		if (node as Node3D).global_position.distance_to(spot.origin) < 14.0:
			return false
	for node in get_tree().get_nodes_in_group("trams"):
		if (node as Node3D).global_position.distance_to(spot.origin) < 22.0:
			return false
	var car: Car = make_car_of.call(life.mix(spot.origin))
	car.transform = spot.translated(Vector3.UP * 0.3)
	add_child(car)
	car.linear_velocity = -spot.basis.z * road.speed_limit * SETS_OFF
	var driver := RiderDriver.new() if car is Bike else TrafficDriver.new()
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


## Whether a car put there could no longer stop before a junction that a race has yet to come through.
func _too_late_for_race(id: int, from_a: bool, along: float) -> bool:
	var road := graph.roads[id]
	var junction := road.b if from_a else road.a
	if not graph.raced.has(junction) or graph.raced[junction].has(id):
		return false
	var speed := road.speed_limit * SETS_OFF
	return road.length - TrafficDriver.INSET - along < speed * speed / (2.0 * TrafficDriver.COMFORT_BRAKING) + 6.0


func _on_stranded(car: Car) -> void:
	# Never remove a car while someone is looking at it.
	if not _in_view(car.global_position) or car.global_position.distance_to(_here) > car_ring.y:
		cars.erase(car)
		car.queue_free()


## A trailer that stands in the way with no tractor to it goes once nobody looks.
func tow_trailer(what: Trailer) -> void:
	if not what.is_coupled() and (not _in_view(what.global_position) or what.global_position.distance_to(_here) > car_ring.y):
		what.queue_free()


## Someone steps out of a house and joins the pavement in front of it.
func _spawn_at_door() -> bool:
	var door: Transform3D = _doors[rng.randi_range(0, _doors.size() - 1)]
	if not _in_ring(door.origin, people_ring) or _noticed(door.origin):
		return false
	var best := DOOR_NEAR
	var step := Vector2i(-1, 0)
	for near in _near_steps:
		var away := Geometry3D.get_closest_point_to_segment(door.origin, footpaths[near.x][near.y - 1], footpaths[near.x][near.y]).distance_to(door.origin)
		if away < best:
			best = away
			step = near
	if step.x < 0:
		return false
	_walker(door.origin, footpaths[step.x], step.y)
	return true


func _spawn_person() -> bool:
	if not _doors.is_empty() and rng.randf() < FROM_DOOR:
		return _spawn_at_door()
	var pick := _near_steps[rng.randi_range(0, _near_steps.size() - 1)]
	var path := footpaths[pick.x]
	var segment := pick.y
	var spot := path[segment - 1].lerp(path[segment], rng.randf())
	if not _in_ring(spot, people_ring) or (_in_view(spot) if _doors.is_empty() else _noticed(spot)):
		return false
	_walker(spot, path, segment)
	return true


func _walker(at: Vector3, path: PackedVector3Array, segment: int) -> void:
	var person := Pedestrian.new()
	person.rng.seed = rng.randi()
	person.path = path
	person.step = segment
	person.model = make_look_of.call(life.role(rng, at))
	person.position = at + Vector3.UP * 0.1
	if not _doors.is_empty():
		person.town = self
		person.errand = rng.randf_range(20.0, 150.0)
		person.gone.connect(func(who: Pedestrian) -> void:
			people.erase(who)
			who.queue_free())
	add_child(person)
	people.append(person)


## Someone who waited gets up, walks through a door and is gone.
func send_in(person: Pedestrian, door: Vector3) -> void:
	person.pose = &""
	person._door = door
	person._timer = 0.0
	if person.gone.get_connections().is_empty():
		person.gone.connect(func(who: Pedestrian) -> void:
			people.erase(who)
			who.queue_free())


## Someone gets off here and walks on along the nearest pavement. False if there is none, or enough people are about.
func step_off(at: Vector3, extra := 0) -> bool:
	var best := 12.0
	var step := Vector2i(-1, 0)
	for near in _near_steps:
		var away := footpaths[near.x][near.y].distance_to(at)
		if away < best:
			best = away
			step = near
	if step.x < 0 or people.size() >= max_people + extra:
		return false
	_walker(at, footpaths[step.x], step.y)
	return true


## Someone dragged from their car lands beside it and runs. A calm one gets out on the pavement side and walks on.
func turn_out(car: Car, model: CharacterModel, calm := false) -> void:
	var person := Pedestrian.new()
	person.rng.seed = rng.randi()
	person.model = model
	model.transform = Transform3D.IDENTITY
	var side := _beside(car, 1.0 if calm else -1.0)
	if not calm:  # a car may be taken as it rolls, with others coming up beside it
		var other := _beside(car, 1.0)
		if _struck_after(car, other) > _struck_after(car, side) and _has_room(other):
			side = other
	person.position = side
	add_child(person)
	take_in(person)
	if not calm:
		person.flee(car.global_position)


func _beside(car: Car, to: float) -> Vector3:
	return car.global_transform * Vector3((car.body_size.x * 0.5 + 1.5) * to, 0.3, 1.2)


## Seconds until somebody who runs from a car, beginning at a place beside it, would be hit by another one. INF if that is not soon.
func _struck_after(from: Car, at: Vector3) -> float:
	var run := (at - from.global_position).slide(Vector3.UP).normalized() * 5.4
	var out := INF
	for node in get_tree().get_nodes_in_group("vehicles"):
		var other := node as Car
		if other == from or other.linear_velocity.length() < 3.0 or other.global_position.distance_to(at) > 60.0:
			continue
		var inverse := other.global_transform.affine_inverse()
		for i in 17:  # two seconds of it
			var local := inverse * (at + (run - other.linear_velocity) * i * 0.125)
			if absf(local.x) < other.body_size.x * 0.5 + 0.9 and absf(local.z) < other.body_size.z * 0.5 + 0.9 + other.linear_velocity.length() * 0.06 and absf(local.y) < 2.5:
				out = minf(out, i * 0.125)
				break
	return out


func _has_room(at: Vector3) -> bool:
	var room := CapsuleShape3D.new()
	room.radius = 0.3
	room.height = 1.3
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = room
	query.collision_mask = 0b1101
	query.transform.origin = at + Vector3.UP * 0.75
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Somebody who was shot at the wheel, out of the way of whoever wants it now.
func lay_beside(car: Car, model: CharacterModel) -> void:
	turn_out(car, model, true)
	people[-1].health.take_damage(DamageInfo.make(INF, &"bullet", people[-1].global_position + Vector3.UP, Vector3.DOWN))


## Someone comes off a motorcycle. The bike stays where it lies, for a while.
func _on_rider_thrown(bike: Bike, model: CharacterModel, way: Vector3, blow: DamageInfo) -> void:
	bike.set_meta(LIES, signals.time)
	var person := ThrownRider.new()
	person.rng.seed = rng.randi()
	person.model = model
	add_child(person)
	take_in(person)
	person.come_off(bike, way, blow)


## Someone who is here already becomes one of the crowd, and walks on along the nearest pavement.
func take_in(person: Pedestrian) -> void:
	if not footpaths.is_empty() and not _near_steps.is_empty():
		var nearest := _near_steps[0]
		var best := INF
		for step in _near_steps:
			var gap := footpaths[step.x][step.y].distance_squared_to(person.global_position)
			if gap < best:
				best = gap
				nearest = step
		person.path = footpaths[nearest.x]
		person.step = nearest.y
	people.append(person)


func _in_ring(at: Vector3, ring: Vector2) -> bool:
	var distance := at.distance_to(_here)
	return distance >= ring.x and distance <= ring.y


func _in_view(at: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or at.distance_to(camera.global_position) > 160.0:
		return false
	return camera.is_position_in_frustum(at + Vector3.UP)


func _noticed(at: Vector3) -> bool:
	return _in_view(at) and at.distance_to(get_viewport().get_camera_3d().global_position) < UNNOTICED
