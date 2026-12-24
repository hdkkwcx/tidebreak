class_name CharacterRagdoll
extends PhysicalBoneSimulator3D
## Physics bodies for a limp character. Built only when needed and frozen once it comes to rest.

signal settled

## bone, bone at its far end, radius, mass in kg, joint limits in degrees: bend low, bend high, sideways, twist
const PARTS := [
	["pelvis", "spine_02", 0.125, 14.0, 0, 0, 0, 0],
	["spine_02", "neck_01", 0.135, 24.0, -25, 35, 18, 22],
	["Head", "", 0.095, 5.0, -35, 35, 25, 45],
	["upperarm_l", "lowerarm_l", 0.048, 2.4, -80, 80, 75, 50], ["upperarm_r", "lowerarm_r", 0.048, 2.4, -80, 80, 75, 50],
	["lowerarm_l", "hand_l", 0.040, 1.8, 0, 0, 0, 0], ["lowerarm_r", "hand_r", 0.040, 1.8, 0, 0, 0, 0],
	["thigh_l", "calf_l", 0.072, 8.5, -70, 40, 30, 25], ["thigh_r", "calf_r", 0.072, 8.5, -70, 40, 30, 25],
	["calf_l", "foot_l", 0.052, 4.0, 0, 0, 0, 0], ["calf_r", "foot_r", 0.052, 4.0, 0, 0, 0, 0],
]
const LONGEST := 9.0
const STILL := 0.12

var _parts: Array[PhysicalBone3D] = []
var _age := 0.0
var _quiet := 0.0
var _resting := false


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
	body.angular_damp = 2.2
	body.collision_layer = 0
	body.collision_mask = 0b1101
	if part[0] in ["pelvis"]:
		body.joint_type = PhysicalBone3D.JOINT_TYPE_NONE
	else:
		body.joint_type = PhysicalBone3D.JOINT_TYPE_6DOF
		var limits := [part[4], part[5], part[7], part[6]]
		if part[4] == 0 and part[5] == 0:  # elbows and knees bend one way only
			limits = [0, 140, 5, 4] if part[0].begins_with("calf") else [-140, 0, 40, 4]
		_limit(body, "x", limits[0], limits[1])
		_limit(body, "y", -limits[2], limits[2])
		_limit(body, "z", -limits[3], limits[3])
	return body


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
	for body in _parts:
		fastest = maxf(fastest, body.linear_velocity.length())
	_quiet = _quiet + delta if fastest < STILL else 0.0
	if _quiet > 0.5 or _age > LONGEST:
		_rest()


## Keeps the final pose without any physics cost.
func _rest() -> void:
	_resting = true
	var bones := get_skeleton()
	var poses: Array[Transform3D] = []
	for i in bones.get_bone_count():
		poses.append(bones.get_bone_pose(i))
	physical_bones_stop_simulation()
	for body in _parts:
		body.queue_free()
	_parts.clear()
	active = false
	for i in poses.size():
		bones.set_bone_pose(i, poses[i])
	settled.emit()


func is_resting() -> bool:
	return _resting


## Centre of the hips in world space, for cameras and pickups.
func position_now() -> Vector3:
	var bones := get_skeleton()
	return bones.global_transform * bones.get_bone_global_pose(bones.find_bone("pelvis")).origin
