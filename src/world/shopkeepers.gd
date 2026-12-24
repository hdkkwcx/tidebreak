class_name Shopkeepers
extends Node
## Someone behind each counter while Ines is near. They greet her, watch her, and run if things turn ugly.

const APPEAR := 75.0
const LEAVE := 105.0
const GREET := 5.0
const GREETINGS := {
	&"gun_shop": ["Keel Street Arms", "Hands where I can see them, wallet where I can reach it."],
	&"clothes_shop": ["Mira Voss", "Salt ruins everything. Lucky for me."],
	&"boatyard": ["Teodor", "Tea is on the stove. Boats are on the water. Prices are on my conscience."],
	&"garage": ["Coldwell", "If it still rolls, I can fix it. If it doesn't, I can fix it slower."],
}

var game: Game
var map: WorldMap
var is_ready := func(_at: Vector3) -> bool: return true

const NOT_IN := {&"boatyard": [&"ground_swell"]}  # jobs during which nobody stands there

var keepers: Dictionary[StringName, Pedestrian] = {}

var _wait := 0.0
var _greeted := {}
var _rng := RandomNumberGenerator.new()


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.25
	var here := game.player.global_position
	for place: StringName in GREETINGS:
		if not map.interiors.has(place):
			continue
		var spot: Transform3D = map.interiors[place].clerk
		var away := spot.origin.distance_to(here)
		var keeper: Pedestrian = keepers.get(place) if is_instance_valid(keepers.get(place)) else null
		if keeper == null:
			if game.director.mission and game.director.mission.id in NOT_IN.get(place, []):
				continue
			if away < APPEAR and away > 9.0 and is_ready.call(spot.origin) and game.heat.level == 0:
				_open(place, spot)
			continue
		if away > LEAVE or game.director.mission and game.director.mission.id in NOT_IN.get(place, []):
			keepers.erase(place)
			_greeted.erase(place)
			keeper.queue_free()
		elif keeper.mood != Pedestrian.Mood.DOWN and keeper.model:
			if keeper.global_position.distance_to(here) < 7.0:
				keeper.model.look_toward(here + Vector3.UP * 1.55)
				if away < GREET and not _greeted.has(place) and game.heat.level == 0:
					_greeted[place] = true
					Events.message.emit("%s: %s" % GREETINGS[place], 3.5)
			else:
				keeper.model.stop_looking()


## True if someone is there to serve her.
func is_open(place: StringName) -> bool:
	var keeper: Variant = keepers.get(place)
	return is_instance_valid(keeper) and keeper.mood != Pedestrian.Mood.DOWN and keeper.mood != Pedestrian.Mood.FLEE


func _open(place: StringName, spot: Transform3D) -> void:
	var keeper := Pedestrian.new()
	_rng.seed = hash(place)  # the same face every day
	keeper.rng.seed = _rng.randi()
	keeper.model = Cast.create(&"teodor") if place == &"boatyard" else CharacterModel.create(CharacterModel.random_look(_rng, &"dockworker" if place == &"garage" else &"shopkeeper"))
	keeper.transform = spot.translated(Vector3.UP * 0.05)
	game.add_child(keeper)
	keepers[place] = keeper
