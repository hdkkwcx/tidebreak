class_name Game
extends Node3D
## Joins the systems into a running game: player, population, heat, constables, HUD and what happens on defeat.

const OFFICERS: Array[int] = [0, 2, 4, 6, 8, 10]
const DISPATCH_RING := Vector2(38.0, 85.0)

signal defeated

var map: WorldMap  # none on the test block
var graph: RoadGraph
var footpaths: Array[PackedVector3Array] = []
var places: Dictionary[StringName, Transform3D] = {}

var player := Player.new()
var profile := Profile.new()
var heat := Heat.new()
var population := Population.new()
var hud := Hud.new()
var director := MissionDirector.new()
var menu := Menu.new()
var audio := GameAudio.new()
var interface := Interface.new()  # map, phone, shops, waypoint and what the profile keeps
var constables: Array[Constable] = []

## Set by the city: makes sure the ground exists before someone is moved there.
var prepare_ground := func(_at: Vector3) -> void: pass

var make_uniform := func() -> CharacterModel: return CharacterModel.create(CharacterModel.random_look(_rng, &"constable"))

var _wait := 0.0
var _down := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	CharacterModel.warm_up()
	add_child(player)
	add_child(heat)
	population.graph = graph
	population.footpaths = footpaths
	population.focus = player
	population.make_look = func() -> CharacterModel:
		var roles := [&"civilian", &"civilian", &"civilian", &"office", &"dockworker", &"shopkeeper"]
		return CharacterModel.create(CharacterModel.random_look(population.rng, roles[population.rng.randi() % roles.size()]))
	add_child(population)
	heat.find_witnesses = population.witnesses
	hud.graph = graph
	hud.map = map
	hud.places = places
	hud.player = player
	hud.health = player.health
	hud.heat = heat
	hud.money = profile.money
	add_child(hud)
	director.game = self
	add_child(director)
	menu.settings = Settings.restore()
	menu.quit_to_desktop.connect(func() -> void:
		interface.save_game()
		get_tree().quit())
	add_child(menu)
	add_child(ShotEffects.new())
	audio.game = self
	add_child(audio)
	interface.game = self
	add_child(interface)
	Events.character_died.connect(_on_death)
	player.entered_car.connect(_on_entered)
	player.shot.connect(_on_shot)


func _physics_process(delta: float) -> void:
	hud.weapon = player.weapon()
	profile.seconds_played += delta
	heat.advance(delta, player.global_position)
	if player.health.dead:
		_down += delta
		if _down > 3.0:
			_recover(&"hospital", "Patched up at St. Elmo. The bill came out of your pocket.")
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.4
		_dispatch()


func _dispatch() -> void:
	for i in range(constables.size() - 1, -1, -1):
		var far := constables[i].global_position.distance_to(player.global_position) > DISPATCH_RING.y * 1.6
		if far or (heat.level == 0 and not population._in_view(constables[i].global_position)):
			constables[i].queue_free()
			constables.remove_at(i)
	var active := constables.filter(func(c: Constable) -> bool: return c.mood != Constable.Mood.DOWN).size()
	if active >= OFFICERS[heat.level] or footpaths.is_empty():
		return
	for attempt in 24:
		var path := footpaths[_rng.randi_range(0, footpaths.size() - 1)]
		if path.size() < 2:
			continue
		var segment := _rng.randi_range(1, path.size() - 1)
		var spot := path[segment - 1].lerp(path[segment], _rng.randf())
		var distance := spot.distance_to(player.global_position)
		if distance < DISPATCH_RING.x or distance > DISPATCH_RING.y or population._in_view(spot):
			continue
		var constable := Constable.new()
		constable.heat = heat
		constable.suspect = player
		constable.rng.seed = _rng.randi()
		constable.model = make_uniform.call()
		constable.position = spot + Vector3.UP * 0.1
		constable.arrested.connect(_on_arrested)
		add_child(constable)
		constables.append(constable)
		return


func _on_shot(traces: Array[Dictionary]) -> void:
	for trace in traces:
		if trace.collider is Guard:
			return  # nobody rings the constables over hired guards
		if trace.collider is Constable:
			Events.crime_committed.emit(&"assaulting_constable", trace.to, 5.0)
			return
		if trace.collider is Pedestrian:
			Events.crime_committed.emit(&"assault", trace.to, 2.0)
			return


func _on_death(victim: Node3D, attacker: Node3D) -> void:
	if attacker == player and victim != player and not victim is Guard:
		Events.crime_committed.emit(&"killing", victim.global_position, 12.0 if victim is Constable else 6.0)


func _on_entered(car: Car) -> void:
	for child in car.get_children():
		if child is TrafficDriver:
			Events.crime_committed.emit(&"car_theft", car.global_position, 2.0)
			return


func _on_arrested() -> void:
	if not player.health.dead:
		_recover(&"police_station", "Booked, fined and back on the street.")


## Wakes Ines at a known place with a fine of a tenth of her money, up to 2000.
func _recover(place: StringName, text: String) -> void:
	_down = 0.0
	if player.car:
		player.leave_car()
	profile.spend(mini(profile.money / 10, 2000))
	heat.clear()
	for constable in constables:
		constable.queue_free()
	constables.clear()
	var spot: Transform3D = places.get(place, Transform3D.IDENTITY)
	var at := spot * Story.STAND
	prepare_ground.call(at)
	player.place(Transform3D(Basis(Vector3.UP, spot.basis.get_euler().y), at + Vector3.UP * 0.2))
	player.health.revive()
	player.wake()
	hud.say(text, 5.0)
	defeated.emit()
