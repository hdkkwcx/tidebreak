extends "res://tests/test_traffic.gd"

const PATH: PackedVector3Array = [Vector3(6, 0, 10), Vector3(6, 0, -30), Vector3(40, 0, -30)]


func _person(at: Vector3) -> Pedestrian:
	var person := Pedestrian.new()
	person.path = PATH
	person.position = at
	add_child(person)
	return person


# The traffic tests are inherited for their helpers only.
func test_driver_laps_the_block_in_lane() -> void: pass
func test_driver_stops_for_red_then_goes() -> void: pass
func test_driver_queues_behind_a_stopped_car() -> void: pass
func test_day_and_night_differ() -> void: pass


func test_person_walks_the_path_then_flees_noise() -> void:
	_loop()
	var person := _person(Vector3(6, 0.1, 8))
	await physics_frames(TICKS * 6)
	check(person.global_position.z < 2.5 and absf(person.global_position.x - 6.0) < 0.6, "walked to %s" % person.global_position)
	var bang := person.global_position + Vector3(0, 0, -4)
	Events.noise_made.emit(bang, 30.0, null)
	await physics_frames(TICKS * 3)
	check(person.global_position.distance_to(bang) > 14.0, "only %.1f m away" % person.global_position.distance_to(bang))


func test_witness_needs_line_of_sight() -> void:
	_loop()
	var person := _person(Vector3(0, 0.1, 0))
	person.path = []
	await physics_frames(10)
	check(person.can_see(Vector3(0, 0, -20), 45.0), "cannot see straight ahead")
	check(not person.can_see(Vector3(0, 0, 20), 45.0), "sees behind")
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(10, 6, 1)
	collider.shape = shape
	wall.add_child(collider)
	wall.position = Vector3(0, 3, -10)
	add_child(wall)
	await physics_frames(3)
	check(not person.can_see(Vector3(0, 0, -20), 45.0), "sees through a wall")
	person.take_damage(DamageInfo.make(500.0, &"bullet", Vector3.ZERO, Vector3.FORWARD))
	check(person.silenced and not person.can_see(Vector3(0, 0, -3), 45.0), "a downed witness still sees")


func test_population_fills_limits_and_recycles() -> void:
	var graph := _loop()
	var focus := Node3D.new()
	focus.position = Vector3(60, 0, -60)
	add_child(focus)
	var population := Population.new()
	population.graph = graph
	population.footpaths = [PATH]
	population.focus = focus
	population.max_cars = 5
	population.max_people = 8
	population.car_ring = Vector2(20, 210)
	population.interval = 0.02
	add_child(population)
	await physics_frames(TICKS * 8)
	check(population.cars.size() == 5 and population.people.size() == 8, "%d cars, %d people" % [population.cars.size(), population.people.size()])
	var taken := population.cars[0]
	taken.driver = focus
	population.max_cars = 0
	population.max_people = 0
	focus.position = Vector3(2000, 0, 0)
	await physics_frames(TICKS)
	check(population.people.is_empty(), "%d people left behind" % population.people.size())
	check(population.cars == [taken], "the car in use should be the only one kept")
