class_name Occupant
extends RefCounted
## People seen at the wheel of cars and in the saddle of motorcycles that the computer drives.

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
