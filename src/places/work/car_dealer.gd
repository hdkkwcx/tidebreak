class_name CarDealer
extends TownPart
## Copperline Motors: cars to look at, try out, buy and trade in. CarStock has the rules, DealerScreen the papers.
## Its page in the TownBook: `sold` and `seen` by week, `owes` for knocks not paid for, `trial` for those of a car out now.

const PLACE := &"car_dealer"
const WHO := &"lotte"
## Where the four stand: x, height of the floor, z and turn in room space. 0 looks out at the street.
## The last two are for motorcycles.
const SPOTS := [[0.0, 0.08, 9.6, 34.0], [5.3, 0.0, 4.1, -24.0], [-5.1, 0.0, 4.1, 24.0], [-9.2, 0.0, 4.3, 24.0], [-5.6, 0.0, 9.6, 42.0], [-7.4, 0.0, 10.9, 42.0]]
const BESIDE := [Vector2(1.5, -1.5), Vector2(-1.5, -1.5), Vector2(1.5, -1.5), Vector2(1.5, -1.5), Vector2(-0.2, -1.6), Vector2(-0.2, -1.7)]  # where one bends over each bonnet, from its middle
const NEAR := 110.0  # metres at which the cars are put there
const SEEN_TO := 95.0
const FINE_TO := 32.0  # beyond that the simple shape will do
const CHEAPER := 0.95  # for a friend

var trial: TryOut
var reclaim: Reclaim  # of the last one that did not come back
var screen := DealerScreen.new()

var _shown: Array[Node3D] = [null, null, null, null, null, null]
var _what: Array[String] = ["", "", "", "", "", ""]
var _wait := 0.0
var _door := Transform3D.IDENTITY


func _ready() -> void:
	screen.dealer = self
	add_child(screen)
	screen.closed.connect(town._save)


func fit(rooms: Dictionary) -> void:
	if not rooms.has(PLACE):
		return
	_door = rooms[PLACE].door
	var counter: Array = Interiors.spec_of(PLACE).counter
	town._spot(PLACE, [counter[0], counter[1] - 0.1, counter[0], counter[1] + 1.4], town._served.bind(PLACE, "Talk to Lotte"), town._talk.bind(WHO), 1.2)
	for slot in SPOTS.size():
		var at := _spot_of(slot)
		var stand := at * Vector3(BESIDE[slot].x, 0.0, BESIDE[slot].y)
		town.fixtures.add(PLACE, stand, at * Vector3(0.0, 0.0, -1.6), _bonnet_words.bind(slot), _look_under.bind(slot), 0.95)
	town._spot(PLACE, [DealerRoom.SOFA.x, DealerRoom.SOFA.z - 0.95, DealerRoom.SOFA.x, DealerRoom.SOFA.z], town._always.bind("Try the sofa"), _sit_down)
	town._spot(PLACE, [DealerRoom.KEYS.x, DealerRoom.KEYS.z - 0.75, DealerRoom.KEYS.x, DealerRoom.KEYS.z], town._always.bind("Look at the key board"), _look_at_keys)


func _page() -> Dictionary:
	return game.profile.town.get_or_add(&"dealer", {})


func _spot_of(slot: int) -> Transform3D:
	var at: Array = SPOTS[slot]
	return _door * Transform3D(Basis(Vector3.UP, deg_to_rad(at[3])), Vector3(at[0], at[1], at[2]))


# ---- what is for sale ------------------------------------------------------------------------------------------------

## This week's four, or those of a week ahead.
func stock(ahead := 0) -> Array[Dictionary]:
	return CarStock.of_week(CarStock.week_of(game.profile.day) + ahead)


## Those and the two motorcycles: all that stands on the floor.
func on_offer() -> Array[Dictionary]:
	return stock() + CarStock.bikes_of(CarStock.week_of(game.profile.day))


func is_ahead(offer: Dictionary) -> bool:
	return offer.week > CarStock.week_of(game.profile.day)


func price(offer: Dictionary) -> int:
	var full: float = offer.price * (CHEAPER if town.book.rank(WHO) >= TownBook.FRIEND else 1.0)
	return town.dearer(PLACE, int(snappedf(full, 10.0)))


func _marks(what: String, offer: Dictionary) -> Array:
	return (_page().get(what, {}) as Dictionary).get(offer.week, [])


## Notes something about a car of the week, and forgets the weeks gone by.
func _mark(what: String, offer: Dictionary) -> void:
	var pages: Dictionary = _page().get_or_add(what, {})
	for week: int in pages.keys():
		if week < CarStock.week_of(game.profile.day):
			pages.erase(week)
	var slots: Array = pages.get_or_add(offer.week, [])
	if not slots.has(offer.slot):
		slots.append(offer.slot)


func is_sold(offer: Dictionary) -> bool:
	return _marks("sold", offer).has(offer.slot)


func has_looked(offer: Dictionary) -> bool:
	return offer.new or _marks("seen", offer).has(offer.slot)


func owes() -> int:
	if trial == null and _page().has("trial"):  # the game was left with a car out: Lotte's people fetched it
		_page().owes = _page().get("owes", 0) + _page().trial
		_page().erase("trial")
	return _page().get("owes", 0)


func bays_full() -> bool:
	return game.profile.garage.size() >= CarShop.ROOM


## Why she does no business with Ines now, or nothing.
func _why_not_now() -> String:
	if trial:
		return "Bring the other one back first."
	if owes() > 0:
		return "You owe her %s marks." % UiStyle.grouped(owes())
	if game.director.mission or town.drive or town.shift:
		return "Not with a job in hand."
	if game.heat.level > 0:
		return "Not with the constables at the door."
	return ""


func refusal(offer: Dictionary) -> String:
	if is_sold(offer):
		return "Sold."
	var why := _why_not_now()
	if why == "" and bays_full():
		why = "No bay free for it at Coldwell."
	if why == "" and game.profile.money < price(offer):
		why = "You have %s marks." % UiStyle.grouped(game.profile.money)
	return why


func why_no_try(offer: Dictionary) -> String:
	return "Sold." if is_sold(offer) else _why_not_now()


# ---- buying and trading ----------------------------------------------------------------------------------------------

## The money, the papers, the keys: it stands at the kerb when the curtain rises.
func buy(offer: Dictionary) -> void:
	var cost := price(offer)
	if refusal(offer) != "" or not game.profile.spend(cost):
		return
	_mark("sold", offer)
	var kept := {"type": offer.type, "paint": offer.paint, "health": offer.health, "tyres": offer.tyres, "papers": true, "paid": cost}
	kept.merge(Tuning.read(offer))
	game.profile.garage.append(kept)
	AudioDirector.play_ui(&"ui_spend")
	town.warm(WHO, 4, &"bought")
	await town.pass_time(0.2, func() -> void:
		AudioDirector.play_ui(&"car_keys")
		CarDelivery.link(_bring(kept), kept)
		_refresh(true))
	Events.message.emit("Lotte: %s" % ("Papers, two keys, and it is yours. It is at the kerb." if offer.new else "Papers, one key. I told you about the rest. It is at the kerb."), 4.5)
	town._save()


## Cars she could hand in: those with papers, in their bay or standing at the door.
func tradable() -> Array[Dictionary]:
	return game.profile.garage.filter(func(kept: Dictionary) -> bool: return kept.get("papers", false))


func _why_no_trade(kept: Dictionary) -> String:
	var why := _why_not_now()
	if why == "" and kept.get("out", false):
		var car := _out(kept)
		if car == null or car.driver != null or car.global_position.distance_to(_door.origin) > 45.0:
			why = "Bring it to the door, or leave it in its bay."
	return why


func _out(kept: Dictionary) -> Car:
	for node in get_tree().get_nodes_in_group("cars"):
		if is_same(CarDelivery.bay_of(node as Car), kept) and not node.is_queued_for_deletion():
			return node
	return null


func trade(kept: Dictionary) -> void:
	if _why_no_trade(kept) != "":
		return
	var car := _out(kept)
	if car:
		kept.merge(CarShop.describe(car), true)
		car.remove_meta(&"bay")
		car.get_parent().remove_child(car)
		car.queue_free()
	var worth := CarStock.worth(kept)
	for i in game.profile.garage.size():
		if is_same(game.profile.garage[i], kept):
			game.profile.garage.remove_at(i)
			game.profile.earn(worth)
			AudioDirector.play_ui(&"ui_money" if worth > 0 else &"ui_confirm")
			Events.message.emit("Lotte: It was a good %s. I shall say that to the next one, and mean it." % CarSpec.named(kept.type).noun(), 4.0)
			break
	town._save()


## Puts a car on the kerb outside.
func _bring(kept: Dictionary) -> Car:
	var shop := CarShop.new()
	shop.garage_at = _door
	shop.graph = game.graph
	shop.player = game.player
	game.prepare_ground.call(_door.origin)
	var at := shop._bay()
	if game.graph and not game.graph.roads.is_empty():
		var id: int = Course.nearest_on_road(game.graph, _door.origin).road
		at = at.translated_local(Vector3.RIGHT * WayIn.to_kerb(game.graph.roads[id], game.map.info[id].half_width, CarSpec.named(kept.type).body_size.x))
	return CarShop.bring_out(kept, at.translated(Vector3.UP * 0.3), game)


# ---- trying one out --------------------------------------------------------------------------------------------------

func try_out(offer: Dictionary) -> void:
	if why_no_try(offer) != "":
		return
	await town.pass_time(0.1, func() -> void:
		var car := _bring(offer)
		car.set_meta(&"on_duty", true)
		trial = TryOut.new()
		trial.game = game
		trial.offer = offer
		trial.car = car
		trial.kerb = car.global_position
		trial.ended.connect(_on_trial_over)
		add_child(trial)
		_refresh(true)
		AudioDirector.play_ui(&"car_keys")
		game.player.enter_car(car)
		game.player.rig.yaw = car.global_rotation.y)
	Events.message.emit("Lotte: Three minutes. Bring it back the colour it is now.", 4.0)


func _on_trial_over(how: StringName) -> void:
	var done := trial
	var car := done.car
	var cost := done.charge()
	trial = null
	_page().erase("trial")
	if how == &"late":
		_taken(done)
		return
	_owe(cost)
	var name := CarSpec.named(done.offer.type).display_name
	if how == &"wreck":
		_mark("sold", done.offer)
		if is_instance_valid(car):
			car.remove_meta(&"on_duty")
			game.population.cars.append(car)
		town.warm(WHO, -4)
		_refresh()
		_say_owed("Lotte: I have a photograph of it. That is something.", cost)
		return
	if how == &"fetched":
		_away(car)
		game.hud.note("Copperline Motors", "They have fetched the %s%s" % [name, ". You owe %s marks for the knocks" % UiStyle.grouped(owes()) if owes() > 0 else ""])
		return
	town.warm(WHO, 1, &"tried")
	await town.pass_time(0.05, _away.bind(car))
	_say_owed("Lotte: Well? You need not say anything. I saw how you parked it." if cost == 0 else "Lotte: That was not there this morning.", cost)


func _away(car: Car) -> void:
	if is_instance_valid(car):
		if game.player.car == car:
			game.player.leave_car()
		car.get_parent().remove_child(car)
		car.queue_free()
	_refresh(true)


func _say_owed(words: String, cost: int) -> void:
	if cost > 0:
		words += " %s marks%s." % [UiStyle.grouped(cost), ", and you still owe me %s of it" % UiStyle.grouped(owes()) if owes() > 0 else ""]
	Events.message.emit(words, 5.0)


## Takes what she has. The rest is written down.
func _owe(cost: int) -> void:
	var now := mini(cost, game.profile.money)
	game.profile.spend(now)
	if cost > now:
		_page().owes = owes() + cost - now


## The time is up and it is not there. Lotte rings the constables, and nobody has to have seen anything. Ines cannot keep it, see Reclaim.
func _taken(done: TryOut) -> void:
	var car := done.car
	car.remove_meta(&"on_duty")
	game.population.cars.append(car)
	_mark("sold", done.offer)
	var fine := int(CarSpec.named(done.offer.type).price * TryOut.WRECKED)
	_page().owes = owes() + fine
	town.book.grow(WHO, -8)
	town.sway_here(-1)
	game.heat.report(&"car_theft", car.global_position, 3.0)
	reclaim = Reclaim.new()
	reclaim.game = game
	reclaim.offer = done.offer
	reclaim.car = car
	reclaim.kerb = done.kerb
	reclaim.sound = done.sound
	reclaim.fine = fine
	reclaim.over.connect(_on_reclaimed.bind(reclaim))
	add_child(reclaim)
	_refresh()
	var noun := CarSpec.named(done.offer.type).noun()
	Events.message.emit("Lotte has rung the constables. A %s of hers has not come back." % noun, 4.5)
	game.hud.note("Copperline Motors", "The %s is still Lotte's: no garage will take it. You owe %s marks. Bring it back to her kerb and you owe only for the knocks." % [noun, UiStyle.grouped(owes())])


func _on_reclaimed(how: StringName, done: Reclaim) -> void:
	if how == &"gone":
		if is_instance_valid(done.car):
			done.car.remove_meta(Reclaim.WANTED)
		return
	var noun := done.noun()
	var cost := TryOut.knocks(done.car, done.sound)
	game.population.cars.erase(done.car)
	_away(done.car)
	if how == &"back":
		var off := mini(done.fine, owes())  # unless she has paid it meanwhile
		_page().owes = owes() - off
		_owe(cost)
		if owes() == 0:
			_page().erase("owes")
		_say_owed("Lotte: Late. But it is here, and I have told the constables so.", cost)
	else:
		game.hud.note("Copperline Motors", "They have fetched the %s from where you left it.%s" % [noun, " You still owe %s marks for it." % UiStyle.grouped(owes()) if owes() > 0 else ""])
	town._save()


func settle() -> String:
	if not game.profile.spend(owes()):
		return "All of it, please. I do not do sums in pieces."
	_page().erase("owes")
	AudioDirector.play_ui(&"ui_spend")
	return "Thank you. I have thrown the paper away. You may watch it burn, if you like."


# ---- the talk --------------------------------------------------------------------------------------------------------

func rows(who: StringName) -> Array:
	if who != WHO:
		return []
	var out: Array = []
	if owes() > 0:
		out.append(Town._row("Settle what you owe", "For one that came back in another shape, or not at all.", UiStyle.grouped(owes()), settle, game.profile.money >= owes()))
	for offer in on_offer():
		var sold := is_sold(offer)
		var out_now: bool = trial != null and trial.offer.slot == offer.slot
		var detail: String = "New. Nothing is the matter with it." if offer.new else "Used. You know the %s wrong with it." % CarStock.count_words(offer) if has_looked(offer) else "Used. Look under the bonnet first. I would."
		out.append(Town._row(CarSpec.named(offer.type).display_name, detail, "Sold" if sold else "Out" if out_now else UiStyle.grouped(price(offer)), _open.bind(screen.show_offer.bind(offer)), not sold and not out_now))
	if town.book.rank(WHO) >= TownBook.CLOSE:
		out.append(Town._row("What comes in next week", "First sight. Nobody else has this list.", "", _open.bind(screen.show_next)))
	for kept in tradable():
		var why := _why_no_trade(kept)
		var worth := CarStock.worth(kept)
		out.append(Town._row("Hand in your %s" % CarSpec.named(kept.type).display_name, why if why != "" else CarShop.condition(kept) + ".", UiStyle.grouped(worth) if worth > 0 else "For nothing", _open.bind(screen.show_trade.bind(kept)), why == ""))
	return out


## The talk closes first.
func _open(what: Callable) -> String:
	_open_later.call_deferred(what)
	return ""


func _open_later(what: Callable) -> void:
	await town.talk_over()
	what.call()


# ---- on the floor ----------------------------------------------------------------------------------------------------

func _on_floor(slot: int) -> bool:
	return is_instance_valid(_shown[slot]) and _shown[slot].has_meta(&"offer")


func _bonnet_words(slot: int) -> Array:
	if town.is_busy() or not town.is_open.call(PLACE) or not _on_floor(slot):
		return []
	var offer: Dictionary = _shown[slot].get_meta(&"offer")
	return [&"interact", "%s the %s" % ["Look over" if offer.new or has_looked(offer) else "Look under the bonnet of", CarSpec.named(offer.type).display_name]]


## She is a mechanic. The bonnet tells her everything.
func _look_under(slot: int) -> void:
	var offer: Dictionary = _shown[slot].get_meta(&"offer")
	if not has_looked(offer):
		var hood: MeshInstance3D = (_shown[slot].get_node("Model") as VehicleModel).panels.get(&"Hood")
		AudioDirector.play_at(&"car_door_open_b_real", _shown[slot].global_position)
		if hood:
			_lift(hood, 1.0)
		var done: bool = await town.hold(2.2, &"Interact")
		if is_instance_valid(hood):
			_lift(hood, 0.0)
		if not done:
			return
		AudioDirector.play_at(&"car_door_close_b_real", game.player.global_position)
		_mark("seen", offer)
	screen.show_offer(offer)


## Hinged where it meets the windscreen.
func _lift(hood: MeshInstance3D, amount: float) -> void:
	var rest: Vector3 = hood.get_meta(&"rest", hood.position)
	hood.set_meta(&"rest", rest)
	var hinge := Vector3(0.0, hood.get_aabb().end.y * 0.9, hood.get_aabb().end.z)
	var move := func(share: float) -> void:
		var turn := Basis(Vector3.RIGHT, deg_to_rad(48.0) * share)
		hood.transform = Transform3D(turn, rest + hinge - turn * hinge)
	hood.create_tween().tween_method(move, 1.0 - amount, amount, 0.45).set_trans(Tween.TRANS_SINE)


func _sit_down() -> void:
	town._sit(PLACE, DealerRoom.SOFA + Vector3(0, -0.02, 0.1), 0.0)
	Events.message.emit(["The film is still on it. It says so when you sit down.", "From here you can see four cars and the ferry. Nobody has ever bought anything on this sofa.", "Under the cushion: a button, a ferry ticket, and a list of colours with 'red' crossed out."][town.book.add(&"sofa") % 3], 4.5)


func _look_at_keys() -> void:
	var sold := stock().filter(is_sold).size()
	Events.message.emit(["%d keys on the board, %d empty hooks. The hook marked 'gearbox' has a black ribbon." % [4 - sold, sold], "Every key has a label in Lotte's hand: what it opens, and what is wrong with it.", "The top hook is marked 'mine'. The key on it is for a Crofter, and very old."][town.book.add(&"keyboard_seen") % 3], 5.0)


func _physics_process(delta: float) -> void:
	if trial:
		_page().trial = trial.charge()
	_wait -= delta
	if _wait > 0.0 or _door == Transform3D.IDENTITY:
		return
	_wait = 0.2
	_refresh()


## Puts the week's cars on the floor, one at a time, or takes them away once nobody is near. She does not see one change.
func _refresh(at_once := false) -> void:
	if _door == Transform3D.IDENTITY:
		return
	var here := game.player.global_position
	var near := here.distance_to(_door.origin) < NEAR
	if near and _what[0] != "" and not at_once and trial == null and game.map.interior_at(here) == PLACE and town.is_open.call(PLACE) and _what.all(func(what: String) -> bool: return what != ""):
		return
	var now := on_offer()
	for slot in SPOTS.size():
		var gone: bool = is_sold(now[slot]) or trial != null and trial.offer.week == now[slot].week and trial.offer.slot == slot
		var what := "" if not near else "%d %d %s" % [now[slot].week, slot, gone]
		if what == _what[slot]:
			continue
		_what[slot] = what
		if is_instance_valid(_shown[slot]):
			_shown[slot].queue_free()
			_shown[slot] = null
		if near:
			_shown[slot] = _sign(slot) if gone else _display(now[slot], slot)
			add_child(_shown[slot])
			Interiors.light_up(_shown[slot])
			if not at_once:
				return


## A car to look at: drawn like any other, solid, and nothing more.
func _display(offer: Dictionary, slot: int) -> Node3D:
	var spec := CarSpec.named(offer.type)
	var stand := StaticBody3D.new()
	stand.collision_layer = 1
	stand.collision_mask = 0
	stand.transform = _spot_of(slot)
	stand.set_meta(&"offer", offer)
	var model := VehicleModel.new()
	model.name = "Model"
	model.build(spec.model, spec.wheel_positions)
	model.put(&"paint", offer.paint)
	if offer.health < 1.0:  # filled and painted over, but the light still finds it
		var side := -1.0 if slot % 2 else 1.0
		model.put(&"dent_a", Vector4(side * spec.body_size.x * 0.5, spec.body_size.y * 0.42, -spec.body_size.z * 0.30, 0.5))
		model.put(&"push_a", Vector4(-side * 0.09, 0.0, 0.03, 0.0))
	if spec is BikeSpec:
		model.rotation.z = deg_to_rad((spec as BikeSpec).stand_lean)  # on its stand
	for points in model.hulls:
		var shape := ConvexPolygonShape3D.new()
		shape.points = points
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.transform = model.transform
		stand.add_child(collider)
	stand.add_child(model)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mesh.name == &"Far":
			mesh.visibility_range_begin = FINE_TO
			mesh.visibility_range_end = SEEN_TO
		else:
			mesh.visibility_range_end = FINE_TO
	stand.add_child(_shade(spec))
	stand.add_child(_price_on(model, spec, offer))
	return stand


## The dark under a car, painted: no lamp in here casts a shadow for it.
func _shade(spec: CarSpec) -> MeshInstance3D:
	var under := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(spec.body_size.x * 1.25, spec.body_size.z * 1.12)
	var paint := StandardMaterial3D.new()
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	fade.gradient.colors = PackedColorArray([Color(0, 0, 0, 0.72), Color(0, 0, 0, 0.6), Color(0, 0, 0, 0)])
	fade.fill = GradientTexture2D.FILL_SQUARE
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1.0, 0.5)
	fade.width = 64
	fade.height = 64
	paint.albedo_texture = fade
	sheet.material = paint
	under.mesh = sheet
	under.position.y = 0.022
	under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.visibility_range_end = FINE_TO
	return under


## The price in white on the windscreen, wherever that is on this kind of car.
func _price_on(model: VehicleModel, spec: CarSpec, offer: Dictionary) -> Label3D:
	var from := Vector3(0.0, spec.steering.y + 0.24, -spec.body_size.z)
	var at := Vector3(0.0, from.y, spec.steering.z - 0.5)
	var normal := Vector3(0.0, 0.5, -1.0).normalized()
	var nearest := INF
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", false, false):
		if mesh.name == &"Far" or not mesh.mesh:
			continue
		var hit := mesh.mesh.generate_triangle_mesh().intersect_ray(from - mesh.position, Vector3.BACK)
		if not hit.is_empty() and hit.position.z + mesh.position.z < nearest:
			nearest = hit.position.z + mesh.position.z
			at = hit.position + mesh.position
			normal = hit.normal if (hit.normal as Vector3).z < 0.0 else -hit.normal
	if spec is BikeSpec:  # it has no windscreen
		at = Vector3(0.0, 0.17, -spec.body_size.z * 0.5 - 0.42)
		normal = Vector3(0.0, 0.8, -1.0).normalized()
	var card := Label3D.new()
	card.text = UiStyle.grouped(price(offer)) + ("\nnew" if offer.new else "\nused")
	card.font = UiStyle.strong()
	card.font_size = 120
	card.line_spacing = -26.0
	card.pixel_size = 0.0021
	card.modulate = Color(0.97, 0.96, 0.90)
	card.outline_size = 14
	card.outline_modulate = Color(0.05, 0.06, 0.06, 0.8)
	card.visibility_range_end = 45.0
	card.basis = Basis.looking_at(-normal, Vector3.UP)
	card.position = at + normal * 0.02
	if spec is BikeSpec:  # so it is in black on a board that leans before its front wheel
		var board := MeshInstance3D.new()
		var sheet := BoxMesh.new()
		sheet.size = Vector3(0.56, 0.42, 0.02)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(0.86, 0.82, 0.72)
		paint.roughness = 0.6
		sheet.material = paint
		board.mesh = sheet
		board.position.z = -0.012
		board.visibility_range_end = 45.0
		board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		card.add_child(board)
		card.pixel_size = 0.0016
		card.modulate = Color(0.13, 0.14, 0.15)
		card.outline_size = 0
	return card


## What stands in the place of a car that has gone.
func _sign(slot: int) -> Node3D:
	var stand := Node3D.new()
	stand.transform = _spot_of(slot)
	var batch := MeshBatch.new()
	batch.column(Transform3D.IDENTITY, 0.2, 0.17, 0.0, 0.03, 16, MeshBatch.tint(Color(0.13, 0.14, 0.15), 11), true)
	batch.column(Transform3D.IDENTITY, 0.015, 0.015, 0.03, 0.95, 8, MeshBatch.tint(Color(0.70, 0.54, 0.26), 11), false)
	batch.box(Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 1.08, 0)), Vector3(-0.26, -0.16, -0.01), Vector3(0.26, 0.16, 0.01), MeshBatch.tint(Color(0.86, 0.82, 0.72), 11))
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.6
	var mesh := ArrayMesh.new()
	batch.add_to(mesh, paint)
	var board := MeshInstance3D.new()
	board.mesh = mesh
	board.visibility_range_end = 45.0
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stand.add_child(board)
	var words := Label3D.new()
	words.text = "GONE\nto a good home"
	words.font = UiStyle.strong()
	words.font_size = 60
	words.pixel_size = 0.0011
	words.modulate = Color(0.13, 0.14, 0.15)
	words.outline_size = 0
	words.visibility_range_end = 25.0
	words.transform = Transform3D(Basis(Vector3.RIGHT, 0.2) * Basis(Vector3.UP, PI), Vector3(0, 1.08, -0.02))
	stand.add_child(words)
	return stand


# ---- for captures ----------------------------------------------------------------------------------------------------

func show_for_picture(what: String) -> void:
	if what == "next":
		screen.show_next()
	else:
		_mark("seen", stock()[int(what)])
		screen.show_offer(stock()[int(what)])
