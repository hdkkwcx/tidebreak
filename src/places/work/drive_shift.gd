class_name DriveShift
extends Node
## A shift behind the wheel. It runs as one Mission, so goal, course and time limit look like those of any job, but every piece
## of work is paid as it is done: whoever quits, wrecks the car or gives up keeps what she has earned so far.
## Subclasses give the steps, and watch over what happens in them.

signal ended(shift: DriveShift, finished: bool)

var game: Game
var kind: StringName  # of Careers
var mission: Mission
var car: Car  # the firm's
var earned := 0
var grade := 0


func _ready() -> void:
	grade = Careers.grade(game.town.book, kind)


## Starts it. The mission is this shift's until it ends.
func run(title: String, steps: Array[Dictionary]) -> void:
	mission = Mission.new()
	mission.id = StringName("work_" + kind)
	mission.title = title
	mission.steps = steps
	mission.step_started.connect(_on_step)
	mission.succeeded.connect(func(_id: StringName, _pay: int) -> void: stop(true))
	mission.failed.connect(func(reason: String) -> void: _give_up.call_deferred(reason))
	mission.tree_exiting.connect(func() -> void: stop.call_deferred(false))  # given up on the phone
	game.director.run(mission)


## Money for something done, at once and by her grade.
func pay(amount: float) -> int:
	var sum := maxi(roundi(amount * Careers.RATES[grade]), 0)
	earned += sum
	game.profile.earn(sum)
	return sum


## Puts one of the firm's vehicles on the ground for her. Taking it is no crime while the shift lasts.
func bring(type: StringName, at: Transform3D, paint := Color.TRANSPARENT) -> Car:
	game.prepare_ground.call(at.origin)
	car = Car.create(type)
	if paint != Color.TRANSPARENT:
		car.paint = paint
	car.handbrake = true
	car.transform = at.translated(Vector3.UP * 0.3)
	car.set_meta(&"on_duty", true)
	game.add_child(car)
	return car


func stop(finished: bool) -> void:
	if is_queued_for_deletion():
		return
	game.hud.shift = {}
	_clear()
	if is_instance_valid(car):
		car.remove_meta(&"on_duty")
		if game.player.car == car:
			game.player.leave_car()
		car.handbrake = true
		game.population.cars.append(car)  # cleared away with the traffic once nobody looks
	ended.emit(self, finished)
	queue_free()


## A shift is not tried again from a checkpoint: it is over.
func _give_up(reason: String) -> void:
	if game.director.mission == mission:
		game.director.abandon()
	Events.message.emit(reason, 4.0)
	stop(false)


func _on_step(_index: int, _step: Dictionary) -> void:
	pass


## What a subclass has put into the world.
func _clear() -> void:
	pass
