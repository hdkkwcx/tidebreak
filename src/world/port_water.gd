class_name PortWater
extends Node3D
## The water on the forecourt of Tarrowmouth Terminal: the long basin and the jets over it. There as soon as the island is, drawn from some hundred metres.

const SEEN := 420.0
const ARCS := 11  # pairs along either arm of the basin

var _jets := jet_look()
var _basin := basin_look()


static func jet_look() -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/fountain.gdshader")
	return look


static func basin_look() -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/basin.gdshader")
	return look


static func at(front: Transform3D) -> PortWater:
	var water := PortWater.new()
	water.transform = front
	return water


func _ready() -> void:
	_lay(_surface(), _basin)
	_lay(_threads(), _jets)


func light(night: float) -> void:
	_jets.set_shader_parameter("night", night)
	_basin.set_shader_parameter("night", night)


func _lay(mesh: Mesh, look: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = SEEN
	add_child(node)


func _surface() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var from := TarrowForecourt.WATER.x
	var to := TarrowForecourt.WATER.y
	var z := from
	while z < to - 0.01:
		var next := minf(z + 1.0, to)
		var a := TarrowForecourt.half_at(z)
		var b := TarrowForecourt.half_at(next)
		const ACROSS := 8
		for i in ACROSS:
			var u := lerpf(-1.0, 1.0, float(i) / ACROSS)
			var v := lerpf(-1.0, 1.0, (i + 1.0) / ACROSS)
			for p: Vector2 in [Vector2(u * a, z), Vector2(v * a, z), Vector2(v * b, next), Vector2(u * a, z), Vector2(v * b, next), Vector2(u * b, next)]:
				tool.set_color(Color(_stir(p), 0, 0))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(Vector3(p.x, TarrowForecourt.LEVEL, p.y))
		z = next
	return tool.commit()


## How much water falls in near here.
func _stir(p: Vector2) -> float:
	var heart := p.distance_to(Vector2(0, TarrowForecourt.ROUND.z))
	if heart < TarrowForecourt.RADIUS:
		return clampf(1.2 - absf(heart - 5.0) * 0.16, 0.15, 1.0)
	return clampf(1.0 - absf(p.x) * 0.35, 0.0, 1.0) * 0.8


func _threads() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := TarrowForecourt.LEVEL
	var number := 0
	var cut := TarrowForecourt.RADIUS + 1.5
	for arm: Array in [[TarrowForecourt.WATER.x + 4.0, TarrowForecourt.ROUND.z - cut], [TarrowForecourt.ROUND.z + cut, TarrowForecourt.WATER.y - 4.0]]:
		for i in ARCS:  # a tunnel of arcs, from either rim to the middle
			var z := lerpf(arm[0], arm[1], float(i) / (ARCS - 1))
			for side: float in [-1.0, 1.0]:
				number += 1
				_arc(tool, Vector3(side * 5.5, y, z), Vector3(side * 0.5, y, z), 3.4, 0.09, number)
	var heart := Vector3(0, 0, TarrowForecourt.ROUND.z)
	for i in 20:  # from the rim of the round inwards, and out of the upper bowl
		var a := TAU * i / 20.0
		var out := Vector3(cos(a), 0, sin(a))
		number += 1
		_arc(tool, heart + out * 11.8 + Vector3.UP * y, heart + out * 4.4 + Vector3.UP * y, 4.6, 0.11, number)
		if i % 2:
			_arc(tool, heart + out * 1.44 + Vector3.UP * 4.55, heart + out * 2.5 + Vector3.UP * 3.2, 0.12, 0.16, number + 40)
		_arc(tool, heart + out * 2.68 + Vector3.UP * 3.2, heart + out * 3.9 + Vector3.UP * y, 0.15, 0.2, number + 80)
	for i in 7:  # the great jet, which falls back on itself
		var a := TAU * i / 7.0
		var out := Vector3(cos(a), 0, sin(a))
		_arc(tool, heart + Vector3.UP * 4.5 + out * 0.08, heart + out * (1.6 + 0.3 * (i % 2)) + Vector3.UP * 3.3, 11.0 - (i % 3) * 1.6, 0.2, 120 + i)
	return tool.commit()


## One thread from a to b, `rise` metres over a at its highest: two ribbons that cross, so that it has a width from everywhere.
func _arc(tool: SurfaceTool, a: Vector3, b: Vector3, rise: float, wide: float, number: int) -> void:
	const STEPS := 14
	var fall := rise + a.y - b.y
	var top := sqrt(maxf(rise, 0.0001)) / (sqrt(maxf(rise, 0.0001)) + sqrt(maxf(fall, 0.0001)))  # when it is highest
	var point := func(t: float) -> Vector3:
		var high := a.y + rise * (1.0 - pow((t - top) / top, 2.0)) if t < top else a.y + rise - fall * pow((t - top) / (1.0 - top), 2.0)
		var flat := a.lerp(b, t)
		return Vector3(flat.x, high, flat.z)
	var forward := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var across := forward.cross(Vector3.UP)
	tool.set_color(Color(fposmod(number * 0.37, 1.0), 0, 0))
	for plane in 2:
		for i in STEPS:
			var t0 := float(i) / STEPS
			var t1 := (i + 1.0) / STEPS
			var p: Vector3 = point.call(t0)
			var q: Vector3 = point.call(t1)
			var w0 := across * wide * (1.0 + t0 * 1.8)
			var w1 := across * wide * (1.0 + t1 * 1.8)
			if plane == 1:  # square to the way at each end, so that the pieces meet
				w0 = across.cross((point.call(t0 + 0.02) - point.call(t0 - 0.02)) as Vector3).normalized() * w0.length()
				w1 = across.cross((point.call(t1 + 0.02) - point.call(t1 - 0.02)) as Vector3).normalized() * w1.length()
			var corners := [[p - w0, Vector2(-1, t0)], [p + w0, Vector2(1, t0)], [q + w1, Vector2(1, t1)], [p - w0, Vector2(-1, t0)], [q + w1, Vector2(1, t1)], [q - w1, Vector2(-1, t1)]]
			for corner: Array in corners:
				tool.set_normal(Vector3.UP)
				tool.set_uv(corner[1])
				tool.add_vertex(corner[0])
