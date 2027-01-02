class_name RoadBuilder
extends RefCounted
## Turns the road graph into carriageways, kerbs, pavements and junction surfaces, sorted by chunk.

const KERB := 0.28
const DECK := 0.0
const PARKED := 0.2
const CROSSED := 0.4
const PARKED_CROSSED := 0.5
const BARE := 0.6
const KERBSTONE := 0.7
const PAVED := 0.8
const COBBLED := 0.9
const GRAVEL := 1.0
const LAMP_SPACING := 30.0

## A road between its junction surfaces.
class Strip:
	var road: int
	var centre := PackedVector3Array()
	var right := PackedVector3Array()
	var at := PackedFloat32Array()  # metres from junction a
	var out: float  # carriageway half width
	var pavement: float
	var rise: float
	var chunks: Array[Vector2i] = []  # one per segment

var map: WorldMap
var strips: Array[Strip] = []
var by_chunk: Dictionary[Vector2i, Array] = {}  # chunk -> [[strip, first segment, last segment + 1], ...]
var junctions_by_chunk: Dictionary[Vector2i, PackedInt32Array] = {}
var outlines: Array[PackedVector2Array] = []  # the tarmac of every junction
var boxes: Array[Rect2] = []  # round each of them


func _init(from: WorldMap) -> void:
	map = from
	for r in map.graph.roads.size():
		strips.append(_strip(r))
	for strip in strips:
		if map.info[strip.road].apart:
			continue
		var first := 0
		for i in strip.chunks.size():
			if i + 1 == strip.chunks.size() or strip.chunks[i + 1] != strip.chunks[first]:
				by_chunk.get_or_add(strip.chunks[first], []).append([strip, first, i + 1])
				first = i + 1
	for j in map.graph.junctions.size():
		var key := map.chunk_of(map.graph.junctions[j])
		var list: PackedInt32Array = junctions_by_chunk.get(key, PackedInt32Array())
		if map.covers(map.graph.junctions[j].x, map.graph.junctions[j].z):
			list.append(j)
			junctions_by_chunk[key] = list
		var outline := PackedVector2Array()
		for p in _ring(j, Vector3.ZERO):
			outline.append(Vector2(p.x, p.z))
		outlines.append(outline)
		var box := Rect2(outline[0] if not outline.is_empty() else Vector2.ZERO, Vector2.ZERO)
		for p in outline:
			box = box.expand(p)
		boxes.append(box.grow(0.01))


func _strip(r: int) -> Strip:
	var road := map.graph.roads[r]
	var facts := map.info[r]
	var strip := Strip.new()
	strip.road = r
	strip.out = facts.half_width
	strip.pavement = maxf(facts.pavement, WorldMap.VERGE)
	strip.rise = WorldMap.PAVEMENT_RISE if facts.pavement > 0.0 else 0.0
	var from := facts.trims[0]
	var to := road.length - facts.trims[1]
	var travelled := 0.0
	for i in road.points.size():
		if i > 0:
			var before := travelled
			travelled += road.points[i].distance_to(road.points[i - 1])
			for cut: float in [from, to]:
				if cut > before and cut <= travelled:
					strip.centre.append(road.points[i - 1].lerp(road.points[i], (cut - before) / (travelled - before)))
					strip.at.append(cut)
		if travelled > from + 0.5 and travelled < to - 0.5:
			strip.centre.append(road.points[i])
			strip.at.append(travelled)
	for i in strip.centre.size():
		var ahead := strip.centre[mini(i + 1, strip.centre.size() - 1)] - strip.centre[maxi(i - 1, 0)]
		ahead.y = 0.0
		strip.right.append(ahead.cross(Vector3.UP).normalized())
	for i in strip.centre.size() - 1:
		strip.chunks.append(map.chunk_of((strip.centre[i] + strip.centre[i + 1]) * 0.5))
	return strip


## The kerb line round a junction, clockwise.
func _ring(j: int, origin: Vector3) -> PackedVector3Array:
	var arms: Array = map.arms[j]
	var ring := PackedVector3Array()
	for i in arms.size():
		var one := _mouth(arms[i], origin)
		var two := _mouth(arms[(i + 1) % arms.size()], origin)
		ring.append(one.left)
		ring.append_array(_bend(one.right, one.direction, two.left, two.direction))
	return ring


## Whether an outline goes round a point. `Geometry2D.is_point_in_polygon` is wrong now and then, in both directions: its ray to a place
## outside may run through a corner, which then counts twice or not at all. Here every corner lies clearly above or below the point.
static func holds(outline: PackedVector2Array, p: Vector2) -> bool:
	var inside := false
	if outline.is_empty():
		return false
	var a := outline[outline.size() - 1]
	for b in outline:
		if (b.y > p.y) != (a.y > p.y) and p.x < (a.x - b.x) * (p.y - b.y) / (a.y - b.y) + b.x:
			inside = not inside
		a = b
	return inside


## True where cars drive. A negative margin forgives things that just touch the kerb.
func is_tarmac(at: Vector3, margin := 0.0) -> bool:
	var p := Vector2(at.x, at.z)
	var here := map.chunk_of(at)
	for x in range(here.x - 1, here.x + 2):
		for y in range(here.y - 1, here.y + 2):
			var key := Vector2i(x, y)
			for j in junctions_by_chunk.get(key, PackedInt32Array()):
				if boxes[j].has_point(p) and holds(outlines[j], p):
					return true
			for piece: Array in by_chunk.get(key, []):
				var strip: Strip = piece[0]
				for i in range(piece[1], piece[2]):
					var a := strip.centre[i]
					var b := strip.centre[i + 1]
					if Geometry2D.get_closest_point_to_segment(p, Vector2(a.x, a.z), Vector2(b.x, b.z)).distance_to(p) < strip.out + margin:
						return true
	return false


## True if a thing of this size, standing here, keeps all four corners off the road.
func is_off_road(at: Transform3D, size: Vector3) -> bool:
	var turn := at.basis.orthonormalized()
	for corner: Vector2 in [Vector2.ZERO, Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		if is_tarmac(at.origin + turn * Vector3(corner.x * size.x, 0, corner.y * size.z), -0.1):
			return false
	return true


func has_crossing(j: int) -> bool:
	return map.graph.signalled[j] or (map.graph.links[j].size() > 2 and map.district_at(map.graph.junctions[j]) in [&"exchange", &"mercery"])


## Adds everything in a chunk. origin is the chunk corner. solid false skips kerbs, for the far version.
func build(key: Vector2i, origin: Vector3, batch: MeshBatch, detail: bool) -> void:
	for piece: Array in by_chunk.get(key, []):
		_road(piece[0], piece[1], piece[2], origin, batch, detail)
	for j in junctions_by_chunk.get(key, PackedInt32Array()):
		_junction(j, origin, batch, detail)


func _shade(road: RoadGraph.Road, facts: WorldMap.RoadInfo, kind: float) -> Color:
	return Color(road.lanes / 8.0, road.lane_width / 8.0, facts.half_width / 16.0, kind)


func _surface_kind(j_or_road_district: StringName, raised: bool) -> float:
	if not raised:
		return GRAVEL
	return COBBLED if j_or_road_district in [&"terraces", &"harbour", &"cut", &"court"] else PAVED


func _road(strip: Strip, first: int, end: int, origin: Vector3, batch: MeshBatch, detail: bool) -> void:
	var road := map.graph.roads[strip.road]
	var facts := map.info[strip.road]
	var cross_a := has_crossing(road.a)
	var cross_b := has_crossing(road.b)
	var kind := (PARKED_CROSSED if facts.parking else CROSSED) if cross_a or cross_b else (PARKED if facts.parking else DECK)
	var deck := _shade(road, facts, kind)
	var walk := Color(0, 0, 0, _surface_kind(road.district, strip.rise > 0.0))
	var stone := Color(0, 0, 0, KERBSTONE)
	var last_at := strip.at[strip.at.size() - 1]
	var begin := strip.at[0]
	for i in range(first, end):
		var a := strip.centre[i] - origin
		var b := strip.centre[i + 1] - origin
		var ra := strip.right[i]
		var rb := strip.right[i + 1]
		var va := strip.at[i] - begin - 11.0
		var vb := strip.at[i + 1] - begin - 11.0
		var ends_a := Vector2(strip.at[i] - begin + (0.0 if cross_a else 1000.0), last_at - strip.at[i] + (0.0 if cross_b else 1000.0))
		var ends_b := Vector2(strip.at[i + 1] - begin + (0.0 if cross_a else 1000.0), last_at - strip.at[i + 1] + (0.0 if cross_b else 1000.0))
		var w := strip.out
		batch.quad(a - ra * w, a + ra * w, b + rb * w, b - rb * w, deck, Vector2(-w, va), Vector2(w, va), Vector2(w, vb), Vector2(-w, vb))
		batch.uv2s.append_array([ends_a, ends_a, ends_b, ends_b])
		var far := w + strip.pavement
		for side: float in [1.0, -1.0]:
			var pa := a + ra * w * side
			var pb := b + rb * w * side
			var qa := a + ra * far * side
			var qb := b + rb * far * side
			_edge(batch, pa, pb, qa, qb, strip.rise, strip.rise, strip.pavement, strip.pavement, va, vb, walk, stone, side < 0.0, detail)


## One stretch of kerb and pavement from the kerb line p to the outer line q, running from a to b.
func _edge(batch: MeshBatch, pa: Vector3, pb: Vector3, qa: Vector3, qb: Vector3, rise_a: float, rise_b: float, wide_a: float, wide_b: float,
		va: float, vb: float, walk: Color, stone: Color, flip: bool, detail: bool) -> void:
	var ua := Vector3.UP * rise_a
	var ub := Vector3.UP * rise_b
	var zero := Vector2(1000, 1000)
	var add := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color, ta: Vector2, tb: Vector2, tc: Vector2, td: Vector2) -> void:
		if flip:
			batch.quad(b, a, d, c, colour, tb, ta, td, tc)
		else:
			batch.quad(a, b, c, d, colour, ta, tb, tc, td)
		batch.uv2s.append_array([zero, zero, zero, zero])
	if rise_a + rise_b < 0.01:
		# Gravel verge, dipping just below the carriageway so the two never fight.
		add.call(pa - Vector3.UP * 0.01, qa - Vector3.UP * 0.03, qb - Vector3.UP * 0.03, pb - Vector3.UP * 0.01, walk,
				Vector2(0, va), Vector2(wide_a, va), Vector2(wide_b, vb), Vector2(0, vb))
	elif detail:
		var ka := pa.lerp(qa, KERB / wide_a) + ua
		var kb := pb.lerp(qb, KERB / wide_b) + ub
		add.call(pa, pa + ua, pb + ub, pb, stone, Vector2(0, va), Vector2(0.14, va), Vector2(0.14, vb), Vector2(0, vb))
		add.call(pa + ua, ka, kb, pb + ub, stone, Vector2(0.14, va), Vector2(0.42, va), Vector2(0.42, vb), Vector2(0.14, vb))
		add.call(ka, qa + ua, qb + ub, kb, walk, Vector2(KERB, va), Vector2(wide_a, va), Vector2(wide_b, vb), Vector2(KERB, vb))
	else:
		add.call(pa + ua, qa + ua, qb + ub, pb + ub, walk, Vector2(0, va), Vector2(wide_a, va), Vector2(wide_b, vb), Vector2(0, vb))
	if detail:
		add.call(qa + ua, qa - Vector3.UP * 0.7, qb - Vector3.UP * 0.7, qb + ub, stone, Vector2(0, va), Vector2(0.7, va), Vector2(0.7, vb), Vector2(0, vb))


func _junction(j: int, origin: Vector3, batch: MeshBatch, detail: bool) -> void:
	var arms: Array = map.arms[j]
	var middle := map.graph.junctions[j] - origin
	var bare := Color(0, 0, 0, BARE)
	var stone := Color(0, 0, 0, KERBSTONE)
	var walk := Color(0, 0, 0, _surface_kind(map.district_at(map.graph.junctions[j]), true))
	var gravel := Color(0, 0, 0, GRAVEL)
	var ring := PackedVector3Array()
	for i in arms.size():
		var one := _mouth(arms[i], origin)
		var two := _mouth(arms[(i + 1) % arms.size()], origin)
		# Corner from the right kerb of this arm round to the left kerb of the next one clockwise.
		var inner := _bend(one.right, one.direction, two.left, two.direction)
		var outer := _bend(one.right + one.side * one.pavement, one.direction, two.left - two.side * two.pavement, two.direction)
		ring.append(one.left)
		ring.append_array(inner)
		var along := 0.0
		for s in inner.size() - 1:
			var ta := float(s) / (inner.size() - 1)
			var tb := float(s + 1) / (inner.size() - 1)
			var next := along + inner[s].distance_to(inner[s + 1])
			var ra := lerpf(one.rise, two.rise, ta)
			var rb := lerpf(one.rise, two.rise, tb)
			_edge(batch, inner[s], inner[s + 1], outer[s], outer[s + 1], ra, rb, maxf(inner[s].distance_to(outer[s]), 0.3), maxf(inner[s + 1].distance_to(outer[s + 1]), 0.3),
					along, next, walk if one.rise + two.rise > 0.0 else gravel, stone, true, detail)
			along = next
	var count := ring.size()
	for i in range(0, count, 2):
		var a := ring[i]
		var b := ring[(i + 1) % count]
		var c := ring[(i + 2) % count] if i + 1 < count else b
		batch.quad(middle, c, b, a, bare)
		batch.uv2s.append_array([Vector2(1000, 1000), Vector2(1000, 1000), Vector2(1000, 1000), Vector2(1000, 1000)])


## Where an arm's kerbs end, looking away from the junction.
func _mouth(arm: WorldMap.Arm, origin: Vector3) -> Dictionary:
	var strip := strips[arm.road]
	var i := 0 if arm.at_a else strip.centre.size() - 1
	var side := strip.right[i] * (1.0 if arm.at_a else -1.0)
	var centre := strip.centre[i] - origin
	return {"right": centre + side * strip.out, "left": centre - side * strip.out, "side": side, "direction": side.cross(Vector3.DOWN),
			"pavement": strip.pavement, "rise": strip.rise}


## Curve from p to q that leaves along -dp and arrives along dq, both directions pointing out of the junction.
func _bend(p: Vector3, dp: Vector3, q: Vector3, dq: Vector3) -> PackedVector3Array:
	var gap := Vector2(q.x - p.x, q.z - p.z)
	var a := Vector2(dp.x, dp.z)
	var b := Vector2(dq.x, dq.z)
	var cross := a.cross(b)
	var s := 0.0
	var u := 0.0
	if absf(cross) > 0.06:
		s = clampf(gap.cross(b) / cross, -30.0, 0.0)
		u = clampf(gap.cross(a) / cross, -30.0, 0.0)
	var control := (p + dp * s + q + dq * u) * 0.5
	var out := PackedVector3Array()
	var steps := 6 if absf(cross) > 0.06 else 2
	for i in steps + 1:
		var t := float(i) / steps
		out.append(p.lerp(control, t).lerp(control.lerp(q, t), t))
	return out


## Lamp posts of a road piece: transforms at the kerb with -Z toward the carriageway, matching the pools in road.gdshader.
func lamps(strip: Strip, first: int, end: int) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var begin := strip.at[0]
	for i in range(first, end):
		var va := strip.at[i] - begin - 11.0
		var vb := strip.at[i + 1] - begin - 11.0
		var k := floorf((va - LAMP_SPACING * 0.5) / LAMP_SPACING) + 1.0
		var want := (k + 0.5) * LAMP_SPACING
		if want < va or want >= vb:
			continue
		var t := (want - va) / (vb - va)
		var side := fposmod(k, 2.0) * 2.0 - 1.0
		var right := strip.right[i].lerp(strip.right[i + 1], t).normalized() * side
		var at := strip.centre[i].lerp(strip.centre[i + 1], t) + right * (strip.out + 0.55) + Vector3.UP * strip.rise
		out.append(Transform3D(Basis(Vector3.UP.cross(right), Vector3.UP, right), at))
	return out
