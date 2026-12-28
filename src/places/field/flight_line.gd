class_name FlightLine
extends Node
## The machines of Sollen Field. They stand on their pads, in the hangars and in the motor pool whenever she is near, and nobody writes down who takes one:
## that is for Helipads, if she sets it down on a pad of hers. A place she has emptied is filled again once she has been away.

const NEAR := 750.0
const FAR := 1150.0
const LEFT := 450.0  # one that stands about elsewhere is given up at this distance
const HELD := 190.0  # beyond this the ground may be only a picture, so whatever stands there is held in place

var game: Game
var is_solid: Callable  ## Whether there is ground to stand on at a place.
var stands: Array[Transform3D] = []
var types: Array[StringName] = []
var motor: Array[Array] = []  ## What stands on wheels: [where, type]. Set before it enters the tree.

var _craft: Array[Car] = []
var _emptied: Array[bool] = []
var _astray: Array[Car] = []
var _wait := 0.0


func _ready() -> void:
	var pads := Airfield.pads()
	for row: Array in [[pads[0], &"dipper", 90.0], [pads[1], &"bustard", 90.0], [pads[2], &"dipper", 90.0], [Vector2(-106, -340), &"dipper", -90.0], [Vector2(-106, -272), &"bustard", -90.0]]:
		var at := SollenMap.at(row[0])
		stands.append(Transform3D(Basis(Vector3.UP, deg_to_rad(row[2])), Vector3(at.x, SollenMap.LEVEL + 0.14, at.y)))
		types.append(row[1])
	for row: Array in motor:
		stands.append((row[0] as Transform3D).translated(Vector3.UP * 0.12))
		types.append(row[1])
	_craft.resize(stands.size())
	_emptied.resize(stands.size())


func _physics_process(delta: float) -> void:
	var here := Aircraft.below(game.player)
	for list: Array in [_craft, _astray]:  # every tick: she may be put somewhere else at once, and the ground goes with her
		for craft: Variant in list:
			if is_instance_valid(craft):
				craft.freeze = craft.driver == null and (craft.global_position.distance_to(here) > HELD or not is_solid.call(craft.global_position))
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.4
	for i in stands.size():
		_tend(i, here)
	for craft: Variant in _astray.duplicate():
		if not is_instance_valid(craft) or game.helipads.claim(craft):
			_astray.erase(craft)
			continue
		var gone: float = craft.global_position.distance_to(here)
		if craft.driver == null and gone > LEFT and not game.population._in_view(craft.global_position):
			_astray.erase(craft)
			craft.queue_free()


## One of the field's that was taken from somewhere else than its own stands.
func look_after(craft: Car) -> void:
	_astray.append(craft)


func _tend(i: int, here: Vector3) -> void:
	var stand := stands[i].origin
	var away := stand.distance_to(here)
	var craft: Variant = _craft[i]
	if not is_instance_valid(craft):
		_craft[i] = null
		if away > FAR:
			_emptied[i] = false
		elif away < NEAR and not _emptied[i]:
			_craft[i] = _put(i)
		return
	if craft.driver != null or craft.wrecked or craft.global_position.distance_to(stand) > 12.0:
		_astray.append(craft)  # taken: from now on it is wherever she leaves it
		_craft[i] = null
		_emptied[i] = true
	elif away > FAR:
		craft.queue_free()
		_craft[i] = null


func _put(i: int) -> Car:
	var craft := Car.create(types[i])
	craft.transform = stands[i]
	craft.freeze = true
	game.add_child(craft)
	craft.paint = CarSpec.named(types[i]).paints[0]
	craft.set_meta(&"field", true)  # the garrison's
	return craft
