class_name Occupant
extends RefCounted
## People seen at the wheel of cars that the computer drives.


## Sits a character in the driver's seat for show. The car's `driver` stays free, so the player can still take it.
static func seat(car: Car, person: CharacterModel) -> void:
	person.name = "Occupant"
	car.add_child(person)
	person.transform = car.global_transform.affine_inverse() * car.seat_transform()
	person.play(&"Driving", 0.0)
	DriverPose.seat_in(car, person)


static func of(car: Car) -> CharacterModel:
	return car.get_node_or_null("Occupant") as CharacterModel


## Takes the character out and returns it, or null if the seat was empty.
static func remove(car: Car) -> CharacterModel:
	var person := of(car)
	if person:
		car.remove_child(person)
		for pose in person.find_children("*", "DriverPose", true, false):
			pose.free()
	return person
