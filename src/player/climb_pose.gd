class_name ClimbPose
extends DriverPose
## Hands and feet from rung to rung while Ines is on a ladder.

var body: Node3D
var climbed := 0.0  # metres


static func on(person: Node3D, model: Node3D) -> ClimbPose:
	for skeleton: Skeleton3D in model.find_children("*", "Skeleton3D", true, false):
		if skeleton.find_bone("hand_l") >= 0:
			var pose := ClimbPose.new()
			pose.body = person
			skeleton.add_child(pose)
			return pose
	return null


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if not skeleton or not is_instance_valid(body):
		return
	var to_rig := skeleton.global_transform.affine_inverse() * body.global_transform
	for side: String in ["L", "R"]:
		var out := -1.0 if side == "L" else 1.0
		_reach(skeleton, LIMBS[0], side, to_rig * Vector3(out * 0.2, _hold(0.0 if out < 0.0 else 0.5) + 1.34, -0.36), to_rig.basis * Vector3(out * 0.7, -1.0, 0.2))
		_reach(skeleton, LIMBS[1], side, to_rig * Vector3(out * 0.12, _hold(0.5 if out < 0.0 else 0.0) + 0.16, -0.3), to_rig.basis * Vector3(out * 0.3, 0.3, -1.0))


## How far above its lowest place a hand or foot is: it stays on its rung while she rises past it, then goes up two rungs at once.
func _hold(phase: float) -> float:
	var step := Ladder.RUNG * 2.0
	var turn := climbed / step + phase
	return (floorf(turn) + smoothstep(0.55, 1.0, turn - floorf(turn)) - turn) * step + step * 0.5
