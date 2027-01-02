class_name Occupant
extends RefCounted
## People seen at the wheel of cars and in the saddle of motorcycles that the computer drives.

const HOLDS := 60.0  # as much as somebody on foot
const ROUND := 0.24  # from the middle of the body to its side
const TALL := 0.88  # from the hips to the crown
const LOST := &"lost"
const SLUMPS := Vector2(0.42, 0.16)  # radians, forwards and to the side
const FALLEN := "Fallen"  # one who was shot at the wheel, and is still there

const HELMETS: Array[Color] = [Color(0.78, 0.77, 0.72, 0.1), Color(0.10, 0.10, 0.11, 0.3), Color(0.55, 0.10, 0.07, 0.2), Color(0.12, 0.24, 0.34, 0.3), Color(0.76, 0.52, 0.14, 0.1)]


## Sits a character in the driver's seat for show. The car's `driver` stays free, so the player can still take it.
static func seat(car: Car, person: CharacterModel) -> void:
	person.name = "Occupant"
	car.add_child(person)
	person.transform = car.global_transform.affine_inverse() * car.seat_transform()
	person.play(&"Driving", 0.0)
	DriverPose.seat_in(car, person)
	if car is Bike:
		person.wear_helmet(true, HELMETS[person.get_instance_id() % HELMETS.size()])


static func of(car: Car) -> CharacterModel:
	return car.get_node_or_null("Occupant") as CharacterModel


## Takes the character out and returns it, or null if the seat was empty.
static func remove(car: Car) -> CharacterModel:
	var person := of(car)
	if person:
		car.remove_child(person)
		let_go(person)
	return person


## Hands off the wheel. A helmet stays on: nobody who runs takes that off first.
static func let_go(person: CharacterModel) -> void:
	for pose in person.find_children("*", "DriverPose", true, false):
		pose.free()


## A passenger already in the bike's space takes the seat behind the rider and holds on to her.
static func take_behind(bike: Bike, person: CharacterModel) -> void:
	person.transform = bike.global_transform.affine_inverse() * bike.seat_transform().translated_local(RiderPose.BEHIND)
	person.play(&"Driving", 0.0)
	(DriverPose.seat_in(bike, person) as RiderPose).behind = true
	person.wear_helmet(true, HELMETS[1])


## Where a shot from one point to another meets somebody whom the computer has at the wheel or in the saddle, or Vector3.INF.
static func met(car: Car, from: Vector3, to: Vector3) -> Vector3:
	if car.driver != null or car.wrecked or of(car) == null or not _may_be_hit(car):
		return Vector3.INF
	var lean := Basis(Vector3.RIGHT, deg_to_rad(car.spec.recline))
	var hips := car.to_global(car.spec.seat)
	var crown := car.to_global(car.spec.seat + lean * Vector3(0, TALL - ROUND, 0))
	var near := Geometry3D.get_closest_points_between_segments(from, to, hips, crown)
	return near[0] if near[0].distance_to(near[1]) < ROUND else Vector3.INF


## Not those on whom a job, a race or a delivery hangs: what becomes of them is the job's business. And nobody in the school's bus.
static func _may_be_hit(car: Car) -> bool:
	if car is Bike:
		return true
	if car.spec.id == &"school_bus":
		return false
	var driver := _driver(car)
	return driver is PursuitDriver or driver is TrafficDriver and not driver is ValetDriver


static func _driver(car: Car) -> Node:
	for child in car.get_children():
		if (child is TrafficDriver or child is RouteDriver) and not child.is_queued_for_deletion():
			return child
	return null


## A rider comes off. Somebody at a wheel drives on until it is too much, and then the car rolls to a stop with them in it.
static func strike(car: Car, info: DamageInfo) -> void:
	if car is Bike:
		(car as Bike).shoot_off(info)
		return
	var person := of(car)
	var lost: float = person.get_meta(LOST, 0.0) + info.amount
	person.set_meta(LOST, lost)
	if lost < HOLDS:
		return
	var driver := _driver(car)
	driver.set_physics_process(false)
	driver.queue_free()
	let_go(person)
	person.name = FALLEN
	var hang := Transform3D(Basis(Vector3.RIGHT, -SLUMPS.x) * Basis(Vector3.BACK, SLUMPS.y), Vector3.ZERO)  # over the wheel
	person.transform = person.transform * Transform3D(Basis.IDENTITY, Car.CLIP_HIPS) * hang * Transform3D(Basis.IDENTITY, -Car.CLIP_HIPS)
	car.engine_on = false
	car.add_child(RollOut.new())
	Events.character_died.emit(person, info.attacker)


## Takes out one who was shot there, for whoever wants the seat.
static func lift_out(car: Car) -> CharacterModel:
	var person := car.get_node_or_null(FALLEN) as CharacterModel
	if person:
		car.remove_child(person)
	return person
