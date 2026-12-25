class_name MastBox
extends Node3D
## The switch box on the spine of a mast: a steel cabinet with its door hooked open, a knife switch with a red handle, a meter,
## and the little horn that lets a rigger hear what goes out. Its origin is on the deck, its front looks along -Z.

const HEIGHT := 0.98  # of the box's lower edge, over the deck
const GREY := Color(0.36, 0.41, 0.40)
const INSIDE := Color(0.70, 0.68, 0.60)
const BRASS := Color(0.62, 0.45, 0.17)
const RED := Color(0.55, 0.05, 0.035)
const BLACK := Color(0.03, 0.03, 0.032)
const OFF := 0.9  # radians the lever leans out from the wall
const ON := -0.15

var index := 0
var on := false

var _lever := MeshInstance3D.new()
var _needle := MeshInstance3D.new()
var _eye := MeshInstance3D.new()
var _time := 0.0

static var _meshes := {}


func _ready() -> void:
	var case := MeshInstance3D.new()
	case.mesh = _mesh(&"case", _case)
	case.position.y = HEIGHT
	add_child(case)
	_lever.mesh = _mesh(&"lever", _handle)
	_lever.position = Vector3(-0.09, HEIGHT + 0.16, -0.10)
	_lever.rotation.x = ON if on else -OFF - 1.6
	add_child(_lever)
	_needle.mesh = _mesh(&"needle", func(batch: MeshBatch) -> void: batch.box(Transform3D.IDENTITY, Vector3(-0.0025, 0, -0.002), Vector3(0.0025, 0.055, 0), _paint(BLACK)))
	_needle.position = Vector3(0.12, HEIGHT + 0.355, -0.113)
	_needle.rotation.z = _swing()
	add_child(_needle)
	var drop := SphereMesh.new()
	drop.radius = 0.016
	drop.height = 0.032
	drop.radial_segments = 10
	drop.rings = 5
	_eye.mesh = drop
	_eye.position = Vector3(0.12, HEIGHT + 0.20, -0.115)
	add_child(_eye)
	for child: MeshInstance3D in [case, _lever, _needle, _eye]:
		child.visibility_range_end = 90.0
	_glow()


func throw_switch() -> void:
	on = true
	var tween := create_tween()
	tween.tween_property(_lever, "rotation:x", ON, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_glow)
	tween.parallel().tween_property(_needle, "rotation:z", _swing(), 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var horn := Node3D.new()
	horn.position = Vector3(0.0, HEIGHT + 0.78, -0.25)
	add_child(horn)
	AudioDirector.play_programme(index, horn)


func _process(delta: float) -> void:
	_time += delta
	if on:  # the needle follows the programme, or looks as if it did
		_needle.rotation.z = _swing() + 0.10 * sin(_time * 7.3) * sin(_time * 2.1) + 0.05 * sin(_time * 13.0)


func _swing() -> float:
	return -0.45 if on else 0.85


func _glow() -> void:
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.9, 0.35, 0.08) if on else Color(0.10, 0.04, 0.02)
	look.emission_enabled = on
	look.emission = Color(1.0, 0.42, 0.1)
	look.emission_energy_multiplier = 2.5
	_eye.material_override = look


static func _paint(colour: Color) -> Color:
	return MeshBatch.tint(colour, 11)


static func _mesh(id: StringName, draw: Callable) -> ArrayMesh:
	if not _meshes.has(id):
		var batch := MeshBatch.new()
		draw.call(batch)
		var look := StandardMaterial3D.new()
		look.vertex_color_use_as_albedo = true
		look.roughness = 0.5
		look.metallic_specular = 0.5
		var mesh := ArrayMesh.new()
		batch.add_to(mesh, look)
		_meshes[id] = mesh
	return _meshes[id]


static func _case(b: MeshBatch) -> void:
	var here := Transform3D.IDENTITY
	# A shell open to the front, with a lip against the rain.
	b.box(here, Vector3(-0.25, 0, -0.02), Vector3(0.25, 0.62, 0.02), _paint(GREY))
	for wall: Array in [[Vector3(-0.25, 0, -0.17), Vector3(-0.235, 0.62, -0.02)], [Vector3(0.235, 0, -0.17), Vector3(0.25, 0.62, -0.02)], [Vector3(-0.25, 0, -0.17), Vector3(0.25, 0.015, -0.02)], [Vector3(-0.27, 0.62, -0.21), Vector3(0.27, 0.645, 0.02)]]:
		b.box(here, wall[0], wall[1], _paint(GREY))
	b.box(here, Vector3(-0.235, 0.015, -0.03), Vector3(0.235, 0.62, -0.02), _paint(INSIDE))
	b.box(here, Vector3(-0.21, 0.05, -0.075), Vector3(0.03, 0.57, -0.03), _paint(Color(0.10, 0.085, 0.075)))  # the slate the switch sits on
	for y: float in [0.16, 0.40]:
		for x: float in [-0.155, -0.025]:
			b.box(here, Vector3(x - 0.014, y - 0.03, -0.105), Vector3(x + 0.014, y + 0.03, -0.075), _paint(BRASS))
	b.column(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.12, 0.385, -0.03)), 0.075, 0.075, 0.0, 0.075, 20, _paint(BLACK), true)
	b.column(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.12, 0.385, -0.03)), 0.064, 0.064, 0.07, 0.078, 20, _paint(Color(0.88, 0.85, 0.74)), true)
	for i in 7:
		var a := lerpf(0.9, -0.9, i / 6.0)
		var way := Vector3(-sin(a), cos(a), 0)
		b.rod(Vector3(0.12, 0.355, -0.1095) + way * 0.058, Vector3(0.12, 0.355, -0.1095) + way * 0.07, 0.0022, _paint(RED if i > 4 else BLACK), 3)
	b.box(here, Vector3(0.05, 0.05, -0.05), Vector3(0.21, 0.13, -0.03), _paint(Color(0.80, 0.76, 0.62)))  # a card nobody can read any more
	for i in 4:
		b.box(here, Vector3(0.065, 0.065 + i * 0.015, -0.052), Vector3(0.19 - 0.02 * (i % 3), 0.069 + i * 0.015, -0.05), _paint(Color(0.35, 0.32, 0.27)))
	# The door, hooked back.
	var door := Transform3D(Basis(Vector3.UP, 1.75), Vector3(0.25, 0, -0.165))
	b.box(door, Vector3(-0.49, 0.01, -0.012), Vector3(0.0, 0.61, 0.0), _paint(GREY.darkened(0.12)))
	b.box(door, Vector3(-0.47, 0.03, -0.018), Vector3(-0.02, 0.05, -0.012), _paint(GREY.darkened(0.3)))
	b.box(door, Vector3(-0.47, 0.57, -0.018), Vector3(-0.02, 0.59, -0.012), _paint(GREY.darkened(0.3)))
	# Conduits below, and the horn above.
	for x: float in [-0.13, -0.05, 0.10]:
		b.rod(Vector3(x, 0.0, -0.08), Vector3(x, -0.55, -0.04), 0.014, _paint(BLACK), 6)
	b.rod(Vector3(0, 0.645, -0.05), Vector3(0, 0.76, -0.05), 0.02, _paint(GREY), 6)
	b.column(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.18), Vector3(0, 0.78, -0.03)), 0.035, 0.05, 0.0, 0.10, 14, _paint(GREY), false)
	b.column(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.18), Vector3(0, 0.78, -0.03)), 0.05, 0.135, 0.10, 0.24, 18, _paint(GREY), false)
	b.column(Transform3D(Basis(Vector3.RIGHT, PI * 0.5 + 0.18), Vector3(0, 0.82, -0.265)), 0.135, 0.05, 0.0, 0.13, 18, _paint(Color(0.12, 0.13, 0.13)), true)


## Two blades and a bar with a turned grip, hinged at the lower contacts.
static func _handle(b: MeshBatch) -> void:
	for x: float in [-0.065, 0.065]:
		b.box(Transform3D.IDENTITY, Vector3(x - 0.004, 0.0, -0.012), Vector3(x + 0.004, 0.25, 0.012), _paint(BRASS))
	b.box(Transform3D.IDENTITY, Vector3(-0.075, 0.235, -0.014), Vector3(0.075, 0.265, 0.014), _paint(BLACK))
	b.column(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.25, 0.0)), 0.012, 0.012, 0.0, 0.05, 8, _paint(BLACK), true)
	b.column(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.25, 0.0)), 0.021, 0.026, 0.05, 0.15, 12, _paint(RED), true)
