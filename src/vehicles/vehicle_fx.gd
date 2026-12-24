class_name VehicleFx
extends RefCounted
## Particle emitters for vehicles, built in code around one soft puff texture.

static var _puff: Texture2D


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
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.proximity_fade_enabled = true
	material.proximity_fade_distance = 0.5
	if glow > 0.0:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(glow, glow, glow)
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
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


static func tyre_smoke() -> GPUParticles3D:
	var grey := Color(0.78, 0.78, 0.80)
	var fx := _cloud(48, 1.5, 0.9, _ramp([[0.0, Color(grey, 0.0)], [0.12, Color(grey, 0.34)], [1.0, Color(grey, 0.0)]]))
	var process: ParticleProcessMaterial = fx.process_material
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.75, 0.05, 0.4)
	process.direction = Vector3.UP
	process.spread = 60.0
	process.initial_velocity_min = 0.3
	process.initial_velocity_max = 1.2
	process.gravity = Vector3(0, 0.7, 0)
	_grow(process, 0.5, 2.6)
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


static func fire() -> GPUParticles3D:
	var fx := _cloud(60, 0.75, 0.62, _ramp([[0.0, Color(1.0, 0.85, 0.45, 0.0)], [0.12, Color(1.0, 0.62, 0.18, 0.75)],
			[0.55, Color(0.95, 0.22, 0.04, 0.45)], [1.0, Color(0.25, 0.02, 0.0, 0.0)]]), 2.4)
	var process: ParticleProcessMaterial = fx.process_material
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.62, 0.08, 0.45)
	process.direction = Vector3.UP
	process.spread = 10.0
	process.initial_velocity_min = 1.2
	process.initial_velocity_max = 2.6
	process.gravity = Vector3(0, 2.2, 0)
	_grow(process, 1.2, 0.35)
	return fx


## One-shot fireball, smoke column and flash that clean themselves up.
static func explosion(parent: Node, at: Vector3) -> void:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = at
	var ball := _cloud(46, 0.85, 2.0, _ramp([[0.0, Color(1.0, 0.92, 0.65, 0.9)], [0.25, Color(1.0, 0.5, 0.12, 0.8)],
			[0.7, Color(0.6, 0.10, 0.02, 0.35)], [1.0, Color(0.1, 0.01, 0.0, 0.0)]]), 2.6)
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
