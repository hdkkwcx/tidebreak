class_name ShiftCase
extends PlaceCase
## For shifts behind the wheel: a stand-in who drives the firm's car to wherever the arrow points, and stops there.


## Drives along the roads to the goal of the step in hand and draws up at it. How hard it brakes and corners is up to the test.
class StandIn extends RouteDriver:
	const BESIDE := 0.5  # metres it leaves beside what it passes
	const WIDEST := 3.5  # metres to the side; further out there are houses
	var game: Game
	var shift: DriveShift
	var towed := 0  # times it had to be put back on the road, which a player sees and drives round
	var _to := Vector3.INF
	var _was := Vector3.ZERO
	var _aside := 0.0
	var _still := 0.0
	var _against := 0.0  # seconds spent backing into something
	var _on := 0.0  # and then forwards on full lock, for as long

	func _ready() -> void:
		_car = get_parent() as Car
		graph = game.graph
		process_physics_priority = 10  # after Player, whose controls it replaces

	func _goal() -> Vector3:
		return _to if _to.is_finite() else _car.global_position

	func _physics_process(delta: float) -> void:
		if game.player.car != _car or not shift.is_on() or not shift.mission.current().has("at"):
			return
		var at: Vector3 = shift.mission.current().at
		var part: StringName = shift.mission.current().get("part", &"")
		if at.distance_to(_to) > 4.0 or not _to.is_finite():
			_to = at
			_plan_wait = 0.0
		var gap := Vector2(at.x - _car.global_position.x, at.z - _car.global_position.z).length()
		if gap < (12.0 if part == &"home" else 6.5) and part != &"van":
			_car.throttle = 0.0
			_car.brake = 0.7 if _car.speed > 0.8 else 0.0
			_car.handbrake = _car.speed <= 0.8
			_stuck = 0.0
			return
		_still += delta
		if _car.global_position.distance_to(_was) > 4.0:
			_was = _car.global_position
			_still = 0.0
		if _still > 9.0:
			_still = 0.0
			towed += 1
			_tow()
		if _on > 0.0:
			_on -= delta
			_car.throttle = 0.5
			_car.steer = signf(_car.to_local(_ahead(8.0)).x)
			return
		if _back > 0.0:
			_against = _against + delta if absf(_car.speed) < 0.4 else 0.0
			if _against > 0.8:
				_against = 0.0
				_back = 0.0
				_on = 1.6
			_reverse(delta)
			return
		_against = 0.0
		_plan_wait -= delta
		if _plan_wait <= 0.0:
			_plan_wait = 4.0
			_plan(at)
		_check_stuck(delta)
		var speed := maxf(_car.speed, 0.0)
		var slow := sqrt(2.0 * BRAKING * 0.6 * maxf(gap - 5.0, 0.0)) + 1.5
		var target := _ahead(5.0 + speed * 0.55)
		_steer_past(target, minf(minf(_bend_speed(), _turn_speed(target)), minf(slow, _look_out(speed))), delta)

	## The speed for the bend it is in: _bend_speed() knows only those still ahead, and would have it step on it half way round.
	func _turn_speed(target: Vector3) -> float:
		var local := _car.to_local(target)
		var bow := 2.0 * absf(local.x) / maxf(local.x * local.x + local.z * local.z, 9.0)
		return maxf(sqrt(corner_grip / maxf(bow, 0.0001)), 5.5)

	## Looks for vehicles in its way, along its route as a player does: how far to the side it has to go to pass what stands there, and how
	## fast it may drive behind what moves, or stands too wide to be passed. Seen along the nose, as RouteDriver does, a bus is out of the
	## way as soon as it pulls out to pass it, and in every bend there is a house.
	func _look_out(speed: float) -> float:
		var half := _car.body_size.x * 0.5 + BESIDE
		var left := 0.0
		var right := 0.0
		var limit := INF
		for node in get_tree().get_nodes_in_group("vehicles"):
			var other := node as Car
			if other == null or other == _car or other.global_position.distance_to(_car.global_position) > 50.0 or absf(other.global_position.y - _car.global_position.y) > 4.0:
				continue
			var from := Vector2(INF, INF)  # metres to the right of the route, and along it
			var to := -from
			for corner in PassingDriver._corners(other):
				var at := _along(corner)
				from = from.min(at)
				to = to.max(at)
			if to.y < -_car.body_size.z * 0.5 - 1.0 or from.y > 10.0 + speed * 1.5 or from.x > half or to.x < -half:
				continue
			var aside := from.x - half if half - from.x <= to.x + half else to.x + half
			if absf(other.speed) < 1.0 and absf(aside) < WIDEST:
				left = minf(left, aside)
				right = maxf(right, aside)
			elif from.y > 0.0:
				limit = minf(limit, sqrt(2.0 * BRAKING * 0.5 * maxf(from.y - _car.body_size.z * 0.5 - 2.5, 0.0)))
		_aside = left if -left >= right else right
		return limit

	func _way_round(_speed: float) -> float:
		return _aside

	## Where a place is, seen from the route: metres to the right of it and along it. Both its ends go straight on.
	func _along(at: Vector3) -> Vector2:
		var best := Vector2.ZERO
		var least := INF
		var done := 0.0
		for i in range(1, mini(_path.size(), 14)):
			var on := Vector2(_path[i].x - _path[i - 1].x, _path[i].z - _path[i - 1].z)
			var length := on.length()
			if length < 0.1:
				continue
			on /= length
			var gap := Vector2(at.x - _path[i - 1].x, at.z - _path[i - 1].z)
			var along := gap.dot(on)
			var held := clampf(along, -INF if done == 0.0 else 0.0, INF if i == mini(_path.size(), 14) - 1 else length)
			var away := gap.distance_to(on * held)
			if away < least:
				least = away
				best = Vector2(on.cross(gap), done + held)
			done += length
		return best

	## Round a corner too tight for it: set down a little further along its way.
	func _tow() -> void:
		_plan(_to)
		var at := _ahead(9.0)
		var on := _ahead(12.0)
		_car.global_transform = Transform3D(Basis.looking_at(Vector3(on.x - at.x, 0.0, on.z - at.z).normalized()) if at.distance_to(on) > 0.5 else _car.global_basis, at + Vector3.UP * 0.5)
		_car.linear_velocity = Vector3.ZERO
		_car.angular_velocity = Vector3.ZERO
		_car.reset_physics_interpolation()
		_back = 0.0
		_on = 0.0
		_tries = 0
		_detour.clear()


func _put_at_the_wheel(shift: DriveShift, top := 15.0, corners := 4.6) -> StandIn:
	var driver := StandIn.new()
	driver.game = _world.game
	driver.shift = shift
	driver.top_speed = top
	driver.corner_grip = corners
	shift.car.add_child(driver)
	return driver


## Sets the firm's car down at a place, standing.
func _move(car: Car, at: Vector3) -> void:
	_world.game.prepare_ground.call(at)
	car.global_transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.4)
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.reset_physics_interpolation()
