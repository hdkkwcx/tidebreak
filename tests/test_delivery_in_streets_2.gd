extends DeliveryCase
## Cars sent for from a spread of streets in Port Maren, part 2 of 2.


func test_cars_find_their_way_along_the_streets() -> void:
	save = "user://test_delivery_streets_2.save"
	await _deliver_to(_streets, 1, 2)
