extends DeliveryCase
## Cars sent for from every named place in Port Maren, part 3 of 3.


func test_cars_find_their_way_to_every_place() -> void:
	save = "user://test_delivery_places_3.save"
	await _deliver_to(_places, 2, 3)
