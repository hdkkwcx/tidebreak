class_name StreetThing
extends RigidBody3D
## A carton or a wheeled bin: stands in the street and can be knocked over, unless one of a crew has it in hand.

const SCENE := preload("res://assets/vehicles/street_things.glb")
const SIZES := {&"Carton": Vector3(0.46, 0.36, 0.38), &"Bin": Vector3(0.58, 1.04, 0.70)}
const LIDS: Array[Color] = [Color(0.16, 0.30, 0.22, 0.0), Color(0.24, 0.17, 0.11, 0.0), Color(0.12, 0.20, 0.33, 0.0)]
const RUNG := 1.31  # radians the lid falls back when it is tipped out

var kind: StringName
var lid: MeshInstance3D
var held := false


static func create(what: StringName, colour := 0) -> StreetThing:
	var thing := StreetThing.new()
	thing.kind = what
	var size: Vector3 = SIZES[what]
	thing.mass = 6.0 if what == &"Carton" else 22.0
	thing.collision_layer = 1 << 3
	thing.collision_mask = 0b1111
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = size.y * 0.5
	thing.add_child(shape)
	thing.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	thing.center_of_mass = Vector3(0.0, size.y * 0.36, 0.0)
	var source := SCENE.instantiate()
	for part: StringName in [what] if what == &"Carton" else [what, &"BinLid"]:
		var mesh := source.find_child(String(part)) as MeshInstance3D
		mesh.owner = null
		mesh.get_parent().remove_child(mesh)
		for i in mesh.mesh.get_surface_count():
			var found := mesh.mesh.surface_get_material(i)
			if not found is ShaderMaterial:
				mesh.mesh.surface_set_material(i, VehicleModel.material(found.resource_name if found else "Detail"))
		mesh.set_instance_shader_parameter(&"paint", LIDS[colour % LIDS.size()])
		mesh.set_instance_shader_parameter(&"wear", Vector4(0.0, 0.0, 0.0, 0.0 if what == &"Carton" else 0.35))
		mesh.visibility_range_end = 90.0
		thing.add_child(mesh)
		if part == &"BinLid":
			thing.lid = mesh
	source.free()
	return thing


## Taken in hand: nothing moves it any more but whoever holds it.
func hold(on: bool) -> void:
	held = on
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC  # a kinematic one flings whoever stands on it when it changes hands
	freeze = on
	collision_layer = 0 if on else 1 << 3
	collision_mask = 0 if on else 0b1111


## Puts it down with its front the way of `ahead`, on the ground below.
func put_down(at: Vector3, ahead: Vector3) -> void:
	var flat := Vector3(ahead.x, 0.0, ahead.z).normalized()
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.9, at + Vector3.DOWN * 1.2, 1))
	global_transform = Transform3D(Basis.looking_at(flat, Vector3.UP), (hit.position if not hit.is_empty() else at) + Vector3.UP * 0.01)
	hold(false)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO


## Whether somebody stands on top of it.
func bears() -> bool:
	var size: Vector3 = SIZES[kind]
	var room := BoxShape3D.new()
	room.size = Vector3(size.x, 0.3, size.z)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = room
	query.collision_mask = 1 << 1
	query.transform = global_transform.translated_local(Vector3.UP * (size.y + 0.2))
	return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func is_upright() -> bool:
	return global_basis.y.y > 0.8


## Opens the lid, 0 shut to 1 fallen right back.
func open(amount: float) -> void:
	if lid:
		lid.rotation.x = amount * RUNG * 1.6
