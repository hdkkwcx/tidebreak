class_name Tram
extends AnimatableBody3D
## One tram on its way round a line. It cannot leave its rails: a speed is all it chooses, so that it stops at every stop, at red
## lights, behind cars and in front of people. TramService owns it, moves it once a tick and puts it away when nobody is near.

enum State { ROLL, OPENING, OPEN, CLOSING }

const NOSE := TramLines.NOSE
const PULL := 1.0  # m/s2 when setting off
const BRAKE := 1.7  # the most it brakes for lights and stops
const HARD := 4.5  # the most it brakes for somebody on the track
const GAP := 1.6  # metres left to whatever stands in the way
const SIDE_GAP := 0.3  # metres short of the place where its side would touch something
const DOORS := 1.3  # seconds to open or shut them
const LISTEN := 95.0
const HALF_WIDE := 1.2
const BELL_EVERY := 5.0
const PATIENCE := 9.0  # seconds before people on the track are rung away for good


## Its place in the queue of a junction. Cars look through that queue before they cross, and a tram's way counts like a car's.
class Pass extends TrafficDriver:
	var stood := 0.0  # seconds the tram has been held up

	func standing() -> float:
		return stood

	func book(on: RoadGraph, junction: int, points: PackedVector3Array) -> void:
		graph = on
		_booked = junction
		_way = points
		_came_from = Vector2i(-1, -1)
		(on.crossing.get_or_add(junction, []) as Array).append(self)

	## Whether everybody who was here before and whose way meets ours has gone.
	func is_first() -> bool:
		for other: TrafficDriver in graph.crossing[_booked]:
			if other == self:
				return true
			if other._held < OVERSTAYED and _meets(_way, other._way):
				return false
		return true

	func leave() -> void:
		if graph:
			_leave_junction()


var line: TramLines.Line
var service: TramService
var model: TramModel
var along := 0.0  # where its middle is, metres round the line
var speed := 0.0
var state := State.ROLL
var clear := INF  # free metres in front of the nose
var blocked_by: Node3D
var blocked_for := 0.0  # seconds it has stood because of that
var held_open := false  # somebody stands in a doorway
var stop_at := 0  # the next stop, as a number in line.halts
var full := 0.5  # how many of its seats are taken
var ridden := false  # Ines is aboard
var destination := ""  # on its boards, instead of where the line goes

var _room := GAP  # what it leaves to whatever stands in the way: less in the depot, where they stand close
var _gate := 0
var _pass := Pass.new()
var _granted := false
var _clock := 0.0  # of the doors
var _look := 0.0  # until it looks ahead again
var _bell := 0.0
var _doors: Array[CollisionShape3D] = []
var _open := 0.0
var _shown := -1.0
var _nose_box := BoxShape3D.new()
var _nose_query := PhysicsShapeQueryParameters3D.new()
var _body_box := BoxShape3D.new()
var _body_query := PhysicsShapeQueryParameters3D.new()
var _hint: Array[int] = [1, 1]
var _points: PackedVector3Array
var _marks: PackedFloat32Array
var _pace: PackedFloat32Array
var _motor: AudioStreamPlayer3D
var _wheels: AudioStreamPlayer3D
var _squeal: AudioStreamPlayer3D
var _lamps := Vector3i(-1, -1, -1)
var _board := ""
var _since_start := 0.0


func _init() -> void:
	add_to_group("trams")
	sync_to_physics = false
	collision_layer = 0
	collision_mask = 0
	set_meta(&"underfoot", &"metal")
	model = TramModel.create()
	add_child(model)
	for hull in model.hulls:
		var shape := ConvexPolygonShape3D.new()
		shape.points = hull
		_add(shape, Transform3D.IDENTITY)
	for end: float in [-1.0, 1.0]:
		for x: float in [-0.86, -0.41, 0.86]:  # the seats in the middle, two rows each way
			_box(Vector3(x - 0.2, TramModel.FLOOR, minf(end * 0.62, end * 1.88)), Vector3(x + 0.2, TramModel.FLOOR + 0.8, maxf(end * 0.62, end * 1.88)))
		for x: float in [-0.83, 0.83]:
			_box(Vector3(x - 0.24, TramModel.FLOOR, minf(end * 4.18, end * 5.12)), Vector3(x + 0.24, TramModel.FLOOR + 0.42, maxf(end * 4.18, end * 5.12)))
	for doorway in TramModel.DOORWAYS:
		_doors.append(_box(Vector3(1.12, TramModel.FLOOR, doorway.x), Vector3(1.2, 2.6, doorway.y)))
	_nose_box.size = Vector3(2.16, 1.3, 0.3)
	_nose_query.shape = _nose_box
	_nose_query.collision_mask = 0b110
	_body_box.size = Vector3(HALF_WIDE * 2.0 + 0.1, 1.3, 13.7)  # any narrower, and it brushes cars that stand over their line
	_body_query.shape = _body_box
	_body_query.collision_mask = 0b110
	visible = false


func _box(low: Vector3, high: Vector3) -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = high - low
	return _add(shape, Transform3D(Basis.IDENTITY, (low + high) * 0.5))


## The outside of its body, for the loose one that takes its place when it is knocked off the rails.
func shell() -> Array[Shape3D]:
	var out: Array[Shape3D] = []
	for hull in model.hulls:
		var shape := ConvexPolygonShape3D.new()
		shape.points = hull
		out.append(shape)
	return out


func _add(shape: Shape3D, at: Transform3D) -> CollisionShape3D:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = at
	add_child(node)
	return node


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_pass):
		_pass.leave()
		_pass.free()


# --- Coming and going ---------------------------------------------------------------------------------------------

## Takes its place on a line, under way or at a stop with its doors open.
func start(on: TramLines.Line, at: float) -> void:
	line = on
	destination = on.board
	_room = 0.5 if on.stops.is_empty() else GAP
	_points = line.track.points
	_marks = line.track.marks
	_pace = line.pace
	along = fposmod(at, line.track.length)
	_hint = [_marks.bsearch(fposmod(along + TramModel.BOGIES[1], line.track.length)), _marks.bsearch(fposmod(along + TramModel.BOGIES[0], line.track.length))]
	stop_at = 0
	while stop_at < line.halts.size() and line.halts[stop_at] < along - 0.6:
		stop_at += 1
	stop_at %= line.halts.size()
	var here := absf(line.halts[stop_at] - along) < 0.6
	state = State.OPEN if here else State.ROLL
	if here:
		along = line.halts[stop_at]
	_clock = 4.0
	_show_doors(1.0 if here else 0.0)
	for door in _doors:
		door.set_deferred("disabled", here)
	speed = 0.0 if here else line.pace_at(along) * 0.8
	clear = INF
	blocked_by = null
	blocked_for = 0.0
	_look = 0.0
	_granted = false
	_gate = 0
	var best := INF
	for i in line.gates.size():
		var left := fposmod(line.gates[i].leave + NOSE + 1.0 - along, line.track.length)
		if left < best:
			best = left
			_gate = i
	global_transform = pose()
	reset_physics_interpolation()
	collision_layer = 0b101
	visible = true
	_board = ""


## Goes on over other rails, where the same place is so many metres along.
func change_to(on: TramLines.Line, at: float) -> void:
	var pace := speed
	var since := _since_start
	_pass.leave()
	start(on, at)
	speed = pace
	_since_start = since


## Stands in the depot with its lamps off.
func park(at: Transform3D) -> void:
	_pass.leave()
	_hush()
	line = null
	speed = 0.0
	global_transform = at
	reset_physics_interpolation()
	_show_doors(0.0)
	for door in _doors:
		door.disabled = false
	collision_layer = 0b101
	visible = true
	_lamps = Vector3i(-1, -1, -1)
	model.light(false, false)
	model.show_destination("DEPOT")


## Out of the way until the service needs another one.
func put_away() -> void:
	_pass.leave()
	collision_layer = 0
	visible = false
	ridden = false
	speed = 0.0
	global_position = Vector3(global_position.x, -80.0, global_position.z)
	reset_physics_interpolation()
	_hush()
	line = null


func pose() -> Transform3D:
	var nose := _on_track(0, along + TramModel.BOGIES[1])
	var tail := _on_track(1, along + TramModel.BOGIES[0])
	return Transform3D(Basis.looking_at(nose - tail, Vector3.UP), (nose + tail) * 0.5)


## Like Track.place(), but it remembers where it was, since it only ever goes a little further.
func _on_track(which: int, at: float) -> Vector3:
	at = fposmod(at, line.track.length)
	var i: int = clampi(_hint[which], 1, _marks.size() - 1)
	if at < _marks[i - 1]:
		i = 1 if at < 40.0 else maxi(_marks.bsearch(at), 1)
	while _marks[i] < at:
		i += 1
	_hint[which] = i
	return _points[i - 1].lerp(_points[i], (at - _marks[i - 1]) / (_marks[i] - _marks[i - 1]))


# --- Driving ------------------------------------------------------------------------------------------------------

## One step along the line. Returns true if it has moved.
func tick(delta: float, away: float) -> bool:
	_look -= delta
	match state:
		State.ROLL:
			if _look <= 0.0:
				_look = 0.1 if away < 220.0 else 0.35
				_look_ahead()
				_ask_way()
			_drive(delta)
			_pass.stood = blocked_for if speed == 0.0 else 0.0
			if speed > 0.0:
				var step := speed * delta
				along = fposmod(along + step, line.track.length)
				clear -= step
				return true
			_wait(delta, away)
		State.OPENING:
			_clock += delta
			_show_doors(_clock / DOORS)
			if _clock >= DOORS:
				state = State.OPEN
				_clock = 0.0
				for door in _doors:
					door.disabled = true
		State.OPEN:
			_clock += delta
			if _clock > TramLines.DWELL and not held_open:
				state = State.CLOSING
				_clock = 0.0
				_say(&"tram_chime")
				for door in _doors:
					door.disabled = false
		State.CLOSING:
			if held_open and _clock < 0.8:  # somebody slipped in between
				state = State.OPENING
				_clock = DOORS * 0.5
			_clock += delta
			_show_doors(1.0 - (_clock - 0.7) / DOORS)
			if _clock >= DOORS + 1.0:
				state = State.ROLL
				_since_start = 0.0
				stop_at = (stop_at + 1) % line.halts.size()
				_look = 0.0
				clear = 0.0
				service.left_stop(self)
				_say(&"tram_bell")
	return false


func _drive(delta: float) -> void:
	_since_start += delta
	var i := _hint[0]
	var wanted := minf(_pace[i - 1], _pace[i])
	var length := line.track.length
	var to_stop := fposmod(line.halts[stop_at] - along, length)
	if to_stop > length - 30.0 and line.track.closed or line.halts[stop_at] < along and not line.track.closed:
		to_stop = 0.0  # a little past it
	wanted = minf(wanted, _easing(to_stop, PULL))
	if not _granted and not line.gates.is_empty():
		var gate := line.gates[_gate]
		var to_line := fposmod(gate.halt - along - NOSE, length)
		if to_line > length - 60.0:
			to_line = 0.0
		# Too late to stop in comfort: it goes on, like everybody else.
		if speed * speed < 2.0 * BRAKE * 1.3 * to_line + 0.4 or to_line == 0.0:
			wanted = minf(wanted, _easing(to_line, PULL * 1.2))
	var free := maxf(clear - _room, 0.0)
	var stopping := sqrt(2.0 * 2.2 * free)
	if speed <= wanted:
		speed = minf(speed + PULL * minf(0.3 + _since_start * 0.6, 1.0) * delta, wanted)
	else:
		speed = maxf(wanted, speed - BRAKE * 1.6 * delta)
	if speed > stopping:
		speed = maxf(stopping, speed - HARD * delta)
	if clear <= 0.05:
		speed = 0.0
	if to_stop < 0.04 or to_stop < 0.4 and speed < 0.02 and clear > _room:
		speed = 0.0
		if line.stops.is_empty():
			service.came_home(self)
			return
		state = State.OPENING
		_clock = 0.0
		_say(&"tram_doors")
		service.reached_stop(self)
	elif speed < 0.012 and minf(wanted, stopping) < 0.03:
		speed = 0.0


## Speed from which it comes to rest within so many metres, softly at the end.
static func _easing(room: float, brake: float) -> float:
	return minf(sqrt(2.0 * brake * maxf(room, 0.0)), maxf(room, 0.0) * 1.6 + 0.025)


func _skip() -> Array[RID]:
	var out: Array[RID] = [get_rid()]
	if ridden:
		out.append(service.game.player.get_rid())
	return out


## How far the way is free, measured with the nose as it will swing along the track, and whether anything stands beside the tram where it is about to go.
func _look_ahead() -> void:
	var space := get_world_3d().direct_space_state
	var reach := speed * speed / (2.0 * 1.8) + 7.0
	var track := line.track
	var skip := _skip()
	_nose_query.exclude = skip
	_body_query.exclude = skip
	var found: Node3D
	var free := 0.0
	var here := track.pose(along)
	var from := here * Vector3(0, 1.05, -NOSE + 0.1)
	_nose_query.transform = Transform3D(here.basis, from)
	_nose_query.motion = Vector3.ZERO
	var hits := space.intersect_shape(_nose_query, 1)
	if not hits.is_empty():
		found = hits[0].collider
	else:
		while free < reach:
			var piece := 7.0
			var next := track.pose(along + free + piece)
			if next.basis.z.dot(here.basis.z) < 0.997:
				piece = 2.4
				next = track.pose(along + free + piece)
			var to := next * Vector3(0, 1.05, -NOSE + 0.1)
			_nose_query.transform = Transform3D(here.basis, from)
			_nose_query.motion = to - from
			var share := space.cast_motion(_nose_query)
			free += share[0] * piece
			if share[0] < 1.0:
				_nose_query.transform.origin = from + (to - from) * minf(share[1] + 0.02, 1.0)
				_nose_query.motion = Vector3.ZERO
				hits = space.intersect_shape(_nose_query, 1)
				if not hits.is_empty():
					found = hits[0].collider
				break
			here = next
			from = to
	if free > 0.3:
		# The sides: in a bend the middle cuts the corner, and changing lanes the whole flank moves over. Looked at as far on as it
		# takes to stop, or it would halt dead beside a car in the next lane.
		var on := speed * 0.22 + 0.3
		var last := speed * speed / (2.0 * 2.2) + on
		var fits := 0.0
		while on < free:
			var side := _beside(on)
			if side:
				found = side
				for i in 3:
					var half := (fits + on) * 0.5
					if _beside(half):
						on = half
					else:
						fits = half
				free = minf(free, fits - SIDE_GAP + _room) if fits > 0.05 else 0.0
				break
			fits = on
			if on >= last:
				break
			on = minf(on + 1.2, last)
	clear = free if found else INF
	if found != blocked_by:
		blocked_by = found
		blocked_for = 0.0


## What the body would touch so many metres further on. On a straight only the nose can meet anything.
func _beside(on: float) -> Node3D:
	var soon := line.track.pose(along + on)
	if speed >= 0.5 and soon.basis.z.dot(global_basis.z) >= 0.99999:
		return null
	_body_query.transform = soon * Transform3D(Basis.IDENTITY, Vector3(0, 1.05, 0.1))
	for hit in get_world_3d().direct_space_state.intersect_shape(_body_query, 6):
		if _in_way(hit.collider):
			return hit.collider
	return null


## People on a crossing press on against a tram that stands there. If it waited for those along its side, neither would ever get away.
func _in_way(who: Node3D) -> bool:
	if who is not Pedestrian:
		return true
	var side := global_transform.affine_inverse() * who.global_position
	return absf(side.z) > NOSE - 0.6 or absf(side.x) < 1.1


## Asks for the way over the next junction, and gives back the last one once the tail is off it.
func _ask_way() -> void:
	if line.gates.is_empty():
		return
	var length := line.track.length
	var gate := line.gates[_gate]
	var past := fposmod(along - NOSE - gate.leave, length)
	if _granted and past < 40.0:
		_pass.leave()
		_granted = false
		_gate = (_gate + 1) % line.gates.size()
		gate = line.gates[_gate]
	var to_line := fposmod(gate.halt - along - NOSE, length)
	var inside := to_line > length - 60.0
	var stopping := speed * speed / (2.0 * PULL) + 9.0
	if not inside and to_line > stopping:
		return
	if not inside and blocked_by != null and clear < to_line or _waits_before(gate):
		# Somebody waits at the line before it. They could never go while the junction was kept for a tram behind them.
		_pass.leave()
		_granted = false
		return
	var may := service.may_go(gate)
	if _granted:
		if not may and not inside and to_line > 0.8 and speed * speed < 2.0 * BRAKE * to_line:
			_pass.leave()
			_granted = false
		return
	if not may and not (inside and to_line < length - 4.0) :
		_pass.leave()
		return
	if _pass._booked < 0:
		if not inside and not _room_beyond(gate):
			return
		_pass.book(service.graph, service.first_junction + gate.junction, line_way(gate))
	_granted = _pass.is_first() or inside and speed > 2.0


## Whether what holds it up is a car still on the road to this junction, without the right to cross. Cars stop further on than trams, so
## this may be so when its nose is past its own place to stop; but never with its nose past the end of that road.
func _waits_before(gate: TramLines.Gate) -> bool:
	if not is_instance_valid(blocked_by) or blocked_by is not Car:
		return false
	for child in blocked_by.get_children():
		var driver := child as TrafficDriver
		if driver and driver.road_id == service.first_road + gate.road and driver._booked < 0:
			return true
	return false


## The way over a junction as the cars there compare it with their own: both flanks, as wide as the tram.
func line_way(gate: TramLines.Gate) -> PackedVector3Array:
	var out := PackedVector3Array()
	var from := gate.enter - 1.0
	var length := fposmod(gate.leave - gate.enter, line.track.length) + 4.0
	var count := ceili(length / 2.2)
	for i in count + 1:
		var at := line.track.pose(from + length * i / count)
		out.append(at * Vector3(-0.9, 0, 0))
		out.append(at * Vector3(0.9, 0, 0))
	return out


## Whether it would fit in behind whatever stands on the far side.
func _room_beyond(gate: TramLines.Gate) -> bool:
	_body_query.exclude = _skip()
	_body_query.transform = line.track.pose(gate.leave + NOSE + 1.5) * Transform3D(Basis.IDENTITY, Vector3(0, 1.05, 0))
	for hit in get_world_3d().direct_space_state.intersect_shape(_body_query, 4):
		if hit.collider is RigidBody3D and (hit.collider as RigidBody3D).linear_velocity.length() < 1.5 or hit.collider is Tram and (hit.collider as Tram).speed < 1.0:
			return false
	return true


## Standing in the street: the bell, and in the end somebody has to give way.
func _wait(delta: float, away: float) -> void:
	_since_start = 0.0
	if blocked_by == null or not is_instance_valid(blocked_by) or clear > _room + 0.3:
		blocked_for = 0.0
		return
	blocked_for += delta
	_bell -= delta
	if blocked_for > 0.8 and _bell <= 0.0 and away < 130.0 and blocked_by is not Tram:
		_bell = BELL_EVERY
		_say(&"tram_bell")
	if blocked_for > PATIENCE:
		service.make_way(self, blocked_by)


# --- What one sees and hears --------------------------------------------------------------------------------------

func _show_doors(amount: float) -> void:
	_open = clampf(amount, 0.0, 1.0)
	if absf(_open - _shown) > 0.004 or _open != _shown and (_open == 0.0 or _open == 1.0):
		_shown = _open
		model.open_doors(_open)


## Boards and lamps change rarely, so this is called now and then.
func refresh(night: bool, away: float) -> void:
	var braking := int(state != State.ROLL or speed < 0.1 or clear < 20.0)
	var lamps := Vector3i(int(night), braking, _turning())
	if lamps != _lamps:
		_lamps = lamps
		model.light(true, night, braking == 1, lamps.z)
	var words := destination if destination != "" else "%d  %s" % [line.number, service.lines.towards(line.number, along)]
	if words != _board:
		_board = words
		model.show_destination(words)
	if away < LISTEN and _motor == null:
		_motor = AudioDirector.play_on(&"tram_motor", self, -60.0)
		_wheels = AudioDirector.play_on(&"tram_rails", self, -60.0)
		_squeal = AudioDirector.play_on(&"tram_squeal", self, -60.0)
	elif away > LISTEN + 15.0:
		_hush()


## The side it is about to turn to, while the lamps blink: -1 left, 1 right.
func _turning() -> int:
	if speed < 0.1 and state != State.ROLL or fposmod(Time.get_ticks_msec() / 1000.0, 0.8) > 0.4:
		return 0
	var ahead := line.track.pose(along + 16.0).basis.z
	var side := ahead.cross(global_basis.z).y
	return 0 if absf(side) < 0.35 else (1 if side > 0.0 else -1)


func sound(delta: float) -> void:
	if _motor == null:
		return
	var pull := 1.0 if speed > 0.1 and speed < 10.0 else 0.6
	var way := 1.0 - exp(-6.0 * delta)
	_motor.pitch_scale = lerpf(_motor.pitch_scale, 0.55 + speed * 0.115, way)
	_wheels.pitch_scale = lerpf(_wheels.pitch_scale, 0.6 + speed * 0.05, way)
	var info := AudioDirector.sound_info(&"tram_motor")
	_motor.volume_db = lerpf(_motor.volume_db, float(info.volume) + (linear_to_db(clampf(0.16 + speed / 8.0, 0.16, 1.0) * pull)), way)
	_wheels.volume_db = lerpf(_wheels.volume_db, float(AudioDirector.sound_info(&"tram_rails").volume) + linear_to_db(clampf(speed / 9.0, 0.001, 1.0)), way)
	var bend := 0.0
	if speed > 0.8:
		bend = clampf((1.0 - global_basis.z.dot(line.track.pose(along + 3.0).basis.z)) * 45.0 - 0.15, 0.0, 1.0)
	_squeal.volume_db = lerpf(_squeal.volume_db, float(AudioDirector.sound_info(&"tram_squeal").volume) + linear_to_db(maxf(bend * minf(speed / 3.0, 1.0), 0.001)), 1.0 - exp(-3.0 * delta))


func _hush() -> void:
	for player: AudioStreamPlayer3D in [_motor, _wheels, _squeal]:
		if is_instance_valid(player):
			AudioDirector.stop_on(player)
	_motor = null
	_wheels = null
	_squeal = null


func _say(id: StringName) -> void:
	if is_inside_tree():
		AudioDirector.play_at(id, global_transform * Vector3(0.6, 1.8, -3.0 if id != &"tram_bell" else -6.5))


## A place on the floor beside a doorway: 0 the front one, 1 the rear one. out is metres from the middle of the tram.
func by_door(which: int, out: float) -> Vector3:
	return global_transform * Vector3(out, TramModel.FLOOR, TramLines.DOOR * (-1.0 if which == 0 else 1.0))


## Whether a place in the world is inside.
func holds(at: Vector3) -> bool:
	var p := global_transform.affine_inverse() * at
	return absf(p.x) < 1.16 and absf(p.z) < 5.6 and p.y > 0.1 and p.y < 2.2
