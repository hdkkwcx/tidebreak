class_name CharacterRagdoll
extends PhysicalBoneSimulator3D
## Physics bodies for a limp character. Built only when needed and frozen once it comes to rest.

signal settled

## bone, bone at its far end, radius, mass in kg, joint limits in degrees: bend low, bend high, sideways, twist
const PARTS := [
	["pelvis", "spine_02", 0.125, 14.0, 0, 0, 0, 0],
	["spine_02", "neck_01", 0.135, 24.0, -25, 35, 18, 22],
	["Head", "", 0.095, 5.0, -30, 30, 20, 38],
	["upperarm_l", "lowerarm_l", 0.048, 2.4, -80, 80, 75, 50], ["upperarm_r", "lowerarm_r", 0.048, 2.4, -80, 80, 75, 50],
	["lowerarm_l", "hand_l", 0.040, 1.8, 0, 0, 0, 0], ["lowerarm_r", "hand_r", 0.040, 1.8, 0, 0, 0, 0],
	["thigh_l", "calf_l", 0.072, 8.5, -70, 40, 30, 25], ["thigh_r", "calf_r", 0.072, 8.5, -70, 40, 30, 25],
	["calf_l", "foot_l", 0.052, 4.0, 0, 0, 0, 0], ["calf_r", "foot_r", 0.052, 4.0, 0, 0, 0, 0],
]
const FOLDED := 126.0  # how far elbows and knees close, counted from a straight limb
const LONGEST := 9.0
const STILL := 0.12

var _parts: Array[PhysicalBone3D] = []
var _age := 0.0
var _quiet := 0.0
var _resting := false
var _centre := Vector3.ZERO


func start(velocity: Vector3, blow: Vector3, at: Vector3) -> void:
	var bones := get_skeleton()
	var size := bones.global_basis.get_scale().y
	for part: Array in PARTS:
		_parts.append(_make(bones, part, size))
	physical_bones_start_simulation()
	var nearest := _parts[1]
	for body in _parts:
		body.linear_velocity = velocity
		if at.is_finite() and body.global_position.distance_to(at) < nearest.global_position.distance_to(at):
			nearest = body
	if not blow.is_zero_approx():
		nearest.apply_central_impulse(blow)


func _make(bones: Skeleton3D, part: Array, size: float) -> PhysicalBone3D:
	var body := PhysicalBone3D.new()
	var bone := bones.find_bone(part[0])
	var pose := bones.get_bone_global_pose(bone)
	var reach := Vector3.UP * 0.17  # the head has no bone at its crown
	if part[1] != "":
		reach = pose.affine_inverse() * bones.get_bone_global_pose(bones.find_bone(part[1])).origin
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = part[2]
	capsule.height = maxf(reach.length() + capsule.radius * 0.9, capsule.radius * 2.0 + 0.01)
	collider.shape = capsule
	collider.quaternion = Quaternion(Vector3.UP, reach.normalized())
	body.add_child(collider)
	body.name = part[0] + "_body"
	add_child(body)
	body.bone_name = part[0]
	body.body_offset = Transform3D(Basis.IDENTITY, reach * 0.5)
	body.joint_offset = Transform3D(Basis.IDENTITY, -reach * 0.5)
	body.mass = part[3]
	body.friction = 0.9
	body.bounce = 0.0
	body.linear_damp = 0.15
	body.angular_damp = 4.0
	body.collision_layer = 0
	body.collision_mask = 0b1101
	PhysicsServer3D.body_set_enable_continuous_collision_detection(body.get_rid(), true)  # thrown off at speed, or a floor may be missed
	if part[0] in ["pelvis"]:
		body.joint_type = PhysicalBone3D.JOINT_TYPE_NONE
	else:
		body.joint_type = PhysicalBone3D.JOINT_TYPE_6DOF
		# The joint takes the pose it is made in as zero, so limits given from rest are shifted by the bend
		# already there. It also counts angles the other way round.
		var bend := _bend_from_rest(bones, bone, bones.find_bone(_joined_to(part[0])))
		var spread := [part[7], part[6]]
		var low: float = part[4]
		var high: float = part[5]
		if low == 0 and high == 0:  # elbows and knees bend one way only
			var already := flex(bones, bone, bones.get_bone_rest(bone).basis)  # the rest pose has bent elbows
			# A hard knock pushes elbows some 15 degrees past their limits, so those stop short of straight.
			low = (2.0 if part[0].begins_with("calf") else 16.0) - already
			high = FOLDED - already
			spread = [6, 5] if part[0].begins_with("calf") else [40, 5]
		_limit(body, "x", bend.x - high, bend.x - low)
		_limit(body, "y", bend.y - spread[0], bend.y + spread[0])
		_limit(body, "z", bend.z - spread[1], bend.z + spread[1])
	return body


## How far an elbow or knee is bent from straight, in degrees. Below zero it bends the wrong way.
static func flex(bones: Skeleton3D, bone: int, basis: Basis) -> float:
	var rest := bones.get_bone_rest(bone).basis.get_rotation_quaternion()
	var turned := (rest.inverse() * basis.get_rotation_quaternion()).normalized().get_euler(EULER_ORDER_XYZ).x
	return rad_to_deg(turned + rest.get_euler(EULER_ORDER_XYZ).x)


## The bone whose body this one hangs from.
static func _joined_to(bone: String) -> String:
	if bone.begins_with("lowerarm"):
		return bone.replace("lowerarm", "upperarm")
	if bone.begins_with("calf"):
		return bone.replace("calf", "thigh")
	return "pelvis" if bone.begins_with("thigh") or bone == "spine_02" else "spine_02"


## Degrees about the bone's own axes between its pose now and at rest, both seen from the body it hangs from.
static func _bend_from_rest(bones: Skeleton3D, bone: int, from: int) -> Vector3:
	var now := (bones.get_bone_global_pose(from).basis.inverse() * bones.get_bone_global_pose(bone).basis).get_rotation_quaternion()
	var rest := (bones.get_bone_global_rest(from).basis.inverse() * bones.get_bone_global_rest(bone).basis).get_rotation_quaternion()
	return (rest.inverse() * now).normalized().get_euler(EULER_ORDER_XYZ) * rad_to_deg(1.0)


func _limit(body: PhysicalBone3D, axis: String, low: float, high: float) -> void:
	var stem := "joint_constraints/%s/" % axis
	body.set(stem + "linear_limit_enabled", true)
	body.set(stem + "linear_limit_upper", 0.0)
	body.set(stem + "linear_limit_lower", 0.0)
	body.set(stem + "angular_limit_enabled", true)
	body.set(stem + "angular_limit_lower", low)
	body.set(stem + "angular_limit_upper", high)


func _physics_process(delta: float) -> void:
	if _resting:
		return
	_age += delta
	var fastest := 0.0
	var calm := maxf(0.0, _age - 2.0)  # a body twitching against its own joints should not go on for ever
	for body in _parts:
		body.linear_damp = 0.15 + calm * 1.5
		body.angular_damp = 4.0 + calm * 4.0
		fastest = maxf(fastest, body.linear_velocity.length())
	_quiet = _quiet + delta if fastest < STILL else 0.0
	if _quiet > 0.5 or _age > LONGEST:
		rest()


## Keeps the final pose without any physics cost.
func _rest() -> void:
	var bones := get_skeleton()
	var poses: Array[Transform3D] = []
	for i in bones.get_bone_count():
		poses.append(bones.get_bone_pose(i))
	_finish.call_deferred(poses)


func _finish(poses: Array[Transform3D]) -> void:
	var bones := get_skeleton()
	_centre = position_now()
	physical_bones_stop_simulation()
	for body in _parts:
		body.queue_free()
	_parts.clear()
	active = false
	for i in poses.size():
		bones.set_bone_pose(i, poses[i])
	settled.emit()


## Lets it lie as it is from now on. The skeleton only holds the limp pose while modifiers run, and falls back to the clip afterwards.
func rest() -> void:
	if not _resting:
		_resting = true
		modification_processed.connect(_rest, CONNECT_ONE_SHOT)


## Never touches this body, such as the motorcycle it was sitting on.
func spare(what: PhysicsBody3D) -> void:
	for body in _parts:
		body.add_collision_exception_with(what)


## Metres per second of the hips.
func pace() -> float:
	return 0.0 if _parts.is_empty() else _parts[0].linear_velocity.length()


## The way its feet point from its head, along the ground.
func lies_towards() -> Vector3:
	var bones := get_skeleton()
	var at := bones.global_transform
	var way := at * bones.get_bone_global_pose(bones.find_bone("pelvis")).origin - at * bones.get_bone_global_pose(bones.find_bone("Head")).origin
	way.y = 0.0
	return way.normalized() if way.length() > 0.05 else Vector3.FORWARD


func is_resting() -> bool:
	return _resting


## Whether the bodies are gone and the bones hold the pose by themselves.
func is_done() -> bool:
	return _resting and _parts.is_empty()


## Centre of the hips in world space, for cameras and pickups.
func position_now() -> Vector3:
	return _centre if _parts.is_empty() else _parts[0].global_position
