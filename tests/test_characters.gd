extends TestCase
## Clips on every body, feet on the floor, looks, layers and ragdolls.

const ROLES := CharacterLooks.ROLES
const SETS: Array[String] = [CharacterModel.UNIVERSAL, CharacterModel.GENERATED]


func _exit_tree() -> void:
	CharacterModel.use_set(CharacterModel.UNIVERSAL)


## Runs a check on the game's body set, and on the alternative one if it has been built (it is not in Git).
func _each_set(run: Callable) -> void:
	check(ResourceLoader.exists(CharacterModel.UNIVERSAL + "body_ines.glb"), "the game's body set is missing")
	for folder in SETS:
		if ResourceLoader.exists(folder + "body_ines.glb"):
			CharacterModel.use_set(folder)
			var before := get_children()
			await run.call()
			for child in get_children():
				if not child in before:
					child.free()


func _floor(tilt := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(200, 2, 200)
	collider.shape = shape
	collider.position.y = -1
	body.add_child(collider)
	body.rotation.x = tilt
	add_child(body)
	return body


func _person(look: Dictionary, at := Vector3.ZERO) -> CharacterModel:
	var model := CharacterModel.create(look)
	model.position = at
	model.always_near = true
	add_child(model)
	return model


func _looks_for_every_body() -> Array[Dictionary]:
	var looks: Array[Dictionary] = [CharacterModel.ines()]
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var wanted: Array = CharacterModel.manifest().bodies.keys()
	wanted.erase(CharacterModel.manifest().lead)
	for i in 1000:
		var look := CharacterModel.random_look(rng, ROLES[i % ROLES.size()])
		if look.body in wanted:
			wanted.erase(look.body)
			looks.append(look)
	check(wanted.is_empty(), "random looks never used: %s" % [wanted])
	return looks


func _bone(model: CharacterModel, bone: String) -> Transform3D:
	return model.skeleton.global_transform * model.skeleton.get_bone_global_pose(model.skeleton.find_bone(bone))


## Height above the floor of the lowest vertex of whatever is worn on the feet, posed by hand.
func _lowest_sole(model: CharacterModel, body: Dictionary) -> float:
	var lowest := INF
	for piece: String in model.look.outfit:
		if not "shoes" in CharacterModel._slots(piece):
			continue
		var mesh: Mesh = body.meshes[piece]
		var skin: Skin = body.skin
		var poses: Array[Transform3D] = []
		for i in skin.get_bind_count():
			var bone := skin.get_bind_bone(i)
			if bone < 0 or not skin.get_bind_name(i).is_empty():
				bone = model.skeleton.find_bone(skin.get_bind_name(i))
			poses.append(model.skeleton.global_transform * model.skeleton.get_bone_global_pose(bone) * skin.get_bind_pose(i))
		for surface in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var each := bones.size() / points.size()
			for i in points.size():
				var at := Vector3.ZERO
				for k in each:
					var weight := weights[i * each + k]
					if weight > 0.0:
						at += poses[bones[i * each + k]] * points[i] * weight
				lowest = minf(lowest, at.y)
	return lowest


func test_every_clip_plays_on_every_body() -> void:
	await _each_set(_check_clips)


func _check_clips() -> void:
	var library := CharacterModel.library()
	check(library.get_animation_list().size() > 80, "only %d clips" % library.get_animation_list().size())
	for look in _looks_for_every_body():
		var model := _person(look)
		for clip in library.get_animation_list():
			var animation := library.get_animation(clip)
			for track in animation.get_track_count():
				var bone := String(animation.track_get_path(track).get_concatenated_subnames())
				if model.skeleton.find_bone(bone) < 0:
					check(false, "%s has no bone %s for %s" % [look.body, bone, clip])
					return
		for clip: StringName in [&"Stand", &"Idle", &"Walk", &"Jog_Fwd", &"Sprint", &"Crouch_Idle", &"Crouch_Fwd", &"Driving", &"Punch_Jab",
				&"Pistol_Idle", &"Pistol_Shoot", &"Pistol_Reload", &"Hit_Chest", &"Death01", &"Interact"]:
			check(model.has_clip(clip), "missing " + clip)
		model.free()


func test_feet_meet_the_floor() -> void:
	await _each_set(_check_feet)


func _check_feet() -> void:
	var report := ""
	for look in _looks_for_every_body():
		var model := _person(look)
		model.set_process(false)
		var body := CharacterModel._body(look.body)
		for clip: StringName in [&"Stand", &"Walk", &"Jog_Fwd"]:
			model.play(clip, 0.0)
			var length := CharacterModel.library().get_animation(clip).length
			var low := INF
			for i in 12:
				model._animation.seek(length * i / 12.0, true)
				low = minf(low, _lowest_sole(model, body))
			# A runner's stride touches down only briefly, so allow a little more there.
			var slack := 0.035 if clip == &"Jog_Fwd" else 0.025
			if low < -slack or low > slack:
				report += "%s %s %.3f m, " % [look.body, clip, low]
		model.free()
	check(report.is_empty(), "lowest sole point off the floor: " + report)


## The angle between a hand and its forearm must be the one the clip was made with, and one a wrist can reach.
func test_wrists_are_not_twisted() -> void:
	await _each_set(_check_wrists)


func _check_wrists() -> void:
	for look in _looks_for_every_body():
		var model := _person(look)
		model.set_process(false)
		for clip in CharacterModel.library().get_animation_list():
			model.play(clip, 0.0)
			model._animation.seek(0.3, true)
			for side: String in ["l", "r"]:
				var forearm := _bone(model, "lowerarm_" + side)
				var hand := _bone(model, "hand_" + side)
				var bend := rad_to_deg(forearm.basis.y.angle_to(hand.basis.y))
				check(bend < 90.0, "%s %s: wrist %s bent %.0f degrees" % [look.body, clip, side, bend])
				# The knuckles must lie along the hand, whatever shape the body's own rest pose had.
				var knuckle := _bone(model, "middle_01_" + side).origin - hand.origin
				check(knuckle.normalized().dot(hand.basis.y.normalized()) > 0.9, "%s: hand %s does not follow its bone" % [look.body, side])
		model.free()


func test_faces_look_ahead() -> void:
	await _each_set(_check_gaze)


func _check_gaze() -> void:
	var model := _person(CharacterModel.ines())
	model.set_process(false)
	var head := model.skeleton.find_bone("Head")
	var level := model.skeleton.get_bone_global_rest(head).basis
	for clip: StringName in [&"Stand", &"Idle", &"Idle_Talking", &"Walk", &"Walk_Formal", &"Jog_Fwd", &"Pistol_Idle", &"Pistol_Aim_Neutral"]:
		model.play(clip, 0.0)
		var pitch := 0.0
		for i in 10:
			model._animation.seek(CharacterModel.library().get_animation(clip).length * i / 10.0, true)
			var ahead := model.skeleton.get_bone_global_pose(head).basis * level.inverse() * Vector3.BACK
			pitch += rad_to_deg(asin(ahead.normalized().y)) / 10.0
		check(absf(pitch) < 5.0, "%s looks %.0f degrees off level" % [clip, pitch])


func test_everyone_has_their_own_face() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var faces: Array[Dictionary] = []
	for i in 300:
		faces.append(CharacterModel.random_look(rng, ROLES[i % ROLES.size()]).face)
		var apart := CharacterLooks.face_distance(faces[i], CharacterLooks.INES_FACE)
		check(apart >= CharacterLooks.INES_DISTANCE, "someone shares Ines's face (%.1f apart)" % apart)
	var closest := INF
	for i in faces.size():
		for k in i:
			closest = minf(closest, CharacterLooks.face_distance(faces[i], faces[k]))
	check(closest > 0.9, "two faces are only %.2f apart" % closest)
	var model := _person(CharacterModel.ines())
	var head := model._full[0]
	for slider: String in CharacterLooks.INES_FACE:
		var index := head.find_blend_shape_by_name(slider)
		check(index >= 0 and is_equal_approx(head.get_blend_shape_value(index), CharacterLooks.INES_FACE[slider]), "face slider not applied: " + slider)


func test_gait_matches_ground_speed() -> void:
	await _each_set(_check_gait)


func _check_gait() -> void:
	var model := _person(CharacterModel.ines())
	model.set_process(false)
	for pace: float in [1.4, 1.9, 4.2, 6.6]:
		model.move(pace, false, 0.0)
		var covered := model.clip_speed(model.current_clip()) * model._animation.speed_scale
		check(absf(covered - pace) < 0.05 * pace, "%s covers %.2f m/s at a pace of %.2f" % [model.current_clip(), covered, pace])


func test_random_looks_are_valid_and_varied() -> void:
	await _each_set(_check_looks)


func _check_looks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var tone := {}
	var age := {}
	var men := {}
	for role in ROLES:
		var total := 0.0
		var years := 0.0
		var count := 0.0
		var bodies := {}
		for i in 400:
			var look := CharacterModel.random_look(rng, role)
			var error := CharacterModel.look_error(look)
			if not error.is_empty():
				check(false, "%s: %s" % [role, error])
				return
			total += look.tone
			years += look.age
			count += 1.0 if CharacterModel.manifest().bodies[look.body].sex == "m" else 0.0
			check(look.age >= 20, "only adults")
			bodies[look.body] = true
		tone[role] = total / 400.0
		age[role] = years / 400.0
		men[role] = count / 400.0
		check(bodies.size() == CharacterModel.manifest().bodies.size() - 1, "%s uses only %d bodies" % [role, bodies.size()])
	var spread: float = tone.values().max() - tone.values().min()
	check(spread < 0.08, "skin tone depends on role: %s" % [tone])
	check(age.values().max() - age.values().min() < 5.0, "age depends on role: %s" % [age])
	check(men.values().max() - men.values().min() < 0.13, "sex depends on role: %s" % [men])
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 5
	b.seed = 5
	check(CharacterModel.random_look(a, &"civilian") == CharacterModel.random_look(b, &"civilian"), "same seed, different person")


func test_aim_points_where_asked() -> void:
	await _each_set(_check_aim)


func _check_aim() -> void:
	var model := _person(CharacterModel.ines())
	var grip := model.hand_attachment()
	for want: Vector2 in [Vector2.ZERO, Vector2(0.5, 0.0), Vector2(-0.5, 0.0), Vector2(0.0, 0.8)]:
		model.play(&"Walk")
		model.aim(true, want.x, want.y)
		await physics_frames(90)
		var barrel := -grip.global_basis.z.normalized()
		var wanted := Basis.from_euler(Vector3(want.x, want.y, 0)) * Vector3.FORWARD
		var off := rad_to_deg(barrel.angle_to(wanted))
		check(off < 9.0, "asked for pitch %.1f yaw %.1f, barrel is %.0f degrees off" % [want.x, want.y, off])


func test_head_turns_to_a_point() -> void:
	await _each_set(_check_head_turn)


func _check_head_turn() -> void:
	var model := _person(CharacterModel.ines())
	model.play(&"Stand", 0.0)
	var turned := []
	model.poser.modification_processed.connect(func() -> void: turned = [_bone(model, "Head").basis])
	for point: Vector3 in [Vector3(-3, 1.6, -3), Vector3(3, 1.6, -3), Vector3(0, 3.2, -3)]:
		model.stop_looking()
		await physics_frames(100)
		var before: Basis = _bone(model, "Head").basis
		model.look_toward(point)
		var after := [before]
		var watch := func() -> void: after[0] = _bone(model, "Head").basis
		model.poser.modification_processed.connect(watch)
		await physics_frames(150)
		model.poser.modification_processed.disconnect(watch)
		var turn := (after[0] as Basis).orthonormalized() * before.orthonormalized().inverse()
		var gaze := turn * Vector3.FORWARD
		var towards := (point - Vector3(0, 1.6, 0)).normalized()
		check(gaze.dot(towards) > cos(deg_to_rad(22.0)), "looks along %.2v, not %.2v" % [gaze, towards])


func test_feet_follow_a_slope() -> void:
	await _each_set(_check_slope)


func _check_slope() -> void:
	_floor(deg_to_rad(15))
	var model := _person(CharacterModel.ines())
	model.play(&"Stand", 0.0)
	var ankles := {}
	model.poser.modification_processed.connect(func() -> void:
		for side: String in ["l", "r"]:
			ankles[side] = _bone(model, "foot_" + side).origin)
	await physics_frames(180)
	for side: String in ["l", "r"]:
		var at: Vector3 = ankles[side]
		var above := (at - Vector3(at.x, -at.z * tan(deg_to_rad(15)), at.z)).y
		check(above > 0.03 and above < 0.16, "%s ankle is %.3f m above the slope" % [side, above])


## In a car or in the air the ground below must not pull at the legs.
func test_feet_leave_the_ground_when_seated() -> void:
	_floor()
	var model := _person(CharacterModel.ines(), Vector3(0, 0.35, 0))
	model.play(&"Stand", 0.0)
	await physics_frames(60)
	check(model.poser.place_feet, "standing feet are not placed")
	model.play(&"Driving", 0.0)
	await physics_frames(60)
	check(not model.poser.place_feet and is_zero_approx(model.poser._feet_weight), "feet still reach for the road while driving")
	model.play(&"Stand", 0.0)
	check(model.poser.place_feet, "feet stay up after driving")


func test_ragdoll_settles_on_the_floor() -> void:
	await _each_set(_check_ragdoll)


func _check_ragdoll() -> void:
	_floor()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var models: Array[CharacterModel] = []
	for i in 8:
		var model := _person(CharacterModel.random_look(rng, ROLES[i % ROLES.size()]), Vector3(i * 3.0, 0, 0))
		model.play([&"Stand", &"Walk", &"Sprint", &"Jog_Fwd"][i % 4], 0.0)
		models.append(model)
	await physics_frames(40)
	for i in 8:
		models[i].go_limp(Vector3(0, 0, -0.8 * i), Vector3(0, 0, 60) if i % 2 else Vector3.ZERO, models[i].global_position + Vector3.UP * 1.3)
	var ticks := 0
	while ticks < 1300 and not models.all(func(model: CharacterModel) -> bool: return model.ragdoll.is_resting()):
		await physics_frames(10)
		ticks += 10
	await physics_frames(30)
	check(ticks < 1300, "still moving after %.1f s" % (ticks / 120.0))
	for model in models:
		var head := _bone(model, "Head").origin.y
		var hips := _bone(model, "pelvis").origin.y
		check(head > -0.05 and head < 0.45 and hips > 0.0 and hips < 0.45, "%s rests with head at %.2f, hips at %.2f" % [model.look.body, head, hips])
		for joint: String in ["calf_l", "calf_r", "lowerarm_l", "lowerarm_r"]:
			var bone := model.skeleton.find_bone(joint)
			var degrees := CharacterRagdoll.flex(model.skeleton, bone, Basis(model.skeleton.get_bone_pose_rotation(bone)))
			check(degrees > -10.0 and degrees < 150.0, "%s is bent %.0f degrees from straight" % [joint, degrees])



func test_distant_version_replaces_the_full_one() -> void:
	await _each_set(_check_distance)


func _check_distance() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	var model := CharacterModel.create(CharacterModel.ines())
	model.position = Vector3(0, 0, -45)
	add_child(model)
	await physics_frames(60)
	check(model._merged != null and model._merged.visible, "full detail kept at 45 m")
	check(not model._full[0].visible, "full meshes still drawn at 45 m")
	model.position.z = -8
	await physics_frames(60)
	check(model._full[0].visible and not model._merged.visible, "distant version kept at 8 m")
