class_name Footing
extends RefCounted
## Lets people walk up kerbs. The round foot of a capsule meets a kerb at a steeper angle than anyone can walk up, so the
## limit is raised, but only while the thing ahead is a low ledge with a flat top. Steep hillsides stay too steep.

const TALLEST := 0.21
const KERB_ANGLE := deg_to_rad(73)
const LOOK := 0.05


## Call just before move_and_slide(). usual is the steepest slope this body may walk up otherwise.
static func over_kerbs(body: CharacterBody3D, usual: float, delta: float) -> void:
	body.floor_max_angle = KERB_ANGLE if _meets_kerb(body, usual, delta) else usual


static func _meets_kerb(body: CharacterBody3D, usual: float, delta: float) -> bool:
	var way := Vector3(body.velocity.x, 0, body.velocity.z)
	if way.length_squared() < 0.01 or body.velocity.y > 0.5:
		return false
	var hit := KinematicCollision3D.new()
	if not body.test_move(body.global_transform, way * delta + way.normalized() * LOOK, hit):
		return false
	var normal := hit.get_normal()
	if normal.y > cos(usual) or not hit.get_collider() is StaticBody3D:
		return false
	var inward := -Vector3(normal.x, 0, normal.z).normalized()
	var feet := body.global_position.y
	var above := hit.get_position() + inward * 0.06
	above.y = feet + TALLEST + 0.02
	var top := body.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(above, above + Vector3.DOWN * (TALLEST + 0.04), 1, [body.get_rid()]))
	return not top.is_empty() and top.normal.y > 0.8 and top.position.y > feet - 0.02


## On the ground under the hips of a limp body, or as near to there as its owner has room to stand.
static func where_it_lies(body: CharacterBody3D, capsule: CapsuleShape3D, hips: Vector3, feet: Vector3) -> Transform3D:
	var space := body.get_world_3d().direct_space_state
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = capsule
	room.collision_mask = 0b101
	room.exclude = [body.get_rid()]
	var facing := Basis.looking_at(feet, Vector3.UP)
	for out: float in [0.0, 0.5, 1.0, 1.6, 2.4]:
		for turn in 8 if out > 0.0 else 1:
			var over := hips + feet * 0.23 + Vector3.FORWARD.rotated(Vector3.UP, turn * TAU / 8.0) * out + Vector3.UP * 0.9
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * 4.0, 0b101, [body.get_rid()]))
			if hit.is_empty() or hit.normal.y < 0.6 or hit.collider is Bike:
				continue
			room.transform = Transform3D(Basis.IDENTITY, hit.position + Vector3.UP * (capsule.height * 0.5 + 0.12))
			if space.intersect_shape(room, 1).is_empty():
				return Transform3D(facing, hit.position + Vector3.UP * 0.03)
	return Transform3D(facing, body.global_position + Vector3.UP * 0.1)
