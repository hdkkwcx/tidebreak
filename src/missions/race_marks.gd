class_name RaceMarks
extends Node3D
## The gates of a race: a pair of harbour marks, red to port and green to starboard. The next pair is lit, the one after it
## shows dimly, and the last carries a line of signal flags across the way.

const SHOWN := 3

var line: RaceLine
var afloat := false
var next := 0

var _pairs: Array[Node3D] = []
var _lit: Array[StandardMaterial3D] = []
var _flags: MeshInstance3D
var _time := 0.0


func _ready() -> void:
	for i in SHOWN:
		var pair := Node3D.new()
		add_child(pair)
		_pairs.append(pair)
		for side: float in [-1.0, 1.0]:
			var tint := Color(0.75, 0.10, 0.06) if side < 0.0 else Color(0.05, 0.50, 0.22)
			var mark := MeshInstance3D.new()
			mark.name = "Port" if side < 0.0 else "Starboard"
			mark.mesh = _mark(tint, side < 0.0)
			pair.add_child(mark)
			var glow := StandardMaterial3D.new()
			glow.albedo_color = tint
			glow.emission_enabled = true
			glow.emission = Color(1.0, 0.25, 0.12) if side < 0.0 else Color(0.2, 1.0, 0.45)
			_lit.append(glow)
			var lamp := MeshInstance3D.new()
			var ball := SphereMesh.new()
			ball.radius = 0.17
			ball.height = 0.34
			ball.radial_segments = 16
			ball.rings = 8
			ball.material = glow
			lamp.mesh = ball
			lamp.position.y = 3.02
			lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mark.add_child(lamp)
	_flags = MeshInstance3D.new()
	add_child(_flags)
	_flags.mesh = _bunting(line.gates[-1].half * 2.0)
	var finish: Transform3D = line.gates[-1].at
	_flags.transform = Transform3D(finish.basis, finish.origin)
	show_next(0)


## Moves the lit pair on. Past the last gate everything goes dark.
func show_next(gate: int) -> void:
	next = gate
	for i in SHOWN:
		var on := gate + i < line.gates.size()
		_pairs[i].visible = on
		if not on:
			continue
		var spot := line.gates[gate + i]
		_pairs[i].transform = spot.at
		(_pairs[i].get_node("Port") as Node3D).position = Vector3(-spot.half, 0, 0)
		(_pairs[i].get_node("Starboard") as Node3D).position = Vector3(spot.half, 0, 0)
		for k in 2:
			_lit[i * 2 + k].emission_energy_multiplier = [6.0, 1.2, 0.5][i]


func _process(delta: float) -> void:
	_time += delta
	for k in 2:
		_lit[k].emission_energy_multiplier = 5.0 + 3.0 * sin(_time * 6.0)
	if afloat:
		for pair in _pairs:
			for mark: Node3D in pair.get_children():
				var at := pair.global_transform * Vector3(mark.position.x, 0, 0)
				mark.global_position.y = Sea.height(at.x, at.z) - 0.25
				mark.rotation = Vector3(sin(_time * 1.1 + at.x), 0, cos(_time * 0.9 + at.z)) * 0.07


## A can mark for port, a cone for starboard, on a rubber foot, with a pale band and a staff.
static func _mark(tint: Color, can: bool) -> ArrayMesh:
	var batch := MeshBatch.new()
	var paint := MeshBatch.tint(tint, 11)
	var pale := MeshBatch.tint(Color(0.9, 0.9, 0.86), 11)
	var dark := MeshBatch.tint(Color(0.07, 0.07, 0.08), 11)
	var at := Transform3D.IDENTITY
	batch.column(at, 0.52, 0.48, 0.0, 0.22, 16, dark, true)
	batch.column(at, 0.40, 0.38 if can else 0.31, 0.22, 0.95, 16, paint, true)
	batch.column(at, 0.385 if can else 0.31, 0.37 if can else 0.25, 0.95, 1.25, 16, pale, true)
	batch.column(at, 0.37 if can else 0.25, 0.36 if can else 0.05, 1.25, 1.95, 16, paint, true)
	batch.column(at, 0.03, 0.03, 1.9, 2.9, 8, dark, true)
	return _drawn(batch)


static func _drawn(batch: MeshBatch) -> ArrayMesh:
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.roughness = 0.45
	var mesh := ArrayMesh.new()
	batch.add_to(mesh, look)
	return mesh


## Triangular flags in plain colours on a line between two poles.
static func _bunting(wide: float) -> ArrayMesh:
	var batch := MeshBatch.new()
	var pole := MeshBatch.tint(Color(0.85, 0.85, 0.82), 11)
	for side: float in [-1.0, 1.0]:
		batch.column(Transform3D(Basis.IDENTITY, Vector3(side * (wide * 0.5 + 0.35), 0, 0)), 0.07, 0.05, -0.5, 6.4, 8, pole, true)
	var colours: Array[Color] = [Color(0.85, 0.15, 0.1), Color(0.95, 0.94, 0.88), Color(0.08, 0.2, 0.5), Color(0.95, 0.75, 0.1), Color(0.05, 0.05, 0.06)]
	var count := int(wide / 0.62)
	var last := Vector3.INF
	for i in count + 1:
		var t := float(i) / count
		var spot := Vector3((t - 0.5) * (wide + 0.7), 6.3 - 4.0 * t * (1.0 - t) * 0.7, 0.0)
		if last.is_finite():
			batch.rod(last, spot, 0.012, pole, 4)
			var tint := MeshBatch.tint(colours[i % colours.size()], 11)
			var low := (last + spot) * 0.5 + Vector3(0, -0.72, 0.05 * sin(i * 2.4))
			for way: float in [-1.0, 1.0]:
				var a := last.lerp(spot, 0.08)
				var b := last.lerp(spot, 0.92)
				batch.quad(a if way > 0.0 else b, b if way > 0.0 else a, low, low, tint)
		last = spot
	return _drawn(batch)
