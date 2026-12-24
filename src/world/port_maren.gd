class_name PortMaren
extends Node3D
## The game itself: the city, the time of day, and every gameplay system running in it.

const START_HOUR := 8.5
const PARKED_RANGE := 130.0
const MAX_PARKED := 14

var city := City.new()
var game := Game.new()
var day := DayCycle.new()
var keepers := Shopkeepers.new()

var _rng := RandomNumberGenerator.new()
var _parked: Dictionary[int, Car] = {}  # parking spot -> car
var _district := &""
var _wait := 0.0


## Traffic obeys the same lamps the player sees.
class CitySignals extends TrafficSignals:
	var city: City

	func may_go(junction: int, _heading: Vector3, road := -1) -> bool:
		return road < 0 or not graph.signalled.get(junction, false) or city.signal_state(junction, road) == 2


func _ready() -> void:
	_rng.randomize()
	city.map = WorldMap.create(city.city_seed)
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

	game.map = city.map
	game.graph = city.map.graph
	game.footpaths = city.map.footpaths
	game.places = city.map.places.duplicate()
	for id in Berths.LANDINGS:
		game.places[StringName(id + "_jetty")] = Transform3D(Berths.frame(id).basis, Berths.landing(id))
	game.audio.surface_at = _surface
	game.floor_at = func(at: Vector3) -> float: return city.map.height(at.x, at.z)
	game.prepare_ground = func(at: Vector3) -> void: city.load_around(at)
	game.dispatch.is_ready = func(at: Vector3) -> bool: return city.is_loaded(at)
	var signals := CitySignals.new()
	signals.city = city
	game.population.signals = signals
	game.population.make_car = func() -> Car: return Car.create(CarSpec.random(_rng).id)

	var home := city.map.places[&"boatyard"]
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--at=") and city.map.places.has(StringName(argument.trim_prefix("--at="))):
			home = city.map.places[StringName(argument.trim_prefix("--at="))]
			saved = null
	var start := _place_of(saved) if saved else home * Story.STAND
	game.player.position = start + Vector3.UP * 0.2
	game.player.rotation.y = home.basis.get_euler().y
	city.night = day.night
	add_child(city)
	city.load_around(start)
	add_child(game)
	city.focus = game.player  # only once she is in the world
	keepers.game = game
	keepers.map = city.map
	keepers.is_ready = func(at: Vector3) -> bool: return city.is_loaded(at)
	add_child(keepers)
	game.counters.is_open = keepers.is_open
	game.counters.set_hour = func(hour: float) -> void: day.hour = hour
	game.menu.environment = day.environment
	game.menu.settings.apply(get_viewport(), day.environment)
	_park_near(start)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if TitleScreen.wanted(self):
		add_child(TitleScreen.over(self))
	elif saved and get_tree().current_scene == self:
		_resume()


## Puts Ines where a saved game left her, or outside the boatyard for a new one, and hands the view back to her.
func enter(profile: Profile) -> void:
	var home := city.map.places[&"boatyard"]
	var start := _place_of(profile)
	day.hour = profile.hour if profile.position != Vector3.ZERO else START_HOUR
	_restore_weather(profile)
	game.profile = profile
	city.load_around(start)
	game.player.place(Transform3D(Basis(Vector3.UP, home.basis.get_euler().y), start + Vector3.UP * 0.2))
	game.player.rig.yaw = game.player.rotation.y
	game.player.rig.camera.make_current()
	game.interface.restore()
	city.focus = game.player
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
	game.director.resume()


func _restore_weather(profile: Profile) -> void:
	if Weather.KINDS.has(profile.weather):
		day.weather.set_now(profile.weather, false)


func _process(delta: float) -> void:
	city.night = day.night
	game.profile.hour = day.hour
	game.profile.weather = day.weather.kind
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	var here := game.player.global_position
	AudioDirector.sheltered = city.map.interior_at(here) != &""
	var district := city.map.district_at(here)
	if district != _district:
		_district = district
		Events.district_entered.emit(district)
	_park_near(here)


## What is under her feet, as it is drawn there: a room's floor, a jetty or deck, the sea, a road, or open ground.
func _surface(at: Vector3) -> StringName:
	var room := city.map.interior_at(at)
	if room != &"":
		return &"wood" if room == KeeperRoom.PLACE or Interiors.has(room) and Interiors.ROOMS[room].floor == &"boards" else &"stone"
	var below := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, at + Vector3.DOWN * 0.5, 1))
	if not below.is_empty() and below.collider.has_meta(&"underfoot"):
		return below.collider.get_meta(&"underfoot")
	if at.y < 0.05:
		return &"water"
	var above := at.y - city.map.height(at.x, at.z)
	if city.map.road_clearance(at.x, at.z) <= 0.0:
		# Pavements belong to the road corridor, but stand a kerb's height above it.
		return &"stone" if above > WorldMap.PAVEMENT_RISE * 0.5 else &"tarmac"
	return &"stone" if above > 0.3 else city.ground_sound(at.x, at.z)  # steps, walls and roofs


## Keeps a few parked cars near the player, and clears those left far behind.
func _park_near(here: Vector3) -> void:
	for spot: int in _parked.keys():
		var car := _parked[spot]
		if not is_instance_valid(car):
			_parked.erase(spot)
		elif car.driver == null and car.global_position.distance_to(here) > PARKED_RANGE * 1.3:
			_parked.erase(spot)
			car.queue_free()
	var kept: Array[Vector3] = []  # the cars of a job in hand come back where they stood
	for which: String in ["car", "target"]:
		if game.profile.job.get(which, {}).has("at"):
			kept.append(game.profile.job[which].at.origin)
	for i in city.map.parking.size():
		if _parked.size() >= MAX_PARKED:
			return
		var spot := city.map.parking[i]
		if _parked.has(i) or spot.origin.distance_to(here) > PARKED_RANGE or not city.is_loaded(spot.origin):
			continue
		if kept.any(func(at: Vector3) -> bool: return spot.origin.distance_to(at) < 6.0):
			continue
		# Appear out of sight, except when the game has only just started.
		if is_inside_tree() and Engine.get_process_frames() > 30 and game.population._in_view(spot.origin):
			continue
		var car := Car.create(CarSpec.random(_rng).id)
		car.transform = spot.translated(Vector3.UP * 0.25)
		car.handbrake = true
		add_child(car)
		_parked[i] = car
