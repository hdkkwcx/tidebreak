class_name ShotEffects
extends Node3D
## What every shot looks and sounds like where it leaves and where it lands: flash, smoke, tracer, debris, mark, and the case on the ground.

const TRACER_SPEED := 320.0
const MARKS := 60
const CASES := 28
const CASE_LIFE := 14.0
const SMOKE_RANGE := 30.0
const NEAR_MISS := 2.4  # metres from the ear at which someone else's bullet is heard to pass
const BURSTS := 9  # of each kind at once

## Flash size and light, by weapon.
const FLASH := {&"pistol": 0.30, &"smg": 0.27, &"rifle": 0.44, &"shotgun": 0.62}
const HITS := {&"stone": &"bullet_stone", &"metal": &"bullet_metal", &"wood": &"bullet_wood", &"dirt": &"bullet_dirt", &"water": &"bullet_water", &"body": &"bullet_body", &"glass": &"glass_hit_real"}
## How a surface breaks. dust: colour. bits: colour, how many, size, speed. mark: size, 0 for none.
const BREAKS := {
	&"stone": {"dust": Color(0.62, 0.59, 0.54, 0.55), "bits": Color(0.34, 0.32, 0.30), "count": 9, "size": 0.022, "speed": 3.4, "mark": 0.105},
	&"metal": {"dust": Color(0.45, 0.45, 0.46, 0.22), "bits": Color(1, 1, 1), "count": 12, "size": 0.016, "speed": 7.0, "mark": 0.060},
	&"wood": {"dust": Color(0.52, 0.40, 0.27, 0.40), "bits": Color(0.30, 0.20, 0.11), "count": 14, "size": 0.014, "speed": 3.0, "mark": 0.075},
	&"dirt": {"dust": Color(0.24, 0.19, 0.14, 0.60), "bits": Color(0.13, 0.10, 0.07), "count": 13, "size": 0.034, "speed": 3.6, "mark": 0.0},
	&"water": {"dust": Color(0.92, 0.96, 0.97, 0.50), "bits": Color(0.85, 0.92, 0.95), "count": 16, "size": 0.026, "speed": 4.4, "mark": 0.0},
	&"body": {"dust": Color(0.20, 0.03, 0.03, 0.42), "bits": Color(0.16, 0.02, 0.02), "count": 5, "size": 0.014, "speed": 1.8, "mark": 0.0},
	&"glass": {"dust": Color(0.80, 0.86, 0.88, 0.25), "bits": Color(0.78, 0.90, 0.92), "count": 14, "size": 0.018, "speed": 3.8, "mark": 0.080},
}

## Set by the city: what is underfoot at a position.
var surface_at := func(_at: Vector3) -> StringName: return &"tarmac"

var _tracers: Array[Dictionary] = []  # node, way, left
var _flashes: Array[Dictionary] = []  # node, left, frames
var _marks: Array[MeshInstance3D] = []
var _next_mark := 0
var _mark_meshes: Dictionary[StringName, QuadMesh] = {}
var _cases: Array[Dictionary] = []  # node, velocity, spin, floor, age, down
var _case_meshes: Dictionary[StringName, Mesh] = {}
var _bursts := {}  # kind -> [particles], used in turn
var _turns := {}
var _streak_mesh := BoxMesh.new()
var _star := QuadMesh.new()
var _tongue := ArrayMesh.new()


func _ready() -> void:
	var streak := _glowing(Color(1.0, 0.78, 0.45, 0.55), null)
	_streak_mesh.size = Vector3(0.014, 0.014, 2.4)
	_streak_mesh.material = streak
	_star.size = Vector2.ONE
	_star.material = _glowing(Color(4.0, 2.4, 1.1), _star_picture())
	_make_tongue()
	Events.shot_fired.connect(_on_shot)
	Events.case_thrown.connect(_on_case)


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
		_flashes[i].frames -= 1
		if _flashes[i].left <= 0.0 and _flashes[i].frames < 0:  # a slow frame must not swallow it
			_flashes[i].node.queue_free()
			_flashes.remove_at(i)
	_move_cases(delta)


func _on_shot(muzzle: Vector3, traces: Array[Dictionary], weapon: StringName) -> void:
	if traces.is_empty():
		return
	var way: Vector3 = (traces[0].to - muzzle).normalized()
	_flash(muzzle, way, FLASH.get(weapon, 0.3))
	for i in traces.size():
		var trace := traces[i]
		_dip(trace)
		var path: Vector3 = trace.to - muzzle
		if path.length() > 5.0:
			_trace(muzzle, path)
		if trace.hit and (trace.get("wet", false) or is_instance_valid(trace.collider)):
			_strike(trace, i < 3)
	_pass_by(muzzle, traces)


## A bullet that goes into the sea ends there as far as anyone can see.
func _dip(trace: Dictionary) -> void:
	if trace.from.y <= 0.0 or trace.to.y >= 0.0 or Sea.map == null:
		return
	var at: Vector3 = trace.from.lerp(trace.to, trace.from.y / (trace.from.y - trace.to.y))
	if Sea.depth(at.x, at.z) > 0.3:
		trace.merge({"to": at + Vector3.UP * Sea.height(at.x, at.z), "hit": true, "normal": Vector3.UP, "wet": true}, true)


## Someone else's bullet going past her head.
func _pass_by(muzzle: Vector3, traces: Array[Dictionary]) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or muzzle.distance_to(camera.global_position) < 5.0:
		return
	var near := Geometry3D.get_closest_point_to_segment(camera.global_position, muzzle, traces[0].to)
	if near.distance_to(camera.global_position) < NEAR_MISS:
		AudioDirector.play_at(&"bullet_pass", near)


# ---- where it leaves -------------------------------------------------------------------------------------------------

func _flash(at: Vector3, way := Vector3.FORWARD, size := 0.3) -> void:
	var holder := Node3D.new()
	add_child(holder)
	var up := Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT
	holder.look_at_from_position(at, at + way, up)
	holder.rotate_object_local(Vector3.BACK, randf() * TAU)
	var tongue := MeshInstance3D.new()
	tongue.mesh = _tongue
	tongue.scale = Vector3(size * 0.42, size * 0.42, size * randf_range(0.65, 1.0))
	var star := MeshInstance3D.new()
	star.mesh = _star
	star.scale = Vector3.ONE * size * randf_range(0.65, 0.95)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.72, 0.4)
	light.light_energy = 9.0 * size
	light.omni_range = 5.0 + 7.0 * size
	for part: Node3D in [tongue, star]:
		(part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(part)
	holder.add_child(light)
	var camera := get_viewport().get_camera_3d()
	if camera:
		if camera.global_position.distance_to(at) > 0.1:
			star.look_at(camera.global_position, camera.global_basis.y, true)
			star.rotate_object_local(Vector3.BACK, randf() * TAU)
		if camera.global_position.distance_to(at) < SMOKE_RANGE:
			_burst(&"smoke", at + way * 0.06, way)
	_flashes.append({"node": holder, "left": 0.045, "frames": 2})


func _trace(from: Vector3, path: Vector3) -> void:
	var streak := MeshInstance3D.new()
	streak.mesh = _streak_mesh
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(streak)
	var way := path.normalized()
	streak.look_at_from_position(from + way * 1.4, from + way * 3.0, Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT)
	_tracers.append({"node": streak, "way": way, "left": path.length() - 2.6})


# ---- where it lands --------------------------------------------------------------------------------------------------

## What a trace hit: stone, metal, wood, dirt, glass, water or body.
func surface_of(trace: Dictionary) -> StringName:
	if trace.get("wet", false):
		return &"water"
	var struck: Object = trace.collider
	if struck is CharacterBody3D or trace.get("person", false) and struck is Bike:
		return &"body"
	if struck is RigidBody3D:
		return struck.get_meta(&"struck", &"metal")
	var made: Variant = struck.get_meta(&"struck") if struck.has_meta(&"struck") else null
	if made is Dictionary:
		made = made.get(trace.get("shape", -1))
	if made != null:
		return made
	if (trace.normal as Vector3).y > 0.6:
		match surface_at.call(trace.to):
			&"sand", &"grass":
				return &"dirt"
			&"wood":
				return &"wood"
			&"metal":
				return &"metal"
			&"water":
				return &"water"
	return &"stone"


func _strike(trace: Dictionary, loud := true) -> void:
	var kind := surface_of(trace)
	var normal: Vector3 = trace.normal
	_burst(StringName("dust_" + kind), trace.to + normal * 0.02, normal)
	_burst(StringName("bits_" + kind), trace.to + normal * 0.02, normal)
	if loud:
		AudioDirector.play_at(HITS[kind], trace.to)
		var way: Vector3 = (trace.to - trace.from).normalized()
		if kind in [&"stone", &"metal"] and absf(way.dot(normal)) < 0.5 and randf() < 0.45:  # skipped off at a slant
			AudioDirector.play_at(&"ricochet", trace.to)
	if BREAKS[kind].mark > 0.0 and trace.collider is StaticBody3D:
		_mark(trace.to, normal, kind)


## Bullet holes are reused, oldest first.
func _mark(at: Vector3, normal: Vector3, kind: StringName) -> void:
	var mark: MeshInstance3D
	if _marks.size() < MARKS:
		mark = MeshInstance3D.new()
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.visibility_range_end = 45.0
		add_child(mark)
		_marks.append(mark)
	else:
		mark = _marks[_next_mark]
		_next_mark = (_next_mark + 1) % MARKS
	mark.mesh = _mark_mesh(kind)
	mark.look_at_from_position(at + normal * 0.006, at - normal, Vector3.UP if absf(normal.y) < 0.98 else Vector3.RIGHT)
	mark.rotate_object_local(Vector3.BACK, randf() * TAU)


func _mark_mesh(kind: StringName) -> QuadMesh:
	if not _mark_meshes.has(kind):
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * float(BREAKS[kind].mark)
		var hole := StandardMaterial3D.new()
		hole.albedo_texture = _hole_picture(kind)
		hole.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hole.roughness = 0.9 if kind != &"metal" else 0.4
		hole.metallic = 0.0 if kind != &"metal" else 0.7
		quad.material = hole
		_mark_meshes[kind] = quad
	return _mark_meshes[kind]


## Sets off a puff of particles, taking the kind's nodes in turn.
func _burst(kind: StringName, at: Vector3, way: Vector3) -> void:
	var made: Array = _bursts.get_or_add(kind, [])
	var turn: int = _turns.get(kind, 0)
	_turns[kind] = (turn + 1) % BURSTS
	if turn >= made.size():
		made.append(_make_burst(kind))
		add_child(made[-1])
	var burst: CPUParticles3D = made[turn]
	burst.global_position = at
	burst.direction = way if not kind.ends_with("water") else Vector3.UP
	burst.restart()


func _make_burst(kind: StringName) -> CPUParticles3D:
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.emitting = false
	burst.explosiveness = 1.0
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst.local_coords = false
	burst.angle_min = -180.0
	burst.angle_max = 180.0
	var quad := QuadMesh.new()
	if kind == &"smoke":
		burst.amount = 5
		burst.lifetime = 0.9
		burst.explosiveness = 0.8
		burst.spread = 14.0
		burst.initial_velocity_min = 0.4
		burst.initial_velocity_max = 1.9
		burst.damping_min = 1.6
		burst.damping_max = 2.4
		burst.gravity = Vector3(0, 0.5, 0)
		_swell(burst, 0.5, 2.4)
		burst.color_ramp = _fade(Color(0.74, 0.74, 0.76, 0.20))
		quad.size = Vector2.ONE * 0.16
		quad.material = _cloud()
		burst.mesh = quad
		return burst
	var what := StringName(kind.get_slice("_", 1))
	var breaks: Dictionary = BREAKS[what]
	if kind.begins_with("dust"):
		burst.amount = 7
		burst.lifetime = 0.85 if what != &"body" else 0.4
		burst.spread = 38.0 if what != &"water" else 12.0
		burst.initial_velocity_min = 0.4
		burst.initial_velocity_max = 2.2 if what != &"water" else 3.4
		burst.damping_min = 1.2
		burst.damping_max = 2.6
		burst.gravity = Vector3(0, -0.6 if what != &"water" else -6.0, 0)
		_swell(burst, 0.45, 1.8)
		burst.color_ramp = _fade(breaks.dust)
		quad.size = Vector2.ONE * (0.24 if what != &"body" else 0.13)
		quad.material = _cloud()
		burst.mesh = quad
		return burst
	burst.amount = breaks.count
	burst.lifetime = 0.55 if what != &"metal" else 0.32
	burst.spread = 48.0 if what != &"water" else 20.0
	burst.initial_velocity_min = breaks.speed * 0.35
	burst.initial_velocity_max = breaks.speed
	burst.gravity = Vector3(0, -9.8, 0)
	burst.scale_amount_min = 0.5
	burst.scale_amount_max = 1.4
	if what == &"metal":  # sparks, drawn out along their way
		burst.particle_flag_align_y = true
		quad.size = Vector2(0.007, 0.10)
		quad.material = _glowing(Color(5.0, 3.0, 1.2), _soft_dot())
		(quad.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		(quad.material as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
		burst.mesh = quad
		return burst
	var bit := BoxMesh.new()
	bit.size = Vector3(1.0, 0.55, 0.8 if what != &"wood" else 4.0) * float(breaks.size)
	var plain := StandardMaterial3D.new()
	plain.albedo_color = breaks.bits
	plain.roughness = 0.9 if what != &"water" else 0.1
	bit.material = plain
	burst.mesh = bit
	burst.angular_velocity_min = -500.0
	burst.angular_velocity_max = 500.0
	return burst


# ---- cases and magazines ---------------------------------------------------------------------------------------------

func _on_case(kind: StringName, from: Transform3D, velocity: Vector3) -> void:
	var case: Dictionary
	if _cases.size() >= CASES:
		case = _cases.pop_front()
	else:
		case = {"node": MeshInstance3D.new()}
		add_child(case.node)
	var node: MeshInstance3D = case.node
	node.mesh = _case_mesh(kind)
	node.visibility_range_end = 30.0
	node.global_transform = from
	node.visible = true
	# One look at the floor is enough: it lands within a couple of metres.
	var under := from.origin + Vector3(velocity.x, 0.0, velocity.z) * 0.45
	var ground := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(under + Vector3.UP * 0.1, under + Vector3.DOWN * 4.0, 1))
	case.merge({"velocity": velocity, "spin": Vector3(randf_range(-14, 14), randf_range(-9, 9), randf_range(-14, 14)), "floor": ground.position.y if not ground.is_empty() else -INF,
		"age": 0.0, "down": false, "heavy": String(kind).begins_with("magazine")}, true)
	_cases.append(case)


func _move_cases(delta: float) -> void:
	for i in range(_cases.size() - 1, -1, -1):
		var case := _cases[i]
		var node: MeshInstance3D = case.node
		case.age += delta
		if case.age > CASE_LIFE:
			node.queue_free()
			_cases.remove_at(i)
			continue
		if case.spin == Vector3.ZERO:
			continue
		case.velocity += Vector3.DOWN * 9.8 * delta
		node.global_position += case.velocity * delta
		var spin: Vector3 = case.spin
		node.global_basis = (Basis(spin.normalized(), spin.length() * delta) * node.global_basis).orthonormalized()
		if node.global_position.y > case.floor + 0.012:
			continue
		node.global_position.y = case.floor + 0.012
		if not case.down:
			case.down = true
			AudioDirector.play_at(&"shell_drop" if not case.heavy else &"impact_prop_real", node.global_position, 0.0 if not case.heavy else -14.0)
		if absf(case.velocity.y) < 0.5:  # lies down flat
			case.spin = Vector3.ZERO
			node.global_basis = Basis(Vector3.UP, randf() * TAU) * (Basis(Vector3.BACK, PI * 0.5) if case.heavy else Basis.IDENTITY)
			continue
		case.velocity = Vector3(case.velocity.x * 0.55, absf(case.velocity.y) * 0.34, case.velocity.z * 0.55)
		case.spin = spin * 0.6


func _case_mesh(kind: StringName) -> Mesh:
	if not _case_meshes.has(kind):
		var made: Mesh
		if kind == &"shell":
			made = WeaponModel.part_of(&"shotgun", "Magazine")
		elif String(kind).begins_with("magazine_"):
			made = WeaponModel.part_of(StringName(kind.trim_prefix("magazine_")), "Magazine")
		else:
			var long := 0.019 if kind == &"case" else 0.040
			made = _tube(0.0049 if kind == &"case" else 0.0056, long)
		if kind != &"case" and kind != &"long_case":
			for i in made.get_surface_count():
				made.surface_set_material(i, WeaponModel.look())
		_case_meshes[kind] = made
	return _case_meshes[kind]


## A brass case lying along Z.
static func _tube(radius: float, long: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	var shape := CylinderMesh.new()
	shape.top_radius = radius * 0.92
	shape.bottom_radius = radius
	shape.height = long
	shape.radial_segments = 10
	shape.rings = 0
	tool.append_from(shape, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.78, 0.58, 0.26)
	brass.metallic = 1.0
	brass.roughness = 0.3
	var made := ArrayMesh.new()
	made = tool.commit()
	made.surface_set_material(0, brass)
	return made


# ---- looks -----------------------------------------------------------------------------------------------------------

static func _glowing(colour: Color, picture: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = colour
	material.albedo_texture = picture
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.render_priority = 1  # after the sea, which would paint over it
	return material


static func _cloud() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = VehicleFx.puff()
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	material.roughness = 1.0
	material.render_priority = 1
	return material


static func _fade(colour: Color) -> Gradient:
	var fade := Gradient.new()
	fade.set_color(0, colour)
	fade.set_color(1, Color(colour, 0.0))
	return fade


static func _swell(burst: CPUParticles3D, from: float, to: float) -> void:
	var curve := Curve.new()
	curve.max_value = to
	curve.add_point(Vector2(0, from))
	curve.add_point(Vector2(1, to))
	burst.scale_amount_curve = curve


## Two crossed sheets of flame, one metre long, pointing down -Z.
func _make_tongue() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for across: Vector3 in [Vector3.RIGHT, Vector3.UP]:
		var corners := [across * -0.5, across * 0.5, across * 0.5 + Vector3.FORWARD, across * -0.5 + Vector3.FORWARD]
		var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			tool.set_uv(uvs[k])
			tool.add_vertex(corners[k])
	tool.set_material(_glowing(Color(4.2, 2.4, 1.0), _flame_picture()))
	_tongue = tool.commit()


## A hot core with uneven spikes.
static func _star_picture() -> ImageTexture:
	var picture := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var p := Vector2(x - 47.5, y - 47.5) / 48.0
			var angle := p.angle()
			var reach := 0.30 + 0.34 * pow(absf(cos(angle * 2.5 + 0.4)), 5.0) + 0.20 * pow(absf(sin(angle * 3.5)), 7.0)
			var body := clampf(1.0 - p.length() / reach, 0.0, 1.0)
			var halo := maxf(pow(clampf(1.0 - p.length(), 0.0, 1.0), 3.0) * 0.22 - 0.012, 0.0)
			var heat := clampf(body * 1.7 + halo, 0.0, 1.0)
			picture.set_pixel(x, y, Color(1.0, lerpf(0.75, 1.0, body), lerpf(0.55, 1.0, body), heat))
	return ImageTexture.create_from_image(picture)


## A tapering tongue with a ragged edge, its root at the bottom.
static func _flame_picture() -> ImageTexture:
	var picture := Image.create(48, 96, false, Image.FORMAT_RGBA8)
	for y in 96:
		var along := 1.0 - y / 95.0
		var width := 0.46 * sqrt(clampf(along / 0.12, 0.0, 1.0)) * pow(1.0 - along, 0.8) * (1.0 + 0.22 * sin(along * 31.0))
		for x in 48:
			var off := absf(x - 23.5) / 48.0
			var heat := clampf(1.0 - off / maxf(width, 0.01), 0.0, 1.0)
			picture.set_pixel(x, y, Color(1.0, lerpf(0.7, 1.0, heat), lerpf(0.4, 0.95, heat * heat), heat * (1.0 - along * 0.55)))
	return ImageTexture.create_from_image(picture)


## A dark hole in what the surface looks like once broken.
static func _hole_picture(kind: StringName) -> ImageTexture:
	var rim: Color = {&"stone": Color(0.66, 0.63, 0.58), &"metal": Color(0.62, 0.62, 0.62), &"wood": Color(0.66, 0.50, 0.32), &"glass": Color(0.86, 0.93, 0.95)}[kind]
	var hole := {&"stone": 0.24, &"metal": 0.42, &"wood": 0.34, &"glass": 0.20}[kind] as float
	var noise := FastNoiseLite.new()
	noise.frequency = 0.05
	var picture := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var p := Vector2(x - 31.5, y - 31.5) / 32.0
			var ragged := noise.get_noise_2d(cos(p.angle()) * 40.0, sin(p.angle()) * 40.0) * 0.5
			var r := p.length()
			var edge := 0.74 + ragged * (1.0 if kind == &"stone" else 0.4)
			var grain := 0.85 + 0.35 * noise.get_noise_2d(x * 6.0, y * 6.0)
			var dark := smoothstep(hole + 0.10, hole - 0.06, r)
			picture.set_pixel(x, y, Color(Color(rim * grain, 1.0).lerp(Color(0.02, 0.02, 0.02), dark), smoothstep(edge, edge - 0.16, r) * (0.95 if kind != &"stone" else lerpf(0.55, 0.95, dark))))
	picture.generate_mipmaps()
	return ImageTexture.create_from_image(picture)


static func _soft_dot() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 32
	texture.height = 32
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


## Draws one of everything, so that no first shot waits for a shader. For WarmUp.
func rehearsal(at: Vector3) -> Array[Callable]:
	var out: Array[Callable] = [_flash.bind(at), _trace.bind(at, Vector3(0, 0, -6)), _burst.bind(&"smoke", at, Vector3.UP)]
	for kind: StringName in BREAKS:
		out.append(_burst.bind(StringName("dust_" + kind), at, Vector3.UP))
		out.append(_burst.bind(StringName("bits_" + kind), at, Vector3.UP))
		if BREAKS[kind].mark > 0.0:
			out.append(_mark.bind(at, Vector3.UP, kind))
	for kind: StringName in [&"case", &"long_case", &"shell", &"magazine_pistol"]:
		out.append(func() -> void:
			var shown := MeshInstance3D.new()
			shown.mesh = _case_mesh(kind)
			get_tree().create_timer(0.7).timeout.connect(shown.queue_free)
			add_child(shown)
			shown.global_position = at)
	return out
