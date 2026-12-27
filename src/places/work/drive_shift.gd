class_name DriveShift
extends Node
## A shift behind the wheel. It runs as one Mission, so goal, course and time limit look like those of any job, but every piece
## of work is paid as it is done: whoever quits, wrecks the car or gives up keeps what she has earned so far. A shift is not
## written into the save: a loaded game goes on before its start, with the money earned until then.
## Subclasses give the steps, and watch over what happens in them in _watch().

signal ended(shift: DriveShift, finished: bool)

const LENT := &"lent"  # the firm's, and the shift is over: taking it now is theft

var game: Game
var kind: StringName  # of Careers
var mission: Mission
var car: Car  # the firm's
var earned := 0
var grade := 0
var why := ""  # what ended it early
var scrap := "That one will not be driven again"  # said when the firm's car is lost

var _over := false


func _ready() -> void:
	grade = Careers.grade(game.town.book, kind)


func _exit_tree() -> void:
	_over = true  # the whole world goes, or the shift has cleared up already


## Starts it. The mission is this shift's until it ends.
func run(title: String, steps: Array[Dictionary]) -> void:
	game.interface.save_game()  # whoever quits wakes up here
	mission = Mission.new()
	mission.id = StringName("work_" + kind)
	mission.title = title
	mission.steps = steps
	mission.step_started.connect(_on_step)
	mission.succeeded.connect(func(_id: StringName, _pay: int) -> void: stop(true))
	mission.failed.connect(func(reason: String) -> void: _give_up.call_deferred(reason))
	mission.tree_exiting.connect(func() -> void: stop.call_deferred(false))  # given up on the phone
	game.director.run(mission)


func is_on() -> bool:
	return not _over and is_instance_valid(mission) and mission.running


func _physics_process(delta: float) -> void:
	if not is_on():
		return
	if car != null and (not is_instance_valid(car) or car.wrecked or car.flooded > 2.0):
		mission.fail(scrap)
		return
	_watch(delta)


## Money for something done, at once and by her grade.
func pay(amount: float) -> int:
	var sum := maxi(roundi(amount * Careers.RATES[grade]), 0)
	earned += sum
	if sum > 0:
		game.profile.earn(sum)
	return sum


## Puts one of the firm's vehicles on the ground for her. Taking it is no crime while the shift lasts.
func bring(type: StringName, at: Transform3D, paint := Color.TRANSPARENT) -> Car:
	game.prepare_ground.call(at.origin)
	for old: Car in get_tree().get_nodes_in_group("cars"):  # what an earlier shift left here goes back into the firm's yard
		if old.has_meta(LENT) and old.driver == null and old.global_position.distance_to(at.origin) < 60.0:
			old.queue_free()
			old.remove_from_group("cars")
	car = Car.create(type)
	if paint != Color.TRANSPARENT:
		car.paint = paint
	car.handbrake = true
	car.transform = at.translated(Vector3.UP * 0.3)
	car.set_meta(&"on_duty", true)
	game.add_child(car)
	return car


## True while she sits in the firm's vehicle.
func is_aboard() -> bool:
	return is_instance_valid(car) and game.player.car == car


## The firm's vehicle, nearly standing, within a distance of a spot.
func has_drawn_up(at: Vector3, within: float) -> bool:
	return is_aboard() and absf(car.speed) < 1.2 and car.global_position.distance_to(at) < within


## A free stretch of kerb before a place, for a car to stand at.
func kerb_before(place: StringName) -> Transform3D:
	var shop := CarShop.new()
	shop.garage_at = game.places[place]
	shop.graph = game.graph
	shop.player = game.player
	return shop._bay()


func stop(finished: bool) -> void:
	if _over:
		return
	_over = true
	game.hud.shift = {}
	game.hud.stops = []
	_clear()
	if is_instance_valid(car):
		car.remove_meta(&"on_duty")
		car.set_meta(LENT, true)
		if game.player.car == car:
			game.player.leave_car()
		car.handbrake = true
		if game.director._ride == car:  # no story job may count on it
			game.director._ride = null
		game.population.cars.append(car)  # cleared away with the traffic once nobody looks
	ended.emit(self, finished)
	queue_free()


## A shift is not tried again from a checkpoint: it is over.
func _give_up(reason: String) -> void:
	why = reason
	if game.director.mission == mission:
		game.director.abandon()
	stop(false)


func _on_step(_index: int, _step: Dictionary) -> void:
	pass


## Once a tick while the shift is on.
func _watch(_delta: float) -> void:
	pass


## What a subclass has put into the world.
func _clear() -> void:
	pass
