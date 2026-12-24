class_name Climb
extends RefCounted
## Finds ledges a person can pull themselves onto.

const MASK := 0b1101


## The spot on top of the ledge ahead, or INF. Heights are above the feet.
static func find(space: PhysicsDirectSpaceState3D, feet: Vector3, way: Vector3, lowest: float, highest: float, skip: Array[RID]) -> Vector3:
	way.y = 0.0
	way = way.normalized()
	var wall := {}
	for at: float in [0.45, 0.9, 1.4]:
		wall = _ray(space, feet + Vector3.UP * at, way * 0.95, skip)
		if not wall.is_empty() and absf(wall.normal.y) < 0.5:
			break
		wall = {}
	if wall.is_empty():
		return Vector3.INF
	return _top(space, feet, Vector3(wall.position.x, feet.y, wall.position.z) + way * 0.38, lowest, highest, skip)


## The nearest dry footing up a bank or quay that slopes too steeply to walk, or INF.
static func find_bank(space: PhysicsDirectSpaceState3D, feet: Vector3, way: Vector3, highest: float, skip: Array[RID]) -> Vector3:
	way.y = 0.0
	way = way.normalized()
	for i in 18:
		var spot := _top(space, feet, feet + way * (0.4 + 0.3 * i), 1.5, highest, skip)
		if spot.is_finite():
			return spot
	return Vector3.INF


## Standing room on whatever lies under `over`, between two heights above the feet.
static func _top(space: PhysicsDirectSpaceState3D, feet: Vector3, over: Vector3, lowest: float, highest: float, skip: Array[RID]) -> Vector3:
	var above := Vector3(over.x, feet.y + highest + 0.4, over.z)
	var top := _ray(space, above, Vector3.DOWN * (highest + 0.4 - lowest), skip)
	if top.is_empty() or top.normal.y < 0.7:
		return Vector3.INF
	# There must be room to crouch up there, and nothing overhead on the way.
	var room := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.28
	body.height = 1.1
	room.shape = body
	room.transform.origin = top.position + Vector3.UP * 0.66
	room.collision_mask = MASK
	room.exclude = skip
	if not space.intersect_shape(room, 1).is_empty():
		return Vector3.INF
	if not _ray(space, feet + Vector3.UP * 0.9, Vector3.UP * maxf(top.position.y - feet.y + 0.2, 0.3), skip).is_empty():
		return Vector3.INF
	return top.position


static func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, motion: Vector3, skip: Array[RID]) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + motion, MASK, skip))
