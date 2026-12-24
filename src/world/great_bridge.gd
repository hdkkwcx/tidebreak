class_name GreatBridge
extends Node3D
## The bridge between the islands: two towers like bundles of basalt columns, each holding the deck by a fan of stays. Always there and
## always solid. The road itself belongs to the maps (see Crossing); this draws what carries it.

const TOWERS: Array[float] = [1298.0, 1918.0]  # x of each
const TOWER_HIGH := 128.0
const PIECE := 128.0  # metres of bridge in one mesh
const STAY_OUT := 11.4  # from the middle of the road to where the stays hold the deck
const TRUSS_OUT := 10.7
const TRUSS_DEEP := 5.2
const RAIL := 1.35
const ANCHORS: Array[float] = [874.0, 2346.0]
const PANEL := 8.0
const STAYS := 14  # to each side of a tower

var map: WorldMap  # Port Maren, whose last road it is
var city: City
var lamps: Array[Transform3D] = []

var _strip: RoadBuilder.Strip
var _climb: Ladder
var _builder: RoadBuilder
var _steel := MeshBatch.tint(Color(0.30, 0.40, 0.40), 11)
var _light_steel := MeshBatch.tint(Color(0.44, 0.52, 0.50), 11)
var _dark := MeshBatch.tint(Color(0.24, 0.26, 0.27), 11)
var _stone := MeshBatch.tint(Color(0.62, 0.62, 0.60), 11)
var _basalt := MeshBatch.tint(Color(0.8, 0.92, 1.15) * 2.0, 16)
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
	_ladder()
	add_child(Ships.new(city.materials))


## Height of the road at an x.
func road_level(x: float) -> float:
	var points := map.graph.roads[_strip.road].points
	var along := clampf((x - points[0].x) / (points[-1].x - points[0].x), 0.0, 1.0) * (points.size() - 1)
	var i := mini(int(along), points.size() - 2)
	return lerpf(points[i].y, points[i + 1].y, along - i)


func is_on(at: Vector3) -> bool:
	return absf(at.z - Crossing.WEST.z) < 14.0 and at.x > Crossing.WEST.x + 8.0 and at.x < Crossing.EAST.x and absf(at.y - road_level(at.x)) < 12.0


func _piece(first: int, end: int) -> void:
	var origin := _strip.centre[first]
	var road := MeshBatch.new()
	_builder._road(_strip, first, end, origin, road, true)
	var frame := MeshBatch.new()
	var fine := MeshBatch.new()  # too thin to see from the shore
	var out := _strip.out + _strip.pavement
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
	var mesh := ArrayMesh.new()
	road.add_to(mesh, city.materials.road)
	frame.add_to(mesh, city.materials.building)
	_show(mesh, origin)
	var thin := ArrayMesh.new()
	fine.add_to(thin, city.materials.building)
	_show(thin, origin).visibility_range_end = 420.0
	var ground := ConcavePolygonShape3D.new()
	ground.set_faces(road.faces())
	_solid(ground, Transform3D(Basis.IDENTITY, origin))


## Two bundles of six-sided columns, one each side of the road, tied under the deck and high above it, on a pier with rounded ends.
## The columns end at different heights, like the rock both islands are made of.
func _tower(x: float) -> void:
	var origin := Vector3(x, 0, Crossing.WEST.z)
	var frame := MeshBatch.new()
	var glow := MeshBatch.new()
	var deck := road_level(x)
	var random := RandomNumberGenerator.new()
	random.seed = int(x)
	var foot := 5.0
	for s: float in [1.0, -1.0]:
		var hub := Vector3(0, 0, s * 14.4)
		# [along the road, across it, share of the height]
		for column: Array in [[0.0, 0.0, 1.0], [2.5, 1.45, 0.93], [-2.5, 1.45, 0.9], [0.0, 2.9, 0.8], [2.5, -1.45, 0.86], [-2.5, -1.45, 0.83], [5.0, 0.0, 0.62], [-5.0, 0.0, 0.57],
				[5.0, 2.9, 0.46], [-5.0, 2.9, 0.5], [2.5, 4.35, 0.52], [-2.5, 4.35, 0.42], [0.0, 5.8, 0.33]]:
			var high: float = foot + (TOWER_HIGH - foot) * column[2]
			var at := Transform3D(Basis.IDENTITY, hub + Vector3(column[0], 0, column[1] * s))
			var shade := random.randf_range(0.86, 1.12)
			frame.column(at, 1.62, 1.5, 0.0, high, 6, Color(_basalt.r * shade, _basalt.g * shade, _basalt.b * shade, _basalt.a), true)
			for ring in int(high / 24.0):  # joints, as such columns have
				var y := 20.0 + ring * 24.0 + random.randf() * 6.0
				if y < high - 4.0:
					frame.column(at, 1.68, 1.68, y, y + 0.35, 6, _dark, true)
		var trunk := BoxShape3D.new()
		trunk.size = Vector3(8.0, TOWER_HIGH, 5.6)
		_solid(trunk, Transform3D(Basis.IDENTITY, origin + hub + Vector3(0, TOWER_HIGH * 0.5, s * 0.6)))
		frame.box(Transform3D(Basis.IDENTITY, hub), Vector3(-0.12, TOWER_HIGH, -0.12), Vector3(0.12, TOWER_HIGH + 3.4, 0.12), _dark)
		_light(glow, Transform3D(Basis.IDENTITY, hub + Vector3(0, TOWER_HIGH + 3.6, 0)), Vector3(0.4, 0.5, 0.4), Color(1.0, 0.08, 0.04), 1.5, 9.0)
		for low: float in [deck + 4.0, deck + 30.0, deck + 56.0]:  # washes of light up the columns
			_light(glow, Transform3D(Basis.IDENTITY, hub + Vector3(0, low, -s * 2.75)), Vector3(1.4, 0.1, 0.12), Color(1.0, 0.78, 0.5), 0.0, 4.0)
		# The fan: long stays from high on the tower, short ones from lower down.
		for way: float in [1.0, -1.0]:
			for i in STAYS:
				var share := (i + 1.0) / STAYS
				var out := 26.0 + share * 268.0
				var end := Vector3(way * out, road_level(x + way * out) - 0.55, s * STAY_OUT)
				var head := hub + Vector3(way * 1.2, lerpf(74.0, TOWER_HIGH - 4.0, share), -s * 1.2)
				frame.rod(head, end, 0.13, _light_steel, 5)
				frame.box(Transform3D(Basis.IDENTITY, end), Vector3(-0.35, -0.5, -0.9), Vector3(0.35, 0.55, 0.9), _steel)
				frame.box(Transform3D(Basis.IDENTITY, head), Vector3(-0.3, -0.35, -0.3), Vector3(0.3, 0.35, 0.3), _dark)
				if i % 2 == 1:
					_light(glow, Transform3D(Basis.IDENTITY, end + Vector3.UP * 0.75), Vector3.ONE * 0.13, Color(1.0, 0.86, 0.62), 0.0, 5.0)
	for beam: Array in [[deck - 9.0, 3.6, 3.0], [92.0, 3.0, 1.9], [TOWER_HIGH * 0.86 - 4.0, 2.4, 1.6]]:
		frame.box(Transform3D(Basis.IDENTITY, Vector3(0, beam[0], 0)), Vector3(-beam[2], 0, -13.4), Vector3(beam[2], beam[1], 13.4), _stone)
		frame.box(Transform3D(Basis.IDENTITY, Vector3(0, beam[0], 0)), Vector3(-beam[2] - 0.3, beam[1] - 0.5, -13.4), Vector3(beam[2] + 0.3, beam[1], 13.4), _light_steel)
	frame.box(Transform3D.IDENTITY, Vector3(-9, -40, -23), Vector3(9, 2.2, 23), _stone, 63, 0.0)
	frame.box(Transform3D.IDENTITY, Vector3(-7.4, 2.2, -21.8), Vector3(7.4, foot, 21.8), _stone, 63 - 8)
	for s: float in [1.0, -1.0]:
		frame.column(Transform3D(Basis.IDENTITY, Vector3(0, -40, s * 23)), 9.0, 9.0, 0.0, 42.2, 18, _stone)
		_light(glow, Transform3D(Basis.IDENTITY, Vector3(0, 4.2, s * 29.0)), Vector3.ONE * 0.3, Color(0.15, 1.0, 0.45) if s > 0.0 else Color(1.0, 0.12, 0.08), 1.0, 7.0)
		frame.box(Transform3D(Basis.IDENTITY, Vector3(0, 2.2, s * 29.0)), Vector3(-0.1, 0, -0.1), Vector3(0.1, 1.9, 0.1), _dark)
		var nose := CylinderShape3D.new()
		nose.radius = 9.0
		nose.height = 42.2
		_solid(nose, Transform3D(Basis.IDENTITY, origin + Vector3(0, -18.9, s * 23)))
	var pier := BoxShape3D.new()
	pier.size = Vector3(18, 42.2, 46)
	_solid(pier, Transform3D(Basis.IDENTITY, origin + Vector3(0, -18.9, 0)))
	var mesh := ArrayMesh.new()
	frame.add_to(mesh, city.materials.building)
	glow.add_to(mesh, city.materials.glow)
	_show(mesh, origin)


## The end of the bridge: a pillar each side and the wall that carries the last metres of road.
func _anchorage(end: int) -> void:
	var x := ANCHORS[end]
	var inland := -1.0 if end == 0 else 1.0
	var level := road_level(x)
	var origin := Vector3(x, 0, Crossing.WEST.z)
	var frame := MeshBatch.new()
	for s: float in [1.0, -1.0]:
		var from := Vector3(minf(0.0, inland * 15.0) - 3.0, -4.0, s * STAY_OUT - 1.4 + s * 0.4)
		var to := Vector3(maxf(0.0, inland * 15.0) + 3.0, level + 2.6, s * STAY_OUT + 1.4 + s * 0.4)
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


## A service ladder up the first tower, and a platform with a railing round the top of it.
func _ladder() -> void:
	var x := TOWERS[0]
	var deck := road_level(x) + _strip.rise
	var foot := Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), Vector3(x + 2.9, deck + 0.02, Crossing.WEST.z + 9.15))
	var top := Vector3(x + 2.9, TOWER_HIGH + 0.35, Crossing.WEST.z + 11.7)
	_climb = Ladder.stand(foot, TOWER_HIGH + 0.3 - deck, top)
	var frame := MeshBatch.new()
	_climb.draw(frame, _light_steel, foot.origin)
	var hub := Vector3(x, TOWER_HIGH, Crossing.WEST.z + 14.4) - foot.origin
	for i in range(1, int(_climb.high / 4.5)):  # the outer columns end one by one, the middle one goes all the way
		for side: float in [-0.24, 0.24]:
			frame.rod(Vector3(-0.42, i * 4.5, side), hub * Vector3(1, 0, 1) + Vector3(0, i * 4.5, 0), 0.035, _light_steel, 4)
	var at := Transform3D(Basis.IDENTITY, hub)
	frame.box(at, Vector3(-3.4, 0.0, -3.5), Vector3(3.9, 0.3, 3.4), _dark)
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(7.3, 0.3, 6.9)
	_solid(floor_shape, Transform3D(Basis.IDENTITY, foot.origin + hub + Vector3(0.25, 0.15, -0.05)))
	for side: Array in [[Vector3(-3.4, 0, 3.4), Vector3(3.9, 0, 3.4)], [Vector3(-3.4, 0, -3.5), Vector3(-3.4, 0, 3.4)], [Vector3(3.9, 0, 3.4), Vector3(3.9, 0, -3.5)], [Vector3(-3.4, 0, -3.5), Vector3(2.3, 0, -3.5)]]:
		for y: float in [0.75, 1.3]:
			frame.rod(hub + side[0] + Vector3.UP * y, hub + side[1] + Vector3.UP * y, 0.035, _light_steel, 4)
		var run: Vector3 = side[1] - side[0]
		for k in 5:
			var post: Vector3 = hub + side[0] + run * k / 4.0
			frame.rod(post, post + Vector3.UP * 1.3, 0.03, _light_steel, 4)
		var rail := BoxShape3D.new()
		rail.size = Vector3(maxf(absf(run.x), 0.1), 1.2, maxf(absf(run.z), 0.1))
		_solid(rail, Transform3D(Basis.IDENTITY, foot.origin + hub + (side[0] + side[1]) * 0.5 + Vector3.UP * 0.9))
	var mesh := ArrayMesh.new()
	frame.add_to(mesh, city.materials.building)
	_show(mesh, foot.origin).visibility_range_end = 900.0


func _exit_tree() -> void:
	Ladder.all.erase(_climb)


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
