class_name BusCase
extends TestCase
## Shared steps for the tests about Port Maren's bus: the city with one bus where it is wanted.

var save := ""  # each file has its own, so that they can run side by side
var _world: PortMaren
var _service: BusService
var _line: BusLine


## Ines stands on the pavement at a stop, behind where the bus will be.
func _start(number: int, hour: float, crowded := false) -> void:
	PortMaren.alone = true
	_world = PortMaren.new()
	_world.game.director.save_path = save
	_world.game.profile.finished.append(Story.ORDER[-1])
	if not crowded:
		_world.game.population.max_cars = 0
		_world.game.population.max_people = 0
	add_child(_world)
	_world.day.weather.set_now(&"clear", false)
	_world.day.hour = hour
	_world.day.hours_per_second = 0.0
	_service = _world.buses
	_line = _service.line
	var at := _line.stops[number].spot(-11.0, 2.6)
	_world.load_around(at)
	_world.game.player.place(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.05))
	_world.game.profile.money = 50
	await physics_frames(5)


func _end() -> void:
	Input.action_release("move_forward")
	_world.queue_free()
	await physics_frames(3)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(save + suffix):
			DirAccess.remove_absolute(save + suffix)


## The only bus of the line, some metres before a stop.
func _send(number: int, back: float) -> BusService.Bus:
	return await _put(fposmod(_line.stops[number].halt - back, _line.track.length))


func _put(along: float) -> BusService.Bus:
	for run: BusService.Run in _service.runs.duplicate():
		_service._drop(run)
	await physics_frames(2)
	_service._resting = 9999.0  # and it stays the only one
	var run := BusService.Run.new()
	run.along = along
	run.seconds = _line.seconds_at(along)
	run.full = 0.5
	_service.runs.append(run)
	_service._make_real(run, _line.pose(along))
	return run.bus


func _until(condition: Callable, seconds: float) -> float:
	for tick in int(seconds * 120.0 / 6.0):
		if condition.call():
			return tick * 6.0 / 120.0
		await physics_frames(6)
	return INF


## A car on the road, metres along the line, and out from the middle of the bus's way.
func _park(id: StringName, along: float, out: float, turned := false) -> Car:
	var car := Car.create(id)
	var at := _line.pose(along)
	car.transform = Transform3D(at.basis.rotated(Vector3.UP, PI if turned else 0.0), at.origin + at.basis.x * out + Vector3.UP * 0.4)
	_world.game.population.add_child(car)
	car.handbrake = true
	await physics_frames(2)
	return car
