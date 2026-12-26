class_name TramCase
extends TestCase
## Shared steps for the tests about trams: Skelmar with one tram where it is wanted.

static var _map: SkelmarMap

var save := ""  # each file has its own, so that they can run side by side
var _world: PortMaren


func _plan() -> SkelmarMap:
	if _map == null:
		_map = SkelmarMap.plan(7)
	return _map


func _start(number: int, hour: float) -> PortMaren:
	PortMaren.alone = false
	_world = PortMaren.new()
	_world.game.director.save_path = save
	_world.game.profile.finished.append(Story.ORDER[-1])
	add_child(_world)
	PortMaren.alone = true
	_world.load_around(_plan().trams.stops[number].at.origin)
	_world.day.hour = hour
	_world.day.hours_per_second = 0.0
	_world.game.player.place(Transform3D(Basis.IDENTITY, _stop(number).spot(-13.0, 3.0) + Vector3.UP * 0.05))
	await physics_frames(5)
	return _world


func _end() -> void:
	Input.action_release("move_forward")
	_world.queue_free()
	await physics_frames(3)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(save + suffix):
			DirAccess.remove_absolute(save + suffix)


## The same stop in the running world, or in the plan before there is one.
func _stop(number: int) -> TramLines.Stop:
	return (_world.skelmar.map as SkelmarMap).trams.stops[number]


## Takes a tram of the timetable and puts it on the street some metres before a stop.
func _send(number: int, back: Array) -> Tram:
	var service := _world.trams
	var stop := _stop(number)
	var line: TramLines.Line = service.lines.lines[stop.lines[0]]
	for run in service.runs:
		if run.line != line or run.tram:
			continue
		for i in range(service.real.size() - 1, -1, -1):  # nothing else in its way
			service._retire(i)
		for metres: float in back:
			run.along = fposmod(line.halts[line.stops.find(stop)] - metres, line.track.length)
			run.seconds = line.seconds_at(run.along)
			service._fresh = 3
			var place := line.track.place(run.along)
			if service._may_appear(run, place, place.distance_to(_world.game.player.global_position)):
				service._make_real(run)
				return run.tram
	return null


## Takes cars and people off the street and keeps them off.
func _empty_streets() -> void:
	var town := _world.game.population
	town.max_cars = 0
	town.max_people = 0
	for car: Car in town.cars.duplicate():
		car.queue_free()
	town.cars.clear()
	for person: Pedestrian in town.people.duplicate():
		person.queue_free()
	town.people.clear()
	await physics_frames(2)
