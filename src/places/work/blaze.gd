class_name Blaze
extends Node3D
## One fire that Ines is sent to: a car, a heap of crates and bins on the pavement, or a shed with flames in its windows. It burns
## at several seats. Water puts a seat out only where it burns, low down; through the flames above it, it does next to nothing.
## Left alone every seat grows, lights its neighbours again, and in the end there is nothing left to save.
##
## The origin lies on the ground in the middle of it, and -Z looks at the street. What is solid about it comes only once the ground is
## there and she is near. A house keeps every pane and every coat of paint.

const REACH := {&"car": 1.35, &"heap": 0.8, &"shed": 0.95}  # metres from a seat within which water counts
const SECONDS := {&"car": 11.0, &"heap": 4.2, &"shed": 4.6}  # of water on a seat in full flame
const SIZE := {&"car": 1.25, &"heap": 1.0, &"shed": 1.7}  # of the flames
const TITLES := {&"car": "A car on fire", &"heap": "Crates and bins on fire", &"shed": "A shed on fire"}
const FLAMES := 3.2  # metres above a seat that are only flames
const STARTS := 0.5
const GROWS := 0.006  # a second
const RELIGHTS := 16.0  # seconds beside a seat in full flame
const NEIGHBOUR := 3.4
const REALISED := 150.0  # metres from her at which it becomes solid
const TOO_CLOSE := 1.7
const WRECKS: Array[StringName] = [&"hatch", &"saloon", &"estate", &"van", &"pickup"]

class Seat:
	var at: Vector3  # in the world
	var heat := STARTS
	var catches := 0.0  # from its neighbours, once it is out
	var glow: MeshInstance3D
	var fire: GPUParticles3D
	var lamp: OmniLight3D

var game: Game
var kind: StringName
var seats: Array[Seat] = []
var lasts := 180.0  # seconds from the alarm until nothing is left
var burnt := 0.0  # 0 to 1
var lost := false
var wreck: Car

var _solid := false
var _fades := false
var _wet := 0.0  # seconds since water last did any good
var _smoke: GPUParticles3D
var _steam: GPUParticles3D
var _noise: AudioStreamPlayer3D
var _loudness := 0.0
var _marked: Seat
var _singe := 0.0
var _drawn := 0.0

static var _embers: StandardMaterial3D


## `spot` comes from FireSpots.
static func light(at_spot: Dictionary, in_game: Game) -> Blaze:
	var made := Blaze.new()
	made.game = in_game
	made.kind = at_spot.kind
	made.transform = at_spot.at
	for local: Vector3 in at_spot.seats:
		var seat := Seat.new()
		seat.at = (at_spot.at as Transform3D) * local
		made.seats.append(seat)
	return made


## What glows where it burns, so that one can see what to aim at. Shown to WarmUp as well.
static func embers() -> StandardMaterial3D:
	if _embers == null:
		_embers = StandardMaterial3D.new()
		_embers.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_embers.albedo_color = Color(2.6, 0.62, 0.10)
	return _embers


func _ready() -> void:
	for seat in seats:
		seat.fire = VehicleFx.fire(SIZE[kind])
		add_child(seat.fire)
		seat.lamp = OmniLight3D.new()
		seat.lamp.light_color = Color(1.0, 0.5, 0.18)
		seat.lamp.omni_range = 7.0 * SIZE[kind]
		seat.lamp.distance_fade_enabled = true
		seat.lamp.distance_fade_begin = 90.0
		seat.lamp.distance_fade_length = 20.0
		add_child(seat.lamp)
		if kind != &"car":
			seat.glow = MeshInstance3D.new()
			var lump := BoxMesh.new()
			lump.size = Vector3(0.75 if kind == &"heap" else 1.3, 0.09, 0.24)
			seat.glow.mesh = lump
			seat.glow.material_override = embers()
			seat.glow.visibility_range_end = 120.0
			add_child(seat.glow)
		_put(seat)
	_smoke = VehicleFx.pall()
	add_child(_smoke)
	_smoke.global_position = middle() + Vector3.UP * 1.2
	_steam = VehicleFx.steam()
	_steam.emitting = false
	add_child(_steam)
	_noise = AudioDirector.play_on(&"fire_burns", self)
	_loudness = _noise.volume_db
	_show()


func _put(seat: Seat) -> void:
	seat.fire.global_position = seat.at
	seat.lamp.global_position = seat.at + global_basis.z * -0.5 + Vector3.UP * 0.7
	if seat.glow:
		seat.glow.global_transform = Transform3D(global_basis, seat.at)


## Crates or a bush stand before some walls. There it burns above them, where water can get at it.
func _raise_hidden() -> void:
	var space := get_world_3d().direct_space_state
	for seat in seats:
		for i in 6:
			var hidden := 0
			for aside: float in [-2.2, 0.0, 2.2]:
				var from := seat.at + global_basis * Vector3(aside, 0, -5.0)
				from.y = maxf(global_position.y + 1.3, seat.at.y)
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, seat.at - global_basis.z * 0.12, 0b1101)).is_empty():
					hidden += 1
			if hidden == 0:
				break
			seat.at.y += 0.35
		_put(seat)


func middle() -> Vector3:
	var out := Vector3.ZERO
	for seat in seats:
		out += seat.at / seats.size()
	return out


func is_burning() -> bool:
	return seats.any(func(seat: Seat) -> bool: return seat.heat > 0.0)


## All that still burns, from 0 to 1.
func strength() -> float:
	var out := 0.0
	for seat in seats:
		out += seat.heat / seats.size()
	return out


func is_over() -> bool:
	return lost or not is_burning()


## The seat to go for: the hottest, and that one until it is out. A mark that jumped about would have her put out none of them.
func worst() -> Seat:
	if _marked and _marked.heat > 0.0:
		return _marked
	_marked = null
	for seat in seats:
		if _marked == null or seat.heat > _marked.heat:
			_marked = seat
	return _marked


func _physics_process(delta: float) -> void:
	_wet += delta
	if _wet > 0.4:
		_steam.emitting = false
	if not _solid and game.player.global_position.distance_to(global_position) < REALISED and game.dispatch.is_ready.call(global_position):
		_solid = true
		_realise()
		if kind == &"shed":
			_raise_hidden()
	if _fades:
		for seat in seats:
			seat.heat = maxf(seat.heat - delta / 4.0, 0.0)
	elif is_burning():
		_burn(delta)
	_drawn -= delta
	if _drawn <= 0.0:
		_drawn = 0.1
		_show()


func _burn(delta: float) -> void:
	if _wet > 1.0:
		burnt += delta / lasts
	if burnt >= 1.0:
		lost = true
		_fades = true
		return
	for seat in seats:
		if seat.heat > 0.0:
			seat.heat = minf(seat.heat + GROWS * delta, 1.0)
			continue
		for other in seats:
			if other.heat > 0.4 and other.at.distance_to(seat.at) < NEIGHBOUR:
				seat.catches += delta * other.heat / RELIGHTS
		if seat.catches >= 1.0:
			seat.catches = 0.0
			seat.heat = 0.2
	_singe -= delta
	if _singe <= 0.0:
		_singe = 0.7
		var here := game.player.global_position + Vector3.UP * 0.9
		for seat in seats:
			var away := here - seat.at
			if game.player.car == null and seat.heat > 0.25 and (away * Vector3(1, 0.5, 1)).length() < TOO_CLOSE:
				game.player.take_damage(DamageInfo.make(4.0, &"fire", seat.at, away.normalized(), null))
				break


## Water that flies along `path` for some seconds. Says what it met: "seat", "flames" or nothing.
func wet(path: PackedVector3Array, seconds: float) -> StringName:
	var found := &""
	if _fades:
		return found
	for seat in seats:
		if seat.heat <= 0.0 and seat.catches <= 0.0:
			continue
		var near := INF
		var through := false
		for i in range(1, path.size()):
			var closest := Geometry3D.get_closest_point_to_segment(seat.at, path[i - 1], path[i])
			near = minf(near, closest.distance_to(seat.at))
			for point: Vector3 in [path[i], (path[i - 1] + path[i]) * 0.5]:
				var over := point - seat.at
				through = through or over.y > 0.0 and over.y < FLAMES and Vector2(over.x, over.z).length() < 1.1
		if near <= REACH[kind]:
			seat.catches = 0.0
			if seat.heat > 0.0:
				seat.heat = maxf(seat.heat - seconds / SECONDS[kind], 0.0)
				found = &"seat"
				_wet = 0.0
				_steam.global_position = seat.at
				_steam.emitting = true
		elif through and seat.heat > 0.0:
			seat.heat = maxf(seat.heat - GROWS * seconds, minf(seat.heat, 0.35))  # held where it is, no more
			found = &"flames" if found == &"" else found
	return found


## Nobody is coming any more: it burns itself out.
func give_up() -> void:
	lost = lost or is_burning()
	_fades = true


## Handed back to the street, which clears it away once nobody looks.
func leave() -> void:
	give_up()
	if is_instance_valid(wreck):
		wreck.damage.kept = false
		game.population.cars.append(wreck)
	game.rescue.leave_behind(self)


func _show() -> void:
	var all := strength()
	for seat in seats:
		seat.fire.emitting = seat.heat > 0.0 and (kind != &"car" or not is_instance_valid(wreck))
		seat.fire.amount_ratio = lerpf(0.2, 1.0, seat.heat)
		seat.lamp.visible = seat.heat > 0.0
		seat.lamp.light_energy = 3.2 * seat.heat * randf_range(0.8, 1.0)
		if seat.glow:
			seat.glow.visible = seat.heat > 0.0
			seat.glow.scale = Vector3.ONE * lerpf(0.4, 1.0, seat.heat)
	if is_instance_valid(wreck) and wreck.damage.burning:
		wreck.damage.douse(wreck.damage.heat - seats[0].heat)
		seats[0].at = wreck.damage.seat_of_fire()
	_smoke.emitting = all > 0.12
	_smoke.amount_ratio = clampf(all * 1.2, 0.2, 1.0)
	if is_instance_valid(_noise):
		_noise.volume_db = _loudness + linear_to_db(maxf(sqrt(all), 0.001))


# ---- what burns ------------------------------------------------------------------------------------------------------

func _realise() -> void:
	match kind:
		&"car": _put_car()
		&"heap": _put_heap()


## Along the kerb there is always a gap somewhere, but not always where the map says.
func _make_room(size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = 0b1111
	var first := global_transform
	for along: float in [0.0, 3.0, -3.0, 6.0, -6.0, 9.0, -9.0, 12.0, -12.0, 16.0, -16.0]:
		var at := first.translated_local(Vector3(along, 0, 0))
		at.origin.y = _floor_under(at.origin)
		query.transform = at.translated_local(Vector3(0, size.y * 0.5 + 0.35, 0))
		if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			_move_to(at)
			return
	first.origin.y = _floor_under(first.origin)
	_move_to(first)


func _floor_under(at: Vector3) -> float:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.5, at + Vector3.DOWN * 3.0, 1))
	return hit.position.y if not hit.is_empty() else at.y


func _move_to(at: Transform3D) -> void:
	var by := at * global_transform.affine_inverse()
	global_transform = at
	for seat in seats:  # everything it is made of moves along with the node
		seat.at = by * seat.at


func _put_car() -> void:
	_make_room(Vector3(4.6, 1.3, 1.9))
	wreck = Car.create(WRECKS[randi() % WRECKS.size()])
	wreck.handbrake = true
	wreck.transform = global_transform * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, 0.25, 0))
	game.add_child(wreck)
	wreck.damage.kept = true
	wreck.damage.burn_down()
	wreck.damage.douse(1.0 - seats[0].heat)
	seats[0].at = wreck.damage.seat_of_fire()
	seats[0].lamp.global_position = seats[0].at + Vector3.UP * 0.7


func _put_heap() -> void:
	_make_room(Vector3(2.6, 1.0, 1.3))
	var batch := MeshBatch.new()
	var wood := [Color(0.20, 0.14, 0.10), Color(0.11, 0.09, 0.08), Color(0.30, 0.20, 0.13)]
	# Crates with slats, some on their sides, and two bins at the ends.
	for crate: Array in [[-0.55, 0.0, 0.05, 0.66, 4.0], [0.22, 0.0, 0.12, 0.70, -7.0], [-0.20, 0.68, 0.10, 0.60, 21.0], [0.62, 0.71, 0.16, 0.44, -16.0], [0.85, 0.0, 0.10, 0.52, 11.0]]:
		var size: float = crate[3]
		var at := Transform3D(Basis(Vector3.UP, deg_to_rad(crate[4])), Vector3(crate[0], crate[1], crate[2]))
		batch.box(at, Vector3(-size * 0.47, 0.02, -size * 0.47), Vector3(size * 0.47, size * 0.96, size * 0.47), MeshBatch.tint(wood[1], 11))
		for i in 4:
			var y := size * (0.06 + 0.25 * i)
			for side: float in [-0.5, 0.47]:
				batch.box(at, Vector3(-size * 0.5, y, size * side), Vector3(size * 0.5, y + size * 0.15, size * (side + 0.03)), MeshBatch.tint(wood[i % 3], 11))
				batch.box(at, Vector3(size * side, y, -size * 0.5), Vector3(size * (side + 0.03), y + size * 0.15, size * 0.5), MeshBatch.tint(wood[(i + 1) % 3], 11))
	for x: float in [-1.16, 1.32]:
		batch.column(Transform3D(Basis.IDENTITY, Vector3(x, 0, 0.1)), 0.24, 0.29, 0.0, 0.82, 14, MeshBatch.tint(Color(0.13, 0.17, 0.16), 11), false)
		batch.column(Transform3D(Basis.IDENTITY, Vector3(x, 0, 0.1)), 0.31, 0.31, 0.80, 0.85, 14, MeshBatch.tint(Color(0.10, 0.12, 0.12), 11), false)
	var mesh := ArrayMesh.new()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.95
	batch.add_to(mesh, paint)
	var heap := MeshInstance3D.new()
	heap.mesh = mesh
	heap.visibility_range_end = 160.0
	add_child(heap)
	var body := StaticBody3D.new()
	body.collision_layer = 1 << 3
	body.collision_mask = 0
	for part: Array in [[Vector3(0.05, 0.36, 0.1), Vector3(2.0, 0.72, 0.74)], [Vector3(-0.1, 1.0, 0.1), Vector3(0.7, 0.6, 0.6)], [Vector3(-1.16, 0.42, 0.1), Vector3(0.5, 0.84, 0.5)], [Vector3(1.32, 0.42, 0.1), Vector3(0.5, 0.84, 0.5)]]:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = part[1]
		shape.shape = box
		shape.position = part[0]
		body.add_child(shape)
	add_child(body)
