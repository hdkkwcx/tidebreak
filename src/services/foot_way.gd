class_name FootWay
extends RefCounted
## A way on foot from one place to another, round walls, parked cars and street furniture. It is looked for a few squares at a
## time, so that no frame has to wait for it: call `advance()` every tick until it says true.

const CELL := 0.6
const MOST := 1600  # squares looked at before giving up
const STEP := 0.36  # highest step from one square to the next
const LEDGE := 0.17  # highest edge a foot gets over, a little less than Footing.TALLEST
const SOLID := 0b1101  # the world, vehicles, props

## The way, without its start. Empty if there is none.
var points := PackedVector3Array()
var done := false

var _space: PhysicsDirectSpaceState3D
var _from: Vector3
var _to: Vector3
var _close: float
var _skip: Array[RID] = []
var _open: Array = []  # [length so far and still to go, square], shortest last
var _cost: Dictionary[Vector2i, float] = {}
var _before: Dictionary[Vector2i, Vector2i] = {}
var _ground: Dictionary[Vector2i, float] = {}  # height of the squares looked at, INF where nobody can stand
var _closed: Dictionary[Vector2i, bool] = {}
var _ledges := false  # there are some about
var _room := CapsuleShape3D.new()
var _query := PhysicsShapeQueryParameters3D.new()


## `wide` is the room needed to either side; anywhere within `close` of the goal will do; `skip` are bodies to walk through.
static func between(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, wide := 0.34, close := 0.35, skip: Array[RID] = []) -> FootWay:
	var way := FootWay.new()
	way._space = space
	way._from = from
	way._to = to
	way._close = maxf(close, 0.35)
	way._skip = skip
	way._room.radius = wide
	way._room.height = maxf(1.2, wide * 2.0 + 0.01)
	way._query.shape = way._room
	way._query.collision_mask = SOLID
	way._query.exclude = skip
	way._ground[Vector2i.ZERO] = from.y
	way._cost[Vector2i.ZERO] = 0.0
	way._open.append([0.0, Vector2i.ZERO])
	return way


func _place(square: Vector2i) -> Vector3:
	return Vector3(_from.x + square.x * CELL, _ground.get(square, _from.y), _from.z + square.y * CELL)


func _left(at: Vector3) -> float:
	return Vector2(at.x - _to.x, at.z - _to.z).length()


## Height of the ground in a square next to one at `near`, or INF if one cannot step or stand there.
func _look(square: Vector2i, near: float) -> float:
	var at := _place(square)
	at.y = near
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.0, at + Vector3.DOWN * 0.8, 1, _skip)
	var hit := _space.intersect_ray(ray)
	if hit.is_empty() or absf(hit.position.y - near) > STEP or hit.normal.y < 0.7 or hit.position.y < Sea.level(at.x, at.z) - 0.4:
		return INF
	_query.transform.origin = hit.position + Vector3.UP * (_room.height * 0.5 + 0.30)
	return hit.position.y if _space.intersect_shape(_query, 1).is_empty() else INF


## Whether the way from one square to another leads up a ledge too tall for anybody's feet, and not just up a hill.
func _is_ledge(from: Vector2i, to: Vector2i) -> bool:
	var a := _place(from)
	var b := _place(to)
	var last := a.y
	var parts := ceili(Vector2(b.x - a.x, b.z - a.z).length() / 0.1)
	for i in range(1, parts + 1):
		var at := a.lerp(b, float(i) / parts)
		var hit := _space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, last + 0.6, at.z), Vector3(at.x, last - 0.6, at.z), 1, _skip))
		if hit.is_empty():
			return false
		if hit.position.y - last > LEDGE:
			_ledges = true
			return true
		last = hit.position.y
	return false


## Looks at up to so many more squares. True once `points` is final.
func advance(squares := 60) -> bool:
	while not done and squares > 0:
		if _open.is_empty() or _closed.size() > MOST:
			done = true
			break
		var here: Vector2i = _open.pop_back()[1]
		if _closed.has(here):
			continue
		_closed[here] = true
		if _left(_place(here)) <= maxf(_close, CELL * 0.72):
			_trace(here)
			done = true
			break
		for x in range(-1, 2):
			for z in range(-1, 2):
				var next := here + Vector2i(x, z)
				if next == here or _closed.has(next):
					continue
				if not _ground.has(next):
					squares -= 1
					var found := _look(next, _ground[here])
					if found == INF:
						_ground[next] = INF
						continue
					_ground[next] = found
				elif _ground[next] == INF or absf(_ground[next] - _ground[here]) > STEP:
					continue
				if _ground[next] - _ground[here] > LEDGE and _is_ledge(here, next):
					continue
				if x != 0 and z != 0 and (_ground.get(here + Vector2i(x, 0), 0.0) == INF or _ground.get(here + Vector2i(0, z), 0.0) == INF):
					continue  # not over the corner of something
				var cost: float = _cost[here] + CELL * (1.4142 if x != 0 and z != 0 else 1.0)
				if cost < _cost.get(next, INF):
					_cost[next] = cost
					_before[next] = here
					var entry := [cost + _left(_place(next)) * 1.05, next]
					_open.insert(_open.bsearch_custom(entry, func(a: Array, b: Array) -> bool: return a[0] > b[0]), entry)
	return done


func _trace(last: Vector2i) -> void:
	var squares: Array[Vector2i] = [last]
	while _before.has(squares[-1]):
		squares.append(_before[squares[-1]])
	squares.reverse()
	var kept: Array[Vector2i] = [squares[0]]
	for i in range(1, squares.size()):
		if i == squares.size() - 1 or not _is_straight(kept[-1], squares[i + 1]):
			kept.append(squares[i])
	for i in range(1, kept.size()):
		points.append(_place(kept[i]))
	# The last step leads to the very place if one can stand there, else to the square next to it.
	var end := Vector3(_to.x, _place(last).y, _to.z)
	_query.transform.origin = end + Vector3.UP * (_room.height * 0.5 + 0.30)
	if points.is_empty() or _close <= CELL and _space.intersect_shape(_query, 1).is_empty():
		if points.size() > 0:
			points[-1] = end
		else:
			points.append(end)


## Whether every square on the line between two is known to be free.
func _is_straight(a: Vector2i, b: Vector2i) -> bool:
	var steps := maxi(absi(b.x - a.x), absi(b.y - a.y)) * 2
	for i in range(1, steps):
		var at := Vector2(a).lerp(Vector2(b), float(i) / steps)
		for square: Vector2i in [Vector2i(floori(at.x), floori(at.y)), Vector2i(ceili(at.x), ceili(at.y))]:
			if _ground.get(square, INF) == INF:
				return false
	return not (_ledges and _is_ledge(a, b))
