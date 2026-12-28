class_name MarketHall
extends TownPart
## Trade over the great bridge: Bettine at the Round Cup on Court Hill, and Corin Bray of the freight desk in the ferry terminal.
## Market has the prices, Freight knows what is hers. This finds the car she came with, looks after the ones that carry something,
## and lets the constables look into the boot at the toll gate.

const TRADERS := {Market.SKELMAR: ["Bettine", "The Round Cup, Market Hall"], Market.MAREN: ["Corin Bray", "Freight desk, ferry terminal"]}
const FLOOR_Z := 5.0  # the doorway of the Market Hall, from the front of its plot
const NEAR := 75.0  # metres between the counter and the car
const COMES_BACK := 130.0  # metres at which a loaded car stands there again
const GONE := 200.0
const SEAT := 4.0
const SUNK := 2.0  # seconds in deep water, after which its engine is dead
const SHIFTS: Array[float] = [0.0, 6.5, -6.5, 13.0, -13.0]  # along the kerb, if somebody has taken the place
const ROOM := 4.6
const GATE := 14.0  # half the width of the road at the toll gate
const SEVERITY := 1.5
const CHALK := Color(0.90, 0.89, 0.82)
const SLATE := Color(0.075, 0.085, 0.085)
const WOOD := Color(0.24, 0.16, 0.10)

var screen := MarketScreen.new()

var _last: Car  # she drove it here
var _wait := 0.0
var _side_of_gate := 0.0
var _boards: Array[Dictionary] = []  # {side, day, columns}
var _whose: Profile


func _ready() -> void:
	screen.market = self
	add_child(screen)
	screen.closed.connect(town._save)
	game.player.entered_car.connect(func(car: Car) -> void: _last = car)


func freight() -> Freight:
	return Freight.of(game.profile)


# ---- the two counters ------------------------------------------------------------------------------------------------

func fit(rooms: Dictionary) -> void:
	if not rooms.has(&"ferry_terminal"):
		return
	town._spot(&"ferry_terminal", [13.0, 4.6, 13.0, 6.6], _counter_words.bind(Market.MAREN), screen.show_counter.bind(Market.MAREN), 1.2)
	_hang_board(Market.MAREN, (rooms[&"ferry_terminal"].door as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(13.2, 2.88, 8.4)), false)


func fit_later(rooms: Dictionary) -> void:
	if not rooms.has(&"market_hall"):
		return
	var door: Transform3D = rooms[&"market_hall"].door
	town._spot(&"market_hall", [0.0, 14.85 - FLOOR_Z, 0.0, 17.4 - FLOOR_Z], _counter_words.bind(Market.SKELMAR), screen.show_counter.bind(Market.SKELMAR), 1.2)
	town._spot(&"market_hall", [6.0, 12.9 - FLOOR_Z, 7.4, 12.9 - FLOOR_Z], town._always.bind("Read the price board"), screen.show_board, 1.2)
	_hang_board(Market.SKELMAR, door * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(7.4, 1.62, 12.9 - FLOOR_Z)), true)


func _counter_words(side: StringName) -> Array:
	return [] if town.is_story_room(Market.PLACES[side]) else town._served(Market.PLACES[side], "Trade with %s" % TRADERS[side][0])


## Chalk on slate, readable from the walk past it. On legs it is something to walk into.
func _hang_board(side: StringName, at: Transform3D, on_legs: bool) -> void:
	var stand := Node3D.new()
	stand.transform = at
	add_child(stand)
	var batch := MeshBatch.new()
	batch.box(Transform3D.IDENTITY, Vector3(-1.45, -0.58, 0.0), Vector3(1.45, 0.58, 0.05), MeshBatch.tint(WOOD, 11))
	batch.box(Transform3D.IDENTITY, Vector3(-1.38, -0.51, -0.012), Vector3(1.38, 0.51, 0.0), MeshBatch.tint(SLATE, 11))
	if on_legs:
		for x: float in [-1.36, 1.28]:
			batch.box(Transform3D.IDENTITY, Vector3(x, -at.origin.y + _floor_of(side), 0.0), Vector3(x + 0.08, -0.58, 0.08), MeshBatch.tint(WOOD, 11))
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.9, 2.2, 0.12)
		shape.shape = box
		shape.position.y = -0.5
		body.add_child(shape)
		stand.add_child(body)
	var mesh := ArrayMesh.new()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.85
	batch.add_to(mesh, paint)
	var frame := MeshInstance3D.new()
	frame.mesh = mesh
	frame.visibility_range_end = 60.0
	stand.add_child(frame)
	var columns: Array[Label3D] = []
	for column: Array in [[1.28, HORIZONTAL_ALIGNMENT_LEFT], [-0.38, HORIZONTAL_ALIGNMENT_RIGHT], [-1.28, HORIZONTAL_ALIGNMENT_RIGHT]]:
		var words := Label3D.new()
		words.font = UiStyle.title()
		words.font_size = 46
		words.pixel_size = 0.0022
		words.outline_size = 0
		words.line_spacing = 2.0
		words.modulate = CHALK
		words.shaded = true
		words.horizontal_alignment = column[1]
		words.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(column[0], 0.0, -0.02))
		words.visibility_range_end = 25.0
		stand.add_child(words)
		columns.append(words)
	_boards.append({"side": side, "day": -1, "columns": columns})


func _floor_of(side: StringName) -> float:
	return (game.map.interiors[Market.PLACES[side]].door as Transform3D).origin.y


func _write_boards() -> void:
	for board in _boards:
		if board.day == game.profile.day:
			continue
		board.day = game.profile.day
		var texts := ["Today, by the crate", "Skelmar", "Port Maren"]
		for good: StringName in Market.GOODS:
			texts[0] += "\n" + Market.GOODS[good].title
			for i in 2:
				texts[i + 1] += "\n%d" % Market.price(good, Market.SIDES[i], board.day)
		for i in 3:
			board.columns[i].text = texts[i]


# ---- the car ---------------------------------------------------------------------------------------------------------

## The car she trades from at this counter, or null.
func car_at(side: StringName) -> Car:
	var counter: Vector3 = (game.map.interiors[Market.PLACES[side]].counter as Transform3D).origin
	if _can_carry(_last) and _last.global_position.distance_to(counter) < NEAR:
		return _last
	var best: Car
	for car in _loaded():  # one that came back with a saved game, for which she has not touched the door yet
		if _can_carry(car) and car.global_position.distance_to(counter) < (NEAR if best == null else best.global_position.distance_to(counter)):
			best = car
	return best


func _can_carry(car: Variant) -> bool:
	if not is_instance_valid(car) or car is Boat or car is Aircraft or car is Bike or car.is_queued_for_deletion() or not car.is_inside_tree() or car.wrecked or car.flooded > SUNK:
		return false
	# What is not hers to keep for longer than a job or a shift takes no crates.
	return car.driver in [null, game.player] and not game.interface._is_job_car(car) and car != game.director.stage.wheels and not car.has_meta(&"on_duty")


static func load_of(car: Car) -> int:
	return car.get_meta(&"load", 0) if is_instance_valid(car) else 0


func buy(side: StringName, good: StringName, crates: int) -> bool:
	var car := car_at(side)
	if car == null or not town.is_open.call(Market.PLACES[side]):
		return false
	var load_id := freight().buy(load_of(car), car.spec.id, good, side, crates)
	if load_id == 0:
		return false
	car.set_meta(&"load", load_id)
	game.population.cars.erase(car)  # from now on _keep() clears it away, and knows what is in it
	_write_down(car)
	return true


func sell(side: StringName, good: StringName, crates: int) -> int:
	var car := car_at(side)
	if car == null or not town.is_open.call(Market.PLACES[side]):
		return 0
	var sum := freight().sell(load_of(car), good, side, crates)
	if not freight().has(load_of(car)):
		_let_go(car)
	return sum


## Empty again: a car like any other, cleared away with the traffic.
func _let_go(car: Car) -> void:
	car.remove_meta(&"load")
	if CarDelivery.bay_of(car).is_empty() and not game.population.cars.has(car):
		game.population.cars.append(car)


func _loaded() -> Array[Car]:
	var out: Array[Car] = []
	for node in get_tree().get_nodes_in_group("cars"):
		if node.has_meta(&"load") and not node.is_queued_for_deletion():
			out.append(node)
	return out


func _write_down(car: Car) -> void:
	var kept := CarShop.describe(car)
	kept.at = Transform3D(Basis(Vector3.UP, car.global_rotation.y), car.global_position)
	kept.driven = game.player.car == car
	if CarDelivery.bay_of(car).get("hired", false):
		kept.hired = true
	freight().cars()[load_of(car)] = kept


## Where a load is, for the phone: Vector3.INF while it stands in her garage.
func where(load_id: int) -> Vector3:
	return freight().cars()[load_id].at.origin if freight().cars().has(load_id) else Vector3.INF


func _in_garage(load_id: int) -> bool:
	return game.profile.garage.any(func(kept: Dictionary) -> bool: return kept.get("load", 0) == load_id and not kept.get("out", false))


# ---- what goes on by itself ------------------------------------------------------------------------------------------

func note() -> void:
	for car in _loaded():
		if freight().has(load_of(car)) and not car.wrecked and car.flooded <= SUNK:
			_write_down(car)


func _physics_process(delta: float) -> void:
	_watch_the_gate()
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	_write_boards()
	_keep()


## Sees to every car with something in it: notes where it is, writes off what burnt, and brings back what was cleared away.
func _keep() -> void:
	var rules := freight()
	var seen := {}
	if _whose != game.profile:  # another game was loaded: the numbers in the boots belong to the old one
		if _whose != null:
			for car in _loaded():
				_let_go(car)
		_whose = game.profile
	for car in _loaded():
		var load_id := load_of(car)
		if not rules.has(load_id) or seen.has(load_id) and game.player.car != car:
			_let_go(car)
			continue
		if car.wrecked or car.flooded > SUNK:
			var crates := rules.count(load_id)
			rules.lose(load_id)
			_let_go(car)
			game.hud.note("Freight", "%s with the %s" % ["One crate went" if crates == 1 else "%d crates went" % crates, car.spec.display_name])
			continue
		seen[load_id] = true
		_write_down(car)
		if car.driver == null and CarDelivery.bay_of(car).is_empty() and car.global_position.distance_to(game.player.global_position) > GONE and not game.population._in_view(car.global_position):
			car.queue_free()  # it is written down
	for load_id: int in rules.loads().keys():
		if seen.has(load_id):
			continue
		if _in_garage(load_id):
			rules.cars().erase(load_id)
		elif not rules.cars().has(load_id):
			rules.lose(load_id)  # nothing carries it any more
		elif game.profile.job.get("car", {}).get("load", 0) != load_id:  # the job puts that one there itself
			_bring_back(rules.cars()[load_id])


func _bring_back(kept: Dictionary) -> void:
	var at: Transform3D = kept.at
	var here := game.player.global_position
	if at.origin.distance_to(here) > COMES_BACK or game.player.health.dead or not game.dispatch.is_ready.call(at.origin):
		return
	var others := get_tree().get_nodes_in_group("vehicles")
	for shift in SHIFTS:
		var spot := at.translated_local(Vector3(0, 0, shift))
		if others.any(func(one: Node3D) -> bool: return one.global_position.distance_to(spot.origin) < ROOM) or shift != 0.0 and spot.origin.distance_to(here) < 3.0:
			continue
		var car := CarShop.bring_out(kept, spot.translated(Vector3.UP * 0.25), game)
		if kept.get("hired", false):
			CarDelivery.link(car, CarDelivery.hire_note(kept.type).merged(CarShop.describe(car), true))
		_last = car
		if kept.get("driven", false) and shift == 0.0 and spot.origin.distance_to(here) < SEAT and game.player.car == null:  # she was in it when the game was saved
			game.player.enter_car(car)
		return


## The constables only look into what comes past them, and only for what has no stamp.
func _watch_the_gate() -> void:
	var car := game.player.car
	if car == null or not car.has_meta(&"load"):
		_side_of_gate = 0.0
		return
	var at := car.global_position
	var side := signf(at.x - BridgeGates.PLAZA)
	var passed := _side_of_gate != 0.0 and side != 0.0 and side != _side_of_gate and absf(at.z - Crossing.WEST.z) < GATE
	_side_of_gate = side
	if passed and game.director.mission == null and Market.is_checked(game.profile.day, game.profile.hour):
		look_into(car)


func look_into(car: Car) -> void:
	var crates := freight().seize(load_of(car))
	if crates == 0:
		if freight().has(load_of(car)):
			Events.message.emit("Constable at the gate: Boot, please. ... %s. Drive on, and mind the bump." % _what_is_in(load_of(car)), 4.0)
		return
	if not freight().has(load_of(car)):
		_let_go(car)
	game.hud.note("Constabulary", "%s of lamp oil without a stamp. They keep it" % ("One crate" if crates == 1 else "%d crates" % crates))
	town.book.add(&"seized_crates", crates)
	game.heat.report(&"contraband", car.global_position, SEVERITY)


func _what_is_in(load_id: int) -> String:
	return " and ".join(freight().goods(load_id).slice(0, 2).map(func(good: StringName) -> String: return Market.GOODS[good].title))


## An arrest: whatever has no stamp stays with them, wherever the car is.
func on_arrest() -> int:
	var out := 0
	for load_id: int in freight().loads().keys():
		out += freight().seize(load_id)
	return out
