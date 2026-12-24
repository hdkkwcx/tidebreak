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
