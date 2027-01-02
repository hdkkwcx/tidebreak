class_name TarrowCranes
extends Node3D
## The five ship-to-shore cranes on the container quay, named after long-legged birds. What they do follows from the clock alone: booms come down once the
## ship lies fast, containers go to and fro in turns, and every boom is up again well before she sails. CraneKit holds their looks, CraneCab the seat in number 3.

const NAMES: Array[String] = ["HERON", "EGRET", "IBIS", "STILT", "CURLEW"]
const QUAY := &"containers"
const SHIP := &"container_ship"
const PLACES: Array[float] = [165.0, 203.0, 240.0, 277.0, 315.0]  # metres along the quay, while there is no ship
const BAYS: Array[int] = [8, 6, 4, 2, 0]  # of the ship, counted from her bow: what each of them works on
const HERS := 2  # the one Ines can work
const FOLDED := 1.4  # radians a boom stands up when nothing lies there
const SETTLES := 0.75  # hours after her arrival and before she sails in which no container moves
const SWING := 0.35  # hours a boom takes
const ROLLS := 0.25  # hours for the way along the rails, with the boom up
const HOUR := 120.0  # seconds of the clock
const CYCLE := 70.0  # seconds from one container to the next
const SLOTS: Array[float] = [10.0, 13.6, 17.2]  # metres inland where containers wait under the legs; the rest of the way stays free
const GROUND := 0.08  # the paving, over Tarrow.LEVEL
const HIGH := 30.0  # the top of a container on its way, over ground
const NEAR := 900.0  # from here on a few boxes will do
const FINE := 380.0
const SOLID := 260.0
## The container ship, as CargoDesigns builds her: her middle line over the water, and how her containers stand.
const SHIP_OUT := Tarrow.FACE + 0.62 + 0.6 + 16.0
const FIRST_BAY := 65.35  # metres from her middle to that of bay 0
const BAY := 14.0
const ROWS := 11
const ROW := 2.465
const HATCH := 10.6 - Tarrow.LEVEL
const TIER := 2.61

## One of them.
class Crane:
	var index := 0
	var root := Node3D.new()  # on its rails; x along the quay, -z over the water
	var boom := Node3D.new()
	var trolley := Node3D.new()
	var ropes := MeshInstance3D.new()
	var spreader := Node3D.new()
	var load_: MeshInstance3D
	var links: Array[MeshInstance3D] = []
	var boxes: Array[MeshInstance3D] = []  # one on each slot ashore
	var decked: Array[MeshInstance3D] = []  # and the same three while they are on the ship
	var lamps: Array[SpotLight3D] = []
	var legs: AnimatableBody3D
	var arm: AnimatableBody3D
	var stacked: AnimatableBody3D
	var at := 0.0  # metres along the quay
	var down := -1.0
	var out := 0.0  # where the trolley is, in z
	var height := HIGH  # of the spreader, which is the top of what hangs on it
	var sway := Vector2.ZERO  # metres the spreader hangs off, along x and z
	var carries := -1  # its colour, or -1
	var slots: Array[int] = [-1, -1, -1]  # colours of what stands ashore
	var aboard: Array[int] = [-1, -1, -1]
	var cycle := -1
	var words: Array[Label3D] = []
	var berths: Array[Vector2] = []  # see berths_of()
	var held := false  # someone works it by hand, or did so until just now
	var wait := 0.0


var port: TarrowPort
var cranes: Array[Crane] = []
var cab: CraneCab

var _quay: Transform3D
var _meshes: Dictionary[StringName, ArrayMesh] = {}
var _parts: Dictionary[StringName, Variant] = {}
var _drawing := -1
var _far_look := ShaderMaterial.new()
var _call := Vector2(-1, -1)
var _look := 0.0
var _last_hour := -1.0
var _hum: AudioStreamPlayer3D
var _hums_on: Node3D
var _bell := 0.0
var _solids: Array[Array] = []
var _box_shape := BoxShape3D.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_quay = Tarrow.quay(QUAY, 0.0)
	_far_look.shader = load("res://shaders/far_light.gdshader")
	_drawing = WorkerThreadPool.add_task(_draw, false, "Cranes of Tarrowmouth")


func _exit_tree() -> void:
	if _drawing >= 0:
		WorkerThreadPool.wait_for_task_completion(_drawing)
		_drawing = -1
	if cab and port.game:
		port.game.counters.others.erase(&"crane")


func is_ready() -> bool:
	return not cranes.is_empty()


# --- What the clock says --------------------------------------------------------------------------------------------

## [hours the ship has been alongside, hours until she sails], or -1 twice while there is none.
static func call_at(day: int, hour: float) -> Vector2:
	if not TarrowTimes.is_berthed(SHIP, day, hour):
		return Vector2(-1, -1)
	for one: Array in TarrowTimes.SHIPS[SHIP].calls:
		for now: float in [hour, hour + 24.0]:
			if now >= one[0] and now < one[1]:
				return Vector2(now - one[0], one[1] - now)
	return Vector2(-1, -1)


## How far a boom is down, from 0 to 1. One after the other, and only once the crane stands where it is wanted.
static func boom_at(index: int, now: Vector2) -> float:
	if now.x < 0.0:
		return 0.0
	return minf(smoothstep(0.0, 1.0, (now.x - 0.2 - index * 0.03) / SWING), smoothstep(0.0, 1.0, (now.y - 0.28 - index * 0.02) / SWING))


## Where it stands, in metres along the quay.
static func place_at(index: int, now: Vector2) -> float:
	var there := 0.0 if now.x < 0.0 else minf(smoothstep(0.0, ROLLS, now.x - 0.01), smoothstep(0.0, ROLLS, now.y - 0.01))
	return lerpf(PLACES[index], bay_along(index), there)


static func bay_along(index: int) -> float:
	return float(TarrowTimes.SHIPS[SHIP].along) + FIRST_BAY - BAYS[index] * BAY


## Seconds of work done so far, and how many containers this crane moves in the whole call.
static func work_at(index: int, now: Vector2) -> Array:
	var whole := (now.x + now.y - SETTLES * 2.0) * HOUR - index * 9.0
	return [(now.x - SETTLES) * HOUR - index * 9.0, int(whole / CYCLE / 6.0) * 6]


## How many containers stand on each other there: the same sum as CargoDesigns.tiers().
static func tiers(bay: int, row: int) -> int:
	var random := absi(hash([bay, row / 2, "tiers"])) % 10
	var most := 2 if bay == 0 else 3 if bay == 1 else 4
	if bay == 5:
		return 1 if row < 6 else 0
	return maxi(most - (1 if random < 3 else 0) - (1 if random == 0 else 0), 1)


## The three places of its bay a crane takes from and brings back to: [z, height of what stands below].
static func berths_of(index: int) -> Array[Vector2]:
	var bay := BAYS[index]
	var out: Array[Vector2] = []
	for row: int in ([3, 5, 7] if bay > 1 else [4, 5, 6]):  # she is narrow at the bow
		out.append(Vector2(-SHIP_OUT + (row - ROWS / 2) * ROW, HATCH + tiers(bay, row) * TIER))
	return out


static func colour_of(index: int, slot: int) -> int:
	return posmod(hash([index, slot, "colour"]), CraneKit.BOX_COLOURS.size())


## A value between given ones: [second, value], ..., eased from each to the next.
static func _track(points: Array, t: float) -> float:
	for i in range(1, points.size()):
		if t < points[i][0]:
			return lerpf(points[i - 1][1], points[i][1], smoothstep(points[i - 1][0], points[i][0], t))
	return points[-1][1]


## Puts a crane as it is at some moment: three containers ashore, then the same three aboard again, and so on. Nothing ever appears or vanishes.
func _work(one: Crane, now: Vector2) -> void:
	var i := one.index
	one.sway = Vector2.ZERO
	one.out = SLOTS[0]
	one.height = HIGH
	one.at = place_at(i, now)
	one.carries = -1
	one.cycle = -1
	for s in SLOTS.size():
		one.slots[s] = -1
		one.aboard[s] = colour_of(i, s) if now.x >= 0.0 else -1
	if now.x < 0.0:
		return
	var work := work_at(i, now)
	var t: float = work[0]
	if t < 0.0 or t >= work[1] * CYCLE:
		return
	var cycle := int(t / CYCLE)
	t -= cycle * CYCLE
	var k := cycle % 6
	var low := GROUND + CraneKit.BOX.y
	one.cycle = cycle
	if k < 3:
		var berth: Vector2 = one.berths[k]
		var deck := berth.y + CraneKit.BOX.y
		one.out = _track([[0.0, SLOTS[maxi(k - 1, 0)]], [11.0, berth.x], [34.0, berth.x], [46.0, SLOTS[k]]], t)
		one.height = _track([[0.0, HIGH], [9.0, HIGH], [20.0, deck], [24.0, deck], [34.5, HIGH], [43.0, HIGH], [57.0, low], [60.5, low], [70.0, HIGH]], t)
		for s in k + int(t > 59.0):
			one.slots[s] = colour_of(i, s)
		for s in k + int(t > 22.5):
			one.aboard[s] = -1
		if t > 22.5 and t <= 59.0:
			one.carries = colour_of(i, k)
	else:
		var from := 5 - k
		var berth: Vector2 = one.berths[from]
		var deck := berth.y + CraneKit.BOX.y
		one.out = _track([[0.0, SLOTS[from]], [24.0, SLOTS[from]], [37.0, berth.x], [59.0, berth.x], [70.0, SLOTS[maxi(from - 1, 0)]]], t)
		one.height = _track([[0.0, HIGH], [11.0, low], [14.5, low], [25.0, HIGH], [35.0, HIGH], [47.0, deck], [51.0, deck], [61.0, HIGH]], t)
		for s in from + int(t < 13.0):
			one.slots[s] = colour_of(i, s)
		for s in from + int(t < 49.5):
			one.aboard[s] = -1
		if t >= 13.0 and t < 49.5:
			one.carries = colour_of(i, from)


# --- Each frame ------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _drawing >= 0:
		if WorkerThreadPool.is_task_completed(_drawing):
			WorkerThreadPool.wait_for_task_completion(_drawing)
			_drawing = -1
			_build()
		return
	_look -= delta
	var hour: float = port.hour.call()
	if _look <= 0.0:
		_look = 0.25
		_call = call_at(port.day.call(), hour)
		_far_look.set_shader_parameter("night", port.materials.night)
		_light_up(_eye())
	elif _call.x >= 0.0 and _last_hour >= 0.0:
		var gone := hour - _last_hour
		_call = Vector2(_call.x + gone, _call.y - gone) if absf(gone) < 0.05 else call_at(port.day.call(), hour)
	_last_hour = hour
	_bell -= delta
	var eye := _eye()
	for one in cranes:
		one.wait -= delta
		if one.wait > 0.0:
			continue
		var away := one.root.global_position.distance_to(eye)
		one.wait = 0.0 if away < 420.0 else 0.05 if away < 1000.0 else 0.25 if away < 2600.0 else 1.0
		_set_boom(one, boom_at(one.index, _call))
		if one.held:
			continue
		_work(one, _call)
		show_work(one, away)


## [hours alongside, hours left] of the ship that lies there now.
func alongside() -> Vector2:
	return _call


func _eye() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return camera.global_position if camera else port.game.player.global_position


## Brings the nodes of a crane to what its numbers say.
func show_work(one: Crane, away := 0.0) -> void:
	var was_at := one.root.position
	one.root.position = _quay * Vector3(one.at, 0, 0)
	if away < 160.0 and was_at.distance_to(one.root.position) > 0.0005 and _bell <= 0.0:
		_bell = 2.2
		AudioDirector.play_at(&"cable_car_bell", one.root.to_global(Vector3(0, 6.0, 20.0)), -8.0, 1.5)
	one.trolley.position.z = one.out
	var long := CraneKit.TROLLEY_LOW - one.height - 1.4
	one.ropes.basis = Basis(Vector3.RIGHT, Vector3(-one.sway.x, long, -one.sway.y), Vector3.BACK)
	one.spreader.position = Vector3(one.sway.x, one.height, one.sway.y)
	var held_was: int = one.load_.get_meta(&"colour", -1)
	_paint(one.load_, one.carries)
	if held_was != one.carries and away < 260.0:
		AudioDirector.play_at(&"impact_prop_real", one.spreader.global_position, 1.0, 0.55)
	for s in SLOTS.size():
		if _paint(one.boxes[s], one.slots[s]):
			one.boxes[s].transform = _quay * Transform3D(Basis.IDENTITY, Vector3(bay_along(one.index), GROUND, SLOTS[s]))
		if _paint(one.decked[s], one.aboard[s]):
			one.decked[s].transform = _quay * Transform3D(Basis.IDENTITY, Vector3(bay_along(one.index), one.berths[s].y, one.berths[s].x))


## Shows a container of this colour, or none. True if one has come.
func _paint(box: MeshInstance3D, colour: int) -> bool:
	if box.get_meta(&"colour", -1) == colour:
		return false
	box.set_meta(&"colour", colour)
	box.visible = colour >= 0
	if colour >= 0:
		box.mesh = box_mesh(colour)
	return colour >= 0


func _set_boom(one: Crane, down: float) -> void:
	if absf(one.down - down) < 0.00001:
		return
	one.down = down
	one.boom.rotation.x = FOLDED * (1.0 - down)
	var head := CraneKit.CROWN + Vector3(0, -0.3, -0.6)
	for j in CraneKit.ANCHORS.size():
		var tail := CraneKit.HINGE + one.boom.basis * Vector3(0, CraneKit.ANCHOR_HIGH, -CraneKit.ANCHORS[j])
		var whole := (CraneKit.HINGE + Vector3(0, CraneKit.ANCHOR_HIGH, -CraneKit.ANCHORS[j])).distance_to(head) + 0.02
		var upper := whole * CraneKit.JOINTS[j]
		# The joint between the two links hangs down between neck and boom as the stay goes slack.
		var run := tail - head
		var away := run.length()
		var along := (upper * upper - (whole - upper) * (whole - upper) + away * away) / (2.0 * away)
		var across := Vector3(0, -run.z, run.y) / away
		var joint := head + run / away * along - across * signf(across.y) * sqrt(maxf(upper * upper - along * along, 0.0))
		_lay(one.links[j * 2], head, joint)
		_lay(one.links[j * 2 + 1], joint, tail)


static func _lay(link: Node3D, from: Vector3, to: Vector3) -> void:
	var back := from - to
	link.transform = Transform3D(Basis(Vector3.RIGHT, back.normalized().cross(Vector3.RIGHT), back), from)


func box_mesh(colour: int) -> ArrayMesh:
	return _meshes[StringName("box%d" % colour)]


## Four times a second: lamps, what is solid, what is heard.
func _light_up(eye: Vector3) -> void:
	var night := port.materials.night
	var here := port.game.player.global_position
	var nearest: Crane
	var least := 190.0
	for one in cranes:
		var away := one.root.global_position.distance_to(here)
		for lamp in one.lamps:
			lamp.visible = night > 0.05 and one.root.global_position.distance_to(eye) < 420.0
			lamp.light_energy = 40.0 * night
		for words in one.words:
			words.modulate = (words.get_meta(&"ink") as Color) * lerpf(1.0, 0.42, night)
			words.modulate.a = 1.0
		_make_solid(one, away)
		if away < least and (one.cycle >= 0 or one.held):
			least = away
			nearest = one
	var on: Node3D = nearest.trolley if nearest else null
	if on != _hums_on:
		_hums_on = on
		AudioDirector.stop_on(_hum, 0.5)
		_hum = AudioDirector.play_on(&"tram_motor", on, 2.0) if on else null
		if _hum:
			_hum.position.y = 46.0


# --- What one can run into ---------------------------------------------------------------------------------------------

func _make_solid(one: Crane, away: float) -> void:
	if away > SOLID + 60.0 and one.legs:
		for body: Node in [one.legs, one.arm, one.stacked]:
			body.queue_free()
		one.legs = null
		one.arm = null
		one.stacked = null
	elif away < SOLID and one.legs == null:
		one.legs = _body(one.root)
		for solid in _solids:
			City._shape(one.legs, solid[1], solid[0])
		one.arm = _body(one.boom)
		var beam := BoxShape3D.new()
		beam.size = Vector3(8.4, 2.4, CraneKit.BOOM)
		City._shape(one.arm, beam, Transform3D(Basis.IDENTITY, Vector3(0, 0, -CraneKit.BOOM * 0.5)))
		one.stacked = _body(self)
		for s in SLOTS.size():
			var shape := CollisionShape3D.new()
			shape.shape = _box_shape
			shape.disabled = true
			one.stacked.add_child(shape)
	if one.stacked == null:
		return
	for s in SLOTS.size():
		var shape: CollisionShape3D = one.stacked.get_child(s)
		if one.slots[s] < 0:
			shape.disabled = true
		elif shape.disabled:  # solid once nobody is in it
			shape.global_transform = one.boxes[s].global_transform.translated_local(Vector3.UP * CraneKit.BOX.y * 0.5)
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = _box_shape
			query.transform = shape.global_transform
			query.collision_mask = 0b110
			shape.disabled = not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _body(under: Node3D) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta(&"underfoot", &"metal")
	body.set_meta(&"struck", &"metal")
	under.add_child(body)
	return body


## [where, shape] of everything that stands, in the space of a crane. Nothing between the rails below the ties but the legs.
static func solids() -> Array[Array]:
	var out: Array[Array] = []
	var put := func(low: Vector3, high: Vector3) -> void:
		var shape := BoxShape3D.new()
		shape.size = high - low
		out.append([Transform3D(Basis.IDENTITY, (low + high) * 0.5), shape])
	var beam := func(a: Vector3, b: Vector3, wide: float, deep: float) -> void:
		var shape := BoxShape3D.new()
		shape.size = Vector3(wide, a.distance_to(b), deep)
		var y := (b - a).normalized()
		var x := (Vector3.RIGHT - y * y.x).normalized()
		out.append([Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5), shape])
	for z: float in [CraneKit.WATER_RAIL, CraneKit.LAND_RAIL]:
		put.call(Vector3(-CraneKit.LEG_OUT - 1.0, 2.5, z - 0.85), Vector3(CraneKit.LEG_OUT + 1.0, 4.3, z + 0.85))
	for side: float in [-1.0, 1.0]:
		for z: float in [CraneKit.WATER_RAIL, CraneKit.LAND_RAIL]:
			put.call(Vector3(side * 9.4 - 3.0, 0.0, z - 0.5), Vector3(side * 9.4 + 3.0, 2.5, z + 0.5))
		for water: bool in [true, false]:
			var leg := CraneKit.leg(side, water)
			beam.call(leg[0], leg[1], 1.75, 1.95)
			var neck := CraneKit.neck(side, water, 2)
			beam.call(neck[0], neck[1], 1.3, 1.6)
			beam.call(neck[1], neck[2], 1.1, 1.1)
		put.call(Vector3(side * 9.0 - 0.55, 15.7, 4.6), Vector3(side * 9.0 + 0.55, 17.5, 31.0))
	put.call(Vector3(-9.2, 15.6, 3.5), Vector3(9.2, 17.9, 4.9))
	put.call(Vector3(-9.2, 15.8, 30.2), Vector3(9.2, 17.6, 31.4))
	put.call(Vector3(-5.8, CraneKit.GIRDER_LOW, CraneKit.HINGE.z), Vector3(5.8, CraneKit.GIRDER_HIGH, CraneKit.GIRDER_END))
	put.call(CraneKit.HOUSE.position, CraneKit.HOUSE.end)
	put.call(CraneKit.CROWN + Vector3(-4.3, -0.8, -1.8), CraneKit.CROWN + Vector3(4.3, 1.05, 1.8))
	put.call(Vector3(11.1, 0.0, 6.0), Vector3(12.7, 2.4, 11.4))  # the stairs, which have a gate
	return out


# --- Building ----------------------------------------------------------------------------------------------------------

## On a worker thread: every mesh, once for all five.
func _draw() -> void:
	_parts[&"frame"] = CraneKit.frame()
	_parts[&"boom"] = CraneKit.boom()
	_parts[&"trolley"] = CraneKit.trolley()
	_parts[&"spreader"] = CraneKit.spreader()
	_parts[&"mark"] = CraneKit.mark()
	_parts[&"link"] = CraneKit.link()
	_parts[&"ropes"] = CraneKit.ropes()
	_parts[&"far_frame"] = CraneKit.far_frame()
	_parts[&"far_boom"] = CraneKit.far_boom()
	for i in CraneKit.BOX_COLOURS.size():
		_parts[StringName("box%d" % i)] = CraneKit.container(CraneKit.BOX_COLOURS[i])


func _build() -> void:
	_solids = solids()
	_box_shape.size = CraneKit.BOX
	for name in _parts:
		var mesh := ArrayMesh.new()
		if _parts[name] is MeshBatch:
			(_parts[name] as MeshBatch).add_to(mesh, port.materials.glow if name == &"mark" else port.materials.building)
		else:
			var part: CraneKit.Part = _parts[name]
			part.main.add_to(mesh, port.materials.building)
			part.glow.add_to(mesh, port.materials.glow)
			if not part.fine.is_empty():
				var fine := ArrayMesh.new()
				part.fine.add_to(fine, port.materials.building)
				_meshes[StringName(name + "_fine")] = fine
		_meshes[name] = mesh
	_parts.clear()
	for i in PLACES.size():
		cranes.append(_raise(i))
	cab = CraneCab.new()
	cab.cranes = self
	cab.crane = cranes[HERS]
	add_child(cab)
	port.game.counters.others[&"crane"] = cab


func _raise(index: int) -> Crane:
	var one := Crane.new()
	one.index = index
	one.berths = berths_of(index)
	one.root.basis = _quay.basis
	add_child(one.root)
	_show(one.root, &"frame", 0.0, NEAR)
	_show(one.root, &"frame_fine", 0.0, FINE).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_show(one.root, &"far_frame", NEAR, 0.0)
	one.boom.position = CraneKit.HINGE
	one.root.add_child(one.boom)
	_show(one.boom, &"boom", 0.0, NEAR)
	_show(one.boom, &"boom_fine", 0.0, FINE).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_show(one.boom, &"far_boom", NEAR, 0.0)
	for k in CraneKit.ANCHORS.size() * 2:
		one.links.append(_show(one.root, &"link", 0.0, 2600.0))
	one.root.add_child(one.trolley)
	_show(one.trolley, &"trolley", 0.0, 1800.0)
	one.ropes.mesh = _meshes[&"ropes"]
	one.ropes.position.y = CraneKit.TROLLEY_LOW
	one.ropes.visibility_range_end = 700.0
	one.trolley.add_child(one.ropes)
	one.trolley.add_child(one.spreader)
	_show(one.spreader, &"spreader", 0.0, NEAR)
	one.load_ = _show(one.spreader, &"box0", 0.0, 2200.0)
	one.load_.position.y = -CraneKit.BOX.y
	one.load_.visible = false
	for s in SLOTS.size():
		var box := _show(self, &"box0", 0.0, 1200.0)
		box.visible = false
		one.boxes.append(box)
		var high := _show(self, &"box0", 0.0, 2200.0)
		high.visible = false
		one.decked.append(high)
	_letter(one)
	_halos(one.root, [[CraneKit.CROWN + Vector3(-2.2, 4.8, 1.3), CraneKit.ALARM], [CraneKit.CROWN + Vector3(2.2, 4.8, 1.3), CraneKit.ALARM],
		[Vector3(0, 46.5, 12.0), CraneKit.WHITE], [Vector3(0, 46.5, 28.0), CraneKit.WHITE], [Vector3(-9, 15.0, 4.0), CraneKit.WARM], [Vector3(9, 15.0, 4.0), CraneKit.WARM]])
	_halos(one.boom, [[Vector3(-3.6, 2.1, -CraneKit.BOOM + 0.5), CraneKit.ALARM], [Vector3(3.6, 2.1, -CraneKit.BOOM + 0.5), CraneKit.ALARM],
		[Vector3(0, -1.6, -15), CraneKit.WHITE], [Vector3(0, -1.6, -33), CraneKit.WHITE]])
	for under: Array in [[one.root, Vector3(0, 46.0, 17.0)], [one.boom, Vector3(0, -1.5, -18.0)]]:
		var lamp := SpotLight3D.new()
		lamp.position = under[1]
		lamp.rotation.x = -PI * 0.5
		lamp.spot_range = 62.0
		lamp.spot_angle = 34.0
		lamp.spot_attenuation = 0.6
		lamp.light_color = CraneKit.WHITE
		lamp.light_volumetric_fog_energy = 0.4
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 320.0
		lamp.distance_fade_length = 80.0
		lamp.visible = false
		(under[0] as Node3D).add_child(lamp)
		one.lamps.append(lamp)
	return one


func _show(under: Node3D, mesh: StringName, from: float, to: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _meshes[mesh]
	node.visibility_range_begin = from
	node.visibility_range_end = to
	if from > 0.0:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(node)
	return node


## Number and name, each where it can be read from the ground, the sea and the town behind.
func _letter(one: Crane) -> void:
	var number := str(one.index + 1)
	var name := NAMES[one.index]
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		_words(one, number, Transform3D(turn, Vector3(side * 5.38, 53.6, 37.0)), 4.2, CraneKit.RED, 2200.0)
		_words(one, name, Transform3D(turn, Vector3(side * 4.2, 49.2, 15.5)), 1.6, CraneKit.CREAM, 900.0)
	_words(one, number, Transform3D(Basis.IDENTITY, Vector3(0, 53.4, 44.1)), 3.6, CraneKit.RED, 2200.0)
	_words(one, "%s  %s" % [number, name], Transform3D(Basis.IDENTITY, Vector3(0, 16.7, 31.45)), 1.25, CraneKit.CREAM, 700.0)
	_words(one, "%s  %s" % [number, name], Transform3D(Basis(Vector3.UP, PI), Vector3(0, 16.75, 3.45)), 1.6, CraneKit.CREAM, 900.0)


func _words(one: Crane, text: String, at: Transform3D, high: float, ink: Color, to: float) -> void:
	var words := Label3D.new()
	words.text = text
	words.font = UiStyle.strong()
	words.font_size = 128
	words.pixel_size = high / 94.0
	words.outline_size = 0
	words.double_sided = false
	words.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	words.transform = at
	words.visibility_range_end = to
	words.set_meta(&"ink", ink)
	words.modulate = ink
	one.root.add_child(words)
	one.words.append(words)


## Lights that show from Port Maren: [where, colour].
func _halos(under: Node3D, lights: Array) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = _far_look
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = quad
	many.instance_count = lights.size()
	for i in lights.size():
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, lights[i][0]))
		many.set_instance_color(i, lights[i][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 40.0
	node.visibility_range_begin = 60.0
	under.add_child(node)
