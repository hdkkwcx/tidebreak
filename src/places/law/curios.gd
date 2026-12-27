class_name Curios
extends Node3D
## What Penrose does not mention: a tall clock that opens a cabinet, and behind it the room where cargo waited that was
## on no list. Nobody looks for her there, and below its hatch a drain runs to the cells of the constabulary.

const WANTED := 4.0 + 20.0 / 60.0  # LOW WATER, TWENTY PAST FOUR
const HIDDEN := 3.2  # how much sooner a search ends for someone behind the cabinet
const TURN := deg_to_rad(96.0)
const HATCH := Vector3(4.0, 0.0, 12.3)
const CELL := Vector3(7.9, 0.0, 13.5)  # above the grating, in the constabulary

var town: Town
var game: Game

var _door := Transform3D.IDENTITY
var _hinge := Node3D.new()
var _shape := CollisionShape3D.new()
var _open := 0.0
var _wanted := 0.0


func fit(rooms: Dictionary) -> void:
	if not rooms.has(&"penrose"):
		return
	_door = rooms[&"penrose"].door
	_build()
	var spot := func(at: Array, words: Callable, use: Callable, reach := 0.9) -> Fixtures.Fixture: return town._spot(&"penrose", at, words, use, reach)
	spot.call([1.75, 9.0, 1.75, 9.8], _clock_words, _set_clock, 0.8)
	spot.call([5.75, 9.1, 5.75, 10.0], town._always.bind("Read the brass plate"), func() -> void:
		Events.message.emit("'Low Water, Twenty Past Four.' Oil on board, about 1931. The ship has no name. The clock on the harbour office is painted with great care.", 6.0))
	for seen: Array in [[-4.6, "This one stopped at a quarter to ten. The night the old quay burned."], [-3.3, "Ten past one. 'My father went out for tobacco,' says the card."], [-2.0, "Half past six. Morning or evening, nobody wrote down."]]:
		spot.call([seen[0], 9.15, seen[0], 10.0], town._always.bind("Look at the clock on the wall"), func() -> void: Events.message.emit(seen[1], 4.0), 0.6)
	var hidden: Array[Fixtures.Fixture] = [
		spot.call([3.7, 11.75, 3.7, 10.1], func() -> Array: return [] if town.is_busy() else [&"interact", "Pull the cabinet shut" if _wanted > 0.5 else "Push the cabinet open"], _swing_it, 1.0),
		spot.call([-5.4, 12.6, -5.9, 13.7], _bunk_words, _lie_low),
	]
	for one in hidden:
		one.hunted = true
	spot.call([-2.2, 12.85, -2.2, 13.8], town._always.bind("Turn the wireless on"), _listen, 0.8)
	spot.call([-0.7, 12.85, -0.7, 13.8], town._always.bind("Read the chart"), _read_chart, 0.7)
	spot.call([1.4, 12.7, 1.4, 13.7], func() -> Array: return [] if town.is_busy() or town.book.count(&"crate") > 0 else [&"interact", "Open the crate"], _open_crate, 0.8)
	spot.call([HATCH.x, HATCH.z, HATCH.x, 13.3], func() -> Array:
		if town.is_busy():
			return []
		return [&"interact", "Climb down into the drain"] if town.book.count(&"grating") >= Jail.GRATING else [&"", "The hatch is bolted from below"], _climb_down, 0.8)


## The tall cabinet over the gap, hung at its left side as one looks at it.
func _build() -> void:
	var gap := LawRooms.GAP
	var wide := gap.y - gap.x + 0.12
	_hinge.transform = _door * Transform3D(Basis.IDENTITY, Vector3(gap.y + 0.06, 0, LawRooms.SCREEN_Z + 0.14))
	add_child(_hinge)
	var wood := MeshBatch.new()
	var dark := Color(0.25, 0.16, 0.10)
	var bar := func(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, colour: Color) -> void:
		wood.box(Transform3D.IDENTITY, Vector3(-x1, y0, z0), Vector3(-x0, y1, z1), MeshBatch.tint(colour, 11))
	bar.call(0.0, wide, 0.0, 2.3, -0.02, 0.0, dark.darkened(0.3))
	bar.call(0.0, 0.05, 0.0, 2.3, -0.5, -0.02, dark)
	bar.call(wide - 0.05, wide, 0.0, 2.3, -0.5, -0.02, dark)
	bar.call(0.0, wide, 2.24, 2.32, -0.54, 0.0, dark.lightened(0.06))
	bar.call(0.05, wide - 0.05, 0.0, 0.8, -0.48, -0.02, dark.lightened(0.03))
	for i in 2:
		bar.call(0.12 + i * (wide * 0.5 - 0.06), wide * 0.5 - 0.06 + i * (wide * 0.5 - 0.06), 0.1, 0.7, -0.50, -0.48, dark.lightened(0.08))
	for y: float in [0.8, 1.27, 1.74]:
		bar.call(0.05, wide - 0.05, y, y + 0.03, -0.46, -0.02, dark.lightened(0.05))
		for k in 5:
			var colour: Color = [Color(0.86, 0.82, 0.72), Color(0.16, 0.33, 0.34), Color(0.55, 0.26, 0.16), Color(0.20, 0.30, 0.46), Color(0.70, 0.54, 0.26)][(k + int(y * 3.0)) % 5]
			var at := Transform3D(Basis.IDENTITY, Vector3(-0.2 - k * (wide - 0.4) / 4.0, y + 0.03, -0.25))
			wood.column(at, 0.05 + 0.02 * (k % 2), 0.09, 0.0, 0.16 + 0.06 * ((k + int(y * 3.0)) % 3), 12, MeshBatch.tint(colour, 11), true)
	var mesh := ArrayMesh.new()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.6
	wood.add_to(mesh, paint)
	var cabinet := MeshInstance3D.new()
	cabinet.mesh = mesh
	cabinet.visibility_range_end = 40.0
	_hinge.add_child(cabinet)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = Vector3(wide, 2.3, 0.5)
	_shape.shape = box
	_shape.position = Vector3(-wide * 0.5, 1.15, -0.25)
	body.add_child(_shape)
	_hinge.add_child(body)


func _physics_process(delta: float) -> void:
	if is_equal_approx(_open, _wanted):
		return
	_open = move_toward(_open, _wanted, delta * 0.55)
	_hinge.transform.basis = _door.basis * Basis(Vector3.UP, TURN * smoothstep(0.0, 1.0, _open))
	_shape.disabled = _open > 0.02


func is_ajar() -> bool:
	return _wanted > 0.5 or _open > 0.02


func _swing_it() -> void:
	_wanted = 0.0 if _wanted > 0.5 else 1.0
	AudioDirector.play_at(&"cabinet_slide", _hinge.global_position + Vector3.UP)


## Behind the cabinet, and the cabinet shut.
func is_hidden(at: Vector3) -> bool:
	return not is_ajar() and _is_behind(at)


func _is_behind(at: Vector3) -> bool:
	return game.map != null and game.map.interior_at(at) == &"penrose" and (_door.affine_inverse() * at).z > LawRooms.SCREEN_Z + 0.1


# ---- the clock -------------------------------------------------------------------------------------------------------

func _clock_words() -> Array:
	if town.is_busy():
		return []
	if town.book.count(&"cabinet") > 0:
		return [&"interact", "Set it to twenty past four" if _wanted < 0.5 else "Set it back to twelve"]
	return [&"interact", "Set the clock that never ran"]


func _set_clock() -> void:
	if town.book.count(&"cabinet") > 0:
		_swing_it()
		return
	town.work.warning = func() -> String: return ""
	if not await town.at_work(func() -> void: town.work.set_clock("Tall clock, maker unknown", 0.0, WANTED), &"Interact"):
		return
	find()
	_swing_it()
	game.hud.announce.call_deferred("Behind the cabinet", "A room on no plan", "The searches end sooner in here")
	if town.is_open.call(&"penrose"):
		town.warm(&"penrose", 3)
		Events.message.emit("Penrose: Ah. You read brass. Then we need not pretend, you and I.", 5.0)


## From now on she knows the way in.
func find() -> void:
	if town.book.count(&"cabinet") == 0:
		town.book.add(&"cabinet")
		town.book.add(&"secrets")
		AudioDirector.play_ui(&"ui_notify")


# ---- the room --------------------------------------------------------------------------------------------------------

func _bunk_words() -> Array:
	if town.is_busy():
		return []
	if game.heat.level == 0:
		return [&"interact", "Lie down for an hour"]
	if is_ajar():
		return [&"", "Not with the cabinet open"]
	return [&"interact", "Lie low for an hour"] if game.heat.unseen_for > 5.0 else [&"", "They are too close. Wait a moment"]


func _lie_low() -> void:
	await town.pass_time(1.0, func() -> void:
		if game.heat.level > 0:
			game.heat.clear()
			game.dispatch.stand_down()
		game.player.health.heal(25.0))
	Events.message.emit("Boots overhead, then none. Somebody has left a blanket and half a tin of peaches.", 4.0)


func _listen() -> void:
	const HEARD := ["A list of numbers, read by somebody who would rather be in bed. The third one is a berth at the south quay.", "'...no, sir. The lighthouse, sir. She writes everything down, sir.' Then a click.",
		"Dance music, from a long way off. For a moment the room is a different size.", "The constables' own channel. They are discussing a sandwich."]
	AudioDirector.play_ui(&"ui_notify")
	Events.message.emit("Wireless: " + HEARD[town.book.add(&"wireless") % HEARD.size()], 6.0)


func _read_chart() -> void:
	town.book.add(&"drains")
	Events.message.emit("The storm drains, 1931. One line in red: from under this floor to the constabulary. Beside the left-hand cell someone wrote: 'grating loose, three nights' work'.", 8.0)


func _open_crate() -> void:
	if not await town.hold(1.6, &"Fixing_Kneeling"):
		return
	town.book.add(&"crate")
	town.book.put(&"sextant")
	town.book.put(&"pick", 2)
	game.profile.earn(180)
	AudioDirector.play_ui(&"ui_money")
	Events.message.emit("Straw, a sextant, two bent wires and 180 marks in notes with the old bridge on them. They still count.", 5.0)


func _climb_down() -> void:
	await town.go_below(&"police_station", CELL)
	Events.message.emit("A hundred metres on hands and knees. Then the grating, and the smell of floor polish.", 5.0)


## Up out of the drain, from the constabulary.
func come_up() -> void:
	find()
	await town.go_below(&"penrose", HATCH)
	Events.message.emit("Dust, oak, and four clocks that disagree. You have come up behind Penrose's wall.", 5.0)
