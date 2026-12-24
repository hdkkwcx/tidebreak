extends DeliveryCase
## Cars sent for from a spread of streets in Port Maren, part 1 of 2.


func test_cars_find_their_way_along_the_streets() -> void:
	save = "user://test_delivery_streets.save"
	await _deliver_to(_streets, 0, 2)
