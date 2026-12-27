class_name DealerCase
extends PlaceCase
## Copperline Motors at noon, with money in her pocket.

const PLACE := &"car_dealer"

var _dealer: CarDealer
var _door: Transform3D


func _noon(money := 200000) -> Game:
	var world := await _open()
	world.day.hour = 12.0
	_door = await _enter(PLACE)
	await physics_frames(120)  # the cars are put there one after the other
	_dealer = world.game.town.part(CarDealer)
	world.game.profile.money = money
	return world.game


## Until a car is at the kerb, or gone from it, and the curtain is up.
func _settle() -> void:
	for i in 40:
		await physics_frames(10)
		if not _world.game.town.is_busy():
			break
	await physics_frames(40)


func _free_garage() -> void:
	for car in get_tree().get_nodes_in_group("cars"):
		if not CarDelivery.bay_of(car).is_empty():
			car.free()
	_world.game.profile.garage.clear()
