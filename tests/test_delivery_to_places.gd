extends DeliveryCase
## Cars sent for from every named place in Port Maren.


func test_cars_find_their_way_to_every_place() -> void:
	save = "user://test_delivery_places.save"
	await _deliver_to(func(game: Game) -> Dictionary:
		var spots := {}
		for place in game.places:
			spots[place] = game.places[place] * Story.STAND
		return spots)
