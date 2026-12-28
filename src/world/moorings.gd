class_name Moorings
extends Node
## Boats lying at the jetties: some for anyone to take, and Ines's own at the boatyard.
##
## A boat of hers carries its entry in `Profile.boats` as its `slip` meta. Left far behind, it is fetched back to the yard.

const NEAR := 250.0  # boats lie ready within this distance
const FAR := 340.0
const POPS := 150.0  # past this one can appear in plain view without being noticed
const LEFT_BEHIND := 250.0
const TAKEN := 14.0  # metres from its berth
const REACH := 5.0  # from a jetty's planks to a boat that can be tied up there

var game: Game

var _lying: Dictionary[int, Boat] = {}  # index in Berths.MOORED -> boat
var _empty: Dictionary[int, bool] = {}  # berths she has taken the boat from, until she is far away
var _loose: Array[Boat] = []  # taken, and then left somewhere
var _wait := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	game.player.entered_car.connect(func(car: Car) -> void:
		if car is Boat:
			car.set_meta(&"taken", true)
			(car as Boat).cast_off())
	game.player.exited_car.connect(func(car: Car) -> void:
		if car is Boat:
			tie_up(car as Boat))


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or game.map == null:
		return
	_wait = 0.5
	_tend_public()
	_tend_hers()


## Ropes for a boat left beside a jetty.
func tie_up(boat: Boat) -> void:
	if not boat is Trawler and not boat.wrecked and Berths.nearest(boat.global_position).away < REACH:
		boat.moor()


## True for a boat of her own, which nobody would call theft.
func claim(car: Car) -> bool:
	return not slip_of(car).is_empty()


## The profile's entry for a boat of hers, or an empty one.
static func slip_of(car: Car) -> Dictionary:
	return car.get_meta(&"slip", {}) if is_instance_valid(car) else {}


## The boat in the water for an entry, or null while it is out of sight at the yard.
func boat_of(kept: Dictionary) -> Boat:
	for node in get_tree().get_nodes_in_group("boats"):
		if node.has_meta(&"slip") and is_same(node.get_meta(&"slip"), kept) and not node.is_queued_for_deletion():
			return node
	return null


## Makes a boat hers, wherever it lies.
func keep(boat: Boat, kept: Dictionary) -> void:
	boat.set_meta(&"slip", kept)
	_forget(boat)


## A boat she has sold: it lies where it is until she is gone.
func let_go(boat: Boat) -> void:
	boat.remove_meta(&"slip")
	_loose.append(boat)


## Writes down the state of her boats. Called before each save.
func note_all() -> void:
	for kept in game.profile.boats:
		var boat := boat_of(kept)
		if boat and not boat.wrecked:
			kept.merge(describe(boat), true)


static func describe(boat: Boat) -> Dictionary:
	return {"type": boat.spec.id, "paint": boat.paint, "health": boat.health / boat.spec.health}


## Puts one of her boats in the water as it was written down.
func launch(kept: Dictionary, at: Transform3D) -> Boat:
	var boat := _put(kept.type, at)
	boat.paint = kept.paint
	boat.health = maxf(kept.health, 0.1) * boat.spec.health
	boat.set_meta(&"slip", kept)
	return boat


## Puts a boat of hers at the yard's jetty at once, seen or not: behind the price list nobody notices.
func bring_round(kept: Dictionary) -> void:
	var slip := _free_slip(kept)
	if slip.x != 0.0 and _away(_slip_at(slip, kept).origin) < NEAR:
		launch(kept, _slip_at(slip, kept))


func _put(kind: StringName, at: Transform3D) -> Boat:
	var boat := Boat.create(kind) as Boat
	boat.transform = at.translated(Vector3.DOWN * boat.spec.draft)
	game.add_child(boat)
	boat.moor()
	return boat


func _away(at: Vector3) -> float:
	return at.distance_to(game.player.global_position)


## Close enough to be wanted, and not about to appear before her eyes.
func _may_appear(at: Vector3) -> bool:
	var away := _away(at)
	if away > NEAR or not is_free(at):
		return false
	return away > POPS or Engine.get_process_frames() < 60 or not game.population._in_view(at)


## Out of her reach, and gone from her sight or too small to be made out.
func _is_left(at: Vector3) -> bool:
	return _away(at) > LEFT_BEHIND and (_away(at) > LEFT_BEHIND * 1.6 or not game.population._in_view(at))


func is_free(at: Vector3) -> bool:
	for node in get_tree().get_nodes_in_group("boats"):
		var room := 5.0 if (node as Boat).body_size.z < 10.0 else 13.0  # a ship takes up more of the jetty
		if (node as Boat).global_position.distance_to(at) < room and not node.is_queued_for_deletion():
			return false
	return true


func _tend_public() -> void:
	for i in Berths.MOORED.size():
		var berth := Berths.MOORED[i]
		var at := Berths.mooring(berth[0], berth[1], 2.4, berth[2])
		var boat: Boat = _lying.get(i) if is_instance_valid(_lying.get(i)) else null
		if boat == null:
			_lying.erase(i)
			if _empty.has(i):
				if _away(at.origin) > FAR:
					_empty.erase(i)
			elif _may_appear(at.origin):
				var kinds: Array = berth[3]
				var kind: StringName = kinds[_rng.randi() % kinds.size()]
				boat = _put(kind, Berths.mooring(berth[0], berth[1], CarSpec.named(kind).body_size.x, berth[2]))
				boat.paint = boat.spec.paints[_rng.randi() % boat.spec.paints.size()]
				_lying[i] = boat
		elif boat.driver != null or boat.wrecked or boat.global_position.distance_to(at.origin) > TAKEN:
			_lying.erase(i)
			_empty[i] = true
			_loose.append(boat)
		elif _away(at.origin) > FAR:
			_lying.erase(i)
			boat.queue_free()
	for i in range(_loose.size() - 1, -1, -1):
		var boat: Variant = _loose[i]
		if not is_instance_valid(boat):
			_loose.remove_at(i)
		elif boat.driver == null and _is_left(boat.global_position):
			_loose.remove_at(i)
			boat.queue_free()


func _tend_hers() -> void:
	for i in range(game.profile.boats.size() - 1, -1, -1):
		var kept := game.profile.boats[i]
		var boat := boat_of(kept)
		if boat == null:
			var slip := _free_slip(kept)
			if slip.x != 0.0 and _may_appear(_slip_at(slip, kept).origin):
				launch(kept, _slip_at(slip, kept))
		elif boat.wrecked:
			boat.remove_meta(&"slip")
			_loose.append(boat)
			game.profile.boats.remove_at(i)
			game.hud.note("Tidebreak Boatyard", "Your %s is on the bottom" % boat.spec.display_name)
		elif boat.driver == null and _is_left(boat.global_position):
			kept.merge(describe(boat), true)
			boat.queue_free()


static func _slip_at(slip: Vector2, kept: Dictionary) -> Transform3D:
	return Berths.mooring(Berths.YARD, slip.x, CarSpec.named(kept.type).body_size.x, slip.y)


## A place at the yard's jetty with nothing in it, or zero.
func _free_slip(kept: Dictionary) -> Vector2:
	for slip in Berths.SLIPS:
		if is_free(_slip_at(slip, kept).origin):
			return slip
	return Vector2.ZERO


func _forget(boat: Boat) -> void:
	_loose.erase(boat)
	for i: int in _lying.keys():
		if _lying[i] == boat:
			_lying.erase(i)
			_empty[i] = true
