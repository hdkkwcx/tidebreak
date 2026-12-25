class_name MastLamp
extends Node3D
## The red light on the tip of a mast. Dark glass until the mast works; then it swells and fades through the night, and is
## drawn a little larger the further off one is, as a light is seen long after the thing that carries it.

const RED := Color(1.0, 0.07, 0.03)
const PERIOD := 3.0

static var night := 1.0  # 0 by day, 1 in the dark; set by the world

var index := 0
var lit := false:
	set(value):
		lit = value
		_show()

var _glass := MeshInstance3D.new()
var _halo := MeshInstance3D.new()
var _look := StandardMaterial3D.new()
var _shine: StandardMaterial3D
var _lamp: OmniLight3D
var _time := 0.0


func _ready() -> void:
	var foot := MeshInstance3D.new()
	foot.mesh = _drum(0.09, 0.11, 0.16)
	foot.position.y = 0.08
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.16, 0.17, 0.17)
	foot.material_override = iron
	_look.albedo_color = Color(0.20, 0.012, 0.008)
	_look.roughness = 0.15
	_look.emission_enabled = true
	_look.emission = RED
	_look.emission_energy_multiplier = 0.0
	var dome := SphereMesh.new()
	dome.radius = 0.14
	dome.height = 0.30
	dome.radial_segments = 12
	dome.rings = 6
	dome.material = _look
	_glass.mesh = dome
	_glass.position.y = 0.28
	var quad := QuadMesh.new()
	_shine = LetterBox._glint().duplicate() as StandardMaterial3D
	_shine.albedo_color = RED
	_shine.disable_fog = true
	quad.material = _shine
	_halo.mesh = quad
	_halo.position.y = 0.28
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.extra_cull_margin = 30.0
	for node: MeshInstance3D in [foot, _glass]:
		node.visibility_range_end = 500.0
		add_child(node)
	add_child(_halo)
	_time = index * 0.37
	_show()


func _show() -> void:
	if not is_inside_tree():
		return
	_halo.visible = lit
	set_process(lit)
	if not lit:
		_look.emission_energy_multiplier = 0.0
	if lit and _lamp == null:
		_lamp = OmniLight3D.new()
		_lamp.light_color = RED
		_lamp.omni_range = 14.0
		_lamp.position.y = 0.4
		_lamp.distance_fade_enabled = true
		_lamp.distance_fade_begin = 90.0
		_lamp.distance_fade_length = 30.0
		add_child(_lamp)
	if _lamp:
		_lamp.visible = lit


func _process(delta: float) -> void:
	_time += delta
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var away := camera.global_position.distance_to(global_position)
	var swell := 0.25 + 0.75 * smoothstep(-0.4, 0.5, sin(_time / PERIOD * TAU))
	_halo.scale = Vector3.ONE * maxf(1.6, away * 0.016) * lerpf(0.75, 1.0, swell)
	_shine.albedo_color = RED * (swell * lerpf(0.35, 2.6, night))
	_look.emission_energy_multiplier = swell * lerpf(1.2, 6.0, night)
	_lamp.light_energy = swell * night * 1.6


static func _drum(low: float, high: float, tall: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = low
	mesh.top_radius = high
	mesh.height = tall
	mesh.radial_segments = 10
	return mesh
