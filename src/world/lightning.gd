class_name Lightning
extends Node3D
## Strikes over the sea and hills: a flicker of light, sometimes a visible bolt, then thunder as late as its distance asks.

signal struck(at: Vector3, distance: float)

const SOUND_SPEED := 343.0
const CLOUD_BASE := 620.0
const SHORTEST := 5.0
const LONGEST := 17.0
## Brightness through one strike: seconds from the start, then level.
const FLICKER := [[0.0, 1.0], [0.05, 0.25], [0.09, 0.9], [0.16, 0.12], [0.24, 0.55], [0.5, 0.0]]

## Strikes come while this is on.
var active := false
var flash := 0.0
## From the viewer to the last strike.
var direction := Vector3(0, 0.3, -1).normalized()

var _light := DirectionalLight3D.new()
var _bolt := MeshInstance3D.new()
var _wait := 4.0
var _age := 10.0
var _power := 1.0
var _thunder: Array[Dictionary] = []
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_random.randomize()
	_light.light_color = Color(0.78, 0.85, 1.0)
	_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_light.light_volumetric_fog_energy = 0.0
	_light.light_specular = 0.3
	_light.visible = false
	add_child(_light)
	var glare := StandardMaterial3D.new()
	glare.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glare.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glare.vertex_color_use_as_albedo = true
	glare.cull_mode = BaseMaterial3D.CULL_DISABLED
	glare.disable_fog = true
	_bolt.material_override = glare
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bolt)


func _process(delta: float) -> void:
	for i in range(_thunder.size() - 1, -1, -1):
		_thunder[i].wait -= delta
		if _thunder[i].wait <= 0.0:
			AudioDirector.play_at(&"thunder", _thunder[i].at, _thunder[i].volume, _random.randf_range(0.9, 1.05))
			_thunder.remove_at(i)
	if active:
		_wait -= delta
		if _wait <= 0.0:
			_wait = _random.randf_range(SHORTEST, LONGEST)
			strike(_random.randf_range(450.0, 2600.0), _random.randf() * TAU)
	_age += delta
	flash = level(_age) * _power
	_light.visible = flash > 0.01
	_light.light_energy = flash * 1.6
	_bolt.visible = flash > 0.03 and _bolt.mesh != null
	(_bolt.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1) * flash * 9.0  # vertex colours stop at 1


## Brightness from 0 to 1 at a time since the strike.
static func level(age: float) -> float:
	for i in FLICKER.size() - 1:
		if age < FLICKER[i + 1][0]:
			return lerpf(FLICKER[i][1], FLICKER[i + 1][1], inverse_lerp(FLICKER[i][0], FLICKER[i + 1][0], age))
	return 0.0


## A strike `distance` metres from the viewer, in a direction measured from north.
func strike(distance: float, bearing: float) -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var eye := camera.global_position if camera else Vector3.ZERO
	var way := Vector3.FORWARD.rotated(Vector3.UP, bearing)
	var foot := Vector3(eye.x, 0.0, eye.z) + way * distance
	direction = (way + Vector3.UP * 0.35).normalized()
	_light.basis = Basis.looking_at(-direction, Vector3.UP)
	_power = clampf(900.0 / distance, 0.35, 1.0)
	_age = 0.0
	# Most strikes stay inside the cloud.
	_bolt.mesh = _draw_bolt(foot, way) if distance > 600.0 and _random.randf() < 0.45 else null
	_thunder.append({wait = distance / SOUND_SPEED, at = eye + way * minf(distance, 1700.0) + Vector3.UP * 200.0,
			volume = clampf(4.0 - distance / 220.0, -8.0, 4.0)})
	struck.emit(foot, distance)


func _draw_bolt(foot: Vector3, way: Vector3) -> ImmediateMesh:
	var mesh := ImmediateMesh.new()
	var side := way.cross(Vector3.UP).normalized()
	var top := foot + Vector3.UP * CLOUD_BASE + side * _random.randf_range(-180.0, 180.0)
	var width := foot.distance_to(top) * 0.004
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var path := _crooked(top, foot, side, 6)
	_ribbon(mesh, path, side, width, 1.0)
	for i in 5:
		var from := path[_random.randi_range(6, path.size() - 20)]
		var end := from + side * _random.randf_range(90.0, 230.0) * (1.0 if i % 2 else -1.0) + Vector3.DOWN * _random.randf_range(60.0, 220.0)
		_ribbon(mesh, _crooked(from, end, side, 4), side, width * 0.45, 0.45)
	mesh.surface_end()
	return mesh


## Splits a line in halves again and again, pushing each middle point sideways.
func _crooked(from: Vector3, to: Vector3, side: Vector3, depth: int) -> PackedVector3Array:
	var path := PackedVector3Array([from, to])
	var push := from.distance_to(to) * 0.13
	for level_down in depth:
		var next := PackedVector3Array()
		for i in path.size() - 1:
			next.append(path[i])
			next.append((path[i] + path[i + 1]) * 0.5 + side * _random.randf_range(-push, push) + Vector3.UP * _random.randf_range(-push, push) * 0.4)
		next.append(path[-1])
		path = next
		push *= 0.55
	return path


func _ribbon(mesh: ImmediateMesh, path: PackedVector3Array, side: Vector3, width: float, glow: float) -> void:
	for i in path.size() - 1:
		var taper := 1.0 - 0.7 * i / path.size()
		var across := (path[i + 1] - path[i]).normalized().cross(side.cross(Vector3.UP)).normalized() * width * taper
		var corners := [path[i] - across, path[i] + across, path[i + 1] + across, path[i] - across, path[i + 1] + across, path[i + 1] - across]
		for corner: Vector3 in corners:
			mesh.surface_set_color(Color(0.75, 0.84, 1.0) * glow * taper)
			mesh.surface_add_vertex(corner)
