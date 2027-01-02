class_name TryOut
extends Node
## Three minutes with one of Lotte's cars. It ends when she gets out at the kerb again. Knocks are charged for; whoever is
## not back in time has taken a car, and Reclaim sees to that one. The car itself is on loan (`on_duty`), so no garage and no race will have it.

signal ended(how: StringName)  ## back, late, wreck, or fetched when she could not bring it

const TIME := 180.0
const HOME := 20.0  # metres from the kerb it stood at
const WRECKED := 0.25  # of its price, for one that will not drive again

var game: Game
var offer: Dictionary
var car: Car
var kerb: Vector3
var left := TIME

var sound := 1.0  # of its health when she took it


func _ready() -> void:
	sound = car.health
	game.defeated.connect(_stop.bind(&"fetched"))


## Marks for the knocks it has had since, as Coldwell would count them.
func charge() -> int:
	if not is_instance_valid(car) or car.wrecked:
		return int(CarSpec.named(offer.type).price * WRECKED)
	return knocks(car, sound)


static func knocks(which: Car, from: float) -> int:
	var price := which.spec.price
	var share := (from - which.health) / which.spec.health
	return maxi(int(snappedf(share * price * CarShop.REPAIR, 10.0)), 40) if share > 0.001 else 0


func is_home() -> bool:
	return is_instance_valid(car) and car.global_position.distance_to(kerb) < HOME


func _physics_process(delta: float) -> void:
	left -= delta
	if not is_instance_valid(car) or car.wrecked or car.flooded > 4.0:
		_stop(&"wreck")
	elif game.player.health.dead or game.town.jail.is_held():
		_stop(&"fetched")
	elif is_home() and game.player.car != car and absf(car.speed) < 1.0:
		_stop(&"back")
	elif left <= 0.0:
		_stop(&"back" if is_home() else &"late")
	elif game.town.shift == null and game.town.drive == null:
		var owed := charge()
		game.hud.shift = {"title": "Trying out the %s" % car.spec.display_name, "left": left, "right": "%d marks" % owed if owed > 0 else "No scratch", "under": "Leave it at Copperline's kerb before the time is up"}


func _stop(how: StringName) -> void:
	if is_queued_for_deletion() or not is_physics_processing():
		return
	set_physics_process(false)
	game.hud.shift = {}
	ended.emit(how)
	queue_free()
