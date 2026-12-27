class_name PropKit
extends RefCounted
## Street furniture, trees and harbour gear, each built once as a mesh and placed with MultiMesh.
## Trees have a full mesh and a light one for far chunks.


var meshes: Dictionary[StringName, ArrayMesh] = {}
## Box size used for collision, by prop. Props without an entry are walked through.
var solid_size: Dictionary[StringName, Vector3] = {
	&"cafe": Vector3(0.74, 0.75, 0.74), &"sunshade": Vector3(0.08, 2.05, 0.08),
	&"lamp": Vector3(0.22, 5.0, 0.22), &"bench": Vector3(1.8, 0.85, 0.6), &"bin": Vector3(0.5, 1.0, 0.5), &"bollard": Vector3(0.36, 0.7, 0.36),
	&"planter": Vector3(1.6, 0.7, 0.9), &"signal": Vector3(0.25, 4.0, 0.25), &"crate": Vector3(1.2, 1.1, 1.2), &"container": Vector3(2.44, 2.6, 6.1),
	&"kiosk": Vector3(2.6, 2.7, 1.3), &"barrels": Vector3(1.3, 0.95, 1.3), &"fig": Vector3(0.6, 4.0, 0.6), &"parasol": Vector3(0.5, 6.0, 0.5), &"fir": Vector3(0.5, 7.0, 0.5),
	&"palm": Vector3(0.45, 6.0, 0.45), &"barrier": Vector3(4.0, 0.9, 0.4), &"cabinet": Vector3(1.0, 1.35, 0.45),
}

## What a bullet finds in each of them. Metal if it is not here.
const MADE_OF := {
	&"bench": &"wood", &"crate": &"wood", &"kiosk": &"wood", &"barrels": &"wood", &"fig": &"wood", &"parasol": &"wood", &"fir": &"wood", &"palm": &"wood", &"stall": &"wood",
	&"bistro": &"wood", &"board": &"wood", &"produce": &"wood", &"lobster": &"wood", &"surfboards": &"wood", &"pallets": &"wood", &"pallet_lean": &"wood",
	&"rowboat": &"wood", &"pole": &"wood", &"nets": &"wood",
	&"bollard": &"stone", &"planter": &"stone", &"barrier": &"stone", &"pots": &"stone", &"boulder": &"stone",
}

var _materials: CityMaterials
var _random := RandomNumberGenerator.new()
var _solid: MeshBatch
var _glow: MeshBatch
var _leaves: MeshBatch
var _one := Transform3D.IDENTITY

var _iron := MeshBatch.tint(Color(0.13, 0.17, 0.17), 11)
var _wood := MeshBatch.tint(Color(0.52, 0.36, 0.22), 11)
var _pale := MeshBatch.tint(Color(0.75, 0.74, 0.7), 11)
var _basalt := MeshBatch.tint(Color(0.8, 0.92, 1.15) * 1.9, 16)
var _white := MeshBatch.tint(Color(1, 1, 1), 11)


func _init(materials: CityMaterials) -> void:
	_materials = materials
	_random.seed = 77
	_lamp()
	_bench()
	_bin()
	_bollard()
	_planter()
	_signal()
	_crate()
	_barrels()
	_container()
	_kiosk()
	_cafe()
	_barrier()
	_cabinet()
	_grate()
	_boat()
	_yacht()
	_fig()
	_parasol()
	_fir()
	_palm()
	_shrub()
	_wheat()
	_reed()
	_tuft()


func add_boxes(boxes: Array[Array], prop: StringName, at: Transform3D) -> void:
	var size := solid_size[prop]
	if prop in [&"barrier", &"cafe", &"sunshade"]:
		size *= at.basis.get_scale().abs()
	var frame := at.orthonormalized()
	boxes.append([frame * Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5, 0)), size, MADE_OF.get(prop, &"metal")])
	if prop == &"cafe":
		for i in 3:
			var turn := Basis(Vector3.UP, TAU * i / 3.0 + 0.4)
			var seat := at * Transform3D(turn, turn * Vector3(0, 0.235, 0.765))
			boxes.append([seat.orthonormalized(), Vector3(0.4, 0.47, 0.43) * seat.basis.get_scale().abs(), &"wood"])
	elif prop == &"sunshade":
		for x: float in [-0.75, 0.75]:
			var chair := at.translated_local(Vector3(x, 0.14, -0.125))
			boxes.append([chair.orthonormalized(), Vector3(0.56, 0.28, 0.95) * at.basis.get_scale().abs(), &"wood"])
			var back := at * Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(x, 0.26, 0.35))
			boxes.append([back.translated_local(Vector3.UP * 0.35).orthonormalized(), Vector3(0.56, 0.7, 0.06) * back.basis.get_scale().abs(), &"wood"])


func _start() -> void:
	_solid = MeshBatch.new()
	_glow = MeshBatch.new()
	_leaves = MeshBatch.new()


func _finish(name: StringName) -> void:
	var mesh := ArrayMesh.new()
	_solid.add_to(mesh, _materials.building)
	_glow.add_to(mesh, _materials.glow)
	_leaves.add_to(mesh, _materials.leaves)
	meshes[name] = mesh


func _box(low: Vector3, high: Vector3, colour: Color, faces := 63) -> void:
	_solid.box(_one, low, high, colour, faces, 3.0)


func _light(low: Vector3, high: Vector3, colour: Color, day: float, night: float, faces := 63) -> void:
	var from := _glow.points.size()
	_glow.box(_one, low, high, colour, faces)
	for i in range(from, _glow.points.size()):
		_glow.uvs[i] = Vector2(day, night)


func _at(p: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, p)


func _lamp() -> void:
	# Fluted basalt foot, slim iron post, and a twin-ribbed head reaching over the road (-Z).
	_start()
	_solid.column(_one, 0.19, 0.13, -0.3, 0.75, 8, _basalt, true, 3.0)
	_solid.column(_one, 0.075, 0.05, 0.75, 5.9, 7, _iron, true, 3.0)
	_solid.column(_one, 0.1, 0.1, 3.4, 3.5, 7, _iron, true, 3.0)
	_solid.rod(Vector3(0, 5.5, 0), Vector3(0, 6.25, -0.7), 0.035, _iron)
	_solid.rod(Vector3(0, 6.25, -0.7), Vector3(0, 6.3, -1.75), 0.035, _iron)
	_solid.rod(Vector3(0, 4.9, 0), Vector3(0, 6.24, -1.1), 0.018, _iron, 4)
	_box(Vector3(-0.17, 6.2, -2.05), Vector3(0.17, 6.34, -1.2), _iron)
	_light(Vector3(-0.13, 6.17, -2.0), Vector3(0.13, 6.2, -1.25), Color(1.0, 0.7, 0.42), 0.35, 7.0, 63 - 4)
	_finish(&"lamp")


func _bench() -> void:
	_start()
	for x: float in [-0.75, 0.75]:
		_box(Vector3(x - 0.05, 0, -0.25), Vector3(x + 0.05, 0.42, 0.25), _basalt)
		_box(Vector3(x - 0.04, 0.42, 0.2), Vector3(x + 0.04, 0.88, 0.27), _iron)
	for i in 4:
		_box(Vector3(-0.92, 0.42, -0.27 + i * 0.13), Vector3(0.92, 0.47, -0.17 + i * 0.13), _wood)
	for i in 3:
		_box(Vector3(-0.92, 0.55 + i * 0.13, 0.16), Vector3(0.92, 0.64 + i * 0.13, 0.2), _wood)
	_finish(&"bench")


func _bin() -> void:
	_start()
	_solid.column(_one, 0.22, 0.27, 0.06, 0.85, 10, MeshBatch.tint(Color(0.18, 0.33, 0.33), 11), false, 3.0)
	_solid.column(_one, 0.29, 0.29, 0.85, 0.91, 10, _iron, true, 3.0)
	_solid.column(_one, 0.2, 0.08, 0.91, 1.02, 10, _iron, true, 3.0)
	_finish(&"bin")


func _bollard() -> void:
	_start()
	_solid.column(_one, 0.2, 0.16, 0.0, 0.42, 10, _iron, true, 3.0)
	_solid.column(_one, 0.25, 0.25, 0.42, 0.54, 10, _iron, true, 3.0)
	_solid.column(_one, 0.25, 0.1, 0.54, 0.62, 10, _iron, true, 3.0)
	_finish(&"bollard")


func _planter() -> void:
	_start()
	_box(Vector3(-0.8, 0, -0.4), Vector3(0.8, 0.55, 0.4), _basalt)
	_box(Vector3(-0.86, 0.55, -0.46), Vector3(0.86, 0.62, 0.46), _pale)
	for i in 7:
		var at := Vector3(_random.randf_range(-0.6, 0.6), 0.75, _random.randf_range(-0.22, 0.22))
		_card(at, at - Vector3(0, 0.3, 0), 0.95, 0.95, 1 if i % 2 else 0, Color(1.1, 1.2, 0.9), 0.1)
	_finish(&"planter")


func _signal() -> void:
	# Three round lamps on a slim post; the lamp to show is chosen per instance colour by the city.
	_start()
	_solid.column(_one, 0.09, 0.07, 0.0, 3.7, 8, _iron, true, 3.0)
	_box(Vector3(-0.17, 2.75, -0.24), Vector3(0.17, 3.75, -0.02), MeshBatch.tint(Color(0.07, 0.08, 0.08), 11))
	for i in 3:
		_box(Vector3(-0.15, 3.02 + i * 0.31, -0.36), Vector3(0.15, 3.05 + i * 0.31, -0.24), _iron)
	_finish(&"signal")


func _crate() -> void:
	_start()
	_box(Vector3(-0.6, 0.0, -0.6), Vector3(0.6, 0.12, 0.6), _wood)
	_box(Vector3(-0.55, 0.12, -0.55), Vector3(0.55, 1.05, 0.55), MeshBatch.tint(Color(0.62, 0.48, 0.32), 11))
	for y: float in [0.16, 0.55, 0.94]:
		_box(Vector3(-0.58, y, -0.58), Vector3(0.58, y + 0.09, 0.58), _wood)
	_finish(&"crate")


func _barrels() -> void:
	_start()
	var paints := [Color(0.2, 0.36, 0.42), Color(0.55, 0.3, 0.2), Color(0.3, 0.32, 0.3)]
	for i in 3:
		var hub := _at(Vector3(cos(i * TAU / 3.0) * 0.36, 0, sin(i * TAU / 3.0) * 0.36))
		_solid.column(hub, 0.29, 0.29, 0.0, 0.88, 12, MeshBatch.tint(paints[i], 9 if i == 1 else 11), true, 1.0)
		for y: float in [0.28, 0.58]:
			_solid.column(hub, 0.305, 0.305, y, y + 0.03, 12, _iron, false, 1.0)
	_finish(&"barrels")


func _container() -> void:
	_start()
	var skin := MeshBatch.tint(Color(1, 1, 1), 11)
	_box(Vector3(-1.22, 0.1, -3.05), Vector3(1.22, 2.6, 3.05), skin, 4 + 8)
	# Corrugated sides as real folds, so the light catches them.
	for side: float in [-1.0, 1.0]:
		var folds := 20
		for i in folds:
			var z0 := lerpf(-2.95, 2.95, float(i) / folds)
			var z1 := lerpf(-2.95, 2.95, (i + 1.0) / folds)
			var x0 := side * (1.2 if i % 2 else 1.14)
			_box(Vector3(minf(x0, side * 1.1), 0.2, z0), Vector3(maxf(x0, side * 1.1), 2.45, z1), skin, (1 if side > 0 else 2) + 16 + 32)
	for z: float in [-3.05, 2.93]:
		for x: float in [-1.22, 1.1]:
			_box(Vector3(x, 0, z), Vector3(x + 0.12, 2.6, z + 0.12), skin)
	for y: float in [0.05, 2.45]:
		for x: float in [-1.22, 1.1]:
			_box(Vector3(x, y, -3.05), Vector3(x + 0.12, y + 0.15, 3.05), skin)
	_box(Vector3(-1.1, 0.1, -3.0), Vector3(1.1, 2.5, 3.0), skin, 16 + 32)
	for x: float in [-0.75, -0.35, 0.35, 0.75]:
		_solid.rod(Vector3(x, 0.2, -3.04), Vector3(x, 2.45, -3.04), 0.025, _pale, 5)
	_finish(&"container")


func _kiosk() -> void:
	_start()
	var paint := MeshBatch.tint(Color(0.3, 0.47, 0.46), 11)
	_box(Vector3(-1.2, 0, -0.5), Vector3(1.2, 0.95, 0.6), paint)
	_box(Vector3(-1.35, 0.95, -0.7), Vector3(1.35, 1.02, 0.65), _wood)
	_box(Vector3(-1.2, 1.02, 0.45), Vector3(1.2, 2.35, 0.6), paint)
	for x: float in [-1.2, 1.1]:
		_box(Vector3(x, 1.02, -0.5), Vector3(x + 0.1, 2.35, 0.45), paint)
	_box(Vector3(-1.55, 2.35, -0.85), Vector3(1.55, 2.47, 0.8), _pale)
	_box(Vector3(-1.4, 2.47, -0.72), Vector3(1.4, 2.62, 0.68), MeshBatch.tint(Color(0.62, 0.3, 0.2), 11))
	_light(Vector3(-1.0, 2.29, -0.4), Vector3(1.0, 2.34, 0.4), Color(1.0, 0.8, 0.55), 0.6, 4.0)
	for i in 6:
		_box(Vector3(-0.95 + i * 0.33, 1.02, -0.5), Vector3(-0.72 + i * 0.33, 1.2 + 0.05 * (i % 3), -0.2), MeshBatch.tint([Color(0.8, 0.5, 0.2), Color(0.4, 0.6, 0.3), Color(0.75, 0.3, 0.25)][i % 3], 11))
	_finish(&"kiosk")


func _cafe() -> void:
	_start()
	_solid.column(_one, 0.38, 0.38, 0.71, 0.75, 12, _pale, true, 3.0)
	_solid.rod(Vector3.ZERO, Vector3(0, 2.5, 0), 0.028, _iron)
	_solid.column(_one, 0.26, 0.05, 0.0, 0.06, 8, _iron, false, 3.0)
	var cloth := MeshBatch.tint(Color(0.82, 0.76, 0.62), 11)
	for i in 8:
		var a := Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * 1.35 + Vector3.UP * 2.12
		var b := Vector3(cos(TAU * (i + 1) / 8.0), 0, sin(TAU * (i + 1) / 8.0)) * 1.35 + Vector3.UP * 2.12
		var tip := Vector3(0, 2.6, 0)
		var u := Vector2(3, 1)
		_solid.quad(b, a, tip, tip, cloth if i % 2 else MeshBatch.tint(Color(0.3, 0.46, 0.45), 11), u, u, u, u)
		_solid.quad(a, b, tip, tip, cloth, u, u, u, u)
	for i in 3:
		var turn := Transform3D(Basis(Vector3.UP, TAU * i / 3.0 + 0.4), Vector3.ZERO)
		_solid.box(turn, Vector3(-0.2, 0.43, 0.55), Vector3(0.2, 0.47, 0.95), _wood, 63, 3.0)
		_solid.box(turn, Vector3(-0.2, 0.62, 0.95), Vector3(0.2, 0.86, 0.98), _wood, 63, 3.0)
		for x: float in [-0.18, 0.18]:
			_solid.rod(turn * Vector3(x, 0, 0.58), turn * Vector3(x, 0.44, 0.58), 0.014, _iron, 4)
			_solid.rod(turn * Vector3(x, 0, 0.98), turn * Vector3(x, 0.86, 0.96), 0.014, _iron, 4)
	_finish(&"cafe")


func _barrier() -> void:
	_start()
	_box(Vector3(-2.02, -0.6, -0.2), Vector3(2.02, 0.62, 0.2), _basalt)
	_box(Vector3(-2.02, 0.62, -0.24), Vector3(2.02, 0.72, 0.24), _pale)
	_finish(&"barrier")


func _cabinet() -> void:
	_start()
	var paint := MeshBatch.tint(Color(0.35, 0.42, 0.38), 11)
	_box(Vector3(-0.5, 0, -0.2), Vector3(0.5, 1.3, 0.2), paint)
	_box(Vector3(-0.54, 1.3, -0.24), Vector3(0.54, 1.36, 0.24), paint)
	_box(Vector3(-0.02, 0.1, -0.215), Vector3(0.02, 1.25, -0.2), _iron)
	_finish(&"cabinet")


func _grate() -> void:
	_start()
	_box(Vector3(-0.7, -0.05, -0.7), Vector3(0.7, 0.03, 0.7), _basalt)
	for i in 9:
		_box(Vector3(-0.55, 0.03, -0.56 + i * 0.13), Vector3(0.55, 0.055, -0.5 + i * 0.13), _iron)
	_finish(&"grate")


## A small open work boat with a wheelhouse; forward is -Z, waterline at y = 0.
func _boat() -> void:
	_start()
	_hull(7.2, 2.5, 0.95, 0.55, MeshBatch.tint(Color(0.9, 0.9, 0.9), 11), MeshBatch.tint(Color(0.55, 0.28, 0.2), 11))
	_box(Vector3(-0.75, 0.5, -0.6), Vector3(0.75, 2.2, 1.1), MeshBatch.tint(Color(0.85, 0.84, 0.78), 11))
	_box(Vector3(-0.78, 1.35, -0.64), Vector3(0.78, 1.95, 1.0), MeshBatch.tint(Color(0.05, 0.07, 0.08), 11))
	_box(Vector3(-0.95, 2.2, -0.95), Vector3(0.95, 2.3, 1.3), _pale)
	_solid.rod(Vector3(0, 2.3, 0.6), Vector3(0, 4.4, 0.8), 0.04, _iron)
	_solid.rod(Vector3(0, 3.9, 0.75), Vector3(0, 2.7, 3.3), 0.035, _iron)
	for i in 3:
		_box(Vector3(-0.5 + i * 0.42, 0.5, 1.7), Vector3(-0.14 + i * 0.42, 0.85, 2.2), MeshBatch.tint([Color(0.7, 0.4, 0.2), Color(0.25, 0.42, 0.45), Color(0.6, 0.56, 0.42)][i], 11))
	_finish(&"boat")


func _yacht() -> void:
	_start()
	_hull(9.5, 2.9, 1.05, 0.6, MeshBatch.tint(Color(0.97, 0.97, 0.95), 11), MeshBatch.tint(Color(0.16, 0.27, 0.33), 11))
	_box(Vector3(-0.85, 0.75, -1.9), Vector3(0.85, 1.35, 1.6), _white)
	_box(Vector3(-0.87, 0.95, -1.5), Vector3(0.87, 1.18, 1.2), MeshBatch.tint(Color(0.05, 0.07, 0.08), 11))
	_solid.column(_at(Vector3(0, 0, -0.9)), 0.075, 0.05, 1.3, 12.2, 7, _pale, true, 3.0)
	_solid.rod(Vector3(0, 2.2, -0.9), Vector3(0, 2.05, 3.1), 0.05, _pale)
	_solid.rod(Vector3(0, 2.32, -0.6), Vector3(0, 2.2, 2.9), 0.13, MeshBatch.tint(Color(0.85, 0.83, 0.76), 11))
	for stay: Vector3 in [Vector3(0, 1.0, -4.6), Vector3(0, 1.0, 4.4), Vector3(1.35, 0.9, -0.4), Vector3(-1.35, 0.9, -0.4)]:
		_solid.rod(Vector3(0, 12.0, -0.9), stay, 0.012, _iron, 3)
	_finish(&"yacht")


func _hull(length: float, beam: float, height: float, draught: float, colour: Color, stripe: Color) -> void:
	var rings := 9
	var section := func(i: int) -> Array:
		var t := float(i) / (rings - 1)
		var z := lerpf(-length * 0.5, length * 0.5, t)
		var wide := beam * 0.5 * pow(sin(PI * clampf(0.03 + t * 0.62, 0.0, 0.5)), 0.7)
		var lift := height * (1.0 + 0.35 * pow(1.0 - t, 2.0))
		return [z, wide, lift]
	for i in rings - 1:
		var a: Array = section.call(i)
		var b: Array = section.call(i + 1)
		for side: float in [-1.0, 1.0]:
			var lines: Array[Array] = []
			for s: Array in [a, b]:
				lines.append([Vector3(0.0, -draught, s[0]), Vector3(side * s[1] * 0.72, -0.12, s[0]), Vector3(side * s[1] * 0.92, 0.22, s[0]), Vector3(side * s[1], s[2], s[0])])
			for k in 3:
				var paint := stripe if k < 2 else colour
				if side > 0.0:
					_solid.quad(lines[1][k], lines[0][k], lines[0][k + 1], lines[1][k + 1], paint, Vector2(3, 1), Vector2(3, 1), Vector2(3, 1), Vector2(3, 1))
				else:
					_solid.quad(lines[0][k], lines[1][k], lines[1][k + 1], lines[0][k + 1], paint, Vector2(3, 1), Vector2(3, 1), Vector2(3, 1), Vector2(3, 1))
		_solid.quad(Vector3(-b[1], b[2] - 0.3, b[0]), Vector3(b[1], b[2] - 0.3, b[0]), Vector3(a[1], a[2] - 0.3, a[0]), Vector3(-a[1], a[2] - 0.3, a[0]), _wood,
				Vector2(3, 0.8), Vector2(3, 0.8), Vector2(3, 0.8), Vector2(3, 0.8))
	var stern: Array = section.call(rings - 1)
	_solid.quad(Vector3(-stern[1], -0.12, stern[0]), Vector3(stern[1], -0.12, stern[0]), Vector3(stern[1], stern[2], stern[0]), Vector3(-stern[1], stern[2], stern[0]), colour,
			Vector2(3, 1), Vector2(3, 1), Vector2(3, 1), Vector2(3, 1))


## A leaf card centred at a point, turned at random, with normals pointing away from the crown's middle.
func _card(at: Vector3, middle: Vector3, wide: float, high: float, cell: int, tint: Color, sway: float, facing := Basis.IDENTITY) -> void:
	var turn := facing if facing != Basis.IDENTITY else Basis.from_euler(Vector3(_random.randf_range(-0.9, 0.9), _random.randf() * TAU, _random.randf_range(-0.6, 0.6)))
	var out := (at - middle).normalized()
	var u := Vector2(cell % 2, cell / 2) * 0.5
	var corners := [Vector3(-0.5, -0.5, 0), Vector3(0.5, -0.5, 0), Vector3(0.5, 0.5, 0), Vector3(-0.5, 0.5, 0)]
	var from := _leaves.points.size()
	var p: Array[Vector3] = []
	for c: Vector3 in corners:
		p.append(at + turn * (c * Vector3(wide, high, 1)))
	_leaves.quad(p[0], p[1], p[2], p[3], tint, u + Vector2(0, 0.5), u + Vector2(0.5, 0.5), u + Vector2(0.5, 0), u)
	for i in 4:
		_leaves.normals[from + i] = (out + (p[i] - middle).normalized() * 0.6 + Vector3.UP * 0.25).normalized()
		_leaves.uv2s.append(Vector2(sway, clampf(0.55 + (p[i].y - middle.y) * 0.16 + out.length() * 0.25, 0.35, 1.0)))


## Broad spreading evergreen, about 7 m tall.
func _fig() -> void:
	for far in 2:
		_start()
		var bark := MeshBatch.tint(Color(0.72, 0.56, 0.43) * 1.9, 16)
		_solid.rod(Vector3(0, -0.4, 0), Vector3(0.12, 2.3, 0.05), 0.24, bark, 7)
		var middle := Vector3(0, 4.7, 0)
		for i in 5:
			var angle := TAU * i / 5.0 + 0.4
			var tip := Vector3(cos(angle) * 1.9, 4.1 + 0.5 * (i % 2), sin(angle) * 1.9)
			_solid.rod(Vector3(0.12, 2.2, 0.05), tip, 0.1, bark, 5)
			if far == 0:
				_solid.rod(tip, tip * 1.25 + Vector3(0, 0.3, 0), 0.05, bark, 4)
		var count := 74 if far == 0 else 15
		for i in count:
			var d := Vector3(_random.randfn(0, 1), _random.randfn(0, 1), _random.randfn(0, 1)).normalized()
			var at := middle + d * Vector3(2.9, 1.75, 2.9) * (_random.randf_range(0.62, 1.0) if i % 4 else 0.35)
			var size := _random.randf_range(1.5, 2.2) if far == 0 else 3.3
			_card(at, middle - Vector3(0, 1.0, 0), size, size, i % 2, Color(1.0, 1.1, 0.8) * _random.randf_range(0.8, 1.2), 0.8)
		_finish(&"fig" if far == 0 else &"fig_far")


## Wind-flattened umbrella conifer, about 10 m tall.
func _parasol() -> void:
	for far in 2:
		_start()
		var bark := MeshBatch.tint(Color(0.95, 0.72, 0.55) * 2.6, 16)
		_solid.rod(Vector3(0, -0.4, 0), Vector3(0.35, 4.2, 0.1), 0.2, bark, 7)
		_solid.rod(Vector3(0.35, 4.2, 0.1), Vector3(0.2, 7.4, -0.1), 0.15, bark, 6)
		var middle := Vector3(0.2, 7.0, 0)
		for i in 7:
			var angle := TAU * i / 7.0
			_solid.rod(Vector3(0.28, 5.7 + 0.2 * i, 0), Vector3(cos(angle) * 2.5, 8.0, sin(angle) * 2.5), 0.055, bark, 4)
		var count := 84 if far == 0 else 14
		for i in count:
			var angle := _random.randf() * TAU
			var r := sqrt(_random.randf()) * 3.6
			var at := Vector3(cos(angle) * r + 0.2, 8.3 + (1.0 - r * r / 13.0) * 1.3 + _random.randf_range(-0.35, 0.2), sin(angle) * r)
			var size := _random.randf_range(1.6, 2.3) if far == 0 else 3.8
			var lie := Basis.from_euler(Vector3(-PI * 0.5 + _random.randfn(0, 0.5), _random.randf() * TAU, 0))
			_card(at, middle, size, size, 2, Color(1.1, 1.15, 0.9) * _random.randf_range(0.8, 1.2), 0.6, lie)
		_finish(&"parasol" if far == 0 else &"parasol_far")


## A dark mountain fir, about 11 m tall.
func _fir() -> void:
	for far in 2:
		_start()
		var bark := MeshBatch.tint(Color(0.52, 0.44, 0.38), 16)
		_solid.rod(Vector3(0, -0.6, 0), Vector3(0, 4.5, 0), 0.17, bark, 6)
		_solid.rod(Vector3(0, 4.5, 0), Vector3(0, 9.7, 0), 0.07, bark, 4)
		var rows := 11 if far == 0 else 5
		for row in rows:
			var up := float(row) / rows
			var y := lerpf(1.5, 10.2, up)
			var reach := lerpf(2.5, 0.35, up)
			var arms := (8 if up < 0.6 else 6) if far == 0 else 4
			for i in arms:
				var angle := TAU * i / arms + row * 0.7
				var out := Vector3(cos(angle), 0, sin(angle))
				var size := reach * (1.25 if far == 0 else 1.9)
				var lie := Basis(Vector3.UP, -angle + PI * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.55)
				_card(Vector3(0, y - reach * 0.16, 0) + out * reach * 0.55, Vector3(0, y - 1.2, 0), size, size, 2, Color(0.50, 0.78, 0.62) * _random.randf_range(0.7, 1.05), 0.35, lie)
		_finish(&"fir" if far == 0 else &"fir_far")


func _palm() -> void:
	for far in 2:
		_start()
		var bark := MeshBatch.tint(Color(0.95, 0.85, 0.72) * 2.8, 16)
		var from := Vector3(0, -0.4, 0)
		var points: Array[Vector3] = [from]
		for i in 6:
			var t := (i + 1) / 6.0
			points.append(Vector3(0.9 * t * t, 7.0 * t, 0.2 * t))
		for i in 6:
			_solid.rod(points[i], points[i + 1], lerpf(0.21, 0.13, i / 6.0), bark, 7 if far == 0 else 5)
		var top := points[6]
		var count := 19 if far == 0 else 9
		for i in count:
			var angle := TAU * i / count * 2.4 + _random.randf_range(-0.2, 0.2)
			var lift := lerpf(1.0, -0.35, float(i) / count)
			var flat := Vector3(cos(angle), 0, sin(angle))
			var side := flat.cross(Vector3.UP)
			var at := top
			var pitch := lift
			var tint := Color(1.1, 1.15, 0.8) * _random.randf_range(0.8, 1.15)
			var segments := 4
			for s in segments:
				var direction := (flat * cos(pitch) + Vector3.UP * sin(pitch)).normalized()
				var next := at + direction * 0.95
				var w := 0.62
				var v0 := 0.985 - 0.43 * s / segments
				var v1 := 0.985 - 0.43 * (s + 1.0) / segments
				var start := _leaves.points.size()
				# Two halves folded down from the midrib.
				for half: float in [-1.0, 1.0]:
					var droop := Vector3.DOWN * 0.3
					var a := at + side * half * w + droop
					var b := next + side * half * w + droop
					var edge := 0.75 + half * 0.245
					if half > 0.0:
						_leaves.quad(at, a, b, next, tint, Vector2(0.75, v0), Vector2(edge, v0), Vector2(edge, v1), Vector2(0.75, v1))
					else:
						_leaves.quad(a, at, next, b, tint, Vector2(edge, v0), Vector2(0.75, v0), Vector2(0.75, v1), Vector2(edge, v1))
				for k in range(start, _leaves.points.size()):
					_leaves.normals[k] = (direction.cross(side).abs() + Vector3.UP * 0.5 + flat * 0.4).normalized()
					_leaves.uv2s.append(Vector2(0.4 + s * 0.6, 1.0 if i < count * 0.7 else 0.7))
				at = next
				pitch -= 0.42
		_finish(&"palm" if far == 0 else &"palm_far")


## Coarse grass, planted densely near the viewer only.
func _tuft() -> void:
	_start()
	# Blades are coloured geometry; every corner samples one solid green spot of the leaf sheet.
	var spot := Vector2(164.0, 100.0) / 1024.0
	for i in 13:
		var angle := i * 2.399
		var out := Vector3(cos(angle), 0, sin(angle))
		var across := Vector3(-out.z, 0, out.x) * 0.014
		var root := out * 0.16 * sqrt(i / 13.0)
		var high := _random.randf_range(0.2, 0.42)
		var bend := root + out * high * 0.25 + Vector3.UP * high * 0.6
		var tip := root + out * high * 0.75 + Vector3.UP * high
		var tint := Color(0.75, 1.1, 0.42).lerp(Color(1.4, 1.2, 0.55), _random.randf() * 0.7)
		var from := _leaves.points.size()
		_leaves.quad(root - across, root + across, bend + across * 0.8, bend - across * 0.8, tint, spot, spot, spot, spot)
		_leaves.quad(bend - across * 0.8, bend + across * 0.8, tip + across * 0.1, tip - across * 0.1, tint, spot, spot, spot, spot)
		for k in range(from, _leaves.points.size()):
			_leaves.normals[k] = (Vector3.UP + out * 0.25).normalized()
			_leaves.uv2s.append(Vector2(_leaves.points[k].y, clampf(0.45 + _leaves.points[k].y * 1.6, 0.0, 1.0)))
	_finish(&"tuft")


func _reed() -> void:
	_start()
	var spot := Vector2(164.0, 100.0) / 1024.0
	for i in 12:
		var out := Vector3(cos(i * 2.399), 0, sin(i * 2.399))
		var across := Vector3(-out.z, 0, out.x) * 0.018
		var root := out * 0.3 * sqrt(i / 12.0)
		var high := _random.randf_range(0.8, 1.5)
		var bend := root + out * high * 0.1 + Vector3.UP * high * 0.65
		var tip := root + out * high * 0.3 + Vector3.UP * high
		var tint := Color(1.0, 0.95, 0.45).lerp(Color(0.62, 0.75, 0.35), _random.randf())
		var from := _leaves.points.size()
		_leaves.quad(root - across, root + across, bend + across, bend - across, tint, spot, spot, spot, spot)
		_leaves.quad(bend - across, bend + across, tip + across * 0.15, tip - across * 0.15, tint, spot, spot, spot, spot)
		for k in range(from, _leaves.points.size()):
			_leaves.normals[k] = (Vector3.UP + out * 0.25).normalized()
			_leaves.uv2s.append(Vector2(_leaves.points[k].y * 0.6, clampf(0.4 + _leaves.points[k].y * 0.6, 0.0, 1.0)))
	_finish(&"reed")


## A few ears that stand up out of a row of ripe corn.
## A handful of ripe corn: thin straws that bend under their ears.
func _wheat() -> void:
	_start()
	for i in 16:
		var out := Vector3(cos(i * 2.399), 0, sin(i * 2.399))
		var across := Vector3(-out.z, 0, out.x) * 0.012
		var far := sqrt((i + 1.0) / 16.0) * 0.74
		var root := Vector3(out.x * far, 0.35, out.z * far)
		var high := _random.randf_range(0.42, 0.66)
		var bend := root + out * high * 0.08 + Vector3.UP * high * 0.7
		var tip := root + out * high * 0.32 + Vector3.UP * high
		var tint := MeshBatch.tint(Color(0.80, 0.62, 0.28).lerp(Color(0.95, 0.76, 0.38), _random.randf()), 0)
		var from := _solid.points.size()
		for side: float in [1.0, -1.0]:  # seen from both sides
			var lit := Vector2(3, 1)
			_solid.quad(root - across * side, root + across * side, bend + across * side, bend - across * side, tint, Vector2(2, 0.6), Vector2(2, 0.6), lit, lit)
			_solid.quad(bend - across * side * 2.4, bend + across * side * 2.4, tip + across * side * 0.9, tip - across * side * 0.9, tint, lit, lit, lit, lit)
		for k in range(from, _solid.points.size()):
			_solid.normals[k] = (Vector3.UP + out * 0.3).normalized()
	_finish(&"wheat")


func _shrub() -> void:
	_start()
	for i in 11:
		var angle := _random.randf() * TAU
		var r := _random.randf_range(0.1, 0.65)
		var at := Vector3(cos(angle) * r, _random.randf_range(0.3, 0.85), sin(angle) * r)
		_card(at, Vector3(0, -0.2, 0), 1.15, 1.15, i % 2, Color(0.95, 1.1, 0.75) * _random.randf_range(0.7, 1.15), 0.3)
	_finish(&"shrub")
