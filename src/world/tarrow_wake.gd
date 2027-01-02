class_name TarrowWake
extends MeshInstance3D
## The foam behind a big ship. Her path is known to the clock, so the trail is laid where she was, without keeping anything.

const BEHIND := 46.0  # seconds of the trail
const STEP := 6.0  # metres between two ribs: the shader lays each of their points on the waves, and between them the sea must not come through
const ACROSS := 6  # strips

var _ribs: Array[Array] = []  # [stern, way to the right, when in seconds, how hard]
var _mesh := ArrayMesh.new()


## The foam of the small boats, which the city keeps in step with the sea, only heavier. Its points lie further apart, so it lies a little higher.
static func _paint(node: MeshInstance3D) -> void:
	node.material_override = BoatWake.look()
	node.set_instance_shader_parameter(&"strong", 1.6)
	node.set_instance_shader_parameter(&"lift", 0.16)


func _ready() -> void:
	mesh = _mesh
	_paint(self)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	custom_aabb = AABB(Vector3(-4000, -5, -4000), Vector3(12000, 10, 12000))


## Her stern some seconds ago, or an empty array if she was not there.
static func _rib(ship: StringName, seconds: float, hull: ShipHull) -> Array:
	var hours := seconds / 120.0
	var on := TarrowShips.pose(ship, floori(hours / 24.0), fposmod(hours, 24.0))
	if not on.origin.is_finite():
		return []
	var stern := on * Vector3(0, 0, hull.length * 0.43)
	return [Vector3(stern.x, 0, stern.z), on.basis.x, seconds, 0.0]


func follow(ship: StringName, day: int, hour: float, hull: ShipHull) -> void:
	var now := (day * 24.0 + hour) * 120.0
	if not _ribs.is_empty() and (now < _ribs[-1][2] or now > _ribs[-1][2] + 20.0):
		_ribs.clear()
	var from: float = _ribs[-1][2] if not _ribs.is_empty() else now - BEHIND
	while from <= now:
		_add(_rib(ship, from, hull))
		from += 0.4
	while not _ribs.is_empty() and _ribs[0][2] < now - BEHIND:
		_ribs.pop_front()
	_draw(now, _rib(ship, now, hull), hull.half * 0.62)


func _add(rib: Array) -> void:
	if rib.is_empty():
		return
	if not _ribs.is_empty():
		var far := (rib[0] as Vector3).distance_to(_ribs[-1][0])
		var time: float = rib[2] - _ribs[-1][2]
		if far < STEP and time < 8.0:
			return
		rib[3] = smoothstep(1.2, 8.0, far / maxf(time, 0.01))
	_ribs.append(rib)


func _draw(now: float, stern: Array, wide: float) -> void:
	_mesh.clear_surfaces()
	if _ribs.size() < 3 or stern.is_empty():
		return
	stern[3] = _ribs[-1][3]
	_ribs.append(stern)
	var count := _ribs.size()
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var hard := PackedColorArray()
	var order := PackedInt32Array()
	for i in count:
		var rib := _ribs[i]
		var age: float = now - rib[2]
		var half: float = wide + age * (0.25 + 0.55 * rib[3])
		var v := lerpf(0.02, 1.0, age / BEHIND)
		var tint := Color(rib[3], 0, 0)
		for k in ACROSS + 1:
			var u := float(k) / ACROSS
			points.append(rib[0] + rib[1] * (u * 2.0 - 1.0) * half)
			uvs.append(Vector2(u, v))
			hard.append(tint)
			if i > 0 and k > 0:
				var at := i * (ACROSS + 1) + k
				order.append_array([at, at - 1, at - ACROSS - 1, at - 1, at - ACROSS - 2, at - ACROSS - 1])
	_ribs.pop_back()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = hard
	arrays[Mesh.ARRAY_INDEX] = order
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


## The wave she pushes up at her bow and that runs along her sides, carried by the ship herself.
static func bow_wave(hull: ShipHull) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const PIECES := 44
	const OUT := 5
	for side: float in [-1.0, 1.0]:
		for i in PIECES:
			for j in OUT:
				var quad: Array[Array] = []
				for step: int in [i, i + 1]:
					var t := float(step) / PIECES
					var z := hull.stem(0.0) - 2.5 + t * hull.length * 0.62
					var x := hull.wide(0.0, maxf(z, hull.stem(0.0)))
					for k: int in [j, j + 1]:
						var out := lerpf(-0.6, 3.0 + t * 17.0, float(k) / OUT)
						quad.append([Vector3(side * (x + out), 0, z + maxf(out, 0.0) * 0.8), Vector2(0.5 + 0.5 * k / OUT, 0.04 + t * 0.9)])
				for k: int in [0, 1, 3, 0, 3, 2]:
					tool.set_normal(Vector3.UP)
					tool.set_color(Color(1.0, 0, 0))
					tool.set_uv(quad[k][1])
					tool.add_vertex(quad[k][0])
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_paint(node)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	return node


## What the screws of a tug throw out behind it while it works, from its middle.
static func wash() -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 25:
		var t := i / 24.0
		for side: float in [-1.0, 1.0]:
			tool.set_normal(Vector3.UP)
			tool.set_color(Color(1, 0, 0))
			tool.set_uv(Vector2(side * 0.5 + 0.5, 0.03 + t * 0.97))
			tool.add_vertex(Vector3(side * (3.0 + t * 4.5), 0, 10.0 + t * 30.0))
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_paint(node)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 900.0
	node.visible = false
	return node
