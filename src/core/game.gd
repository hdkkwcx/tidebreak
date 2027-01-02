class_name Game
extends Node3D
## Joins the systems into a running game: player, population, heat, constables, HUD and what happens on defeat.

signal defeated

## Where she comes round or is let go, and what she hears there. The nearest one counts, so each island has its own.
const HOSPITALS: Dictionary[StringName, String] = {
	&"hospital": "Patched up at St. Elmo Hospital. The bill came out of your pocket.",
	&"skelmar_hospital": "Patched up at Southside Infirmary. The bill came out of your pocket.",
}
const STATIONS: Dictionary[StringName, String] = {
	&"police_station": "Booked, fined and back on the street.",
	&"skelmar_police": "Booked and fined by Skelmar's constables, and back on the street.",
}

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
var jobs := SideJobs.new()
var menu := Menu.new()
var audio := GameAudio.new()
var interface := Interface.new()  # map, phone, shops, waypoint and what the profile keeps
var dispatch := Dispatch.new()
var delivery := CarDelivery.new()  # cars from the garage, driven to her
var moorings := Moorings.new()  # boats at the jetties
var helipads := Helipads.new()  # her aircraft
var races := Races.new()
var letters := Letters.new()  # in the old letter boxes
var masts := Masts.new()  # of Skelmar's radio
var counters := Counters.new()
var town := Town.new()  # rooms to spend time in, and what the town remembers of her
var rescue := Rescue.new()  # ambulances and fire engines
var buses: BusService  # Port Maren's line, once the city runs it
var field: FieldBase  # the air base, once its island is there
var yard: TrailerYard  # tractors and trailers, once Skelmar is there
var fleet: TarrowFleet  # the same for what lifts containers and pallets at Tarrowmouth

## Set by the city: makes sure the ground exists before someone is moved there.
var floor_at := func(_at: Vector3) -> float: return -40.0  ## Ground level, set by the city.
var prepare_ground := func(_at: Vector3) -> void: pass

var make_uniform := func() -> CharacterModel: return CharacterModel.create(CharacterModel.random_look(_rng, &"constable"))

var _down := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	helipads.game = self  # a save on Skelmar has its pad laid before the game is in the scene


func _ready() -> void:
	CharacterModel.warm_up()
	VehicleModel.warm_up()
	add_child(player)
	add_child(heat)
	population.graph = graph
	population.footpaths = footpaths
	population.focus = player
	population.make_look = func() -> CharacterModel:
		var roles := [&"civilian", &"civilian", &"civilian", &"office", &"dockworker", &"shopkeeper"]
		return CharacterModel.create(CharacterModel.random_look(population.rng, roles[population.rng.randi() % roles.size()]))
	population.make_look_of = func(role: StringName) -> CharacterModel:
		return population.make_look.call() if role == &"" else CharacterModel.create(CharacterModel.random_look(population.rng, role))
	add_child(population)
	heat.find_witnesses = population.witnesses
	dispatch.graph = graph
	dispatch.footpaths = footpaths
	dispatch.heat = heat
	dispatch.player = player
	dispatch.in_view = population._in_view
	dispatch.make_uniform = func() -> CharacterModel: return make_uniform.call()
	dispatch.arrested.connect(_on_arrested)
	add_child(dispatch)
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
	jobs.game = self
	add_child(jobs)
	delivery.game = self
	add_child(delivery)
	moorings.game = self
	add_child(moorings)
	add_child(helipads)
	menu.settings = Settings.restore()
	menu.quit_to_desktop.connect(func() -> void:
		interface.save_game()
		get_tree().quit())
	add_child(menu)
	var shots := ShotEffects.new()
	shots.surface_at = func(at: Vector3) -> StringName: return audio.surface_at.call(at)
	add_child(shots)
	var warm_up := WarmUp.new()
	warm_up.shots = shots
	add_child(warm_up)
	audio.game = self
	add_child(audio)
	interface.game = self
	add_child(interface)
	races.game = self
	add_child(races)
	races.clearing.connect(dispatch.make_way_for_race)
	letters.game = self
	add_child(letters)
	masts.game = self
	add_child(masts)
	counters.game = self
	add_child(counters)
	counters.others[&"helipads"] = helipads
	town.game = self
	add_child(town)
	rescue.game = self
	add_child(rescue)
	Events.character_died.connect(_on_death)
	player.entered_car.connect(_on_entered)
	player.shot.connect(_on_shot)


func _physics_process(delta: float) -> void:
	hud.weapon = player.weapon()
	profile.seconds_played += delta
	heat.advance(delta, player.global_position)
	_keep_in_world()
	if player.health.dead:
		_down += delta
		if _down > 3.0:
			_recover(HOSPITALS)
		return


## Gets her out of a sinking car, and back onto the ground if she ever falls through it.
func _keep_in_world() -> void:
	if player.car and player.car.flooded > 5.5 and player.car.global_position.y < -1.6:
		player.leave_car()
	if player.global_position.y > floor_at.call(player.global_position) - 5.0 or player.health.dead or graph == null or graph.junctions.is_empty():
		return
	push_warning("Fell out of the world at %s" % player.global_position)
	if player.car:
		player.leave_car()
	var near := graph.junctions[graph.nearest_junction(player.global_position)]
	prepare_ground.call(near)
	player.place(Transform3D(Basis.IDENTITY, near + Vector3.UP * 0.5))


func _on_shot(traces: Array[Dictionary]) -> void:
	for trace in traces:
		if trace.collider is Guard:
			return  # nobody rings the constables over hired guards
		if trace.collider is Constable:
			Events.crime_committed.emit(&"assaulting_constable", trace.to, 5.0)
			return
		if trace.get("person", false) and _on_patrol(trace.collider):
			Events.crime_committed.emit(&"assaulting_constable", trace.to, 5.0)
			return
		if trace.collider is Pedestrian or trace.get("person", false):
			Events.crime_committed.emit(&"assault", trace.to, 2.0)
			return


func _on_death(victim: Node3D, attacker: Node3D) -> void:
	if attacker == player and victim != player and not victim is Guard:
		Events.crime_committed.emit(&"killing", victim.global_position, 12.0 if victim is Constable or _on_patrol(victim.get_parent()) else 6.0)


static func _on_patrol(where: Node) -> bool:
	return where is Car and (where as Car).spec.id == &"patrol"


func _on_entered(car: Car) -> void:
	if car.has_meta(&"on_duty"):  # lent to her for a shift
		return
	if delivery.claim(car) or moorings.claim(car) or helipads.claim(car):
		return
	var fallen := Occupant.lift_out(car)
	if fallen:
		population.lay_beside(car, fallen)
	var driven := car.engine_on or fallen != null
	var turned_out := Occupant.remove(car)
	if turned_out:
		population.turn_out(car, turned_out)
	var public := car.spec.id in CarSpec.SERVICES or car.has_meta(DriveShift.LENT)  # a firm's own, once the shift is over
	if driven or public:
		Events.crime_committed.emit(&"car_theft", car.global_position, 3.0 if public else 2.0)


func _on_arrested() -> void:
	if not player.health.dead:
		town.book.add(&"arrests")
		town.burglary.leave_visit()
		if town.book.seize() + (town.part(MarketHall) as MarketHall).on_arrest() > 0:
			hud.note("Constabulary", "They kept what was not yours")
		if town.jail.takes(heat.level):
			town.jail.take_in()
			defeated.emit()
			return
		Record.settle(town.book)
		_recover(STATIONS)


## Of the places in a list, the one closest to her. Those that this world does not have do not count.
func _nearest(choices: Dictionary[StringName, String]) -> StringName:
	var best: StringName = choices.keys()[0]
	for place in choices:
		if places.has(place) and (not places.has(best) or places[place].origin.distance_to(player.global_position) < places[best].origin.distance_to(player.global_position)):
			best = place
	return best


## Wakes Ines at the nearest of these places with a fine of a tenth of her money, up to 2000.
func _recover(choices: Dictionary[StringName, String]) -> void:
	_down = 0.0
	town.burglary.leave_visit()
	var place := _nearest(choices)
	var text := choices[place]
	if player.car:
		player.leave_car()
	profile.spend(mini(profile.money / 10, 2000))
	heat.clear()
	dispatch.stand_down()
	var spot: Transform3D = places.get(place, Transform3D.IDENTITY)
	var at := spot * Story.STAND
	prepare_ground.call(at)
	player.place(Transform3D(Basis(Vector3.UP, spot.basis.get_euler().y), at + Vector3.UP * 0.2))
	player.health.revive()
	player.wake()
	hud.say(text, 5.0)
	defeated.emit()
