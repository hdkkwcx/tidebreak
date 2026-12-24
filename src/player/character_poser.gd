class_name CharacterPoser
extends SkeletonModifier3D
## Adjusts the clip pose each frame: foot placement, aiming, flinching and head turning.
##
## All work is skipped for layers that are idle, so a pedestrian who is only walking pays almost nothing.

const REACH_UP := 0.45
const REACH_DOWN := 0.5
const UPPER: Array[StringName] = [&"spine_01", &"spine_02", &"spine_03", &"neck_01", &"Head",
	&"clavicle_l", &"upperarm_l", &"lowerarm_l", &"hand_l", &"clavicle_r", &"upperarm_r", &"lowerarm_r", &"hand_r"]

var aiming := false
var aim_pitch := 0.0
var aim_yaw := 0.0
var looking := false
var look_point := Vector3.ZERO
var place_feet := false
## Seconds since the last pose update, set by the model because distant characters skip frames.
var elapsed := 0.0

var _model: CharacterModel
var _bones: Skeleton3D
var _aim_weight := 0.0
var _look_weight := 0.0
var _look := Vector2.ZERO  # yaw, pitch
var _overlay := &""
var _overlay_time := 0.0
var _overlay_rate := 1.0
var _lean := Vector3.ZERO  # axis times angle, in skeleton space
var _lean_speed := Vector3.ZERO
var _legs: Array[Leg] = []
var _drop := 0.0
var _feet_weight := 0.0
var _pelvis := -1
var _spine := PackedInt32Array()
var _neck := -1
var _head := -1

static var _upper: PackedInt32Array
static var _tracks := {}  # clip -> track index for each bone, -1 if none
static var _held := {}  # clip -> pose of every upper bone at its first frame
static var _aim_turn := Quaternion.IDENTITY


class Leg:
	var thigh: int
	var calf: int
	var foot: int
	var rise := 0.0
	var normal := Vector3.UP
	var target_rise := 0.0
	var target_normal := Vector3.UP
	var ankle := Vector3.ZERO


func setup(model: CharacterModel) -> void:
	_model = model
	_bones = model.skeleton
	_pelvis = _bones.find_bone("pelvis")
	_spine = [_bones.find_bone("spine_01"), _bones.find_bone("spine_02"), _bones.find_bone("spine_03")]
	_neck = _bones.find_bone("neck_01")
	_head = _bones.find_bone("Head")
	for side: String in ["l", "r"]:
		var leg := Leg.new()
		leg.thigh = _bones.find_bone("thigh_" + side)
		leg.calf = _bones.find_bone("calf_" + side)
		leg.foot = _bones.find_bone("foot_" + side)
		_legs.append(leg)
	if _upper.is_empty():
		for bone in UPPER:
			_upper.append(_bones.find_bone(bone))
		for i in _bones.get_bone_count():
			var stem := _bones.get_bone_name(i).get_slice("_", 0)
			if stem in ["thumb", "index", "middle", "ring", "pinky"]:
				_upper.append(i)


func wake() -> void:
	active = true


## Lets go of the ground without easing out, for a sudden change such as sitting down in a car.
func lift_feet() -> void:
	_feet_weight = 0.0


## Plays a clip over the upper body, stretched to `seconds` if given.
func overlay(clip: StringName, seconds := 0.0) -> void:
	_overlay = clip
	_overlay_rate = CharacterModel.library().get_animation(clip).length / seconds if seconds > 0.0 else 1.0
	_overlay_time = 0.0


func push(direction: Vector3, strength: float) -> void:
	# A blow travelling along d tips the chest about the horizontal axis square to d.
	_lean_speed += Vector3.UP.cross(direction.slide(Vector3.UP)) * 7.0 * strength + Vector3.UP * randf_range(-2.0, 2.0) * strength


func _physics_process(_delta: float) -> void:
	if place_feet and _model.ragdoll == null:
		_probe_ground()


func _probe_ground() -> void:
	var space := _model.get_world_3d().direct_space_state
	var frame := _bones.global_transform
	for leg in _legs:
		var above := frame * Vector3(leg.ankle.x, 0.0, leg.ankle.z)
		var query := PhysicsRayQueryParameters3D.create(above + Vector3.UP * REACH_UP, above + Vector3.DOWN * REACH_DOWN, 1)
		var hit := space.intersect_ray(query)
		if hit.is_empty() or (hit.normal as Vector3).y < 0.6:
			leg.target_rise = 0.0
			leg.target_normal = Vector3.UP
		else:
			leg.target_rise = (hit.position as Vector3).y - _model.global_position.y
			leg.target_normal = _model.global_basis.orthonormalized().inverse() * (hit.normal as Vector3)
			leg.target_normal = Vector3(-leg.target_normal.x, leg.target_normal.y, -leg.target_normal.z)  # the rig faces +Z


func _process_modification_with_delta(delta: float) -> void:
	var step := maxf(elapsed, delta)
	elapsed = 0.0
	_ground(step)
	_aim(step)
	_flinch(step)
	_turn_head(step)


# ---- Feet ------------------------------------------------------------------------------------------------------------

func _ground(step: float) -> void:
	_feet_weight = move_toward(_feet_weight, 1.0 if place_feet else 0.0, step * 4.0)
	for leg in _legs:
		leg.ankle = _bones.get_bone_global_pose(leg.foot).origin
	if _feet_weight <= 0.0:
		return
	var ease_in := 1.0 - exp(-14.0 * step)
	var lowest := 0.0
	var moved := false
	for leg in _legs:
		leg.rise = lerpf(leg.rise, leg.target_rise, ease_in)
		leg.normal = leg.normal.lerp(leg.target_normal, ease_in).normalized()  # slerp fails on nearly equal vectors
		lowest = minf(lowest, leg.rise)
		moved = moved or absf(leg.rise) > 0.003 or leg.normal.y < 0.9995
	_drop = lerpf(_drop, lowest, ease_in)
	if not moved and absf(_drop) < 0.003:
		return
	var scale_up := _bones.global_basis.get_scale().y
	_bones.set_bone_pose_position(_pelvis, _bones.get_bone_pose_position(_pelvis) + _to_parent(_pelvis, Vector3.UP * _drop * _feet_weight / scale_up))
	for leg in _legs:
		var foot := _bones.get_bone_global_pose(leg.foot)
		var goal := leg.ankle + Vector3.UP * leg.rise * _feet_weight / scale_up
		_solve_leg(leg, goal)
		# The sole follows the slope while it is near the ground and swings freely above it.
		var planted := clampf(1.0 - (leg.ankle.y - 0.13) / 0.12, 0.0, 1.0) * _feet_weight
		var tilt := Quaternion(Vector3.UP, leg.normal)
		_set_global_rotation(leg.foot, Quaternion.IDENTITY.slerp(tilt, planted) * foot.basis.get_rotation_quaternion())


func _to_parent(bone: int, offset: Vector3) -> Vector3:
	return _bones.get_bone_global_pose(_bones.get_bone_parent(bone)).basis.inverse() * offset


## Two-bone reach that keeps the knee in the plane the clip put it in.
func _solve_leg(leg: Leg, goal: Vector3) -> void:
	var hip := _bones.get_bone_global_pose(leg.thigh)
	var knee := _bones.get_bone_global_pose(leg.calf)
	var ankle := _bones.get_bone_global_pose(leg.foot).origin
	var upper := hip.origin.distance_to(knee.origin)
	var lower := knee.origin.distance_to(ankle)
	var reach := goal - hip.origin
	var distance := clampf(reach.length(), absf(upper - lower) + 0.02, upper + lower - 0.002)
	var along := reach.normalized()
	var pole := (knee.origin - hip.origin).slide(along)
	if pole.length_squared() < 0.0001:
		pole = Vector3.BACK.slide(along)
	pole = pole.normalized()
	var bend := (upper * upper + distance * distance - lower * lower) / (2.0 * upper * distance)
	var angle := acos(clampf(bend, -1.0, 1.0))
	var new_knee := hip.origin + (along * cos(angle) + pole * sin(angle)) * upper
	var turn := Quaternion((knee.origin - hip.origin).normalized(), (new_knee - hip.origin).normalized())
	_set_global_rotation(leg.thigh, turn * hip.basis.get_rotation_quaternion())
	knee = _bones.get_bone_global_pose(leg.calf)
	ankle = _bones.get_bone_global_pose(leg.foot).origin
	turn = Quaternion((ankle - knee.origin).normalized(), (hip.origin + along * distance - knee.origin).normalized())
	_set_global_rotation(leg.calf, turn * knee.basis.get_rotation_quaternion())


func _set_global_rotation(bone: int, to: Quaternion) -> void:
	var parent := _bones.get_bone_global_pose(_bones.get_bone_parent(bone)).basis.get_rotation_quaternion()
	_bones.set_bone_pose_rotation(bone, (parent.inverse() * to).normalized())


# ---- Aiming ----------------------------------------------------------------------------------------------------------

func _aim(step: float) -> void:
	if _overlay != &"":
		_overlay_time += step * _overlay_rate
		if _overlay_time >= CharacterModel.library().get_animation(_overlay).length:
			_overlay = &""
	var wanted := 1.0 if aiming or _overlay != &"" else 0.0
	_aim_weight = move_toward(_aim_weight, wanted, step * 6.0)
	if _aim_weight <= 0.0:
		return
	var weight := smoothstep(0.0, 1.0, _aim_weight)
	var straight := _pose(&"Pistol_Aim_Neutral")
	var tipped := _pose(&"Pistol_Aim_Up" if aim_pitch > 0.0 else &"Pistol_Aim_Down")
	var lift := clampf(absf(aim_pitch) / deg_to_rad(87.0), 0.0, 1.0)  # the two clips aim almost straight up and down
	var live := 0.0
	var clip: Animation
	var tracks := PackedInt32Array()
	if _overlay != &"":
		clip = CharacterModel.library().get_animation(_overlay)
		tracks = _clip_tracks(_overlay)
		live = minf(1.0, minf(_overlay_time / 0.06, (clip.length - _overlay_time) / 0.12))
	# The chest holds its own heading, so hip sway from walking does not shake the gun.
	var hips := _bones.get_bone_global_pose(_pelvis).basis.get_rotation_quaternion()
	for i in _upper.size():
		var bone := _upper[i]
		var pose := straight[i]
		if i < UPPER.size():
			pose = pose.slerp(tipped[i], lift)
		if live > 0.0 and tracks[bone] >= 0:
			pose = pose.slerp(clip.rotation_track_interpolate(tracks[bone], _overlay_time), live)
		if i == 0:
			pose = (hips.inverse() * Quaternion(Vector3.UP, clampf(aim_yaw, -1.2, 1.2)) * _aim_turn * pose).normalized()
		_bones.set_bone_pose_rotation(bone, _bones.get_bone_pose_rotation(bone).slerp(pose, weight))


static func _clip_tracks(clip: StringName) -> PackedInt32Array:
	if not _tracks.has(clip):
		var found := PackedInt32Array()
		found.resize(128)
		found.fill(-1)
		var animation := CharacterModel.library().get_animation(clip)
		var skeleton: Skeleton3D = CharacterModel._body(CharacterModel.manifest().bodies.keys()[0]).skeleton
		for track in animation.get_track_count():
			if animation.track_get_type(track) == Animation.TYPE_ROTATION_3D:
				found[skeleton.find_bone(animation.track_get_path(track).get_concatenated_subnames())] = track
		_tracks[clip] = found
	return _tracks[clip]


func _pose(clip: StringName) -> Array[Quaternion]:
	if not _held.has(clip):
		var animation := CharacterModel.library().get_animation(clip)
		var tracks := _clip_tracks(clip)
		var pose: Array[Quaternion] = []
		for bone in _upper:
			pose.append(animation.rotation_track_interpolate(tracks[bone], 0.0) if tracks[bone] >= 0 else Quaternion.IDENTITY)
		_held[clip] = pose
		if clip == &"Pistol_Aim_Neutral":
			# Hip and root heading of the aiming stance, so the chest can keep it whatever the legs do.
			var root := _bones.find_bone("root")
			_aim_turn = animation.rotation_track_interpolate(tracks[root], 0.0) * animation.rotation_track_interpolate(tracks[_pelvis], 0.0)
	return _held[clip]


# ---- Flinching and looking -------------------------------------------------------------------------------------------

func _flinch(step: float) -> void:
	if _lean.length_squared() + _lean_speed.length_squared() < 0.0001:
		return
	var left := minf(step, 0.1)
	while left > 0.0:  # a stiff spring needs short steps
		var h := minf(left, 0.008)
		_lean_speed += (-_lean * 190.0 - _lean_speed * 17.0) * h
		_lean += _lean_speed * h
		left -= h
	_lean = _lean.limit_length(0.7)
	for part: Array in [[_spine[1], 0.45], [_spine[2], 0.4], [_neck, -0.25]]:
		_rotate_bone(part[0], _lean * float(part[1]))


func _turn_head(step: float) -> void:
	_look_weight = move_toward(_look_weight, 1.0 if looking else 0.0, step * 3.0)
	if _look_weight <= 0.0:
		return
	var eyes := _bones.get_bone_global_pose(_head).origin + Vector3.UP * 0.08
	var toward := _bones.global_transform.affine_inverse() * look_point - eyes
	var yaw := atan2(toward.x, toward.z)
	var pitch := atan2(toward.y, Vector2(toward.x, toward.z).length())
	if absf(yaw) > 2.2:  # behind the back: do not strain round
		yaw = 0.0
		pitch = 0.0
	var goal := Vector2(clampf(yaw, -1.25, 1.25), clampf(pitch, -0.6, 0.6))
	_look = _look.lerp(goal, 1.0 - exp(-7.0 * step))
	var amount := smoothstep(0.0, 1.0, _look_weight)
	for part: Array in [[_spine[2], 0.18], [_neck, 0.34], [_head, 0.48]]:
		var share: float = part[1] * amount
		var turn := Quaternion(Vector3.UP, _look.x * share)
		var side := Quaternion(Vector3.UP, _look.x) * Vector3.RIGHT
		var tip := Quaternion(side, -_look.y * share)
		_set_global_rotation(part[0], tip * turn * _bones.get_bone_global_pose(part[0]).basis.get_rotation_quaternion())


func _rotate_bone(bone: int, turn: Vector3) -> void:
	var angle := turn.length()
	if angle > 0.0005:
		_set_global_rotation(bone, Quaternion(turn / angle, angle) * _bones.get_bone_global_pose(bone).basis.get_rotation_quaternion())
