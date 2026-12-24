class_name StreetPlan
extends RefCounted
## Lays out the streets of Port Maren in plan. Streets ring the bay like seats in a theatre; slanted links climb
## between them; a coast road loops the island and a switchback crosses the ridge.

const RINGS: Array[float] = [300.0, 382.0, 464.0, 546.0, 628.0, 712.0]

var _map: WorldMap
var _ids: Dictionary[String, int] = {}


func _init(map: WorldMap) -> void:
	_map = map


func build() -> void:
	_rings()
	_climbs()
	_docks_and_ashworks()
	_coast()
	_ridge_and_north()
	_map.names = _ids
	for name: String in ["0:-86", "0:-32", "0:18", "0:44", "0:70", "0:98", "1:22", "1:40", "1:58", "1:78", "2:40", "2:78", "3:22", "3:40",
			"3:58", "3:78", "4:40", "4:58"]:
		_map.graph.signalled[_ids[name]] = true


func _rings() -> void:
	_ring(0, [-112, -86, -58, -32, -8, 18, 44, 70, 98], &"avenue")
	_ring(1, [-62, -44, -20, 4, 22], &"street")
	_ring(1, [22, 40, 58, 78, 98], &"street")
	_ring(2, [-62, -34, -10, 10, 22], &"lane")
	_ring(2, [22, 40, 58], &"street")
	_ring(2, [78, 98], &"street")
	_ring(3, [-62, -46, -22, 2, 22], &"street")
	_ring(3, [22, 40, 58, 78, 98], &"avenue")
	_ring(4, [-62, -36, -12, 8, 22], &"lane")
	_ring(4, [22, 40, 58, 78], &"street")
	_ring(5, [-62, -44, -16, 6, 24], &"street")
	_ring(5, [24, 42, 62], &"street")


func _climbs() -> void:
	for link: Array in [
			[0, -58, -62], [0, -32, -44], [0, -8, -20], [0, 18, 22],
			[1, -62, -62], [1, -44, -34], [1, -20, -10], [1, 4, 10], [1, 22, 22],
			[2, -62, -62], [2, -34, -46], [2, -10, -22], [2, 10, 2], [2, 22, 22],
			[3, -62, -62], [3, -46, -36], [3, -22, -12], [3, 2, 8], [3, 22, 22],
			[4, -62, -62], [4, -36, -44], [4, -12, -16], [4, 8, 6], [4, 22, 24]]:
		_link(link[0], link[1], link[2], &"street" if link[1] in [22, 18] else &"lane")
	for link: Array in [[0, 44, 40], [1, 40, 40], [2, 40, 40], [3, 40, 40], [4, 40, 42],
			[0, 70, 78], [1, 78, 78], [2, 78, 78], [3, 78, 78], [1, 58, 58], [2, 58, 58], [3, 58, 58], [4, 58, 62], [0, 98, 98], [1, 98, 98], [2, 98, 98]]:
		_link(link[0], link[1], link[2], &"avenue" if link[1] == 40 or link[2] == 40 else &"street")


func _docks_and_ashworks() -> void:
	_place({"D1": Vector2(-240, 812), "D2": Vector2(-372, 822), "D3": Vector2(-498, 722), "D4": Vector2(-452, 596), "D5": Vector2(-356, 706),
		"A1": Vector2(-606, 596), "A2": Vector2(-742, 462), "A3": Vector2(-592, 428), "A4": Vector2(-428, 486), "A5": Vector2(-694, 322),
		"A6": Vector2(-700, 152), "A8": Vector2(-846, 132)})
	_chain(&"haul", ["0:-112", "D1", "D2", "D3", "D4", "0:-86"])
	_chain(&"haul", ["0:-112", "D5", "D4"])
	_chain(&"haul", ["D5", "D2"])
	_chain(&"haul", ["1:-62", "A4", "A3", "A2"])
	_chain(&"haul", ["D4", "A4"])
	_chain(&"haul", ["D3", Vector2(-568, 684), "A1", "A3"])
	_chain(&"haul", ["A3", "A5", "A6", "A8"])
	_chain(&"haul", ["A2", "A5"])
	_chain(&"haul", ["A6", Vector2(-648, 160), Vector2(-604, 206), "5:-62"])


func _coast() -> void:
	_place({"C2": Vector2(-848, -120), "C3": Vector2(-772, -372), "C4": Vector2(-640, -570), "N1": Vector2(-468, -726),
		"N2": Vector2(-262, -806), "N3": Vector2(-40, -832), "N4": Vector2(186, -826), "N5": Vector2(394, -770), "E1": Vector2(590, -642),
		"E2": Vector2(724, -480), "E3": Vector2(806, -270), "E4": Vector2(826, -40), "E5": Vector2(792, 176), "L1": Vector2(452, 772)})
	_chain(&"coast", ["A1", Vector2(-688, 562), "A2", Vector2(-812, 310), "A8", "C2", Vector2(-826, -250), "C3", "C4", "N1", "N2", "N3", "N4", "N5",
		"E1", "E2", Vector2(780, -380), "E3", "E4", "E5", "5:62"])
	_chain(&"coast", ["4:78", Vector2(676, 582), Vector2(646, 646), "3:98", Vector2(540, 742), "L1", Vector2(372, 730), "0:98"])


func _ridge_and_north() -> void:
	_place({"K1": Vector2(22, -372), "K2": Vector2(-210, -226), "M1": Vector2(516, -190), "V1": Vector2(-152, -690), "V2": Vector2(44, -668),
		"V3": Vector2(236, -690), "V4": Vector2(446, -560), "V5": Vector2(-338, -628)})
	_chain(&"coast", ["5:-16", Vector2(-92, -146), Vector2(-10, -168), Vector2(44, -208), Vector2(24, -262), Vector2(-24, -300), "K1"])
	_chain(&"coast", ["5:-44", Vector2(-500, 24), Vector2(-478, -62), Vector2(-380, -84), Vector2(-340, -132), Vector2(-398, -176), Vector2(-370, -232), Vector2(-290, -244), "K2"])
	_chain(&"coast", ["K2", Vector2(-160, -292), Vector2(-76, -354), "K1"])
	_chain(&"coast", ["K1", Vector2(96, -400), Vector2(140, -444), Vector2(92, -486), Vector2(4, -478), Vector2(-46, -516), Vector2(-14, -566), Vector2(60, -580), Vector2(84, -622), "V2"])
	_chain(&"coast", ["5:24", Vector2(414, -132), "M1", Vector2(660, -250), "E3"])
	_chain(&"coast", ["M1", Vector2(540, -300), Vector2(494, -420), "V4"])
	_chain(&"street", ["M1", Vector2(530, -60), "5:42"])
	_chain(&"lane", ["N1", "V5", "V1", "V2", "V3", "V4", "E1"])
	_chain(&"lane", ["V5", Vector2(-318, -720), "N2"])
	_chain(&"lane", ["V1", Vector2(-120, -768), "N3"])
	_chain(&"lane", ["V3", Vector2(196, -752), "N4"])


func _place(spots: Dictionary) -> void:
	for name: String in spots:
		_ids[name] = _map.graph.add_junction(Vector3(spots[name].x, 0, spots[name].y))


func _ring_junction(ring: int, degrees: int) -> int:
	var name := "%d:%d" % [ring, degrees]
	if not _ids.has(name):
		_place({name: WorldMap.polar(RINGS[ring], degrees)})
	return _ids[name]


func _ring(ring: int, stops: Array, kind: StringName) -> void:
	for i in stops.size() - 1:
		var line := PackedVector2Array()
		for s in 33:
			line.append(WorldMap.polar(RINGS[ring], lerpf(stops[i], stops[i + 1], s / 32.0)))
		_road(_ring_junction(ring, stops[i]), _ring_junction(ring, stops[i + 1]), line, kind)


## Climbs one ring, leaving and arriving square to it and slanting in between.
func _link(ring: int, from: int, to: int, kind: StringName) -> void:
	var line := PackedVector2Array()
	for s in 33:
		var t := s / 32.0
		line.append(WorldMap.polar(lerpf(RINGS[ring], RINGS[ring + 1], t), lerpf(from, to, lerpf(t, smoothstep(0.0, 1.0, t), 0.75))))
	_road(_ring_junction(ring, from), _ring_junction(ring + 1, to), line, kind)


## A smooth curve through named junctions and loose points; becomes one road per pair of junctions.
func _chain(kind: StringName, stops: Array) -> void:
	var points := PackedVector2Array()
	for stop: Variant in stops:
		if stop is String:
			var at := _map.graph.junctions[_ids[stop]]
			points.append(Vector2(at.x, at.z))
		else:
			points.append(stop)
	points.insert(0, points[0] * 2.0 - points[1])
	points.append(points[points.size() - 1] * 2.0 - points[points.size() - 2])
	var line := PackedVector2Array([points[1]])
	var from := _ids[stops[0]]
	for i in range(1, stops.size()):
		var a := points[i]
		var b := points[i + 1]
		# Centripetal spacing keeps the curve free of loops where stops are uneven.
		var d0 := sqrt(points[i - 1].distance_to(a))
		var d1 := sqrt(a.distance_to(b))
		var d2 := sqrt(b.distance_to(points[i + 2]))
		var m1 := (a - points[i - 1]) / d0 - (b - points[i - 1]) / (d0 + d1) + (b - a) / d1
		var m2 := (b - a) / d1 - (points[i + 2] - a) / (d1 + d2) + (points[i + 2] - b) / d2
		for s in range(1, 25):
			line.append(_hermite(a, b, m1 * d1, m2 * d1, s / 24.0))
		if stops[i] is String:
			_road(from, _ids[stops[i]], line, kind)
			from = _ids[stops[i]]
			line = PackedVector2Array([b])


static func _hermite(a: Vector2, b: Vector2, ta: Vector2, tb: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return a * (2.0 * t3 - 3.0 * t2 + 1.0) + ta * (t3 - 2.0 * t2 + t) + b * (3.0 * t2 - 2.0 * t3) + tb * (t3 - t2)


func _road(a: int, b: int, line: PackedVector2Array, kind: StringName) -> void:
	var total := 0.0
	for i in range(1, line.size()):
		total += line[i].distance_to(line[i - 1])
	var count := maxi(roundi(total / WorldMap.STEP), 4)
	var points := PackedVector3Array()
	var at := 0
	var passed := 0.0
	for i in count + 1:
		var want := total * i / count
		while at < line.size() - 2 and passed + line[at].distance_to(line[at + 1]) < want:
			passed += line[at].distance_to(line[at + 1])
			at += 1
		var p := line[at].lerp(line[at + 1], clampf((want - passed) / line[at].distance_to(line[at + 1]), 0.0, 1.0))
		points.append(Vector3(p.x, 0, p.y))
	points[0] = _map.graph.junctions[a]
	points[count] = _map.graph.junctions[b]
	var values: Array = WorldMap.KINDS[kind]
	var road := RoadGraph.Road.new()
	road.a = a
	road.b = b
	road.points = points
	road.lanes = values[0]
	road.lane_width = values[1]
	road.speed_limit = values[4]
	road.district = _map.district_at(points[count / 2])
	_map.graph.add_road(road)
	var facts := WorldMap.RoadInfo.new()
	facts.kind = kind
	facts.pavement = values[2]
	facts.parking = values[3]
	facts.half_width = road.lanes * road.lane_width + (2.3 if facts.parking else 0.35)
	_map.info.append(facts)
