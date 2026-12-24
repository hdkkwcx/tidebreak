extends DeliveryCase
## Cars sent for from every named place in Port Maren, part 2 of 3.


func test_cars_find_their_way_to_every_place() -> void:
	save = "user://test_delivery_places_2.save"
	await _deliver_to(_places, 1, 3)
