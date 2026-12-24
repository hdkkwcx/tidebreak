class_name ShotEffects
extends Node3D
## Muzzle flashes, tracers, dust and sparks for every shot fired by anyone.

const TRACER_SPEED := 320.0
const MARKS := 60

var _tracers: Array[Dictionary] = []  # node, from, way, left
var _flashes: Array[Dictionary] = []  # node, left
var _marks: Array[MeshInstance3D] = []
var _next_mark := 0
var _streak := StandardMaterial3D.new()
var _glow := StandardMaterial3D.new()
var _hole := StandardMaterial3D.new()
var _streak_mesh := BoxMesh.new()
var _flash_mesh := QuadMesh.new()
var _mark_mesh := QuadMesh.new()
var _puffs := {}


func _ready() -> void:
	for material: StandardMaterial3D in [_streak, _glow]:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_streak.albedo_color = Color(1.0, 0.78, 0.45, 0.55)
	_glow.albedo_color = Color(4.0, 2.5, 1.1)
	_glow.albedo_texture = _soft_dot(true)
	_glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_glow.billboard_keep_scale = true
	_hole.albedo_texture = _soft_dot(false)
	_hole.albedo_color = Color(0.03, 0.03, 0.03, 0.85)
	_hole.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hole.roughness = 1.0
	_streak_mesh.size = Vector3(0.014, 0.014, 2.4)
	_streak_mesh.material = _streak
	_flash_mesh.size = Vector2(0.42, 0.42)
	_flash_mesh.material = _glow
	_mark_mesh.size = Vector2(0.07, 0.07)
	_mark_mesh.material = _hole
	Events.shot_fired.connect(_on_shot)


func _process(delta: float) -> void:
	for i in range(_tracers.size() - 1, -1, -1):
		var tracer := _tracers[i]
		var step := TRACER_SPEED * delta
		tracer.left -= step
		(tracer.node as Node3D).global_position += tracer.way * step
		if tracer.left <= 0.0:
			tracer.node.queue_free()
			_tracers.remove_at(i)
	for i in range(_flashes.size() - 1, -1, -1):
		_flashes[i].left -= delta
		if _flashes[i].left <= 0.0:
			_flashes[i].node.queue_free()
			_flashes.remove_at(i)


func _on_shot(muzzle: Vector3, traces: Array[Dictionary]) -> void:
	_flash(muzzle)
	for trace in traces:
		var path: Vector3 = trace.to - muzzle
		if path.length() > 5.0:
			_trace(muzzle, path)
		if trace.hit and is_instance_valid(trace.collider):
			_strike(trace)


func _flash(at: Vector3) -> void:
	var holder := Node3D.new()
	var shape := MeshInstance3D.new()
	shape.mesh = _flash_mesh
	shape.scale = Vector3.ONE * randf_range(0.75, 1.25)
	shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(shape)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.72, 0.4)
	light.light_energy = 3.0
	light.omni_range = 7.0
	holder.add_child(light)
	add_child(holder)
	holder.global_position = at
	_flashes.append({"node": holder, "left": 0.045})


func _trace(from: Vector3, path: Vector3) -> void:
	var streak := MeshInstance3D.new()
	streak.mesh = _streak_mesh
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(streak)
	var way := path.normalized()
	streak.look_at_from_position(from + way * 1.4, from + way * 3.0, Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT)
	_tracers.append({"node": streak, "way": way, "left": path.length() - 2.6})


func _strike(trace: Dictionary) -> void:
	if trace.collider is CharacterBody3D:
		return
	var metal: bool = trace.collider is Car
	_puff(trace.to, trace.normal, metal)
	if not trace.collider is StaticBody3D:
		return
	# Bullet holes are reused, oldest first.
	var mark: MeshInstance3D
	if _marks.size() < MARKS:
		mark = MeshInstance3D.new()
		mark.mesh = _mark_mesh
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.visibility_range_end = 45.0
		add_child(mark)
		_marks.append(mark)
	else:
		mark = _marks[_next_mark]
		_next_mark = (_next_mark + 1) % MARKS
	var normal: Vector3 = trace.normal
	mark.look_at_from_position(trace.to + normal * 0.006, trace.to - normal, Vector3.UP if absf(normal.y) < 0.98 else Vector3.RIGHT)


func _puff(at: Vector3, normal: Vector3, metal: bool) -> void:
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = 9 if metal else 12
	burst.lifetime = 0.28 if metal else 0.7
	burst.direction = normal
	burst.spread = 42.0
	burst.initial_velocity_min = 2.5 if metal else 0.5
	burst.initial_velocity_max = 6.5 if metal else 2.0
	burst.gravity = Vector3(0, -9.0 if metal else -0.8, 0)
	burst.mesh = _puff_mesh(metal)
	burst.scale_amount_min = 0.5
	burst.scale_amount_max = 1.2
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not metal:
		var fade := Gradient.new()
		fade.set_color(0, Color(0.62, 0.58, 0.52, 0.5))
		fade.set_color(1, Color(0.62, 0.58, 0.52, 0.0))
		burst.color_ramp = fade
	burst.finished.connect(burst.queue_free)
	add_child(burst)
	burst.global_position = at + normal * 0.02
	burst.emitting = true


func _puff_mesh(metal: bool) -> Mesh:
	if _puffs.has(metal):
		return _puffs[metal]
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * (0.03 if metal else 0.22)
	if metal:
		quad.material = _glow
	else:
		var dust := StandardMaterial3D.new()
		dust.albedo_texture = _soft_dot(true)
		dust.vertex_color_use_as_albedo = true
		dust.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dust.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		dust.billboard_keep_scale = true
		quad.material = dust
	_puffs[metal] = quad
	return quad


static func _soft_dot(wide: bool) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1, 1, 1, 0))
	if not wide:
		gradient.set_offset(0, 0.35)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture
