class_name AcreHangar
extends Node3D
## The hangar of the old flying club on Long Acre, once it is hers: sliding doors towards the runway, the box one deals at, and the
## machines that are inside. `Helipads` keeps the books. Everything here is in the space of the airstrip's plot: x along the runway,
## z away from the road. CountrySites draws what never moves.

const HALL := Rect2(60, 6, 24, 21)  # x and z
const HIGH := 8.8  # under the middle of the roof
const DOOR := 70.7  # the small door towards the road
const STRIP := Rect2(-150, 30, 300, 26)  # what counts as the runway
const APRON := Rect2(84, 13, 56, 19)
const STAND := Vector3(97.0, 0.05, 21.5)  # where the one she has chosen stands ready, nose to the runway
const CLUB := Vector3(14.0, 0.05, 23.0)
const POST := Vector3(86.4, 0.05, 29.4)
const ROOM := 3  # machines in all, the one outside included
const WIDEST := 8.2  # half the breadth of what still goes through the doors
const LEAF := 6.0  # width of a door leaf. There are two to a side, which stand behind each other when open
const OPENS := 34.0  # metres from the doors within which they stand open
const PACE := 2.4  # metres a second
const LINER := 0.4  # metres kept free along the walls

var pads: Helipads
var open := 0.0  ## Of the doors, 0 to 1.

var club := ParkedPlane.new()  ## The flying club's own machine, for as long as she has none of its kind.

var _leaves: Array[AnimatableBody3D] = []
var _homes: Array[Vector3] = []
var _inside: Dictionary[int, Dictionary] = {}  # place in the hangar's list -> {node, paint, livery}
var _wait := 0.0
var _wanted := 0.0


static func frame(airstrip: Transform3D) -> Transform3D:
	return airstrip * Transform3D(Basis(Vector3.UP, PI), STAND)


func _init(owner: Helipads, airstrip: Transform3D, materials: CityMaterials) -> void:
	pads = owner
	transform = airstrip
	club.game = pads.game
	club.where = airstrip * Transform3D(Basis(Vector3.UP, PI), CLUB)
	club.is_solid = func(_at: Vector3) -> bool: return pads.game.player.global_position.distance_to(club.where.origin) < 300.0
	club.wanted = func() -> bool: return not pads.game.profile.hangar.any(func(entry: Dictionary) -> bool: return entry.type == club.type)
	add_child(club)
	for side: float in [-1.0, 1.0]:
		for i in 2:
			_hang_leaf(side, i, materials)
	var solid := MeshBatch.new()
	var glow := MeshBatch.new()
	var steel := MeshBatch.tint(Color(0.30, 0.34, 0.35), 11)
	var middle := HALL.get_center().x
	solid.box(Transform3D.IDENTITY, Vector3(middle - LEAF * 3.0, HIGH + 0.02, HALL.end.y + 0.02), Vector3(middle + LEAF * 3.0, HIGH + 0.3, HALL.end.y + 0.62), steel)  # the rail
	for side: float in [-1.0, 1.0]:
		var x := middle + side * (LEAF * 3.0 - 0.15)
		solid.box(Transform3D.IDENTITY, Vector3(x - 0.12, 0, HALL.end.y + 0.2), Vector3(x + 0.12, HIGH + 0.02, HALL.end.y + 0.44), steel)
	solid.box(Transform3D.IDENTITY, POST + Vector3(-0.3, 0, -0.18), POST + Vector3(0.3, 1.15, 0.18), steel)
	glow.box(Transform3D.IDENTITY, POST + Vector3(-0.2, 0.86, 0.17), POST + Vector3(0.2, 1.05, 0.2), Color(0.5, 0.95, 0.85))
	for k in glow.points.size():
		glow.uvs[k] = Vector2(0.5, 2.0)
	var mesh := ArrayMesh.new()
	solid.add_to(mesh, materials.building)
	glow.add_to(mesh, materials.glow)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.visibility_range_end = 900.0
	add_child(node)
	var body := StaticBody3D.new()
	body.collision_mask = 0
	for x: float in [middle - LEAF * 3.0 + 0.15, middle + LEAF * 3.0 - 0.15]:
		_solid(body, Vector3(0.24, HIGH, 0.24), Vector3(x, HIGH * 0.5, HALL.end.y + 0.32))
	_solid(body, Vector3(0.6, 1.15, 0.36), POST + Vector3(0, 0.575, 0))
	add_child(body)


static func _solid(body: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	City._shape(body, shape, Transform3D(Basis.IDENTITY, at))


func _hang_leaf(side: float, which: int, materials: CityMaterials) -> void:
	var tin := MeshBatch.tint(Color(0.30, 0.40, 0.39), 8)
	var edge := MeshBatch.tint(Color(0.24, 0.27, 0.28), 11)
	var pale := MeshBatch.tint(Color(0.80, 0.78, 0.70), 11)
	var batch := MeshBatch.new()
	var half := LEAF * 0.5
	batch.box(Transform3D.IDENTITY, Vector3(-half, 0.06, -0.05), Vector3(half, HIGH, 0.05), tin)
	for x: float in [-half, 0.0, half]:
		batch.box(Transform3D.IDENTITY, Vector3(x - 0.07, 0.04, -0.08), Vector3(x + 0.07, HIGH, 0.08), edge)
	for y: float in [0.1, 3.0, 6.0, HIGH - 0.1]:
		batch.box(Transform3D.IDENTITY, Vector3(-half, y - 0.08, -0.08), Vector3(half, y + 0.08, 0.08), edge)
	batch.box(Transform3D.IDENTITY, Vector3(-half, 3.6, 0.05), Vector3(half, 4.0, 0.056), pale)  # a band across all four, broken by the frames
	var leaf := AnimatableBody3D.new()
	leaf.sync_to_physics = false
	leaf.collision_mask = 0
	leaf.set_meta(&"struck", &"metal")
	var mesh := ArrayMesh.new()
	batch.add_to(mesh, materials.building)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.visibility_range_end = 900.0
	leaf.add_child(node)
	_solid(leaf, Vector3(LEAF, HIGH, 0.14), Vector3(0, HIGH * 0.5, 0))
	var home := Vector3(HALL.get_center().x + side * LEAF * (0.5 + which), 0.0, HALL.end.y + (0.2 if which == 0 else 0.42))
	leaf.position = home
	_leaves.append(leaf)
	_homes.append(home)
	add_child(leaf)


# --- Places -----------------------------------------------------------------------------------------------------------

## Whether something stands on the runway or the apron.
func holds(at: Vector3) -> bool:
	var local := transform.affine_inverse() * at
	var p := Vector2(local.x, local.z)
	return local.y > -1.0 and local.y < 5.0 and (STRIP.has_point(p) or APRON.has_point(p) or Rect2(0, 13, 28, 19).has_point(p))


## The entries kept here, in the order they came.
func entries() -> Array[Dictionary]:
	return pads.game.profile.hangar.filter(func(entry: Dictionary) -> bool: return entry.pad == Helipads.HANGAR)


## The one that stands ready outside, or an empty entry.
func outside() -> Dictionary:
	for entry in entries():
		if entry.get("outside", false):
			return entry
	return {}


func is_full() -> bool:
	return entries().size() >= ROOM


## Puts another one out. The one that stood there goes in; one that is somewhere else stays there until it is fetched.
func bring_out(next: Dictionary) -> void:
	for entry in entries():
		if is_same(entry, next):
			continue
		entry.outside = false
		var craft := pads.craft_of(entry)
		if craft and craft.driver == null and holds(craft.global_position):
			pads.put_away(entry)
	next.outside = true
	var there := pads.craft_of(next)
	if there == null or there.driver == null:
		if there:
			pads.put_away(next)
		if next.health > 0.0:
			pads.bring(next)
	_show_inside()


# --- What moves -------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.4
		var here := pads.game.player.global_position
		var doors := transform * Vector3(HALL.get_center().x, 0, HALL.end.y)
		var near := here.distance_to(doors) < 400.0
		var wanted := 1.0 if pads.is_hers(Helipads.HANGAR) and here.distance_to(doors) < OPENS else 0.0
		if wanted != _wanted:
			_wanted = wanted
			AudioDirector.play_at(&"cabinet_slide", doors + Vector3.UP * 2.0, 6.0, 0.55)
		if near:
			_show_inside()
		elif not _inside.is_empty():
			_clear_inside()
	if open == _wanted:
		return
	open = move_toward(open, _wanted, PACE * delta / (LEAF * 2.0))
	for i in _leaves.size():
		var side := -1.0 if i < 2 else 1.0
		var goes := LEAF * (2.0 if i % 2 == 0 else 1.0)
		_leaves[i].position = _homes[i] + Vector3(side * goes * open, 0, 0)


## Those that are in: only looked at, so they are no vehicles, but nobody walks through them. The light ones stand beside each other. The
## transport fills the hall by itself with its blades, and what no longer fits beside it stays under its cover at the back, unseen.
func _show_inside() -> void:
	var list := entries()
	var free := HALL.size.x - LINER * 2.0
	var x := HALL.position.x + LINER
	var shown := {}
	for i in list.size():
		var entry := list[i]
		if entry.get("outside", false) or pads.craft_of(entry) != null or entry.health <= 0.0:
			continue
		var room := width(CarSpec.named(entry.type) as AircraftSpec)
		if room > free:
			continue
		shown[i] = true
		var livery := Livery.of(entry.get("fittings", {}))
		var is_there: Dictionary = _inside.get(i, {})
		if is_there.is_empty() or is_there.type != entry.type or is_there.paint != entry.paint or is_there.fittings != entry.get("fittings", {}) or is_there.x != x:
			_remove(i)
			_inside[i] = {"type": entry.type, "paint": entry.paint, "fittings": entry.get("fittings", {}).duplicate(), "x": x, "node": _model(entry, livery, x + room * 0.5)}
		x += room
		free -= room
	for i: int in _inside.keys():
		if not shown.has(i):
			_remove(i)


## What one takes up standing still, with its blades turned to where they are narrowest.
static func width(spec: AircraftSpec) -> float:
	if spec.lift == &"wing":
		return spec.rotor_radius * 2.0 + 0.3
	return spec.rotor_radius * 2.0 * cos(PI * (0.25 if spec.rotor_blades == 4 else 0.1)) + 0.2


func _model(entry: Dictionary, livery: StringName, x: float) -> Node3D:
	var spec := CarSpec.named(entry.type) as AircraftSpec
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.set_meta(&"struck", &"metal")
	var model := VehicleModel.new()
	model.build(spec.model, spec.wheel_positions)
	body.add_child(model)
	model.put(&"paint", entry.paint)
	model.put(&"band", Livery.band(livery))
	Aircraft.dress(model, spec, entry.get("fittings", {}))
	var blades: MeshInstance3D = model.extras.get(&"RotorMain")
	if blades:
		blades.rotation.y = PI * (0.25 if spec.rotor_blades == 4 else 0.0)
	for points in model.hulls:
		var shape := ConvexPolygonShape3D.new()
		shape.points = points
		City._shape(body, shape, Transform3D.IDENTITY)
	var box := AABB(model.hulls[0][0], Vector3.ZERO)
	for points in model.hulls:
		for p in points:
			box = box.expand(p)
	body.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0.09, HALL.get_center().y + 0.6 + box.get_center().z))
	add_child(body)
	return body


func _remove(i: int) -> void:
	if _inside.has(i):
		_inside[i].node.queue_free()
		_inside.erase(i)


func _clear_inside() -> void:
	for i: int in _inside.keys():
		_remove(i)
