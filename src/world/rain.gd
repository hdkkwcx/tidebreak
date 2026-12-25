class_name Rain
extends Node3D
## Rain around the camera: drops that stop at roofs, splashes where they land, and veils of streaks further out.

const DROPS := 9000
const HEIGHT := 12.0  # metres above the camera where drops begin
const FALL := 13.0
const STEP := 4.0  # the height field follows in steps this long, since each one redraws the roofs

static var in_cabin := false  ## Under the roof of a moving tram, which the height field knows nothing of.

## 0 none, 1 a downpour.
var amount := 0.0
var wind := 0.0
var covered := false  # deep inside a tunnel, where not even the open end is near
## Colour of the distant veils: light from the sky.
var tint := Color.GRAY

var _drops := GPUParticles3D.new()
var _splashes := GPUParticles3D.new()
var _roofs := GPUParticlesCollisionHeightField3D.new()
var _veils: Array[MeshInstance3D] = []
var _streak := ShaderMaterial.new()
var _crown := ShaderMaterial.new()
var _motion := ShaderMaterial.new()
var _last := Vector3.INF
var _speed := Vector3.ZERO


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_streak.shader = preload("res://shaders/rain_drop.gdshader")
	_crown.shader = _streak.shader
	_crown.set_shader_parameter("splash", true)
	_motion.shader = preload("res://shaders/rain_fall.gdshader")
	var landing := ParticleProcessMaterial.new()
	landing.gravity = Vector3.ZERO
	_dress(_drops, _motion, _streak, Vector2(0.014, 0.5), DROPS, 1.5)
	_dress(_splashes, landing, _crown, Vector2(0.15, 0.1), 4000, 0.26)
	(_splashes.draw_pass_1 as QuadMesh).center_offset = Vector3(0, 0.045, 0)
	_drops.sub_emitter = _drops.get_path_to(_splashes)
	_roofs.size = Vector3(44, 70, 44)
	_roofs.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_1024
	_roofs.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	add_child(_roofs)
	for radius: float in [19.0, 42.0]:
		var drum := CylinderMesh.new()
		drum.top_radius = radius
		drum.bottom_radius = radius
		drum.height = radius * 2.2
		drum.radial_segments = 24
		drum.rings = 1
		drum.cap_top = false
		drum.cap_bottom = false
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://shaders/rain_veil.gdshader")
		paint.set_shader_parameter("across", radius * 14.0)
		paint.set_shader_parameter("speed", 26.0 / radius)
		var veil := MeshInstance3D.new()
		veil.mesh = drum
		veil.material_override = paint
		veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(veil)
		_veils.append(veil)
	_show(false)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var falling := amount > 0.01 and camera != null and not covered
	if falling != _drops.visible:
		_show(falling)
	if not falling:
		_last = Vector3.INF
		return
	var eye := camera.global_position
	if _last.distance_to(eye) > 60.0:
		_speed = Vector3.ZERO  # the camera jumped
	elif delta > 0.0:
		_speed = _speed.lerp((eye - _last) / delta, 1.0 - exp(-delta * 6.0))
	_last = eye
	var fall := Vector3(-0.8, 0.0, 0.6) * wind * 4.5 + Vector3.DOWN * FALL
	for material: ShaderMaterial in [_motion, _streak]:
		material.set_shader_parameter("fall", fall)
	# Start upwind, ahead of a moving camera and mostly in front of it, so the drops cross the view as they fall.
	var ahead := -camera.global_basis.z.slide(Vector3.UP).limit_length(1.0) * 8.0
	var lead := (_speed.slide(Vector3.UP) - fall.slide(Vector3.UP)) * (HEIGHT / FALL)
	_drops.global_position = eye + Vector3.UP * HEIGHT + ahead + lead.limit_length(40.0)
	_drops.amount_ratio = 0.0 if in_cabin else clampf(amount, 0.05, 1.0)
	_splashes.global_position = eye
	var middle := eye + ahead
	_roofs.global_position = Vector3(snappedf(middle.x, STEP), snappedf(middle.y, STEP * 2.0), snappedf(middle.z, STEP))
	for veil in _veils:
		veil.global_position = eye
		veil.global_rotation = Vector3(0.12 * wind, 0.0, 0.16 * wind)
		var paint := veil.material_override as ShaderMaterial
		paint.set_shader_parameter("strength", amount)
		paint.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	_streak.set_shader_parameter("strength", 0.6 + 0.4 * amount)


func _show(on: bool) -> void:
	for part: Node3D in [_drops, _splashes, _roofs, _veils[0], _veils[1]]:
		part.visible = on
	_drops.emitting = on


func _dress(drops: GPUParticles3D, process: Material, paint: ShaderMaterial, size: Vector2, count: int, life: float) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = paint
	drops.draw_pass_1 = quad
	drops.process_material = process
	drops.amount = count
	drops.lifetime = life
	drops.fixed_fps = 60
	drops.local_coords = false
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.visibility_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 60, 120))
	add_child(drops)
