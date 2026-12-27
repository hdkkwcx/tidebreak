class_name Burglary
extends Node3D
## Going in after hours: the lock on the door, the till, and at Vesper's the alarm, the guard, the glass cases and the safe.
## TownBook keeps what is gone until it has been replaced. Being seen at it costs friends; not being seen costs only the shop.

const LOCKS := {&"noodles": 0, &"barber": 0, &"arcade": 1, &"bar": 1, &"laundry": 0, &"dovecote": 1, &"penrose": 2, &"vesper": 3, &"car_dealer": 2, &"books": 0, &"vinyl": 1, &"cinema": 1}  # grades of PinLock
## The till: [x, z, looking at x, z] in the room, and what is in it.
const TILLS := {&"noodles": [2.0, 5.75, 2.0, 7.9, 70], &"barber": [0.0, 5.6, 0.0, 7.4, 60], &"arcade": [5.5, 10.75, 5.5, 12.9, 110], &"bar": [5.05, 6.2, 3.2, 8.4, 120], &"penrose": [-3.6, 6.2, -3.6, 7.2, 160],
	&"laundry": [2.6, 5.95, 2.6, 7.8, 60], &"dovecote": [0.0, 5.45, 0.0, 7.5, 90], &"car_dealer": [7.4, 11.9, 7.4, 13.4, 140], &"books": [3.4, 5.15, 3.4, 7.0, 70], &"vinyl": [2.8, 5.55, 2.8, 7.4, 90], &"cinema": [-5.75, 3.2, -7.6, 3.2, 130]}
const CASE_LOOT := [[&"hot_ring", &"hot_chain"], [&"hot_watch", &"hot_brooch"], [&"hot_ring", &"hot_watch"], [&"hot_chain", &"hot_brooch"]]
const SAFE_CASH := 240
const REFILL := 72.0  # hours until things are replaced
const SAFE_REFILL := 120.0
const SHUT_FOR := 22.0
const CROSS_FOR := 72.0
const FUSE := 40.0  # seconds from the door to the bell
const RINGS := 45.0
const AWAY := 38.0
const GLOOM := 0.4
const ROUNDS := [Vector2(2.9, 8.75), Vector2(-3.2, 8.75), Vector2(-2.9, 2.2), Vector2(2.9, 2.2)]

## One visit, from the picked lock until she is well away.
class Visit:
	var place: StringName
	var taken := 0
	var seen := false
	var inside := false
	var fuse := -1.0
	var silent := false
	var rang := false

var town: Town
var game: Game
var visit: Visit
var guard: Sentry
var rng := RandomNumberGenerator.new()

var _box: AlarmBox
var _bell: AudioStreamPlayer3D
var _ringing := 0.0
var _cases: Array[Node3D] = []
var _glass: Array[MeshInstance3D] = []
var _lying: Array[Node3D] = []
var _wait := 0.0


func _ready() -> void:
	rng.randomize()
	game.heat.level_changed.connect(func(level: int) -> void:
		if level > 0 and visit:
			visit.seen = true)


# ---- what there is to use --------------------------------------------------------------------------------------------

func fit(rooms: Dictionary) -> void:
	for place: StringName in LOCKS:
		if rooms.has(place) and TILLS.has(place):
			town._spot(place, TILLS[place].slice(0, 4), _till_words.bind(place), _empty_till.bind(place), 1.1)
	if not rooms.has(&"vesper"):
		return
	var door: Transform3D = rooms[&"vesper"].door
	for i in LawRooms.CASES.size():
		var at: Vector3 = LawRooms.CASES[i]
		var side := -signf(at.x)
		town._spot(&"vesper", [at.x + side * 1.3, at.z, at.x, at.z], _case_words.bind(i), _open_case.bind(i), 0.95)
		_show_case(door * Transform3D(Basis.IDENTITY, at), i)
	town._spot(&"vesper", [LawRooms.SAFE.x, 9.35, LawRooms.SAFE.x, 10.4], _safe_words, _open_safe, 0.8)
	town._spot(&"vesper", [LawRooms.ALARM.x + 0.65, LawRooms.ALARM.z, LawRooms.ALARM.x, LawRooms.ALARM.z], _alarm_words, _cut_wire, 0.9)


## Out of hours, with nobody left behind the counter.
func is_dark(place: StringName) -> bool:
	return town.is_shut.call(place) and not town.is_open.call(place)


## What the locked door says from outside. Fixtures asks for it through Town.
func door_words(place: StringName) -> Array:
	if not town.doors.is_locked(place):
		return []
	var why := "Closed after a break-in" if town.is_closed(place) else "%s opens at %s" % [Places.title(place), Doors.clock(Shopkeepers.HOURS[place].x)]
	if _is_hers(place):
		return [] if town.is_busy() else [&"interact", "%s. You have a key" % why]
	if town.is_busy() or not LOCKS.has(place) or town.book.has(&"pick") == 0:
		return [&"", why]
	return [&"interact", "%s. Pick the lock" % why]


func pick_door(place: StringName) -> void:
	var at := game.player.global_position
	if _is_hers(place):  # no crime, and a visit all the same, which locks up behind her
		AudioDirector.play_at(&"lock_opens", at + Vector3.UP)
		town.doors.forced[place] = true
		_begin(place)
		return
	if not await pick_lock("%s, the street door" % Places.title(place), LOCKS[place]):
		return
	AudioDirector.play_at(&"lock_opens", at + Vector3.UP)
	town.doors.forced[place] = true
	Events.crime_committed.emit(&"burglary", at, 1.0)
	_begin(place)


## Works at a lock with the wires in her bag. In a cell she has only a hairpin, which does not count.
func pick_lock(title: String, grade: int, hairpin := false, warning := Callable()) -> bool:
	var work := town.work
	var book := town.book
	var pins := PinLock.make(grade, rng)
	if Books.knows(book, &"locks"):
		pins.room *= Books.LOCK_ROOM
	work.picks = func() -> int: return 1 if hairpin else book.has(&"pick")
	work.warning = warning if warning.is_valid() else func() -> String: return ""
	var snapped := func(how: String) -> void:
		if how == "snap":
			if not hairpin:
				book.take(&"pick")
			Events.noise_made.emit(game.player.global_position, 9.0, game.player)
	work.noisy.connect(snapped)
	var done: bool = await town.at_work(func() -> void: work.pick(title, pins), &"Fixing_Kneeling")
	work.noisy.disconnect(snapped)
	if done:
		book.add(&"locks")
	return done


# ---- the visit -------------------------------------------------------------------------------------------------------

func _begin(place: StringName) -> void:
	visit = Visit.new()
	visit.place = place


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.3
		_look_after_cases()
		_look_after_visit()
	if _ringing > 0.0:
		_ringing -= delta
		if _ringing <= 0.0 and is_instance_valid(_bell):
			AudioDirector.stop_on(_bell, 0.3)
	if visit == null or visit.fuse < 0.0:
		return
	visit.fuse -= delta
	if visit.fuse < 0.0:
		ring()
	else:
		game.hud.shift = {"title": "The alarm is running", "left": visit.fuse, "right": "", "under": "Grey box, right-hand wall, behind the counter"}


func _look_after_visit() -> void:
	var here := game.player.global_position
	if visit == null:
		var room := game.map.interior_at(here) if game.map else &""
		if TILLS.has(room) or room == &"vesper":
			if is_dark(room) and not game.player.health.dead:
				_begin(room)  # she stayed behind when they closed
		return
	var door: Transform3D = game.map.interiors[visit.place].door
	if not visit.inside and game.map.interior_at(here) == visit.place:
		visit.inside = true
		if visit.place == &"vesper" and not visit.rang:
			visit.fuse = FUSE
			_box = AlarmBox.make(rng)
			_post_guard(door)
	if door.origin.distance_to(here) > AWAY:
		leave_visit()


## The night man, on his way round between the counter and the cases.
func _post_guard(door: Transform3D) -> void:
	guard = Sentry.new()
	for spot: Vector2 in ROUNDS:
		guard.rounds.append(door * Vector3(spot.x, 0.0, spot.y))
	guard.watched = func(at: Vector3) -> bool: return game.map.interior_at(at) == &"vesper"
	guard.gloom = GLOOM
	guard.suspect = game.player
	guard.weapon = Weapon.make(&"wrench")
	guard.rng.seed = rng.randi()
	var look := RandomNumberGenerator.new()
	look.seed = 131
	guard.model = CharacterModel.create(CharacterModel.random_look(look, &"dockworker"))
	guard.position = guard.rounds[0] + Vector3.UP * 0.1
	guard._stop = 1
	guard.alarmed.connect(func() -> void:
		Events.message.emit("Night man: Hey! You there!", 3.0)
		ring())
	game.add_child(guard)
	guard.look_at(Vector3(guard.rounds[1].x, guard.global_position.y, guard.rounds[1].z), Vector3.UP)


## The bell on the wall. The constables need no witness for that.
func ring() -> void:
	if visit == null or visit.rang:
		return
	visit.fuse = -1.0
	visit.rang = true
	game.hud.shift = {}
	if visit.silent:  # the wire is cut; the night man has to run for a telephone
		game.heat.report(&"burglary", game.player.global_position, 2.0)
		return
	var bell := Node3D.new()
	add_child(bell)
	bell.global_position = (game.map.interiors[visit.place].door as Transform3D) * Vector3(1.6, 3.4, 0.4)
	_bell = AudioDirector.play_on(&"alarm_bell", bell)
	_ringing = RINGS
	get_tree().create_timer(RINGS + 2.0, false).timeout.connect(bell.queue_free)
	game.heat.report(&"burglary", bell.global_position, 4.0)
	AudioDirector.play_ui(&"ui_heat_up")


## She is well away, or in custody. What she did there is found in the morning.
func leave_visit() -> void:
	var done := visit
	visit = null
	if done == null:
		return
	if done.fuse >= 0.0:
		game.hud.shift = {}
	town.doors.forced.erase(done.place)
	if is_instance_valid(guard):
		guard.queue_free()
		guard = null
	if done.taken == 0:
		return
	var book := town.book
	book.add(&"burglaries")
	book.feel(StringName("shut_" + done.place), SHUT_FOR)
	if not done.seen:
		game.hud.note("Nobody saw you", "%s stays shut until they have a new lock" % Places.title(done.place))
		return
	var who := town.host_of(done.place)
	if who != &"":
		book.grow(who, -8)
		book.feel(StringName("cross_" + who), CROSS_FOR)
		game.hud.note(Townsfolk.ALL[who].name, "They know it was you")


func _take(items: Array) -> void:
	for item: StringName in items:
		town.book.put(item)
	if visit == null:
		_begin(game.map.interior_at(game.player.global_position))
		visit.inside = true
	visit.taken += items.size()


# ---- the till --------------------------------------------------------------------------------------------------------

func _till_words(place: StringName) -> Array:
	if town.is_busy() or not is_dark(place):
		return []
	if _is_hers(place):
		return (town.part(Businesses) as Businesses).till_words(place)
	return [&"", "The till is empty"] if town.book.feels(StringName("till_" + place)) else [&"interact", "Empty the till"]


func _is_hers(place: StringName) -> bool:
	return (town.part(Businesses) as Businesses).is_hers(place)


func _empty_till(place: StringName) -> void:
	if _is_hers(place):
		(town.part(Businesses) as Businesses).empty_till(place)
		return
	var sum: int = TILLS[place][4] + rng.randi_range(-15, 25)
	town.book.feel(StringName("till_" + place), REFILL)
	game.player.act(&"Interact", 0.9)
	AudioDirector.play_ui(&"coin")
	game.profile.earn(sum)
	_take([])
	visit.taken += 1
	Events.crime_committed.emit(&"theft", game.player.global_position, 1.0)
	Events.message.emit("%d marks, and a list of who still owes some." % sum, 3.0)


# ---- the cases -------------------------------------------------------------------------------------------------------

func _case(i: int) -> StringName:
	return StringName("case_%d" % i)


func _case_words(i: int) -> Array:
	if town.is_busy() or not is_dark(&"vesper") or town.book.feels(_case(i)):
		return []
	return [&"interact", "Cut the glass" if game.player.crouching else "Break the glass"]


## Crouching she cuts it, which takes a while. Standing she breaks it, which everybody hears.
func _open_case(i: int) -> void:
	var at := game.player.global_position
	var quietly := game.player.crouching
	if quietly:
		AudioDirector.play_at(&"glass_cut", at + Vector3.UP, -4.0)
		if not await town.hold(2.6, &"Fixing_Kneeling"):
			return
	else:
		game.player.act(&"Interact", 0.7)
		AudioDirector.play_at(&"glass_break_real", at + Vector3.UP)
		Events.noise_made.emit(at, 20.0, game.player)
		Events.crime_committed.emit(&"burglary", at, 1.5)
	town.book.feel(_case(i), REFILL)
	_take(CASE_LOOT[i])
	_look_after_cases()
	AudioDirector.play_ui(&"ui_money")
	Events.message.emit("%s and %s. Penrose might not ask." % [Goods.title(CASE_LOOT[i][0]), Goods.title(CASE_LOOT[i][1]).to_lower()], 3.5)


## The glass and what lies under it, which can go. The table below is part of the room.
func _show_case(at: Transform3D, i: int) -> void:
	var one := Node3D.new()
	one.transform = at
	add_child(one)
	_cases.append(one)
	var clear := StandardMaterial3D.new()
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color = Color(0.62, 0.78, 0.76, 0.16)
	clear.roughness = 0.05
	var sheet := BoxMesh.new()
	sheet.size = Vector3(1.58, 0.33, 0.78)
	sheet.material = clear
	var glass := MeshInstance3D.new()
	glass.mesh = sheet
	glass.position.y = 0.945
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.visibility_range_end = 45.0
	one.add_child(glass)
	_glass.append(glass)
	var batch := MeshBatch.new()
	var gold := MeshBatch.tint(Color(0.92, 0.74, 0.36), 11)
	var silver := MeshBatch.tint(Color(0.86, 0.88, 0.90), 11)
	var stones := [Color(0.10, 0.62, 0.48), Color(0.72, 0.10, 0.16), Color(0.20, 0.38, 0.80), Color(0.94, 0.92, 0.86)]
	for k in 12:
		var spot := Transform3D(Basis(Vector3.UP, k * 1.3), Vector3(-0.62 + (k % 6) * 0.25, 0.78, -0.18 + 0.34 * (k / 6)))
		var metal: Color = gold if (k + i) % 3 else silver
		var stone := MeshBatch.tint(stones[(k + i) % 4], 11)
		match (k + i) % 4:
			0:
				batch.box(spot, Vector3(-0.045, 0, -0.045), Vector3(0.045, 0.045, 0.045), MeshBatch.tint(Color(0.88, 0.85, 0.78), 11))
				batch.column(spot, 0.018, 0.018, 0.045, 0.058, 10, metal, true)
				batch.column(spot, 0.011, 0.004, 0.058, 0.074, 6, stone, true)
			1:
				for j in 11:
					var a := PI * j / 10.0
					batch.column(spot * Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.09, 0, sin(a) * 0.08)), 0.011, 0.006, 0.0, 0.016, 6, stone if j == 5 else metal, true)
			2:
				batch.column(spot, 0.04, 0.04, 0.0, 0.014, 16, metal, true)
				batch.column(spot, 0.032, 0.032, 0.014, 0.018, 16, MeshBatch.tint(Color(0.94, 0.92, 0.86), 11), true)
			3:
				batch.box(spot, Vector3(-0.055, 0, -0.008), Vector3(0.055, 0.012, 0.008), metal)
				batch.column(spot, 0.022, 0.008, 0.012, 0.026, 8, stone, true)
	var mesh := ArrayMesh.new()
	var shine := StandardMaterial3D.new()
	shine.vertex_color_use_as_albedo = true
	shine.metallic = 0.35
	shine.roughness = 0.25
	batch.add_to(mesh, shine)
	var goods := MeshInstance3D.new()
	goods.mesh = mesh
	goods.visibility_range_end = 30.0
	goods.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	one.add_child(goods)
	_lying.append(goods)


func _look_after_cases() -> void:
	for i in _cases.size():
		var there := not town.book.feels(_case(i))
		_glass[i].visible = there
		_lying[i].visible = there


# ---- the alarm and the safe ------------------------------------------------------------------------------------------

func _alarm_words() -> Array:
	if town.is_busy() or not is_dark(&"vesper") or visit == null:
		return []
	if visit.silent or visit.rang:
		return [&"", "Its little lamp is out" if visit.silent else "Too late for that"]
	return [&"interact", "Open the alarm box"]


func _cut_wire() -> void:
	var one := visit
	if _box == null:
		_box = AlarmBox.make(rng)
	town.work.warning = func() -> String: return "%d s" % ceili(maxf(one.fuse, 0.0))
	var opened := Time.get_ticks_msec()
	var done: bool = await town.at_work(func() -> void: town.work.cut("Alarm. Fitter's note:", _box), &"Interact")
	if one != visit or one.rang:
		return
	if done:
		AudioDirector.play_ui(&"wire_snip")
		one.silent = true
		one.fuse = -1.0
		game.hud.shift = {}
		town.book.add(&"wires")
		Events.message.emit("The little red lamp goes out. Now it is only you and the night man.", 3.5)
	elif town.work.get_meta(&"cut", -1) >= opened:  # she cut one, and it was not that one
		AudioDirector.play_ui(&"wire_snip")
		ring()


func _safe_words() -> Array:
	if town.is_busy() or not is_dark(&"vesper"):
		return []
	return [&"", "The safe stands open, and empty"] if town.book.feels(&"safe") else [&"interact", "Listen at the safe"]


func _open_safe() -> void:
	town.work.warning = func() -> String: return "He is looking this way" if is_instance_valid(guard) and guard.notice > Sentry.CURIOUS and guard.watch != Sentry.Watch.ALARM else ""
	var safe := SafeDial.make(rng)
	if not await town.at_work(func() -> void: town.work.turn("Vesper's safe", safe), &"Fixing_Kneeling"):
		return
	AudioDirector.play_at(&"safe_opens", game.player.global_position + Vector3.UP * 0.8)
	town.book.feel(&"safe", SAFE_REFILL)
	town.book.add(&"safes")
	game.profile.earn(SAFE_CASH)
	_take([&"hot_stones"])
	Events.message.emit("%d marks, a paper of loose stones, and a photograph of four Vespers. You leave the photograph." % SAFE_CASH, 5.0)
