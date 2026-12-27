class_name DayCycle
extends Node3D
## Sun, moon, sky, fog and exposure for the time of day and weather. One game hour lasts two minutes by default.
## Shade is lit by the sky's own reflection map: blue from above, and below the horizon the warm light that sunny
## streets and walls throw back.

@export var hour := 8.0
@export var hours_per_second := 1.0 / 120.0
## Weather writes these three every frame.
@export_range(0.0, 1.0) var overcast := 0.12
@export_range(0.0, 1.0) var mist := 0.0
@export_range(0.0, 1.0) var wind := 0.3

## 0 by day, 1 by night. Drives street lights, windows and headlights.
var night := 0.0
var environment := Environment.new()
var weather := Weather.new()
var rain := Rain.new()
var lightning := Lightning.new()

const WINDOW := 2.6  # metres, the top of a shop window
const SILL_STRIP := 1.2

var _sun := DirectionalLight3D.new()
var _moon := DirectionalLight3D.new()
var _sky := ShaderMaterial.new()
var _announced := -1
var _drift := Vector2.ZERO  ## Added to where the noise is read, so clouds move the other way: with the wind, as the rain slants.
var _banks := FogVolume.new()
var _mist := ShaderMaterial.new()


func _ready() -> void:
	for light: DirectionalLight3D in [_sun, _moon]:
		light.shadow_enabled = true
		light.directional_shadow_max_distance = 260.0
		light.light_angular_distance = 0.5
		light.directional_shadow_blend_splits = true
		light.shadow_bias = 0.06
		light.shadow_normal_bias = 2.2
		add_child(light)
	_moon.light_color = Color(0.56, 0.68, 0.95)
	_sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY  # the sky shader draws both discs itself
	_moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_sky.shader = preload("res://shaders/sky.gdshader")
	_sky.set_shader_parameter("cover_map", _cloud_cover())
	_sky.set_shader_parameter("detail_map", _cloud_detail())
	var sky := Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_sky_contribution = 0.7
	environment.tonemap_agx_contrast = 1.32
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 1.08
	environment.ssao_enabled = true
	environment.ssao_radius = 1.6
	environment.ssao_intensity = 1.8
	environment.ssr_enabled = true
	environment.glow_enabled = true
	environment.glow_intensity = 0.45
	environment.glow_bloom = 0.04
	environment.fog_enabled = true
	environment.fog_sun_scatter = 0.12
	environment.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	_mist.shader = preload("res://shaders/mist.gdshader")
	_mist.set_shader_parameter("noise_map", _sky.get_shader_parameter("cover_map"))
	_banks.material = _mist
	_banks.size = Vector3(330, 120, 330)
	_banks.top_level = true
	_banks.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for part: Node3D in [weather, rain, lightning, _banks]:
		add_child(part)
	apply()


func _process(delta: float) -> void:
	hour = fposmod(hour + delta * hours_per_second, 24.0)
	weather.advance(delta, delta * hours_per_second, hour)
	_drift -= Vector2(-0.8, 0.6) * delta * lerpf(14.0, 45.0, wind)
	apply()
	_banks.visible = mist > 0.02 and environment.volumetric_fog_enabled
	var camera := get_viewport().get_camera_3d()
	if _banks.visible and camera:
		_banks.global_position = camera.global_position
		_mist.set_shader_parameter("amount", mist)
		_mist.set_shader_parameter("drift", _drift * 0.12)
	if int(hour) != _announced:
		_announced = int(hour)
		Events.time_changed.emit(hour)


func apply() -> void:
	overcast = weather.overcast
	mist = weather.mist
	wind = weather.wind
	lightning.active = weather.rain > 0.75
	# Sunrise near 6, sunset near 18, with the path tilted so noon is never straight overhead.
	var arc := (hour - 6.0) / 12.0 * PI
	var to_sun := Vector3(cos(arc), sin(arc) * 0.86, 0.42).normalized()
	var to_moon := Vector3(-to_sun.x, maxf(-to_sun.y, 0.25), 0.35).normalized()
	_sun.basis = Basis.looking_at(-to_sun, Vector3.UP)
	_moon.basis = Basis.looking_at(-to_moon, Vector3.UP)
	var height := to_sun.y
	var day := smoothstep(-0.12, 0.3, height)
	var low := clampf(1.0 - absf(height - 0.04) / 0.32, 0.0, 1.0)
	var dull := smoothstep(0.35, 1.0, overcast)  # a few clouds do not dim the sun
	night = 1.0 - smoothstep(-0.1, 0.12, height)

	var sun_tint := Color(1.0, 0.95, 0.86).lerp(Color(1.0, 0.5, 0.22), low * low)
	_sun.light_color = sun_tint
	_sun.light_energy = smoothstep(-0.03, 0.22, height) * lerpf(4.3, 0.35, dull) * (1.0 - mist * 0.6)
	_sun.light_angular_distance = lerpf(0.5, 4.0, maxf(dull, mist))
	_sun.light_specular = maxf(1.0 - 1.15 * maxf(dull, mist), 0.0)  # no glints from a hidden sun
	_sun.visible = _sun.light_energy > 0.001
	# The moon takes over once the sun is down, so only one of them ever casts shadows.
	_moon.light_energy = smoothstep(-0.03, -0.16, height) * lerpf(0.8, 0.4, dull)
	_moon.visible = _moon.light_energy > 0.001 and not _sun.visible

	var warm := low * (1.0 - dull * 0.85)
	var zenith := Color(0.006, 0.011, 0.03).lerp(Color(0.06, 0.18, 0.48), day)
	zenith = zenith.lerp(Color(0.16, 0.2, 0.42), warm * 0.55)
	var horizon := Color(0.035, 0.042, 0.075).lerp(Color(0.5, 0.64, 0.78), day)
	horizon = horizon.lerp(Color(0.95, 0.5, 0.27) * (0.25 + 0.75 * day), warm * 0.8)
	var grey := Color(0.034, 0.04, 0.056).lerp(Color(0.42, 0.46, 0.5), day)
	zenith = zenith.lerp(grey * 0.8, dull * 0.9)
	horizon = horizon.lerp(grey, maxf(dull * 0.9, mist * 0.7))
	# Streets and walls in the sun light the shade beside them.
	var bounce := sun_tint * Color(0.95, 0.85, 0.74) * _sun.light_energy * 0.15 * (0.35 + 0.65 * clampf(height * 1.6, 0.0, 1.0)) + horizon * lerpf(1.5, 0.28, day)
	var towards := Color(1.0, 0.97, 0.92).lerp(Color(1.0, 0.46, 0.2), low * low)
	_sky.set_shader_parameter("sun_direction", to_sun)
	_sky.set_shader_parameter("moon_direction", to_moon)
	_sky.set_shader_parameter("zenith", _light(zenith))
	_sky.set_shader_parameter("horizon", _light(horizon))
	_sky.set_shader_parameter("bounce", _light(bounce))
	_sky.set_shader_parameter("sun_colour", _light(towards * smoothstep(-0.12, 0.05, height) * (1.0 - dull * 0.9) * 2.4))
	var moonlit := Color(0.05, 0.06, 0.09) * night
	_sky.set_shader_parameter("cloud_light", _light(towards * smoothstep(-0.08, 0.2, height) * lerpf(1.0, 0.18, dull) + moonlit))
	_sky.set_shader_parameter("cloud_shade", _light((zenith * 0.45 + horizon * 0.4) * lerpf(1.0, 0.8, dull)))
	_sky.set_shader_parameter("cover", minf(overcast * 1.1, 1.0))
	_sky.set_shader_parameter("haze", mist)
	_sky.set_shader_parameter("starlight", smoothstep(-0.07, -0.25, height) * (1.0 - mist) * (1.0 - dull))
	_sky.set_shader_parameter("moonlight", smoothstep(0.1, -0.1, height) * (1.0 - mist * 0.9))
	_sky.set_shader_parameter("star_turn", hour / 24.0 * TAU)
	_sky.set_shader_parameter("drift", _drift)
	_sky.set_shader_parameter("flash", lightning.flash)
	_sky.set_shader_parameter("flash_direction", lightning.direction)
	rain.amount = weather.rain
	rain.wind = wind
	rain.tint = horizon * 1.1 + Color(0.5, 0.56, 0.7) * lightning.flash

	environment.ambient_light_energy = lerpf(5.0, 2.3 + dull * 1.8, day)
	# The engine takes these two as sRGB; the sky shader gets the same colours as linear light.
	environment.ambient_light_color = bounce.lerp(horizon, 0.35).linear_to_srgb()
	environment.fog_light_color = horizon.linear_to_srgb()
	# A light sea haze; the engine's default is thick enough to hide the city.
	environment.volumetric_fog_density = 0.0005 + overcast * 0.002 + mist * 0.005
	environment.volumetric_fog_albedo = Color(0.86, 0.9, 0.93)
	environment.volumetric_fog_ambient_inject = lerpf(0.25, 0.6, day) * maxf(mist, dull * 0.4)  # without it fog in the shade is black smoke
	environment.volumetric_fog_length = 160.0
	environment.volumetric_fog_sky_affect = mist
	environment.fog_density = 0.00016 + overcast * 0.0006 + mist * (0.0035 if environment.volumetric_fog_enabled else 0.012)
	environment.fog_sun_scatter = 0.12 * (1.0 - mist)
	environment.tonemap_exposure = lerpf(2.0, 1.6, day)


## Colours above are mixed as linear light, which is how the shader wants them.
static func _light(colour: Color) -> Vector3:
	return Vector3(colour.r, colour.g, colour.b)


## Where clouds gather, seen from above.
static func _cloud_cover() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.009
	noise.fractal_octaves = 5
	noise.fractal_gain = 0.52
	noise.seed = 11
	var picture := NoiseTexture2D.new()
	picture.width = 512
	picture.height = 512
	picture.seamless = true
	picture.generate_mipmaps = true
	picture.noise = noise
	return picture


## Billows that eat into the edges of clouds.
static func _cloud_detail() -> NoiseTexture3D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	noise.frequency = 0.07
	noise.fractal_octaves = 3
	noise.seed = 5
	var picture := NoiseTexture3D.new()
	picture.width = 64
	picture.height = 64
	picture.depth = 64
	picture.seamless = true
	picture.noise = noise
	return picture


## Whether the sun reaches far through shop windows that look this way. A strip behind the sill does not count.
func shines_into(out: Vector3) -> bool:
	var sun := _sun.global_basis.z
	return _sun.visible and out.dot(sun) * WINDOW > SILL_STRIP * maxf(sun.y, 0.0)
