class_name BusCabin
extends StaticBody3D
## The inside of a city bus in service: a floor and walls that Ines can walk about between, its doors, boards and lights.
## A car's own body is one solid piece and would throw her out, so this goes along with it on a layer of its own. Only she, and those who
## get on and off, are on that layer; meanwhile the car itself does not touch her. BusService moves it, before she takes her step.

const LAYER := 1 << 6
const FLOOR := 0.36
const DOORWAYS := BusLine.DOORS
const HALF_DOOR := 0.60
const INSIDE := AABB(Vector3(-1.17, 0.25, -4.85), Vector3(2.34, 2.2, 9.7))
const VIEW := AABB(Vector3(-1.05, 0.62, -4.5), Vector3(2.10, 1.86, 9.0))  # room for the camera
const HEADED := Color(1.0, 0.72, 0.25)
## Where one can sit: [x, z]. All look ahead.
const SEATS: Array[Vector2] = [Vector2(-0.955, -1.42), Vector2(-0.525, -1.42), Vector2(-0.955, -0.62), Vector2(-0.525, -0.62), Vector2(-0.955, 0.18),
	Vector2(-0.525, 0.18), Vector2(-0.955, 0.98), Vector2(-0.525, 0.98), Vector2(-0.955, 3.40), Vector2(-0.525, 3.40), Vector2(0.95, -1.42), Vector2(0.95, 1.36),
	Vector2(0.955, 3.40), Vector2(0.525, 3.40), Vector2(-0.92, 4.28), Vector2(-0.46, 4.28), Vector2(0.0, 4.28), Vector2(0.46, 4.28), Vector2(0.92, 4.28)]
## Where those stand who found no seat: [x, z, degrees, clip].
const STANDING: Array[Array] = [[-0.12, -1.55, -90.0, &"Idle_TalkingPhone"], [0.42, -1.0, 90.0, &"Stand"], [-0.18, 1.7, -90.0, &"Idle_FoldArms"], [0.38, 2.4, 90.0, &"Stand"]]

var car: Car
var solid := false

var _doors: Array[CollisionShape3D] = []
var _ramps: Array[CollisionShape3D] = []
var _signs: Array[Label3D] = []
var _next: Label3D
var _lights: Array[OmniLight3D] = []
var _was := Transform3D.IDENTITY
var _shown := -1.0
var _shut := true


static func fit(on: Car) -> BusCabin:
	var cabin := BusCabin.new()
	cabin.car = on
	return cabin


func _init() -> void:
	collision_layer = 0
	collision_mask = 0
	set_meta(&"underfoot", &"metal")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_box(Vector3(-1.2, FLOOR - 0.2, -4.9), Vector3(1.2, FLOOR, 4.95))
	_box(Vector3(-1.3, FLOOR - 0.1, -5.0), Vector3(-1.17, 2.6, 5.0))
	_box(Vector3(-1.3, FLOOR - 0.1, -5.0), Vector3(1.3, 2.6, -4.62))
	_box(Vector3(-1.3, 2.5, -5.0), Vector3(1.3, 2.7, 5.0))
	_box(Vector3(-1.3, FLOOR - 0.1, 4.05), Vector3(1.3, 0.90, 5.0))  # the bench at the back
	_box(Vector3(-1.3, 0.9, 4.6), Vector3(1.3, 2.6, 5.0))
	_box(Vector3(-1.2, FLOOR, -4.7), Vector3(0.18, 1.72, -3.10))  # the driver's corner with the fare machine
	var from := -5.0
	for z: float in DOORWAYS:
		_box(Vector3(1.17, FLOOR - 0.1, from), Vector3(1.3, 2.6, z - HALF_DOOR))
		from = z + HALF_DOOR
		_doors.append(_box(Vector3(1.17, FLOOR - 0.1, z - HALF_DOOR), Vector3(1.27, 2.5, z + HALF_DOOR)))
		# From the pavement up to the floor, for feet that are used to lower kerbs.
		var ramp := ConvexPolygonShape3D.new()
		var points := PackedVector3Array()
		for s: float in [-1.0, 1.0]:
			points.append_array([Vector3(1.0, FLOOR, z + s * HALF_DOOR), Vector3(1.22, FLOOR, z + s * HALF_DOOR), Vector3(1.0, 0.0, z + s * HALF_DOOR),
				Vector3(2.2, 0.02, z + s * 0.95), Vector3(2.2, 0.0, z + s * 0.95)])
		ramp.points = points
		_ramps.append(_add(ramp, Vector3.ZERO))
	_box(Vector3(1.17, FLOOR - 0.1, from), Vector3(1.3, 2.6, 5.0))
	for hub: float in [-2.45, 2.35]:
		for side: float in [-1.0, 1.0]:
			_box(Vector3(minf(side * 0.77, side * 1.2), FLOOR, hub - 0.62), Vector3(maxf(side * 0.77, side * 1.2), 1.05, hub + 0.62))
	for z: float in [-0.68, 0.78]:
		_box(Vector3(0.74, FLOOR, z - 0.03), Vector3(1.2, 1.24, z + 0.03))
	for at in SEATS:
		if at.y < 4.0:
			_box(Vector3(at.x - 0.2, FLOOR, at.y - 0.18), Vector3(at.x + 0.2, 0.92, at.y + 0.28))


func _ready() -> void:
	top_level = true
	_was = car.global_transform.orthonormalized()
	global_transform = _was
	var face := car.model
	for board: Array in [[Vector3(0, 2.46, -4.872), 0.0, 1.9, 0.0021], [Vector3(1.2535, 2.125, -2.57), PI * 0.5, 1.02, 0.0013]]:
		var words := _label(board[0], board[1], HEADED)
		words.set_meta(&"wide", board[2])
		words.set_meta(&"size", board[3])
		face.add_child(words)
		_signs.append(words)
	_next = _label(Vector3(0, 2.40, -2.946), PI, HEADED)
	_next.set_meta(&"wide", 0.80)
	_next.set_meta(&"size", 0.0011)
	face.add_child(_next)
	show_line()


func _label(at: Vector3, turn: float, colour: Color) -> Label3D:
	var words := Label3D.new()
	words.font = UiStyle.strong()
	words.font_size = 96
	words.modulate = colour
	words.outline_size = 0
	words.double_sided = false
	words.position = at
	words.rotation.y = turn
	words.visibility_range_end = VehicleModel.FULL_DETAIL * 1.4
	return words


func _write(words: Label3D, text: String) -> void:
	if words.text == text:
		return
	words.text = text
	var wide := words.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, words.font_size).x
	words.pixel_size = minf(words.get_meta(&"size"), float(words.get_meta(&"wide")) / maxf(wide, 1.0))


## Boards of a bus at work.
func show_line() -> void:
	for words in _signs:
		_write(words, "%d  %s" % [BusLine.NUMBER, BusLine.NAME.to_upper()])


func show_next(stop: String) -> void:
	_write(_next, stop.to_upper())


func show_out_of_service() -> void:
	for words in _signs:
		_write(words, "NOT IN SERVICE")
	_write(_next, "")


func _box(low: Vector3, high: Vector3) -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = high - low
	return _add(shape, (low + high) * 0.5)


func _add(shape: Shape3D, at: Vector3) -> CollisionShape3D:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = at
	add_child(node)
	return node


## Goes where the car is now. Returns how it has moved since the last time, for whoever rides along.
func follow() -> Transform3D:
	var now := car.global_transform.orthonormalized()
	var by := now * _was.affine_inverse()
	_was = now
	global_transform = now
	if solid:
		# At once: she takes her step in this same tick.
		PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, now)
	return by


## Whether people can stand in it. Only near Ines, and only then does it have to be moved about as a body.
func be_solid(on: bool) -> void:
	if solid != on:
		solid = on
		collision_layer = LAYER if on else 0


## `open`: 0 shut to 1 open. `barred` keeps Ines out though the doors are open.
func show_doors(open: float, barred: bool) -> void:
	if open != _shown:
		_shown = open
		car.model.slide_door(open)
	var shut := open < 0.75
	if shut != _shut or _doors[0].disabled == (shut or barred):
		_shut = shut
		for i in _doors.size():
			_doors[i].disabled = not (shut or barred)
			_ramps[i].disabled = shut


func holds(at: Vector3) -> bool:
	return INSIDE.has_point(_was.affine_inverse() * at)


## Whether somebody is in one of its doorways or right before it.
func in_door(at: Vector3) -> bool:
	var p := _was.affine_inverse() * at
	return p.x > 0.72 and p.x < 1.75 and p.y > -0.5 and p.y < 1.6 and (absf(p.z - DOORWAYS[0]) < 0.75 or absf(p.z - DOORWAYS[1]) < 0.75)


## A place by a door, on the floor or on the pavement: metres from the middle of the bus.
func by_door(which: int, out: float) -> Vector3:
	return _was * Vector3(out, FLOOR + 0.02, DOORWAYS[which])


func seat_at(which: int) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(SEATS[which].x, FLOOR, SEATS[which].y))


## The light that falls on the seats at night.
func light(on: bool) -> void:
	if on and _lights.is_empty():
		for z: float in [-2.4, 2.0]:
			var lamp := OmniLight3D.new()
			lamp.light_color = Color(1.0, 0.94, 0.82)
			lamp.light_energy = 1.1
			lamp.omni_range = 4.0
			lamp.position = Vector3(0.0, 2.3, z)
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = VehicleModel.FULL_DETAIL - 10.0
			lamp.distance_fade_length = 15.0
			car.model.add_child(lamp)
			_lights.append(lamp)
	for lamp in _lights:
		lamp.visible = on


## Takes its boards and lamps off the car, which is an ordinary one from now on.
func strip() -> void:
	for node: Node in _signs + _lights as Array[Node]:
		if is_instance_valid(node):
			node.queue_free()
	if is_instance_valid(_next):
		_next.queue_free()
	_signs.clear()
	_lights.clear()
