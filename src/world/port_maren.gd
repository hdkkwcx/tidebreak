class_name PortMaren
extends Node3D
## The game itself: the city, the bridge and the second island, the time of day, and every gameplay system running in it.

const START_HOUR := 8.5
const PARKED_RANGE := 130.0
const MAX_PARKED := 14

const FAR_SIDE := 1650.0  # x east of which Skelmar has to be there before anyone stands
const EAST_SIDE := 6144.0  # and Sollen
const SIGHTED := 260.0  # metres off its shore from where she can draw Sollen into her chart

static var alone := false  ## Tests set this to leave out the second island, which takes seconds to plan.
static var without_base := false  ## The same for the third.

var city := City.new()
var skelmar: SkelmarCity  # null until it is ready
var sollen: SollenCity  # the third island, null until it is ready
var port: TarrowPort  # the docks of Tarrowmouth, with the second island
var way_out: SollenWay  # the road there, with the second island
var trawler: TrawlerService
var trams: TramService  # with the second island
var school_bus: SchoolBus  # the same
var lorries: LongLorries  # the same
var buses: BusService  # Port Maren's line
var bikes := ParkedBikes.new()  # and motorcycles between the parked cars
var rounds := Rounds.new()  # vans for the shops and the refuse lorry, on both islands
var base: FieldBase  # what goes on there
var bridge: GreatBridge
var gates: BridgeGates
var atlas: Atlas  # both islands and the bridge as one map
var game := Game.new()
var day := DayCycle.new()
var keepers := Shopkeepers.new()

var _rng := RandomNumberGenerator.new()
var _parked: Dictionary[int, Car] = {}  # parking spot -> car
var _order := PackedInt32Array()
var _district := &""
var _wait := 0.0
var _planning := Thread.new()
var _arriving: Array[Callable] = []  # what is left to do before the second island is there, one step a frame


## Traffic obeys the same lamps the player sees.
class CitySignals extends TrafficSignals:
	var world: PortMaren

	func may_go(junction: int, _heading: Vector3, road := -1) -> bool:
		if road < 0 or not graph.signalled.get(junction, false):
			return true
		var region := world.atlas.region_of_junction(junction)
		var there: City = world.city if region.map == world.city.map else world.sollen if world.sollen and region.map == world.sollen.map else world.skelmar
		return there == null or there.signal_state(junction - region.first_junction, road - region.first_road) == 2


func _ready() -> void:
	_rng.randomize()
	city.map = WorldMap.create(city.city_seed)
	Crossing.join_west(city.map)
	_keep_an_ambulance(city.map)
	atlas = Atlas.over(city.map)
	var saved := Profile.restore(game.director.save_path)
	if saved:
		game.profile = saved
	day.hour = saved.hour if saved else START_HOUR
	if saved:
		_restore_weather(saved)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--hour="):  # for screenshots
			day.hour = float(argument.trim_prefix("--hour="))
		elif argument.begins_with("--weather="):
			day.weather.set_now(StringName(argument.trim_prefix("--weather=")))
	add_child(day)

	game.map = atlas
	game.graph = atlas.graph
	game.footpaths = atlas.footpaths
	game.places = city.map.places.duplicate()
	for id in Berths.LANDINGS:
		game.places[StringName(id + "_jetty")] = Transform3D(Berths.frame(id).basis, Berths.landing(id))
	game.audio.surface_at = _surface
	game.floor_at = func(at: Vector3) -> float: return Tunnel.floor_at(atlas, at)
	game.prepare_ground = load_around
	game.dispatch.is_ready = is_loaded
	var signals := CitySignals.new()
	signals.world = self
	game.population.signals = signals
	game.population.is_wet = func(at: Vector3) -> bool: return atlas.height(at.x, at.z) < -0.3
	game.population.make_car = func() -> Car: return Car.create(CarSpec.random(_rng).id)
	game.population.make_car_of = func(mix: StringName) -> Car: return Car.create(BikeSpec.or_car(_rng, mix))
	var life := game.population.life
	life.district_at = atlas.district_at
	life.spots_near = func(at: Vector3, reach: float) -> Array: return city_at(at).spots_near(at, reach) + (port.ships.spots_near(at, reach) if port else [])  # Port Maren has them at the bus stops
	life.is_deserted = game.town.is_deserted
	life.doors_near = func(at: Vector3, reach: float) -> Array: return skelmar.doors_near(at, reach) if skelmar else []

	var home := city.map.places[&"boatyard"]
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--at=") and city.map.places.has(StringName(argument.trim_prefix("--at="))):
			home = city.map.places[StringName(argument.trim_prefix("--at="))]
			saved = null
	# The title flies over this harbour, and "Continue" takes her to her place: loading it now would only keep the title waiting.
	var start := _place_of(saved) if saved and not TitleScreen.wanted(self) else home * Story.STAND
	game.player.position = start + Vector3.UP * 0.2
	game.player.rotation.y = home.basis.get_euler().y
	city.night = day.night
	add_child(city)
	Sea.map = atlas
	Sea.waters = []
	bridge = GreatBridge.new(city)
	add_child(bridge)
	if not alone:
		_planning.start(SkelmarCity.plan.bind(city, city.city_seed), Thread.PRIORITY_LOW)
	load_around(start)
	add_child(game)
	game.helipads.open(Helipads.YARD, Helipads.yard_frame(), city.materials, WorldMap.QUAY_HEIGHT + 9.0)
	trawler = TrawlerService.new(game, day)
	add_child(trawler)
	gates = BridgeGates.new(bridge, game)
	add_child(gates)
	if city.map.buses:
		buses = BusService.new(game, day, city.map.buses)
		buses.is_loaded = is_loaded
		game.buses = buses
		add_child(buses)
	rounds.game = game
	rounds.hour = func() -> float: return day.hour
	rounds.day = func() -> int: return game.profile.day
	rounds.shops = func(at: Vector3, reach: float) -> Array: return (skelmar if skelmar and at.x > FAR_SIDE else city).shops_near(at, reach)
	rounds.is_lived_in = func(at: Vector3) -> bool: return (skelmar if skelmar and at.x > FAR_SIDE else city).has_houses(at, 26.0)
	add_child(rounds)
	bikes.world = self
	add_child(bikes)
	city.focus = game.player  # only once she is in the world
	keepers.game = game
	game.director.stage.material = city.materials.building
	keepers.map = atlas
	keepers.is_ready = is_loaded
	add_child(keepers)
	game.counters.is_open = keepers.is_open
	game.counters.set_hour = func(hour: float) -> void:
		if hour < day.hour:
			game.profile.day += 1
		game.profile.hour = hour
		day.hour = hour
	game.town.is_open = keepers.is_open
	game.town.is_shut = keepers.is_shut
	game.town.call_in = keepers.call_in
	game.town.keeper = func(place: StringName) -> Pedestrian: return keepers.keepers.get(place) if is_instance_valid(keepers.keepers.get(place)) else null
	game.town.shines_in = day.shines_into
	game.town.daylight = func() -> float: return 1.0 - day.night
	game.town.set_hour = game.counters.set_hour
	keepers.is_closed = game.town.is_closed
	game.town.company = func(place: StringName) -> Array: return keepers.company.get(place, [])
	game.population.indoors = func() -> Array: return keepers.everyone() + (game.town.part(Evenings) as Evenings).everyone()
	game.menu.environment = day.environment
	game.menu.settings.apply(get_viewport(), day.environment)
	_park_near(start)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if TitleScreen.wanted(self):
		add_child(TitleScreen.over(self))
	elif saved and get_tree().current_scene == self:
		_resume()


## The parking place nearest to St. Elmo Hospital belongs to one of its ambulances.
static func _keep_an_ambulance(map: WorldMap) -> void:
	var door := map.places[&"hospital"].origin
	var best := -1
	for i in map.parking.size():
		if best < 0 or map.parking[i].origin.distance_squared_to(door) < map.parking[best].origin.distance_squared_to(door):
			best = i
	if best >= 0 and map.parking[best].origin.distance_to(door) < 70.0:
		map.parking_mix[best] = &"ambulance"


func _exit_tree() -> void:
	if _planning.is_started():
		_planning.wait_to_finish().free()
	SchoolRule.close()
	if Sea.map == atlas:
		Sea.map = null
		Sea.waters = []


## Which island's city a place belongs to.
func city_at(at: Vector3) -> City:
	if sollen and at.x > EAST_SIDE:
		return sollen
	return skelmar if skelmar and at.x > FAR_SIDE else city


## Whether there is solid ground at a place: a detailed chunk, or the bridge.
func is_loaded(at: Vector3) -> bool:
	return bridge != null and bridge.is_on(at) or way_out != null and way_out.is_on(at) or city_at(at).is_loaded(at)


## Makes the ground near a point solid before returning, and the second island with it if that is where it lies.
func load_around(at: Vector3) -> void:
	if at.x > FAR_SIDE:
		_have_skelmar()
	if at.x > EAST_SIDE - 100.0:
		_have_sollen()
	city_at(at).load_around(at)


## Waits until the second island is there, if it is on its way.
func _have_skelmar() -> void:
	if skelmar == null and _planning.is_started():
		_welcome(_planning.wait_to_finish())
	_let_arrive()


func _let_arrive() -> void:
	while not _arriving.is_empty():
		(_arriving.pop_front() as Callable).call()


## The same for the third.
func _have_sollen() -> void:
	_let_arrive()
	if sollen or without_base or skelmar == null:
		return
	_welcome_sollen(_planning.wait_to_finish())
	_let_arrive()


func _plan_sollen() -> void:
	if not without_base:
		_planning.start(SollenCity.plan.bind(skelmar, city.city_seed), Thread.PRIORITY_LOW)


## Boats and swimmers may cross once the bridge is open. Until then the current brings them back, as it always has.
func _open_waters() -> void:
	var open := skelmar != null and not gates.shut
	if open == Sea.waters.is_empty():
		Sea.waters.clear()
		if open:
			Sea.waters.append([Vector2(700, -40), Vector2(2500, -40), 600.0])
			Sea.waters.append([SkelmarMap.MIDDLE - Vector2(300, 0), SkelmarMap.MIDDLE + Vector2(300, 0), 1900.0])
			Sea.waters.append([SkelmarMap.at(Vector2(-1500, 1500)), SkelmarMap.at(Vector2(-900, 1900)), 800.0])  # the approach to Tarrowmouth
			Sea.waters.append([SollenMap.MIDDLE - Vector2(0, 750), SollenMap.MIDDLE + Vector2(0, 750), 1000.0])


func _arrive(island: City) -> void:
	if island is SollenCity:
		_welcome_sollen(island)
	else:
		_welcome(island)


## The second island joins the scene and the map, in steps, because all of them together hold up a frame. `skelmar` is
## set once it can be used.
func _welcome(island: SkelmarCity) -> void:
	var map := island.map as SkelmarMap
	_arriving.append(func() -> void:
		island.night = day.night
		island.focus = city.focus
		add_child(island))
	_arriving.append(func() -> void:
		atlas.add(map, true)
		SchoolRule.open(map)
		game.places.merge(map.places)
		StoryTwo.mark(game.director.spots, map)
		game.helipads.open(Helipads.ACRE, Helipads.acre_frame(map.places[&"airstrip"]), city.materials, 0.5)
		game.helipads.open_hangar(map.places[&"airstrip"], city.materials))
	_arriving.append(func() -> void: game.masts.open_up(map.masts))
	_arriving.append(func() -> void:
		for site in map.sites:
			if site.id == MeridianHouse.PLACE:
				var lift := Lift.at(site, game)
				lift.prepare = load_around
				add_child(lift)
				game.counters.others[&"lift"] = lift
			elif site.id == TarrowControl.PLACE:
				var lift := Lift.between(site, game, TarrowControl.LIFT)
				lift.prepare = load_around
				add_child(lift)
				game.counters.others[&"port_lift"] = lift
			elif site.kind == &"port_forecourt":
				TarrowForecourt.open_rank(atlas, site)
		trams = TramService.new(game, day, map.trams, atlas.regions[-1])
		add_child(trams)
		for r in Tarrow.closed_roads(map):
			game.graph.bar_road(atlas.regions[-1].first_road + r)
		for line: TramLines.Line in map.trams.lines.values():
			for leg in line.legs:
				game.graph.railed[atlas.regions[-1].first_road + leg.road] = true
		var yard := TrailerYard.of(map, game)
		yard.is_loaded = is_loaded
		game.yard = yard
		add_child(yard)
		lorries = LongLorries.new(game, atlas)
		lorries.is_loaded = is_loaded
		lorries.hour = func() -> float: return day.hour
		add_child(lorries)
		rounds.rails = map.trams
		var bus := SchoolBus.new()
		bus.game = game
		bus.hour = func() -> float: return day.hour
		bus.day = func() -> int: return game.profile.day
		school_bus = bus
		add_child(bus)
		skelmar = island)
	_arriving.append(func() -> void: game.town.welcome(map.interiors))
	_arriving.append(func() -> void: add_child(Causeways.create(island, game)))
	_arriving.append(func() -> void:
		port = TarrowPort.of(island, game)
		port.hour = func() -> float: return day.hour
		port.day = func() -> int: return game.profile.day
		port.is_loaded = is_loaded
		add_child(port))
	_arriving.append(func() -> void:
		way_out = SollenWay.of(island)
		add_child(way_out)
		game.graph.bar_road(atlas.regions[-1].first_road + way_out.road)  # no driver has any business there
		_plan_sollen())


## And the third, in the same way. No chart shows it until she has come close.
func _welcome_sollen(island: SollenCity) -> void:
	_arriving.append(func() -> void:
		island.night = day.night
		island.focus = city.focus
		add_child(island))
	_arriving.append(func() -> void:
		var region := atlas.add(island.map, true, "B.", not game.profile.found.has(&"sollen"))
		for r in island.map.graph.roads.size() - 1:
			game.graph.bar_road(region.first_road + r)  # its roads are the garrison's
		StoryThree.mark(game.director.spots, skelmar.map, island.map)
		sollen = island)
	_arriving.append(func() -> void:
		base = FieldBase.open(game, island, is_loaded)
		add_child(base))


## Draws the third island into her chart as soon as she has seen it from close by.
func _look_out() -> void:
	if sollen == null or game.profile.found.has(&"sollen") or SollenMap.off_shore(game.player.global_position) > SIGHTED:
		return
	game.profile.found.append(&"sollen")
	atlas.chart()
	game.hud.note("Sollen Field", "On no chart but yours")


## Puts Ines where a saved game left her, or outside the boatyard for a new one, and hands the view back to her.
func enter(profile: Profile) -> void:
	var home := city.map.places[&"boatyard"]
	var start := _place_of(profile)
	day.hour = profile.hour if profile.position != Vector3.ZERO else START_HOUR
	_restore_weather(profile)
	game.profile = profile
	load_around(start)
	game.player.place(Transform3D(Basis(Vector3.UP, home.basis.get_euler().y), start + Vector3.UP * 0.2))
	game.player.rig.yaw = game.player.rotation.y
	game.player.rig.camera.make_current()
	game.interface.restore()
	game.masts.refresh()
	city.focus = game.player
	if skelmar:
		skelmar.focus = game.player
	if sollen:
		sollen.focus = game.player
	game.population.focus = game.player
	_park_near(start)
	_resume()


## Where a profile puts her: the last checkpoint of a job in hand, where she last stood, or the boatyard for a new game.
func _place_of(profile: Profile) -> Vector3:
	if profile.job.has("at"):
		return profile.job.at.origin
	return profile.position if profile.position != Vector3.ZERO else city.map.places[&"boatyard"] * Story.STAND


## Takes up the job in hand, once the ground under her is solid enough to put people and cars on.
func _resume() -> void:
	for i in 3:
		await get_tree().physics_frame
	# A job of the later chapters cannot go on before its island is there.
	if skelmar == null and StoryTwo.ORDER.has(game.profile.job.get("id", &"")):
		_have_skelmar()
	if StoryThree.ORDER.has(game.profile.job.get("id", &"")):
		_have_skelmar()
		_have_sollen()
	game.director.resume()


func _restore_weather(profile: Profile) -> void:
	if Weather.KINDS.has(profile.weather):
		day.weather.set_now(profile.weather, false)


func _process(delta: float) -> void:
	city.night = day.night
	if sollen:
		sollen.night = day.night
		sollen.focus = city.focus
		FieldLights.look.set_shader_parameter("night", day.night)
	if skelmar:
		skelmar.night = day.night
		MastLamp.night = day.night
		skelmar.focus = city.focus
	if not _arriving.is_empty():
		(_arriving.pop_front() as Callable).call()
	elif _planning.is_started() and not _planning.is_alive():
		_arrive(_planning.wait_to_finish())
	if SchoolRule.site and SchoolRule.rings(game.profile.hour, day.hour, game.profile.day) and SchoolRule.covers(game.player.global_position, 150.0):
		AudioDirector.play_at(&"cable_car_bell", SchoolRule.site.front * Vector3(0, 9.0, 30.0), 3.0, 0.8)
	if day.hour < game.profile.hour - 12.0:
		game.profile.day += 1  # past midnight
	game.profile.hour = day.hour
	game.population.life.hour = day.hour
	game.population.life.day = game.profile.day
	game.population.life.wet = day.weather.kind in [&"rain", &"storm"]
	game.profile.weather = day.weather.kind
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	_open_waters()
	_look_out()
	var here := game.player.global_position
	AudioDirector.sheltered = atlas.interior_at(here) != &"" or Tunnel.holds(atlas, here) or game.player.aboard != null
	day.rain.covered = Tunnel.holds(atlas, here, 14.0)
	var district := atlas.district_at(here)
	if district != _district:
		_district = district
		Events.district_entered.emit(district)
	_park_near(Aircraft.below(game.player))


## What is under her feet, as it is drawn there: a room's floor, a jetty or deck, the sea, a road, or open ground.
func _surface(at: Vector3) -> StringName:
	var room := atlas.interior_at(at)
	if room != &"":
		return &"wood" if room == KeeperRoom.PLACE or atlas.interiors[room].get("boards", false) or Interiors.has(room) and Interiors.spec_of(room).floor == &"boards" else &"stone"
	if trawler and trawler.holds(at):
		return &"metal"
	var below := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, at + Vector3.DOWN * 0.5, 1))
	if not below.is_empty() and below.collider.has_meta(&"underfoot"):
		return below.collider.get_meta(&"underfoot")
	if at.y < 0.05 or at.y < Sea.level(at.x, at.z) - 0.05:
		return &"water"
	var above := at.y - Tunnel.floor_at(atlas, at)
	if atlas.road_clearance(at.x, at.z) <= 0.0:
		# Pavements belong to the road corridor, but stand a kerb's height above it.
		return &"stone" if above > WorldMap.PAVEMENT_RISE * 0.5 else &"tarmac"
	return &"stone" if above > 0.3 else city_at(at).ground_sound(at.x, at.z)  # steps, walls and roofs


## Whether a place is in the school's car park, out of hours and out of sight.
func _has_gone_home(at: Vector3) -> bool:
	return SchoolRule.covers(at) and not SchoolRule.in_session(day.hour, game.profile.day) and not game.population._in_view(at)


## Ambulances, fire engines and patrol cars stand where they belong before anybody else gets a place.
func _parking_order() -> PackedInt32Array:
	if _order.size() != atlas.parking.size():
		var others := PackedInt32Array()
		_order.clear()
		for i in atlas.parking.size():
			if atlas.parking_mix.get(i, &"") in CarSpec.SERVICES:
				_order.append(i)
			else:
				others.append(i)
		_order.append_array(others)
	return _order


## Keeps a few parked cars near the player, and clears those left far behind.
func _park_near(here: Vector3) -> void:
	for spot: int in _parked.keys():
		var car := _parked[spot]
		if not is_instance_valid(car):
			_parked.erase(spot)
		elif car.driver == null and (car.global_position.distance_to(here) > PARKED_RANGE * 1.3 or _has_gone_home(car.global_position)):
			_parked.erase(spot)
			car.queue_free()
	var kept: Array[Vector3] = []  # the cars of a job in hand come back where they stood
	for which: String in ["car", "target"]:
		if game.profile.job.get(which, {}).has("at"):
			kept.append(game.profile.job[which].at.origin)
	bikes.stock(here, kept)
	for i in _parking_order():
		if _parked.size() >= MAX_PARKED:
			return
		var spot := atlas.parking[i]
		if _parked.has(i) or bikes.takes(i) or spot.origin.distance_to(here) > PARKED_RANGE or not is_loaded(spot.origin) or _has_gone_home(spot.origin):
			continue
		if kept.any(func(at: Vector3) -> bool: return spot.origin.distance_to(at) < 6.0) or rounds.is_kept_free(spot.origin):
			continue
		# Appear out of sight, except when the game has only just started.
		if is_inside_tree() and Engine.get_process_frames() > 30 and game.population._in_view(spot.origin):
			continue
		var kind: StringName = atlas.parking_mix.get(i, &"")
		var car := Car.create(kind if CarSpec.IDS.has(kind) else CarSpec.random(_rng, kind if kind != &"" else game.population.life.mix(spot.origin)).id)
		car.transform = spot.translated(Vector3.UP * 0.25)
		car.handbrake = true
		add_child(car)
		_parked[i] = car
