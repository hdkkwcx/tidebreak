extends Node
## Prints a fingerprint of Port Maren's plan, to prove that a change has not moved anything in it.
## `godot --headless --path . res://scenes/plan_print.tscn`


func _ready() -> void:
	var start := Time.get_ticks_msec()
	print("PLAN %s, %d ms" % [fingerprint(WorldMap.create(7)), Time.get_ticks_msec() - start])
	get_tree().quit()


static func fingerprint(map: WorldMap) -> String:
	var lots := []
	for lot in map.lots:
		lots.append([lot.transform, lot.width, lot.depth, lot.floors, lot.style, lot.place, lot.footing, lot.road])
	var roads := []
	for road in map.graph.roads:
		roads.append([road.a, road.b, road.points, road.length])
	return "ground %d roads %d (%d) lots %d (%d) paths %d parking %d" % [hash(map.ground_bytes()), map.graph.roads.size(), hash(roads), lots.size(), hash(lots),
		hash(map.footpaths), hash(map.parking)]
