class_name DayCycle
extends Node3D
## Sun, moon, sky, fog and exposure for the time of day and weather. One game hour lasts two minutes by default.

@export var hour := 8.0
@export var hours_per_second := 1.0 / 120.0
@export_range(0.0, 1.0) var overcast := 0.0
@export_range(0.0, 1.0) var mist := 0.0

## 0 by day, 1 by night. Drives street lights, windows and headlights.
var night := 0.0
var environment := Environment.new()

var _sun := DirectionalLight3D.new()
var _moon := DirectionalLight3D.new()
var _sky := ProceduralSkyMaterial.new()
var _announced := -1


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
	_moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	var sky := Sky.new()
	sky.sky_material = _sky
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ssao_enabled = true
	environment.ssao_radius = 1.6
	environment.ssao_intensity = 1.8
	environment.ssr_enabled = true
	environment.glow_enabled = true
	environment.glow_intensity = 0.45
	environment.glow_bloom = 0.04
	environment.fog_enabled = true
	environment.fog_aerial_perspective = 0.6
	environment.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	apply()


func _process(delta: float) -> void:
	hour = fposmod(hour + delta * hours_per_second, 24.0)
	apply()
	if int(hour) != _announced:
		_announced = int(hour)
		Events.time_changed.emit(hour)


func apply() -> void:
	# Sunrise near 6, sunset near 18, with the path tilted so noon is never straight overhead.
	var arc := (hour - 6.0) / 12.0 * PI
	var to_sun := Vector3(cos(arc), sin(arc) * 0.86, 0.42).normalized()
	_sun.basis = Basis.looking_at(-to_sun, Vector3.UP)
	_moon.basis = Basis.looking_at(-Vector3(-to_sun.x, maxf(-to_sun.y, 0.25), 0.35).normalized(), Vector3.UP)
	var height := to_sun.y
	var day := smoothstep(-0.06, 0.28, height)
	var low := clampf(1.0 - absf(height - 0.04) / 0.26, 0.0, 1.0) * (1.0 - overcast * 0.8)
	night = 1.0 - smoothstep(-0.1, 0.12, height)

	_sun.light_color = Color(1.0, 0.96, 0.9).lerp(Color(1.0, 0.56, 0.3), low)
	_sun.light_energy = smoothstep(-0.03, 0.2, height) * lerpf(2.7, 0.5, overcast)
	_sun.visible = _sun.light_energy > 0.001
	_moon.light_energy = night * lerpf(0.42, 0.12, overcast)
	_moon.visible = _moon.light_energy > 0.001

	var top := Color(0.014, 0.024, 0.058).lerp(Color(0.13, 0.31, 0.56), day)
	var horizon := Color(0.075, 0.075, 0.105).lerp(Color(0.6, 0.71, 0.79), day)
	horizon = horizon.lerp(Color(0.93, 0.47, 0.27), low * 0.75)
	var cloud := Color(0.025, 0.03, 0.04).lerp(Color(0.5, 0.54, 0.58), day)
	_sky.sky_top_color = top.lerp(cloud, overcast)
	_sky.sky_horizon_color = horizon.lerp(cloud * 1.12, overcast)
	_sky.ground_horizon_color = _sky.sky_horizon_color
	_sky.ground_bottom_color = _sky.sky_horizon_color.darkened(0.6)
	_sky.sky_curve = lerpf(0.11, 0.3, overcast)
	# Part sky, part a constant that stands in for light bounced off streets and walls.
	environment.ambient_light_color = Color(0.3, 0.36, 0.52).lerp(Color(0.8, 0.77, 0.72), day)
	environment.ambient_light_sky_contribution = 0.45
	environment.ambient_light_energy = lerpf(0.85, 0.75, day)
	environment.fog_light_color = _sky.sky_horizon_color
	# A light sea haze; the engine's default is thick enough to hide the city.
	environment.volumetric_fog_density = 0.0012 + overcast * 0.002 + mist * 0.03
	environment.volumetric_fog_albedo = Color(0.86, 0.9, 0.93)
	environment.volumetric_fog_length = 160.0
	environment.volumetric_fog_sky_affect = 0.0
	environment.fog_density = 0.00022 + overcast * 0.0006 + mist * 0.006
	environment.tonemap_exposure = lerpf(1.75, 1.6, day)
