class_name TarrowWake
extends MeshInstance3D
## The foam behind a big ship. Her path is known to the clock, so the trail is laid where she was, without keeping anything.

const RIBS := 22
const BEHIND := 46.0  # seconds of the trail

var _ribbon := ImmediateMesh.new()


func _ready() -> void:
	mesh = _ribbon
	material_override = BoatWake.look()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	custom_aabb = AABB(Vector3(-4000, -5, -4000), Vector3(12000, 10, 12000))


func follow(ship: StringName, day: int, hour: float, hull: ShipHull) -> void:
	_ribbon.clear_surfaces()
	var step := BEHIND / RIBS
	var ribs: Array[Array] = []
	var last := Vector3.INF
	for i in RIBS:
		var on := TarrowShips.pose(ship, day, hour - i * step / 120.0) if hour >= i * step / 120.0 else TarrowShips.pose(ship, day - 1, hour + 24.0 - i * step / 120.0)
		if not on.origin.is_finite():
			break
		var pace := on.origin.distance_to(last) / step if last.is_finite() else 0.0
		last = on.origin
		var stern := on * Vector3(0, 0, hull.length * 0.47)
		stern.y = 0.0
		if i > 0 and pace < 0.5:
			break
		ribs.append([stern, on.basis.x, i * step, smoothstep(1.5, 9.0, pace)])
	if ribs.size() < 3:
		return
	ribs[0][3] = ribs[1][3]
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for rib in ribs:
		var wide: float = hull.half * 0.62 + rib[2] * (0.25 + 0.55 * rib[3])
		for way: float in [-1.0, 1.0]:
			_ribbon.surface_set_normal(Vector3.UP)
			_ribbon.surface_set_color(Color(rib[3], 0, 0))
			_ribbon.surface_set_uv(Vector2(way * 0.5 + 0.5, lerpf(0.02, 1.0, rib[2] / BEHIND)))
			_ribbon.surface_add_vertex(rib[0] + rib[1] * way * wide)
	_ribbon.surface_end()


## The wave she pushes up at her bow and that runs along her sides, carried by the ship herself.
static func bow_wave(hull: ShipHull) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const PIECES := 18
	for side: float in [-1.0, 1.0]:
		for i in PIECES:
			var quad: Array[Array] = []
			for step: int in [i, i + 1]:
				var t := float(step) / PIECES
				var z := hull.stem(0.0) - 2.5 + t * hull.length * 0.62
				var x := hull.wide(0.0, maxf(z, hull.stem(0.0)))
				for out: float in [-0.6, 2.2 + t * 15.0]:
					quad.append([Vector3(side * (x + out), 0, z + maxf(out, 0.0) * 0.8), Vector2(0.5 if out < 0.0 else 1.0, 0.04 + t * 0.9)])
			for k: int in [0, 1, 3, 0, 3, 2]:
				tool.set_normal(Vector3.UP)
				tool.set_color(Color(1.0, 0, 0))
				tool.set_uv(quad[k][1])
				tool.add_vertex(quad[k][0])
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = BoatWake.look()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	return node
