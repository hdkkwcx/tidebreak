class_name CharacterModel
extends Node3D
## A dressed, animated person facing -Z, built from a look dictionary (see CharacterLooks).
##
## Near the camera it is drawn in full with foot placement and head turning. Further off it switches to one merged
## low-detail mesh and animates less often, so a street of people stays affordable.

signal clip_finished(clip: String)
signal ragdoll_settled

## The body sets made by tools/blender/build_characters.py. A set is a folder with body_<id>.glb files and a manifest.json
## that names everything else: clips, textures, skin tones, garments. Change it with use_set().
## UNIVERSAL is the game's set. GENERATED is an alternative that is not in Git; build it with the script before using it.
const UNIVERSAL := "res://assets/characters/ubc/"
const GENERATED := "res://assets/characters/"
static var folder := UNIVERSAL
const HAT_CUT := 0.5
const HELMET := "res://assets/vehicles/helmet.glb"
const HELMET_PAINT := Color(0.78, 0.77, 0.72, 0.1)
const NEAR := 16.0  ## metres up to which every frame is animated and feet are placed
const FAR := 30.0  ## metres beyond which the merged mesh is used
## Where in each gait the feet come down, as a share of its loop, read off the ankle heights in the clips.
const LANDINGS := {&"Walk": [0.0, 0.5], &"Jog_Fwd": [0.04, 0.54], &"Sprint": [0.04, 0.58], &"Crouch_Fwd": [0.0, 0.54]}
## Clips whose feet are not meant to stand on the ground, by how their names begin.
const LENDER := "f_slim"
const CLOSE_CUT := "hair_buzzed"  # lies on the skin, so on her slightly larger head it has to stand off a little
const CLOSE_LIFT := 0.007
const OFF_GROUND: Array[String] = ["Driving", "Sitting", "Jump", "NinjaJump", "Swim", "Roll", "Death", "LayToIdle", "Climb", "Ladder"]

var look := {}
var skeleton: Skeleton3D
var poser: CharacterPoser
var ragdoll: CharacterRagdoll
## What the right hand holds. WeaponModel.give sets it.
var weapon: WeaponModel
## Keeps full detail and full animation rate at any distance. Set for the player.
var always_near := false
## From how many metres on the simple mesh will do. Less for those who are only seen through a window.
var simple_from := FAR

## Stands on something that is no ground, such as the step of a lorry: the feet do not reach for the road below.
var aboard := false

var _rig := Node3D.new()
var _animation := AnimationPlayer.new()
var _step_clip := &""
var _step_phase := 0.0
var _notifier := VisibleOnScreenNotifier3D.new()
var _full: Array[MeshInstance3D] = []
var _tucked: Array[MeshInstance3D] = []  # hair and hats that a helmet hides
var _helmet: BoneAttachment3D
var _merged: MeshInstance3D
var _grip: Node3D
var _debt := 0.0
var _until_check := 0.0
var _distance := 0.0
var _close := false
var _info := {}
var _lay_from: Array[Transform3D] = []  # bone poses while a limp body is laid out straight
var _lay_to: Array[Transform3D] = []
var _laid := 0.0  # how far that has got, 0 to 1
var _lay_seconds := 1.0

static var _manifest := {}
static var _library: AnimationLibrary
static var _bodies := {}
static var _materials := {}


static func create(from: Dictionary) -> CharacterModel:
	var model := CharacterModel.new()
	model._build(from)
	return model


static func ines() -> Dictionary:
	return CharacterLooks.ines()


static func random_look(rng: RandomNumberGenerator, role: StringName) -> Dictionary:
	return CharacterLooks.random(rng, role, manifest())


## Switches body set and forgets what was loaded from the last one. Characters already made keep their meshes.
static func use_set(to: String) -> void:
	folder = to
	_manifest = {}
	for body: Dictionary in _bodies.values():
		(body.skeleton as Skeleton3D).free()
	_bodies = {}
	_materials = {}


static func manifest() -> Dictionary:
	if _manifest.is_empty():
		_manifest = JSON.parse_string(FileAccess.get_file_as_string(folder + "manifest.json"))
	return _manifest


static func library() -> AnimationLibrary:
	if _library == null:
		var scene: Node = (load(manifest().clips) as PackedScene).instantiate()
		_library = (scene.get_node("AnimationPlayer") as AnimationPlayer).get_animation_library("")
		scene.free()
	return _library


## What is wrong with a look, or an empty string if it can be built.
static func look_error(candidate: Dictionary) -> String:
	var body: Dictionary = manifest().bodies.get(candidate.get("body", ""), {})
	if body.is_empty():
		return "unknown body"
	if candidate.head < 0 or candidate.head >= body.heads.size():
		return "unknown head"
	if candidate.hair != "" and not candidate.hair in body.hair and not _borrows(candidate.body, candidate.hair):
		return "no hair " + candidate.hair
	var covers := {"top": 0, "bottom": 0, "shoes": 0}
	for piece: String in candidate.outfit:
		if not body.pieces.has(piece):
			return "no piece " + piece
		for slot in _slots(piece):
			covers[slot] += 1
	for slot: String in covers:
		if covers[slot] != 1:
			return "%d pieces on %s" % [covers[slot], slot]
	return ""


## The lead's own model comes with one cut. The others are borrowed from a body of the same set with the same head: hair
## hangs on the head bone alone, so with that body's own skin it sits right on hers.
static func _borrows(body: String, style: String) -> bool:
	return body == manifest().lead and manifest().bodies.has(LENDER) and style in manifest().bodies[LENDER].hair


static func _lender(body: String, piece: String) -> String:
	return LENDER if piece.contains("hair_") and body == manifest().lead and not _body(body).meshes.has(piece) and manifest().bodies.has(LENDER) else body


## Which of top, bottom and shoes a garment covers. Hats, vests, belts and straps cover none.
static func _slots(piece: String) -> Array[String]:
	match piece:
		"dungarees":
			return ["top", "bottom"]
		"jacket", "tee", "shirt", "sweater", "workshirt", "suit", "uniform", "ines_jacket":
			return ["top"]
		"jeans", "skirt", "skirt_long", "worktrousers", "worktrousers_tucked", "trousers":
			return ["bottom"]
		"shoes", "trainers", "boots", "boots_tall":
			return ["shoes"]
	return []


# ---- Playing clips ---------------------------------------------------------------------------------------------------

func play(clip: StringName, blend := 0.2, rate := 1.0) -> void:
	if not _animation.has_animation(clip):
		push_error("Missing animation clip: " + clip)
		return
	if _animation.current_animation != clip:
		_animation.play(clip, blend)
		_place_feet(blend <= 0.0)
	_animation.speed_scale = rate


## Starts a clip from its beginning even if it is already playing.
func restart(clip: StringName, blend := 0.1, rate := 1.0) -> void:
	if _animation.current_animation == clip:
		_animation.seek(0.0)
	play(clip, blend, rate)


## Height of the eyes above the feet when standing.
func eye_height() -> float:
	return (float(_info.eye) + _lift()) * _rig.scale.y


func has_clip(clip: StringName) -> bool:
	return _animation.has_animation(clip)


func current_clip() -> StringName:
	return _animation.current_animation


## Metres per second a travelling clip covers on this body at rate 1, or 0 if it stays in place.
func clip_speed(clip: StringName) -> float:
	return float(manifest().gaits.get(String(clip), 0.0)) * skeleton.motion_scale * _rig.scale.y


## Plays the right gait for a ground speed, at the rate that keeps planted feet still.
func move(pace: float, crouching := false, blend := 0.2) -> void:
	if crouching:
		if pace < 0.2:
			play(&"Crouch_Idle", blend)
		else:
			play(&"Crouch_Fwd", blend, clampf(pace / clip_speed(&"Crouch_Fwd"), 0.5, 2.6))
	elif pace < 0.2:
		play(&"Stand", blend)
	else:
		# A little overlap between gaits, so a pace near the boundary does not flicker.
		var clip := &"Walk"
		if pace > (6.4 if current_clip() == &"Sprint" else 6.8):
			clip = &"Sprint"
		elif pace > (2.3 if current_clip() == &"Jog_Fwd" else 2.7):
			clip = &"Jog_Fwd"
		play(clip, blend, clampf(pace / clip_speed(clip), 0.45, 2.2))


## True when a foot has come down since the last call. Meant for one caller, once a tick.
func foot_landed() -> bool:
	var clip := current_clip()
	if not LANDINGS.has(clip):
		_step_clip = clip
		return false
	var now := _animation.current_animation_position / _animation.current_animation_length
	var before := _step_phase if clip == _step_clip else (-0.01 if now < 0.1 else now)
	_step_clip = clip
	_step_phase = now
	for at: float in LANDINGS[clip]:
		if (before < at and at <= now) if before <= now else (at > before or at <= now):
			return true
	return false


# ---- Layers ----------------------------------------------------------------------------------------------------------

## Raises a pistol over whatever the legs are doing. Pitch is up-positive, yaw left-positive, both relative to the body.
func aim(on: bool, pitch := 0.0, yaw := 0.0) -> void:
	poser.aiming = on
	poser.aim_pitch = pitch
	poser.aim_yaw = yaw
	poser.wake()


## Shows a shot. `last` is true when it empties the weapon.
func fire(last := false) -> void:
	if weapon:
		weapon.fired(last)
	if weapon and weapon.is_long():
		poser.recoil(1.6 if weapon.id == &"shotgun" else 0.55)
	else:
		poser.overlay(&"Pistol_Shoot")


func reload(seconds := 0.0) -> void:
	if weapon and weapon.is_long():
		poser.reload_long(seconds)
		if weapon.id != &"shotgun":  # its shells are heard one by one
			AudioDirector.play_at(&"rifle_reload", weapon.global_position, 0.0, 2.2 / maxf(seconds, 0.5))
		return
	poser.overlay(&"Pistol_Reload", seconds)
	if weapon:
		weapon.swap_magazine(seconds)
		AudioDirector.play_at(&"pistol_reload", weapon.global_position)


## Rocks the body away from a blow. Direction is the way the blow travels, in world space; strength 1 is a bullet.
## With the place it landed, a shoulder is thrown back, a head snaps and a leg gives way.
func flinch(direction: Vector3, strength := 1.0, at := Vector3.INF) -> void:
	var into := _rig.global_basis.orthonormalized().inverse()
	poser.push(into * direction, strength, into * (at - _rig.global_position) / _rig.scale.y if at.is_finite() else Vector3.INF)


func look_toward(point: Vector3) -> void:
	poser.look_point = point
	poser.looking = true
	poser.wake()


func stop_looking() -> void:
	poser.looking = false


## Goes limp. `velocity` carries over the movement; `blow` is an impulse in newton seconds at a world position.
func go_limp(velocity := Vector3.ZERO, blow := Vector3.ZERO, at := Vector3.INF) -> void:
	if ragdoll:
		return
	_show_full(true)
	poser.active = false
	_animation.pause()
	ragdoll = CharacterRagdoll.new()
	skeleton.add_child(ragdoll)
	ragdoll.settled.connect(ragdoll_settled.emit)
	ragdoll.start(velocity, blow, at)


## Whether a limp body has come to rest, so that somebody can pick it up.
func is_still() -> bool:
	return ragdoll != null and ragdoll.is_done()


## Straightens a limp body that has come to rest: flat on the back, bone by bone over some seconds. Its head then points along
## +Z and its hips are 0.23 m behind the origin. It stays like that until stand_up(). If the model has just been moved to
## where the body lies, `was` is the skeleton's place before that.
func lay_out(seconds: float, was := Transform3D.IDENTITY) -> void:
	if not is_still():
		return
	for i in skeleton.get_bone_count():
		_lay_from.append(skeleton.get_bone_pose(i))
	if was != Transform3D.IDENTITY:  # the root comes along at once, and the hips turn about themselves, not about a root metres away
		var moved := skeleton.global_transform.affine_inverse() * was
		for i in skeleton.get_bone_count():
			var parent := skeleton.get_bone_parent(i)
			if parent >= 0 and skeleton.get_bone_parent(parent) < 0:
				_lay_from[i] = skeleton.get_bone_rest(parent).affine_inverse() * moved * skeleton.get_bone_pose(parent) * skeleton.get_bone_pose(i)
		for i in skeleton.get_parentless_bones():
			_lay_from[i] = skeleton.get_bone_rest(i)
	ragdoll.queue_free()
	ragdoll = null
	_animation.play(&"LayToIdle", 0.0)
	_animation.seek(0.0, true)
	for i in skeleton.get_bone_count():
		_lay_to.append(skeleton.get_bone_pose(i))
	_animation.pause()
	_laid = 0.0
	_lay_seconds = maxf(seconds, 0.01)
	_lay(0.0)


func _lay(delta: float) -> void:
	if _laid >= 1.0:
		return
	_laid = minf(_laid + delta / _lay_seconds, 1.0)
	var share := smoothstep(0.0, 1.0, _laid)
	for i in _lay_to.size():
		skeleton.set_bone_pose(i, _lay_from[i].interpolate_with(_lay_to[i], share))


## Ends a ragdoll and returns to clips.
func stand_up() -> void:
	if ragdoll == null and _lay_to.is_empty():
		return
	if ragdoll:
		ragdoll.queue_free()
	_lay_from.clear()
	_lay_to.clear()
	poser.active = true
	skeleton.reset_bone_poses()
	restart(&"LayToIdle", 0.0)


## A grip in the right palm. Children point along its -Z with +Y up, so a pistol aims where aim() points.
func hand_attachment() -> Node3D:
	if _grip == null:
		var follow := BoneAttachment3D.new()
		skeleton.add_child(follow)
		follow.bone_name = "hand_r"
		_grip = Node3D.new()
		_grip.name = "Grip"
		follow.add_child(_grip)
		# The hand bone runs from the wrist to the knuckles along +Y, with the thumb side along +Z.
		_grip.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(80.0)), Vector3(0.0, 0.085, 0.0))
	return _grip


## Puts a motorcycle helmet on, or takes it off. All her hair goes under it.
func wear_helmet(on: bool, colour := HELMET_PAINT) -> void:
	if on == (_helmet != null):
		return
	var pieces := _piece_names()
	if on:
		_helmet = BoneAttachment3D.new()
		skeleton.add_child(_helmet)
		_helmet.bone_name = "Head"
		var shell := MeshInstance3D.new()
		shell.mesh = VehicleModel.lone_mesh(HELMET)
		shell.transform = Transform3D(skeleton.get_bone_global_rest(skeleton.find_bone("Head")).basis.inverse() * Basis(Vector3.UP, PI), Vector3.ZERO)
		_helmet.add_child(shell)
		shell.set_instance_shader_parameter(&"paint", colour)
		for i in _full.size():
			if pieces[i].begins_with("hat_") or pieces[i].begins_with("hair_"):
				_tucked.append(_full[i])
	else:
		_helmet.queue_free()
		_helmet = null
		_tucked.clear()
	_show_full(_merged == null or not _merged.visible)


# ---- Building --------------------------------------------------------------------------------------------------------

func _build(from: Dictionary) -> void:
	look = from
	var error := look_error(look)
	if not error.is_empty():
		push_error("Bad look, using a default: " + error)
		look = CharacterLooks.ines()
	_info = manifest().bodies[look.body]
	var body := _body(look.body)
	_rig.rotation.y = PI  # the skeleton faces +Z
	_rig.scale = Vector3.ONE * float(look.get("scale", 1.0))
	add_child(_rig)
	skeleton = body.skeleton.duplicate()
	skeleton.name = "Skeleton3D"
	skeleton.motion_scale = _info.hip
	if look.has("child"):
		_make_small(look.child)
	# Rendered every frame from clips, so the physics interpolator must leave it alone.
	skeleton.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rig.add_child(skeleton)
	_dress(body)
	_rig.add_child(_animation)
	_animation.add_animation_library(&"", library())
	_animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_animation.animation_finished.connect(func(clip: StringName) -> void: clip_finished.emit(String(clip)))
	poser = CharacterPoser.new()
	skeleton.add_child(poser)
	poser.setup(self)
	_notifier.aabb = AABB(Vector3(-0.9, -0.1, -0.9), Vector3(1.8, 2.2, 1.8))
	add_child(_notifier)
	_until_check = randf() * 0.25
	play(&"Stand", 0.0)
	_animation.seek(randf() * 2.0, true)


## A child's proportions: a large head, short legs and arms, narrow shoulders. Set in the rest pose, as the clips only turn bones.
func _make_small(young: float) -> void:
	var limbs := lerpf(0.90, 0.80, young)
	var hip := skeleton.motion_scale
	for bone in ["calf_l", "calf_r", "foot_l", "foot_r"]:
		_set_rest(bone, 1.0, limbs)
		hip -= 0.0 if bone.ends_with("r") else skeleton.get_bone_rest(skeleton.find_bone(bone)).origin.length() * (1.0 / limbs - 1.0)
	for bone in ["lowerarm_l", "lowerarm_r", "hand_l", "hand_r"]:
		_set_rest(bone, 1.0, limbs)
	for bone in ["upperarm_l", "upperarm_r"]:
		_set_rest(bone, 1.0, lerpf(0.88, 0.76, young))
	_set_rest("Head", lerpf(1.28, 1.50, young), 1.0)
	skeleton.motion_scale = hip


func _set_rest(bone: String, bigger: float, longer: float) -> void:
	var id := skeleton.find_bone(bone)
	var rest := skeleton.get_bone_rest(id)
	skeleton.set_bone_rest(id, Transform3D(rest.basis.scaled(Vector3.ONE * bigger), rest.origin * longer))
	skeleton.reset_bone_pose(id)


static func _body(id: String) -> Dictionary:
	if _bodies.has(id):
		return _bodies[id]
	var scene: Node = (load(folder + "body_%s.glb" % id) as PackedScene).instantiate()
	var bones: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var body := {"meshes": {}, "skin": null}
	for child in bones.get_children():
		var instance := child as MeshInstance3D
		if instance:
			body.meshes[String(instance.name)] = instance.mesh
			body.skin = instance.skin
		bones.remove_child(child)
		child.free()
	bones.get_parent().remove_child(bones)
	bones.owner = null
	scene.free()
	body.skeleton = bones
	_bodies[id] = body
	return body


func _dress(body: Dictionary) -> void:
	for piece in _piece_names():
		var from := _body(_lender(look.body, piece))
		var instance := _add_mesh(from.meshes[piece], from.skin)
		_full.append(instance)
		var colours: Array = look.outfit.get(piece, [])
		for i in colours.size():
			instance.set_instance_shader_parameter(["colour_a", "colour_b", "colour_c"][i], colours[i])
		if not colours.is_empty():
			instance.set_instance_shader_parameter("pattern", 1.0 if piece in manifest().always_patterned else float(look.pattern))
		else:
			_tint_person(instance)
			_shape_face(instance)
		for surface in instance.mesh.get_surface_count():
			instance.set_surface_override_material(surface, _material(instance.mesh.surface_get_material(surface).resource_name))
		if piece == CLOSE_CUT and _lender(look.body, piece) != look.body:
			var raised: ShaderMaterial = instance.get_surface_override_material(0).duplicate()  # shared with other cuts
			raised.set_shader_parameter("lift", CLOSE_LIFT)
			instance.set_surface_override_material(0, raised)
	skeleton.position.y = _lift()


## Face sliders are blend shapes on the head and beard.
func _shape_face(instance: MeshInstance3D) -> void:
	if instance.get_blend_shape_count() == 0:
		return
	for slider: String in look.get("face", {}):
		var index := instance.find_blend_shape_by_name(slider)
		if index >= 0:
			instance.set_blend_shape_value(index, look.face[slider])


func _age() -> float:
	return float(look.get("age", _info.age))


func _tint_person(instance: MeshInstance3D) -> void:
	instance.set_instance_shader_parameter("skin_tint", _skin().tint)
	instance.set_instance_shader_parameter("hair_colour", look.hair_colour)
	instance.set_instance_shader_parameter("beard", look.beard)
	var shaved: bool = look.hair == ""
	instance.set_instance_shader_parameter("scalp", manifest().scalp[0 if shaved else 1])
	if manifest().has("age_map"):
		instance.set_instance_shader_parameter("age", smoothstep(28.0, 72.0, _age()))
		instance.set_instance_shader_parameter("freckles", look.get("freckles", 0.0))
	if _hatted():
		instance.set_instance_shader_parameter("hat_cut", HAT_CUT)


## Every mesh to show: head, the skin that clothes leave bare, hair and the outfit.
func _piece_names() -> Array[String]:
	var names: Array[String] = ["head_%d" % look.head]
	for part: Dictionary in manifest().skin_pieces:
		if part.has("with") and _wears_any(part.with) or part.has("unless") and not _wears_any(part.unless):
			names.append(part.mesh)
	if look.hair != "":
		for part: String in manifest().get("hair_parts", {}).get(look.hair, [look.hair]):
			names.append("hair_" + part)
	if _info.has("beard") and look.beard > 0.6:
		names.append(_info.beard)
	for piece: String in look.outfit:
		names.append(piece)
	return names


func _wears_any(pieces: Array) -> bool:
	return pieces.any(func(piece: String) -> bool: return look.outfit.has(piece))


func _hatted() -> bool:
	return look.outfit.keys().any(func(piece: String) -> bool: return piece.begins_with("hat_"))


## Height the soles add.
func _lift() -> float:
	for piece: String in look.outfit:
		if _info.lift.has(piece):
			return _info.lift[piece]
	return 0.0


func _add_mesh(mesh: Mesh, skin: Skin) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.skin = skin
	skeleton.add_child(instance)
	instance.skeleton = NodePath("..")
	return instance


## The skin map and tint for this look's tone.
func _skin() -> Dictionary:
	var age := ""
	for band: Array in manifest().ages:
		if _age() <= band[0]:
			age = band[1]
			break
	var origin := "asian" if _info.heads[look.head] == "asian" else "caucasian"
	var low := 0.0
	for range_: Dictionary in manifest().skins:
		if look.tone <= range_.to or range_.to >= 1.0:
			var tint := _colour(range_.from_tint).lerp(_colour(range_.to_tint), clampf(inverse_lerp(low, range_.to, look.tone), 0.0, 1.0))
			# Undertone: a little towards olive or towards rose.
			var warmth := float(look.get("warmth", 0.0))
			tint = Color(tint.r * (1.0 + 0.025 * warmth), tint.g, tint.b * (1.0 - 0.055 * warmth))
			var file: String = (range_.map as String).format({"sex": _info.sex, "origin": origin, "age": age})
			return {"map": file, "tint": tint, "mean": _colour(manifest().skin_means[file])}
		low = range_.to
	return {}


static func _colour(from: Array) -> Color:
	return Color(from[0], from[1], from[2])


func _material(kind: String) -> Material:
	var key := kind
	if kind == "skin":
		key = "%s/%d" % [_skin().map, look.brow]
	elif kind == "eye":
		key = "eye/%s" % look.eyes
	if _materials.has(key):
		return _materials[key]
	var made: Material
	if kind == "skin":
		made = _shader_material("skin", {"albedo_map": _skin().map, "pores": (manifest().pores as String).format(_info)})
		if manifest().faces != "":
			made.set_shader_parameter("face_map", _texture((manifest().faces as String).format(look).format(_info)))
		if manifest().has("age_map"):
			made.set_shader_parameter("age_map", _texture((manifest().age_map as String).format(_info)))
		made.set_shader_parameter("pore_scale", manifest().pore_scale)
		made.set_shader_parameter("pore_depth", manifest().pore_depth)
	elif kind == "eye" or kind == "lash":
		var plain := StandardMaterial3D.new()
		plain.albedo_texture = _texture((manifest().eyes as String).format(look) if kind == "eye" else manifest().lashes)
		plain.roughness = 0.12 if kind == "eye" else 0.9
		plain.metallic_specular = 0.6 if kind == "eye" else 0.1
		if kind == "lash":
			plain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			plain.alpha_scissor_threshold = 0.35
			plain.cull_mode = BaseMaterial3D.CULL_DISABLED
		made = plain
	elif kind.begins_with("hair_"):
		made = _shader_material("hair", {"map": kind + ".webp"})
		if _texture_path(kind + "_n.webp") != "":
			made.set_shader_parameter("normals", _texture(kind + "_n.webp"))
	else:
		made = _shader_material("cloth", {"map": kind + ".webp", "normals": kind + "_n.webp"})
		(made as ShaderMaterial).set_shader_parameter("gloss", manifest().gloss.get(kind, 0.0))
	_materials[key] = made
	return made


static func _shader_material(shader: String, maps: Dictionary) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://src/player/shaders/%s.gdshader" % shader)
	for parameter: String in maps:
		material.set_shader_parameter(parameter, _texture(maps[parameter]))
	return material


static func _texture(file: String) -> Texture2D:
	return load(_texture_path(file))


## Sets share garment textures, so each lists the folders to search in order.
static func _texture_path(file: String) -> String:
	for place: String in manifest().textures:
		if ResourceLoader.exists(place + file):
			return place + file
	return ""


# ---- Distance --------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_until_check -= delta
	if _until_check <= 0.0:
		_until_check = 0.25
		_check_distance()
	if ragdoll:
		return
	if not _lay_to.is_empty():
		_lay(delta)
		return
	_debt += delta
	var step := 0.0
	if not always_near:
		if not _notifier.is_on_screen():
			step = 0.2  # keeps shadows and clip timing roughly right
		elif _distance > 60.0:
			step = 0.065
		elif _distance > NEAR:
			step = 0.030
	if _debt >= step:
		_animation.advance(_debt)
		poser.elapsed = _debt
		_debt = 0.0


func _check_distance() -> void:
	var camera := get_viewport().get_camera_3d()
	_distance = global_position.distance_to(camera.global_position) if camera else 0.0
	var wide := _distance * (camera.fov / 62.0 if camera else 1.0)  # zooming in brings detail back
	_show_full(always_near or ragdoll != null or wide < (simple_from if _merged == null or not _merged.visible else simple_from - 3.0))
	_close = always_near or wide < NEAR
	_place_feet()


func _place_feet(at_once := false) -> void:
	var clip := String(current_clip())
	poser.place_feet = _close and not aboard and not OFF_GROUND.any(func(start: String) -> bool: return clip.begins_with(start))
	if at_once and not poser.place_feet:
		poser.lift_feet()


func _show_full(on: bool) -> void:
	if not on and _merged == null:
		_merged = _add_mesh(_merge(), _body(look.body).skin)
		_merged.material_override = _far_material()
		if not _full.is_empty():
			_merged.layers = _full[0].layers  # so that the same lamps reach it
	if _merged:
		_merged.visible = not on
	for instance in _full:
		instance.visible = on and not instance in _tucked


static func _far_material() -> Material:
	if not _materials.has("far"):
		_materials.far = _shader_material("far", {})
	return _materials.far


## Geometry of a low-detail piece. Reading it back from the graphics card is slow, so it is kept.
static func _far_arrays(body: Dictionary, kind: String) -> Array:
	var kept: Dictionary = body.get_or_add("far", {})
	if not kept.has(kind):
		kept[kind] = (body.meshes[kind] as Mesh).surface_get_arrays(0)
	return kept[kind]


## Loads every body, texture and distant mesh ahead of time. Call it behind a loading screen, or the first person of
## each build causes a short stall.
static func warm_up() -> void:
	library()
	for id: String in manifest().bodies:
		var body := _body(id)
		for kind: String in body.meshes:
			if kind.begins_with("far_"):
				_far_arrays(body, kind)
	for role in CharacterLooks.ROLES:
		var rng := RandomNumberGenerator.new()
		for i in 12:
			rng.seed = i
			create(random_look(rng, role)).free()


## Joins the low-detail version of every worn piece into one mesh with the colours baked in.
func _merge() -> ArrayMesh:
	var body := _body(look.body)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var indices := PackedInt32Array()
	# Alpha tells the shader how much a surface is skin.
	var skin: Color = _skin().mean * (_skin().tint as Color).srgb_to_linear()
	skin.a = 1.0
	for piece in _piece_names():
		var hair := piece.begins_with("hair_")
		if hair and _hatted():
			continue
		var kind := "far_head" if piece.begins_with("head_") else "far_" + piece
		var from := _body(_lender(look.body, kind))
		if not from.meshes.has(kind):
			continue
		var arrays := _far_arrays(from, kind)
		var start := points.size()
		if from == body:
			points.append_array(arrays[Mesh.ARRAY_VERTEX])
		else:  # borrowed: from where it hangs on that body's head bone to where it hangs on hers
			var bone: int = arrays[Mesh.ARRAY_BONES][0]
			var lift := CLOSE_LIFT if piece == CLOSE_CUT else 0.0
			var off: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in off.size():
				off[i] += arrays[Mesh.ARRAY_NORMAL][i] * lift
			points.append_array(((body.skin as Skin).get_bind_pose(bone).affine_inverse() * (from.skin as Skin).get_bind_pose(bone)) * off)
		normals.append_array(arrays[Mesh.ARRAY_NORMAL])
		bones.append_array(arrays[Mesh.ARRAY_BONES])
		weights.append_array(arrays[Mesh.ARRAY_WEIGHTS])
		var own: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var first := indices.size()
		indices.resize(first + own.size())
		for i in own.size():
			indices[first + i] = start + own[i]
		var worn: Array = look.outfit.get(piece, [look.hair_colour if hair else skin])
		var tones: Array[Color] = []
		for colour: Color in worn:
			tones.append(Color(colour.srgb_to_linear(), 0.0))
		if not look.outfit.has(piece) and not hair:
			tones[0] = skin
		if manifest().far_trim.has(piece):
			tones[0] = tones[0].lerp(tones[2], manifest().far_trim[piece])
		var regions: Variant = arrays[Mesh.ARRAY_COLOR]
		if tones.size() == 1 or regions == null or hair:
			var plain := PackedColorArray()
			plain.resize(points.size() - start)
			plain.fill(tones[0])
			colours.append_array(plain)
		else:
			for region: Color in regions:
				var colour := tones[0].lerp(tones[1], region.r)
				colours.append(colour.lerp(tones[2], region.g) if tones.size() > 2 else colour)
	var merged: Array = []
	merged.resize(Mesh.ARRAY_MAX)
	merged[Mesh.ARRAY_VERTEX] = points
	merged[Mesh.ARRAY_NORMAL] = normals
	merged[Mesh.ARRAY_COLOR] = colours
	merged[Mesh.ARRAY_BONES] = bones
	merged[Mesh.ARRAY_WEIGHTS] = weights
	merged[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, merged)
	return mesh
