extends TestCase
## Weapon models in the hand, their moving parts, and what bullets do where they land.

const GUNS: Array[StringName] = [&"pistol", &"shotgun", &"smg", &"rifle"]

var _thrown: Array[StringName] = []


func _person(weapon: StringName, at := Vector3.ZERO) -> CharacterModel:
	var person := CharacterModel.create(CharacterModel.ines())
	person.always_near = true
	person.position = at
	add_child(person)
	WeaponModel.give(person, weapon)
	person.move(0.0)
	return person


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## Follows a bone as it is drawn: read from the skeleton itself, a pose lacks what CharacterPoser does.
func _follow(person: CharacterModel, bone: String) -> BoneAttachment3D:
	var follow := BoneAttachment3D.new()
	person.skeleton.add_child(follow)
	follow.bone_name = bone
	return follow


## Waits until something holds: frames here last as long as they like.
func _until(holds: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if holds.call():
			return true
		await get_tree().process_frame
	return holds.call()


func test_every_weapon_has_its_model_and_marks() -> void:
	for id: StringName in WeaponModel.WORKS:
		var model := WeaponModel.new()
		model.id = id
		model._build()
		add_child(model)
		check(model.find_children("*", "MeshInstance3D", true, false).size() >= 1, "%s: nothing to see" % id)
		check(model.muzzle().z < -0.1, "%s: muzzle at %s" % [id, model.muzzle()])
		if id in GUNS:
			check(model._slide != null and model._magazine != null, "%s: parts missing" % id)
			for mark: StringName in [&"Muzzle", &"Eject", &"Hold", &"Load"]:
				check(model._marks.has(mark), "%s: no %s" % [id, mark])
		check(WeaponModel.mesh_of(id).get_aabb().size.z > 0.15, "%s: nothing for the shop" % id)
		model.queue_free()


func test_long_guns_are_held_in_both_hands_and_point_where_she_aims() -> void:
	for id: StringName in [&"shotgun", &"smg", &"rifle"]:
		var person := _person(id)
		var left := _follow(person, "hand_l")
		var shoulder := _follow(person, "upperarm_r")
		for pitch: float in [0.0, 0.5, -0.4]:
			person.aim(true, pitch)
			await _until(func() -> bool: return person.poser._raised >= 1.0 and person.poser._both >= 1.0, 5.0)
			await _frames(3)
			var gun := person.weapon
			var way := -gun.global_basis.z.normalized()
			var wanted := Vector3(0, sin(pitch), -cos(pitch))
			check(way.angle_to(wanted) < 0.05, "%s: points %.2f rad off at pitch %.1f" % [id, way.angle_to(wanted), pitch])
			var palm := left.global_position.distance_to(gun.global_transform * gun.hold)
			check(palm < 0.17, "%s: left hand %.2f m from the gun at pitch %.1f" % [id, palm, pitch])
			check((gun.global_transform * gun.butt()).distance_to(shoulder.global_position) < 0.16, "%s: not at the shoulder" % id)
		person.aim(false)
		person.move(3.2)
		await _until(func() -> bool: return person.poser._raised <= 0.0, 5.0)
		await _frames(3)
		check(left.global_position.distance_to(person.weapon.global_transform * person.weapon.hold) < 0.17, "%s: carried in one hand at a run" % id)
		person.queue_free()


func test_slides_run_back_and_come_home() -> void:
	for id in GUNS:
		var person := _person(id)
		await _frames(3)
		var gun := person.weapon
		person.fire()
		var back := [0.0]
		await _until(func() -> bool:
			back[0] = maxf(back[0], gun._slide.position.z)
			return gun._cycle > 0.0 and not gun.is_processing(), 5.0)
		check(back[0] > 0.005, "%s: the slide stayed put" % id)
		check(is_zero_approx(gun._slide.position.z), "%s: the slide stopped at %.3f" % [id, gun._slide.position.z])
		if id == &"pistol":
			person.fire(true)
			await _until(func() -> bool: return not gun.is_processing(), 5.0)
			check(gun._slide.position.z > 0.02, "an empty pistol does not show it")
			person.reload(0.4)
			await _until(func() -> bool: return not gun.is_processing(), 5.0)
			check(is_zero_approx(gun._slide.position.z) and gun._magazine.visible, "still open after the reload")
		person.queue_free()


func test_a_reload_takes_the_magazine_to_the_belt_and_back() -> void:
	for id: StringName in [&"smg", &"rifle", &"shotgun"]:
		var person := _person(id)
		await _frames(10)
		var gun := person.weapon
		person.reload(0.8)
		var far := [0.0]
		await _until(func() -> bool:
			far[0] = maxf(far[0], gun._magazine.position.length())
			return person.poser._reload < 0.0, 6.0)
		check(far[0] > 0.1, "%s: the magazine moved %.2f m" % [id, far[0]])
		check(gun._magazine.visible == (id != &"shotgun") and is_zero_approx(gun._slide.position.z), "%s: not put back together" % id)
		if id != &"shotgun":
			check(gun._magazine.position.length() < 0.02, "%s: the magazine hangs %.2f m out" % [id, gun._magazine.position.length()])
		person.queue_free()


func test_a_blow_moves_the_part_it_hits() -> void:
	var folk: Array[CharacterModel] = []
	for i in 4:
		folk.append(_person(&"pistol", Vector3(i * 2.0, 0, 0)))
	await _frames(10)
	var hits: Array[Vector3] = [Vector3(0, 1.6, 0), Vector3(0.18, 1.3, 0), Vector3(-0.18, 1.3, 0), Vector3(0.1, 0.5, 0)]
	for i in 4:
		folk[i].flinch(Vector3.BACK, 1.0, folk[i].position + hits[i])
	check(folk[0].poser._nod_speed.length() > 10.0, "the head did not snap")
	check(folk[1].poser._lean_speed.y * folk[2].poser._lean_speed.y < 0.0, "both shoulders turn her the same way")
	check(folk[3].poser._buckle_speed > 1.0 and folk[1].poser._buckle_speed == 0.0, "the wrong knee gave way")
	await _until(func() -> bool: return folk.all(func(one: CharacterModel) -> bool: return one.poser._lean.length() < 0.02 and one.poser._buckle < 0.01 and one.poser._nod.length() < 0.02), 6.0)
	check(folk.all(func(one: CharacterModel) -> bool: return one.poser._buckle < 0.01), "nobody straightened up")


func _wall(kind: Variant, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(1, 3, 0.2)
	body.add_child(shape)
	body.position = at
	if kind != null:
		body.set_meta(&"struck", kind)
	add_child(body)
	return body


func test_bullets_tell_surfaces_apart() -> void:
	var effects := ShotEffects.new()
	add_child(effects)
	effects.surface_at = func(_at: Vector3) -> StringName: return &"grass"
	var cases := {&"wood": &"wood", &"metal": &"metal", &"glass": &"glass", &"stone": null}
	var x := 0.0
	var pistol := Weapon.make(&"pistol")
	await physics_frames(2)
	for kind: StringName in cases:
		_wall(cases[kind], Vector3(x, 1, -6))
		await physics_frames(2)
		var traces := Ballistics.fire(pistol, get_viewport().world_3d.direct_space_state, Vector3(x, 1, 0), Vector3.FORWARD, null, RandomNumberGenerator.new())
		check(traces[0].hit and effects.surface_of(traces[0]) == kind, "%s taken for %s" % [kind, effects.surface_of(traces[0]) if traces[0].hit else &"nothing"])
		effects._on_shot(Vector3(x, 1, 0), traces, &"pistol")
		x += 4.0
	check(effects._marks.size() == cases.size(), "%d marks" % effects._marks.size())
	var ground := {"from": Vector3(0, 1, 0), "to": Vector3(0, 0, -1), "hit": true, "normal": Vector3.UP, "collider": _wall(null, Vector3(40, 0, 0)), "shape": 0}
	check(effects.surface_of(ground) == &"dirt", "grass taken for %s" % effects.surface_of(ground))
	# A shot at the open sea ends where it goes in.
	Sea.map = WorldMap.create(7)
	var trace := {"from": Vector3(60, 2, 640), "to": Vector3(60, -10, 600), "hit": false, "normal": Vector3.UP, "collider": null}
	effects._dip(trace)
	check(trace.hit and effects.surface_of(trace) == &"water" and absf(trace.to.y) < 0.8, "ended at %s" % trace.to)
	Sea.map = null


func test_cases_come_to_rest_and_stay_few() -> void:
	var effects := ShotEffects.new()
	add_child(effects)
	var floor_body := _wall(null, Vector3.ZERO)
	(floor_body.get_child(0) as CollisionShape3D).shape.size = Vector3(20, 0.2, 20)
	await physics_frames(2)
	for i in 40:
		Events.case_thrown.emit([&"case", &"long_case", &"shell", &"magazine_pistol"][i % 4], Transform3D(Basis.IDENTITY, Vector3(0, 1.4, 0)), Vector3(2, 1, 0.2))
	check(effects._cases.size() == ShotEffects.CASES, "%d cases" % effects._cases.size())
	await _until(func() -> bool: return effects._cases.all(func(one: Dictionary) -> bool: return one.spin == Vector3.ZERO), 8.0)
	for case in effects._cases:
		check(absf(case.node.global_position.y - 0.112) < 0.02, "one lies at %.2f" % case.node.global_position.y)


func test_the_view_settles_after_recoil() -> void:
	var rig := CameraRig.new()
	var target := Node3D.new()
	add_child(target)
	rig.target = target
	add_child(rig)
	var before := rig.pitch
	rig.kick(0.05)
	await _until(func() -> bool: return absf(rig._climb.y) < 0.0005 and rig._punch < 0.01, 5.0)
	check(absf(rig.pitch - before - 0.05) < 0.002, "climbed %.3f" % (rig.pitch - before))
	check(rig.camera.position.length() < 0.002 and absf(rig.camera.rotation.z) < 0.001, "the view stayed knocked back")
