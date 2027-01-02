class_name PortLoad
extends StaticBody3D
## A container or a laden pallet that stands about in the port and can be carried by a Lifter. Its origin is the middle of its underside,
## and a container lies along z. While it is carried it is nothing but a picture: the vehicle has its shape.

const PALLET := Vector3(1.2, 0.15, 1.0)
const WOOD: Array[Color] = [Color(0.50, 0.38, 0.25), Color(0.44, 0.33, 0.22), Color(0.55, 0.43, 0.29)]
const SACK := Color(0.66, 0.60, 0.47)
const DRUMS: Array[Color] = [Color(0.14, 0.33, 0.40), Color(0.62, 0.22, 0.12), Color(0.14, 0.33, 0.40), Color(0.72, 0.48, 0.12)]
const CARTON := Color(0.56, 0.42, 0.27)
## What a pallet can bear, and how high it is with it.
const GOODS := {&"sacks": 1.02, &"drums": 1.06, &"cartons": 1.20}

static var _meshes: Dictionary[StringName, ArrayMesh] = {}

var kind: StringName  ## &"box" or &"pallet", as in CarSpec.lifts.
var size: Vector3
var carrier: Lifter


## `which` is a number of CraneKit.BOX_COLOURS for a box, or one of GOODS for a pallet.
static func create(what: StringName, which: Variant, material: Material) -> PortLoad:
	var made := PortLoad.new()
	made.kind = what
	made.size = Vector3(CraneKit.BOX.z, CraneKit.BOX.y, CraneKit.BOX.x) if what == &"box" else Vector3(PALLET.x, GOODS[which], PALLET.z)
	var key := StringName("%s_%s" % [what, which])
	if not _meshes.has(key):
		var mesh := ArrayMesh.new()
		(_container(which) if what == &"box" else _pallet(which)).add_to(mesh, material)
		_meshes[key] = mesh
	var shown := MeshInstance3D.new()
	shown.mesh = _meshes[key]
	made.add_child(shown)
	var shape := BoxShape3D.new()
	shape.size = made.size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = made.size.y * 0.5
	made.add_child(collider)
	made.set_meta(&"surface", &"metal" if what == &"box" else &"wood")
	return made


func _init() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group(&"port_loads")


## Another load on top of it, or null.
func under() -> PortLoad:
	for other: PortLoad in get_tree().get_nodes_in_group(&"port_loads"):
		if other != self and other.carrier == null:
			var at := to_local(other.global_position)
			if absf(at.y - size.y) < 0.3 and absf(at.x) < (size.x + other.size.x) * 0.4 and absf(at.z) < (size.z + other.size.z) * 0.4:
				return other
	return null


static func _container(colour: int) -> MeshBatch:
	var into := MeshBatch.new()
	into.merge(CraneKit.container(CraneKit.BOX_COLOURS[colour]), Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO))
	return into


static func _pallet(goods: StringName) -> MeshBatch:
	var into := MeshBatch.new()
	var half := PALLET * 0.5
	for x: float in [-half.x + 0.05, 0.0, half.x - 0.05]:  # the blocks leave room for the fork on either side of the middle one
		for z: float in [-half.z + 0.06, 0.0, half.z - 0.06]:
			CraneKit.box(into, Vector3(x - 0.05, 0.02, z - 0.06), Vector3(x + 0.05, 0.11, z + 0.06), CraneKit.paint(WOOD[1]))
		CraneKit.box(into, Vector3(x - 0.05, 0.0, -half.z), Vector3(x + 0.05, 0.02, half.z), CraneKit.paint(WOOD[2]))
	for i in 7:
		var z := lerpf(-half.z + 0.06, half.z - 0.06, i / 6.0)
		CraneKit.box(into, Vector3(-half.x, 0.11, z - 0.055), Vector3(half.x, 0.135, z + 0.055), CraneKit.paint(WOOD[i % 3]))
	var top: float = GOODS[goods]
	match goods:
		&"sacks":
			var high := (top - 0.14) / 6.0
			for row in 6:
				for i in 6:
					var long := row % 2 == 0
					var at := Vector3((i % 3 - 1) * 0.385, 0.14 + row * high, (i / 3 - 0.5) * 0.48) if long else Vector3((i / 3 - 0.5) * 0.58, 0.14 + row * high, (i % 3 - 1) * 0.32)
					var span := Vector3(0.37, high * 0.98, 0.46) if long else Vector3(0.56, high * 0.98, 0.305)
					_sack(into, at, span, SACK * (0.88 + 0.045 * ((row * 7 + i * 3) % 5)))
		&"drums":
			for i in 4:
				var at := Vector3((i % 2 - 0.5) * 0.585, 0.14, (i / 2 - 0.5) * 0.49)
				var skin := CraneKit.paint(DRUMS[i])
				var xf := Transform3D(Basis.IDENTITY, at)
				var tall := top - 0.14
				into.column(xf, 0.238, 0.238, 0.0, tall, 14, skin)
				for y: float in [0.0, tall * 0.33, tall * 0.66, tall - 0.03]:
					into.column(xf, 0.246, 0.246, y, y + 0.03, 14, skin)
				into.column(xf.translated_local(Vector3(0.12, 0, 0.05)), 0.03, 0.03, tall - 0.01, tall + 0.012, 6, CraneKit.paint(CraneKit.STEEL))
		&"cartons":
			for i in 12:
				var at := Vector3((i % 2 - 0.5) * 0.585, 0.14 + (i / 4) * 0.353, ((i / 2) % 2 - 0.5) * 0.485)
				var skin := CraneKit.paint(CARTON * (0.9 + 0.05 * (i * 5 % 4)))
				CraneKit.box(into, at - Vector3(0.288, 0, 0.238), at + Vector3(0.288, 0.348, 0.238), skin)
				CraneKit.box(into, at + Vector3(-0.289, 0.16, -0.240), at + Vector3(0.289, 0.20, 0.240), CraneKit.paint(CARTON * 1.3))
			for x: float in [-0.30, 0.30]:  # straps
				CraneKit.box(into, Vector3(x - 0.012, 0.13, -half.z + 0.012), Vector3(x + 0.012, top + 0.004, half.z - 0.012), CraneKit.paint(Color(0.12, 0.22, 0.30)))
	return into


## Fuller in the middle than at its seams.
static func _sack(into: MeshBatch, at: Vector3, span: Vector3, colour: Color) -> void:
	var skin := CraneKit.paint(colour)
	var half := span * 0.5
	CraneKit.box(into, at + Vector3(-half.x, span.y * 0.22, -half.z), at + Vector3(half.x, span.y * 0.78, half.z), skin)
	CraneKit.box(into, at + Vector3(-half.x * 0.88, 0, -half.z * 0.88), at + Vector3(half.x * 0.88, span.y, half.z * 0.88), skin)
