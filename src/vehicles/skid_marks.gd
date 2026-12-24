class_name SkidMarks
extends MultiMeshInstance3D
## One ring buffer of rubber marks shared by every car in a scene.

const COUNT := 1600

static var _current: SkidMarks

var _next := 0


static func of(node: Node3D) -> SkidMarks:
	if not is_instance_valid(_current) or not _current.is_inside_tree():
		_current = SkidMarks.new()
		node.get_viewport().add_child(_current)
	return _current


func _init() -> void:
	name = "SkidMarks"
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	var material := ShaderMaterial.new()
	material.shader = preload("res://src/vehicles/skid_marks.gdshader")
	quad.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = COUNT
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3(-2000, -100, -2000), Vector3(4000, 1000, 4000))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func add(from: Vector3, to: Vector3, up: Vector3, width: float, strength: float) -> void:
	var along := to - from
	var length := along.length()
	if length < 0.02 or length > 3.0:
		return
	var side := up.cross(along).normalized()
	if side.is_zero_approx():
		return
	var basis := Basis(side * width, along.cross(side).normalized(), along * 1.06)
	multimesh.set_instance_transform(_next, Transform3D(basis, (from + to) * 0.5 + up * 0.012))
	multimesh.set_instance_color(_next, Color(1, 1, 1, clampf(0.45 + strength * 0.55, 0.45, 1.0)))
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, _next + 1)
	_next = (_next + 1) % COUNT
