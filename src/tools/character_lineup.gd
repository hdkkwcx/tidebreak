extends Node3D
## Shows characters for review. Open directly, or capture with options:
## --show=lead|roles|faces|crowd|layers|slope|ragdoll|far --clip=Walk --time=0.4 --turn=180 --cam=x,y,z --look=x,y,z --fov=40 --seed=1 --set=makehuman
## --show=crowd --count=60 --range=mixed|near|far prints what the people cost. Run it with --disable-vsync.

var _options := {"show": "roles", "clip": "", "time": "0.4", "turn": "0", "cam": "", "look": "", "fov": "32", "seed": "1", "count": "8", "set": "", "range": "mixed"}
var _models: Array[CharacterModel] = []
var _camera := Camera3D.new()
var _on_frame := Callable()


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=", true, 1)
		if pair.size() == 2:
			_options[pair[0]] = pair[1]
	_use_set(_options.set)
	_stage()
	match _options.show:
		"lead":
			_place(CharacterModel.ines(), Vector3.ZERO)
			_frame(Vector3(0, 1.15, 4.2), Vector3(0, 0.92, 0))
		"faces":
			# Ines first, then townspeople as they come, close enough to compare.
			for i in int(_options.count):
				var model := _place(CharacterModel.ines() if i == 0 else _look(CharacterLooks.ROLES[i % 6]), Vector3((i % 7) * 0.62 - 1.86, 0, 0))
				model.position.y = 1.56 - model.eye_height() - (i / 7) * 0.62
				model.position.z = (i / 7) * 0.7
			_frame(Vector3(0, 1.27, 6.5), Vector3(0, 1.24, 0))
		"crowd":
			_crowd(int(_options.count))
		"layers":
			_layers()
		"slope":
			_slope()
		"ragdoll":
			_falling()
		"far":
			for i in 6:
				var look := _look(CharacterLooks.ROLES[i])
				_place(look, Vector3(i * 1.6 - 4.0 - 0.4, 0, 0))
				var plain := _place(look, Vector3(i * 1.6 - 4.0 + 0.3, 0, 0))
				plain.set_process(false)
				plain._animation.advance(0.0)
				plain._show_full(false)
			_frame(Vector3(0, 1.3, 11), Vector3(0, 0.9, 0))
		_:
			_place(CharacterModel.ines(), Vector3(-4.5, 0, 0))
			_place(_look(&"constable"), Vector3(-3.4, 0, 0))
			for i in 6:
				_place(_look([&"civilian", &"dockworker", &"civilian", &"office", &"shopkeeper", &"gang"][i]), Vector3(i * 1.1 - 2.3, 0, 0))
			_frame(Vector3(-0.6, 1.4, 11.5), Vector3(-0.6, 0.9, 0))


func _process(_delta: float) -> void:
	if _on_frame.is_valid():
		_on_frame.call()


func _use_set(set_name: String) -> void:
	CharacterModel.use_set(CharacterModel.GENERATED if set_name == "makehuman" else CharacterModel.UNIVERSAL)


func _look(role: StringName, index := -1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(_options.seed), role, _models.size() if index < 0 else index])
	return CharacterModel.random_look(rng, role)


func _place(look: Dictionary, at: Vector3) -> CharacterModel:
	var model := CharacterModel.create(look)
	model.position = at
	model.rotation.y = PI + deg_to_rad(float(_options.turn))
	model.always_near = _options.show != "crowd"
	add_child(model)
	_models.append(model)
	if _options.clip != "":
		_freeze(model, _options.clip, float(_options.time))
	return model


func _freeze(model: CharacterModel, clip: String, time: float) -> void:
	model.play(clip, 0.0, 0.0)
	model._animation.seek(time, true)


func _frame(from: Vector3, to: Vector3) -> void:
	if _options.cam != "":
		var c := (_options.cam as String).split_floats(",")
		from = Vector3(c[0], c[1], c[2])
	if _options.look != "":
		var l := (_options.look as String).split_floats(",")
		to = Vector3(l[0], l[1], l[2])
	_camera.fov = float(_options.fov)
	add_child(_camera)
	_camera.look_at_from_position(from, to)
	_camera.make_current()


## A stand-in pistol that shows where the grip points.
func _arm(model: CharacterModel) -> void:
	for part: Array in [[Vector3(0.028, 0.032, 0.19), Vector3(0, 0.055, -0.07)], [Vector3(0.028, 0.11, 0.045), Vector3(0, 0, 0)]]:
		var box := MeshInstance3D.new()
		var shape := BoxMesh.new()
		shape.size = part[0]
		box.mesh = shape
		var steel := StandardMaterial3D.new()
		steel.albedo_color = Color(0.06, 0.06, 0.07)
		box.material_override = steel
		box.position = part[1]
		model.hand_attachment().add_child(box)


func _layers() -> void:
	var walk := _place(_look(&"constable"), Vector3(-3.6, 0, 0))
	_freeze(walk, "Walk", 0.35)
	walk.aim(true)
	var up := _place(_look(&"gang"), Vector3(-2.2, 0, 0))
	_freeze(up, "Jog_Fwd", 0.2)
	up.aim(true, 0.6)
	var side := _place(CharacterModel.ines(), Vector3(-0.8, 0, 0))
	_freeze(side, "Walk", 0.8)
	side.aim(true, -0.4, 0.8)
	for model in _models:
		_arm(model)
	var look := _place(_look(&"office"), Vector3(0.6, 0, 0))
	look.look_toward(Vector3(3, 2.6, 3))
	var hit := _place(_look(&"dockworker"), Vector3(2.0, 0, 0))
	var struck := _place(_look(&"shopkeeper"), Vector3(3.4, 0, 0))
	_frame(Vector3(0, 1.4, 9.5), Vector3(0, 0.95, 0))
	while is_inside_tree():
		hit.flinch(Vector3(0, 0, -1), 1.0)
		struck.flinch(Vector3(1, 0, 0), 1.0)
		await get_tree().create_timer(0.09).timeout


func _slope() -> void:
	for i in 5:
		var step := CSGBox3D.new()
		step.size = Vector3(1.2, 0.17 * (i + 1), 0.30)
		step.position = Vector3(-2.0, 0.085 * (i + 1), -0.3 * i)
		step.use_collision = true
		add_child(step)
	var ramp := CSGBox3D.new()
	ramp.size = Vector3(2.6, 0.2, 4)
	ramp.rotation.x = deg_to_rad(20)
	ramp.position = Vector3(1.4, 0.35, -0.6)
	ramp.use_collision = true
	add_child(ramp)
	for at: Vector3 in [Vector3(-2.0, 0.34, -0.42), Vector3(0.8, 0, -0.6), Vector3(2.0, 0, -0.6)]:
		var model := _place(_look(&"civilian"), at)
		if at.x > 0:
			model.position.y = 0.35 + 0.1 / cos(deg_to_rad(20))
		if at.x > 1.5:
			model.rotation.y += PI / 2
		model.poser.place_feet = true
	_frame(Vector3(3.5, 1.4, 6.5), Vector3(0, 0.9, -0.4))


func _falling() -> void:
	for i in 5:
		var model := _place(_look(CharacterLooks.ROLES[i]), Vector3(i * 1.6 - 3.2, 0, 0))
		model.play([&"Idle", &"Walk", &"Sprint", &"Jog_Fwd", &"Idle"][i], 0.0)
	_frame(Vector3(0, 2.6, 7.5), Vector3(0, 0.4, 0))
	await get_tree().create_timer(0.3).timeout
	for i in 5:
		_models[i].go_limp(Vector3(0, 0, [0, 1.2, 6, 4, 0][i]), Vector3(0, 10, -60) if i in [0, 4] else Vector3.ZERO, _models[i].global_position + Vector3.UP * (1.3 if i == 0 else 0.5))


func _crowd(count: int) -> void:
	var looks: Array[Dictionary] = []
	for i in count:
		looks.append(_look(CharacterLooks.ROLES[i % 6], i))
	# Near: everyone within 16 m, so in full detail and animated every frame. Far: everyone beyond 34 m, so merged.
	var gap: Vector2 = {"near": Vector2(0.8, 1.2), "far": Vector2(2.6, 5.0)}.get(_options.range, Vector2(1.7, 7.0))
	var start := -28.0 if _options.range == "far" else 0.0
	for i in count:
		var row := i / 10
		var model := _place(looks[i], Vector3((i % 10 - 4.5 + (row % 2) * 0.5) * gap.x, 0, start - row * gap.y))
		model.play([&"Walk", &"Walk", &"Stand", &"Idle_Talking", &"Jog_Fwd", &"Idle_TalkingPhone"][i % 6], 0.0)
	_frame(Vector3(0, 2.2, 8.5), Vector3(0, 0.9, -6))
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	await get_tree().create_timer(3.0).timeout
	# From the first callback of a frame until drawing starts: scripts, animation, layers and skeletons.
	var clock := {"start": 0, "spans": PackedFloat32Array()}
	process_priority = -1000
	_on_frame = func() -> void: clock.start = Time.get_ticks_usec()
	RenderingServer.frame_pre_draw.connect(func() -> void: clock.spans.append((Time.get_ticks_usec() - clock.start) / 1000.0))
	await get_tree().process_frame
	clock.spans.clear()
	var cpu := 0.0
	var gpu := 0.0
	for i in 200:
		await get_tree().process_frame
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) / 200.0
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()) / 200.0
	var full := _models.filter(func(model: CharacterModel) -> bool: return model._full[0].visible).size()
	var spans: PackedFloat32Array = clock.spans
	spans.sort()
	print("%d people, %d in full detail: render cpu %.2f ms, gpu %.2f ms, animation median %.2f ms, draw calls %d, triangles %d" % [count, full, cpu, gpu,
		spans[spans.size() / 2], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])


func _stage() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var tint := ProceduralSkyMaterial.new()
	tint.sky_top_color = Color(0.32, 0.47, 0.66)
	tint.sky_horizon_color = Color(0.72, 0.74, 0.74)
	tint.ground_horizon_color = Color(0.6, 0.6, 0.58)
	tint.ground_bottom_color = Color(0.3, 0.29, 0.27)
	sky.sky_material = tint
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.ssao_enabled = true
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 38, 0)
	sun.light_energy = 1.7
	sun.light_color = Color(1.0, 0.95, 0.87)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	var ground := CSGBox3D.new()
	ground.size = Vector3(200, 1, 200)
	ground.position.y = -0.5
	ground.use_collision = true
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.45, 0.45, 0.44)
	stone.roughness = 0.95
	ground.material = stone
	add_child(ground)
