class_name OverpassMap
extends WorldMap
## A flat proving ground 512 m wide with one road carried over another, to try out roads on two levels.

const LEVEL := 4.0
const DECK := 11.4


static func build() -> OverpassMap:
	var map := OverpassMap.new()
	map.seed = 3
	map.low = Vector2(-256, -256)
	map.samples = 129
	var spots := {"N": Vector2(0, -190), "E": Vector2(190, 0), "S": Vector2(0, 190), "W": Vector2(-190, 0),
		"NE": Vector2(190, -190), "SE": Vector2(190, 190), "SW": Vector2(-190, 190), "NW": Vector2(-190, -190)}
	for name: String in spots:
		map.names[name] = map.graph.add_junction(Vector3(spots[name].x, 0, spots[name].y))
	for pair: Array in [["N", "NE"], ["NE", "E"], ["E", "SE"], ["SE", "S"], ["S", "SW"], ["SW", "W"], ["W", "NW"], ["NW", "N"], ["W", "E"]]:
		map.lay(&"street", spots[pair[0]], spots[pair[1]], pair[0], pair[1])
	map.lay(&"street", spots.N, spots.S, "N", "S", DECK, 105.0)
	map.shape()
	map._lot_plan = LotPlan.new(map)
	map._lot_plan._paths_and_parking()
	map.places[&"boatyard"] = map.frontage(map.road_between("W", "E"), 1.0, 60.0)
	return map


## A straight road between two named junctions, raised if it has a deck.
func lay(kind: StringName, from: Vector2, to: Vector2, a: String, b: String, deck := NAN, ramp := 60.0) -> int:
	var line := PackedVector3Array()
	var count := maxi(roundi(from.distance_to(to) / STEP), 2)
	for i in count + 1:
		var p := from.lerp(to, float(i) / count)
		line.append(Vector3(p.x, 0, p.y))
	return add_road(kind, names[a], names[b], line, deck, ramp)


func natural_height(_x: float, _z: float) -> float:
	return LEVEL


func district_at(_position: Vector3) -> StringName:
	return &"terraces"


func coast_distance(_p: Vector2) -> Vector2:
	return Vector2(400, 400)
