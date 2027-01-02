class_name Reclaim
extends Node
## A car of Lotte's that was not back in time. No garage takes it in. Brought back after all, it costs no more than its knocks; left
## anywhere else, it is fetched once Ines has gone; and as long as she drives it the constables know its number.

signal over(how: StringName)  ## back, fetched or gone

const WANTED := &"wanted_back"
const AFTER := 12.0  # seconds for which she has left it
const AWAY := 35.0  # metres she is from it by then, or it is out of her sight
const KNOWN := 75.0  # seconds at the wheel from one report to the next

var game: Game
var offer: Dictionary
var car: Car
var kerb: Vector3
var sound := 1.0  # of its health when she took it
var fine := 0  # what Lotte has written down for it

var _left := 0.0
var _driven := 0.0


static func is_wanted(which: Car) -> bool:
	return which.has_meta(WANTED)


func _ready() -> void:
	car.set_meta(WANTED, true)


func noun() -> String:
	return CarSpec.named(offer.type).noun()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(car) or car.is_queued_for_deletion() or car.wrecked or car.flooded > 4.0:
		_end(&"gone")
		return
	if game.player.car == car:
		_left = 0.0
		_driven += delta
		if _driven > KNOWN and game.heat.level == 0 and game.director.mission == null and game.races.running == &"":
			_driven = 0.0
			game.heat.report(&"car_theft", car.global_position, 3.0)
			Events.message.emit("The constables have the number of Lotte's %s. Leave it, or take it back to her kerb." % noun(), 4.5)
		return
	if absf(car.speed) > 1.0:
		return
	if car.global_position.distance_to(kerb) < TryOut.HOME:
		_end(&"back")
		return
	if _left == 0.0:
		Events.message.emit("They will fetch Lotte's %s from here once you have gone." % noun(), 4.0)
	_left += delta
	if _left > AFTER and (car.global_position.distance_to(game.player.global_position) > AWAY or not game.population._in_view(car.global_position)):
		_end(&"fetched")


func _end(how: StringName) -> void:
	set_physics_process(false)
	over.emit(how)
	queue_free()
