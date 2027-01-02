class_name TarrowGangways
extends Node3D
## The ways aboard at Tarrowmouth. For the liner a covered ramp on the quay, whose last piece reaches over to her promenade while she lies there;
## for the container ship a plank to a ladder up her side.

const RISE := LinerDesign.DECK - Tarrow.LEVEL
const LONG := 29.0  # of the ramp, level to level
const HALF := 1.1
const BACK := 3.9  # from the edge of the quay to the middle of the ramp
const LANDING := 2.4  # half of the platform at its top
const REACH := Tarrow.FACE + TarrowCourses.CLEAR + 0.45  # from the edge of the quay onto her deck

var ships: TarrowShips

var _ramp := StaticBody3D.new()
var _bridge := StaticBody3D.new()
var _gate: CollisionShape3D
var _plank := StaticBody3D.new()
var _ladder: Ladder


## On the quay abreast of the liner's gate: x along the quay, y from the ground, -z to the water.
static func place() -> Transform3D:
	return Tarrow.quay(&"liners", TarrowTimes.SHIPS[&"liner"].along + LinerDesign.GATE)


static func plank_place() -> Transform3D:
	return Tarrow.quay(&"containers", TarrowTimes.SHIPS[&"container_ship"].along - CargoDesigns.LADDER)


func _ready() -> void:
	for body: StaticBody3D in [_ramp, _bridge, _plank]:
		body.collision_layer = 1
		body.collision_mask = 0
		body.set_meta(&"underfoot", &"metal")
		body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(body)
	_ramp.global_transform = place()
	_bridge.global_transform = place()
	_plank.global_transform = plank_place()
	_draw_ramp()
	_draw_bridge()
	_draw_plank()
	tend(false)


func _exit_tree() -> void:
	Ladder.all.erase(_ladder)
	_ladder = null


## Where one stands on the quay after leaving a ship.
func foot(ship: StringName) -> Transform3D:
	if ship == &"liner":
		return place() * Transform3D(Basis(Vector3.UP, PI), Vector3(LANDING + LONG + 2.5, TarrowQuays.TOP + 0.1, BACK))
	var at: Transform3D = plank_place() if ship == &"container_ship" else Tarrow.quay(TarrowTimes.SHIPS[ship].quay, TarrowTimes.SHIPS[ship].along)
	return at * Transform3D(Basis(Vector3.UP, PI), Vector3(0, TarrowQuays.TOP + 0.1, 2.5))


func tend(closing: bool) -> void:
	var open := ships.is_berthed(&"liner") and ships.vessels[&"liner"].big != null
	_show(_bridge, open)
	_gate.disabled = open and not closing
	_gate.get_child(0).visible = _gate.disabled == false
	var alongside := ships.is_berthed(&"container_ship") and ships.vessels[&"container_ship"].big != null
	_show(_plank, alongside)
	if alongside and _ladder == null:
		var deck := CargoDesigns.MAIN - Tarrow.LEVEL
		_ladder = Ladder.stand(plank_place() * Transform3D(Basis.IDENTITY, Vector3(0, 0.27, _side() + 0.50)), deck - 0.27, plank_place() * Vector3(0, deck + 0.05, _side() - 1.0))
	elif not alongside and _ladder:
		Ladder.all.erase(_ladder)
		_ladder = null


static func _show(body: StaticBody3D, on: bool) -> void:
	if body.visible == on and body.collision_layer == (1 if on else 0):
		return
	body.visible = on
	body.collision_layer = 1 if on else 0


## Where the container ship's side is, at the height of the plank.
static func _side() -> float:
	var hull := CargoDesigns.container_form()
	return -(Tarrow.FACE + TarrowCourses.CLEAR + hull.half - hull.wide(CargoDesigns.MAIN, CargoDesigns.LADDER))


func _solid(body: StaticBody3D, xf: Transform3D, low: Vector3, high: Vector3) -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = high - low
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = xf * Transform3D(Basis.IDENTITY, (low + high) * 0.5)
	body.add_child(node)
	return node


func _add(body: Node3D, mesh: ShipMesh, rails: ShipMesh) -> void:
	for pair: Array in [[mesh, &"near", 700.0], [rails, &"rail", 300.0]]:
		if (pair[0] as ShipMesh).is_empty():
			continue
		var node := MeshInstance3D.new()
		node.mesh = TarrowShips._mesh(pair[0], TarrowShips.looks()[pair[1]])
		node.visibility_range_end = pair[2]
		body.add_child(node)


func _draw_ramp() -> void:
	var mesh := ShipMesh.new()
	var rails := ShipMesh.new()
	mesh.flood = 0.3
	var white := ShipParts.paint(ShipParts.WHITE)
	var walk := ShipParts.paint(Color(0.30, 0.33, 0.33), ShipMesh.Kind.DECK)
	var blue := ShipParts.paint(LinerDesign.SEA_BLUE)
	var gold := ShipParts.paint(LinerDesign.GOLD)
	var slope := atan2(RISE - TarrowQuays.TOP, LONG)
	var long := LONG / cos(slope)
	# The ramp's own space: x up it from its foot, y out of its floor.
	var ramp := Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, slope), Vector3(LANDING + LONG, TarrowQuays.TOP, BACK))
	var one := Transform3D.IDENTITY
	mesh.box(ramp, Vector3(0, -0.22, -HALF), Vector3(long, 0.0, HALF), walk)
	_solid(_ramp, ramp, Vector3(-0.1, -0.5, -HALF - 0.1), Vector3(long + 0.05, 0.0, HALF + 0.1))
	for side: float in [-1.0, 1.0]:
		mesh.box(ramp, Vector3(0, -0.42, side * HALF - 0.08), Vector3(long, 0.06, side * HALF + 0.08), white)
		rails.rail(PackedVector3Array([ramp * Vector3(0.2, 0, side * HALF), ramp * Vector3(long, 0, side * HALF)]), white)
		_solid(_ramp, ramp, Vector3(0.0, 0.0, side * (HALF + 0.07) - 0.07), Vector3(long, 1.25, side * (HALF + 0.07) + 0.07))
		for k in 8:  # hoops that carry the awning
			var x := 0.6 + k * (long - 1.2) / 7.0
			mesh.rod(ramp * Vector3(x, 0, side * HALF), ramp * Vector3(x, 2.35, side * HALF), 0.045, white, 6)
	for k in 7:  # the awning, pale and dark by turns, hanging over at its edges
		var x0 := 0.6 + k * (long - 1.2) / 7.0
		var x1 := 0.6 + (k + 1) * (long - 1.2) / 7.0
		mesh.flood = 0.42
		for side: float in [-1.0, 1.0]:
			var look := blue if k % 2 else white
			mesh.box(ramp * Transform3D(Basis(Vector3.RIGHT, side * 0.26), Vector3(0, 2.66, 0)), Vector3(x0, -0.03, minf(0.0, side * 1.3)), Vector3(x1, 0.02, maxf(0.0, side * 1.3)), look)
		mesh.lamp(ramp * Vector3((x0 + x1) * 0.5, 2.5, 0), Vector3(0.3, 0.04, 0.06), ShipParts.WARM, 0.3, 8.0)
	mesh.flood = 0.3
	# The landing at the top, on a frame of steel.
	mesh.box(one, Vector3(-LANDING, RISE - 0.25, 1.9), Vector3(LANDING, RISE, BACK + HALF + 0.3), walk)
	mesh.box(one, Vector3(-LANDING - 0.06, RISE - 0.45, 1.84), Vector3(LANDING + 0.06, RISE - 0.2, BACK + HALF + 0.36), white)
	_solid(_ramp, one, Vector3(-LANDING, RISE - 0.5, 1.9), Vector3(LANDING + 0.05, RISE, BACK + HALF + 0.3))
	var far := BACK + HALF + 0.24
	for line: PackedVector3Array in [PackedVector3Array([Vector3(LANDING, RISE, BACK + HALF), Vector3(LANDING, RISE, far), Vector3(-LANDING, RISE, far), Vector3(-LANDING, RISE, 1.96), Vector3(-HALF, RISE, 1.96)]),
			PackedVector3Array([Vector3(HALF, RISE, 1.96), Vector3(LANDING, RISE, 1.96), Vector3(LANDING, RISE, BACK - HALF)])]:
		rails.rail(line, white)
		for i in line.size() - 1:
			var a := line[i].min(line[i + 1])
			var b := line[i].max(line[i + 1])
			_solid(_ramp, one, a - Vector3(0.06, 0, 0.06), b + Vector3(0.06, 1.25, 0.06))
	for x: float in [-LANDING + 0.2, LANDING - 0.2]:
		for z: float in [2.1, far - 0.2]:
			mesh.box(one, Vector3(x - 0.14, 0, z - 0.14), Vector3(x + 0.14, RISE - 0.3, z + 0.14), white, 51)
			_solid(_ramp, one, Vector3(x - 0.14, 0, z - 0.14), Vector3(x + 0.14, RISE - 0.3, z + 0.14))
		mesh.rod(Vector3(x, 0.3, 2.1), Vector3(x, RISE - 0.5, far - 0.2), 0.05, white, 5)
		mesh.rod(Vector3(x, 0.3, far - 0.2), Vector3(x, RISE - 0.5, 2.1), 0.05, white, 5)
		mesh.rod(Vector3(x, RISE, far - 0.1), Vector3(x, RISE + 2.9, far - 0.1), 0.05, white, 6)
		mesh.rod(Vector3(x, RISE, 2.1), Vector3(x, RISE + 2.9, 2.1), 0.05, white, 6)
	mesh.flood = 0.42
	mesh.box(one, Vector3(-LANDING - 0.3, RISE + 2.9, 1.5), Vector3(LANDING + 0.3, RISE + 3.0, far + 0.3), blue)
	mesh.box(one, Vector3(-LANDING - 0.34, RISE + 2.72, 1.46), Vector3(LANDING + 0.34, RISE + 2.92, far + 0.34), gold, 51)
	mesh.lamp(Vector3(0, RISE + 2.84, BACK), Vector3(0.6, 0.04, 0.12), ShipParts.WARM, 0.3, 9.0)
	mesh.flood = 0.3
	for t: float in [0.30, 0.64]:  # two more frames under the ramp
		var x := LANDING + LONG * (1.0 - t)
		for side: float in [-1.0, 1.0]:
			mesh.box(one, Vector3(x - 0.12, 0, BACK + side * (HALF - 0.1) - 0.12), Vector3(x + 0.12, RISE * t - 0.2, BACK + side * (HALF - 0.1) + 0.12), white, 51)
	# The gate that shuts while no ship is there.
	_gate = _solid(_ramp, one, Vector3(-HALF - 0.1, RISE, 1.9), Vector3(HALF + 0.1, RISE + 1.25, 2.02))
	var bar := ShipMesh.new()
	bar.rail(PackedVector3Array([Vector3(-HALF, 0, 0), Vector3(HALF, 0, 0)]), gold)
	bar.rail(PackedVector3Array([Vector3(-HALF, 0.1, 0.04), Vector3(HALF, 0.1, 0.04)]), gold)
	var shown := MeshInstance3D.new()
	shown.mesh = TarrowShips._mesh(bar, TarrowShips.looks()[&"rail"])
	shown.position = Vector3(0, -0.62, 0)
	shown.visibility_range_end = 200.0
	_gate.add_child(shown)
	_add(_ramp, mesh, rails)


func _draw_bridge() -> void:
	var mesh := ShipMesh.new()
	var rails := ShipMesh.new()
	mesh.flood = 0.3
	var white := ShipParts.paint(ShipParts.WHITE)
	var walk := ShipParts.paint(Color(0.30, 0.33, 0.33), ShipMesh.Kind.DECK)
	var one := Transform3D.IDENTITY
	mesh.box(one, Vector3(-HALF + 0.05, RISE - 0.14, -REACH), Vector3(HALF - 0.05, RISE + 0.02, 1.95), walk)
	_solid(_bridge, one, Vector3(-HALF, RISE - 0.3, -REACH), Vector3(HALF, RISE + 0.02, 1.95))
	for side: float in [-1.0, 1.0]:
		rails.rail(PackedVector3Array([Vector3(side * (HALF - 0.05), RISE, 1.95), Vector3(side * (HALF - 0.05), RISE, -REACH + 0.35)]), white)
		_solid(_bridge, one, Vector3(side * HALF - 0.06, RISE, -REACH + 0.3), Vector3(side * HALF + 0.06, RISE + 1.25, 1.95))
		mesh.box(one, Vector3(side * (HALF - 0.05) - 0.06, RISE - 0.3, -REACH + 0.3), Vector3(side * (HALF - 0.05) + 0.06, RISE + 0.05, 1.95), white)
	_add(_bridge, mesh, rails)


func _draw_plank() -> void:
	var mesh := ShipMesh.new()
	var rails := ShipMesh.new()
	mesh.flood = 0.3
	var side := _side()
	var one := Transform3D.IDENTITY
	var walk := ShipParts.paint(Color(0.42, 0.30, 0.18), ShipMesh.Kind.TEAK)
	var yellow := ShipParts.paint(Color(0.72, 0.52, 0.12))
	mesh.box(one, Vector3(-0.75, 0.14, side + 0.05), Vector3(0.75, 0.24, 0.9), walk)
	_solid(_plank, one, Vector3(-0.75, 0.0, side + 0.05), Vector3(0.75, 0.24, 0.3))
	var step := Transform3D(Basis(Vector3.RIGHT, 0.30), Vector3(0, 0.24, 0.3))
	_solid(_plank, step, Vector3(-0.75, -0.1, 0.0), Vector3(0.75, 0.0, 0.7))
	mesh.box(step, Vector3(-0.75, -0.06, 0.0), Vector3(0.75, 0.0, 0.7), walk)
	for x: float in [-0.75, 0.75]:
		rails.rail(PackedVector3Array([Vector3(x, 0.24, 0.3), Vector3(x, 0.24, side + 0.2)]), yellow)
		_solid(_plank, one, Vector3(x - 0.04, 0.24, side + 0.1), Vector3(x + 0.04, 1.45, 0.3))
	# The ladder hangs from her rail. She has it aboard, but it is only out while she lies here.
	var deck := CargoDesigns.MAIN - Tarrow.LEVEL
	for x: float in [-0.24, 0.24]:
		mesh.rod(Vector3(x, 0.24, side + 0.08), Vector3(x, deck + 1.1, side + 0.08), 0.03, yellow, 5)
	for k in int((deck - 0.24) / Ladder.RUNG) + 1:
		mesh.rod(Vector3(-0.24, 0.27 + k * Ladder.RUNG, side + 0.08), Vector3(0.24, 0.27 + k * Ladder.RUNG, side + 0.08), 0.018, yellow, 4)
	mesh.lamp(Vector3(0.9, deck + 1.3, side - 0.2), Vector3.ONE * 0.1, ShipParts.COOL, 0.3, 10.0)
	_add(_plank, mesh, rails)
