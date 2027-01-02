class_name TarrowShips
extends Node3D
## The ships that call at Tarrowmouth, by TarrowTimes, and the tugs that fetch them (TarrowCourses). Where everything is follows from the clock alone.
## Far off a ship is one light mesh, within DETAIL a full one, and within SOLID of Ines boats run against her and feet stand on her.

const IDS: Array[StringName] = [&"container_ship", &"liner", &"tanker", &"grain_ship"]
const SHOWN := 4300.0  # metres from the port
const DETAIL := 900.0
const GEAR := 420.0  # rails and everything small on deck
const SOLID := 520.0
const LOOK_EVERY := 0.1  # seconds between two looks at wakes, bodies and who is aboard
const ASHORE := 0.15  # hours before she sails that visitors are told to go
const TUG := &"harbour_tug"
const TUG_SOLID := 220.0

var port: TarrowPort

static var _looks: Dictionary[StringName, ShaderMaterial] = {}
static var _parts: Dictionary[StringName, ShipParts] = {}  # forms and places; their meshes are thrown away once drawn


class Vessel:
	var id: StringName
	var node := Node3D.new()
	var big: MeshInstance3D
	var far: MeshInstance3D
	var fine: Array[GeometryInstance3D] = []  # gear, rails, names
	var lines: MeshInstance3D  # the mooring lines
	var wave: MeshInstance3D  # of her bow
	var wake: TarrowWake
	var body: AnimatableBody3D
	var state := &"away"
	var done := 0.0
	var gone := 1.0
	var faded := -1.0
	var speed := 0.0
	var was := Vector3.INF


var vessels: Dictionary[StringName, Vessel] = {}
var gangways: TarrowGangways
var craft: TarrowCraft  ## the small boats, and the tug for anybody to take

var _tugs: Array[VehicleModel] = []
var _washes: Array[MeshInstance3D] = []
var _tug_was: Array[Vector3] = [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]
var _hawsers: Array[TowLine] = []
var _tug_bodies: Array[AnimatableBody3D] = []
var _jobs: Dictionary[StringName, int] = {}
var _ready_parts: Dictionary[StringName, Array] = {}  # ship -> [full, light], put there by a worker
var _lock := Mutex.new()
var _steps: Array[Callable] = []
var _wait := 0.0
var _turn := 0
var _hour := -1.0
var _day := 0
var _people: Array = []  # spots on the promenade
var _told := false


static func design(ship: StringName, lite := false) -> ShipParts:
	match ship:
		&"liner": return LinerDesign.build(lite)
		&"tanker": return CargoDesigns.tanker(lite)
		&"grain_ship": return CargoDesigns.grain_ship(lite)
	return CargoDesigns.container_ship(lite)


## The form of a ship and the places aboard her, drawn or not.
static func parts(ship: StringName) -> ShipParts:
	if not _parts.has(ship):
		_parts[ship] = design(ship)
	return _parts[ship]


func _ready() -> void:
	process_priority = 5  # after the clock
	for id in IDS:
		var one := Vessel.new()
		one.id = id
		one.node.name = String(id).to_pascal_case()
		one.node.visible = false
		one.node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # moved once a frame, by the clock
		add_child(one.node)
		vessels[id] = one
	gangways = TarrowGangways.new()
	gangways.ships = self
	add_child(gangways)
	craft = TarrowCraft.new()
	craft.port = port
	add_child(craft)


func _exit_tree() -> void:
	for id in _jobs:
		WorkerThreadPool.wait_for_task_completion(_jobs[id])
	_jobs.clear()
	for body: Node in _tug_bodies + vessels.values().map(func(one: Vessel) -> Node: return one.body):
		if body and not body.is_inside_tree():
			body.queue_free()


# --- Where they are -------------------------------------------------------------------------------------------------

## Her place in the world with nobody aboard to feel the sea: what is true of it at any hour. INF if she is away.
static func pose(ship: StringName, day: int, hour: float) -> Transform3D:
	var state := TarrowTimes.state(ship, day, hour)
	if state[0] == &"away":
		return Transform3D(Basis.IDENTITY, Vector3.INF)
	var on := TarrowCourses.at(ship, state[0], state[1])
	return TarrowCourses.world(on[0], on[1])


func is_berthed(ship: StringName) -> bool:
	return vessels[ship].state == &"berthed"


## Where something is aboard: &"gangway", &"bow", &"stern", &"pool", &"port", &"starboard" on the liner; &"ladder", &"bow", &"stern", &"house" and &"bay_0" to
## &"bay_9" on the container ship; &"manifold", &"bow" on the tanker; &"hatch", &"bow" on the grain ship. -Z is the way one looks.
func deck_spot(ship: StringName, spot: StringName) -> Transform3D:
	return vessels[ship].node.global_transform * (parts(ship).spots[spot] as Transform3D)


## The day and hour, also in the frame after midnight in which the day has not been counted on yet.
func _now() -> Array:
	var hour: float = port.hour.call()
	var day: int = port.day.call()
	if _hour > 20.0 and hour < 4.0 and day == _day:
		return [day + 1, hour]
	_hour = hour
	_day = day
	return [day, hour]


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var eye := camera.global_position if camera else port.game.player.global_position if port.game else Vector3.ZERO
	visible = TarrowPort.away(eye) < SHOWN
	if not visible:
		return
	_build()
	var now := _now()
	_wait -= delta
	var look := _wait <= 0.0
	if look:
		_wait = LOOK_EVERY
		_turn += 1
		var night := port.materials.night
		for material: ShaderMaterial in looks().values():
			material.set_shader_parameter("night", night)
	for i in IDS.size():
		_move(vessels[IDS[i]], now[0], now[1])
		if look:
			_tend(vessels[IDS[i]], now[0], now[1])
	_move_tugs(now[0], now[1])
	if look:
		gangways.tend(_told)


func _move(one: Vessel, day: int, hour: float) -> void:
	var state := TarrowTimes.state(one.id, day, hour)
	var before := one.state
	var was := one.done
	one.state = state[0]
	one.done = state[1]
	if one.state == &"away":
		one.node.visible = false
		if before != &"away":
			_drop(one)
		return
	if one.state == before and one.state == &"berthed" and one.node.visible:
		return
	var on := TarrowCourses.at(one.id, one.state, one.done)
	var at := TarrowCourses.world(on[0], on[1])
	# At sea she rolls a little and lifts; in the basin she lies as still as a house.
	var loose := 0.0
	if one.state != &"berthed":
		loose = (1.0 - smoothstep(0.35, 0.75, one.done)) if one.state == &"arriving" else smoothstep(0.3, 0.6, one.done)
	if loose > 0.0:
		var beat := float(IDS.find(one.id))
		at = at * Transform3D(Basis(Vector3.BACK, sin(Sea.clock * 0.42 + beat) * 0.011 * loose) * Basis(Vector3.RIGHT, sin(Sea.clock * 0.31 + beat * 2.0) * 0.0035 * loose),
			Vector3(0, sin(Sea.clock * 0.36 + beat * 3.0) * 0.30 * loose, 0))
	one.node.global_transform = at
	if one.wave and one.wave.visible:
		one.wave.global_transform = flat(at)
	one.node.visible = one.big != null
	one.gone = on[3]
	if one.state != before:
		_changed(one, before, was)


## What happens only when somebody is there to see it: at a jump of the clock nothing sounds.
func _changed(one: Vessel, before: StringName, _was: float) -> void:
	one.was = Vector3.INF
	if one.lines:
		one.lines.visible = one.state == &"berthed"
	if before == &"berthed" and one.state == &"leaving":
		put_ashore(one.id)
		if one.done < 0.02:
			AudioDirector.play_at(&"ferry_horn", one.node.global_transform * Vector3(0, 34, 20), 6.0, 0.62)
	elif before == &"berthed":
		put_ashore(one.id)


func _drop(one: Vessel) -> void:
	one.was = Vector3.INF
	if one.wake:
		one.wake.visible = false
		one.wave.visible = false
	if one.body and one.body.is_inside_tree():
		one.node.remove_child(one.body)


## Ten times a second: her wake, whether she is solid, how much of her the haze takes.
func _tend(one: Vessel, day: int, hour: float) -> void:
	if one.big == null or one.state == &"away":
		return
	var here := one.node.global_position
	one.speed = here.distance_to(one.was) / LOOK_EVERY if one.was.is_finite() else 0.0
	one.was = here
	if one.gone != one.faded:
		one.faded = one.gone
		var fading := looks()[&"fading"] if one.gone > 0.0 else null
		if fading:
			fading = one.node.get_meta(&"fading") if one.node.has_meta(&"fading") else null
			if fading == null:
				fading = looks()[&"fading"].duplicate()
				one.node.set_meta(&"fading", fading)
			fading.set_shader_parameter("gone", one.gone)
			fading.set_shader_parameter("night", port.materials.night)
		one.big.material_override = fading
		one.far.material_override = fading
		for node in one.fine:
			node.visible = fading == null
	var moving := one.state != &"berthed" and one.gone < 0.5
	one.wave.visible = moving and one.speed > 3.5
	one.wake.visible = moving
	if moving and (_turn + IDS.find(one.id)) % 2 == 0:
		one.wake.follow(one.id, day, hour, parts(one.id).hull)
	var her: Vector3 = port.game.player.global_position if port.game else here
	var near := one.node.to_local(her).abs()
	var size := TarrowCourses.size_of(one.id)
	var close := maxf(near.x - size.y * 0.5, near.z - size.x * 0.5) < SOLID
	if close and one.body == null:
		one.body = _body(one.id)
	if one.body and close != one.body.is_inside_tree():
		if close:
			one.node.add_child(one.body)
		else:
			one.node.remove_child(one.body)
	if one.id == &"liner" and one.state == &"berthed":
		_tell(one)


func _tell(one: Vessel) -> void:
	var call: Array = TarrowTimes.SHIPS[one.id].calls[0]
	var left: float = (1.0 - one.done) * (call[1] - call[0])
	if left > ASHORE:
		_told = false
	elif not _told:
		_told = true
		if is_aboard(one.id, port.game.player.global_position):
			Events.message.emit("Steward: All visitors ashore, please! We sail in a few minutes.", 5.0)
			AudioDirector.play_at(&"ferry_horn", one.node.global_transform * Vector3(0, 34, 20), 2.0, 0.62)


## The same place at the height of the sea and level, which is how the shader of the foam wants it.
static func flat(at: Transform3D) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, at.basis.get_euler().y), Vector3(at.origin.x, 0, at.origin.z))


# --- Aboard ---------------------------------------------------------------------------------------------------------

## Whether somebody stands on her, or is in the air over her.
func is_aboard(ship: StringName, at: Vector3) -> bool:
	var one := vessels[ship]
	if one.state == &"away":
		return false
	var p := one.node.to_local(at)
	var hull := parts(ship).hull
	return p.y > hull.top - 0.6 and p.y < 60.0 and absf(p.z) < hull.length * 0.5 and absf(p.x) < hull.wide(hull.top, p.z) + 0.2


## Nobody sails with her who has not paid: Ines is set down on the quay, and whoever else is about on deck has gone below.
func put_ashore(ship: StringName) -> void:
	if port.game == null:
		return
	for person: Variant in port.game.population.people.duplicate():
		if is_instance_valid(person) and is_aboard(ship, (person as Node3D).global_position):
			port.game.population.people.erase(person)
			(person as Node3D).queue_free()
	var player := port.game.player
	if player.car == null and not player.health.dead and is_aboard(ship, player.global_position):
		player.place(gangways.foot(ship))
		Events.message.emit("You were put ashore before she sailed.", 4.0)


## What people do on the liner's promenade while she is open to visitors.
func spots_near(at: Vector3, reach: float) -> Array:
	var one: Vessel = vessels[&"liner"]
	if one.state != &"berthed" or _told or one.big == null or one.node.global_position.distance_to(at) > reach + 120.0:
		return []
	if _people.is_empty():
		_people = _crowd(one.node.global_transform)
	return _people.filter(func(spot: DailyLife.Spot) -> bool: return spot.at.origin.distance_to(at) < reach)


static func _crowd(ship: Transform3D) -> Array:
	var out := []
	var random := RandomNumberGenerator.new()
	random.seed = 61
	var hull := parts(&"liner").hull
	var deck := LinerDesign.DECK
	for side: float in [-1.0, 1.0]:
		for i in 9:  # at the rail, looking out
			var z := -44.0 + i * 14.5 + random.randf_range(-2.0, 2.0)
			if side < 0.0 and absf(z - LinerDesign.GATE) < 4.0:
				continue
			var at := ship * Transform3D(Basis(Vector3.UP, -PI * 0.5 * side), Vector3(side * (hull.wide(deck, z) - 0.62), deck, z))
			out.append(DailyLife.spot(at, [&"Idle_FoldArms", &"Idle_TalkingPhone", &"Stand"][i % 3], [&"civilian", &"civilian", &"office"][i % 3], Vector2(8.3, 19.7), 0.6))
		for row in LinerDesign.chair_rows():  # on the foot ends of the chairs
			for k: int in [0, 1, 3, 4]:
				if random.randf() < 0.55:
					var at := ship * Transform3D(Basis(Vector3.UP, -PI * 0.5 * side), Vector3(side * (LinerDesign.WALL + 1.55), deck - 0.08, row - 3.4 + k * 1.36))
					out.append(DailyLife.spot(at, &"Sitting_Idle" if k % 2 else &"Sitting_Talking", &"civilian", Vector2(9.0, 19.3), 0.55))
		# Two pairs who talk.
		for z: float in [-58.0, 68.0]:
			for k: float in [-0.5, 0.5]:
				out.append(DailyLife.spot(ship * Transform3D(Basis(Vector3.UP, PI if k < 0.0 else 0.0), Vector3(side * 11.9, deck, z + k)), &"Idle_Talking", &"civilian", Vector2(8.4, 19.6), 0.7))
		# One walks the length of the deck and back.
		var walk := DailyLife.spot(ship * Transform3D(Basis.IDENTITY, Vector3(side * 12.1, deck, 60.0)), &"Stand", &"civilian", Vector2(8.5, 19.0), 0.9)
		walk.goes = &"back"
		walk.pace = 1.2
		walk.rest = 0.3
		walk.way = PackedVector3Array([ship * Vector3(side * 12.1, deck, 60.0), ship * Vector3(side * 12.1, deck, 25.0), ship * Vector3(side * 12.1, deck, -45.0)])
		out.append(walk)
	return out


# --- Building -------------------------------------------------------------------------------------------------------

## One small step a frame, once a worker has drawn a ship.
func _build() -> void:
	if not _steps.is_empty():
		_steps.pop_front().call()
		return
	for id in IDS:
		if vessels[id].big:
			continue
		if not _jobs.has(id):
			_jobs[id] = WorkerThreadPool.add_task(func() -> void:
				var full := design(id)
				var light := design(id, true)
				_lock.lock()
				_ready_parts[id] = [full, light]
				_lock.unlock(), false, "Draws a ship")
			return
		if WorkerThreadPool.is_task_completed(_jobs[id]):
			WorkerThreadPool.wait_for_task_completion(_jobs[id])
			_jobs.erase(id)
			_plan_steps(vessels[id], _ready_parts[id][0], _ready_parts[id][1])
		return
	if _tugs.is_empty() and ResourceLoader.exists("res://assets/vehicles/%s.tres" % TUG):
		_build_tugs()


func _plan_steps(one: Vessel, full: ShipParts, light: ShipParts) -> void:
	_parts[one.id] = full
	var small := MeshInstance3D.new()
	var rail := MeshInstance3D.new()
	_steps.append(func() -> void: small.mesh = _mesh(full.small, looks()[&"near"]))
	_steps.append(func() -> void: rail.mesh = _mesh(full.rails, looks()[&"rail"]))
	_steps.append(func() -> void:
		one.far = MeshInstance3D.new()
		one.far.mesh = _mesh(light.big, looks()[&"near"])
		one.far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.far.visibility_range_begin = DETAIL
		one.node.add_child(one.far))
	_steps.append(func() -> void:
		for name: Array in full.names:
			var words := letters(full, name)
			one.node.add_child(words)
			one.fine.append(words))
	_steps.append(func() -> void:
		for node: MeshInstance3D in [small, rail]:
			node.visibility_range_end = GEAR
			one.node.add_child(node)
			one.fine.append(node)
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.lines = _moor(one.id)
		one.lines.visible = one.state == &"berthed"
		one.node.add_child(one.lines)
		one.wave = TarrowWake.bow_wave(full.hull)
		add_child(one.wave)
		one.wake = TarrowWake.new()
		add_child(one.wake))
	_steps.append(func() -> void:
		one.big = MeshInstance3D.new()
		one.big.mesh = _mesh(full.big, looks()[&"near"])
		one.big.visibility_range_end = DETAIL
		one.node.add_child(one.big)
		for batch: ShipMesh in [full.big, full.small, full.rails]:
			batch.points = PackedVector3Array()
			batch.normals = PackedVector3Array()
			batch.uvs = PackedVector2Array()
			batch.uv2s = PackedVector2Array()
			batch.colours = PackedColorArray())


static func _mesh(batch: ShipMesh, look: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	batch.add_to(mesh, look)
	return mesh


## Everything at once, for tests and pictures that cannot wait.
func build_now() -> void:
	while not IDS.all(func(id: StringName) -> bool: return vessels[id].big != null):
		if _steps.is_empty() and not _jobs.is_empty():
			OS.delay_msec(2)
		_build()


static func _body(ship: StringName) -> AnimatableBody3D:
	var made := parts(ship)
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta(&"underfoot", &"wood" if ship == &"liner" else &"metal")
	for points in made.hulls:
		var shape := ConvexPolygonShape3D.new()
		shape.points = points
		City._shape(body, shape, Transform3D.IDENTITY)
	for box: Array in made.boxes:
		var shape := BoxShape3D.new()
		shape.size = box[1]
		City._shape(body, shape, box[0])
	return body


## Her lines to the bollards of the quay, as she lies there: three from either end and a spring from each.
static func _moor(ship: StringName) -> MeshInstance3D:
	var mesh := ShipMesh.new()
	mesh.flood = 0.1
	var hull := parts(ship).hull
	var entry: Dictionary = TarrowTimes.SHIPS[ship]
	var lies := TarrowCourses.berth(ship)
	var back := TarrowCourses.world(lies[0], lies[1]).affine_inverse()
	var count := roundi(Tarrow.quay_length(entry.quay) / TarrowQuays.PIECE)
	var piece := Tarrow.quay_length(entry.quay) / count
	var rope := ShipParts.paint(Color(0.62, 0.58, 0.46), ShipMesh.Kind.SOOT)
	var side := signf((back * Tarrow.quay(entry.quay, entry.along).origin).x)
	for end: float in [-1.0, 1.0]:
		for lead: Array in [[0.475, 26.0], [0.465, 17.0], [0.44, 9.0], [0.40, -30.0]]:
			var z: float = end * hull.length * lead[0]
			var from := Vector3(side * maxf(hull.wide(hull.top, z) - 0.1, 0.3), hull.top + 0.25, z)
			var wanted := back.affine_inverse() * Vector3(0, 0, end * (hull.length * 0.5 + lead[1]) if lead[1] > 0.0 else z + end * lead[1])
			var along := (Tarrow.quay(entry.quay, 0.0).affine_inverse() * wanted).x
			var bollard := clampi(int(along / piece), 0, count - 1)
			var to := back * (Tarrow.quay(entry.quay, (bollard + 0.5) * piece) * Vector3(0, 0.75, -Tarrow.FACE + 0.35))
			var line := PackedVector3Array()
			for i in 9:
				var t := i / 8.0
				line.append(from.lerp(to, t) + Vector3.DOWN * from.distance_to(to) * 0.10 * 4.0 * t * (1.0 - t))
			mesh.pipe(line, 0.055, rope, 5)
	var node := MeshInstance3D.new()
	node.mesh = _mesh(mesh, looks()[&"near"])
	node.visibility_range_end = GEAR
	return node


# --- The tugs -------------------------------------------------------------------------------------------------------

func _build_tugs() -> void:
	var spec := CarSpec.named(TUG)
	for i in 4:
		var tug := VehicleModel.new()
		tug.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		tug.build(spec.model, spec.wheel_positions)
		tug.put(&"paint", spec.paints[i % spec.paints.size()])
		add_child(tug)
		_tugs.append(tug)
		var wash := TarrowWake.wash()
		add_child(wash)
		_washes.append(wash)
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		body.collision_layer = 1
		body.collision_mask = 0
		body.set_meta(&"underfoot", &"metal")
		for points in tug.hulls:
			var shape := ConvexPolygonShape3D.new()
			shape.points = points
			City._shape(body, shape, Transform3D.IDENTITY)
		_tug_bodies.append(body)
		var rope := TowLine.new()
		rope.thick = 0.07
		add_child(rope)
		_hawsers.append(rope)


## [ship, doing, t] of what a pair of tugs is at, or an empty array. 0 is the first pair, 2 the second.
static func tug_work(pair: int, day: int, hour: float) -> Array:
	for ship in IDS:
		if TarrowCourses.TUGS[ship] != pair:
			continue
		for back in 2:
			var on := day - back
			var now := hour + back * 24.0
			var entry: Dictionary = TarrowTimes.SHIPS[ship]
			for ahead: int in [0, 1]:  # they set out before midnight for a ship that leaves after it
				if not entry.days.is_empty() and posmod(on + ahead, 7) not in entry.days:
					continue
				for call: Array in entry.calls:
					var t: float = (now - ahead * 24.0 - call[0] + TarrowTimes.WAY) / TarrowTimes.WAY
					if t > 0.27 and t < TarrowCourses.tug_hours(ship, &"arriving", true)[4]:
						return [ship, &"arriving", t]
					t = (now - ahead * 24.0 - call[1]) / TarrowTimes.WAY
					if t > -0.27 and t < maxf(TarrowCourses.tug_hours(ship, &"leaving", false)[4], TarrowCourses.tug_hours(ship, &"leaving", true)[4]):
						return [ship, &"leaving", t]
	return []


func _move_tugs(day: int, hour: float) -> void:
	for pair in _tugs.size() / 2:
		var work := tug_work(pair * 2, day, hour)
		for k in 2:
			var i := pair * 2 + k
			var tug := _tugs[i]
			var on: Array = TarrowCourses.tug_at(work[0], work[1], work[2], k == 1) if not work.is_empty() else TarrowCourses.tug_home(i) + [false]
			var at := TarrowCourses.world(on[0], on[1])
			var p := at.origin
			var along := -at.basis.z
			var bow := Sea.height(p.x + along.x * 8.0, p.z + along.z * 8.0)
			var stern := Sea.height(p.x - along.x * 8.0, p.z - along.z * 8.0)
			at.basis = at.basis * Basis(Vector3.RIGHT, atan2(bow - stern, 16.0)) * Basis(Vector3.BACK, sin(Sea.clock * 1.1 + i * 2.0) * 0.012)
			at.origin.y = (bow + stern) * 0.5 - CarSpec.named(TUG).draft
			if _wait == LOOK_EVERY:  # foam behind it while it runs, pulls or pushes
				_washes[i].visible = on[2] or Vector2(p.x - _tug_was[i].x, p.z - _tug_was[i].z).length() > 1.5 * LOOK_EVERY
				_tug_was[i] = p
				var close := port.game != null and port.game.player.global_position.distance_to(p) < TUG_SOLID
				if close != _tug_bodies[i].is_inside_tree():
					if close:
						tug.add_child(_tug_bodies[i])
					else:
						tug.remove_child(_tug_bodies[i])
			_washes[i].global_transform = flat(at)
			tug.global_transform = at
			_hawsers[i].visible = false
			if on[2] and vessels[work[0]].node.visible:
				var hull := parts(work[0]).hull
				var ship: Node3D = vessels[work[0]].node
				var from := at * HarbourTug.HOOK
				var to := ship.global_transform * Vector3(0, hull.top + 1.0, hull.stem(hull.top) + 1.0 if k == 0 else hull.stern(hull.top) - 0.5)
				_hawsers[i].draw(from, to, from.distance_to(to) + 0.35)


# --- Looks ----------------------------------------------------------------------------------------------------------

## The materials of all big ships: near, fading, rail.
static func looks() -> Dictionary[StringName, ShaderMaterial]:
	if _looks.is_empty():
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
		noise.frequency = 0.012
		noise.fractal_octaves = 5
		var stains := NoiseTexture2D.new()
		stains.width = 512
		stains.height = 512
		stains.seamless = true
		stains.generate_mipmaps = true
		stains.noise = noise
		for pair: Array in [[&"near", "ship"], [&"fading", "ship_fading"], [&"rail", "ship_rail"]]:
			var material := ShaderMaterial.new()
			material.shader = load("res://shaders/%s.gdshader" % pair[1])
			if pair[0] != &"rail":
				material.set_shader_parameter("noise_map", stains)
			_looks[pair[0]] = material
	return _looks


## A name painted on her shell: letters bent to the form of the hull. `entry`: see ShipParts.names.
static func letters(s: ShipParts, entry: Array) -> MeshInstance3D:
	var words := TextMesh.new()
	words.text = entry[0]
	words.font = UiStyle.strong()
	words.font_size = 64
	words.pixel_size = float(entry[4]) / 46.0
	words.depth = 0.0
	words.curve_step = 2.0
	words.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var side: float = entry[1]
	var tool := SurfaceTool.new()
	tool.create_from(words, 0)
	var arrays := tool.commit_to_arrays()
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var out: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in at.size():
		var y: float = entry[3] + at[i].y
		if absf(side) == 1.0:
			var z: float = entry[2] - side * at[i].x
			var x := s.hull.wide(y, z)
			var n := Vector3(1.0, (x - s.hull.wide(y + 0.2, z)) / 0.2, (x - s.hull.wide(y, z + 0.2)) / 0.2).normalized()
			n.x *= side
			at[i] = Vector3(x * side, y, z) + n * 0.05
			out[i] = n
		else:  # across the stern, or a wall that looks ahead
			var x := at[i].x if side == 0.0 else -at[i].x
			at[i] = Vector3(x, y, s.hull.aft(y, x) + 0.07 if side == 0.0 else entry[2])
			out[i] = Vector3.BACK if side == 0.0 else Vector3.FORWARD
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_NORMAL] = out
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = entry[5]
	paint.roughness = 0.5
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, paint)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 200.0 + float(entry[4]) * 400.0
	return node
