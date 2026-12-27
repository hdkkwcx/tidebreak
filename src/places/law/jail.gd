class_name Jail
extends Node3D
## The two cells and the hall in front of them. For something serious Ines is locked in: she can pay, wait, pick the
## lock while the sergeant is not looking, or loosen the grating a little each time. Her things wait in the locker.

const GRATING := 3  # stays needed until it lifts
const SENTENCE := 10.0  # hours
const LEAST := 150
const GATE_WIDE := LawRooms.CELL_GAP
const WRITES := Vector2(5.0, 9.0)  # seconds he looks at his papers
const LOOKS := 2.6
const NOTICED := 0.9  # seconds in his sight

var town: Town
var game: Game
var rng := RandomNumberGenerator.new()

var loose := false  # out of the cell, but not out of the house

var _door := Transform3D.IDENTITY
var _gate := Node3D.new()
var _shape := CollisionShape3D.new()
var _open := 1.0
var _picked := false
var _clock := 4.0
var _looking := false
var _seen := 0.0
var _caught := false
var _stealing := false


func fit(rooms: Dictionary) -> void:
	if not rooms.has(&"police_station"):
		return
	rng.randomize()
	_door = rooms[&"police_station"].door
	var mine: Vector2 = LawRooms.CELLS[0]
	var at := func(cell: Vector2) -> Transform3D: return _door * Transform3D(Basis.IDENTITY, Vector3(cell.y - GATE_WIDE - 0.12, 0, LawRooms.BARS_Z + 0.05))
	_gate.transform = at.call(mine)
	add_child(_gate)
	_hang(_gate, _shape)
	var other := Node3D.new()
	other.transform = at.call(LawRooms.CELLS[1])
	add_child(other)
	_hang(other, CollisionShape3D.new())
	_swing(0.0 if is_held() else 1.0)
	town._spot(&"police_station", [0.0, 6.4, 0.0, 8.6], town._served.bind(&"police_station", "Talk to the sergeant"), town._talk.bind(&"tamm"), 1.2)
	town._spot(&"police_station", [8.6, 8.7, 9.6, 10.5], town._always.bind("Talk to the man in the cell"), _hear_prisoner)
	town._spot(&"police_station", [-11.0, 4.0, -12.0, 4.0], town._always.bind("Read the notices"), _read_notices, 1.6)
	town._spot(&"police_station", [-9.0, 13.75, -9.0, 14.7], _locker_words, _open_locker, 1.0)
	town._spot(&"police_station", [6.3, 10.35, 6.3, 9.5], _held_words.bind("Call the sergeant"), town._talk.bind(&"tamm"), 0.8)
	town._spot(&"police_station", [7.9, 10.35, 7.9, 9.5], _held_words.bind("Try the lock with a hairpin"), _pick, 0.75)
	town._spot(&"police_station", [6.95, 13.9, 6.0, 14.0], _held_words.bind("Lie down and wait for morning"), wait_it_out, 0.9)
	town._spot(&"police_station", [Curios.CELL.x, Curios.CELL.z, 7.9, 14.5], _grating_words, _work_at_grating, 0.8)


func _hang(on: Node3D, shape: CollisionShape3D) -> void:
	var iron := MeshBatch.new()
	var grey := MeshBatch.tint(Color(0.30, 0.33, 0.34), 11)
	for i in 8:
		iron.box(Transform3D.IDENTITY, Vector3(0.02 + i * (GATE_WIDE - 0.06) / 7.0, 0.03, -0.014), Vector3(0.046 + i * (GATE_WIDE - 0.06) / 7.0, 2.13, 0.014), grey)
	for y: float in [0.03, 1.05, 2.08]:
		iron.box(Transform3D.IDENTITY, Vector3(0.0, y, -0.025), Vector3(GATE_WIDE, y + 0.05, 0.025), grey)
	iron.box(Transform3D.IDENTITY, Vector3(GATE_WIDE - 0.2, 0.92, -0.05), Vector3(GATE_WIDE - 0.02, 1.2, 0.05), MeshBatch.tint(Color(0.55, 0.44, 0.24), 11))
	var mesh := ArrayMesh.new()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.metallic = 0.4
	paint.roughness = 0.45
	iron.add_to(mesh, paint)
	var bars := MeshInstance3D.new()
	bars.mesh = mesh
	bars.visibility_range_end = 45.0
	on.add_child(bars)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = Vector3(GATE_WIDE, 2.2, 0.08)
	shape.shape = box
	shape.position = Vector3(GATE_WIDE * 0.5, 1.1, 0)
	body.add_child(shape)
	on.add_child(body)


func _swing(open: float) -> void:
	_open = open
	_gate.transform.basis = _door.basis * Basis(Vector3.UP, deg_to_rad(100.0) * open)
	_shape.set_deferred(&"disabled", open > 0.2)


# ---- in and out ------------------------------------------------------------------------------------------------------

func is_held() -> bool:
	return town.book.count(&"held") > 0


## Whether an arrest here ends in this cell: only for something serious, and never in the middle of a job.
func takes(level: int) -> bool:
	return level >= 3 and game.map != null and game.map.interiors.has(&"police_station") and game.director.mission == null and game._nearest(Game.STATIONS) == &"police_station"


func take_in() -> void:
	var player := game.player
	if player.car:
		player.leave_car()
	game.heat.clear()
	game.dispatch.stand_down()
	var book := town.book
	book.add(&"held", 1 - book.count(&"held"))
	book.add(&"nights")
	loose = false
	_picked = false
	player.disarmed = true
	var at := _door * Vector3(7.1, 0.15, 11.8)
	game.prepare_ground.call(at)
	player.place(Transform3D(_door.basis, at))
	player.rig.yaw = player.rotation.y
	player.health.revive()
	player.wake()
	town.call_in.call(&"police_station")
	_swing(0.0)
	AudioDirector.play_at(&"cell_door", _gate.global_position + Vector3.UP)
	game.hud.say("Port Maren Constabulary. Bail is %d marks." % bail(), 5.0)


func bail() -> int:
	return maxi(roundi(Record.owed(town.book) * (0.75 if town.book.rank(&"tamm") >= TownBook.FRIEND else 1.0)), LEAST)


func release() -> void:
	var book := town.book
	book.add(&"held", -book.count(&"held"))
	game.player.disarmed = false
	loose = false
	_picked = false


func pay_bail() -> String:
	var sum := bail()
	if not game.profile.spend(sum):
		return "That is not %d. I can count, whatever they say upstairs." % sum
	Record.settle(town.book)
	AudioDirector.play_ui(&"ui_spend")
	release()
	AudioDirector.play_at(&"cell_door", _gate.global_position + Vector3.UP)
	return "Paid, stamped, forgotten. Your things are in the tray. Not the things that were not yours."


## A night on the bench strikes off half of what is written there.
func wait_it_out() -> void:
	await town.pass_time(SENTENCE, func() -> void:
		var book := town.book
		book.add(&"owed", -Record.owed(book) / 2)
		game.player.health.heal(game.player.health.maximum)
		release()
		town.call_in.call(&"police_station"))
	AudioDirector.play_at(&"cell_door", _gate.global_position + Vector3.UP)
	game.hud.say("Ten hours and a cup of tea. Half of it is struck off.", 5.0)
	town._save()


func look_away() -> String:
	town.book.feel(&"favour", 168.0)
	release()
	AudioDirector.play_at(&"cell_door", _gate.global_position + Vector3.UP)
	return "I am going to sharpen this pencil. It takes me a good while, and I do it facing the wall."


func _held_words(words: String) -> Array:
	return [&"interact", words] if is_held() and not _picked and not town.is_busy() and (words != "Call the sergeant" or town.is_open.call(&"police_station")) else []


func _pick() -> void:
	_caught = false
	var watch := func(how: String) -> void:
		if _looking and how != "":
			_caught = true
			town.work.stop()
	town.work.noisy.connect(watch)
	var done := await town.burglary.pick_lock("The cell, from the wrong side", 1, true, func() -> String: return "Tamm looks up" if _looking else "")
	town.work.noisy.disconnect(watch)
	if not is_held() or not done:
		if is_held() and _caught:
			Events.message.emit("Tamm: I can hear that, you know. I have good ears and a bad back.", 3.5)
		return
	AudioDirector.play_at(&"lock_opens", _gate.global_position + Vector3.UP, -8.0)
	_picked = true
	loose = true
	_seen = 0.0
	Events.message.emit("It is open. Wait until he writes, and keep low.", 4.0)


func _grating_words() -> Array:
	var book := town.book
	if town.is_busy() or not is_held() and book.count(&"grating") < GRATING:
		return []
	if book.count(&"grating") >= GRATING:
		return [&"interact", "Lift the grating and climb down"]
	return [&"", "Enough for one stay. It has moved"] if book.count(&"grated") == book.count(&"nights") else [&"interact", "Work at the grating"]


func _work_at_grating() -> void:
	var book := town.book
	if book.count(&"grating") >= GRATING:
		if is_held():
			_gone()
		await town.curios.come_up()
		return
	AudioDirector.play_at(&"scrape_metal", game.player.global_position, -12.0)
	if not await town.hold(4.0, &"Fixing_Kneeling"):
		return
	book.add(&"grated", book.count(&"nights") - book.count(&"grated"))
	Events.message.emit(["One bolt. Somebody has been at it before you, with a spoon.", "Two. There is air coming up, and it smells of the sea.", "It lifts."][book.add(&"grating") - 1], 4.5)


## Out, without having been let out. It is written down when they find the cell empty.
func _gone() -> void:
	Record.add(town.book, &"escape")
	town.book.add(&"escapes")
	release()


# ---- the sergeant's eyes ---------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _door == Transform3D.IDENTITY:
		return
	var held := is_held()
	game.player.disarmed = held
	var wanted := 0.0 if held and not _picked else 1.0
	if not is_equal_approx(_open, wanted):
		_swing(move_toward(_open, wanted, delta * 1.5))
	var here := game.player.global_position
	var inside := game.map.interior_at(here) == &"police_station"
	if held and not inside and not town.is_busy():
		if loose:
			_gone()
			game.hud.say("Out. They will notice at breakfast.", 5.0)
		elif here.distance_to(_door.origin) > 30.0:
			release()  # something else has taken her elsewhere
		return
	if not inside:
		return
	_clock -= delta
	if _clock <= 0.0:
		_looking = not _looking
		_clock = LOOKS if _looking else rng.randf_range(WRITES.x, WRITES.y)
	if not held and not _stealing:
		_seen = 0.0
		return
	var watched := _looking and _sees(here)
	var open_act := loose or _stealing or town.work.visible
	_seen = clampf(_seen + (delta * (0.45 if game.player.crouching and not town.work.visible else 1.0) if watched and open_act else -delta * 0.5), 0.0, 1.0)
	if _seen < NOTICED:
		return
	if town.work.visible and not loose:
		_caught = true
		town.work.stop()
	elif loose or _stealing:
		_raise()


## From the desk, past the bars, but not through a wall.
func _sees(at: Vector3) -> bool:
	var keeper: Pedestrian = town.keeper.call(&"police_station")
	if keeper == null or keeper.mood == Pedestrian.Mood.DOWN:
		return false
	var eyes := keeper.global_position + Vector3.UP * 1.62
	var head := at + Vector3.UP * Constable.showing(game.player) * 0.9
	if is_held() and not loose:
		return true  # the door of the cell is what he looks at
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, head, 1)).is_empty()


func _raise() -> void:
	var fled := loose
	_seen = 0.0
	Events.message.emit("Tamm: Oh no. No, no. Constable! CONSTABLE!", 3.5)
	if fled:
		town.book.add(&"escapes")
		release()
	_stealing = false
	game.heat.report(&"escape" if fled else &"theft", game.player.global_position, 10.0 if fled else 4.0)
	AudioDirector.play_ui(&"ui_heat_up")


# ---- the hall --------------------------------------------------------------------------------------------------------

func _locker_words() -> Array:
	if town.is_busy():
		return []
	var kept := town.book.evidence().size()
	return [&"interact", "Take back what they took"] if kept > 0 else [&"", "Umbrellas, hats, and one oar"]


func _open_locker() -> void:
	_stealing = true
	_seen = 0.0
	var done := await town.hold(3.0, &"Fixing_Kneeling")
	if not _stealing or not done:
		_stealing = false
		return
	_stealing = false
	var book := town.book
	for item: StringName in book.evidence().keys():
		book.put(item, book.evidence()[item])
	book.evidence().clear()
	AudioDirector.play_ui(&"cloth")
	Events.message.emit("Labelled, numbered, and yours again. In a manner of speaking.", 3.5)


func _hear_prisoner() -> void:
	const SAID := ["Man in the cell: I only borrowed the tram.", "Man in the cell: You know what is wrong with this place? The draught. Comes right up out of the floor on your side.", "Man in the cell: He looks up, he looks down. Like a gull. You could set a watch by him, if you had steady hands.",
		"Man in the cell: Four and a half years of Tuesdays in here, and never once a biscuit."]
	Events.message.emit(SAID[town.book.add(&"prisoner") % SAID.size()], 5.0)


func _read_notices() -> void:
	var out: Array[String] = ["WARNING. Persons calling themselves 'harbour inspectors' are not ours. Ours have hats.", "FOUND: heron-headed umbrella. Ask at the desk.", "The Terraces choir seeks a tenor. Any record considered."]
	var owed := Record.owed(town.book)
	if owed > 0:
		out.append("WANTED for questions: a woman, about thirty, boiler suit or not, good with engines. The drawing could be anyone. It has your ears.")
	if town.book.count(&"burglaries") > 0:
		out.append("BURGLARIES: shopkeepers are advised to buy a better lock than the one they were sold after the last burglary.")
	if town.book.count(&"escapes") > 0:
		out.append("MISSING from cell one: one person. Answers to nothing.")
	Events.message.emit("Notice: " + out[town.book.add(&"notices") % out.size()], 6.0)
