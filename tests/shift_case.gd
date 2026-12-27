class_name ShiftCase
extends PlaceCase
## For shifts behind the wheel: a stand-in who drives the firm's car to wherever the arrow points, and stops there.


## Drives along the roads to the goal of the step in hand and draws up at it. How hard it brakes and corners is up to the test.
class StandIn extends RouteDriver:
	var game: Game
	var shift: DriveShift
	var towed := 0  # times it had to be put back on the road, which a player sees and drives round
	var _to := Vector3.INF
	var _was := Vector3.ZERO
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
		_steer_past(_ahead(5.0 + speed * 0.55), minf(_bend_speed(), slow), delta)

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
