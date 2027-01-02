class_name BridgeGates
extends Node3D
## Who may cross the great bridge. It stands shut until the story is done, takes a toll afterwards, and is closed by the police
## while Ines is wanted badly.

const TOLL := 15
const PLAZA := 2466.0  # x of the toll gate, on the road into Landfall
const ENDS: Array[float] = [892.0, 2400.0]  # x of the barriers
const CLOSED_AT := 4  # heat
const OPEN_AGAIN := 2
const SNAP := 7.0  # m/s at which a car breaks a barrier arm

var game: Game
var bridge: GreatBridge
var road := -1  # the bridge among the roads of the whole world
var shut := true  # not opened yet
var closed := false  # by the police
var broken: Dictionary[int, bool] = {}  # arms that have been driven through

var _arms: Array[Node3D] = []  # two at each end
var _bars: Array[StaticBody3D] = []
var _blocks: Array[Node3D] = []
var _swing := 1.0  # 1 up, 0 across the road
var _side := 0.0
var _wait := 0.0
var _barred := false
var _lights: Array[MeshInstance3D] = []


func _init(on: GreatBridge, of: Game) -> void:
	bridge = on
	game = of


func _ready() -> void:
	road = game.graph.nearest_road(Vector3(1600, Crossing.DECK, Crossing.WEST.z)).road
	for end in 2:
		_blocks.append(_shut_off(end))
		for side: float in [1.0, -1.0]:
			_arm(end, side)
	_toll_gate()
	set_shut(not may_open())


## The Trust's stopped project: it opens when the story has ended.
func may_open() -> bool:
	return game.profile.finished.has(Story.ORDER[-1])


func set_shut(on: bool) -> void:
	shut = on
	for block in _blocks:
		block.visible = on
		(block.get_child(0) as StaticBody3D).collision_layer = 1 if on else 0
	_apply()


func close(on: bool) -> void:
	if closed == on:
		return
	closed = on
	_barred = false
	broken.clear()
	for i in _arms.size():
		_arms[i].visible = true
	if on and not shut:
		game.hud.say("The constabulary has closed the bridge.", 4.0)
	_apply()


func _apply() -> void:
	game.graph.shut_road(road, shut or closed)


func _physics_process(delta: float) -> void:
	_swing = move_toward(_swing, 0.0 if closed or shut else 1.0, delta / 1.8)
	for i in _arms.size():
		_arms[i].rotation.x = _swing * 1.42 * (1.0 if i % 2 == 0 else -1.0)
		_bars[i].collision_layer = 1 if _swing < 0.35 and not broken.has(i) else 0
	if closed and _swing < 0.35:
		_break_through()
	if game.races.holds(road):  # a race over the bridge has paid already, and finds the gates open
		_side = 0.0
		close(false)
		return
	_collect_toll()
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	if shut and may_open():
		set_shut(false)
	if game.heat.level >= CLOSED_AT:
		close(true)
		if not _barred and not shut:
			_send_bar()
	elif closed and game.heat.level <= OPEN_AGAIN:
		close(false)


## Patrol cars across the end she is heading for.
func _send_bar() -> void:
	var here := game.player.global_position
	if not game.player.car or not bridge.is_on(here):
		return
	var way := signf(game.player.car.linear_velocity.x)
	var x: float = ENDS[1] - 26.0 if way > 0.0 else ENDS[0] + 26.0
	if way == 0.0 or absf(x - here.x) < 150.0:
		return
	var at := Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(x, bridge.road_level(x), Crossing.WEST.z))
	_barred = game.dispatch.bar(at, Vector3(way, 0, 0))


## A fast car carries the arm away with it.
func _break_through() -> void:
	for node in get_tree().get_nodes_in_group("vehicles"):
		var car := node as Car
		if absf(car.linear_velocity.x) < SNAP or absf(car.global_position.z - Crossing.WEST.z) > 11.0:
			continue
		for i in _arms.size():
			var gap := (ENDS[i / 2] - car.global_position.x) * signf(car.linear_velocity.x)
			var mine := signf(car.global_position.z - Crossing.WEST.z) == (1.0 if i % 2 == 0 else -1.0)
			if broken.has(i) or not mine or gap < 0.0 or gap > car.body_size.z * 0.5 + absf(car.linear_velocity.x) * 0.05 + 0.4:
				continue
			broken[i] = true
			_bars[i].collision_layer = 0
			_arms[i].visible = false
			_fly_off(i, car)
			AudioDirector.play_at(&"impact_prop_real", _arms[i].global_position, 3.0)
			if car.driver == game.player:
				Events.crime_committed.emit(&"vandalism", car.global_position, 1.0)


func _fly_off(i: int, car: Car) -> void:
	var loose := RigidBody3D.new()
	loose.collision_layer = 1 << 3
	loose.collision_mask = 0b101  # cars too, or it would count as immovable and stop them dead
	loose.mass = 18.0
	var look := (_arms[i].get_child(0) as MeshInstance3D).duplicate() as MeshInstance3D
	loose.add_child(look)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.12, 0.16, 7.4)
	shape.shape = box
	shape.position.z = -3.7 if i % 2 == 0 else 3.7
	loose.add_child(shape)
	add_child(loose)
	loose.global_transform = _arms[i].global_transform
	loose.linear_velocity = car.linear_velocity * 0.9 + Vector3.UP * 4.0
	loose.angular_velocity = Vector3(randf_range(-3, 3), randf_range(-5, 5), randf_range(-3, 3))
	get_tree().create_timer(12.0).timeout.connect(loose.queue_free)


func _collect_toll() -> void:
	var car := game.player.car
	if car == null or car is Boat:
		_side = 0.0
		return
	var at := car.global_position
	if absf(at.x - PLAZA) > 40.0 or absf(at.z - Crossing.WEST.z) > 13.0:
		_side = 0.0
		return
	var side := signf(at.x - PLAZA)
	if _side != 0.0 and side != 0.0 and side != _side and game.heat.level < 2:
		if game.profile.spend(TOLL):
			game.hud.say("Toll: %d marks." % TOLL, 2.5)
			AudioDirector.play_ui(&"ui_spend")
		else:
			game.hud.say("Toll: %d marks. Not today, then." % TOLL, 2.5)
	_side = side


# --- What it looks like ------------------------------------------------------------------------------------------

func _arm(end: int, side: float) -> void:
	var x := ENDS[end]
	var level := bridge.road_level(x)
	var post := Vector3(x, level, Crossing.WEST.z + side * 8.1)
	var solid := MeshBatch.new()
	var steel := MeshBatch.tint(Color(0.26, 0.29, 0.3), 11)
	solid.box(Transform3D(Basis.IDENTITY, post), Vector3(-0.28, 0.0, -0.28), Vector3(0.28, 1.25, 0.28), steel)
	_mesh(solid, self)
	var arm := Node3D.new()
	arm.position = post + Vector3(0, 1.05, 0)
	add_child(arm)
	var bar := MeshBatch.new()
	for i in 10:
		var a := 0.1 + i * 0.74
		bar.box(Transform3D.IDENTITY, Vector3(-0.05, -0.07, minf(-side * a, -side * (a + 0.74))), Vector3(0.05, 0.07, maxf(-side * a, -side * (a + 0.74))),
			MeshBatch.tint(Color(0.75, 0.1, 0.07) if i % 2 == 0 else Color(0.95, 0.95, 0.92), 11))
	_mesh(bar, arm)
	_arms.append(arm)
	var body := StaticBody3D.new()
	body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = Vector3(0.2, 1.2, 7.4)
	City._shape(body, box, Transform3D(Basis.IDENTITY, post + Vector3(0, 0.75, -side * 3.9)))
	add_child(body)
	_bars.append(body)


## Concrete blocks, a high fence and a notice, from railing to railing.
func _shut_off(end: int) -> Node3D:
	var x: float = ENDS[end] + (3.0 if end == 0 else -3.0)
	var out := -1.0 if end == 0 else 1.0  # towards the land
	var holder := Node3D.new()
	holder.position = Vector3(x, bridge.road_level(x), Crossing.WEST.z)
	var body := StaticBody3D.new()
	body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 6.0, 20.4)
	City._shape(body, box, Transform3D(Basis.IDENTITY, Vector3(0, 2.6, 0)))
	holder.add_child(body)
	var solid := MeshBatch.new()
	var stone := MeshBatch.tint(Color(0.66, 0.66, 0.63), 11)
	var wire := MeshBatch.tint(Color(0.38, 0.42, 0.42), 11)
	for i in 7:
		solid.box(Transform3D(Basis(Vector3.UP, 0.05 * (i % 3 - 1)), Vector3(out * 0.7, 0, -8.6 + i * 2.87)), Vector3(-0.45, -0.1, -1.36), Vector3(0.45, 0.95, 1.36), stone)
	for i in 9:
		solid.rod(Vector3(0, -0.1, -9.6 + i * 2.4), Vector3(0, 3.4, -9.6 + i * 2.4), 0.05, wire, 5)
	for i in 23:
		solid.rod(Vector3(0, 0.15 + i * 0.145, -9.6), Vector3(0, 0.15 + i * 0.145, 9.6), 0.009, wire, 3)
	for i in 97:
		solid.rod(Vector3(0, 0.1, -9.6 + i * 0.2), Vector3(0, 3.4, -9.6 + i * 0.2), 0.008, wire, 3)
	solid.box(Transform3D.IDENTITY, Vector3(minf(out * 0.06, out * 0.12), 1.35, -3.1), Vector3(maxf(out * 0.06, out * 0.12), 2.95, 3.1), MeshBatch.tint(Color(0.9, 0.88, 0.8), 11))
	_mesh(solid, holder)
	_words(holder, "BRIDGE CLOSED", Vector3(out * 0.14, 2.45, 0), out, 96, Color(0.55, 0.08, 0.05))
	_words(holder, "Works stopped by order of the Harbour Trust", Vector3(out * 0.14, 1.8, 0), out, 40, Color(0.12, 0.16, 0.17))
	add_child(holder)
	return holder


## A roof over the road on four legs, a lamp over every lane and the island's name.
func _toll_gate() -> void:
	var points := game.graph.roads[road].points
	var level := points[-1].y
	var ground := game.map.height(PLAZA, Crossing.WEST.z)
	level = ground if ground > 0.0 else level + 4.5
	var at := Vector3(PLAZA, level, Crossing.WEST.z)
	var solid := MeshBatch.new()
	var glow := MeshBatch.new()
	var pale := MeshBatch.tint(Color(0.80, 0.80, 0.76), 11)
	var steel := MeshBatch.tint(Color(0.30, 0.40, 0.40), 11)
	var one := Transform3D.IDENTITY
	var body := StaticBody3D.new()
	body.collision_mask = 0
	for x: float in [-5.0, 5.0]:
		for z: float in [-11.2, 11.2]:
			solid.column(Transform3D(Basis.IDENTITY, Vector3(x, -1.5, z)), 0.42, 0.34, 0.0, 8.3, 6, steel)
			var leg := CylinderShape3D.new()
			leg.radius = 0.45
			leg.height = 8.0
			City._shape(body, leg, Transform3D(Basis.IDENTITY, Vector3(x, 3.0, z)))
	solid.box(one, Vector3(-7.4, 6.4, -13.0), Vector3(7.4, 6.75, 13.0), pale)
	solid.box(one, Vector3(-7.7, 6.7, -13.3), Vector3(7.7, 7.5, 13.3), steel)
	for face: float in [-7.4, 7.4]:
		solid.box(one, Vector3(face - 0.2, 7.5, -6.5), Vector3(face + 0.2, 9.7, 6.5), steel)
	for z: float in [-15.2, 15.2]:  # the collector's cabins
		solid.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, z)), Vector3(-2.2, -1.5, -1.5), Vector3(2.2, 0.9, 1.5), pale)
		solid.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, z)), Vector3(-2.05, 0.9, -1.35), Vector3(2.05, 2.2, 1.35), MeshBatch.tint(Color(0.10, 0.15, 0.16), 11))
		solid.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, z)), Vector3(-2.5, 2.2, -1.8), Vector3(2.5, 2.5, 1.8), steel)
		var cabin := BoxShape3D.new()
		cabin.size = Vector3(4.4, 4.0, 3.0)
		City._shape(body, cabin, Transform3D(Basis.IDENTITY, Vector3(0, 0.5, z)))
		_glow(glow, Transform3D(Basis.IDENTITY, Vector3(0, 2.1, z)), Vector3(1.6, 0.04, 1.0), Color(1.0, 0.86, 0.6), 0.2, 3.0)
	for lane: float in [-5.25, -1.75, 1.75, 5.25]:
		for face: float in [-1.0, 1.0]:
			var arrives := face * lane < 0.0  # that side is what drivers on this lane see
			_glow(glow, Transform3D(Basis.IDENTITY, Vector3(face * 7.75, 7.1, lane)), Vector3(0.05, 0.26, 0.26), Color(0.12, 1.0, 0.45) if not arrives else Color(1.0, 0.1, 0.05), 2.2, 5.0)
		_glow(glow, Transform3D(Basis.IDENTITY, Vector3(0, 6.38, lane)), Vector3(5.5, 0.03, 0.12), Color(1.0, 0.95, 0.85), 0.3, 4.0)
	var holder := Node3D.new()
	holder.position = at
	add_child(holder)
	holder.add_child(body)
	_mesh(solid, holder, glow)
	_words(holder, "SKELMAR", Vector3(-7.62, 8.6, 0), -1.0, 190, Color(1.0, 0.92, 0.74), true)
	_words(holder, "PORT MAREN", Vector3(7.62, 8.6, 0), 1.0, 190, Color(1.0, 0.92, 0.74), true)
	for face: float in [-1.0, 1.0]:
		_words(holder, "TOLL  %d MARKS" % TOLL, Vector3(face * 7.74, 6.98, 0), face, 44, Color(0.95, 0.93, 0.85))


func _glow(glow: MeshBatch, xf: Transform3D, half: Vector3, colour: Color, day: float, dark: float) -> void:
	var from := glow.points.size()
	glow.box(xf, -half, half, colour)
	for i in range(from, glow.points.size()):
		glow.uvs[i] = Vector2(day, dark)


func _mesh(solid: MeshBatch, parent: Node3D, glow: MeshBatch = null) -> void:
	var mesh := ArrayMesh.new()
	solid.add_to(mesh, bridge.city.materials.building)
	if glow:
		glow.add_to(mesh, bridge.city.materials.glow)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	parent.add_child(node)


func _words(parent: Node3D, text: String, at: Vector3, face: float, size: int, colour: Color, lit := false) -> void:
	var words := Label3D.new()
	words.text = text
	words.font = UiStyle.strong()
	words.font_size = size
	words.outline_size = 0
	words.pixel_size = 0.0075
	words.modulate = colour
	words.shaded = not lit
	words.double_sided = false
	words.position = at
	words.rotation.y = PI * 0.5 * face
	words.visibility_range_end = 500.0
	parent.add_child(words)
