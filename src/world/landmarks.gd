class_name Landmarks
extends Node3D
## The one-off structures of Port Maren: quays, cranes, ferries, cable car, power station, lighthouse and square.
## They are always loaded because they make the skyline.

const CABINS := 10
const CABIN_SPEED := 5.0

var night := 0.0:
	set(value):
		night = value
		_beam_material.set_shader_parameter("night", value)
		if _beam_light:
			_beam_light.light_energy = 40.0 * value
			_beam_light.visible = value > 0.02

var _city: City
var _map: WorldMap
var _beam_material := ShaderMaterial.new()
var _steam := ShaderMaterial.new()
var _beam: Node3D
var _beam_light: SpotLight3D
var _line: Array[PackedVector3Array] = []  # up cable, down cable
var _line_length := 0.0
var _cabins: Array[AnimatableBody3D] = []
var _travel := 0.0
var _ferry: AnimatableBody3D
var _sail := 0.0

var _basalt := MeshBatch.tint(Color(0.8, 0.92, 1.15) * 1.8, 16)
var _concrete := MeshBatch.tint(Color(0.72, 0.72, 0.70), 11)
var _pale := MeshBatch.tint(Color(0.84, 0.82, 0.76), 0)
var _dark := MeshBatch.tint(Color(0.12, 0.14, 0.15), 11)
var _green := MeshBatch.tint(Color(0.20, 0.42, 0.42), 11)
var _ochre := MeshBatch.tint(Color(0.72, 0.50, 0.20), 11)
var _rust := MeshBatch.tint(Color(0.9, 0.9, 0.9), 9)
var _wood := MeshBatch.tint(Color(0.45, 0.36, 0.27), 11)
var _white := MeshBatch.tint(Color(0.95, 0.95, 0.93), 11)


func _init(city: City) -> void:
	_city = city
	_map = city.map
	_beam_material.shader = load("res://shaders/beam.gdshader")
	_steam.shader = load("res://shaders/steam.gdshader")
	_steam.set_shader_parameter("noise_map", city.materials.building.get_shader_parameter("noise_map"))


func _ready() -> void:
	_quay()
	_cranes()
	_ferry_terminal()
	_sailing_ferry()
	_cable_car()
	_power_station()
	_lighthouse()
	_square()
	_moorings()
	_jetties()
	_skerries()
	_vents()


func _process(delta: float) -> void:
	if _beam:
		_beam.rotate_y(delta * 0.55)


func _physics_process(delta: float) -> void:
	_travel += delta * CABIN_SPEED
	for i in _cabins.size():
		_cabins[i].global_transform = _cabin_at(fposmod(_travel + i * _line_length * 2.0 / CABINS, _line_length * 2.0))
	_sail += delta * 0.011
	if _ferry:
		var at := _course(_sail)
		var ahead := _course(_sail + 0.01)
		_ferry.global_transform = Transform3D(Basis.looking_at(ahead - at, Vector3.UP), at + Vector3.UP * sin(_sail * 60.0) * 0.08)


## Attaches a mesh and its collision boxes [transform, size].
func _place(solid: MeshBatch, glass: MeshBatch, glow: MeshBatch, boxes: Array[Array], parent: Node3D = self, shadow := true, underfoot := &"stone") -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	solid.add_to(mesh, _city.materials.building)
	if glass:
		glass.add_to(mesh, _city.materials.glass)
	if glow:
		glow.add_to(mesh, _city.materials.glow)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	if not boxes.is_empty():
		var body := StaticBody3D.new()
		body.collision_mask = 0
		body.set_meta(&"underfoot", underfoot)  # what her steps sound like on it
		if underfoot != &"stone":
			body.set_meta(&"struck", underfoot)
		for box: Array in boxes:
			var shape := BoxShape3D.new()
			shape.size = box[1]
			City._shape(body, shape, box[0])
		parent.add_child(body)
	return node


func _solid_box(solid: MeshBatch, boxes: Array[Array], xf: Transform3D, low: Vector3, high: Vector3, colour: Color, faces := 63) -> void:
	solid.box(xf, low, high, colour, faces, 3.0)
	boxes.append([xf * Transform3D(Basis.IDENTITY, (low + high) * 0.5), high - low])


func _glow_box(glow: MeshBatch, xf: Transform3D, low: Vector3, high: Vector3, colour: Color, day: float, lit: float) -> void:
	var from := glow.points.size()
	glow.box(xf, low, high, colour)
	for i in range(from, glow.points.size()):
		glow.uvs[i] = Vector2(day, lit)


func _pane(glass: MeshBatch, a: Vector3, b: Vector3, c: Vector3, d: Vector3, wide: float, high: float, use := 0.6) -> void:
	# One quad per 3 m bay so every room behind the glass is its own.
	var bays := maxi(roundi(wide / 3.0), 1)
	for i in bays:
		var s := float(i) / bays
		var e := (i + 1.0) / bays
		var h := float((i * 37 + int(absf(a.x * 7.0))) % 100) / 100.0
		glass.quad(a.lerp(b, s), a.lerp(b, e), d.lerp(c, e), d.lerp(c, s), Color(h, fposmod(h * 7.7, 1.0), 0.2, use),
				Vector2(0, 0), Vector2(3, 0), Vector2(3, minf(high, 3.2)), Vector2(0, minf(high, 3.2)))


func _scatter(prop: StringName, places: Array, vary := 0.0, painted := false) -> void:
	if places.is_empty():
		return
	add_child(_city._scatter(prop, City._buffer(places, Vector3.ZERO, vary, painted)))
	if _city.props.solid_size.has(prop):
		var boxes: Array[Array] = []
		var body := StaticBody3D.new()
		body.collision_mask = 0
		body.set_meta(&"struck", PropKit.MADE_OF.get(prop, &"metal"))
		for at: Transform3D in places:
			_city.props.add_boxes(boxes, prop, at)
		for box in boxes:
			var shape := BoxShape3D.new()
			shape.size = box[1]
			City._shape(body, shape, box[0])
		add_child(body)


# --- Harbour -----------------------------------------------------------------------------------------------------

## The line of the quay wall from the west arm round the bay to the ferry side, land on the left hand.
func quay_line() -> PackedVector2Array:
	var line := PackedVector2Array()
	for z in range(872, 726, -6):
		line.append(Vector2(40.0 + (z - 640.0) / 460.0 * 50.0 - 250.0, z))
	var last := line[line.size() - 1]
	var from := WorldMap.bearing(last).y
	for degrees in range(ceili(from) + 2, 106, 2):
		line.append(WorldMap.polar(WorldMap.BAY_RADIUS, degrees))
	return line


func _quay() -> void:
	var line := quay_line()
	var solid := MeshBatch.new()
	var boxes: Array[Array] = []
	var bollards: Array[Transform3D] = []
	var crates: Array[Transform3D] = []
	var palms: Array[Transform3D] = []
	var benches: Array[Transform3D] = []
	var tables: Array[Transform3D] = []
	var planters: Array[Transform3D] = []
	var stalls: Array[Transform3D] = []
	var creels: Array[Transform3D] = []
	var nets: Array[Transform3D] = []
	var terminal: Vector3 = _map.places[&"ferry_terminal"].origin
	var top := WorldMap.QUAY_HEIGHT + 0.12
	var paving := MeshBatch.tint(Color(0.8, 0.82, 0.85), 14)
	var coping := MeshBatch.tint(Color(0.62, 0.63, 0.64), 11)
	var travelled := 0.0
	for i in line.size() - 1:
		var a := Vector3(line[i].x, 0, line[i].y)
		var b := Vector3(line[i + 1].x, 0, line[i + 1].y)
		var along := (b - a).normalized()
		var length := a.distance_to(b)
		# Land lies to the left when walking from the west arm north and round.
		var land := Vector3.UP.cross(along)
		var next := along
		if i + 2 < line.size():
			next = (Vector3(line[i + 2].x, 0, line[i + 2].y) - b).normalized()
		var before := along
		if i > 0:
			before = (a - Vector3(line[i - 1].x, 0, line[i - 1].y)).normalized()
		var la := Vector3.UP.cross((along + before).normalized())
		var lb := Vector3.UP.cross((along + next).normalized())
		var u := Vector2(3, 1)
		var wet := Vector2(0, 0.55)
		var up := Vector3.UP * top
		var deep := Vector3.DOWN * 8.0
		solid.quad(a + deep, b + deep, b + up, a + up, _basalt, wet, wet, u, u)
		solid.quad(a + up, b + up, b + lb * 0.9 + up, a + la * 0.9 + up, coping, u, u, u, u)
		solid.quad(a + la * 0.9 + up, b + lb * 0.9 + up, b + lb * 9.0 + up - Vector3.UP * 0.1, a + la * 9.0 + up - Vector3.UP * 0.1, paving, u, u, u, u)
		solid.quad(a + la * 9.0 + up - Vector3.UP * 0.1, b + lb * 9.0 + up - Vector3.UP * 0.1, b + lb * 9.4 + up - Vector3.UP * 0.6, a + la * 9.4 + up - Vector3.UP * 0.6, coping, u, u, u, u)
		boxes.append([Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), (a + b) * 0.5 + land * 4.6 + Vector3.UP * (top - 5.05)), Vector3(length + 0.4, 10.0, 9.2)])
		travelled += length
		if i % 2 == 0:
			bollards.append(Transform3D(Basis.IDENTITY, a + la * 0.8 + up))
			# Timber fenders on the wall.
			var out := -land * 0.18
			for side: float in [0.0, length * 0.5]:
				var at := a + along * side + out
				solid.box(Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), at), Vector3(-0.14, -1.5, -0.16), Vector3(0.14, top - 0.3, 0.16), _wood, 63 - 4, 0.0)
		if i % 9 == 4 and WorldMap.bearing(line[i]).y < 14.0:
			crates.append(Transform3D(Basis(Vector3.UP, i * 0.7), a + land * 4.0 + up))
			crates.append(Transform3D(Basis(Vector3.UP, i * 0.7 + 0.2), a + land * 4.1 + along * 1.5 + up))
		# A promenade from the fishing quay round to the ferry: palms, benches to the water, cafe tables.
		var degrees := WorldMap.bearing(line[i]).y
		var turn := Basis(along, Vector3.UP, along.cross(Vector3.UP))
		if degrees < -34.0 and i % 5 == 3:
			(creels if i % 2 else nets).append(Transform3D(turn, a + land * 2.4 + up))
		if degrees < -58.0 or degrees > 96.0 or Vector2(terminal.x, terminal.z).distance_to(line[i]) < 38.0:
			continue
		var inland := a + land * 10.6 + Vector3.UP * WorldMap.QUAY_HEIGHT
		if i % 2 == 1:
			palms.append(Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3.ONE * (0.9 + (i % 4) * 0.08)), inland))
		if i % 3 == 0:
			benches.append(Transform3D(turn.rotated(Vector3.UP, PI), a + land * 5.6 + up))
		if i % 8 == 2:
			planters.append(Transform3D(turn, a + land * 7.6 + up))
		if i % 14 in [8, 9, 10]:
			stalls.append(Transform3D(turn.rotated(Vector3.UP, PI if i % 28 > 13 else 0.0), a + land * 7.9 + up))
		if i % 11 == 5 or i % 11 == 6:
			tables.append(Transform3D(turn, a + land * 7.0 + up))
	_place(solid, null, null, boxes)
	_scatter(&"palm", palms, 0.2)
	_scatter(&"bench", benches)
	_scatter(&"planter", planters)
	_scatter(&"cafe", tables)
	_scatter(&"stall", stalls)
	_scatter(&"lobster", creels)
	_scatter(&"nets", nets)
	_scatter(&"bollard", bollards)
	_scatter(&"crate", crates)


func _cranes() -> void:
	var stacks: Array[Transform3D] = []
	for z0: float in [762.0, 806.0, 850.0]:
		var x0 := 40.0 + (z0 - 640.0) / 460.0 * 50.0 - 250.0
		_crane(Transform3D(Basis.IDENTITY, Vector3(x0 - 1.4, WorldMap.QUAY_HEIGHT + 0.12, z0)))
	for row in 9:
		for lane in 3:
			var z := 748.0 + row * 7.2
			var x := 40.0 + (z - 640.0) / 460.0 * 50.0 - 250.0 - 17.0 - lane * 2.9
			if _map.road_clearance(x, z) < 2.0:
				continue
			var high := (row * 7 + lane * 5) % 4
			for level in high:
				stacks.append(Transform3D(Basis(Vector3.UP, PI * ((row + level) % 2)), Vector3(x, _map.height(x, z) + level * 2.62, z)))
	_scatter(&"container", stacks, 0.0, true)


## Quay crane: x points at the water. Portal legs, a raked back mast and a long luffing boom.
func _crane(xf: Transform3D) -> void:
	var solid := MeshBatch.new()
	var glow := MeshBatch.new()
	var boxes: Array[Array] = []
	var rod := func(a: Vector3, b: Vector3, r: float, c: Color) -> void: solid.rod(xf * a, xf * b, r, c, 6)
	for x: float in [-13.0, 0.0]:
		for z: float in [-7.0, 7.0]:
			_solid_box(solid, boxes, xf, Vector3(x - 0.55, 1.1, z - 0.55), Vector3(x + 0.55, 24.0, z + 0.55), _green)
			_solid_box(solid, boxes, xf, Vector3(x - 0.8, 0.0, z - 1.7), Vector3(x + 0.8, 1.1, z + 1.7), _dark)
		solid.box(xf, Vector3(x - 0.5, 9.5, -7), Vector3(x + 0.5, 10.7, 7), _green, 63, 5.0)
		rod.call(Vector3(x, 10.5, -7), Vector3(x, 23.5, 7), 0.22, _green)
		rod.call(Vector3(x, 10.5, 7), Vector3(x, 23.5, -7), 0.22, _green)
	for z: float in [-7.0, 7.0]:
		solid.box(xf, Vector3(-13, 22.8, z - 0.5), Vector3(0, 24.2, z + 0.5), _green, 63, 5.0)
		rod.call(Vector3(-13, 11, z), Vector3(0, 23, z), 0.22, _green)
	# Boom, tapering lattice.
	for z: float in [-1.6, 1.6]:
		solid.box(xf, Vector3(-22, 25.0, z - 0.3), Vector3(38, 25.8, z + 0.3), _ochre, 63, 5.0)
		for i in 15:
			var x := -22.0 + i * 4.0
			rod.call(Vector3(x, 25.6, z), Vector3(x + 2.0, 28.0, 0), 0.1, _ochre)
			rod.call(Vector3(x + 2.0, 28.0, 0), Vector3(x + 4.0, 25.6, z), 0.1, _ochre)
	rod.call(Vector3(-20, 28.0, 0), Vector3(36, 28.0, 0), 0.16, _ochre)
	# Raked mast and stays.
	for z: float in [-3.0, 3.0]:
		rod.call(Vector3(-1, 24, z * 2.0), Vector3(-6, 45, 0), 0.32, _green)
		rod.call(Vector3(-13, 24, z * 2.0), Vector3(-6, 45, 0), 0.26, _green)
	for x: float in [34.0, 18.0, -21.0]:
		rod.call(Vector3(-6, 45, 0), Vector3(x, 28.0, 0), 0.07, _dark)
	solid.box(xf, Vector3(-21, 25.8, -2.4), Vector3(-14, 29.0, 2.4), _concrete, 63, 5.0)
	solid.box(xf, Vector3(7, 21.4, -1.2), Vector3(9.8, 24.4, 1.2), _white, 63, 5.0)
	solid.box(xf, Vector3(8.4, 21.8, -1.24), Vector3(9.85, 23.2, 1.24), _dark, 63, 5.0)
	for z: float in [-0.8, 0.8]:
		rod.call(Vector3(14, 25, z), Vector3(14, 13, z), 0.04, _dark)
	solid.box(xf, Vector3(12.8, 12.4, -2.6), Vector3(15.2, 13.0, 2.6), _ochre, 63, 5.0)
	_glow_box(glow, xf, Vector3(-6.2, 45, -0.2), Vector3(-5.8, 45.4, 0.2), Color(1, 0.12, 0.08), 0.5, 5.0)
	_glow_box(glow, xf, Vector3(36.6, 26, -0.2), Vector3(37, 26.4, 0.2), Color(1, 0.12, 0.08), 0.5, 5.0)
	_place(solid, null, glow, boxes)


func _ferry_terminal() -> void:
	var front: Transform3D = _map.places[&"ferry_terminal"]
	var solid := MeshBatch.new()
	var glass := MeshBatch.new()
	var glow := MeshBatch.new()
	var boxes: Array[Array] = []
	# Pier on piles, level with the pavement where it meets the quay.
	_solid_box(solid, boxes, front, Vector3(-26, -0.9, 2.0), Vector3(26, 0.0, 58), _concrete)
	for x: float in [-23.0, -8.0, 8.0, 23.0]:
		for z in range(20, 58, 9):
			solid.column(Transform3D(front.basis, front * Vector3(x, 0, z)), 0.6, 0.6, -13.0, -0.9, 9, _basalt, false)
	# Hall with a folded roof like a row of upturned hulls.
	var x0 := -20.0
	var x1 := 20.0
	var z0 := 9.0
	var z1 := 27.0
	for x: float in [x0, x1]:
		_solid_box(solid, boxes, front, Vector3(x - 0.3, 0, z0), Vector3(x + 0.3, 6.0, z1), _pale)
	var folds := 5
	var wide := 46.0 / folds
	var tiles := MeshBatch.tint(Color(0.55, 0.66, 0.64), 8)
	for i in folds:
		var a := -23.0 + i * wide
		var m := a + wide * 0.5
		var b := a + wide
		var u := Vector2(9, 1)
		var w := Vector2(9, 0.55)
		for pair: Array in [[a, 6.0, m, 9.4], [m, 9.4, b, 6.0]]:
			var p0 := Vector3(pair[0], pair[1], 4.5)
			var p1 := Vector3(pair[2], pair[3], 4.5)
			var p2 := Vector3(pair[2], pair[3] + 0.8, 31.0)
			var p3 := Vector3(pair[0], pair[1], 31.0)
			solid.quad(front * p3, front * p2, front * p1, front * p0, tiles, u, u, u, u)
			solid.quad(front * p0, front * p1, front * p2, front * p3, _pale, w, w, w, w)
		for z: float in [z0, z1]:
			var p := [Vector3(a, 6.0, z), Vector3(b, 6.0, z), Vector3(m, 9.5, z)]
			solid.quad(front * (p[0] as Vector3), front * (p[1] as Vector3), front * (p[2] as Vector3), front * (p[2] as Vector3), _pale, u, u, u, u)
			solid.quad(front * (p[1] as Vector3), front * (p[0] as Vector3), front * (p[2] as Vector3), front * (p[2] as Vector3), _pale, u, u, u, u)
		for z: float in [5.2, 30.4]:
			solid.rod(front * Vector3(a + 0.2, 0, z), front * Vector3(a + 0.2, 6.1, z), 0.16, _green, 7)
	solid.rod(front * Vector3(22.8, 0, 5.2), front * Vector3(22.8, 6.1, 5.2), 0.16, _green, 7)
	# Slim signal tower with a lit crown.
	_solid_box(solid, boxes, front, Vector3(-25.4, 0, 8), Vector3(-22.4, 21, 11), _basalt)
	solid.box(front, Vector3(-25.8, 21, 7.6), Vector3(-22.0, 21.5, 11.4), _pale, 63, 5.0)
	_glow_box(glow, front, Vector3(-25.1, 21.5, 8.3), Vector3(-22.7, 24.0, 10.7), Color(0.55, 0.9, 0.85), 0.5, 3.2)
	solid.box(front, Vector3(-25.8, 24, 7.6), Vector3(-22.0, 24.4, 11.4), _green, 63, 5.0)
	for i in 9:
		_glow_box(glow, front, Vector3(-19 + i * 4.75, 5.5, 5.6), Vector3(-18.4 + i * 4.75, 5.6, 6.2), Color(1, 0.8, 0.55), 0.5, 5.0)
	# Railings along the pier edges.
	for x: float in [-25.8, 25.8]:
		for z in range(14, 58, 3):
			solid.rod(front * Vector3(x, 0, z), front * Vector3(x, 1.05, z), 0.03, _green, 4)
		solid.rod(front * Vector3(x, 1.05, 12), front * Vector3(x, 1.05, 58), 0.04, _green, 5)
	_place(solid, glass, glow, boxes)
	_ferry_hall()
	var sign := MeshBatch.new()
	var board := Transform3D(front.basis.rotated(Vector3.UP, PI), front * Vector3(0, 6.35, 4.3))
	var cell := CityMaterials.sign_cell(-7)
	sign.quad(board * Vector3(-7, -0.45, 0), board * Vector3(7, -0.45, 0), board * Vector3(7, 0.45, 0), board * Vector3(-7, 0.45, 0), Color.WHITE,
			Vector2(cell.position.x, cell.end.y), cell.end, Vector2(cell.end.x, cell.position.y), cell.position)
	var mesh := ArrayMesh.new()
	sign.add_to(mesh, _city.materials.sign)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)
	# One ferry lies alongside.
	var moored := StaticBody3D.new()
	moored.collision_mask = 0
	var deck := front * Vector3(33.0, 0, 40.0)
	moored.transform = Transform3D(front.basis, Vector3(deck.x, 0, deck.z))
	add_child(moored)
	_ferry_hull(moored)


## The waiting hall that people can walk into, see FerryHall.
func _ferry_hall() -> void:
	var parts := CityParts.new()
	parts.land = _map
	FerryHall.new().fit_out(parts, _map)
	_walk_in(parts)


## Sets up a room that stays loaded: what stands in it, its lamps, its panes and what one bumps into.
func _walk_in(parts: CityParts) -> void:
	var room: Dictionary = parts.rooms[0]
	var furniture := ArrayMesh.new()
	(room.mesh as MeshBatch).add_to(furniture, _city.materials.furniture)
	room.mesh = furniture
	var holder := Node3D.new()
	add_child(holder)
	for step in Interiors.attach_steps(room, holder):
		step.call()
	var panes := ArrayMesh.new()
	parts.clear.add_to(panes, _city.materials.clear)
	parts.signs.add_to(panes, _city.materials.sign)
	parts.glow.add_to(panes, _city.materials.glow)
	var node := MeshInstance3D.new()
	node.mesh = panes
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(node)
	var body := StaticBody3D.new()
	body.collision_mask = 0
	for box: Array in parts.boxes:
		var shape := BoxShape3D.new()
		shape.size = (box[1] as Vector3).max(Vector3.ONE * 0.05)
		City._shape(body, shape, box[0])
	holder.add_child(body)


func _ferry_hull(body: PhysicsBody3D) -> void:
	body.set_meta(&"underfoot", &"metal")
	# Double-ended ferry, 38 m, with a drive-through deck and a raised saloon.
	var solid := MeshBatch.new()
	var glass := MeshBatch.new()
	var glow := MeshBatch.new()
	var one := Transform3D.IDENTITY
	var hull := MeshBatch.tint(Color(0.16, 0.36, 0.38), 11)
	var ends := [[-19.0, 1.8], [-15.0, 4.2], [-9.0, 5.2], [9.0, 5.2], [15.0, 4.2], [19.0, 1.8]]
	var u := Vector2(3, 1)
	for i in ends.size() - 1:
		var a: Array = ends[i]
		var b: Array = ends[i + 1]
		for side: float in [-1.0, 1.0]:
			var p := [Vector3(side * a[1] * 0.8, -1.6, a[0]), Vector3(side * b[1] * 0.8, -1.6, b[0]), Vector3(side * b[1], 2.2, b[0]), Vector3(side * a[1], 2.2, a[0])]
			var q := [Vector3(side * a[1], 2.2, a[0]), Vector3(side * b[1], 2.2, b[0]), Vector3(side * b[1], 3.2, b[0]), Vector3(side * a[1], 3.2, a[0])]
			for face: Array in [[p, hull], [q, _white]]:
				var c: Array = face[0]
				if side < 0.0:
					solid.quad(c[0], c[1], c[2], c[3], face[1], u, u, u, u)
					solid.quad(c[1], c[0], c[3], c[2], face[1], u, u, u, u)
				else:
					solid.quad(c[1], c[0], c[3], c[2], face[1], u, u, u, u)
					solid.quad(c[0], c[1], c[2], c[3], face[1], u, u, u, u)
		solid.quad(Vector3(-b[1], 2.2, b[0]), Vector3(b[1], 2.2, b[0]), Vector3(a[1], 2.2, a[0]), Vector3(-a[1], 2.2, a[0]), _concrete, u, u, u, u)
	for x: float in [-4.6, 4.6]:
		for z in range(-9, 10, 6):
			solid.box(one, Vector3(x - 0.15, 2.2, z - 0.15), Vector3(x + 0.15, 5.2, z + 0.15), _white, 63, 3.0)
	solid.box(one, Vector3(-5.2, 5.2, -12), Vector3(5.2, 5.6, 12), _white, 63, 3.0)
	solid.box(one, Vector3(-3.8, 5.6, -9), Vector3(3.8, 6.4, 9), _white, 63 - 12, 3.0)
	solid.box(one, Vector3(-3.8, 7.7, -9), Vector3(3.8, 8.3, 9), _white, 63, 3.0)
	for side: float in [-1.0, 1.0]:
		var x := side * 3.7
		var a := Vector3(x, 6.4, 9.0 * side)
		var b := Vector3(x, 6.4, -9.0 * side)
		_pane(glass, a, b, b + Vector3.UP * 1.3, a + Vector3.UP * 1.3, 18, 1.3, 0.6)
		var c := Vector3(-3.7 * side, 6.4, 8.9 * side)
		var d := Vector3(3.7 * side, 6.4, 8.9 * side)
		_pane(glass, c, d, d + Vector3.UP * 1.3, c + Vector3.UP * 1.3, 7.4, 1.3, 0.6)
		solid.box(one, Vector3(-1.9, 8.3, side * 5.6 - 1.4), Vector3(1.9, 10.6, side * 5.6 + 1.4), _white, 63 - 8, 3.0)
		solid.box(one, Vector3(-1.95, 9.1, side * 5.6 - 1.45), Vector3(1.95, 10.1, side * 5.6 + 1.45), _dark, 63 - 12, 3.0)
	solid.box(one, Vector3(-0.8, 8.3, -1.2), Vector3(0.8, 12.0, 1.2), hull, 63 - 8, 3.0)
	solid.box(one, Vector3(-0.85, 10.6, -1.25), Vector3(0.85, 11.3, 1.25), _ochre, 63, 3.0)
	for z: float in [-11.0, 0.0, 11.0]:
		_glow_box(glow, one, Vector3(-3, 5.12, z - 0.15), Vector3(3, 5.2, z + 0.15), Color(1, 0.85, 0.62), 0.4, 3.5)
	_place(solid, glass, glow, [], body)
	for box: Array in [[Vector3(0, 0.3, 0), Vector3(10.4, 3.8, 30)], [Vector3(0, 6.9, 0), Vector3(7.6, 3.0, 18)]]:
		var shape := BoxShape3D.new()
		shape.size = box[1]
		City._shape(body as StaticBody3D, shape, Transform3D(Basis.IDENTITY, box[0]))


func _course(t: float) -> Vector3:
	# A long loop out of the bay mouth and back past the terminal.
	var a := t * TAU
	return Vector3(48.0 + sin(a) * 78.0 + sin(a * 2.0) * 20.0, 0.0, 690.0 - cos(a) * 190.0)


func _sailing_ferry() -> void:
	_ferry = AnimatableBody3D.new()
	_ferry.sync_to_physics = false
	_ferry.collision_mask = 0
	add_child(_ferry)
	_ferry_hull(_ferry)


func _moorings() -> void:
	var boats: Array[Transform3D] = []
	var yachts: Array[Transform3D] = []
	var random := RandomNumberGenerator.new()
	random.seed = _map.seed + 41
	var solid := MeshBatch.new()
	var boxes: Array[Array] = []
	# Working boats tie up along the west quay.
	for degrees: float in [-82.0, -76.0, -68.0, -61.0, -50.0, -44.0]:
		var p := WorldMap.polar(WorldMap.BAY_RADIUS - 2.3, degrees)
		boats.append(Transform3D(Basis(Vector3.UP, -deg_to_rad(degrees) + PI * 0.5 + random.randf_range(-0.04, 0.04)), Vector3(p.x, 0, p.y)))
	# Two floating jetties with yachts off the north quay.
	for id in Berths.JETTIES:
		if not Berths.JETTIES[id].get("yachts", false):
			continue
		var xf := Berths.frame(id)
		_solid_box(solid, boxes, xf, Vector3(-1.4, 0.1, 6), Vector3(1.4, 0.6, 74), _wood)
		var slope := Transform3D(xf.basis * Basis(Vector3.RIGHT, atan2(2.9, 9.0)), xf * Vector3(0, 2.05, 3.2))
		_solid_box(solid, boxes, slope, Vector3(-0.9, -0.08, -4.9), Vector3(0.9, 0.04, 4.9), _wood)
		for z in range(10, 74, 9):
			for side: float in [-1.0, 1.0]:
				solid.column(Transform3D(xf.basis, xf * Vector3(side * 1.6, 0, z)), 0.16, 0.16, -7.0, 1.7, 7, _wood, true)
				if random.randf() < 0.82 and z <= Berths.YACHT_ROW.y:
					var berth := Transform3D(xf.basis * Basis(Vector3.UP, -side * PI * 0.5), xf * Vector3(side * 6.9, 0, z + 3.8))
					(yachts if random.randf() < 0.62 else boats).append(berth)
	_place(solid, null, null, boxes, self, true, &"wood")
	_scatter(&"boat", boats, 0.12)
	_scatter(&"yacht", yachts, 0.06)


## Jetties for boats that can be taken out: planks on piles, a ramp from the quay where there is one, a lamp at the end.
func _jetties() -> void:
	var solid := MeshBatch.new()
	var glow := MeshBatch.new()
	var boxes: Array[Array] = []
	for id in Berths.JETTIES:
		var jetty := Berths.JETTIES[id]
		if jetty.get("yachts", false):
			continue
		var xf := Berths.frame(id)
		var from := 6.0 if jetty.ramp else -5.0
		_solid_box(solid, boxes, xf, Vector3(-1.4, 0.22, from), Vector3(1.4, Berths.DECK, jetty.long), _wood)
		if jetty.ramp:
			var slope := Transform3D(xf.basis * Basis(Vector3.RIGHT, atan2(2.9, 9.0)), xf * Vector3(0, 2.05, 3.2))
			_solid_box(solid, boxes, slope, Vector3(-0.9, -0.08, -4.9), Vector3(0.9, 0.04, 4.9), _wood)
			for x: float in [-0.88, 0.88]:
				solid.rod(slope * Vector3(x, 1.0, -4.8), slope * Vector3(x, 1.0, 4.8), 0.03, _green, 6)
				for z: float in [-4.8, -1.6, 1.6, 4.8]:
					solid.rod(slope * Vector3(x, 0, z), slope * Vector3(x, 1.0, z), 0.025, _green, 5)
		for z in range(2 if from < 0.0 else 8, int(jetty.long) + 1, 6):
			for side: float in [-1.0, 1.0]:
				var foot := Transform3D(xf.basis, xf * Vector3(side * 1.55, 0, z))
				solid.column(foot, 0.15, 0.15, minf(_map.height(foot.origin.x, foot.origin.z), 0.0) - 1.5, 1.5 if z % 12 == 2 else 1.05, 7, _wood, true)
		# Planks show as dark gaps across the deck.
		for z in range(int(from) + 1, int(jetty.long), 1):
			solid.box(xf, Vector3(-1.38, Berths.DECK, z), Vector3(1.38, Berths.DECK + 0.006, z + 0.035), _dark, 4, 0.0)
		var post := Transform3D(xf.basis, xf * Vector3(-1.2, 0, jetty.long - 0.5))
		solid.column(post, 0.06, 0.05, Berths.DECK, 3.5, 7, _green, true)
		solid.column(post, 0.2, 0.05, 3.62, 3.85, 9, _green, true)
		_glow_box(glow, post, Vector3(-0.1, 3.42, -0.1), Vector3(0.1, 3.62, 0.1), Color(1, 0.8, 0.5), 0.5, 7.0)
	_place(solid, null, glow, boxes, self, true, &"wood")


## Bundles of six-sided basalt columns broken off at different heights, the island's rock standing in the sea.
func _skerries() -> void:
	var solid := MeshBatch.new()
	var boxes: Array[Array] = []
	var random := RandomNumberGenerator.new()
	random.seed = _map.seed + 113
	var wet := MeshBatch.tint(Color(0.16, 0.19, 0.17), 11)
	var dark := MeshBatch.tint(Color(0.30, 0.29, 0.29), 11)
	var across := 1.55  # from one column to the next
	for rock in Berths.SKERRIES:
		var bed := _map.height(rock.x, rock.y) - 2.0
		var rings := ceili(rock.z / across)
		var peak := Vector2.from_angle(random.randf() * TAU) * rock.z * 0.28  # steep on one side, broken down on the other
		for q in range(-rings, rings + 1):
			for r in range(-rings, rings + 1):
				var out := Vector2(across * (q + r * 0.5), across * 0.866 * r)
				if out.length() > rock.z * random.randf_range(0.9, 1.08):
					continue
				var away := out.distance_to(peak) / (rock.z * 1.25)
				var top := rock.w * (1.0 - away ** 1.5) + random.randf_range(-0.07, 0.07) * rock.w - 0.3
				top = maxf(snappedf(top, 0.45) + random.randf_range(-0.12, 0.12), random.randf_range(-0.5, 0.5))
				var column := Transform3D(Basis(Vector3.UP, PI / 6.0 + random.randf_range(-0.05, 0.05)), Vector3(rock.x + out.x, 0, rock.y + out.y))
				solid.column(column, across * 0.57, across * 0.56, minf(bed, -3.0) if out.length() > rock.z - across * 1.6 else -1.0, minf(0.6, top), 6, wet, top <= 0.6)
				if top > 0.6:
					solid.column(column, across * 0.56, across * 0.53, 0.6, top, 6, dark if random.randf() < 0.4 else _basalt, true)
		# Solid enough for boats and climbers as a wide foot and a narrower top.
		for part: Array in [[1.55, 0.35], [0.95, 0.72]]:
			boxes.append([Transform3D(Basis(Vector3.UP, 0.4), Vector3(rock.x + peak.x * part[1] * 0.6, (rock.w * part[1] + bed) * 0.5, rock.y + peak.y * part[1] * 0.6)),
				Vector3(rock.z * part[0], rock.w * part[1] - bed, rock.z * part[0])])
	_place(solid, null, null, boxes)


# --- Cable car ---------------------------------------------------------------------------------------------------

func _cable_car() -> void:
	var base: Transform3D = _map.places[&"cable_car_base"]
	var top: Transform3D = _map.places[&"cable_car_top"]
	var a := base * Vector3(0, 7.0, 12)
	var b := top * Vector3(0, 7.0, 10)
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var ahead := flat.normalized()
	var right := ahead.cross(Vector3.UP)
	# Pylons stand wherever there is free ground near the planned spot.
	var stops: Array[Vector3] = [a]
	for i in range(1, 7):
		var best := -1.0
		for shift: float in [0.0, 0.015, -0.015, 0.03, -0.03, 0.045, -0.045, 0.06, -0.06]:
			var t := i / 7.0 + shift
			var p := a + flat * t
			if _map.road_clearance(p.x, p.z) > 3.5 and not _map.is_built(p.x, p.z, 2.0):
				best = t
				break
		if best < 0.0:
			continue
		var p := a + flat * best
		stops.append(Vector3(p.x, maxf(_map.height(p.x, p.z) + 22.0, lerpf(a.y, b.y, best) + 8.0), p.z))
	stops.append(b)
	_clear_line(stops, right)
	var solid := MeshBatch.new()
	var glass := MeshBatch.new()
	var glow := MeshBatch.new()
	var boxes: Array[Array] = []
	_line = [PackedVector3Array(), PackedVector3Array()]
	for i in stops.size() - 1:
		for s in 12:
			var t := s / 12.0
			var p := _hang(stops[i], stops[i + 1], t)
			_line[0].append(p + right * 2.6)
			_line[1].append(p - right * 2.6)
	_line[0].append(b + right * 2.6)
	_line[1].append(b - right * 2.6)
	_line_length = 0.0
	for i in range(1, _line[0].size()):
		_line_length += _line[0][i].distance_to(_line[0][i - 1])
		for cable in _line:
			solid.rod(cable[i - 1], cable[i], 0.045, _dark, 4)
	for i in range(1, stops.size() - 1):
		var p := stops[i]
		var foot := _map.height(p.x, p.z)
		var xf := Transform3D(Basis(right, Vector3.UP, -ahead), Vector3(p.x, foot, p.z))
		var high := p.y - foot
		solid.column(xf, 1.5, 1.3, -3.0, 1.2, 8, _basalt, true)
		solid.column(xf, 0.75, 0.42, 1.2, high + 1.6, 9, _green, true)
		solid.box(xf, Vector3(-3.3, high + 0.55, -0.28), Vector3(3.3, high + 1.05, 0.28), _green, 63, 5.0)
		for x: float in [-2.6, 2.6]:
			solid.box(xf, Vector3(x - 0.12, high - 0.06, -1.3), Vector3(x + 0.12, high + 0.55, 1.3), _ochre, 63, 5.0)
		boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3(0, high * 0.5, 0)), Vector3(1.4, high, 1.4)])
		_glow_box(glow, xf, Vector3(-0.12, high + 1.6, -0.12), Vector3(0.12, high + 1.85, 0.12), Color(1, 0.12, 0.08), 0.5, 5.0)
	_station(solid, glass, glow, boxes, base, 24.0, ahead)
	_station(solid, glass, glow, boxes, top, 20.0, -ahead)
	_place(solid, glass, glow, boxes)
	var body_mesh := _cabin_mesh()
	for i in CABINS:
		var cabin := AnimatableBody3D.new()
		cabin.sync_to_physics = false
		cabin.collision_mask = 0
		cabin.set_meta(&"underfoot", &"metal")
		var node := MeshInstance3D.new()
		node.mesh = body_mesh
		cabin.add_child(node)
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.0, 2.4, 2.9)
		City._shape(cabin, shape, Transform3D(Basis.IDENTITY, Vector3(0, -3.2, 0)))
		add_child(cabin)
		_cabins.append(cabin)


## Open station: basalt side walls, a swept roof and the great wheel under it.
func _station(solid: MeshBatch, glass: MeshBatch, glow: MeshBatch, boxes: Array[Array], front: Transform3D, depth: float, out: Vector3) -> void:
	var half := 7.6
	_solid_box(solid, boxes, front, Vector3(-half - 1.2, -4.0, 0.6), Vector3(half + 1.2, 0.02, depth), MeshBatch.tint(Color(0.8, 0.82, 0.86), 13))
	for x: float in [-half, half]:
		_solid_box(solid, boxes, front, Vector3(x - 0.45, 0, 2.5), Vector3(x + 0.45, 3.1, depth - 1.5), _basalt)
		for i in 5:
			var z := lerpf(3.0, depth - 2.0, i / 4.0)
			solid.rod(front * Vector3(x, 3.1, z), front * Vector3(x * 0.96, 8.6, z), 0.17, _green, 7)
	# Roof: seven curved ribs, higher in the middle.
	var u := Vector2(9, 1)
	var w := Vector2(9, 0.6)
	var tiles := MeshBatch.tint(Color(0.72, 0.42, 0.28), 8)
	for i in 8:
		var a := lerpf(-1.0, 1.0, i / 8.0)
		var b := lerpf(-1.0, 1.0, (i + 1) / 8.0)
		var pa := Vector3(a * (half + 1.4), 8.6 + (1.0 - a * a) * 2.6, 0.0)
		var pb := Vector3(b * (half + 1.4), 8.6 + (1.0 - b * b) * 2.6, 0.0)
		var z0 := Vector3(0, 0, 0.8)
		var z1 := Vector3(0, 0, depth + 0.4)
		solid.quad(front * (pa + z1), front * (pb + z1), front * (pb + z0), front * (pa + z0), tiles, u, u, u, u)
		solid.quad(front * (pa + z0 - Vector3.UP * 0.2), front * (pb + z0 - Vector3.UP * 0.2), front * (pb + z1 - Vector3.UP * 0.2), front * (pa + z1 - Vector3.UP * 0.2), _pale, w, w, w, w)
		for z: Vector3 in [z0, z1]:
			solid.rod(front * (pa + z), front * (pb + z), 0.16, _green, 5)
	# Ticket hall across the front with doors either side.
	_solid_box(solid, boxes, front, Vector3(-3.6, 0, 3.0), Vector3(3.6, 3.0, 5.4), _pale)
	_pane(glass, front * Vector3(3.2, 0.9, 2.97), front * Vector3(-3.2, 0.9, 2.97), front * Vector3(-3.2, 2.6, 2.97), front * Vector3(3.2, 2.6, 2.97), 6.4, 1.7)
	solid.box(front, Vector3(-3.9, 3.0, 2.4), Vector3(3.9, 3.2, 5.7), _green, 63, 3.0)
	var hub := front * Vector3(0, 7.2, depth * 0.5)
	var wheel := Transform3D(Basis(out.cross(Vector3.UP), Vector3.UP, -out), hub)
	solid.column(wheel, 2.6, 2.6, -0.14, 0.14, 24, _ochre, true, 4.0)
	solid.column(wheel, 0.5, 0.5, -0.5, 1.6, 10, _dark, true, 4.0)
	for x: float in [-5.0, 0.0, 5.0]:
		_glow_box(glow, front, Vector3(x - 1.2, 8.35, 6.0), Vector3(x + 1.2, 8.45, 6.3), Color(1, 0.8, 0.55), 0.5, 4.5)


## A point on the sagging cable between two supports.
static func _hang(from: Vector3, to: Vector3, t: float) -> Vector3:
	return from.lerp(to, t) - Vector3.UP * sin(PI * t) * from.distance_to(to) * 0.028


## Raises the line, or adds a pylon where the ground is free, until cabins clear every hill and roof below it.
func _clear_line(stops: Array[Vector3], right: Vector3) -> void:
	const ROOM := 6.2  # cabins hang 4.4 m below the cable
	var roofs: Array[WorldMap.Lot] = []
	for lot in _map.lots:
		for i in stops.size() - 1:
			var nearest := Geometry3D.get_closest_point_to_segment(lot.transform.origin, stops[i], stops[i + 1])
			if Vector2(nearest.x - lot.transform.origin.x, nearest.z - lot.transform.origin.z).length() < 40.0:
				roofs.append(lot)
				break
	for attempt in 12:
		var worst := 0.0
		var span := -1
		var at := Vector3.ZERO
		for i in stops.size() - 1:
			for s in range(1, 24):
				var p := _hang(stops[i], stops[i + 1], s / 24.0)
				# Station platforms are meant to be close below the cable.
				if (i == 0 or i == stops.size() - 2) and minf(p.distance_to(stops[0]), p.distance_to(stops[-1])) < 16.0:
					continue
				for side: float in [-3.7, 0.0, 3.7]:
					var q := p + right * side
					var short := _top_of(q, roofs) + ROOM - p.y
					if short > worst:
						worst = short
						span = i
						at = p
		if span < 0:
			return
		if worst > 2.0 and stops.size() < 11 and _map.road_clearance(at.x, at.z) > 3.5 and not _map.is_built(at.x, at.z, 2.0) \
				and minf(at.distance_to(stops[span]), at.distance_to(stops[span + 1])) > 14.0:
			stops.insert(span + 1, at + Vector3.UP * (worst + 1.5))
			continue
		for i in [span, span + 1]:
			if i > 0 and i < stops.size() - 1:
				stops[i] += Vector3.UP * (worst + 0.3)
	push_warning("The cable car line still passes too close to something below it")


## Highest ground or roof at a point.
func _top_of(p: Vector3, roofs: Array[WorldMap.Lot]) -> float:
	var top := _map.height(p.x, p.z)
	for lot in roofs:
		var local := lot.transform.affine_inverse() * p
		if absf(local.x) < lot.width * 0.5 + 0.8 and local.z > -0.8 and local.z < lot.depth + 0.8:
			top = maxf(top, lot.transform.origin.y + lot.floors * 3.4 + 4.5)
	return top


func _cabin_mesh() -> ArrayMesh:
	var solid := MeshBatch.new()
	var glass := MeshBatch.new()
	var glow := MeshBatch.new()
	var one := Transform3D.IDENTITY
	var paint := MeshBatch.tint(Color(0.75, 0.36, 0.2), 11)
	solid.rod(Vector3(0, 0.1, 0), Vector3(0, -1.9, 0), 0.06, _dark, 6)
	solid.box(one, Vector3(-0.12, -0.1, -0.5), Vector3(0.12, 0.2, 0.5), _dark, 63, 5.0)
	solid.box(one, Vector3(-0.95, -4.4, -1.4), Vector3(0.95, -3.4, 1.4), paint, 63, 5.0)
	solid.box(one, Vector3(-1.0, -3.45, -1.45), Vector3(1.0, -3.35, 1.45), _pale, 63, 5.0)
	solid.box(one, Vector3(-1.0, -2.1, -1.45), Vector3(1.0, -1.95, 1.45), paint, 63, 5.0)
	solid.box(one, Vector3(-0.75, -1.95, -1.15), Vector3(0.75, -1.82, 1.15), _pale, 63, 5.0)
	for x: float in [-0.95, 0.87]:
		for z: float in [-1.4, -0.04, 1.32]:
			solid.box(one, Vector3(x, -3.4, z), Vector3(x + 0.08, -2.0, z + 0.08), _pale, 63, 5.0)
	for side: float in [-1.0, 1.0]:
		var a := Vector3(side * 0.9, -3.35, 1.36 * side)
		var b := Vector3(side * 0.9, -3.35, -1.36 * side)
		_pane(glass, a, b, b + Vector3.UP * 1.25, a + Vector3.UP * 1.25, 2.7, 1.25, 0.6)
		var c := Vector3(-0.9 * side, -3.35, 1.36 * side)
		var d := Vector3(0.9 * side, -3.35, 1.36 * side)
		_pane(glass, c, d, d + Vector3.UP * 1.25, c + Vector3.UP * 1.25, 1.8, 1.25, 0.6)
	_glow_box(glow, one, Vector3(-0.4, -2.14, -0.4), Vector3(0.4, -2.1, 0.4), Color(1, 0.8, 0.55), 0.4, 4.0)
	var mesh := ArrayMesh.new()
	solid.add_to(mesh, _city.materials.building)
	glass.add_to(mesh, _city.materials.glass)
	glow.add_to(mesh, _city.materials.glow)
	return mesh


func _cabin_at(distance: float) -> Transform3D:
	var back := distance > _line_length
	var cable := _line[1 if back else 0]
	var left := _line_length * 2.0 - distance if back else distance
	for i in range(1, cable.size()):
		var span := cable[i].distance_to(cable[i - 1])
		if left <= span or i == cable.size() - 1:
			var along := cable[i] - cable[i - 1]
			along.y = 0.0
			return Transform3D(Basis.looking_at(-along if back else along, Vector3.UP), cable[i - 1].lerp(cable[i], left / span))
		left -= span
	return Transform3D.IDENTITY


# --- Ashworks ----------------------------------------------------------------------------------------------------

## The road from A2 to A5 cuts through the plot in a hollow of its own: hall and stacks stand on one side of it, the separators on the
## other, and the pipes go over it.
func _power_station() -> void:
	var front: Transform3D = _map.places[&"power_station"]
	var solid := MeshBatch.new()
	var glass := MeshBatch.new()
	var glow := MeshBatch.new()
	var boxes: Array[Array] = []
	var silver := MeshBatch.tint(Color(0.70, 0.72, 0.72), 11)
	var sheet := MeshBatch.tint(Color(0.42, 0.52, 0.52), 8)
	_yard(solid, boxes, front, Rect2(-47, 1, 94, 72), _map.road_between("A2", "A5"))
	# Turbine hall: buttressed box with a long lantern along the ridge.
	_solid_box(solid, boxes, front, Vector3(-42, 0, 22), Vector3(2, 15, 42), sheet, 63 - 8)
	for i in 10:
		var x := -42.0 + i * 44.0 / 9.0
		for z: float in [21.0, 43.0]:
			_solid_box(solid, boxes, front, Vector3(x - 0.6, 0, z - 1.0), Vector3(x + 0.6, 12.0, z + 1.0), _basalt, 63 - 8)
	for z: float in [21.92, 42.08]:
		var flip := z < 32.0
		for i in 9:
			var x := -42.0 + (i + 0.5) * 44.0 / 9.0
			var a := Vector3(x + (1.6 if flip else -1.6), 3.0, z)
			var b := Vector3(x - (1.6 if flip else -1.6), 3.0, z)
			_pane(glass, front * a, front * b, front * (b + Vector3.UP * 8.0), front * (a + Vector3.UP * 8.0), 3.2, 3.2, 1.0)
	solid.box(front, Vector3(-43, 15, 21), Vector3(3, 15.8, 43), _concrete, 63, 9.0)
	_solid_box(solid, boxes, front, Vector3(-39, 15.8, 29), Vector3(-1, 18.6, 35), silver)
	# Three flared cooling stacks.
	var stacks: Array[Vector3] = [Vector3(-30, 0, 62), Vector3(-8, 0, 62), Vector3(14, 0, 62)]
	for stack in stacks:
		var hub := Transform3D(front.basis, front * stack)
		var rings := [[0.0, 8.4], [5.0, 7.5], [11.0, 6.5], [18.0, 5.7], [24.0, 5.5], [29.0, 5.9]]
		for i in rings.size() - 1:
			solid.column(hub, rings[i][1], rings[i + 1][1], rings[i][0], rings[i + 1][0], 20, _concrete, false)
			# The inside of the rim, seen from above.
		for i in 20:
			var a := TAU * i / 20.0
			var b := TAU * (i + 1) / 20.0
			var pa := Vector3(cos(a), 0, -sin(a))
			var pb := Vector3(cos(b), 0, -sin(b))
			var u := Vector2(9, 0.35)
			solid.quad(hub * (pb * 5.1 + Vector3.UP * 22), hub * (pa * 5.1 + Vector3.UP * 22), hub * (pa * 5.5 + Vector3.UP * 29), hub * (pb * 5.5 + Vector3.UP * 29), _dark, u, u, u, u)
			solid.quad(hub * (pa * 5.5 + Vector3.UP * 29), hub * (pa * 6.1 + Vector3.UP * 29), hub * (pb * 6.1 + Vector3.UP * 29), hub * (pb * 5.5 + Vector3.UP * 29), _concrete, u, u, u, u)
		solid.column(hub, 6.25, 6.25, 26.0, 26.8, 20, _ochre, false, 5.0)
		boxes.append([hub * Transform3D(Basis.IDENTITY, Vector3(0, 14, 0)), Vector3(12, 28, 12)])
		_plume(hub * Vector3(0, 26, 0), 15.0, 70.0)
	# Steam separators and the pipework that feeds the hall.
	for i in 5:
		var hub := Transform3D(front.basis, front * Vector3(16.5 + i * 6.8, 0, 7.5))
		solid.column(hub, 1.7, 1.7, 1.5, 11.0, 14, silver, false, 0.0)
		solid.column(hub, 1.7, 0.4, 11.0, 12.2, 14, silver, true, 5.0)
		solid.column(hub, 0.5, 1.7, 0.6, 1.5, 14, silver, false, 0.0)
		for leg in 4:
			var a := TAU * leg / 4.0 + 0.78
			solid.rod(hub * Vector3(cos(a) * 1.6, 0, sin(a) * 1.6), hub * Vector3(cos(a) * 1.6, 3.0, sin(a) * 1.6), 0.14, _dark, 5)
		boxes.append([hub * Transform3D(Basis.IDENTITY, Vector3(0, 6, 0)), Vector3(3.2, 12, 3.2)])
		solid.rod(hub * Vector3(0, 9.3, 1.6), hub * Vector3(0, 9.3, 6.5), 0.4, silver, 9)
	# Three lines lead over the road, above the wires along it, and turn into the hall between its buttresses.
	for lane in 3:
		var y := 9.3 + lane * 1.3
		var z := 14.0 + lane * 1.2
		var turn := -5.3 - lane * 4.9
		var colour := silver if lane != 1 else _rust
		solid.rod(front * Vector3(44.5, y, z), front * Vector3(turn, y, z), 0.42, colour, 10)
		solid.rod(front * Vector3(turn, y, z), front * Vector3(turn, y, 22.2), 0.42, colour, 10)
		for x: float in [turn, 44.5]:
			solid.box(front, Vector3(x - 0.5, y - 0.5, z - 0.5), Vector3(x + 0.5, y + 0.5, z + 0.5), silver, 63, 5.0)
	for x: float in [-13.5, -4.5, 21.5, 28.0, 34.5, 41.0]:
		for z: float in [12.9, 17.3]:
			_solid_box(solid, boxes, front, Vector3(x - 0.2, 0, z - 0.2), Vector3(x + 0.2, 13.0 if x in [-4.5, 21.5] else 12.5, z + 0.2), _green, 63 - 8)
		solid.box(front, Vector3(x - 0.25, 8.5, 12.9), Vector3(x + 0.25, 8.8, 17.3), _green, 63, 5.0)
	# Between two of the frames there is the road: a pair of lattice girders carries the pipes across it.
	for z: float in [12.9, 17.3]:
		for y: float in [8.65, 12.9]:
			solid.box(front, Vector3(-4.7, y - 0.15, z - 0.12), Vector3(21.7, y + 0.15, z + 0.12), _green, 63, 5.0)
		for i in 8:
			var x := -4.5 + i * 3.25
			solid.rod(front * Vector3(x, 8.65 if i % 2 else 12.9, z), front * Vector3(x + 3.25, 12.9 if i % 2 else 8.65, z), 0.09, _green, 5)
	for i in range(1, 8):
		solid.box(front, Vector3(-4.58 + i * 3.25, 8.6, 12.9), Vector3(-4.42 + i * 3.25, 8.7, 17.3), _green, 63, 5.0)
	# Wellhead line looping away from the hall and into the ground at the back.
	var path: Array[Vector3] = [Vector3(-42, 9.5, 38), Vector3(-45.5, 9.5, 38), Vector3(-45.5, 3, 46), Vector3(-45.5, 3, 71), Vector3(-45.5, -0.5, 71)]
	for i in path.size() - 1:
		solid.rod(front * path[i], front * path[i + 1], 0.42, silver, 10)
		if i:
			solid.box(front, path[i] - Vector3.ONE * 0.5, path[i] + Vector3.ONE * 0.5, silver, 63, 5.0)
	for i in 6:
		_glow_box(glow, front, Vector3(-40 + i * 8.0, 13.2, 20.6), Vector3(-39 + i * 8.0, 13.5, 20.9), Color(1, 0.7, 0.4), 0.3, 6.0)
	for stack in stacks:
		_glow_box(glow, front, stack + Vector3(-0.25, 29, 5.6), stack + Vector3(0.25, 29.5, 6.1), Color(1, 0.12, 0.08), 0.5, 5.0)
	_place(solid, glass, glow, boxes)


## A paved yard with a road through it. Beside the road it ends in walls that go down to the pavement, with a parapet where that is
## far enough to fall. `plot` in the space of front, x and z.
func _yard(solid: MeshBatch, boxes: Array[Array], front: Transform3D, plot: Rect2, road: int) -> void:
	var into := front.affine_inverse()
	var middle := PackedVector2Array()
	for point in _map.graph.roads[road].points:
		var at := into * point
		middle.append(Vector2(at.x, at.z))
	var corners := PackedVector2Array([plot.position, Vector2(plot.end.x, plot.position.y), plot.end, Vector2(plot.position.x, plot.end.y)])
	var paving := MeshBatch.new()
	var stone := MeshBatch.tint(Color(0.62, 0.62, 0.62), 12)
	var parts: Array[PackedVector2Array] = [corners]
	for lane in Geometry2D.offset_polyline(middle, _map.info[road].reach() + 0.5, Geometry2D.JOIN_MITER, Geometry2D.END_BUTT):
		var left: Array[PackedVector2Array] = []
		for part in parts:
			left.append_array(Geometry2D.clip_polygons(part, lane))
		parts = left
	for part in parts:
		var top := func(p: Vector2) -> Vector3: return front * Vector3(p.x, 0.06, p.y)
		var order := Geometry2D.triangulate_polygon(part)
		for i in range(0, order.size(), 3):
			var a: Vector3 = top.call(part[order[i]])
			var b: Vector3 = top.call(part[order[i + 1]])
			var c: Vector3 = top.call(part[order[i + 2]])
			if (b - a).cross(c - a).y < 0.0:
				var other := b
				b = c
				c = other
			paving.quad(a, b, c, c, stone, Vector2(3.06, 1), Vector2(3.06, 1), Vector2(3.06, 1), Vector2(3.06, 1))
		var turns := 1.0 if Geometry2D.is_polygon_clockwise(part) else -1.0
		for i in part.size():
			var from := part[i]
			var to := part[(i + 1) % part.size()]
			if turns < 0.0:
				var other := from
				from = to
				to = other
			var a: Vector3 = top.call(from)
			var b: Vector3 = top.call(to)
			var low_a := minf(_map.height(a.x, a.z) - 1.5, front.origin.y - 5.0)
			var low_b := minf(_map.height(b.x, b.z) - 1.5, front.origin.y - 5.0)
			var under := Vector2(0.4, 1)
			var over := Vector2(4.0, 1)
			paving.quad(Vector3(a.x, low_a, a.z), Vector3(b.x, low_b, b.z), b, a, stone, under, under, over, over)
			var half := (from + to) * 0.5
			var floor_there := _map.height(((a + b) * 0.5).x, ((a + b) * 0.5).z)
			if plot.grow(-0.2).has_point(half) and from.distance_to(to) > 0.3 and front.origin.y - floor_there > 0.45:
				var along := (to - from).normalized()
				var run := Transform3D(front.basis * Basis(Vector3(along.x, 0, along.y), Vector3.UP, Vector3(along.x, 0, along.y).cross(Vector3.UP)), (a + b) * 0.5)
				var long := from.distance_to(to) * 0.5 + 0.05
				_solid_box(solid, boxes, run, Vector3(-long, -0.1, -0.35), Vector3(long, 0.85, 0.06), _concrete)
	solid.merge(paving)
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.set_meta(&"underfoot", &"stone")
	var ground := ConcavePolygonShape3D.new()
	ground.set_faces(paving.faces())
	City._shape(body, ground, Transform3D.IDENTITY)
	add_child(body)


func _plume(at: Vector3, wide: float, high: float) -> void:
	var quad := MeshInstance3D.new()
	quad.mesh = _plume_mesh()
	quad.material_override = _steam
	quad.transform = Transform3D(Basis.from_scale(Vector3(wide, high, wide)), at)
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.custom_aabb = AABB(Vector3(-2, 0, -2), Vector3(4, 1, 4))
	add_child(quad)


static var _shared_plume: QuadMesh

func _plume_mesh() -> QuadMesh:
	if _shared_plume == null:
		_shared_plume = QuadMesh.new()
		_shared_plume.subdivide_depth = 8
	return _shared_plume


func _vents() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = _map.seed + 97
	var grates: Array[Transform3D] = []
	var tries := 0
	while grates.size() < 26 and tries < 4000:
		tries += 1
		var p := Vector2(random.randf_range(-840, 120), random.randf_range(-430, 560))
		var district := _map.district_at(Vector3(p.x, 0, p.y))
		if district != &"ashworks" and random.randf() < 0.75:
			continue
		var clear := _map.road_clearance(p.x, p.y)
		if clear < 0.8 or clear > 9.0 or _map.is_built(p.x, p.y, 1.5) or _map.coast_distance(p).x < 30.0:
			continue
		var at := _map.position_on_ground(p.x, p.y)
		grates.append(Transform3D(Basis(Vector3.UP, random.randf() * TAU), at))
		_plume(at, random.randf_range(1.6, 3.2), random.randf_range(5.0, 12.0))
	_scatter(&"grate", grates)


# --- Lighthouse and square ---------------------------------------------------------------------------------------

func _lighthouse() -> void:
	var front: Transform3D = _map.places[&"lighthouse"]
	var solid := MeshBatch.new()
	var glass := MeshBatch.new()
	var glow := MeshBatch.new()
	var boxes: Array[Array] = []
	var hub := Transform3D(front.basis, front * Vector3(0, 0, 18))
	_solid_box(solid, boxes, front, Vector3(-11, -6.0, 5.0), Vector3(11, 0.25, 29.5), _basalt)
	for i in 2:  # steps up to the terrace, before the keeper's door
		_solid_box(solid, boxes, front, Vector3(KeeperRoom.AT.x - 1.3, -1.0, 4.36 + i * 0.32), Vector3(KeeperRoom.AT.x + 1.3, -0.057 + i * 0.154, 5.0), _basalt)
	# Six-sided basalt shaft with a pale spiral band, a nod to the island's rock columns.
	var levels := 11
	for i in levels:
		var y0 := 0.25 + i * 2.6
		var turn := Transform3D(hub.basis * Basis(Vector3.UP, i * 0.0), hub.origin)
		var r0 := lerpf(4.4, 2.7, float(i) / levels)
		var r1 := lerpf(4.4, 2.7, (i + 1.0) / levels)
		solid.column(turn, r0, r1, y0, y0 + 2.6, 6, _pale if i % 11 >= 6 else _basalt, false)
		if i > 0:
			solid.column(turn, r0 + 0.16, r0 + 0.16, y0 - 0.14, y0 + 0.14, 6, _white, true, 5.0)
		var a := TAU * (i % 6 + 0.5) / 6.0
		var out := Vector3(cos(a), 0, -sin(a))
		var side := Vector3.UP.cross(out)
		var r := (r0 + r1) * 0.5 * cos(PI / 6.0) + 0.05
		var c := out * r + Vector3.UP * (y0 + 0.7)
		_pane(glass, hub * (c - side * 0.35), hub * (c + side * 0.35), hub * (c + side * 0.35 + Vector3.UP * 1.2), hub * (c - side * 0.35 + Vector3.UP * 1.2), 0.7, 1.2, 0.0)
	var y := 0.25 + levels * 2.6
	solid.column(hub, 3.9, 3.9, y, y + 0.4, 12, _white, true, 5.0)
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		var pa := Vector3(cos(a), 0, sin(a)) * 3.75
		var pb := Vector3(cos(b), 0, sin(b)) * 3.75
		solid.rod(hub * (pa + Vector3.UP * (y + 0.4)), hub * (pa + Vector3.UP * (y + 1.5)), 0.04, _green, 5)
		solid.rod(hub * (pa + Vector3.UP * (y + 1.5)), hub * (pb + Vector3.UP * (y + 1.5)), 0.045, _green, 5)
		solid.rod(hub * (pa * 0.54 + Vector3.UP * (y + 0.4)), hub * (pa * 0.54 + Vector3.UP * (y + 3.4)), 0.07, _green, 5)
	_glow_box(glow, hub, Vector3(-0.7, y + 1.0, -0.7), Vector3(0.7, y + 2.8, 0.7), Color(1, 0.86, 0.6), 0.6, 9.0)
	solid.column(hub, 2.5, 0.2, y + 3.4, y + 5.2, 12, MeshBatch.tint(Color(0.6, 0.28, 0.18), 11), false, 5.0)
	solid.column(hub, 2.5, 2.5, y + 3.3, y + 3.4, 12, _green, true, 5.0)
	solid.rod(hub * Vector3(0, y + 5.0, 0), hub * Vector3(0, y + 7.2, 0), 0.05, _dark, 5)
	boxes.append([hub * Transform3D(Basis.IDENTITY, Vector3(0, y * 0.5, 0)), Vector3(6.6, y, 6.6)])
	# Keeper's house beside it.
	var house := KeeperRoom.frame(_map)
	for piece in KeeperRoom.shell():
		solid.box(house, piece[0], piece[1], _pale, 63, 3.0)
	for gap: Vector2 in KeeperRoom.PANES:
		solid.box(house, Vector3(gap.x - 0.1, KeeperRoom.SILL - 0.09, -0.08), Vector3(gap.y + 0.1, KeeperRoom.SILL, 0.02), _white)
	solid.box(house, Vector3(KeeperRoom.DOOR.x - 0.12, KeeperRoom.HEAD, -0.05), Vector3(KeeperRoom.DOOR.y + 0.12, KeeperRoom.HEAD + 0.14, 0.02), _green)
	var parts := CityParts.new()
	parts.land = _map
	KeeperRoom.new().fit_out(parts, _map)
	_walk_in(parts)
	var slate := MeshBatch.tint(Color(1, 1, 1), 7)
	var u := Vector2(9, 1)
	solid.quad(front * Vector3(-10.9, 3.3, 6.6), front * Vector3(-10.9, 3.3, 14.9), front * Vector3(-7.85, 5.4, 14.9), front * Vector3(-7.85, 5.4, 6.6), slate, u, u, u, u)
	solid.quad(front * Vector3(-4.8, 3.3, 14.9), front * Vector3(-4.8, 3.3, 6.6), front * Vector3(-7.85, 5.4, 6.6), front * Vector3(-7.85, 5.4, 14.9), slate, u, u, u, u)
	for z: float in [7.0, 14.5]:
		var c := [Vector3(-10.5, 3.4, z), Vector3(-5.2, 3.4, z), Vector3(-7.85, 5.35, z)]
		solid.quad(front * (c[0] as Vector3), front * (c[1] as Vector3), front * (c[2] as Vector3), front * (c[2] as Vector3), _pale, u, u, u, u)
		solid.quad(front * (c[1] as Vector3), front * (c[0] as Vector3), front * (c[2] as Vector3), front * (c[2] as Vector3), _pale, u, u, u, u)
	_place(solid, glass, glow, boxes)
	_beam = Node3D.new()
	_beam.position = hub * Vector3(0, y + 1.9, 0)
	add_child(_beam)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.7
	cone.bottom_radius = 11.0
	cone.height = 170.0
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 28
	for side: float in [-1.0, 1.0]:
		var node := MeshInstance3D.new()
		node.mesh = cone
		node.material_override = _beam_material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.transform = Transform3D(Basis(Vector3.RIGHT, side * PI * 0.5), Vector3(0, 0, side * -86.0))
		_beam.add_child(node)
	_beam_light = SpotLight3D.new()
	_beam_light.spot_range = 220.0
	_beam_light.spot_angle = 7.0
	_beam_light.light_color = Color(1.0, 0.9, 0.7)
	_beam_light.rotation.x = -0.09
	_beam_light.visible = false
	_beam.add_child(_beam_light)


## Exchange Square: a stepped round terrace with a spiral of standing basalt columns around a pool.
func _square() -> void:
	var p := WorldMap.polar(464.0, 68.0)
	var high := -INF
	for i in 24:
		var q := p + Vector2.from_angle(TAU * i / 24.0) * 24.0
		high = maxf(high, _map.height(q.x, q.y))
	var hub := Transform3D(Basis.IDENTITY, Vector3(p.x, maxf(high, _map.height(p.x, p.y)) + 0.1, p.y))
	var solid := MeshBatch.new()
	var glow := MeshBatch.new()
	var boxes: Array[Array] = []
	var stone := MeshBatch.tint(Color(0.86, 0.86, 0.88), 13)
	for ring: Array in [[25.0, -6.0, 0.0], [21.0, 0.0, 0.16], [17.0, 0.16, 0.32]]:
		solid.column(hub, ring[0], ring[0], ring[1], ring[2], 48, stone, true, 2.0)
		var shape_size: float = ring[0] * 1.84
		boxes.append([hub * Transform3D(Basis.IDENTITY, Vector3(0, (ring[1] + ring[2]) * 0.5, 0)), Vector3(shape_size, ring[2] - ring[1], ring[0] * 0.8)])
		boxes.append([hub * Transform3D(Basis(Vector3.UP, PI / 3.0), Vector3(0, (ring[1] + ring[2]) * 0.5, 0)), Vector3(shape_size, ring[2] - ring[1], ring[0] * 0.8)])
		boxes.append([hub * Transform3D(Basis(Vector3.UP, -PI / 3.0), Vector3(0, (ring[1] + ring[2]) * 0.5, 0)), Vector3(shape_size, ring[2] - ring[1], ring[0] * 0.8)])
	solid.column(hub, 6.6, 6.6, 0.32, 0.78, 32, _basalt, true, 2.0)
	solid.column(hub, 6.0, 6.0, 0.7, 0.8, 32, MeshBatch.tint(Color(0.05, 0.13, 0.15), 11), true, 2.0)
	for i in 17:
		var a := i * 0.52
		var r := 2.0 + i * 0.52
		var tall := 9.5 - i * 0.48
		var at := Transform3D(Basis(Vector3.UP, i * 0.3), hub * Vector3(cos(a) * r, 0.3, sin(a) * r))
		solid.column(at, 0.62, 0.58, 0.0, tall, 6, _basalt, true, 2.0)
		boxes.append([at * Transform3D(Basis.IDENTITY, Vector3(0, tall * 0.5, 0)), Vector3(1.0, tall, 1.0)])
		_glow_box(glow, at, Vector3(-0.8, 0.02, -0.8), Vector3(0.8, 0.06, 0.8), Color(0.5, 0.85, 0.8), 0.1, 1.6)
	_place(solid, null, glow, boxes)
	var benches: Array[Transform3D] = []
	var palms: Array[Transform3D] = []
	var tables: Array[Transform3D] = []
	for i in 12:
		var a := TAU * i / 12.0
		var out := Vector3(cos(a), 0, sin(a))
		benches.append(Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), hub.origin + out * 15.2 + Vector3.UP * 0.32))
		if i % 2 == 0:
			var spot := hub.origin + Vector3(cos(a + 0.26), 0, sin(a + 0.26)) * 23.0
			palms.append(Transform3D(Basis(Vector3.UP, a), spot))
	var figs: Array[Transform3D] = []
	var shrubs: Array[Transform3D] = []
	for i in 34:
		var a := i * 2.399
		var r := 29.0 + (i * 13 % 23)
		var x := hub.origin.x + cos(a) * r
		var z := hub.origin.z + sin(a) * r
		# Leave the four walks clear.
		if absf(sin(a * 2.0 + 0.55)) < 0.3 or _map.road_clearance(x, z) < 2.0:
			continue
		(figs if i % 3 else shrubs).append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * (0.9 + (i % 5) * 0.09)), _map.position_on_ground(x, z)))
	_scatter(&"fig", figs, 0.2)
	_scatter(&"shrub", shrubs, 0.2)
	for i in 7:
		var a := 0.3 + i * 0.13
		var spot := hub.origin + Vector3(cos(a), 0, sin(a)) * (18.9 + (i % 2) * 0.2) + Vector3.UP * 0.16
		if i % 2 == 0:
			tables.append(Transform3D(Basis(Vector3.UP, a), spot))
	_scatter(&"bench", benches)
	_scatter(&"palm", palms, 0.2)
	_scatter(&"cafe", tables)
