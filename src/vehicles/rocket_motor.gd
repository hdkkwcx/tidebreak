class_name RocketMotor
extends Node3D
## What the truck's rocket looks and sounds like: the flame, its light, the smoke it leaves and a nozzle that stays hot for a while.
## Car does the pushing. This stands at the mouth of the nozzle and follows `car.burn`.

const FLAME := Vector3(2.0, 2.0, 7.5)
const MOUTH := 0.5
const COOLS := 0.16  # of its heat, each second

var car: Car
var heat := 0.0  ## Of the nozzle, 0 to 1.

var _look := ShaderMaterial.new()
var _flame := MeshInstance3D.new()
var _light := OmniLight3D.new()
var _throat := StandardMaterial3D.new()
var _bell := MeshInstance3D.new()
var _smoke: GPUParticles3D
var _roar: AudioStreamPlayer3D
var _lit := false


func _ready() -> void:
	position = car.spec.nozzle
	_look = look()
	_flame.mesh = BoxMesh.new()
	(_flame.mesh as BoxMesh).size = FLAME
	_flame.material_override = _look
	_flame.position.z = FLAME.z * 0.5 - 0.1
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flame)
	_light.light_color = Color(1.0, 0.56, 0.24)
	_light.omni_range = 24.0
	_light.position.z = 2.2
	add_child(_light)
	var lining := CylinderMesh.new()
	lining.top_radius = MOUTH * 0.93
	lining.bottom_radius = MOUTH * 0.42
	lining.height = 0.9
	lining.cap_top = false
	lining.cap_bottom = false
	_throat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_throat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_throat.cull_mode = BaseMaterial3D.CULL_DISABLED
	lining.material = _throat
	_bell.mesh = lining
	_bell.rotation.x = PI * 0.5  # its wide end to the rear
	_bell.position.z = -0.47
	_bell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bell)
	_show(0.0)


static func look() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/rocket_flame.gdshader")
	material.set_shader_parameter(&"size", FLAME)
	material.set_shader_parameter(&"mouth", MOUTH)
	return material


func _process(delta: float) -> void:
	var burn := car.burn
	heat = maxf(move_toward(heat, 0.0, COOLS * delta), minf(heat + burn * delta * 0.8, 1.0) if burn > 0.0 else 0.0)
	if burn > 0.0 and not _lit:
		_light_up()
	elif burn <= 0.0 and _lit:
		_go_out()
	_show(burn)


func _light_up() -> void:
	_lit = true
	if _smoke == null:
		_smoke = VehicleFx.rocket_smoke()
		_smoke.position.z = 3.6
		add_child(_smoke)
	_smoke.emitting = true
	AudioDirector.play_at(&"rocket_light", global_position)
	_roar = AudioDirector.play_on(&"rocket_burn", self)


func _go_out() -> void:
	_lit = false
	_smoke.emitting = false
	AudioDirector.play_at(&"rocket_stop", global_position)
	if is_instance_valid(_roar):
		AudioDirector.stop_on(_roar, 0.25)
	_roar = null


func _show(burn: float) -> void:
	_flame.visible = burn > 0.01
	_light.visible = burn > 0.01
	_bell.visible = heat > 0.01
	if _flame.visible:
		_look.set_shader_parameter(&"burn", burn)
		_light.light_energy = burn * (7.0 + 1.4 * sin(Time.get_ticks_msec() * 0.043) + 0.9 * sin(Time.get_ticks_msec() * 0.097))
	if _bell.visible:  # through dark red and orange, as steel does
		_throat.albedo_color = Color(1.9 * heat, 0.75 * heat ** 2.2, 0.28 * heat ** 4.0)
