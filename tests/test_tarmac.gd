extends TestCase
## Whether a place is on the tarmac of a junction. Godot's own check sends a ray from the point to a place outside and counts the edges it
## meets; where that ray runs through a corner of the outline it may count wrongly. So these points are aimed at the corners.

const CLEAR := 0.3  # metres from the edge, so that nobody can argue about the answer
const RAY := Vector2(1.221313, 1.512312)  # where Godot's ray ends, in sizes of the outline beyond its far corner


## By the angle the outline turns round the point: a whole turn, or none.
func _goes_round(line: PackedVector2Array, p: Vector2) -> bool:
	var turned := 0.0
	for i in line.size():
		turned += (line[i] - p).angle_to(line[(i + 1) % line.size()] - p)
	return absf(turned) > PI


func _to_edge(line: PackedVector2Array, p: Vector2) -> float:
	var least := INF
	for i in line.size():
		least = minf(least, Geometry2D.get_closest_point_to_segment(p, line[i], line[(i + 1) % line.size()]).distance_to(p))
	return least


func test_a_junction_knows_what_is_on_it() -> void:
	var map := SkelmarMap.plan(7)
	var builder := RoadBuilder.new(map)
	var inside := 0
	var outside := 0
	var lost := 0
	var made_up := 0
	for j in builder.outlines.size():
		var line := builder.outlines[j]
		if line.size() < 3:
			continue
		var low := line[0]
		var high := line[0]
		for v in line:
			low = low.min(v)
			high = high.max(v)
		var end := high + (high - low) * RAY
		for v in line:
			for step in 24:
				var p := v - (end - v).normalized() * (0.4 + 0.7 * step)
				if _to_edge(line, p) < CLEAR:
					continue
				var is_in := _goes_round(line, p)
				var said := builder.boxes[j].has_point(p) and RoadBuilder.holds(line, p)
				inside += int(is_in)
				outside += int(not is_in)
				lost += int(is_in and not said)
				made_up += int(said and not is_in)
				if is_in and map.covers(map.graph.junctions[j].x, map.graph.junctions[j].z):
					check(builder.is_tarmac(Vector3(p.x, 0.0, p.y)), "no tarmac at %v, %.1f m inside junction %d" % [p, _to_edge(line, p), j])
	print("     %d points inside, %d outside" % [inside, outside])
	check(inside > 5000 and outside > 5000, "too few points to show anything: %d and %d" % [inside, outside])
	check(lost == 0, "%d points on a junction are called outside" % lost)
	check(made_up == 0, "%d points beside a junction are called inside" % made_up)
