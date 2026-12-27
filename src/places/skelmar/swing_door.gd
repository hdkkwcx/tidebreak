class_name SwingDoor
extends Node3D
## One leaf on a hinge that stands at this node, for doors that move by a rule of their own. Whoever owns it sets `wanted`.

var open := 0.0  # 0 shut, 1 wide open
var wanted := 0.0
var angle := deg_to_rad(100.0)
var pace := 1.4  # shares of the way a second
var solid_ajar := false  # a heavy leaf is an obstacle again once it stands open

var _rest := Transform3D.IDENTITY
var _shape := CollisionShape3D.new()


## frame: where the hinge stands. low and high: the obstacle, in the space of the hinge.
static func hang(frame: Transform3D, mesh: Mesh, low: Vector3, high: Vector3, seen := 60.0) -> SwingDoor:
	var made := SwingDoor.new()
	made._rest = frame
	made.transform = frame
	var leaf := MeshInstance3D.new()
	leaf.mesh = mesh
	leaf.visibility_range_end = seen
	leaf.layers = Interiors.LAYER | 1
	made.add_child(leaf)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = high - low
	made._shape.shape = box
	made._shape.position = (low + high) * 0.5
	body.add_child(made._shape)
	made.add_child(body)
	return made


func is_moving() -> bool:
	return not is_equal_approx(open, wanted)


func set_at_once(to: float) -> void:
	wanted = to
	open = to
	_stand()


func _physics_process(delta: float) -> void:
	if is_moving():
		open = move_toward(open, wanted, pace * delta)
		_stand()


func _stand() -> void:
	transform = _rest * Transform3D(Basis(Vector3.UP, angle * smoothstep(0.0, 1.0, open)), Vector3.ZERO)
	_shape.disabled = open > 0.02 and not (solid_ajar and open > 0.98)


## A mesh for a leaf, out of what `draw` puts into the batch.
static func mesh_of(draw: Callable, shine := 0.0) -> ArrayMesh:
	var batch := MeshBatch.new()
	draw.call(batch)
	var mesh := ArrayMesh.new()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.55 - 0.2 * shine
	paint.metallic = 0.5 * shine
	batch.add_to(mesh, paint)
	return mesh
