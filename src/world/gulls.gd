class_name Gulls
extends MultiMeshInstance3D
## A handful of gulls circling over one place, drawn in one call. The shader flies them.

static var _bird: ArrayMesh


static func flock(count: int) -> Gulls:
	var out := Gulls.new()
	out.multimesh = MultiMesh.new()
	out.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	out.multimesh.mesh = bird()
	out.multimesh.instance_count = count
	for i in count:
		out.multimesh.set_instance_transform(i, Transform3D.IDENTITY)
	out.custom_aabb = AABB(Vector3(-14, -1, -16), Vector3(28, 13, 32))
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.visibility_range_end = 320.0
	return out


## Wings of 1.3 m, a body and a tail: twelve triangles are plenty at this distance.
static func bird() -> ArrayMesh:
	if _bird:
		return _bird
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var root_a := Vector3(side * 0.05, 0.02, 0.11)
		var root_b := Vector3(side * 0.05, 0.02, -0.07)
		var bend_a := Vector3(side * 0.32, 0.02, 0.15)
		var bend_b := Vector3(side * 0.32, 0.02, 0.0)
		var tip := Vector3(side * 0.66, 0.02, -0.06)
		for corner: Vector3 in [root_a, root_b, bend_a, root_b, bend_b, bend_a, bend_a, bend_b, tip]:
			tool.add_vertex(corner)
		for corner: Vector3 in [Vector3(0, 0.05, 0.24), Vector3(side * 0.07, 0, 0.0), Vector3(0, 0.0, -0.30), Vector3(0, -0.06, 0.05), Vector3(side * 0.07, 0, 0.0), Vector3(0, 0.05, 0.24)]:
			tool.add_vertex(corner)
	tool.generate_normals()
	_bird = tool.commit()
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/gulls.gdshader")
	_bird.surface_set_material(0, look)
	return _bird
