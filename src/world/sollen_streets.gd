class_name SollenStreets
extends StreetPlan
## The roads of the air base. The first junction is the gate, where the way from Skelmar ends.


func build() -> void:
	for spot: Array in [["GATE", SollenMap.GATE], ["M0", Vector2(-190, -20)], ["N1", Vector2(-190, -640)], ["S1", Vector2(-190, 300)], ["S2", Vector2(-190, 700)],
			["W1", Vector2(-395, -400)], ["W2", Vector2(-395, 330)], ["H1", Vector2(-385, 640)], ["R1", Vector2(-318, 868)],
			["P1", Vector2(190, -1105)], ["P2", Vector2(330, 0)], ["P3", Vector2(190, 1105)]]:
		var p := SollenMap.at(spot[1])
		_ids[spot[0]] = _map.graph.add_junction(Vector3(p.x, 0, p.y))
	_map.fixed[_ids["GATE"]] = SollenMap.LEVEL
	_way(&"haul", ["GATE", "M0"])
	_way(&"haul", ["N1", "M0", "S1", "S2"])
	_way(&"haul", ["GATE", "W1", Vector2(-330, -560), "N1"])
	_way(&"haul", ["GATE", "W2", "S1"])
	_way(&"haul", ["W2", "H1", "S2"])
	_way(&"farm", ["S2", Vector2(-215, 830), "R1"])
	# Round the runway, clear of both its ends.
	_way(&"farm", ["N1", Vector2(-120, -900), Vector2(20, -1070), "P1", Vector2(320, -960), "P2", Vector2(320, 960), "P3", Vector2(20, 1070), Vector2(-110, 900), "S2"])
	_map.names = _ids


func _way(kind: StringName, stops: Array) -> void:
	_chain(kind, stops.map(func(stop: Variant) -> Variant: return SollenMap.at(stop) if stop is Vector2 else stop))
