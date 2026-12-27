class_name TramWreck
extends RigidBody3D
## A tram knocked off its rails: a loose, heavy shell that slides and falls over like anything else. TramService makes it in the place
## of the tram that was hit, and clears it away once nobody sees it.

const MASS := 21000.0
const LONG := 14.0

var model: TramModel
var age := 0.0


func _init(shapes: Array[Shape3D], at: Transform3D) -> void:
	add_to_group("tram_wrecks")
	mass = MASS
	collision_layer = 1 << 2
	collision_mask = 0b1101
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 1.0, 0)
	continuous_cd = true
	angular_damp = 0.5
	var skin := PhysicsMaterial.new()
	skin.friction = 0.55
	skin.bounce = 0.05
	physics_material_override = skin
	model = TramModel.create()
	model.light(false, false)
	model.show_destination("")
	add_child(model)
	for shape in shapes:
		var node := CollisionShape3D.new()
		node.shape = shape
		add_child(node)
	transform = at


func _physics_process(delta: float) -> void:
	age += delta


## Struck by something much heavier than a car: it leaves in the direction of the blow, turning about the place where it was hit.
func shove(along: Vector3, aside: Vector3, closing: float, at: Vector3) -> void:
	var push := along * closing * 0.72 + aside * clampf(closing * 0.16, 1.0, 7.0) + Vector3.UP * clampf(closing * 0.06, 0.5, 2.6)
	linear_velocity += push
	var arm := at - global_position
	arm.y = 0.0
	var turn := arm.cross(along).y / (LONG * 0.5)  # -1 to 1: struck at one end or the other
	angular_velocity += Vector3.UP * turn * clampf(closing * 0.07, 0.3, 2.2) + Vector3.UP.cross(along) * clampf(closing * 0.02, 0.1, 0.7)
