class_name Viaduct
extends RefCounted
## What holds up a raised road: the sides and underside of its deck, parapets, and piers down to the ground.
## RoadBuilder draws the surface on top. Where a road is raised only a little, solid walls take the place of piers.

const PARAPET := 1.05
const EDGE := 0.35  # width of a parapet
const OPEN_FROM := 4.2  # metres over the ground from which one can pass under
const PIER_EVERY := 26.0

static var _stone := MeshBatch.tint(Color(0.66, 0.66, 0.64), 11)
static var _dark := MeshBatch.tint(Color(0.42, 0.43, 0.44), 11)


## Adds one stretch of a strip to a chunk's batch and collision.
static func draw(solid: MeshBatch, faces: PackedVector3Array, boxes: Array[Array], map: WorldMap, strip: RoadBuilder.Strip, first: int, end: int, origin: Vector3) -> void:
	var made := MeshBatch.new()
	var out := strip.out + strip.pavement
	for i in range(first, end):
		var a := strip.centre[i]
		var b := strip.centre[i + 1]
		var ra := strip.right[i]
		var rb := strip.right[i + 1]
		var middle := (a + b) * 0.5
		var open := middle.y - map.height(middle.x, middle.z) > OPEN_FROM
		var thick := 1.3
		var deep_a := thick if open else maxf(a.y - lowest(map, a, ra, out) + 0.6, thick)
		var deep_b := thick if open else maxf(b.y - lowest(map, b, rb, out) + 0.6, thick)
		for side: float in [1.0, -1.0]:
			_wall(made, a - origin, b - origin, ra * side, rb * side, out, deep_a, deep_b, strip.rise, side < 0.0)
		if open:
			var la := a - ra * out - origin + Vector3.DOWN * thick
			var lb := b - rb * out - origin + Vector3.DOWN * thick
			var qa := a + ra * out - origin + Vector3.DOWN * thick
			var qb := b + rb * out - origin + Vector3.DOWN * thick
			made.quad(qa, la, lb, qb, _dark, Vector2(1, 0.7), Vector2(1, 0.7), Vector2(1, 0.7), Vector2(1, 0.7))
			if floorf(strip.at[i] / PIER_EVERY) != floorf(strip.at[i + 1] / PIER_EVERY):
				_pier(solid, boxes, map, middle, ((ra + rb) * 0.5).normalized(), strip.out, thick, origin)
	solid.merge(made)
	faces.append_array(made.faces())


## The outside of the deck from its bottom to the top of the parapet, the coping, and the inside down to the pavement.
static func _wall(made: MeshBatch, a: Vector3, b: Vector3, ra: Vector3, rb: Vector3, out: float, deep_a: float, deep_b: float, rise: float, flip: bool) -> void:
	var top := Vector3.UP * (rise + PARAPET)
	var foot := Vector3.UP * (rise - 0.05)
	var outer_a := a + ra * (out + EDGE)
	var outer_b := b + rb * (out + EDGE)
	var inner_a := a + ra * out
	var inner_b := b + rb * out
	var low := Vector2(0.4, 0.85)
	var high := Vector2(1.6, 1.0)
	var quad := func(p: Vector3, q: Vector3, r: Vector3, s: Vector3, colour: Color, u: Vector2, v: Vector2) -> void:
		if flip:
			made.quad(q, p, s, r, colour, u, u, v, v)
		else:
			made.quad(p, q, r, s, colour, u, u, v, v)
	quad.call(outer_a + Vector3.DOWN * deep_a, outer_b + Vector3.DOWN * deep_b, outer_b + top, outer_a + top, _stone, low, high)
	quad.call(outer_a + top, outer_b + top, inner_b + top, inner_a + top, _stone, high, high)
	quad.call(inner_b + foot, inner_a + foot, inner_a + top, inner_b + top, _stone, low, high)
	quad.call(outer_b + Vector3.DOWN * deep_b, outer_a + Vector3.DOWN * deep_a, inner_a + Vector3.DOWN * deep_a, inner_b + Vector3.DOWN * deep_b, _dark, low, low)


static func _pier(solid: MeshBatch, boxes: Array[Array], map: WorldMap, at: Vector3, right: Vector3, out: float, thick: float, origin: Vector3) -> void:
	var basis := Basis(right, Vector3.UP, right.cross(Vector3.UP))
	for side: float in [-0.62, 0.62]:
		var foot := at + right * out * side
		if map.road_clearance(foot.x, foot.z) < 1.2:
			continue  # not in the street below
		var ground := map.height(foot.x, foot.z) - 1.0
		var high := at.y - thick - ground
		var xf := Transform3D(basis, Vector3(foot.x, ground, foot.z) - origin)
		solid.box(xf, Vector3(-0.7, 0, -0.9), Vector3(0.7, high, 0.9), _stone, 51)
		boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3(0, high * 0.5, 0)), Vector3(1.4, high, 1.8)])


## The lowest ground across the width of a road.
static func lowest(map: WorldMap, at: Vector3, right: Vector3, out: float) -> float:
	var low := INF
	for side: float in [-1.0, 0.0, 1.0]:
		low = minf(low, map.height(at.x + right.x * out * side, at.z + right.z * out * side))
	return low
