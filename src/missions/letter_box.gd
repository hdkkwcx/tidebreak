class_name LetterBox
extends Node3D
## One of the old boxes: eight-sided cast iron, painted over more than once, with a corner of paper in the slot until it is
## opened. Two of them stand on a float and ride with the sea.

const TEAL := Color(0.055, 0.20, 0.20)
const BUFF := Color(0.72, 0.58, 0.34)
const RUST := Color(0.30, 0.13, 0.06)
const IRON := Color(0.05, 0.055, 0.06)
const DECK := 0.33  # of the float, above the water

var number := 1
var afloat := false
var empty := false

var _body: AnimatableBody3D
var _door := MeshInstance3D.new()
var _paper := MeshInstance3D.new()
var _wink: MeshInstance3D
var _time := randf() * 10.0

static var _meshes := {}


func _ready() -> void:
	var up := DECK if afloat else 0.0
	_body = AnimatableBody3D.new()
	_body.sync_to_physics = false
	_body.collision_mask = 0
	_body.set_meta(&"underfoot", &"wood" if afloat else &"metal")
	_body.set_meta(&"struck", &"metal")
	add_child(_body)
	City._shape(_body, _tall_box(0.5, 1.42), Transform3D(Basis.IDENTITY, Vector3(0, up + 0.71, 0)))
	_show(&"case", _case, Vector3(0, up, 0))
	if afloat:
		var deck := BoxShape3D.new()
		deck.size = Vector3(2.6, 0.7, 2.6)
		City._shape(_body, deck, Transform3D(Basis.IDENTITY, Vector3(0, DECK - 0.35, 0)))
		_show(&"float", _float, Vector3.ZERO)
	_door.mesh = _mesh(&"door", _door_leaf)
	_door.position = Vector3(-0.15, up + 0.32, -0.247)
	_body.add_child(_door)
	_paper.mesh = _mesh(&"paper", _corner)
	_paper.position = Vector3(0.03, up + 1.055, -0.262)
	_paper.rotation.z = 0.2
	_body.add_child(_paper)
	var plate := Label3D.new()
	plate.text = str(number)
	plate.font = UiStyle.title()
	plate.font_size = 64
	plate.pixel_size = 0.0018
	plate.outline_size = 0
	plate.modulate = Color(0.93, 0.90, 0.80)
	plate.shaded = true
	plate.double_sided = false
	plate.position = Vector3(0, up + 1.225, -0.262)
	plate.rotation.y = PI
	_body.add_child(plate)
	if empty:
		_paper.hide()
		_door.rotation.y = 1.9
		return
	_wink = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.5
	quad.material = _glint()
	_wink.mesh = quad
	_wink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wink.position = Vector3(0, up + 1.06, -0.36)
	_wink.visibility_range_end = 70.0
	_body.add_child(_wink)


func open() -> void:
	empty = true
	if _wink:
		_wink.hide()
	_paper.hide()
	create_tween().tween_property(_door, "rotation:y", 1.9, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	if _wink and _wink.visible:
		_wink.scale = Vector3.ONE * maxf(pow(maxf(sin(_time * 1.7), 0.0), 14.0), 0.001)


func _physics_process(_delta: float) -> void:
	if afloat:
		var at := global_position
		var level := Sea.height(at.x, at.z)
		var slope := Vector3(Sea.height(at.x - 1.0, at.z) - Sea.height(at.x + 1.0, at.z), 2.0, Sea.height(at.x, at.z - 1.0) - Sea.height(at.x, at.z + 1.0)).normalized()
		_body.global_position = Vector3(at.x, level, at.z)
		_body.global_basis = Basis(Quaternion(Vector3.UP, Vector3.UP.lerp(slope, 0.6).normalized())) * global_basis


func _show(id: StringName, draw: Callable, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = _mesh(id, draw)
	node.position = at
	_body.add_child(node)


static func _tall_box(wide: float, tall: float) -> BoxShape3D:
	var shape := BoxShape3D.new()
	shape.size = Vector3(wide, tall, wide)
	return shape


static func _mesh(id: StringName, draw: Callable) -> ArrayMesh:
	if not _meshes.has(id):
		var batch := MeshBatch.new()
		draw.call(batch)
		var look := StandardMaterial3D.new()
		look.vertex_color_use_as_albedo = true
		look.roughness = 0.55
		look.metallic_specular = 0.45
		var mesh := ArrayMesh.new()
		batch.add_to(mesh, look)
		_meshes[id] = mesh
	return _meshes[id]


static func _paint(colour: Color) -> Color:
	return MeshBatch.tint(colour, 11)


## The front is the flat face toward -Z. An octagon of radius r has its flat r * cos(22.5) from the middle.
static func _case(batch: MeshBatch) -> void:
	var turned := Transform3D(Basis(Vector3.UP, PI / 8.0), Vector3.ZERO)
	batch.box(Transform3D.IDENTITY, Vector3(-0.31, -0.3, -0.31), Vector3(0.31, 0.06, 0.31), _paint(IRON))
	batch.column(turned, 0.315, 0.30, 0.06, 0.17, 8, _paint(IRON), true)
	batch.column(turned, 0.275, 0.262, 0.17, 0.25, 8, _paint(RUST), true)  # where the paint has gone
	batch.column(turned, 0.262, 0.262, 0.25, 1.30, 8, _paint(TEAL), true)
	batch.column(turned, 0.268, 0.268, 0.95, 0.98, 8, _paint(BUFF), true)
	batch.column(turned, 0.268, 0.268, 1.13, 1.16, 8, _paint(BUFF), true)
	batch.column(turned, 0.275, 0.335, 1.28, 1.33, 8, _paint(TEAL), true)
	batch.column(turned, 0.335, 0.325, 1.33, 1.38, 8, _paint(BUFF), true)
	batch.column(turned, 0.325, 0.05, 1.38, 1.52, 8, _paint(TEAL), true)
	batch.column(Transform3D.IDENTITY, 0.035, 0.045, 1.5, 1.57, 10, _paint(BUFF), true)
	batch.column(Transform3D.IDENTITY, 0.045, 0.0, 1.57, 1.62, 10, _paint(BUFF), true)
	# Slot with a brass lip over it.
	batch.box(Transform3D.IDENTITY, Vector3(-0.095, 1.035, -0.247), Vector3(0.095, 1.075, -0.2), _paint(Color(0.01, 0.01, 0.012)))
	batch.box(Transform3D.IDENTITY, Vector3(-0.105, 1.075, -0.275), Vector3(0.105, 1.092, -0.2), _paint(BUFF))
	# The dark inside, seen when the door stands open.
	batch.box(Transform3D.IDENTITY, Vector3(-0.092, 0.33, -0.2435), Vector3(0.092, 0.90, -0.2), _paint(Color(0.012, 0.012, 0.014)))


## Hinged at its left edge. A wave is cast into it.
static func _door_leaf(batch: MeshBatch) -> void:
	batch.box(Transform3D.IDENTITY, Vector3(0.05, 0.0, -0.016), Vector3(0.25, 0.60, 0.0), _paint(TEAL.lightened(0.05)))
	for edge: Array in [[Vector3(0.05, 0, -0.022), Vector3(0.25, 0.02, 0)], [Vector3(0.05, 0.58, -0.022), Vector3(0.25, 0.60, 0)], [Vector3(0.05, 0, -0.022), Vector3(0.068, 0.60, 0)], [Vector3(0.232, 0, -0.022), Vector3(0.25, 0.60, 0)]]:
		batch.box(Transform3D.IDENTITY, edge[0], edge[1], _paint(TEAL.darkened(0.25)))
	for row in 3:
		var last := Vector3.INF
		for i in 9:
			var x := 0.085 + i * 0.0163
			var spot := Vector3(x, 0.36 + row * 0.055 + sin(i * PI / 2.0) * 0.012, -0.02)
			if last.is_finite():
				batch.rod(last, spot, 0.0055, _paint(BUFF), 5)
			last = spot
	batch.box(Transform3D.IDENTITY, Vector3(0.205, 0.24, -0.026), Vector3(0.225, 0.29, 0.0), _paint(Color(0.45, 0.32, 0.12)))


static func _corner(batch: MeshBatch) -> void:
	var pale := _paint(Color(0.88, 0.84, 0.72))
	batch.box(Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3.ZERO), Vector3(-0.05, -0.035, -0.001), Vector3(0.05, 0.03, 0.001), pale)
	batch.box(Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3.ZERO), Vector3(0.012, -0.03, -0.0022), Vector3(0.042, 0.004, 0.0), _paint(Color(0.5, 0.12, 0.08)))


## Planks over four drums, with ring bolts and a stub of a staff.
static func _float(batch: MeshBatch) -> void:
	for x: float in [-0.95, 0.95]:
		for z: float in [-0.62, 0.62]:
			for way: float in [-1.0, 1.0]:  # in halves, as a column is only closed at its top
				var lying := Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * way), Vector3(x, -0.06, z))
				batch.column(lying, 0.32, 0.32, 0.0, 0.52, 16, _paint(Color(0.16, 0.27, 0.31)), true)
				batch.column(lying, 0.332, 0.332, 0.26, 0.30, 16, _paint(RUST), true)
	for x: float in [-1.15, 0.0, 1.08]:
		batch.box(Transform3D.IDENTITY, Vector3(x, 0.17, -1.3), Vector3(x + 0.09, DECK - 0.05, 1.3), _paint(Color(0.20, 0.14, 0.09)))
	for i in 13:
		var z := -1.3 + i * 0.2
		var tone := Color(0.36, 0.30, 0.23).darkened(0.12 * float((i * 7) % 4) / 3.0)
		batch.box(Transform3D.IDENTITY, Vector3(-1.3, DECK - 0.05, z), Vector3(1.3, DECK, z + 0.185), _paint(tone))
	batch.column(Transform3D(Basis.IDENTITY, Vector3(0.95, 0, 0.95)), 0.03, 0.025, DECK, 2.7, 8, _paint(Color(0.85, 0.83, 0.76)), true)
	batch.quad(Vector3(0.95, 2.65, 0.95), Vector3(0.95, 2.25, 0.95), Vector3(0.45, 2.36, 1.02), Vector3(0.45, 2.60, 1.02), _paint(BUFF))
	batch.quad(Vector3(0.45, 2.60, 1.02), Vector3(0.45, 2.36, 1.02), Vector3(0.95, 2.25, 0.95), Vector3(0.95, 2.65, 0.95), _paint(BUFF))


static func _glint() -> StandardMaterial3D:
	if not _meshes.has(&"glint"):
		var look := StandardMaterial3D.new()
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		look.billboard_keep_scale = true
		look.render_priority = 1  # the sea would cover it otherwise
		var ramp := Gradient.new()
		ramp.colors = PackedColorArray([Color(1.0, 0.93, 0.75, 1.0), Color(1.0, 0.85, 0.55, 0.28), Color(1, 0.8, 0.5, 0.0)])
		ramp.offsets = PackedFloat32Array([0.0, 0.18, 1.0])
		var disc := GradientTexture2D.new()
		disc.gradient = ramp
		disc.fill = GradientTexture2D.FILL_RADIAL
		disc.fill_from = Vector2(0.5, 0.5)
		disc.fill_to = Vector2(1.0, 0.5)
		look.albedo_texture = disc
		look.albedo_color = Color(1.6, 1.5, 1.2)
		_meshes[&"glint"] = look
	return _meshes[&"glint"]
