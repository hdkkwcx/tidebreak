class_name BankJob
extends TownPart
## Harrier & Lowe by night, over four visits: learn when the night man has his tea, get the key to the yard, silence the alarm and
## draw the bolts, and then the round door. TownBook counts how far she is in `bank_plan`; `bank_robbed` ends it for good.
## Everything is measured from the front of the plot, as in MerceryHouses.

const WATCHED := 1  # what bank_plan has come to
const KEY := 2
const WAY := 3
const REST := 14.0  # hours until the next step, so that these are four visits
const THROWN_OUT := 20.0
const WATCH_FROM := 15.0  # the night man comes at four
const TEA: Array[float] = [22.5, 23.5, 0.5, 1.5, 2.5]  # when the second man may have his break
const TEA_LONG := 1.5  # hours, three minutes to play
const STACKS := 4
const EACH := 3500
const SHUT_FOR := 168.0
const FUSE := 40.0
const RINGS := 45.0
const AWAY := 45.0
const CLOSING := 45.0  # seconds she may still be found inside after hours
const GLOOM := 0.4
const LEVEL := 4
const LOOK := Vector2(1.8, 3.6)  # seconds the porter looks over, and looks away
const NOTICED := 1.0
## Rounds of the two men: x and z. The first looks in behind the counter once a round, the second is only ever there.
const HALL: Array[Vector2] = [Vector2(-7.2, 6.4), Vector2(11.0, 6.4), Vector2(11.0, 16.05), Vector2(6.4, 16.05), Vector2(11.0, 16.05), Vector2(11.0, 11.9), Vector2(-7.2, 11.9)]
const BEHIND: Array[Vector2] = [Vector2(11.0, 16.05), Vector2(7.0, 16.05), Vector2(3.6, 14.9), Vector2(-7.2, 14.9), Vector2(-4.8, 16.3), Vector2(0.6, 14.9), Vector2(3.6, 14.9), Vector2(7.0, 16.05)]

## One visit after hours, from the first step inside until she is well away.
class Visit:
	var grace := 0.0  # she was there when they closed
	var fuse := -1.0
	var box: AlarmBox
	var dial: SafeDial
	var seen := false
	var opened := false
	var rang := false
	var second: Sentry

var visit: Visit
var guards: Array[Sentry] = []
var vault: SwingDoor
var rng := RandomNumberGenerator.new()

var _door := Transform3D.IDENTITY  # the front of the plot
var _back: SwingDoor
var _staff: SwingDoor
var _unlocked := false  # the door to the yard, for this visit
var _stacks: Array[MeshInstance3D] = []
var _lights: Array[OmniLight3D] = []
var _eye: MeshInstance3D  # the red one of the alarm
var _bell: AudioStreamPlayer3D
var _porter := 0.0
var _looks := false
var _noticed := 0.0
var _caught := false
var _wait := 0.0
var _there := false


func _ready() -> void:
	rng.randomize()
	game.defeated.connect(_lose_it)
	game.heat.level_changed.connect(func(level: int) -> void:
		if level > 0 and visit:
			visit.seen = true)


func plan() -> int:
	return town.book.count(&"bank_plan")


func is_done() -> bool:
	return town.book.count(&"bank_robbed") > 0


func _step(to: int) -> void:
	town.book.add(&"bank_plan", to - plan())
	town.book.feel(&"bank_rest", REST)
	AudioDirector.play_ui(&"ui_notify")


func is_dark() -> bool:
	return town.burglary.is_dark(&"bank") and not is_done() and not town.is_closed(&"bank")


## The hour the second man goes for his tea, or -1 while she does not know.
func tea() -> float:
	return TEA[clampi(town.book.count(&"bank_tea") - 1, 0, TEA.size() - 1)] if town.book.count(&"bank_tea") > 0 else -1.0


func is_tea(hour: float) -> bool:
	return tea() >= 0.0 and fposmod(hour - tea(), 24.0) < TEA_LONG


func at(x: float, z: float, y := MerceryHouses.STEP) -> Vector3:
	return _door * Vector3(x, y, z)


# ---- what there is to use -------------------------------------------------------------------------------------------

func fit_later(rooms: Dictionary) -> void:
	if not rooms.has(&"bank"):
		return
	_door = (rooms[&"bank"].door as Transform3D) * Transform3D(Basis.IDENTITY, -Bank.FLOOR)
	_there = true
	_build()
	var spot := func(where: Array, words: Callable, use: Callable, reach := 0.9) -> Fixtures.Fixture: return town._spot(&"bank", where, words, use, reach)
	spot.call(Bank.at(-13.0, 9.5, -13.0, 10.4), town._served.bind(&"bank", "Sit down and watch the room"), _watch, 0.9)
	spot.call(Bank.at(13.3, 12.6, 13.3, 11.6), _drawer_words, _try_drawer, 0.9)
	var yard := MerceryHouses.BACK_DOOR
	town.fixtures.add(&"", at(yard.x, 26.1, 0.0), at(yard.x, yard.z, 0.0), _yard_words, _use_key, 1.1)
	spot.call(Bank.at(-6.1, MerceryHouses.ALARM.z, -5.4, MerceryHouses.ALARM.z), _alarm_words, _cut_wire, 0.9)
	spot.call(Bank.at(MerceryHouses.STAFF_DOOR.x, 18.95, MerceryHouses.STAFF_DOOR.x, 18.0), _bolt_words, _draw_bolts, 0.8)
	spot.call(Bank.at(-0.45, 17.0, -0.2, 17.84), _round_words, _work_at_round_door, 0.85)
	spot.call(Bank.at(0.0, 19.35, 0.0, 18.5), _inside_words, _swing_vault, 0.75)
	for i in STACKS:
		spot.call(Bank.at(_stack_x(i), 21.85, _stack_x(i), 22.6), _stack_words.bind(i), _take_stack.bind(i), 0.6)


func _stack_x(i: int) -> float:
	return -1.35 + i * 0.9


func _build() -> void:
	var round_ := MerceryHouses.ROUND
	var wide := MerceryHouses.ROUND_WIDE + 0.03
	vault = SwingDoor.hang(_door * Transform3D(Basis.IDENTITY, Vector3(wide, round_.y, round_.z - 0.03)), SwingDoor.mesh_of(_draw_round_door.bind(Vector3(-wide, 0, 0)), 1.0),
		Vector3(-wide * 2.0, -wide + 0.02, -0.3), Vector3(0.0, wide, 0.26), 150.0)
	vault.angle = deg_to_rad(-93.0)
	vault.pace = 0.2
	vault.solid_ajar = true
	add_child(vault)
	var leaf := MerceryHouses.LEAF
	for one: Array in [[MerceryHouses.BACK_DOOR, Color(0.20, 0.27, 0.25), 1.0], [MerceryHouses.STAFF_DOOR, Color(0.34, 0.20, 0.12), -1.0]]:
		var middle: Vector3 = one[0]
		var made := SwingDoor.hang(_door * Transform3D(Basis.IDENTITY, middle - Vector3(leaf.x * 0.5, 0, 0)), SwingDoor.mesh_of(_draw_leaf.bind(one[1])), Vector3(0.0, 0.0, -0.05), Vector3(leaf.x, leaf.y, 0.05), 70.0)
		made.angle *= one[2]  # both swing into the passage
		add_child(made)
		if one[2] > 0.0:
			_back = made
		else:
			_staff = made
	var paper := SwingDoor.mesh_of(_draw_stack)
	for i in STACKS:
		var pile := MeshInstance3D.new()
		pile.mesh = paper
		pile.position = at(_stack_x(i), 22.62, MerceryHouses.VAULT_FLOOR + 0.84)
		pile.basis = _door.basis * Basis(Vector3.UP, 0.05 * (i - 1.5))
		pile.visibility_range_end = 40.0
		add_child(pile)
		_stacks.append(pile)
	for where: Array in [[0.0, 20.7, 2.9, 5.2, Color(1.0, 0.94, 0.82), 1.1], [-6.25, 21.2, 2.3, 4.4, Color(1.0, 0.78, 0.5), 0.7]]:
		var lamp := OmniLight3D.new()
		lamp.position = at(where[0], where[1], where[2])
		lamp.omni_range = where[3]
		lamp.light_color = where[4]
		lamp.light_energy = where[5]
		lamp.visible = false
		add_child(lamp)
		_lights.append(lamp)
	_eye = MeshInstance3D.new()
	var glass := SphereMesh.new()
	glass.radius = 0.022
	glass.height = 0.044
	glass.radial_segments = 10
	glass.rings = 5
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.9, 0.08, 0.05)
	red.emission_enabled = true
	red.emission = Color(1.0, 0.10, 0.06)
	red.emission_energy_multiplier = 2.5
	glass.material = red
	_eye.mesh = glass
	_eye.position = _door * (MerceryHouses.ALARM + Vector3(-0.14, 0.15, 0.0))
	_eye.visibility_range_end = 20.0
	add_child(_eye)
	_look_after()


## Drawn round `off`, the middle of the door as its hinge has it.
func _draw_round_door(batch: MeshBatch, off: Vector3) -> void:
	var plate := func(z: float, radius: float, deep: float, colour: Color, where := Vector2.ZERO, sides := 32) -> void:
		batch.column(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), off + Vector3(where.x, where.y, z)), radius, radius, 0.0, deep, sides, MeshBatch.tint(colour, 11), true)
	var steel := Interiors.STEEL
	var brass := Interiors.BRASS
	var behind := func(z: float, radius: float, deep: float, colour: Color, sides := 32) -> void:  # the same, looking the other way
		batch.column(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), off + Vector3(0, 0, z)), radius, radius, 0.0, deep, sides, MeshBatch.tint(colour, 11), true)
	behind.call(0.0, 1.32, 0.24, steel.darkened(0.35))  # the plug that fills the wall
	behind.call(-0.07, 1.45, 0.07, steel.darkened(0.15))
	plate.call(0.0, 1.45, 0.07, steel)
	plate.call(-0.07, 1.0, 0.05, steel.lightened(0.15))
	plate.call(-0.12, 0.24, 0.05, brass, Vector2.ZERO, 20)
	batch.rod(off + Vector3(0, 0, -0.14), off + Vector3(0, 0, -0.27), 0.05, MeshBatch.tint(brass, 11), 10)
	for i in 5:
		var a := TAU * i / 5.0
		batch.rod(off + Vector3(0, 0, -0.25), off + Vector3(cos(a) * 0.52, sin(a) * 0.52, -0.25), 0.028, MeshBatch.tint(brass, 11), 6)
		batch.rod(off + Vector3(cos(a) * 0.50, sin(a) * 0.50, -0.25), off + Vector3(cos(a) * 0.62, sin(a) * 0.62, -0.25), 0.045, MeshBatch.tint(brass.darkened(0.3), 11), 8)
	plate.call(-0.12, 0.12, 0.04, Color(0.10, 0.11, 0.12), Vector2(-0.62, 0.30), 20)  # the dial she listens at
	plate.call(-0.16, 0.05, 0.03, brass, Vector2(-0.62, 0.30), 12)
	for i in 16:
		var a := TAU * i / 16.0
		plate.call(-0.07, 0.07, 0.03, brass, Vector2(cos(a), sin(a)) * 1.24, 10)
	for i in 12:  # bolts, seen once it stands open
		var a := TAU * (i + 0.5) / 12.0
		var way := Vector3(cos(a), sin(a), 0)
		batch.rod(off + way * 1.28 + Vector3(0, 0, 0.12), off + way * 1.40 + Vector3(0, 0, 0.12), 0.045, MeshBatch.tint(steel.lightened(0.3), 11), 8)
		batch.rod(off + way * 0.3 + Vector3(0, 0, 0.26), off + way * 1.2 + Vector3(0, 0, 0.26), 0.02, MeshBatch.tint(brass, 11), 5)
	behind.call(0.23, 0.34, 0.07, brass.darkened(0.2), 20)
	for y: float in [-0.7, 0.7]:
		batch.box(Transform3D.IDENTITY, Vector3(-0.22, y - 0.12, -0.13), Vector3(0.09, y + 0.12, -0.06), MeshBatch.tint(steel.darkened(0.5), 11))


func _draw_leaf(batch: MeshBatch, colour: Color) -> void:
	var leaf := MerceryHouses.LEAF
	var bar := func(low: Vector3, high: Vector3, tone: Color) -> void: batch.box(Transform3D.IDENTITY, low, high, MeshBatch.tint(tone, 11))
	bar.call(Vector3(0.01, 0.015, -0.03), Vector3(leaf.x - 0.01, leaf.y - 0.01, 0.03), colour)
	for z: float in [-0.04, 0.03]:
		for panel: Array in [[0.16, 0.86], [1.0, 1.9]]:
			bar.call(Vector3(0.14, panel[0], z), Vector3(leaf.x - 0.14, panel[1], z + 0.01), colour.darkened(0.18))
		bar.call(Vector3(leaf.x - 0.13, 0.9, z - 0.005), Vector3(leaf.x - 0.05, 1.12, z + 0.015), Interiors.BRASS.darkened(0.2))
	for z: float in [-0.075, 0.055]:
		bar.call(Vector3(leaf.x - 0.19, 0.99, z), Vector3(leaf.x - 0.07, 1.02, z + 0.02), Interiors.BRASS)


## A stack of notes in bands, eight by three.
func _draw_stack(batch: MeshBatch) -> void:
	var tones: Array[Color] = [Color(0.66, 0.72, 0.60), Color(0.72, 0.64, 0.52), Color(0.58, 0.66, 0.70)]
	for row in 3:
		for i in 4:
			for k in 2:
				if row == 2 and i == 3:
					continue
				var where := Transform3D(Basis(Vector3.UP, 0.03 * ((i * 5 + k * 3 + row * 7) % 5 - 2)), Vector3(-0.24 + i * 0.155, row * 0.062, -0.09 + k * 0.17))
				batch.box(where, Vector3(-0.07, 0.0, -0.08), Vector3(0.07, 0.058, 0.08), MeshBatch.tint(tones[(i + row) % 3], 11))
				batch.box(where, Vector3(-0.072, -0.001, -0.016), Vector3(0.072, 0.06, 0.016), MeshBatch.tint(Color(0.90, 0.88, 0.80), 11))


# ---- first visit: the hours -----------------------------------------------------------------------------------------

func _watch() -> void:
	town._sit(&"bank", Vector3(-13.6, 0.0, 10.36 - Bank.FLOOR.z), 0.0)
	var hour := game.profile.hour
	if plan() > 0 or is_done():
		Events.message.emit("The clock, the ceiling, the man by the door. %s" % ("The second one goes for his tea at %s." % Doors.clock(tea()) if not is_done() else "There are three of them now."), 5.0)
		return
	if hour < WATCH_FROM:
		Events.message.emit("People, paper, a clock like a slow drip. The man by the door yawns: 'Four o'clock, and then it is the night men's trouble.'", 6.0)
		return
	await town.pass_time(maxf(16.42 - hour, 0.1), func() -> void: pass)
	if game.player.health.dead:
		return
	town.book.add(&"bank_tea", rng.randi_range(1, TEA.size()) - town.book.count(&"bank_tea"))
	_step(WATCHED)
	game.hud.note("Harrier & Lowe", "Two men by night. The second has his tea at %s, for an hour and a half" % Doors.clock(tea()))
	Events.message.emit("Two men come in with a lantern and a tin. 'Yours at %s?' - 'Same as always.' The chief clerk drops a key into the drawer of the far desk." % Doors.clock(tea()), 8.0)


# ---- second visit: the key ------------------------------------------------------------------------------------------

func _drawer_words() -> Array:
	if plan() != WATCHED or is_done() or town.is_busy() or not town.is_open.call(&"bank"):
		return []
	return [&"", "Too many eyes. They have only just seen you sit there"] if town.book.feels(&"bank_rest") else [&"interact", "Try the drawer while nobody looks"]


## The porter looks over now and then. Whoever has her hands in the drawer by then is shown out.
func _try_drawer() -> void:
	_caught = false
	_looks = false
	_noticed = 0.0
	_porter = LOOK.y
	var done := await town.burglary.pick_lock("The chief clerk's drawer", 1, true, func() -> String: return "The porter looks over" if _looks else "")
	if _caught:
		town.book.feel(&"bank_rest", THROWN_OUT)
		town.book.grow(&"lowe", -2)
		Events.message.emit("Miss Lowe: That drawer is ours, I think. As is the floor you are kneeling on. Good day to you.", 5.0)
		game.player.place(Transform3D(_door.basis, at(0.0, 2.6) + Vector3.UP * 0.1))
		return
	if done:
		town.book.put(&"bank_key")
		_step(KEY)
		AudioDirector.play_ui(&"cloth")
		game.hud.note("Harrier & Lowe", "A key tagged COAL. There is a yard behind the house")


func _watch_her_hands(delta: float) -> void:
	_porter -= delta
	if _porter <= 0.0:
		_looks = not _looks
		_porter = LOOK.x if _looks else rng.randf_range(LOOK.y, LOOK.y * 1.7)
	_noticed = clampf(_noticed + (delta if _looks and town.work.holding() else -delta * 0.6), 0.0, NOTICED)
	if _noticed >= NOTICED:
		_caught = true
		town.work.stop()


# ---- third visit: the way in ----------------------------------------------------------------------------------------

func _yard_words() -> Array:
	if town.is_busy() or _back.open > 0.3 or game.director.mission:
		return []
	if plan() < KEY or is_done():
		return [&"", "Locked. 'Coal, post and staff'"]
	if town.is_closed(&"bank"):
		return [&"", "A new lock, and a man who tries it every hour"]
	if not is_dark():
		return [&"", "Not while they are open"]
	if visit == null and town.book.feels(&"bank_rest"):
		return [&"", "Light under the door. Another night" if plan() == WAY else "Too soon. Let them forget the drawer"]
	return [&"interact", "Use the key tagged COAL"]


func _use_key() -> void:
	AudioDirector.play_at(&"lock_opens", _back.global_position + Vector3.UP, -6.0)
	_unlocked = true
	game.player.act(&"Interact", 0.8)


func _alarm_words() -> Array:
	if visit == null or town.is_busy():
		return []
	if plan() >= WAY or visit.fuse < 0.0:
		return [&"", "Too late for that" if visit.rang else "Its red eye is out"]
	return [&"interact", "Open the alarm box"]


func _cut_wire() -> void:
	var one := visit
	if one.box == null:
		one.box = AlarmBox.make(rng)
	town.work.warning = func() -> String: return "%d s" % ceili(maxf(one.fuse, 0.0))
	var opened := Time.get_ticks_msec()
	var done: bool = await town.at_work(func() -> void: town.work.cut("Night alarm. Fitter's note:", one.box), &"Interact")
	if one != visit or one.rang:
		return
	if done:
		AudioDirector.play_ui(&"wire_snip")
		one.fuse = -1.0
		game.hud.shift = {}
		town.book.add(&"wires")
		Events.message.emit("The red eye goes out. You tuck the ends back, so that nobody asks before Friday.", 4.0)
	elif town.work.get_meta(&"cut", -1) >= opened:
		AudioDirector.play_ui(&"wire_snip")
		ring()


func _bolt_words() -> Array:
	if visit == null or town.is_busy() or plan() != KEY:
		return []
	return [&"", "Two bolts. The alarm first"] if visit.fuse >= 0.0 else [&"interact", "Draw the bolts"]


func _draw_bolts() -> void:
	var one := visit
	AudioDirector.play_at(&"scrape_metal", _staff.global_position + Vector3.UP, -12.0)
	if not await town.hold(3.0, &"Fixing_Kneeling") or visit != one or one.rang:
		return
	_step(WAY)
	game.hud.note("Harrier & Lowe", "The back way is open. Not tonight: the round door wants the hour of the tea")
	Events.message.emit("Both bolts are back, and nobody ever looks at a bolt that is open. Out by the yard now, as you came.", 6.0)


# ---- fourth visit: the round door -----------------------------------------------------------------------------------

func _round_words() -> Array:
	if town.is_busy():
		return []
	if town.is_open.call(&"bank"):
		return [&"", "Six tons, says a brass plate. Made in 1911"]
	if visit == null or plan() < WAY or town.book.feels(&"bank_rest"):
		return []
	if visit.opened:
		return [&"interact", "Push the round door shut" if vault.wanted > 0.5 else "Pull the round door open"]
	return [&"interact", "Listen at the round door"] if visit.dial == null or not visit.dial.is_open() else [&"interact", "Turn the wheel"]


func _work_at_round_door() -> void:
	var one := visit
	if one == null:
		return
	if one.opened:
		_swing_vault()
		return
	if one.dial == null:
		one.dial = SafeDial.make(rng)
	if not one.dial.is_open():
		game.player.crouching = true
		town.work.warning = _what_she_hears
		if not await town.at_work(func() -> void: town.work.turn("The round door, 1911", one.dial), &"Fixing_Kneeling"):
			return
	if one != visit:
		return
	AudioDirector.play_at(&"vault_wheel", vault.global_position)
	if not await town.hold(2.4, &"Interact") or one != visit:
		return
	one.opened = true
	town.book.add(&"safes")
	_swing_vault()
	Events.message.emit("It moves like something that has been waiting. Four stacks, a shelf marked FRIDAY. Pull the door to if you hear him.", 5.0)


## Somebody on his way round, as one hears it on a stone floor.
func _what_she_hears() -> String:
	for man in guards:
		if is_instance_valid(man) and man.mood != Pedestrian.Mood.DOWN:
			var here := _door.affine_inverse() * man.global_position
			if man.notice > Sentry.CURIOUS:
				return "He has heard something"
			if here.z > 13.4 and here.x > 0.0 or here.x > 9.0 and here.z > 9.0 and man._stop == 2:
				return "Steps, coming round"
	return ""


## From within it opens to anybody, also to somebody whose game was saved in there.
func _inside_words() -> Array:
	if town.is_busy() or vault.wanted > 0.5 and visit == null:
		return []
	return [&"interact", "Pull the round door to" if vault.wanted > 0.5 else "Push the round door open"]


func _swing_vault() -> void:
	vault.wanted = 0.0 if vault.wanted > 0.5 else 1.0
	AudioDirector.play_at(&"vault_door", vault.global_position)
	Events.noise_made.emit(vault.global_position, 7.0, game.player)


func _stack_words(i: int) -> Array:
	return [&"interact", "Take the notes, %s marks" % UiStyle.grouped(EACH)] if visit and visit.opened and _stacks[i].visible and not town.is_busy() else []


func _take_stack(i: int) -> void:
	var one := visit
	if not await town.hold(2.6, &"Interact") or one != visit:
		return
	_stacks[i].visible = false
	town.book.add(&"bank_carried", EACH)
	AudioDirector.play_ui(&"cloth")
	var sum := town.book.count(&"bank_carried")
	Events.message.emit("%s marks inside the jacket. They count once you are well away." % UiStyle.grouped(sum), 3.0)


# ---- the visit ------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _there:
		return
	if town.work.visible and plan() == WATCHED and visit == null and game.map.interior_at(game.player.global_position) == &"bank":
		_watch_her_hands(delta)
	if visit:
		if visit.grace > 0.0:
			visit.grace -= delta
			if visit.grace <= 0.0:
				_post_guards()
		if visit.fuse >= 0.0:
			visit.fuse -= delta
			if visit.fuse < 0.0:
				ring()
			else:
				game.hud.shift = {"title": "The alarm is running", "left": visit.fuse, "right": "", "under": "Grey box with a red eye, in the passage"}
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.2
	var here := game.player.global_position
	if here.distance_squared_to(_door.origin) > 14400.0 and visit == null:
		_settle()
		return
	var room := game.map.interior_at(here)
	var local := _door.affine_inverse() * here
	if visit == null and room == &"bank" and local.z < MerceryHouses.PASSAGE.end.y and is_dark() and not game.player.health.dead and game.director.mission == null:
		_begin(local.z > 18.0)
	if visit and (here - _door * Vector3(0, 0, 13)).length() > AWAY:
		leave()
	_look_after()
	_tend_doors(local)
	_settle()
	if visit:
		_mind_the_men()
		if not visit.seen and not is_dark() and local.z > 13.0 and room == &"bank":
			_on_seen()  # the morning, and she is still behind the counter
	elif vault.wanted > 0.5 and local.z < 14.0:
		_swing_vault()


func _begin(by_the_yard: bool) -> void:
	visit = Visit.new()
	visit.opened = _is_in_vault(_door.affine_inverse() * game.player.global_position)
	if not by_the_yard:
		visit.grace = CLOSING
		Events.message.emit("The bank is closing. Somebody looks at the clock, and then at you.", 4.0)
		return
	if plan() < WAY:
		visit.fuse = FUSE
	_post_guards()


func _post_guards() -> void:
	if guards.is_empty():
		_post(HALL)
		if not is_tea(game.profile.hour):
			visit.second = _post(BEHIND)


func _post(rounds: Array[Vector2]) -> Sentry:
	var man := Sentry.new()
	for spot in rounds:
		man.rounds.append(at(spot.x, spot.y))
	man.watched = func(where: Vector3) -> bool: return game.map.interior_at(where) == &"bank"
	man.gloom = GLOOM
	man.suspect = game.player
	man.weapon = Weapon.make(&"wrench")
	man.rng.seed = rng.randi()
	var look := RandomNumberGenerator.new()
	look.seed = 211 + guards.size()
	man.model = CharacterModel.create(CharacterModel.random_look(look, &"dockworker"))
	man.position = man.rounds[0] + Vector3.UP * 0.1
	man._stop = 1
	man.alarmed.connect(_on_seen)
	game.add_child(man)
	man.look_at(Vector3(man.rounds[1].x, man.global_position.y, man.rounds[1].z), Vector3.UP)
	Interiors.light_up(man)
	guards.append(man)
	for one in guards:
		one.others = guards
	return man


## The second man comes and goes with his tea, and a round door that stands open is hard to miss.
func _mind_the_men() -> void:
	if visit.grace <= 0.0 and visit.second == null and not is_tea(game.profile.hour) and not visit.rang:
		visit.second = _post(BEHIND)
		AudioDirector.play_at(&"door_close", at(0.0, 4.4), -4.0)
		Events.message.emit("A door at the front, and a cup set down. The second man is back.", 3.5)
	if vault.open < 0.15:
		return
	for man in guards:
		if is_instance_valid(man) and man.watch != Sentry.Watch.ALARM and man.mood != Pedestrian.Mood.DOWN:
			var here := _door.affine_inverse() * man.global_position
			if here.z > 14.2 and here.x < 8.0:
				man.notice = maxf(man.notice, Sentry.HEARD_LIMIT)
				man._look_at = at(0.0, 16.6)


func _on_seen() -> void:
	if visit == null:
		return
	if not visit.seen:
		Events.message.emit("Night man: Here! HERE! By the counter!", 3.0)
	visit.seen = true
	game.heat.report(&"burglary", game.player.global_position, 4.0)
	game.heat.raise_to(LEVEL, game.player.global_position)
	AudioDirector.play_ui(&"ui_heat_up")


## The bell over the front door. It needs no witness.
func ring() -> void:
	if visit == null or visit.rang:
		return
	visit.fuse = -1.0
	visit.rang = true
	visit.seen = true
	game.hud.shift = {}
	var bell := Node3D.new()
	add_child(bell)
	bell.global_position = at(2.0, 4.0, 5.0)
	_bell = AudioDirector.play_on(&"alarm_bell", bell)
	var tree := get_tree()
	tree.create_timer(RINGS, false).timeout.connect(func() -> void:
		if is_instance_valid(_bell):
			AudioDirector.stop_on(_bell, 0.3))
	tree.create_timer(RINGS + 2.0, false).timeout.connect(bell.queue_free)
	game.heat.report(&"burglary", bell.global_position, 10.0)
	AudioDirector.play_ui(&"ui_heat_up")


## She is well away, or in custody.
func leave() -> void:
	var done := visit
	visit = null
	if done == null:
		return
	if done.fuse >= 0.0:
		game.hud.shift = {}
	for man in guards:
		if is_instance_valid(man):
			man.queue_free()
	guards.clear()
	_unlocked = false
	if vault.open > 0.0 or vault.wanted > 0.0:
		vault.set_at_once(0.0)
	if done.seen and (done.opened or done.rang):
		town.book.add(&"bank_seen")
		town.book.grow(&"lowe", -12)
	if done.rang and not done.opened:
		town.book.feel(&"bank_rest", THROWN_OUT)
	if done.opened or town.book.count(&"bank_carried") > 0:
		town.book.feel(&"shut_bank", SHUT_FOR)
		if not done.seen:
			game.hud.note("Nobody saw you", "Harrier & Lowe will be shut for a week")


## The notes are hers once nobody is after her any more.
func _settle() -> void:
	var sum := town.book.count(&"bank_carried")
	if sum == 0 or visit or game.heat.level > 0 or game.player.health.dead or game.director.mission:
		return
	town.book.add(&"bank_carried", -sum)
	town.book.add(&"bank_robbed")
	town.book.add(&"burglaries")
	town.book.take(&"bank_key")
	game.profile.earn(sum)
	AudioDirector.play_ui(&"ui_money")
	game.hud.announce("%s marks" % UiStyle.grouped(sum), "Harrier & Lowe", "Your own account there is as you left it")
	town._save()


## Knocked down or taken in: what she still carried goes back, and the bolts are shot again.
func _lose_it() -> void:
	leave()
	var sum := town.book.count(&"bank_carried")
	if sum == 0:
		return
	town.book.add(&"bank_carried", -sum)
	town.book.add(&"bank_plan", KEY - plan())
	game.hud.note("Harrier & Lowe", "They have their %s marks back, and new bolts" % UiStyle.grouped(sum))


# ---- what is to be seen ---------------------------------------------------------------------------------------------

func _look_after() -> void:
	var gone := is_done()
	if visit == null:
		for i in STACKS:
			_stacks[i].visible = not gone and i >= town.book.count(&"bank_carried") / EACH
	_eye.visible = not gone and plan() < WAY and (visit == null or visit.fuse >= 0.0)


static func _is_in_vault(here: Vector3) -> bool:
	return MerceryHouses.VAULT.has_point(Vector2(here.x, here.z))


## Both small doors open for her once they are hers to open, and shut behind her. Nobody is ever locked in.
func _tend_doors(here: Vector3) -> void:
	var inside := here.z > 17.9 and here.z < MerceryHouses.PASSAGE.end.y and absf(here.x - MerceryHouses.BACK_DOOR.x) < 1.0
	var by_yard := absf(here.x - MerceryHouses.BACK_DOOR.x) < 1.2 and absf(here.z - MerceryHouses.BACK_DOOR.z) < 2.0
	var by_staff := absf(here.x - MerceryHouses.STAFF_DOOR.x) < 1.1 and absf(here.z - MerceryHouses.STAFF_DOOR.z) < 1.5
	_swing(_back, by_yard and (inside or _unlocked))
	_swing(_staff, by_staff and (plan() >= WAY and visit != null and visit.grace <= 0.0 or inside and plan() != KEY))
	_lights[0].visible = vault.open > 0.05 or _is_in_vault(here)
	_lights[1].visible = inside or _back.open > 0.0 or _staff.open > 0.0


func _swing(door: SwingDoor, wide: bool) -> void:
	var wanted := 1.0 if wide else 0.0
	if door.wanted != wanted:
		door.wanted = wanted
		AudioDirector.play_at(&"door_open" if wide else &"door_close", door.global_position + Vector3.UP, -12.0)


# ---- a word from somebody who knows ---------------------------------------------------------------------------------

func rows(who: StringName) -> Array:
	if who != &"penrose" or is_done() or town.book.rank(&"penrose") < TownBook.KNOWN:
		return []
	return [Town._row("Ask about Harrier & Lowe", "The bank on Skelmar, with the round door.", "", _hear)]


func _hear() -> String:
	match plan():
		0: return "Four visits, madam. Nobody ever makes four, that is why it still stands. First you sit there of an afternoon, past three, until the night men come. Learn when one of them drinks tea."
		WATCHED: return "Tea. Good. Now a key: clerks keep those in the desk furthest from the chief. Go by day, when he looks elsewhere."
		KEY: return "COAL, it says? Then there is a yard behind. By night, and see to the alarm before you see to the bolts. Then go home. That is the difficult part."
	return "Everything is open but the thing itself. At the hour of the tea, on your knees, and listen. And when you hear steps, be furniture."
