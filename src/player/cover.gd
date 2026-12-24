class_name Cover
extends RefCounted
## Finds walls, crates and cars to shelter behind.

const MASK := 0b1101  # world, vehicles, props
const REACH := 1.25
const LOW := 0.55  # everything that counts as cover is solid at this height
const HIGH := 1.45  # solid here too means it hides someone standing

var normal := Vector3.FORWARD
var point := Vector3.ZERO  # on the surface, at the feet's height
var low := true
var body: Object


## The nearest shelter around the wanted direction, or null.
static func find(space: PhysicsDirectSpaceState3D, feet: Vector3, wanted: Vector3, skip: Array[RID], reach := REACH) -> Cover:
	var best: Cover
	var best_score := INF
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
		var way := wanted.rotated(Vector3.UP, turn)
		var hit := _ray(space, feet + Vector3.UP * LOW, way * reach, skip)
		if hit.is_empty() or absf(hit.normal.y) > 0.45:
			continue
		var score: float = feet.distance_to(hit.position) + absf(turn) * 0.35
		if score < best_score:
			best_score = score
			best = Cover.new()
			best.normal = Vector3(hit.normal.x, 0, hit.normal.z).normalized()
			best.point = Vector3(hit.position.x, feet.y, hit.position.z)
			best.low = _ray(space, feet + Vector3.UP * HIGH, -best.normal * (reach + 0.3), skip).is_empty()
			best.body = hit.collider
	return best


## The same shelter seen from another spot along it, or null past its end.
func follow(space: PhysicsDirectSpaceState3D, feet: Vector3, skip: Array[RID]) -> Cover:
	var hit := _ray(space, feet + Vector3.UP * LOW, -normal * 1.0, skip)
	if hit.is_empty() or absf(hit.normal.y) > 0.45 or normal.dot(hit.normal) < 0.6:
		return null
	var next := Cover.new()
	next.normal = Vector3(hit.normal.x, 0, hit.normal.z).normalized()
	next.point = Vector3(hit.position.x, feet.y, hit.position.z)
	next.low = _ray(space, feet + Vector3.UP * HIGH, -normal * 1.0, skip).is_empty()
	next.body = hit.collider
	return next


static func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, motion: Vector3, skip: Array[RID]) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + motion, MASK, skip))
