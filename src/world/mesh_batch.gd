class_name MeshBatch
extends RefCounted
## Collects quads for one material and turns them into mesh arrays. Safe to use on worker threads.
## Per vertex: position, normal, COLOR (tint, with the texture layer in alpha), UV (meaning depends on the shader),
## and UV2 when any was given.

static var _pattern := PackedInt32Array()
static var _lock := Mutex.new()

var points := PackedVector3Array()
var normals := PackedVector3Array()
var colours := PackedColorArray()
var uvs := PackedVector2Array()
var uv2s := PackedVector2Array()


static func tint(colour: Color, layer: int) -> Color:
	var linear := colour.srgb_to_linear()
	linear.a = (layer * 8 + 4) / 255.0
	return linear


## Corners run anticlockwise as seen from the front.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color, ua := Vector2.ZERO, ub := Vector2.ZERO,
		uc := Vector2.ZERO, ud := Vector2.ZERO) -> void:
	var normal := (c - a).cross(d - b).normalized()
	points.append_array([a, b, c, d])
	normals.append_array([normal, normal, normal, normal])
	colours.append_array([colour, colour, colour, colour])
	uvs.append_array([ua, ub, uc, ud])


## An axis-aligned box in the space of xf. Faces: 1 +x, 2 -x, 4 +y, 8 -y, 16 +z, 32 -z.
func box(xf: Transform3D, low: Vector3, high: Vector3, colour: Color, faces := 63, base := 0.0, shade := 1.0) -> void:
	var p := func(x: float, y: float, z: float) -> Vector3: return xf * Vector3(x, y, z)
	var a := low
	var b := high
	var bottom := Vector2(a.y + base, shade)
	var top := Vector2(b.y + base, shade)
	if faces & 1:
		quad(p.call(b.x, a.y, b.z), p.call(b.x, a.y, a.z), p.call(b.x, b.y, a.z), p.call(b.x, b.y, b.z), colour, bottom, bottom, top, top)
	if faces & 2:
		quad(p.call(a.x, a.y, a.z), p.call(a.x, a.y, b.z), p.call(a.x, b.y, b.z), p.call(a.x, b.y, a.z), colour, bottom, bottom, top, top)
	if faces & 4:
		quad(p.call(a.x, b.y, b.z), p.call(b.x, b.y, b.z), p.call(b.x, b.y, a.z), p.call(a.x, b.y, a.z), colour, top, top, top, top)
	if faces & 8:
		quad(p.call(a.x, a.y, a.z), p.call(b.x, a.y, a.z), p.call(b.x, a.y, b.z), p.call(a.x, a.y, b.z), colour, bottom, bottom, bottom, bottom)
	if faces & 16:
		quad(p.call(a.x, a.y, b.z), p.call(b.x, a.y, b.z), p.call(b.x, b.y, b.z), p.call(a.x, b.y, b.z), colour, bottom, bottom, top, top)
	if faces & 32:
		quad(p.call(b.x, a.y, a.z), p.call(a.x, a.y, a.z), p.call(a.x, b.y, a.z), p.call(b.x, b.y, a.z), colour, bottom, bottom, top, top)


## A tapering round column along Y with flat facets and an optional cap.
func column(xf: Transform3D, radius_low: float, radius_high: float, low: float, high: float, sides: int, colour: Color,
		cap := true, base := 0.0) -> void:
	var bottom := Vector2(low + base, 1)
	var top := Vector2(high + base, 1)
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var da := Vector3(cos(a), 0, -sin(a))
		var db := Vector3(cos(b), 0, -sin(b))
		quad(xf * (da * radius_low + Vector3.UP * low), xf * (db * radius_low + Vector3.UP * low),
				xf * (db * radius_high + Vector3.UP * high), xf * (da * radius_high + Vector3.UP * high), colour, bottom, bottom, top, top)
		if cap and i % 2 == 0 and radius_high > 0.01:
			var c := TAU * (i + 2) / sides
			quad(xf * Vector3(0, high, 0), xf * (da * radius_high + Vector3.UP * high), xf * (db * radius_high + Vector3.UP * high),
					xf * (Vector3(cos(c), 0, -sin(c)) * radius_high + Vector3.UP * high), colour, top, top, top, top)


## A thin round bar between two points.
func rod(from: Vector3, to: Vector3, radius: float, colour: Color, sides := 5) -> void:
	var along := to - from
	var up := Vector3.UP if absf(along.normalized().y) < 0.95 else Vector3.RIGHT
	var x := along.cross(up).normalized()
	column(Transform3D(Basis(x, along.normalized(), x.cross(along).normalized()), from), radius, radius, 0.0, along.length(), sides, colour, false)


## Adds another batch's geometry, moved by xf, in one colour. shift is added to the UVs.
func stamp(from: MeshBatch, xf: Transform3D, turn: Basis, colour: Color, shift: Vector2) -> void:
	var count := from.points.size()
	if count == 0:
		return
	points.append_array(xf * from.points)
	normals.append_array(Transform3D(turn, Vector3.ZERO) * from.normals)
	uvs.append_array(Transform2D(0.0, shift) * from.uvs)
	var fill := PackedColorArray()
	fill.resize(count)
	fill.fill(colour)
	colours.append_array(fill)


## Adds another batch as it is, colours included.
func merge(from: MeshBatch, xf := Transform3D.IDENTITY) -> void:
	points.append_array(xf * from.points)
	normals.append_array(Transform3D(xf.basis.orthonormalized(), Vector3.ZERO) * from.normals)
	uvs.append_array(from.uvs)
	uv2s.append_array(from.uv2s)
	colours.append_array(from.colours)


func is_empty() -> bool:
	return points.is_empty()


func arrays() -> Array:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = points
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_COLOR] = colours
	out[Mesh.ARRAY_TEX_UV] = uvs
	if uv2s.size() == points.size():
		out[Mesh.ARRAY_TEX_UV2] = uv2s
	out[Mesh.ARRAY_INDEX] = indices(points.size() / 4)
	return out


func add_to(mesh: ArrayMesh, material: Material) -> void:
	if points.is_empty():
		return
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays())
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)


## Triangles for collision shapes.
func faces() -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(points.size() / 4 * 6)
	var at := 0
	for i in range(0, points.size(), 4):
		out[at] = points[i]
		out[at + 1] = points[i + 2]
		out[at + 2] = points[i + 1]
		out[at + 3] = points[i]
		out[at + 4] = points[i + 3]
		out[at + 5] = points[i + 2]
		at += 6
	return out


static func indices(quads: int) -> PackedInt32Array:
	_lock.lock()
	if _pattern.size() < quads * 6:
		var from := _pattern.size() / 6
		var wanted := maxi(quads, from * 2 + 4096)
		_pattern.resize(wanted * 6)
		for q in range(from, wanted):
			var i := q * 6
			var v := q * 4
			_pattern[i] = v
			_pattern[i + 1] = v + 2
			_pattern[i + 2] = v + 1
			_pattern[i + 3] = v
			_pattern[i + 4] = v + 3
			_pattern[i + 5] = v + 2
	var out := _pattern.slice(0, quads * 6)
	_lock.unlock()
	return out
