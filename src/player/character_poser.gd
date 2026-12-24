class_name CharacterPoser
extends SkeletonModifier3D
## Adjusts the clip pose each frame: foot placement, aiming, flinching and head turning.
##
## All work is skipped for layers that are idle, so a pedestrian who is only walking pays almost nothing.

const REACH_UP := 0.45
const REACH_DOWN := 0.5
const UPPER: Array[StringName] = [&"spine_01", &"spine_02", &"spine_03", &"neck_01", &"Head",
	&"clavicle_l", &"upperarm_l", &"lowerarm_l", &"hand_l", &"clavicle_r", &"upperarm_r", &"lowerarm_r", &"hand_r"]

## Gaits during which a long gun is carried in both hands.
const CARRIED: Array[StringName] = [&"Stand", &"Walk", &"Jog_Fwd", &"Sprint", &"Crouch_Idle", &"Crouch_Fwd", &"Jump_Land"]
const HEAD_FROM := 1.46  # metres above the feet
const LEGS_TO := 0.86
const TWIST := 0.42  # radians the right shoulder is drawn back behind a long gun
const SHELLS := 4  # loaded one by one in a reload, whatever the count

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
var _nod := Vector3.ZERO  # the head by itself
var _nod_speed := Vector3.ZERO
var _buckle := 0.0  # metres the hips sink when a leg is hit
var _buckle_speed := 0.0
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


var _both := 0.0  # how far both hands hold a long gun
var _raised := 0.0  # 0 carried low, 1 at the shoulder
var _kick := 0.0
var _held_gun: WeaponModel
var _reload := -1.0  # share of a long gun's reload done, or below 0
var _reload_rate := 1.0
var _shells_in := 0
var _arms: Array[PackedInt32Array] = []  # right, then left: upper arm, forearm, hand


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
	for side: String in ["r", "l"]:
		_arms.append(PackedInt32Array([_bones.find_bone("upperarm_" + side), _bones.find_bone("lowerarm_" + side), _bones.find_bone("hand_" + side)]))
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


func push(direction: Vector3, strength: float, at := Vector3.INF) -> void:
	if at.is_finite():
		if at.y > HEAD_FROM:
			_nod_speed += Vector3.UP.cross(direction.slide(Vector3.UP)) * 27.0 * strength
			strength *= 0.55
		elif at.y < LEGS_TO:
			_buckle_speed += 2.3 * strength
			strength *= 0.35
		# Off to one side, it spins the shoulders.
		_lean_speed.y += clampf(at.z * direction.x - at.x * direction.z, -0.25, 0.25) * 85.0 * strength
	# A blow travelling along d tips the chest about the horizontal axis square to d.
	_lean_speed += Vector3.UP.cross(direction.slide(Vector3.UP)) * 9.0 * strength + Vector3.UP * randf_range(-2.0, 2.0) * strength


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
	_shoulder(step)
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
	if not moved and absf(_drop) < 0.003 and _buckle < 0.003:
		return
	var scale_up := _bones.global_basis.get_scale().y
	_bones.set_bone_pose_position(_pelvis, _bones.get_bone_pose_position(_pelvis) + _to_parent(_pelvis, Vector3.UP * (_drop - _buckle) * _feet_weight / scale_up))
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


# ---- Long guns -------------------------------------------------------------------------------------------------------

func recoil(strength: float) -> void:
	_kick = minf(_kick + strength, 2.0)


func reload_long(seconds: float) -> void:
	_reload = 0.0
	_reload_rate = 1.0 / maxf(seconds, 0.1)
	_shells_in = 0


## Puts the gun at the shoulder or across the body, then brings both hands to it.
func _shoulder(step: float) -> void:
	var gun := _model.weapon
	if gun != _held_gun:
		_held_gun = gun
		_reload = -1.0
		_kick = 0.0
	if gun == null or not gun.is_long():
		_both = 0.0
		_raised = 0.0
		return
	_kick *= exp(-13.0 * step)
	_both = move_toward(_both, 1.0 if aiming or _model.current_clip() in CARRIED else 0.0, step * 5.0)
	_raised = move_toward(_raised, 1.0 if aiming else 0.0, step * 5.0)
	if _reload >= 0.0:
		_reload += step * _reload_rate
		if _reload >= 1.0:
			_reload = -1.0
			gun.set_magazine(gun.id != &"shotgun")
			gun.rack(0.0)
	if _both <= 0.0:
		return
	var up := smoothstep(0.0, 1.0, _raised) * _both
	# Side on behind the gun, with the cheek down to the stock and the eyes still on the target.
	_rotate_bone(_spine[1], Vector3(0.0, -TWIST * up, 0.0))
	_rotate_bone(_neck, Vector3(0.05, TWIST * 0.9, 0.10) * up)
	var at := _gun_transform(gun, smoothstep(0.0, 1.0, _raised))
	var fingers := _pose(&"Pistol_Aim_Neutral")
	for i in range(UPPER.size(), _upper.size()):
		_bones.set_bone_pose_rotation(_upper[i], _bones.get_bone_pose_rotation(_upper[i]).slerp(fingers[i], _both))
	_reach(_arms[0], at * _model.hand_attachment().transform.affine_inverse(), Vector3(-0.75, -0.75, -0.25), _both)
	# The left palm faces up under the gun, fingers round to its right side.
	var palm := Vector3(0.42, 0.90, 0.0).normalized()
	var along := Vector3(0.72, 0.0, -0.69).slide(palm).normalized()
	var point := gun.hold
	if _reload >= 0.0:
		point = _loading_hand(gun, at)
	_reach(_arms[1], at * Transform3D(Basis(palm, along, palm.cross(along)), point - along * 0.085 - palm * 0.024), Vector3(0.55, -0.85, 0.0), _both)


## Where the gun is, in the space of the skeleton, which faces +Z with her right hand toward -X.
func _gun_transform(gun: WeaponModel, up: float) -> Transform3D:
	var chest := _bones.get_bone_global_pose(_spine[2])
	var turn := (chest.basis * _bones.get_bone_global_rest(_spine[2]).basis.inverse()).orthonormalized()
	# Carried guns turn with the chest but follow little of its lean, or a runner's would point at her own knees.
	var facing := Quaternion(Vector3.UP, atan2(turn.z.x, turn.z.z))
	var steady := Basis(facing.slerp(turn.get_rotation_quaternion(), 0.3))
	var low := Transform3D(steady * Basis.looking_at(Vector3(0.66, -0.40, 0.62)), chest.origin + steady * Vector3(-0.13, -0.03, 0.25))
	var way := Vector3(sin(aim_yaw) * cos(aim_pitch), sin(aim_pitch), cos(aim_yaw) * cos(aim_pitch))
	var level := Basis.looking_at(way)
	var pocket := _bones.get_bone_global_pose(_arms[0][0]).origin + level * Vector3(-0.045, 0.045, -0.075)
	var raised := Transform3D(level, pocket - level * gun.butt())
	var at := Transform3D(Basis(low.basis.get_rotation_quaternion().slerp(level.get_rotation_quaternion(), up)), low.origin.lerp(raised.origin, up))
	if _reload >= 0.0:  # rolled over so that the hand gets at its underside
		var over := smoothstep(0.0, 0.12, _reload) * smoothstep(1.0, 0.88, _reload)
		at.basis = at.basis * Basis(Vector3.BACK, -0.45 * over) * Basis(Vector3.RIGHT, 0.22 * over * up)
		at.origin += Vector3(0.0, -0.05 * up, 0.0) * over
	at.basis = at.basis * Basis(Vector3.RIGHT, 0.035 * _kick)
	at.origin += at.basis.z * 0.026 * _kick
	return at


## Path of the left hand through a reload, in the space of the gun. Carries the magazine or the shells along.
func _loading_hand(gun: WeaponModel, at: Transform3D) -> Vector3:
	var hip := _bones.get_bone_global_pose(_pelvis).origin + Vector3(0.17, 0.06, 0.12)
	var belt := at.affine_inverse() * hip
	var well := gun.mark(&"Load") + Vector3(0.0, -0.045, 0.0)
	if gun.id == &"shotgun":
		return _feed_shells(gun, belt, well)
	var below := well + Vector3(0.0, -0.15, 0.02)
	var point := _along(_reload, [0.0, gun.hold, 0.12, well, 0.24, below, 0.42, belt, 0.52, belt, 0.70, below, 0.80, well, 0.92, gun.hold, 1.0, gun.hold])
	var carries := _reload > 0.12 and _reload < 0.80
	gun.set_magazine(true, point - well if carries else Vector3.ZERO)
	if _reload > 0.80:
		gun.rack(sin(clampf((_reload - 0.82) / 0.12, 0.0, 1.0) * PI))
	return point


func _feed_shells(gun: WeaponModel, belt: Vector3, well: Vector3) -> Vector3:
	var loading := (_reload - 0.06) / 0.78
	if loading < 0.0:
		return gun.hold.lerp(belt, smoothstep(0.0, 1.0, _reload / 0.06))
	if loading >= 1.0:
		gun.set_magazine(false)
		if _shells_in == SHELLS:
			_shells_in += 1
			AudioDirector.play_at(&"shotgun_pump", gun.global_position)
		gun.rack(sin(clampf((_reload - 0.87) / 0.11, 0.0, 1.0) * PI))
		return well.lerp(gun.hold, smoothstep(0.84, 0.88, _reload))
	var turn := loading * SHELLS
	var share := fposmod(turn, 1.0)
	var inside := well + Vector3(0.0, 0.03, -0.05)
	var point := _along(share, [0.0, belt, 0.55, well, 0.75, inside, 1.0, belt])
	gun.set_magazine(share < 0.72, point + Vector3(0.0, 0.028, 0.0))
	if share > 0.6 and _shells_in <= int(turn):
		_shells_in = int(turn) + 1
		AudioDirector.play_at(&"shotgun_shell", gun.global_position)
	return point


## Eases through a list of moments and points.
static func _along(now: float, stops: Array) -> Vector3:
	for i in range(2, stops.size(), 2):
		if now <= stops[i]:
			return (stops[i - 1] as Vector3).lerp(stops[i + 1], smoothstep(stops[i - 2], stops[i], now))
	return stops[-1]


## Two-bone reach that puts a hand at a goal, with the elbow toward `pole`.
func _reach(arm: PackedInt32Array, goal: Transform3D, pole: Vector3, weight: float) -> void:
	var before: Array[Quaternion] = []
	for bone in arm:
		before.append(_bones.get_bone_pose_rotation(bone))
	var shoulder := _bones.get_bone_global_pose(arm[0])
	var elbow := _bones.get_bone_global_pose(arm[1]).origin
	var wrist := _bones.get_bone_global_pose(arm[2]).origin
	var upper := shoulder.origin.distance_to(elbow)
	var lower := elbow.distance_to(wrist)
	var way := goal.origin - shoulder.origin
	var distance := clampf(way.length(), absf(upper - lower) + 0.02, upper + lower - 0.002)
	var along := way.normalized()
	var out := pole.slide(along).normalized()
	var angle := acos(clampf((upper * upper + distance * distance - lower * lower) / (2.0 * upper * distance), -1.0, 1.0))
	var bend := shoulder.origin + (along * cos(angle) + out * sin(angle)) * upper
	_set_global_rotation(arm[0], Quaternion((elbow - shoulder.origin).normalized(), (bend - shoulder.origin).normalized()) * shoulder.basis.get_rotation_quaternion())
	var fore := _bones.get_bone_global_pose(arm[1])
	wrist = _bones.get_bone_global_pose(arm[2]).origin
	_set_global_rotation(arm[1], Quaternion((wrist - fore.origin).normalized(), (shoulder.origin + along * distance - fore.origin).normalized()) * fore.basis.get_rotation_quaternion())
	_set_global_rotation(arm[2], goal.basis.get_rotation_quaternion())
	if weight < 1.0:
		for i in arm.size():
			_bones.set_bone_pose_rotation(arm[i], before[i].slerp(_bones.get_bone_pose_rotation(arm[i]), weight))


# ---- Flinching and looking -------------------------------------------------------------------------------------------

func _flinch(step: float) -> void:
	if _lean.length_squared() + _lean_speed.length_squared() + _nod.length_squared() + _nod_speed.length_squared() + _buckle + absf(_buckle_speed) < 0.0001:
		_buckle = 0.0
		return
	var left := minf(step, 0.1)
	while left > 0.0:  # a stiff spring needs short steps
		var h := minf(left, 0.008)
		_lean_speed += (-_lean * 190.0 - _lean_speed * 17.0) * h
		_lean += _lean_speed * h
		_nod_speed += (-_nod * 230.0 - _nod_speed * 16.0) * h
		_nod += _nod_speed * h
		_buckle_speed += (-_buckle * 70.0 - _buckle_speed * 13.0) * h
		_buckle = clampf(_buckle + _buckle_speed * h, 0.0, 0.2)
		left -= h
	_lean = _lean.limit_length(0.7)
	for part: Array in [[_spine[1], 0.45], [_spine[2], 0.4], [_neck, -0.25]]:
		_rotate_bone(part[0], _lean * float(part[1]))
	_rotate_bone(_neck, _nod.limit_length(0.8) * 0.5)
	_rotate_bone(_head, _nod.limit_length(0.8) * 0.5)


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
