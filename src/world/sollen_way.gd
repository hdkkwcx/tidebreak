class_name SollenWay
extends Node3D
## The road over the sea from Long Acre to Sollen, on piers high enough for boats. No chart shows it, and no traffic uses it. Always there
## and always solid once Skelmar is. As with the great bridge, both islands hold it as their last road, see Crossing and Atlas.add().

const DECK := 10.5
const PIECE := 24  # segments in one mesh

var map: WorldMap  # Skelmar
var road := -1  # among Skelmar's

var _city: City
var _body := StaticBody3D.new()


static func gate() -> Vector3:
	var p := SollenMap.at(SollenMap.GATE)
	return Vector3(p.x, SollenMap.LEVEL, p.y)


## For Skelmar, once its lots are settled, and before Crossing.join_east(): the great bridge has to stay its last road.
static func join_west(map: WorldMap) -> void:
	_lay(map, map.names["A3"], map.graph.add_junction(gate()), false)


## For Sollen, whose first junction is the gate.
static func join_east(map: WorldMap, skelmar: WorldMap) -> void:
	_lay(map, map.graph.add_junction(skelmar.graph.junctions[skelmar.names["A3"]]), 0, true)


static func _lay(map: WorldMap, a: int, b: int, afar: bool) -> void:
	var from := map.graph.junctions[a]
	var to := map.graph.junctions[b]
	var count := roundi(Vector2(to.x - from.x, to.z - from.z).length() / WorldMap.STEP)
	var line := PackedVector3Array()
	for i in count + 1:
		line.append(from.lerp(to, float(i) / count))
	var r := map.add_road(&"coast", a, b, line, DECK, 150.0)
	map.graph.roads[r].district = &"sound"
	map.info[r].apart = true
	map.measure_junction(b if afar else a)
	map.measure_junction(a if afar else b)
	map._grade_deck(r)
	map.clear_under(r)
	map.reserve(Vector2(from.x, from.z), Vector2(to.x, to.z), map.info[r].reach() + 3.0)


static func of(city: City) -> SollenWay:
	var way := SollenWay.new()
	way._city = city
	way.map = city.map
	way.road = city.map.graph.roads.size() - 2
	return way


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_body.collision_layer = 1
	_body.collision_mask = 0
	_body.set_meta(&"underfoot", &"tarmac")
	add_child(_body)
	var strip := _city._roads.strips[road]
	var count := strip.centre.size() - 1
	for first in range(0, count, PIECE):
		_piece(strip, first, mini(first + PIECE, count))
	_warning(strip)


func _piece(strip: RoadBuilder.Strip, first: int, end: int) -> void:
	var origin := strip.centre[first]
	var tarmac := MeshBatch.new()
	_city._roads._road(strip, first, end, origin, tarmac, true)
	var stone := MeshBatch.new()
	var faces := PackedVector3Array()
	var boxes: Array[Array] = []
	Viaduct.draw(stone, faces, boxes, map, strip, first, end, origin)
	faces.append_array(tarmac.faces())
	var mesh := ArrayMesh.new()
	tarmac.add_to(mesh, _city.materials.road)
	stone.add_to(mesh, _city.materials.building)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = origin
	add_child(node)
	var ground := ConcavePolygonShape3D.new()
	ground.set_faces(faces)
	City._shape(_body, ground, Transform3D(Basis.IDENTITY, origin))
	for box: Array in boxes:
		var shape := BoxShape3D.new()
		shape.size = box[1]
		City._shape(_body, shape, Transform3D(Basis.IDENTITY, origin) * (box[0] as Transform3D))


## A board where the road leaves Long Acre, which says less than it could.
func _warning(strip: RoadBuilder.Strip) -> void:
	var i := 7
	var ahead := (strip.centre[i + 1] - strip.centre[i]).normalized()
	var post := Node3D.new()
	post.transform = Transform3D(Basis.looking_at(ahead), strip.centre[i] + strip.right[i] * (strip.out + 0.9))
	add_child(post)
	var batch := MeshBatch.new()
	for x: float in [-1.1, 1.1]:
		batch.rod(Vector3(x, -1.5, 0), Vector3(x, 2.7, 0), 0.05, SiteKit.paint(SiteKit.STEEL), 6)
	batch.box(Transform3D.IDENTITY, Vector3(-1.4, 1.1, -0.03), Vector3(1.4, 2.7, 0.03), SiteKit.paint(Color(0.86, 0.85, 0.80)))
	batch.box(Transform3D.IDENTITY, Vector3(-1.4, 2.25, 0.03), Vector3(1.4, 2.7, 0.045), SiteKit.paint(Color(0.58, 0.14, 0.10)))
	var mesh := ArrayMesh.new()
	batch.add_to(mesh, _city.materials.building)
	var board := MeshInstance3D.new()
	board.mesh = mesh
	board.visibility_range_end = 260.0
	post.add_child(board)
	for row: Array in [["NO WAY THROUGH", 2.47, 0.0040, Color(0.95, 0.94, 0.90)], ["SURVEY OF THE SEA BED", 1.95, 0.0034, Color(0.12, 0.13, 0.13)], ["There is nothing to see.", 1.50, 0.0030, Color(0.12, 0.13, 0.13)]]:
		var words := Label3D.new()
		words.text = row[0]
		words.font = UiStyle.strong()
		words.font_size = 64
		words.outline_size = 0
		words.pixel_size = row[2]
		words.modulate = row[3]
		words.double_sided = false
		words.position = Vector3(0, row[1], 0.05)
		words.visibility_range_end = 90.0
		post.add_child(words)


## Height of the road at an x.
func road_level(x: float) -> float:
	var points := map.graph.roads[road].points
	var along := clampf((x - points[0].x) / (points[-1].x - points[0].x), 0.0, 1.0) * (points.size() - 1)
	var i := mini(int(along), points.size() - 2)
	return lerpf(points[i].y, points[i + 1].y, along - i)


func is_on(at: Vector3) -> bool:
	var points := map.graph.roads[road].points
	return at.x > points[0].x + 8.0 and at.x < points[-1].x and absf(at.z - lerpf(points[0].z, points[-1].z, (at.x - points[0].x) / (points[-1].x - points[0].x))) < 9.0 and absf(at.y - road_level(at.x)) < 9.0
