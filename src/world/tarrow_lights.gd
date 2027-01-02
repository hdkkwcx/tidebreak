class_name TarrowLights
extends MultiMeshInstance3D
## The lamps of Tarrowmouth as they show from the bridge, from the town and from Port Maren: one draw for all of them. With the beam of its lighthouse.

const WHITE := Color(1.0, 0.90, 0.68)
const AMBER := Color(1.0, 0.66, 0.30)
const GREEN := Color(0.25, 1.0, 0.5)
const RED := Color(1.0, 0.18, 0.10)
const FLAME := Color(1.0, 0.48, 0.14)

var night := 0.0:
	set(value):
		night = value
		_look.set_shader_parameter("night", value)
		_beam_look.set_shader_parameter("night", value)
		_beam.visible = value > 0.02

var _look := ShaderMaterial.new()
var _beam_look := ShaderMaterial.new()
var _beam := Node3D.new()


## [place in the island's metres with y from Tarrow.LEVEL, colour]
static func places() -> Array[Array]:
	var out: Array[Array] = []
	for p in TarrowYards.masts():
		for i in 3:
			out.append([Vector3(p.x + [0.0, 1.8, -1.8][i], TarrowYards.MAST_HIGH - 0.8, p.y + [1.8, -1.2, -1.2][i]), WHITE])
	for road: Array in [["TB", "TC"], ["TC", "TD"], ["TD", "TE"], ["TE", "TF"], ["TB", "TA"], ["TA", "TG"], ["TG", "TH"], ["TH", "TB"], ["TC", "TI"], ["TD", "TJ"], ["TE", "TK"], ["TF", "TL"]]:
		var from: Vector2 = Tarrow.SPOTS[road[0]]
		var to: Vector2 = Tarrow.SPOTS[road[1]]
		var side := (to - from).normalized().orthogonal() * 7.0
		for i in int(from.distance_to(to) / 34.0):
			var p := from + (to - from).normalized() * (17.0 + i * 34.0) + side * (1.0 if i % 2 == 0 else -1.0)
			out.append([Vector3(p.x, 6.4, p.y), AMBER])
	for name: StringName in Tarrow.QUAYS:  # low ones along the edges
		for i in int(Tarrow.quay_length(name) / 20.0):
			var at := Tarrow.quay(name, 10.0 + i * 20.0, 0.6).origin
			var p := SkelmarMap.local(at.x, at.z)
			out.append([Vector3(p.x, 1.0, p.y), AMBER])
	for shed in TarrowYards.SHEDS:
		for x: float in [shed[0] - 0.6, shed[2] + 0.6]:
			for i in 4:
				out.append([Vector3(x, 7.0, lerpf(shed[1], shed[3], (i + 0.5) / 4.0)), WHITE])
	for tank in TarrowYards.TANKS:
		var p: Vector2 = tank[0]
		out.append([Vector3(p.x, tank[2] + 2.8, p.y), WHITE])
		out.append([Vector3(p.x + tank[1] + 1.0, 4.0, p.y), AMBER])
	for i in 9:
		out.append([Vector3(-1133.0, TarrowYards.SILO_HIGH + 7.6, 1242.0 + i * 17.3), WHITE])
		out.append([Vector3(-1629.0, 7.0, 848.0 + i * 34.0), AMBER])
	for x: float in [-1147.0, -1119.0]:
		out.append([Vector3(x, 66.5, 1209.0), RED])
	for i in 10:
		for x: float in [TarrowYards.DOCK.position.x + 2.5, TarrowYards.DOCK.end.x - 2.5]:
			out.append([Vector3(x, TarrowYards.SEA + 21.0, TarrowYards.DOCK.position.y + 9.0 + i * 19.0), WHITE])
	out.append([Vector3(TarrowYards.FLARE.x, TarrowYards.FLARE_HIGH + 3.5, TarrowYards.FLARE.y), FLAME])
	# Green on the one side and red on the other for whoever comes in from the sea.
	out.append([Vector3(-1162.0, 4.0, 2042.0), GREEN])
	out.append([Vector3(-862.0, 4.0, 1698.0), RED])
	return out


func _ready() -> void:
	_look.shader = load("res://shaders/far_light.gdshader")
	_look.set_shader_parameter("from", 14.0)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = _look
	var lamps := places()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = lamps.size()
	for i in lamps.size():
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, _in_world(lamps[i][0])))
		multimesh.set_instance_color(i, lamps[i][1])
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 40.0
	_beam_look.shader = load("res://shaders/beam.gdshader")
	_beam_look.set_shader_parameter("dies_out", true)
	_beam.position = _in_world(Vector3(TarrowYards.LIGHT.x, TarrowYards.LIGHT_HIGH - 1.5, TarrowYards.LIGHT.y))
	_beam.visible = false
	add_child(_beam)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.7
	cone.bottom_radius = 13.0
	cone.height = 240.0
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 28
	for side: float in [-1.0, 1.0]:
		var node := MeshInstance3D.new()
		node.mesh = cone
		node.material_override = _beam_look
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.transform = Transform3D(Basis(Vector3.RIGHT, side * PI * 0.5), Vector3(0, 0, side * -121.0))
		_beam.add_child(node)


func _process(delta: float) -> void:
	if _beam.visible:
		_beam.rotate_y(delta * 0.42)


static func _in_world(at: Vector3) -> Vector3:
	var p := SkelmarMap.at(Vector2(at.x, at.z))
	return Vector3(p.x, Tarrow.LEVEL + at.y, p.y)
