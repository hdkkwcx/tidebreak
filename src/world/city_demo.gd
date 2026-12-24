extends Node3D
## Runs the city by itself: daylight sky and a slow flight over it.
## For screenshots: --view=x,y,z,tx,ty,tz fixes the camera, --eye=x,z,yaw puts it at head height, --night=0..1 sets the time of day.

const ROUTE: Array[Vector3] = [Vector3(40, 60, 760), Vector3(-60, 34, 470), Vector3(-150, 52, 250), Vector3(-10, 72, 60), Vector3(180, 70, 20),
	Vector3(330, 44, 200), Vector3(430, 52, 360), Vector3(470, 60, 560), Vector3(330, 46, 740)]

var city := City.new()
var night := 0.0

var _camera := Camera3D.new()
var _curve := Curve3D.new()
var _travelled := 0.0
var _fixed := false
var _sun := DirectionalLight3D.new()
var _world := WorldEnvironment.new()


func _ready() -> void:
	var view := PackedFloat64Array()
	var eye := PackedFloat64Array()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--view="):
			view = argument.trim_prefix("--view=").split_floats(",")
		elif argument.begins_with("--eye="):
			eye = argument.trim_prefix("--eye=").split_floats(",")
		elif argument.begins_with("--night="):
			night = float(argument.trim_prefix("--night="))
	_light()
	_camera.fov = 62.0
	_camera.far = 9000.0
	_camera.near = 0.1
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	_camera.make_current()
	for i in ROUTE.size() + 1:
		var at := ROUTE[i % ROUTE.size()]
		var pull := (ROUTE[(i + 1) % ROUTE.size()] - ROUTE[(i - 1 + ROUTE.size()) % ROUTE.size()]) / 6.0
		_curve.add_point(at, -pull, pull)
	if view.size() == 6:
		_fixed = true
		_camera.look_at_from_position(Vector3(view[0], view[1], view[2]), Vector3(view[3], view[4], view[5]))
	else:
		_fly(0.0)
	if eye.size() == 3:
		_fixed = true
		city.map = WorldMap.create(city.city_seed)
		_camera.rotation_degrees = Vector3(2, eye[2], 0)
		_camera.position = city.map.position_on_ground(eye[0], eye[1]) + Vector3.UP * 1.8
	city.focus = _camera
	city.night = night
	add_child(city)


func _process(delta: float) -> void:
	if not _fixed:
		_fly(delta)


func _fly(delta: float) -> void:
	_travelled = fposmod(_travelled + delta * 14.0, _curve.get_baked_length())
	var at := _curve.sample_baked(_travelled, true)
	var ahead := _curve.sample_baked(fposmod(_travelled + 55.0, _curve.get_baked_length()), true)
	_camera.look_at_from_position(at, ahead - Vector3.UP * 14.0)


func _light() -> void:
	_sun.rotation_degrees = Vector3(-38, -42, 0)
	_sun.light_color = Color(1.0, 0.91, 0.79).lerp(Color(0.45, 0.55, 0.8), night)
	_sun.light_energy = lerpf(2.7, 0.22, night)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 260.0
	_sun.directional_shadow_blend_splits = true
	_sun.shadow_bias = 0.06
	_sun.shadow_normal_bias = 2.2
	add_child(_sun)
	var sky := Sky.new()
	var air := ProceduralSkyMaterial.new()
	air.sky_top_color = Color(0.13, 0.30, 0.56).lerp(Color(0.012, 0.02, 0.05), night)
	air.sky_horizon_color = Color(0.60, 0.71, 0.79).lerp(Color(0.075, 0.07, 0.095), night)
	air.sky_curve = 0.13
	air.ground_bottom_color = Color(0.10, 0.13, 0.15).lerp(Color(0.004, 0.006, 0.01), night)
	air.ground_horizon_color = Color(0.60, 0.71, 0.79).lerp(Color(0.075, 0.07, 0.095), night)
	air.sun_angle_max = 6.0
	air.sun_curve = 0.08
	air.energy_multiplier = lerpf(1.35, 1.0, night)
	sky.sky_material = air
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	# Part sky light, part a warm constant that stands in for light bounced off streets and walls.
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.80, 0.77, 0.72).lerp(Color(0.25, 0.3, 0.45), night)
	environment.ambient_light_sky_contribution = 0.45
	environment.ambient_light_energy = lerpf(0.75, 0.42, night)
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = lerpf(1.6, 1.5, night)
	environment.ssao_enabled = true
	environment.ssao_radius = 1.6
	environment.ssao_intensity = 1.8
	environment.glow_enabled = true
	environment.glow_intensity = 0.35
	environment.glow_bloom = 0.02
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.60, 0.71, 0.79).lerp(Color(0.05, 0.05, 0.07), night)
	environment.fog_density = 0.00022
	environment.fog_aerial_perspective = 0.6
	environment.fog_sky_affect = 0.0
	_world.environment = environment
	add_child(_world)
