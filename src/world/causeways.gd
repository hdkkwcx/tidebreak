class_name Causeways
extends Node3D
## Raises and lowers the sea in Saltmarsh, keeps traffic off the causeways in time, and tells her so at both ends of each.

const SHUT_AT := 0.25  # metres of water still to come before the road is wet
const NAME := "MARSH CAUSEWAY"

var game: Game
var city: SkelmarCity
var closed := false

var _roads: Array[int] = []  # among those of the whole world
var _boards: Array[Label3D] = []
var _lamps: Array[MeshInstance3D] = []
var _wait := 0.0
var _on := StandardMaterial3D.new()
var _off := StandardMaterial3D.new()


static func create(on: SkelmarCity, of: Game) -> Causeways:
	var it := Causeways.new()
	it.city = on
	it.game = of
	return it


func _ready() -> void:
	_off.albedo_color = Color(0.25, 0.05, 0.04)
	_on.albedo_color = Color(1.0, 0.2, 0.1)
	_on.emission_enabled = true
	_on.emission = Color(1.0, 0.16, 0.06)
	_on.emission_energy_multiplier = 5.0
	var map := city.map
	for way in Saltmarsh.CAUSEWAYS:
		var r := map.road_between(way[0], way[1])
		var road := map.graph.roads[r]
		_roads.append(game.graph.nearest_road(road.points[road.points.size() / 2]).road)
		for end in 2:
			var forward := end == 0
			_sign(map.frontage(r, 1.0 if forward else -1.0, 24.0 if forward else road.length - 24.0), map.graph.lane_transform(r, forward, 0, 24.0).basis)
	_physics_process(1.0)


## A board on two posts that faces whoever is about to drive on, with two lamps on top.
func _sign(edge: Transform3D, driving: Basis) -> void:
	var post := Node3D.new()
	add_child(post)
	post.global_transform = Transform3D(Basis.looking_at(-driving.z * Vector3(1, 0, 1)), edge.origin + edge.basis.z * 1.2)
	var batch := MeshBatch.new()
	for x: float in [-1.0, 1.0]:
		batch.rod(Vector3(x, -2.0, 0), Vector3(x, 3.0, 0), 0.06, SiteKit.paint(SiteKit.STEEL), 6)
	batch.box(Transform3D.IDENTITY, Vector3(-1.35, 1.3, -0.04), Vector3(1.35, 2.9, 0.04), SiteKit.paint(Color(0.88, 0.70, 0.18)))
	batch.box(Transform3D.IDENTITY, Vector3(-1.27, 1.38, 0.03), Vector3(1.27, 2.82, 0.05), SiteKit.paint(Color(0.10, 0.10, 0.10)))
	var mesh := ArrayMesh.new()
	batch.add_to(mesh, city.materials.building)
	var look := MeshInstance3D.new()
	look.mesh = mesh
	look.visibility_range_end = 260.0
	post.add_child(look)
	for row in 2:
		var words := Label3D.new()
		words.font = UiStyle.strong()
		words.font_size = 72
		words.outline_size = 0
		words.pixel_size = 0.0036
		words.double_sided = false
		words.modulate = Color(0.96, 0.80, 0.30) if row == 0 else Color(1.0, 0.95, 0.85)
		words.position = Vector3(0, 2.5 if row == 0 else 1.85, 0.06)
		words.visibility_range_end = 90.0
		words.text = NAME
		post.add_child(words)
		if row == 1:
			_boards.append(words)
	var bulb := SphereMesh.new()
	bulb.radius = 0.13
	bulb.height = 0.26
	bulb.radial_segments = 10
	bulb.rings = 5
	for x: float in [-0.9, 0.9]:
		var lamp := MeshInstance3D.new()
		lamp.mesh = bulb
		lamp.position = Vector3(x, 3.08, 0)
		lamp.visibility_range_end = 400.0
		post.add_child(lamp)
		_lamps.append(lamp)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(2.2, 3.0, 0.14)
	shape.position.y = 1.5
	body.add_child(shape)
	post.add_child(body)


static func level(hour: float) -> float:
	return Tide.height(hour) - Tide.MEAN


## Next hour at which the water passes a height on its way up or down.
static func passes(height: float, up: bool, hour: float) -> float:
	var away := acos(clampf(height / Tide.RANGE, -1.0, 1.0)) / TAU * Tide.PERIOD
	var at := Tide.HIGH_WATER + (-away if up else away)
	return fposmod(at + ceilf((hour - at) / Tide.PERIOD) * Tide.PERIOD, 24.0)


## The next hour from which the roads stay dry for so many hours: this very one if they do now.
static func dry_from(hour: float, long: float) -> float:
	var dry := Saltmarsh.LOW_ROAD - SHUT_AT
	if level(hour) < dry and fposmod(passes(dry, true, hour) - hour, 24.0) >= long:
		return hour
	return passes(dry, false, hour)


func _physics_process(delta: float) -> void:
	var hour := game.profile.hour
	Sea.tide = level(hour)
	for i in _lamps.size():
		var lit := closed and (Time.get_ticks_msec() / 500 + i) % 2 == 0
		_lamps[i].material_override = _on if lit else _off
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	var dry := Saltmarsh.LOW_ROAD - SHUT_AT
	var now := Sea.tide > dry
	var line := "CLOSED, OPENS %s" % UiStyle.clock(passes(dry, false, hour)) if now else "SAFE UNTIL %s" % UiStyle.clock(passes(dry, true, hour))
	for board in _boards:
		board.text = line
	closed = now
	for road in _roads:
		game.graph.shut_road(road, closed or game.races.holds(road))


func _exit_tree() -> void:
	Sea.tide = 0.0
