class_name SkelmarStreets
extends StreetPlan
## Lays out the roads of Skelmar in metres from the middle of the island. Every part of it has its own pattern: rings on Court
## Hill, a grid in the Mercery, quays along the Cut, crescents in Hollin Green, long straights in Long Acre.

const HILL_RINGS: Array[float] = [118.0, 245.0, 385.0]
const QUAY := 40.0  # from the middle of the canal to the middle of the street beside it
const CROSSINGS: Array[float] = [-330.0, -140.0, 60.0, 250.0, 440.0, 640.0]  # where streets cross the canal


func build() -> void:
	_landfall()
	_cut()
	_mercery()
	_court_hill()
	_southside()
	_hollin()
	_acre()
	_marsh()
	_shore()
	_mountains()
	_map.names = _ids
	Tarrow.lay_roads(self, _map as SkelmarMap)  # last, so that every other road keeps its number
	for name: String in ["T1", "T2", "T3", "W2", "E2", "G01", "G11", "G21", "G31", "G10", "G20", "G12", "G22", "G13", "G23", "H2:180", "H2:220", "H2:120", "M1", "M2", "M3", "C2", "C3"]:
		_map.graph.signalled[_ids[name]] = true


## Junctions, given in the island's own metres.
func _spots(spots: Dictionary) -> void:
	for name: String in spots:
		var p := SkelmarMap.at(spots[name])
		_ids[name] = _map.graph.add_junction(Vector3(p.x, 0, p.y))


## A road through named junctions and loose points between them.
func _way(kind: StringName, stops: Array) -> void:
	_chain(kind, stops.map(func(stop: Variant) -> Variant: return SkelmarMap.at(stop) if stop is Vector2 else stop))


## A straight raised road between two junctions.
func _deck(kind: StringName, a: String, b: String, high: float, ramp: float) -> void:
	var from := _map.graph.junctions[_ids[a]]
	var to := _map.graph.junctions[_ids[b]]
	var count := maxi(roundi(from.distance_to(to) / 3.0), 4)
	var line := PackedVector3Array()
	for i in count + 1:
		line.append(from.lerp(to, float(i) / count))
	_map.add_road(kind, _ids[a], _ids[b], line, high, ramp)


func _landfall() -> void:
	_spots({"T0": SkelmarMap.BRIDGEHEAD, "T1": Vector2(-1440, 60), "T2": Vector2(-1220, 62), "T3": Vector2(-1010, 60),
		"L1": Vector2(-1420, -120), "L2": Vector2(-1220, -140), "L3": Vector2(-1010, -140), "L4": Vector2(-1210, -330), "L5": Vector2(-1010, -330),
		"S1": Vector2(-1420, 250), "S2": Vector2(-1215, 250), "S3": Vector2(-1010, 250), "S4": Vector2(-1215, 440), "S5": Vector2(-1010, 440), "S6": Vector2(-1370, 440), "S7": Vector2(-1010, 640)})
	_map.fixed[_ids["T0"]] = Crossing.EAST_HIGH
	_way(&"great", ["T0", "T1", "T2", "T3"])
	_way(&"street", ["T1", "L1", "L2", "L3"])
	_way(&"street", ["T2", "L2", "L4", "L5", "L3", "T3"])
	_way(&"haul", ["T1", "S1", "S2", "S3", "T3"])
	_way(&"haul", ["T2", "S2", "S4", "S5", "S3"])
	_way(&"haul", ["S1", "S6", "S4"])
	_way(&"haul", ["S5", "S7"])


func _cut() -> void:
	var rows := ["L5", "L3", "T3", "S3", "S5", "S7"]
	for i in CROSSINGS.size():
		var x := SkelmarMap.canal_x(CROSSINGS[i])
		_spots({"W%d" % i: Vector2(x - QUAY, CROSSINGS[i]), "E%d" % i: Vector2(x + QUAY, CROSSINGS[i])})
	for i in CROSSINGS.size():
		var kind: StringName = [&"lane", &"street", &"avenue", &"street", &"street", &"coast"][i]
		_way(kind if i < 5 else &"haul", [rows[i], "W%d" % i])
		_deck(kind, "W%d" % i, "E%d" % i, 6.1 if i == 2 else 5.9, 24.0)
		if i > 0:
			for bank: String in ["W", "E"]:
				var side := -QUAY if bank == "W" else QUAY
				var half := (CROSSINGS[i - 1] + CROSSINGS[i]) * 0.5
				_way(&"street", [bank + str(i - 1), Vector2(SkelmarMap.canal_x(half) + side, half), bank + str(i)])


func _mercery() -> void:
	var columns := [-440.0, -290.0, -140.0, 10.0]
	var rows := [-90.0, 60.0, 200.0, 340.0]
	for c in 4:
		for r in 4:
			_spots({"G%d%d" % [c, r]: Vector2(columns[c], rows[r]) if c < 3 or r > 0 else _hill(HILL_RINGS[2], 220)})  # the grid's corner lies on the ring road
	for r in 4:
		_way(&"avenue" if r == 1 else &"street", ["G0%d" % r, "G1%d" % r, "G2%d" % r, "G3%d" % r])
	for c in 4:
		_way(&"avenue" if c == 1 else &"street", ["G%d0" % c, "G%d1" % c, "G%d2" % c, "G%d3" % c])
	_way(&"street", ["E1", "G00"])
	_way(&"avenue", ["E2", "G01"])
	_way(&"street", ["E3", "G02"])
	_way(&"street", ["E4", "G03"])


func _court_hill() -> void:
	var stops: Array[Array] = [[0, 90, 180, 270], [0, 60, 120, 180, 240, 300], [0, 40, 80, 120, 180, 220, 280, 320]]
	for ring in 3:
		for degrees: int in stops[ring]:
			if ring == 2 and degrees == 220:
				_ids["H2:220"] = _ids["G30"]
			else:
				_spots({"H%d:%d" % [ring, degrees]: _hill(HILL_RINGS[ring], degrees)})
		for i in stops[ring].size():
			var from: int = stops[ring][i]
			var to: int = stops[ring][(i + 1) % stops[ring].size()]
			var line := PackedVector2Array()
			for s in 33:
				line.append(SkelmarMap.at(_hill(HILL_RINGS[ring], lerpf(from, to if to > from else to + 360, s / 32.0))))
			_road(_ids["H%d:%d" % [ring, from]], _ids["H%d:%d" % [ring, to]], line, [&"street", &"lane", &"avenue"][ring])
	for link: Array in [["H0:0", "H1:0"], ["H0:90", "H1:60"], ["H0:180", "H1:180"], ["H0:270", "H1:300"], ["H1:0", "H2:0"], ["H1:60", "H2:80"], ["H1:120", "H2:120"],
			["H1:180", "H2:180"], ["H1:240", "H2:220"], ["H1:300", "H2:280"]]:
		_way(&"street", link)


static func _hill(radius: float, degrees: float) -> Vector2:
	var a := deg_to_rad(degrees)
	return SkelmarMap.HILL + Vector2(sin(a), -cos(a)) * radius


## The main road goes on east past the foot of the hill, with streets of flats to the south of it.
func _southside() -> void:
	_spots({"M1": Vector2(270, 72), "M2": Vector2(520, 72), "M3": Vector2(770, 62), "C1": Vector2(270, 205), "C2": Vector2(270, 350), "C3": Vector2(520, 350), "C4": Vector2(770, 350),
		"D0": Vector2(-440, 500), "D1": Vector2(-215, 505), "D2": Vector2(10, 505), "D3": Vector2(270, 505), "D4": Vector2(520, 505), "D5": Vector2(770, 505),
		"Y0": Vector2(-440, 655), "Y1": Vector2(-215, 665), "Y2": Vector2(130, 672), "Y3": Vector2(400, 668), "Y4": Vector2(770, 655)})
	_way(&"avenue", ["G31", "M1", "M2", "M3"])
	_way(&"avenue", ["H2:180", "M1"])
	_way(&"street", ["H2:120", Vector2(585, -70), "M2"])
	_way(&"street", ["G32", "C1", "C2"])
	_way(&"street", ["M1", "C1"])
	_way(&"street", ["G33", "C2", "C3", "C4"])
	_way(&"street", ["M2", "C3"])
	_way(&"street", ["M3", "C4", "D5", "Y4"])
	_way(&"lane", ["D0", "D1", "D2", "D3", "D4", "D5"])
	_way(&"street", ["G03", "D0", "Y0"])
	_way(&"lane", ["G13", "D1", "Y1"])
	_way(&"lane", ["G33", "D2", "Y2"])
	_way(&"lane", ["C2", "D3", "Y3"])
	_way(&"street", ["C3", "D4"])
	_way(&"lane", ["D4", "Y3"])
	_way(&"street", ["E5", "Y0", "Y1", "Y2", "Y3", "Y4"])


func _hollin() -> void:
	_spots({"U1": Vector2(950, 190), "U2": Vector2(1130, 230), "U3": Vector2(1190, 400), "U4": Vector2(1120, 560), "U5": Vector2(940, 600), "U6": Vector2(890, 420), "U7": Vector2(1040, 390)})
	_way(&"lane", ["C4", Vector2(850, 280), "U1", Vector2(1045, 185), "U2", Vector2(1180, 305), "U3", Vector2(1185, 490), "U4", Vector2(1035, 610), "U5", Vector2(860, 585), "D5"])
	_way(&"lane", ["U1", Vector2(890, 300), "U6", Vector2(890, 520), "U5"])
	_way(&"lane", ["U6", Vector2(960, 385), "U7", Vector2(1110, 385), "U3"])
	_way(&"lane", ["U2", Vector2(1065, 310), "U7", Vector2(1055, 480), "U4"])


func _acre() -> void:
	_spots({"A1": Vector2(1010, 20), "A2": Vector2(1330, 0), "A3": Vector2(1520, -20), "F1": Vector2(1010, -330), "F2": Vector2(1010, -640), "F3": Vector2(1330, -330), "F4": Vector2(1330, -620),
		"F5": Vector2(1330, 330), "F6": Vector2(1330, 640)})
	_way(&"coast", ["M3", "A1", "A2", "A3"])
	_way(&"farm", ["A1", "F1", "F2", "F4"])
	_way(&"farm", ["A2", "F3", "F4"])
	_way(&"farm", ["A2", "F5", "F6"])
	_way(&"farm", ["U3", "F5"])
	_way(&"farm", ["H2:80", Vector2(820, -400), "F1"])
	_way(&"farm", ["Y4", Vector2(960, 680), Vector2(1160, 670), "F6"])
	_way(&"farm", ["A1", "U1"])


## Causeways through the marsh. The tide comes over them.
func _marsh() -> void:
	_spots({"X1": Vector2(-250, 1080), "X2": Vector2(130, 1120), "X3": Vector2(520, 1090), "X4": Vector2(880, 1010), "X5": Vector2(330, 910), "X6": Vector2(-60, 890)})
	_way(&"farm", ["Y1", Vector2(-190, 780), "X6", "X1"])
	_way(&"farm", ["X6", "X2"])
	_way(&"farm", ["Y3", Vector2(390, 790), "X5", "X2"])
	_way(&"farm", ["X5", "X3"])
	_way(&"coast", ["X1", "X2", "X3", "X4"])


## One road all the way round, inside the shore.
func _shore() -> void:
	_spots({"K1": Vector2(-1290, -400), "K2": Vector2(-1080, -590), "K3": Vector2(-905, -640), "K4": Vector2(-725, -680), "K5": Vector2(-560, -880), "K6": Vector2(-340, -1130), "K7": Vector2(-20, -1300),
		"K8": Vector2(380, -1375), "K9": Vector2(790, -1290), "K10": Vector2(1100, -1050), "K11": Vector2(1330, -800), "K12": Vector2(1470, -400), "K13": Vector2(1470, 380),
		"K14": Vector2(1230, 850), "Z1": Vector2(-1290, 660), "Z2": Vector2(-1060, 900), "Z3": Vector2(-800, 1050), "Z4": Vector2(-660, 1070), "Z5": Vector2(-500, 1080)})
	_way(&"coast", ["L1", "K1", "K2", "K3"])
	_deck(&"coast", "K3", "K4", 11.0, 60.0)
	_way(&"coast", ["K4", "K5", "K6", "K7", "K8", "K9", "K10", "K11", "K12", "A3", "K13", "K14", "X4"])
	_way(&"coast", ["K14", "F6"])
	_way(&"coast", ["K11", "F4"])
	_way(&"coast", ["L4", "K2"])
	_way(&"street", ["E0", Vector2(-600, -450), "K4"])
	_way(&"coast", ["S6", "Z1", "Z2", "Z3", "Z4"])
	_deck(&"coast", "Z4", "Z5", 6.4, 40.0)
	_way(&"coast", ["Z5", "X1"])
	_way(&"coast", ["Z5", Vector2(-530, 860), "Y0"])
	_way(&"street", ["G00", Vector2(-420, -230), "H2:280"])


## Hairpins from the top of the town to the pass, a road by the dam, and a way down to the north shore.
func _mountains() -> void:
	_spots({"P1": Vector2(120, -930), "P2": Vector2(60, -1140), "P3": Vector2(560, -860), "V1": Vector2(330, -830), "V2": Vector2(352, -868), "V3": Vector2(380, -1343), "Q1": Vector2(800, -790), "Q2": Vector2(858, -892)})
	_way(&"coast", ["H2:0", "V1", Vector2(240, -870), "P1"])
	_way(&"coast", ["P1", Vector2(30, -900), Vector2(-40, -950), Vector2(40, -1000), Vector2(120, -1010), Vector2(130, -1060), Vector2(50, -1070), Vector2(10, -1110), "P2"])
	_way(&"coast", ["P2", Vector2(100, -1190), Vector2(40, -1230), "K7"])
	_way(&"coast", ["H2:40", "P3", "Q1", Vector2(920, -740), "F2"])
	_map.fixed[_ids["Q2"]] = Glassback.CREST
	_way(&"farm", ["Q1", Vector2(885, -798), Vector2(962, -832), Vector2(955, -910), Vector2(908, -930), "Q2"])
	_way(&"coast", ["V1", "V2"])
	_way(&"coast", ["V3", "K8"])
	var from := _map.graph.junctions[_ids["V2"]]
	var to := _map.graph.junctions[_ids["V3"]]
	var line := PackedVector3Array()
	var count := roundi(from.distance_to(to) / WorldMap.STEP)
	for i in count + 1:
		line.append(from.lerp(to, float(i) / count))
	_map.tunnels.append(_map.add_road(&"coast", _ids["V2"], _ids["V3"], line, NAN, 60.0, true))
	_map.info[_map.tunnels[-1]].tunnel = true
	_way(&"coast", ["H2:320", Vector2(-150, -770), Vector2(-340, -830), "K5"])
