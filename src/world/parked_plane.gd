class_name ParkedPlane
extends Node
## Keeps a machine standing somewhere while it is wanted there. Once somebody has taken it, or wrecked it, the place stays empty until she
## has been far away. FlightLine does the same for the garrison's own.

const NEAR := 600.0
const POPS := 170.0  # past this one can appear in plain view without being noticed
const FAR := 1000.0
const HELD := 190.0  # beyond this the ground may be only a picture
const LEFT := 450.0

var game: Game
var type := &"whinchat"
var livery := &"gorse"
var where := Transform3D.IDENTITY
var wanted := func() -> bool: return true
var is_solid := func(_at: Vector3) -> bool: return true  ## Whether there is ground to stand on.
var is_field := false  ## The garrison counts it as its own.
var craft: Aircraft

var _astray: Aircraft
var _emptied := false
var _wait := 0.0


func _physics_process(delta: float) -> void:
	if not game.player.is_inside_tree():  # the world is being taken down
		return
	var here := Aircraft.below(game.player)
	for one: Variant in [craft, _astray]:
		if is_instance_valid(one) and one.is_inside_tree():
			one.freeze = one.driver == null and (one == craft or one.grounded_wheels > 0) and (one.global_position.distance_to(here) > HELD or not is_solid.call(one.global_position))
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.4
	_mind_astray(here)
	var away := where.origin.distance_to(here)
	if not is_instance_valid(craft):
		craft = null
		if away > FAR:
			_emptied = false
		elif away < NEAR and not _emptied and wanted.call() and (away > POPS or not game.population._in_view(where.origin)) and _is_free():
			_put()
		return
	if craft.driver != null or craft.wrecked or craft.global_position.distance_to(where.origin) > 12.0:
		_astray = craft
		craft = null
		_emptied = true
	elif away > FAR or not wanted.call() and not game.population._in_view(where.origin):
		craft.queue_free()
		craft = null


func _mind_astray(here: Vector3) -> void:
	if not is_instance_valid(_astray) or game.helipads.claim(_astray):
		_astray = null
	elif _astray.driver == null and _astray.global_position.distance_to(here) > LEFT and not game.population._in_view(_astray.global_position):
		_astray.queue_free()
		_astray = null


func _is_free() -> bool:
	for node in get_tree().get_nodes_in_group("vehicles"):
		if (node as Node3D).global_position.distance_to(where.origin) < 7.0 and not node.is_queued_for_deletion():
			return false
	return game.player.global_position.distance_to(where.origin) > 6.0


func _put() -> void:
	craft = Car.create(type) as Aircraft
	craft.transform = where.translated(Vector3.UP * 0.08)
	craft.freeze = true
	game.add_child(craft)
	var look := {"type": type}
	Livery.note(look, livery)
	craft.fit(look)
	if is_field:
		craft.set_meta(&"field", true)
