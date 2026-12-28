class_name RiderPose
extends DriverPose
## Hands on the grips, which turn with the fork, feet on the pegs or the floor, and one on the ground while the bike stands still.

const GROUND := 0.085  # height of the ankle over the sole
const FOOT_OUT := 0.30


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if not skeleton or not is_instance_valid(car) or not car.is_inside_tree():
		return
	var bike := car as Bike
	var spec := bike.bike()
	var to_rig := skeleton.global_transform.affine_inverse() * bike.global_transform
	var pitch := to_rig.basis.x.normalized()
	# The back curls over the tank and the neck brings the eyes back to the road.
	_bow(skeleton, "spine_02", pitch, minf(spec.recline + 6.0, 0.0) * 0.55)
	_bow(skeleton, "neck_01", pitch, -minf(spec.recline + 6.0, 0.0) * 1.1)
	if not bike.fallen:
		_bow(skeleton, "neck_01", to_rig.basis.z.normalized(), rad_to_deg(bike.lean) * 0.4)  # eyes level with the road in a bend
	for side: String in ["L", "R"]:
		var out := -1.0 if side == "L" else 1.0
		var grip := bike.on_fork(spec.bar * Vector3(out, 1, 1) + Vector3(out * 0.005, 0.035, 0.085))
		_reach(skeleton, LIMBS[0], side, to_rig * grip, to_rig.basis * Vector3(out * 0.9, -0.75, 0.35))
		var foot := spec.pegs * Vector3(out, 1, 1)
		if out < 0.0 and bike.foot_down > 0.0:
			var down := bike.to_local(_on_ground(bike, Vector3(-FOOT_OUT, 0.0, spec.seat.z - 0.10)))
			foot = foot.lerp(down, smoothstep(0.0, 1.0, bike.foot_down)) + Vector3(-0.08, 0.05, 0) * sin(bike.foot_down * PI)
		_reach(skeleton, LIMBS[1], side, to_rig * foot, to_rig.basis * Vector3(out * 0.22, 0.7, -1.0), Basis(pitch, deg_to_rad(-spec.recline)))


## The ground is taken as level with where the wheels stand.
func _on_ground(bike: Bike, at: Vector3) -> Vector3:
	var world := bike.global_position + Basis(Vector3.UP, bike.global_rotation.y) * at
	return world + Vector3.UP * GROUND
