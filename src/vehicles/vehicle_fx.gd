class_name VehicleFx
extends RefCounted
## Particle emitters for vehicles, built in code around one soft puff texture.

static var _puff: Texture2D
static var _drops: Texture2D


static func puff() -> Texture2D:
	if _puff == null:
		var noise := FastNoiseLite.new()
		noise.seed = 7
		noise.frequency = 0.035
		noise.fractal_octaves = 4
		var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var d := Vector2(x - 63.5, y - 63.5).length() / 63.5
				var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
				var a := smoothstep(1.0, 0.1, d + (n - 0.5) * 0.7) * smoothstep(1.0, 0.8, d)
				var shade := 0.72 + 0.28 * n
				image.set_pixel(x, y, Color(shade, shade, shade, a))
		image.generate_mipmaps()
		_puff = ImageTexture.create_from_image(image)
	return _puff


## A scatter of fine drops, so that spray breaks up instead of looking like wool.
static func drops() -> Texture2D:
	if _drops == null:
		var random := RandomNumberGenerator.new()
		random.seed = 11
		var level := PackedFloat32Array()
		level.resize(128 * 128)
		for i in 170:
			var out := absf(random.randfn(0.0, 0.42))
			var at := Vector2(63.5, 63.5) + Vector2.from_angle(random.randf() * TAU) * minf(out, 0.95) * 60.0
			var size := random.randf_range(1.0, 3.6) * (1.15 - minf(out, 1.0) * 0.6)
			for y in range(maxi(int(at.y - size - 1), 0), mini(int(at.y + size + 2), 128)):
				for x in range(maxi(int(at.x - size - 1), 0), mini(int(at.x + size + 2), 128)):
					var there := y * 128 + x
					level[there] = minf(level[there] + smoothstep(size, size * 0.35, Vector2(x, y).distance_to(at)) * 0.8, 1.0)
		var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var mist := smoothstep(1.0, 0.0, Vector2(x - 63.5, y - 63.5).length() / 60.0) * 0.16
				image.set_pixel(x, y, Color(1, 1, 1, maxf(level[y * 128 + x], mist)))
		image.generate_mipmaps()
		_drops = ImageTexture.create_from_image(image)
	return _drops


static func _cloud(amount: int, seconds: float, size: float, colours: Gradient, glow := 0.0) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = seconds
	particles.local_coords = false
	particles.visibility_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 40, 40))
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var process := ParticleProcessMaterial.new()
	process.angle_min = -180.0
	process.angle_max = 180.0
	process.angular_velocity_min = -30.0
	process.angular_velocity_max = 30.0
	process.scale_min = 0.7
	process.scale_max = 1.3
	var ramp := GradientTexture1D.new()
	ramp.gradient = colours
	process.color_ramp = ramp
	particles.process_material = process
	var material := StandardMaterial3D.new()
	material.albedo_texture = puff()
	material.render_priority = 1  # after the sea, which would paint over it
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.proximity_fade_enabled = true
	material.proximity_fade_distance = 0.5
	if glow > 0.0:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(glow, glow, glow)
	else:
		material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		material.roughness = 1.0
		material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = material
	particles.draw_pass_1 = quad
	return particles


static func _ramp(stops: Array) -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(stops.map(func(s: Array) -> float: return s[0]))
	gradient.colors = PackedColorArray(stops.map(func(s: Array) -> Color: return s[1]))
	return gradient


static func _grow(process: ParticleProcessMaterial, from: float, to: float) -> void:
	var curve := Curve.new()
	curve.max_value = maxf(from, to)
	curve.add_point(Vector2(0, from))
	curve.add_point(Vector2(1, to))
	var texture := CurveTexture.new()
	texture.curve = curve
	process.scale_curve = texture


static func tyre_smoke(wide := 0.75) -> GPUParticles3D:
	var grey := Color(0.78, 0.78, 0.80)
	var fx := _cloud(80, 1.7, 0.9, _ramp([[0.0, Color(grey, 0.0)], [0.12, Color(grey, 0.48)], [1.0, Color(grey, 0.0)]]))
	var process: ParticleProcessMaterial = fx.process_material
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(wide, 0.05, 0.4)
	process.direction = Vector3.UP
	process.spread = 60.0
	process.initial_velocity_min = 0.3
	process.initial_velocity_max = 1.2
	process.gravity = Vector3(0, 0.7, 0)
	_grow(process, 0.5, 2.6)
	return fx


## Water thrown up by a bow, or in a burst when a hull slaps down.
static func spray(amount := 170, wide := 0.2, burst := false, side := 1.0) -> GPUParticles3D:
	var white := Color(0.93, 0.96, 0.97)
	var fx := _cloud(amount, 0.85, 0.62, _ramp([[0.0, Color(white, 0.0)], [0.06, Color(white, 0.55)], [0.45, Color(white, 0.30)], [1.0, Color(white, 0.0)]]))
	var process: ParticleProcessMaterial = fx.process_material
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(wide, 0.05, 0.7)
	process.direction = Vector3(0.8 * side, 0.62, -0.25) if not burst else Vector3(0, 1, -0.3)
	process.spread = 17.0 if not burst else 62.0
	process.initial_velocity_min = 1.8
	process.initial_velocity_max = 5.6
	process.gravity = Vector3(0, -9.8, 0)
	process.damping_min = 0.6
	process.damping_max = 1.6
	process.scale_min = 0.4
	_grow(process, 0.45, 1.9)
	((fx.draw_pass_1 as QuadMesh).material as StandardMaterial3D).albedo_texture = drops()
	if burst:
		fx.one_shot = true
		fx.explosiveness = 0.9
		fx.emitting = false
	return fx


## The trail of a rocket. It thins out close to the camera, which drives through it.
static func rocket_smoke() -> GPUParticles3D:
	var grey := Color(0.66, 0.65, 0.64)
	var fx := _cloud(130, 2.4, 1.3, _ramp([[0.0, Color(1.0, 0.62, 0.32, 0.0)], [0.07, Color(0.86, 0.62, 0.46, 0.34)], [0.2, Color(grey, 0.36)], [1.0, Color(grey, 0.0)]]))
	fx.visibility_aabb = AABB(Vector3(-15, -6, -15), Vector3(30, 20, 200))
	var process: ParticleProcessMaterial = fx.process_material
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.35
	process.direction = Vector3(0, 0, 1)
	process.spread = 9.0
	process.initial_velocity_min = 11.0
	process.initial_velocity_max = 19.0
	process.damping_min = 9.0
	process.damping_max = 14.0
	process.gravity = Vector3(0.3, 1.0, 0)
	_grow(process, 0.6, 3.4)
	var material := (fx.draw_pass_1 as QuadMesh).material as StandardMaterial3D
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = 2.0
	material.distance_fade_max_distance = 9.0
	return fx


## What a rotor drives before it along the ground: dust, or spray off the sea. A ring that runs outward.
static func downwash(radius: float, wet: bool) -> GPUParticles3D:
	var tone := Color(0.90, 0.94, 0.96) if wet else Color(0.52, 0.48, 0.41)
	var fx := _cloud(150, 1.5, 1.5, _ramp([[0.0, Color(tone, 0.0)], [0.16, Color(tone, 0.26 if wet else 0.17)], [1.0, Color(tone, 0.0)]]))
	fx.visibility_aabb = AABB(Vector3(-30, -2, -30), Vector3(60, 12, 60))
	var process: ParticleProcessMaterial = fx.process_material
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	process.emission_ring_axis = Vector3.UP
	process.emission_ring_height = 0.2
	process.emission_ring_radius = radius * 0.95
	process.emission_ring_inner_radius = radius * 0.45
	process.direction = Vector3.UP
	process.spread = 60.0
	process.initial_velocity_min = 0.2
	process.initial_velocity_max = 0.9
	process.radial_velocity_min = 7.0
	process.radial_velocity_max = 13.0
	process.damping_min = 3.0
	process.damping_max = 6.0
	process.gravity = Vector3(0, 0.5, 0)
	_grow(process, 0.5, 2.6)
	var material := (fx.draw_pass_1 as QuadMesh).material as StandardMaterial3D
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = 2.0
	material.distance_fade_max_distance = 8.0
	return fx


static func engine_smoke(dark: bool) -> GPUParticles3D:
	var tone := Color(0.05, 0.05, 0.055) if dark else Color(0.72, 0.73, 0.75)
	var fx := _cloud(40, 2.6, 0.8, _ramp([[0.0, Color(tone, 0.0)], [0.15, Color(tone, 0.62 if dark else 0.30)], [1.0, Color(tone, 0.0)]]))
	var process: ParticleProcessMaterial = fx.process_material
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.4, 0.05, 0.25)
	process.direction = Vector3.UP
	process.spread = 14.0
	process.initial_velocity_min = 1.0
	process.initial_velocity_max = 2.0
	process.gravity = Vector3(0.3, 0.9, 0)
	_grow(process, 0.5, 2.8)
	return fx


## `big` 1 is a burning engine; a doorway takes more.
static func fire(big := 1.0) -> GPUParticles3D:
	var fx := _cloud(60, 0.75, 0.62 * big, _ramp([[0.0, Color(1.0, 0.85, 0.45, 0.0)], [0.12, Color(1.0, 0.62, 0.18, 0.75)],
			[0.55, Color(0.95, 0.22, 0.04, 0.45)], [1.0, Color(0.25, 0.02, 0.0, 0.0)]]), 1.9)
	var process: ParticleProcessMaterial = fx.process_material
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.62, 0.08, 0.45) * big
	process.direction = Vector3.UP
	process.spread = 10.0
	process.initial_velocity_min = 1.2 * big
	process.initial_velocity_max = 2.6 * big
	process.gravity = Vector3(0, 2.2, 0)
	_grow(process, 1.2, 0.35)
	return fx


## A jet of water along -Z that falls over its length.
static func jet(speed := 13.25, fall := 5.0, seconds := 0.62) -> GPUParticles3D:
	var white := Color(0.88, 0.93, 0.95)
	var fx := _cloud(220, seconds, 0.34, _ramp([[0.0, Color(white, 0.75)], [0.5, Color(white, 0.5)], [1.0, Color(white, 0.0)]]))
	var process: ParticleProcessMaterial = fx.process_material
	process.direction = Vector3(0, 0, -1)
	process.spread = 2.2
	process.initial_velocity_min = speed - 0.75
	process.initial_velocity_max = speed + 0.75
	process.gravity = Vector3(0, -fall, 0)
	process.scale_min = 0.5
	_grow(process, 0.35, 2.4)
	((fx.draw_pass_1 as QuadMesh).material as StandardMaterial3D).albedo_texture = drops()
	return fx


## What rises where water meets fire.
static func steam() -> GPUParticles3D:
	var white := Color(0.86, 0.87, 0.88)
	var fx := _cloud(60, 3.0, 1.3, _ramp([[0.0, Color(white, 0.0)], [0.15, Color(white, 0.42)], [1.0, Color(white, 0.0)]]))
	var process: ParticleProcessMaterial = fx.process_material
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.8, 0.2, 0.8)
	process.direction = Vector3.UP
	process.spread = 25.0
	process.initial_velocity_min = 1.2
	process.initial_velocity_max = 2.8
	process.gravity = Vector3(0.4, 1.1, 0)
	_grow(process, 0.6, 3.0)
	return fx


## Where a jet of water meets something that does not burn.
static func splash() -> GPUParticles3D:
	var white := Color(0.88, 0.93, 0.95)
	var fx := _cloud(90, 0.5, 0.3, _ramp([[0.0, Color(white, 0.6)], [0.5, Color(white, 0.35)], [1.0, Color(white, 0.0)]]))
	var process: ParticleProcessMaterial = fx.process_material
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.12
	process.direction = Vector3.UP
	process.spread = 75.0
	process.initial_velocity_min = 1.2
	process.initial_velocity_max = 3.6
	process.gravity = Vector3(0, -8.0, 0)
	_grow(process, 0.5, 1.8)
	((fx.draw_pass_1 as QuadMesh).material as StandardMaterial3D).albedo_texture = drops()
	return fx


## A column of smoke that shows from streets away where it burns.
static func pall() -> GPUParticles3D:
	var tone := Color(0.07, 0.07, 0.075)
	var fx := _cloud(44, 9.0, 2.2, _ramp([[0.0, Color(tone, 0.0)], [0.08, Color(tone, 0.6)], [0.6, Color(tone.lightened(0.1), 0.35)], [1.0, Color(tone.lightened(0.2), 0.0)]]))
	fx.visibility_aabb = AABB(Vector3(-25, -5, -25), Vector3(50, 70, 50))
	var process: ParticleProcessMaterial = fx.process_material
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.5
	process.direction = Vector3.UP
	process.spread = 6.0
	process.initial_velocity_min = 3.2
	process.initial_velocity_max = 4.6
	process.gravity = Vector3(0.22, 0.0, 0.08)
	_grow(process, 0.6, 3.6)
	return fx


## One-shot fireball, smoke column and flash that clean themselves up.
static func explosion(parent: Node, at: Vector3) -> void:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = at
	var ball := _cloud(46, 0.85, 2.0, _ramp([[0.0, Color(1.0, 0.92, 0.65, 0.9)], [0.25, Color(1.0, 0.5, 0.12, 0.8)],
			[0.7, Color(0.6, 0.10, 0.02, 0.35)], [1.0, Color(0.1, 0.01, 0.0, 0.0)]]), 1.6)
	var smoke := _cloud(44, 3.8, 2.4, _ramp([[0.0, Color(0.03, 0.028, 0.026, 0.0)], [0.10, Color(0.045, 0.04, 0.038, 0.85)],
			[1.0, Color(0.10, 0.10, 0.10, 0.0)]]))
	var sparks := _cloud(70, 1.3, 0.09, _ramp([[0.0, Color(1.0, 0.85, 0.5, 1.0)], [1.0, Color(1.0, 0.25, 0.05, 0.0)]]), 6.0)
	for fx: GPUParticles3D in [smoke, ball, sparks]:
		fx.one_shot = true
		fx.explosiveness = 0.92
		var process: ParticleProcessMaterial = fx.process_material
		process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		process.emission_sphere_radius = 0.9
		process.direction = Vector3.UP
		process.spread = 80.0
		process.initial_velocity_min = 2.0
		process.initial_velocity_max = 7.0
		process.damping_min = 3.0
		process.damping_max = 5.0
		process.gravity = Vector3(0, 1.6, 0)
		_grow(process, 0.7, 2.0)
		root.add_child(fx)
	var smoke_process: ParticleProcessMaterial = smoke.process_material
	smoke_process.gravity = Vector3(0.4, 2.4, 0)
	var spark_process: ParticleProcessMaterial = sparks.process_material
	spark_process.initial_velocity_max = 18.0
	spark_process.damping_max = 1.0
	spark_process.damping_min = 0.0
	spark_process.gravity = Vector3(0, -9.8, 0)
	spark_process.scale_curve = null
	for fx: GPUParticles3D in [smoke, ball, sparks]:
		fx.emitting = true
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.62, 0.28)
	flash.light_energy = 30.0
	flash.omni_range = 26.0
	root.add_child(flash)
	flash.position.y = 1.0
	var tween := root.create_tween()
	tween.tween_property(flash, "light_energy", 0.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_interval(4.5)
	tween.tween_callback(root.queue_free)
