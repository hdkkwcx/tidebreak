class_name FieldLights
extends MultiMeshInstance3D
## The lamps along Sollen's runway and taxiways, all in one draw. They burn every night, whoever says the place does not exist, unless somebody finds the switch.

const CLEAR := Color(1.0, 0.93, 0.78)
const GREEN := Color(0.25, 1.0, 0.5)
const RED := Color(1.0, 0.18, 0.10)
const BLUE := Color(0.25, 0.45, 1.0)

static var look := ShaderMaterial.new()

var burning := true:  ## The switch is in the tower.
	set(value):
		burning = value
		visible = value


static func places() -> Array[Array]:
	var out: Array[Array] = []
	var way := SollenMap.RUNWAY
	var steps := int(way.size.y / 50.0)
	for i in steps + 1:
		var z := way.position.y + i * way.size.y / steps
		for x: float in [way.position.x - 1.5, way.end.x + 1.5]:
			out.append([Vector2(x, z), CLEAR])
	for i in 10:
		var x := lerpf(way.position.x, way.end.x, i / 9.0)
		for end: float in [-1.0, 1.0]:
			var z := way.get_center().y + end * way.size.y * 0.5
			out.append([Vector2(x, z + end * 2.0), GREEN])
			out.append([Vector2(x, z - end * 1.0), RED])
	var taxi := SollenMap.TAXIWAY
	for i in int(taxi.size.y / 60.0) + 1:
		out.append([Vector2(taxi.position.x - 1.2, taxi.position.y + i * 60.0), BLUE])
		out.append([Vector2(taxi.end.x + 1.2, taxi.position.y + i * 60.0 + 26.0), BLUE])
	for link in SollenMap.LINKS:
		for i in 4:
			for z: float in [link - 1.2, link + 21.2]:
				out.append([Vector2(taxi.end.x + 14.0 + i * 24.0, z), BLUE])
	return out


func _ready() -> void:
	look.shader = load("res://shaders/far_light.gdshader")
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = look
	var lamps := places()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = lamps.size()
	for i in lamps.size():
		var p := SollenMap.at(lamps[i][0])
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(p.x, SollenMap.LEVEL + 0.32, p.y)))
		multimesh.set_instance_color(i, lamps[i][1])
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 40.0
