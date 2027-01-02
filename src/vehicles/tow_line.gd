class_name TowLine
extends MultiMeshInstance3D
## A hawser between two points: straight when it is taut, hanging when it is not, and floating where it would hang into the sea.

const PIECES := 14

var thick := 0.055


func _init() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visibility_range_end = 700.0
	var piece := CylinderMesh.new()
	piece.top_radius = 1.0
	piece.bottom_radius = 1.0
	piece.height = 1.0
	piece.radial_segments = 6
	piece.rings = 1
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.60, 0.50, 0.30)
	look.roughness = 0.95
	piece.material = look
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = piece
	multimesh.instance_count = PIECES
	visible = false


## How deep the middle of a line of this length hangs between ends so far apart.
static func sag(long: float, apart: float) -> float:
	return sqrt(maxf(long - apart, 0.0) * maxf(apart, 1.0) * 0.375)


func draw(from: Vector3, to: Vector3, long: float) -> void:
	visible = true
	global_transform = Transform3D(Basis.IDENTITY, from)
	var deep := maxf(sag(long, from.distance_to(to)), from.distance_to(to) * 0.006)
	var last := Vector3.ZERO
	for i in range(1, PIECES + 1):
		var t := float(i) / PIECES
		var at := (to - from) * t + Vector3.DOWN * deep * 4.0 * t * (1.0 - t)
		if i < PIECES:
			at.y = maxf(at.y, minf(Sea.height(from.x + at.x, from.z + at.z) - 0.05, maxf(from.y, to.y)) - from.y)
		var way := at - last
		var length := maxf(way.length(), 0.01)
		multimesh.set_instance_transform(i - 1, Transform3D(Basis(Quaternion(Vector3.UP, way / length)) * Basis.from_scale(Vector3(thick, length, thick)), (at + last) * 0.5))
		last = at
