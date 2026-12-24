class_name GreatBridge
extends Node3D
## The bridge between the islands: a suspension bridge with a stiffening truss, always there and always solid. The road itself belongs to
## the maps (see Crossing); this draws what carries it.

const TOWERS: Array[float] = [1298.0, 1918.0]  # x of each
const TOWER_HIGH := 128.0
const PIECE := 128.0  # metres of bridge in one mesh
const CABLE_OUT := 11.4  # from the middle of the road to the main cables
const TRUSS_OUT := 10.7
const TRUSS_DEEP := 5.2
const RAIL := 1.35
const ANCHORS: Array[float] = [874.0, 2346.0]
const SAG := 9.0  # of the cables in the side spans
const PANEL := 8.0
const HANGERS := 16.0

var map: WorldMap  # Port Maren, whose last road it is
var city: City
var lamps: Array[Transform3D] = []

var _strip: RoadBuilder.Strip
var _builder: RoadBuilder
var _steel := MeshBatch.tint(Color(0.30, 0.40, 0.40), 11)
var _light_steel := MeshBatch.tint(Color(0.44, 0.52, 0.50), 11)
var _dark := MeshBatch.tint(Color(0.24, 0.26, 0.27), 11)
var _stone := MeshBatch.tint(Color(0.62, 0.62, 0.60), 11)
var _body := StaticBody3D.new()


func _init(on: City) -> void:
	city = on
	map = on.map


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_builder = city._roads
	_strip = _builder.strips[-1]
	_body.collision_layer = 1
	_body.collision_mask = 0
	_body.set_meta(&"underfoot", &"tarmac")
	add_child(_body)
	lamps = _builder.lamps(_strip, 0, _strip.chunks.size())
	var first := 0
	for i in _strip.chunks.size():
		if i + 1 == _strip.chunks.size() or floorf(_strip.at[i + 1] / PIECE) != floorf(_strip.at[first] / PIECE):
			_piece(first, i + 1)
			first = i + 1
	for x in TOWERS:
		_tower(x)
	for end in 2:
		_anchorage(end)
	_posts()


## Height of the road at an x.
func road_level(x: float) -> float:
	var points := map.graph.roads[_strip.road].points
	var along := clampf((x - points[0].x) / (points[-1].x - points[0].x), 0.0, 1.0) * (points.size() - 1)
	var i := mini(int(along), points.size() - 2)
	return lerpf(points[i].y, points[i + 1].y, along - i)


## Height of the main cables at an x.
func cable_level(x: float) -> float:
	var middle := (TOWERS[0] + TOWERS[1]) * 0.5
	if x >= TOWERS[0] and x <= TOWERS[1]:
		var t := (x - middle) / (TOWERS[1] - middle)
		return lerpf(Crossing.DECK + 4.0, TOWER_HIGH, t * t)
	var end := 0 if x < middle else 1
	var t := clampf((x - ANCHORS[end]) / (TOWERS[end] - ANCHORS[end]), 0.0, 1.0)
	return lerpf(road_level(ANCHORS[end]) + 1.5, TOWER_HIGH, t) - SAG * 4.0 * t * (1.0 - t)


func is_on(at: Vector3) -> bool:
	return absf(at.z - Crossing.WEST.z) < 14.0 and at.x > Crossing.WEST.x + 8.0 and at.x < Crossing.EAST.x and absf(at.y - road_level(at.x)) < 12.0


func _piece(first: int, end: int) -> void:
	var origin := _strip.centre[first]
	var road := MeshBatch.new()
	_builder._road(_strip, first, end, origin, road, true)
	var frame := MeshBatch.new()
	var fine := MeshBatch.new()  # too thin to see from the shore
	var glow := MeshBatch.new()
	var out := _strip.out + _strip.pavement
	var one := Transform3D.IDENTITY
	for i in range(first, end):
		var a := _strip.centre[i] - origin
		var b := _strip.centre[i + 1] - origin
		var side := Vector3.BACK
		frame.quad(a + side * TRUSS_OUT + Vector3.DOWN * 0.75, a - side * TRUSS_OUT + Vector3.DOWN * 0.75, b - side * TRUSS_OUT + Vector3.DOWN * 0.75, b + side * TRUSS_OUT + Vector3.DOWN * 0.75, _dark)
		for s: float in [1.0, -1.0]:
			var edge := side * s * (out + 0.12)
			for y: float in [0.45, 0.85, RAIL]:
				fine.rod(a + edge + Vector3.UP * (y + _strip.rise), b + edge + Vector3.UP * (y + _strip.rise), 0.035 if y < RAIL else 0.06, _light_steel, 4)
			fine.box(Transform3D(Basis.IDENTITY, a + edge), Vector3(-0.05, 0, -0.05), Vector3(0.05, RAIL + _strip.rise, 0.05), _light_steel, 63 - 8)
			# The edge of the deck, and a wall nobody sees where the railing is.
			var p := a + side * s * (TRUSS_OUT + 0.25)
			var q := b + side * s * (TRUSS_OUT + 0.25)
			var skirt := [p + Vector3.DOWN * 0.8, q + Vector3.DOWN * 0.8, q + Vector3.UP * 0.12, p + Vector3.UP * 0.12]
			if s < 0.0:
				skirt = [skirt[1], skirt[0], skirt[3], skirt[2]]
			frame.quad(skirt[0], skirt[1], skirt[2], skirt[3], _steel)
			var ledge := [p + Vector3.UP * 0.12, q + Vector3.UP * 0.12, b + side * s * out + Vector3.UP * 0.12, a + side * s * out + Vector3.UP * 0.12]
			if s < 0.0:
				ledge.reverse()
			frame.quad(ledge[0], ledge[1], ledge[2], ledge[3], _steel)
			var run := b - a
			var wall := BoxShape3D.new()
			wall.size = Vector3(0.3, 3.0, run.length() + 0.05)
			_solid(wall, Transform3D(Basis.looking_at(run.normalized(), Vector3.UP), origin + (a + b) * 0.5 + side * s * (out + 0.2) + Vector3.UP * 1.0))
	# Truss panels, hangers and cables stand on a grid of their own.
	var from_x := origin.x
	var to_x := _strip.centre[end].x
	var x := ceilf(from_x / PANEL) * PANEL
	while x < to_x:
		var deck := road_level(x) - 0.8
		var next := road_level(x + PANEL) - 0.8
		var open := deck - TRUSS_DEEP - map.height(minf(x, WorldMap.HALF), Crossing.WEST.z) > 0.5 and x < ANCHORS[1] - 10.0
		if open:
			for s: float in [1.0, -1.0]:
				var top := Vector3(x, deck, Crossing.WEST.z + s * TRUSS_OUT) - origin
				var top_on := Vector3(x + PANEL, next, Crossing.WEST.z + s * TRUSS_OUT) - origin
				var foot := top + Vector3.DOWN * TRUSS_DEEP
				var foot_on := top_on + Vector3.DOWN * TRUSS_DEEP
				frame.rod(foot, foot_on, 0.36, _steel, 4)
				frame.rod(top, top_on, 0.3, _steel, 4)
				frame.rod(top, foot, 0.2, _steel, 4)
				var up := int(roundf(x / PANEL)) % 2 == 0
				frame.rod(foot if up else top, top_on if up else foot_on, 0.24, _steel, 4)
			var left := Vector3(x, deck - TRUSS_DEEP, Crossing.WEST.z - TRUSS_OUT) - origin
			frame.rod(left, left + Vector3(0, 0, TRUSS_OUT * 2.0), 0.26, _dark, 4)
			frame.rod(left, left + Vector3(PANEL, next - deck, TRUSS_OUT * 2.0), 0.16, _dark, 4)
		x += PANEL
	x = ceilf(from_x / HANGERS) * HANGERS
	while x < to_x:
		for s: float in [1.0, -1.0]:
			var here := Vector3(x, cable_level(x), Crossing.WEST.z + s * CABLE_OUT) - origin
			var there := Vector3(x + HANGERS, cable_level(x + HANGERS), Crossing.WEST.z + s * CABLE_OUT) - origin
			if x > ANCHORS[0] - 1.0 and x + HANGERS < ANCHORS[1] + 1.0:
				frame.rod(here, there, 0.42, _light_steel, 8)
				var deck := road_level(x) - origin.y
				if here.y > deck + 3.0 and TOWERS.all(func(t: float) -> bool: return absf(t - x) > 6.0):
					frame.rod(Vector3(here.x, deck - 0.6, here.z), here, 0.07, _light_steel, 4)
					frame.box(Transform3D(Basis.IDENTITY, Vector3(here.x, deck - 0.8, here.z)), Vector3(-0.3, -0.4, -0.9), Vector3(0.3, 0.4, 0.9), _steel)
				_light(glow, one.translated(here + Vector3.UP * 0.62), Vector3.ONE * 0.16, Color(1.0, 0.86, 0.62), 0.0, 5.0)
		x += HANGERS
	var mesh := ArrayMesh.new()
	road.add_to(mesh, city.materials.road)
	frame.add_to(mesh, city.materials.building)
	glow.add_to(mesh, city.materials.glow)
	_show(mesh, origin)
	var thin := ArrayMesh.new()
	fine.add_to(thin, city.materials.building)
	_show(thin, origin).visibility_range_end = 420.0
	var ground := ConcavePolygonShape3D.new()
	ground.set_faces(road.faces())
	_solid(ground, Transform3D(Basis.IDENTITY, origin))


## Two legs that lean together, tied by cross beams, on a pier with a fender round it.
func _tower(x: float) -> void:
	var origin := Vector3(x, 0, Crossing.WEST.z)
	var frame := MeshBatch.new()
	var glow := MeshBatch.new()
	var deck := road_level(x)
	var foot := 5.0
	for s: float in [1.0, -1.0]:
		var stages := [[foot, Vector3(3.9, 0, 3.0)], [deck + 12.0, Vector3(3.2, 0, 2.5)], [86.0, Vector3(2.7, 0, 2.2)], [TOWER_HIGH + 1.0, Vector3(2.2, 0, 1.9)]]
		for i in stages.size() - 1:
			var low: float = stages[i][0]
			var high: float = stages[i + 1][0]
			var half: Vector3 = stages[i][1]
			var at := Transform3D(Basis.IDENTITY, Vector3(0, 0, s * 12.9))
			frame.box(at, Vector3(-half.x, low, -half.z), Vector3(half.x, high, half.z), _steel, 63)
			for corner: float in [-1.0, 1.0]:  # ribs down the edges catch the light
				frame.box(at, Vector3(corner * half.x - 0.35, low, s * half.z - 0.2), Vector3(corner * half.x + 0.35, high, s * half.z + 0.25), _light_steel, 63 - 12)
			frame.box(at, Vector3(-half.x - 0.35, high - 1.4, -half.z - 0.35), Vector3(half.x + 0.35, high, half.z + 0.35), _light_steel, 63)
		var leg := BoxShape3D.new()
		leg.size = Vector3(7.8, TOWER_HIGH, 6.0)
		_solid(leg, Transform3D(Basis.IDENTITY, origin + Vector3(0, TOWER_HIGH * 0.5, s * 12.9)))
		frame.box(Transform3D(Basis.IDENTITY, Vector3(0, TOWER_HIGH + 1.0, s * CABLE_OUT)), Vector3(-2.6, 0, -1.2), Vector3(2.6, 1.6, 1.2), _dark)
		_light(glow, Transform3D(Basis.IDENTITY, Vector3(0, TOWER_HIGH + 3.2, s * 12.9)), Vector3(0.4, 0.5, 0.4), Color(1.0, 0.08, 0.04), 1.5, 9.0)
		frame.box(Transform3D(Basis.IDENTITY, Vector3(0, TOWER_HIGH + 1.0, s * 12.9)), Vector3(-0.12, 0, -0.12), Vector3(0.12, 2.3, 0.12), _dark)
	for beam: Array in [[deck - 9.5, 4.0, 2.6], [deck + 20.0, 4.5, 2.2], [86.0, 4.0, 2.0], [TOWER_HIGH - 7.0, 6.0, 1.8]]:
		frame.box(Transform3D(Basis.IDENTITY, Vector3(0, beam[0], 0)), Vector3(-beam[2], 0, -11.0), Vector3(beam[2], beam[1], 11.0), _steel)
		frame.box(Transform3D(Basis.IDENTITY, Vector3(0, beam[0], 0)), Vector3(-beam[2] - 0.25, beam[1] - 0.6, -11.0), Vector3(beam[2] + 0.25, beam[1], 11.0), _light_steel)
	for s: float in [1.0, -1.0]:
		frame.rod(Vector3(0, deck + 25.0, -10.4 * s), Vector3(0, 86.0, 10.4 * s), 0.9, _steel, 6)
	frame.box(Transform3D.IDENTITY, Vector3(-9, -40, -21), Vector3(9, 2.2, 21), _stone, 63, 0.0)
	frame.box(Transform3D.IDENTITY, Vector3(-6.5, 2.2, -18.5), Vector3(6.5, foot, 18.5), _stone, 63 - 8)
	for s: float in [1.0, -1.0]:
		frame.column(Transform3D(Basis.IDENTITY, Vector3(0, -40, s * 21)), 9.0, 9.0, 0.0, 42.2, 18, _stone)
		_light(glow, Transform3D(Basis.IDENTITY, Vector3(0, 4.2, s * 27.0)), Vector3.ONE * 0.3, Color(0.15, 1.0, 0.45) if s > 0.0 else Color(1.0, 0.12, 0.08), 1.0, 7.0)
		frame.box(Transform3D(Basis.IDENTITY, Vector3(0, 2.2, s * 27.0)), Vector3(-0.1, 0, -0.1), Vector3(0.1, 1.9, 0.1), _dark)
		var nose := CylinderShape3D.new()
		nose.radius = 9.0
		nose.height = 42.2
		_solid(nose, Transform3D(Basis.IDENTITY, origin + Vector3(0, -18.9, s * 21)))
	var pier := BoxShape3D.new()
	pier.size = Vector3(18, 42.2, 42)
	_solid(pier, Transform3D(Basis.IDENTITY, origin + Vector3(0, -18.9, 0)))
	var mesh := ArrayMesh.new()
	frame.add_to(mesh, city.materials.building)
	glow.add_to(mesh, city.materials.glow)
	_show(mesh, origin)


## Where the cables go into the ground, and the wall that carries the end of the deck.
func _anchorage(end: int) -> void:
	var x := ANCHORS[end]
	var inland := -1.0 if end == 0 else 1.0
	var level := road_level(x)
	var origin := Vector3(x, 0, Crossing.WEST.z)
	var frame := MeshBatch.new()
	for s: float in [1.0, -1.0]:
		var from := Vector3(minf(0.0, inland * 15.0) - 3.0, -4.0, s * CABLE_OUT - 1.4 + s * 0.4)
		var to := Vector3(maxf(0.0, inland * 15.0) + 3.0, level + 2.6, s * CABLE_OUT + 1.4 + s * 0.4)
		frame.box(Transform3D.IDENTITY, from, to, _stone)
		frame.box(Transform3D.IDENTITY, Vector3(from.x - 0.3, to.y - 0.5, from.z - 0.3), Vector3(to.x + 0.3, to.y + 0.1, to.z + 0.3), _light_steel)
		var block := BoxShape3D.new()
		block.size = to - from
		_solid(block, Transform3D(Basis.IDENTITY, origin + (from + to) * 0.5))
	var reach := inland * absf(x - (Crossing.WEST.x + 14.0 if end == 0 else Crossing.EAST.x - 3.0))
	var steps := maxi(ceili(absf(reach) / 6.0), 1)
	for i in steps:  # solid under the last metres of road, following its slope
		var a := reach * i / steps
		var b := reach * (i + 1) / steps
		var under := minf(road_level(x + a), road_level(x + b)) - 0.55
		var low := Vector3(minf(a, b), -4.0, -TRUSS_OUT)
		var high := Vector3(maxf(a, b), under, TRUSS_OUT)
		frame.box(Transform3D.IDENTITY, low, high, _stone, 63 - 4)
	var mesh := ArrayMesh.new()
	frame.add_to(mesh, city.materials.building)
	_show(mesh, origin)


func _posts() -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = city.props.meshes[&"lamp"]
	many.instance_count = lamps.size()
	for i in lamps.size():
		many.set_instance_transform(i, Transform3D(lamps[i].basis, lamps[i].origin - Crossing.WEST))
		many.set_instance_color(i, Color.WHITE)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.position = Crossing.WEST
	add_child(node)
	city.lamps.append_array(lamps)


func _light(glow: MeshBatch, xf: Transform3D, half: Vector3, colour: Color, day: float, dark: float) -> void:
	var from := glow.points.size()
	glow.box(xf, -half, half, colour)
	for i in range(from, glow.points.size()):
		glow.uvs[i] = Vector2(day, dark)


func _show(mesh: ArrayMesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	add_child(node)
	return node


func _solid(shape: Shape3D, at: Transform3D) -> void:
	var owner := _body.create_shape_owner(_body)
	_body.shape_owner_set_transform(owner, at)
	_body.shape_owner_add_shape(owner, shape)
