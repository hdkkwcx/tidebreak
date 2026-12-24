class_name Crossing
extends RefCounted
## Where the great bridge lies. Each island holds the same road as the last one in its own map, so that the junctions at both ends
## leave an opening for it; Atlas makes them one again, and GreatBridge draws it.

const WEST := Vector3(826, 15.6, -40)  # junction E4 of Port Maren
const EAST := Vector2(2390, -40)  # the first junction of Skelmar
const EAST_HIGH := 8.8  # a little under the bluff there, or the road ashore could not meet it
const DECK := 38.0
const RAMP := 520.0
const NAME := "BRIDGE"  # its far end, among the names of Port Maren


## For Port Maren, once its lots are settled: the bridge must not move a single house.
static func join_west(map: WorldMap) -> int:
	map.names[NAME] = map.graph.add_junction(Vector3(EAST.x, EAST_HIGH, EAST.y))
	var r := _lay(map, map.names["E4"], map.names[NAME])
	var length := map.graph.roads[r].length
	for side: float in [1.0, -1.0]:
		var line := PackedVector3Array()
		for i in 197:
			var edge := map.frontage(r, side, lerpf(map.info[r].trims[0], length - map.info[r].trims[1], i / 196.0))
			line.append(edge.origin - edge.basis.z * map.info[r].pavement * 0.5)
		map.footpaths.append(line)
	return r


static func join_east(map: WorldMap) -> int:
	assert(map.graph.junctions[0].x == EAST.x and map.graph.junctions[0].z == EAST.y)
	return _lay(map, map.graph.add_junction(WEST), 0)


static func _lay(map: WorldMap, a: int, b: int) -> int:
	var from := map.graph.junctions[a]
	var to := map.graph.junctions[b]
	var line := PackedVector3Array()
	for i in 392:
		line.append(from.lerp(to, i / 391.0))
	var r := map.add_road(&"great", a, b, line, DECK, RAMP)
	map.graph.roads[r].district = &"sound"
	map.info[r].apart = true
	map.measure_junction(a)
	map.measure_junction(b)
	map._grade_deck(r)
	map.clear_under(r)
	map.reserve(Vector2(from.x, from.z), Vector2(to.x, to.z), map.info[r].reach() + 3.0)
	return r
