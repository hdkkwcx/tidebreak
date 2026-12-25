class_name SkelmarLots
extends LotPlan
## Building lots on Skelmar.

const HERE := {
	&"canal_house": [9.0, 15.0, 12.0, 17.0, 0.0, 0.4, 0.0, 1.4, 3, 6],
	&"tenement": [16.0, 28.0, 13.0, 17.0, 0.0, 0.8, 0.0, 4.0, 4, 6],
	&"arcade": [15.0, 26.0, 14.0, 19.0, 0.0, 0.3, 0.0, 1.0, 3, 5],
	&"motel": [30.0, 44.0, 11.0, 14.0, 7.0, 12.0, 8.0, 18.0, 2, 3],
	&"house": [10.0, 14.0, 9.0, 12.0, 6.0, 9.0, 6.0, 11.0, 1, 2],
	&"farmhouse": [13.0, 18.0, 9.0, 12.0, 12.0, 22.0, 90.0, 190.0, 2, 2],
}
## A real skyline has a few tall ones among many of middling height.
const OFFICE := [28.0, 38.0, 26.0, 34.0, 3.0, 6.0, 9.0, 18.0, 11, 30]
const TALLEST := 38  # floors, 145 m to the roof


const MOST_TOWERS := 19

var _towers := 0


func build() -> void:
	_reserve_decks()
	_reserve(Vector2(BridgeGates.PLAZA, Crossing.EAST.y), Vector2.RIGHT, Vector2(34, 32))  # room round the toll gate
	for i in range(1, SkelmarMap.CANAL.size()):  # the water front of The Cut stays open
		var a := SkelmarMap.at(SkelmarMap.CANAL[i - 1])
		var b := SkelmarMap.at(SkelmarMap.CANAL[i])
		if SkelmarMap.CANAL[i].y > CanalQuay.FROM and SkelmarMap.CANAL[i - 1].y < CanalQuay.UNTIL:
			_reserve((a + b) * 0.5, (b - a).normalized(), Vector2(a.distance_to(b) * 0.5 + 4.0, 29.0))
	for r: int in _map.tunnels:
		Tunnel.plan(_map, r)
	Glassback.reserve(_map)
	SkelmarSites.plan(_map, self)
	PowerLine.plan(_map, self)
	for r in _map.graph.roads.size():
		if _map.graph.roads[r].raised:
			continue
		for side: float in [1.0, -1.0]:
			_front(r, side)
	_yards()
	_paths_and_parking()
	_map.footpaths.append_array(CanalQuay.walks())
	_map = null


## Nobody parks in front of a way in for cars.
func _paths_and_parking() -> void:
	var first := _map.parking.size()  # those before belong to the sites, and parking_mix counts on their places
	super()
	for i in range(_map.parking.size() - 1, first - 1, -1):
		for site in _map.sites:
			var at := site.front.affine_inverse() * _map.parking[i].origin
			if at.z > -14.0 and at.z < 1.0 and site.mouths.any(func(mouth: Vector2) -> bool: return at.x > mouth.x - 3.6 and at.x < mouth.y + 3.6):
				_map.parking.remove_at(i)
				break


## Nothing is built under a raised road.
func _reserve_decks() -> void:
	for r in _map.graph.roads.size():
		var road := _map.graph.roads[r]
		if not road.raised or r in _map.tunnels:
			continue
		for i in range(1, road.points.size()):
			var a := Vector2(road.points[i - 1].x, road.points[i - 1].z)
			var b := Vector2(road.points[i].x, road.points[i].z)
			_reserve((a + b) * 0.5, (b - a).normalized(), Vector2(a.distance_to(b) * 0.5, _map.info[r].reach() + 1.5))


## A second row behind the street fronts: workshops, back houses, stores. It fills the blocks as it does in any old town.
func _yards() -> void:
	const BEHIND := {&"landfall": &"shed", &"cut": &"warehouse", &"court": &"tenement", &"southside": &"tenement", &"mercery": &"block", &"acre": &"shed"}
	for i in _map.lots.size():
		var lot := _map.lots[i]
		if not BEHIND.has(lot.district) or lot.place != &"" or lot.style == &"office" or (lot.district != &"acre" and _random.randf() < 0.4):
			continue
		var style: StringName = BEHIND[lot.district]
		if style == &"tenement" and _random.randf() < 0.3 or style == &"warehouse" and _random.randf() < 0.45:
			style = &"canal_house"
		var shape := _shape_of(style)
		for row in (2 if _random.randf() < 0.4 else 1):
			var width := minf(_random.randf_range(shape[0], shape[1]), lot.width * 1.25)
			var depth := _random.randf_range(shape[2], shape[3])
			if width < shape[0] * 0.7:
				break
			var front := lot.transform
			front.origin += front.basis.z * (lot.depth + _random.randf_range(5.0, 9.0) + row * 24.0)
			var placed := false
			for attempt in 3:
				front.origin.y = _map.height(front.origin.x, front.origin.z) + WorldMap.PAVEMENT_RISE
				if _fits(front, width, depth):
					_add(lot.road, front, width, depth, maxi(_random.randi_range(shape[8], shape[9]) - 1, 1), style, &"")
					placed = true
					break
				width *= 0.85
				depth *= 0.85
			if not placed:
				break


func _shape_of(style: StringName) -> Array:
	return OFFICE if style == &"office" else HERE[style] if HERE.has(style) else SHAPES[style]


func _add(r: int, front: Transform3D, width: float, depth: float, floors: int, style: StringName, place: StringName) -> void:
	if style == &"office":
		_towers += 1
		floors = TALLEST if _towers == 9 else floors
	super(r, front, width, depth, floors, style, place)
	if style == &"house":
		Gardens.plan(_map, self, _map.lots[-1])


func _style(district: StringName, kind: StringName, at: Vector2) -> StringName:
	var roll := _random.randf()
	var p := SkelmarMap.local(at.x, at.y)
	match district:
		&"landfall":
			if kind == &"coast":
				return &""
			if kind == &"haul":
				return &"" if roll < 0.25 else (&"shed" if roll < 0.6 else &"warehouse")
			return &"motel" if roll < 0.35 else (&"block" if roll < 0.55 else (&"warehouse" if roll < 0.75 else &""))
		&"cut":
			if kind == &"coast":
				return &""
			return &"warehouse" if roll < (0.45 if kind == &"haul" else 0.16) else &"canal_house"
		&"mercery":
			if p.y < 215.0 and roll < 0.55 and _towers < MOST_TOWERS:
				return &"office"
			return &"block"
		&"court":
			if kind == &"coast" or kind == &"farm":
				return &""
			return &"arcade" if p.distance_to(SkelmarMap.HILL) < 330.0 or roll < 0.5 else &"tenement"
		&"southside":
			return &"" if kind == &"coast" else (&"tenement" if roll < 0.8 else &"block")
		&"hollin":
			return &"house"
		&"acre":
			return &"farmhouse" if roll < 0.3 else &""
	return &""
