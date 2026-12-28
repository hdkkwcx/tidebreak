class_name DriverPose
extends SkeletonModifier3D
## Puts a seated character's hands on this car's wheel and feet on its pedals, over the shared driving clip.
## Does nothing for a skeleton whose bones it does not know.

const RIM := 0.175
const LIMBS := [
	["upperarm_", "lowerarm_", "hand_"],
	["thigh_", "calf_", "foot_"],
]

var car: Car

var _bones := {}


static func seat_in(which: Car, person: Node3D) -> DriverPose:
	for skeleton: Skeleton3D in person.find_children("*", "Skeleton3D", true, false):
		if skeleton.find_bone("hand_l") >= 0:
			var pose := RiderPose.new() if which is Bike else DriverPose.new()
			pose.car = which
			skeleton.add_child(pose)
			return pose
	return null


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if not skeleton or not is_instance_valid(car) or not car.is_inside_tree():
		return
	var to_rig := skeleton.global_transform.affine_inverse() * car.global_transform
	var spec := car.spec
	var column := Basis(Vector3.RIGHT, deg_to_rad(spec.column))
	var turn := Basis(Vector3.BACK, clampf(-car.steer_angle * 1.1, -0.6, 0.6))
	# Leaning back in a low car, the upper spine and neck curl forward to keep the eyes on the road.
	var pitch := to_rig.basis.x.normalized()
	_bow(skeleton, "spine_02", pitch, -maxf(spec.recline - 18.0, 0.0) * 1.3)
	_bow(skeleton, "neck_01", pitch, -spec.recline * 0.5)
	for side: String in ["L", "R"]:
		var out := -1.0 if side == "L" else 1.0
		# The wrist sits a little behind and outside the rim; the fingers close over it.
		var grip := column * (turn * Vector3(out * RIM, 0.03, 0.0) + Vector3(out * 0.01, -0.02, 0.06))
		_reach(skeleton, LIMBS[0], side, to_rig * (spec.steering + grip), to_rig.basis * Vector3(out * 0.6, -1.0, 0.25))
		var pedal := Vector3(spec.seat.x + (0.11 if out > 0.0 else -0.12), spec.pedals.x, spec.pedals.y)
		_reach(skeleton, LIMBS[1], side, to_rig * pedal, to_rig.basis * Vector3(out * 0.12, 1.0, -0.3), Basis(pitch, deg_to_rad(28.0 - spec.recline)))


func _bow(skeleton: Skeleton3D, bone: String, axis: Vector3, degrees: float) -> void:
	var id := skeleton.find_bone(bone)
	if id >= 0:
		var pose := skeleton.get_bone_global_pose(id)
		pose.basis = Basis(axis, deg_to_rad(degrees)) * pose.basis
		skeleton.set_bone_global_pose(id, pose)


## Two-bone reach: bends the middle joint towards `pole` and turns the end bone by `extra`.
func _reach(skeleton: Skeleton3D, limb: Array, side: String, target: Vector3, pole: Vector3, extra := Basis.IDENTITY) -> void:
	var ids: Array[int] = []
	for part: String in limb:
		var bone: String = part + side.to_lower()
		if not _bones.has(bone):
			_bones[bone] = skeleton.find_bone(bone)
		if _bones[bone] < 0:
			return
		ids.append(_bones[bone])
	var a := skeleton.get_bone_global_pose(ids[0])
	var b := skeleton.get_bone_global_pose(ids[1])
	var c := skeleton.get_bone_global_pose(ids[2])
	var upper := a.origin.distance_to(b.origin)
	var lower := b.origin.distance_to(c.origin)
	var line := target - a.origin
	var reach := clampf(line.length(), absf(upper - lower) + 0.02, (upper + lower) * 0.995)
	var along := line.normalized()
	var bend := (pole - along * pole.dot(along)).normalized()
	var near := (upper * upper + reach * reach - lower * lower) / (2.0 * reach)
	var joint := a.origin + along * near + bend * sqrt(maxf(upper * upper - near * near, 0.0))
	var end := a.origin + along * reach
	var first := Quaternion((b.origin - a.origin).normalized(), (joint - a.origin).normalized())
	var second := Quaternion((c.origin - b.origin).normalized(), (end - joint).normalized())
	var tip := extra * c.basis if extra != Basis.IDENTITY else Basis(second) * c.basis
	skeleton.set_bone_global_pose(ids[0], Transform3D(Basis(first) * a.basis, a.origin))
	skeleton.set_bone_global_pose(ids[1], Transform3D(Basis(second) * b.basis, joint))
	skeleton.set_bone_global_pose(ids[2], Transform3D(tip, end))
