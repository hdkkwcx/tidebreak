class_name CabOffice
extends TownPart
## Kestrel Cabs: Rafe Tolliver at the radio, the board of fares, the drivers' corner, and shifts behind the wheel. See CabShift.

const PLACE := &"cab_office"
const PARKED := Vector3(-6.6, 0.0, 4.7)  # the cab with the spring, whose bonnet is always up for somebody
const SEEN_FROM := 45.0
const TUNING := 45  # marks, once a day
const TEA := 12.0
const KNOWS := 6.0  # hours the wall map stays in her head
const LOCKER := [&"token", &"postcard", &"glass_float"]

var _cab: VehicleModel
var _wait := 0.0


func fit(rooms: Dictionary) -> void:
	if not rooms.has(PLACE):
		return
	town._spot(PLACE, [6.4, 6.0, 6.4, 8.0], town._served.bind(PLACE, "Talk to Rafe"), town._talk.bind(&"rafe"), 1.2)
	town._spot(PLACE, [10.0, 6.3, 11.2, 6.3], town._always.bind("Read the board of fares"), _read_board)
	town._spot(PLACE, [0.0, 12.7, 0.0, 14.0], town._always.bind("Learn the wall map"), _learn_map, 1.1)
	town._spot(PLACE, [6.0, 4.0, 7.4, 2.6], town._always.bind("Sit down with the drivers"), _sit_down, 0.8)
	town._spot(PLACE, [9.9, 4.2, 10.8, 4.2], _tea_words, _drink_tea, 0.7)
	town._spot(PLACE, [6.9, 12.7, 6.9, 13.7], town._always.bind("Open your locker"), _open_locker)
	town._spot(PLACE, [-6.6, 1.55, -6.6, 2.6], _tune_words, _tune, 1.0)
	var spec := CarSpec.named(&"taxi")
	_cab = VehicleModel.new()
	_cab.build(spec.model, spec.wheel_positions)
	add_child(_cab)
	_cab.global_transform = (rooms[PLACE].door as Transform3D) * Transform3D(Basis.IDENTITY, PARKED)
	_cab.put(&"paint", spec.paints[0])
	_cab.visible = false


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _cab == null:
		return
	_wait = 0.5
	var camera := get_viewport().get_camera_3d()
	_cab.visible = (camera.global_position if camera else game.player.global_position).distance_to(_cab.global_position) < SEEN_FROM


# ---- Rafe ------------------------------------------------------------------------------------------------------------

func rows(who: StringName) -> Array:
	if who != &"rafe":
		return []
	var book := town.book
	var grade := Careers.grade(book, &"cab")
	var idle := game.director.mission == null and town.drive == null
	var out: Array = []
	var right := "About eight minutes" if idle else "You have a job in hand"
	out.append(Town._row("Drive a shift", "%s. Four fares, today in the %s." % [Careers.title(book, &"cab"), CarSpec.named(CabShift.CARS[grade]).display_name], right, _start.bind(CabShift.CARS[grade], false), idle))
	if grade > 0:
		out.append(Town._row("Drive a shift in the old Parlour", "Softer than anything newer. It forgives a corner.", right, _start.bind(&"taxi", false), idle))
	if grade == Careers.FROM.size() - 1:
		var open := CabShift.has_bridge(game)
		out.append(Town._row("Take the fare to Skelmar", "Over the bridge, one ride over there, and somebody back." if open else "Rafe would give it to you. The bridge is shut.", "About ten minutes" if idle and open else right if open else "Not yet", _start.bind(CabShift.CARS[grade], true), idle and open))
	return out


func _start(type: StringName, over: bool) -> String:
	begin.call_deferred(type, over)
	return ""


func begin(type: StringName, over := false) -> CabShift:
	if town.drive or game.director.mission:
		return null
	var drive := CabShift.new()
	drive.kind = &"cab"
	drive.type = type
	drive.over_the_bridge = over
	drive.ended.connect(_on_over)
	town.begin_drive(drive)
	drive.begin()
	return drive


func _on_over(drive: DriveShift, finished: bool) -> void:
	if finished:
		town.warm(&"rafe", 2 if (drive as CabShift).clean else 1)
		for fare in (drive as CabShift).fares:
			if fare.odd != &"":
				town.book.add(&"odd_fares")


## For pictures: a shift that has got as far as this part of a fare.
func show_part(which: StringName) -> void:
	if town.drive:
		game.director.abandon()
		await town.talk_over()
	var drive := begin(&"taxi")
	var steps := drive.mission.steps
	for i in steps.size():
		if steps[i].part == which:
			game.prepare_ground.call(steps[i].at)
			var kerb: Transform3D = drive.fares[maxi(steps[i].fare, 0)].from
			game.prepare_ground.call(kerb.origin)
			drive.car.global_transform = kerb.translated(Vector3.UP * 0.4) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 16.0 if which == &"pick" else 0.0))
			drive.car.reset_physics_interpolation()
			game.player.enter_car(drive.car)
			game.player.rig.yaw = drive.car.rotation.y
			drive.skip_to(i)
			return


# ---- the room --------------------------------------------------------------------------------------------------------

func _read_board() -> void:
	var book := town.book
	var done := Careers.done(book, &"cab")
	var next := Careers.to_next(book, &"cab")
	const FINE := ["'Dogs ride free. Owners of dogs do not.'", "'The lighthouse costs double after eleven, because of the bends and because of Agda.'", "'Singing: by arrangement.'"]
	var words := "Under 'Drivers', in chalk: Varga, %s. %d done%s." % [Careers.title(book, &"cab").to_lower(), done, ", %d to go" % next if next > 0 else ""] if done > 0 else "There is a gap under 'Drivers', where somebody has wiped a name away."
	Events.message.emit("%s %s" % [words, FINE[book.add(&"cab_board") % FINE.size()]], 6.0)


## Whoever has the streets in her head has a little more time for each fare that day.
func _learn_map() -> void:
	if town.book.feels(&"streets"):
		Events.message.emit("The Exchange in six, Northshore in eleven, the lighthouse when it lets you. You have it by heart.", 4.0)
		return
	if not await town.hold(3.0, &"Idle_FoldArms"):
		return
	town.book.feel(&"streets", KNOWS)
	Events.message.emit("One-way at the market, tram lines by the court, and never Keel Street at six. Your passengers will wait a little more gladly today.", 5.0)


func _sit_down() -> void:
	var stories: Array[String] = [
		"'So I say, that is not a dog, madam. And she says, drive on.'", "'Cab four? Cab four is under the water at pier six. Cab four was never on time.'",
		"'Ansel Quayle tipped me with a dove once. I still have the dove.'", "'You are the mechanic. Then tell him it is the clutch. Tell him. It is always the clutch.'",
		"'Rafe drove until '16. One night he handed in his key and sat down by the radio. We do not ask. You may, you are new.'"]
	town._sit(PLACE, Vector3(6.35, 0.0, 2.6), 270.0)
	Events.message.emit(stories[town.book.add(&"cab_stories") % stories.size()], 5.0)


func _tea_words() -> Array:
	return town._always("Pour yourself tea") if not town.book.done_today(&"cab_tea") else []


func _drink_tea() -> void:
	if not await town.hold(2.4, &"Interact") or not town.book.once_today(&"cab_tea"):
		return
	AudioDirector.play_ui(&"pour")
	game.player.health.heal(TEA)
	Events.message.emit("It has been on since yesterday. It holds the spoon, and you, upright.", 4.0)


func _open_locker() -> void:
	AudioDirector.play_ui(&"door_locked")
	var time := town.book.add(&"cab_locker")
	if time <= LOCKER.size() and town.book.once_today(&"cab_locker_find"):
		var found: StringName = LOCKER[time - 1]
		town.book.put(found)
		game.hud.note("In your bag", Goods.title(found))
		Events.message.emit("The locker still belongs to whoever had it before you. Whoever that was liked this enough to leave it.", 5.0)
	else:
		Events.message.emit(["A comb, a map of somewhere else, and a smell of peppermint.", "Your own spare gloves. You do not remember bringing them.", "Somebody has written 'good luck' on the inside of the door, and somebody else 'with the clutch'."][time % 3], 4.0)


func _tune_words() -> Array:
	if town.book.done_today(&"cab_tuned"):
		return []
	return town._always("Look under the bonnet for %d marks" % TUNING)


func _tune() -> void:
	AudioDirector.play_at(&"scrape_metal", _cab.global_position + Vector3.UP, -8.0)
	if not await town.hold(5.0, &"Fixing_Kneeling") or not town.book.once_today(&"cab_tuned"):
		return
	game.profile.earn(TUNING)
	AudioDirector.play_ui(&"ui_money")
	town.warm(&"rafe", 1)
	Events.message.emit(["Rafe: It idles! It has not idled since the spring. It has muttered.", "Rafe: What was it? No, do not say. If I know what it was, I shall hear it.", "Rafe: There was a spoon in there? Then that is where the spoon was."][town.book.add(&"cab_tunings") % 3], 4.5)
