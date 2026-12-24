class_name Ships
extends Node3D
## Coasters that pass under the great bridge, one each way. They are solid, so boats keep clear, and they whistle before the bridge.

const LANES: Array[float] = [1490.0, 1715.0]  # x of each course
const REACH := 1500.0  # metres north and south of the bridge
const PACE := 5.2
const LENGTH := 64.0

var materials: CityMaterials

var _ships: Array[AnimatableBody3D] = []
var _gone: Array[float] = [0.35, 0.72]  # share of the course sailed
var _whistled: Array[bool] = [false, false]


func _init(with: CityMaterials) -> void:
	materials = with


func _ready() -> void:
	for i in LANES.size():
		var ship := AnimatableBody3D.new()
		ship.sync_to_physics = false
		ship.collision_mask = 0
		ship.set_meta(&"underfoot", &"metal")
		add_child(ship)
		_build(ship, [Color(0.36, 0.13, 0.10), Color(0.10, 0.20, 0.27)][i], i)
		_ships.append(ship)
	_physics_process(0.0)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	for i in _ships.size():
		var way := 1.0 if i == 0 else -1.0  # the first sails south
		_gone[i] += delta * PACE / (REACH * 2.0)
		var turned := _gone[i] >= 1.0
		if turned:
			_gone[i] -= 1.0
			_whistled[i] = false
		var z := Crossing.WEST.z + way * lerpf(-REACH, REACH, _gone[i])
		var roll := sin(Sea.clock * 0.55 + i) * 0.012
		_ships[i].global_transform = Transform3D(Basis(Vector3.UP, 0.0 if way < 0.0 else PI) * Basis(Vector3.BACK, roll), Vector3(LANES[i], sin(Sea.clock * 0.4 + i * 2.0) * 0.12, z))
		if turned:
			_ships[i].reset_physics_interpolation()
		if not _whistled[i] and _gone[i] > 0.42:
			_whistled[i] = true
			AudioDirector.play_at(&"ferry_horn", _ships[i].global_position + Vector3.UP * 12.0)


## Hull, hatches, derricks and a white house aft. The bow points to -Z.
func _build(ship: AnimatableBody3D, colour: Color, number: int) -> void:
	var solid := MeshBatch.new()
	var glow := MeshBatch.new()
	var hull := MeshBatch.tint(colour, 11)
	var red := MeshBatch.tint(Color(0.34, 0.12, 0.09), 9)
	var white := MeshBatch.tint(Color(0.86, 0.85, 0.80), 11)
	var deck := MeshBatch.tint(Color(0.36, 0.27, 0.22), 9)
	var dark := MeshBatch.tint(Color(0.12, 0.14, 0.15), 11)
	var ochre := MeshBatch.tint(Color(0.70, 0.52, 0.24), 11)
	var u := Vector2(3, 1)
	# [z, half width at the waterline, half width at the deck, deck height]
	var frames := [[-32.0, 0.2, 0.9, 6.4], [-28.5, 2.0, 3.6, 5.9], [-22.0, 4.4, 5.3, 5.2], [-12.0, 5.4, 5.6, 4.6], [14.0, 5.4, 5.6, 4.6], [25.0, 4.8, 5.4, 4.9], [31.0, 2.8, 4.6, 5.2], [32.0, 2.0, 4.0, 5.2]]
	for i in frames.size() - 1:
		var a: Array = frames[i]
		var b: Array = frames[i + 1]
		for side: float in [-1.0, 1.0]:
			for band: Array in [[-3.0, 0.7, red, 0.86, 1.0], [0.7, 1.0, hull, 1.0, 1.0]]:
				var a0 := Vector3(side * a[1] * (0.7 if band[0] < 0.0 else 1.0), band[0] if band[0] < 0.0 else 0.7, a[0])
				var b0 := Vector3(side * b[1] * (0.7 if band[0] < 0.0 else 1.0), band[0] if band[0] < 0.0 else 0.7, b[0])
				var a1 := Vector3(side * a[1], 0.7, a[0]) if band[0] < 0.0 else Vector3(side * a[2], a[3] + 1.0, a[0])
				var b1 := Vector3(side * b[1], 0.7, b[0]) if band[0] < 0.0 else Vector3(side * b[2], b[3] + 1.0, b[0])
				if side > 0.0:
					solid.quad(b0, a0, a1, b1, band[2], u, u, u, u)
					solid.quad(a0, b0, b1, a1, band[2], u, u, u, u)
				else:
					solid.quad(a0, b0, b1, a1, band[2], u, u, u, u)
					solid.quad(b0, a0, a1, b1, band[2], u, u, u, u)
		solid.quad(Vector3(-b[2], b[3], b[0]), Vector3(b[2], b[3], b[0]), Vector3(a[2], a[3], a[0]), Vector3(-a[2], a[3], a[0]), deck, u, u, u, u)
	solid.quad(Vector3(-2, -3, 32), Vector3(2, -3, 32), Vector3(4, 6.2, 32), Vector3(-4, 6.2, 32), hull, u, u, u, u)
	var one := Transform3D.IDENTITY
	for z: float in [-15.0, 0.0]:
		solid.box(one, Vector3(-3.6, 4.5, z - 5.4), Vector3(3.6, 6.0, z + 5.4), dark)
		solid.box(one, Vector3(-3.8, 5.95, z - 5.6), Vector3(3.8, 6.2, z + 5.6), ochre if number == 0 else white)
	for z: float in [-23.0, -7.5, 8.0]:
		solid.rod(Vector3(0, 4.6, z), Vector3(0, 16.5, z), 0.26, ochre, 7)
		for side: float in [-1.0, 1.0]:
			solid.rod(Vector3(0, 6.0, z), Vector3(side * 2.6, 13.0, z + 6.0), 0.12, ochre, 5)
	solid.box(one, Vector3(-4.8, 4.8, 14.5), Vector3(4.8, 7.6, 28.0), white)
	solid.box(one, Vector3(-4.2, 7.6, 15.5), Vector3(4.2, 10.3, 25.0), white)
	solid.box(one, Vector3(-5.3, 10.3, 15.2), Vector3(5.3, 10.6, 21.0), white)
	solid.box(one, Vector3(-3.4, 10.6, 15.8), Vector3(3.4, 13.0, 20.2), white)
	solid.box(one, Vector3(-3.45, 11.4, 15.74), Vector3(3.45, 12.4, 20.26), dark)
	solid.column(Transform3D(Basis.IDENTITY, Vector3(0, 10.3, 23.0)), 1.5, 1.3, 0.0, 6.0, 12, hull)
	solid.column(Transform3D(Basis.IDENTITY, Vector3(0, 13.8, 23.0)), 1.46, 1.4, 0.0, 1.2, 12, white)
	solid.rod(Vector3(0, 13.0, 17.0), Vector3(0, 19.5, 17.0), 0.12, white, 6)
	for level: float in [5.9, 8.7]:
		for i in 6:
			for side: float in [-1.0, 1.0]:
				_light(glow, Vector3(side * (4.83 if level < 7.0 else 4.23), level, 16.4 + i * 1.6), Vector3(0.03, 0.24, 0.24), Color(1.0, 0.86, 0.6), 0.15, 2.6)
	_light(glow, Vector3(0, 19.6, 17.0), Vector3.ONE * 0.16, Color(1, 1, 0.92), 0.5, 8.0)
	_light(glow, Vector3(-5.2, 11.0, 15.4), Vector3.ONE * 0.16, Color(1.0, 0.08, 0.05), 0.5, 7.0)
	_light(glow, Vector3(5.2, 11.0, 15.4), Vector3.ONE * 0.16, Color(0.1, 1.0, 0.4), 0.5, 7.0)
	var mesh := ArrayMesh.new()
	solid.add_to(mesh, materials.building)
	glow.add_to(mesh, materials.glow)
	var look := MeshInstance3D.new()
	look.mesh = mesh
	ship.add_child(look)
	for box: Array in [[Vector3(0, 0.8, 1), Vector3(10.8, 7.6, 58)], [Vector3(0, 7.7, 20.8), Vector3(9.4, 5.6, 12)]]:
		var shape := BoxShape3D.new()
		shape.size = box[1]
		City._shape(ship as StaticBody3D, shape, Transform3D(Basis.IDENTITY, box[0]))


func _light(glow: MeshBatch, at: Vector3, half: Vector3, colour: Color, day: float, dark: float) -> void:
	var from := glow.points.size()
	glow.box(Transform3D(Basis.IDENTITY, at), -half, half, colour)
	for i in range(from, glow.points.size()):
		glow.uvs[i] = Vector2(day, dark)
