class_name Garrison
extends Node3D
## The troops of Sollen Field. Posts and rounds are filled around her and emptied behind her. Whoever is noticed is told to leave first;
## who stays, shoots or takes a machine sets off the alarm. Then they fight, on the base only, until they have lost her for a while.
## None of it is a matter for the constabulary.

signal changed(state: State)

enum State { CALM, WARNING, ALARM }

const NEAR := 150.0
const FAR := 200.0
const MOST := 36
const POPS := 45.0  # nobody appears in plain view closer than this
const GRACE := 14.0  # seconds to turn round after the warning
const FORGET := 12.0
const LOST := 45.0  # unseen for so long, she has got away
const AWAY := 160.0  # metres off the shore at which they give up, unless the helicopter still sees her
const BACKUP := 10  # who come running in an alarm
const REFILL := 420.0  # seconds until a fallen man is replaced
const LIE := 60.0
const OPEN := Vector2(9.0, 18.0)  # hours of the open day
const DAY_SIGHT := 42.0
const NIGHT_SIGHT := 25.0
const DARK_SIGHT := 14.0  # with the field lights out
const LORRIES: Array[StringName] = [&"lorry", &"troop_lorry", &"field_car"]

var base: FieldBase
var state := State.CALM
var soldiers: Array[Soldier] = []
var fallen: Array[Soldier] = []
var sight := DAY_SIGHT
var exposed := false  ## Uniform or not, they know her face now.
var posts: Array[Dictionary] = []  # {at: points, stays, drill, hours, inside}
var siren: Node3D
var forces := FieldForces.new()
var last_seen := Vector3.ZERO

var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _clock := 0.0
var _left := 0.0  # until a warning turns into an alarm
var _unseen := 0.0
var _off := 0.0
var _backup := 0
var _empty_until: Dictionary[int, float] = {}
var _taken: Aircraft
var _howl: AudioStreamPlayer3D


func _ready() -> void:
	_rng.randomize()
	_lay_out_posts()
	siren = Node3D.new()
	add_child(siren)
	siren.global_position = base.spot(&"field_tower", Vector3(0, FieldSites.CAB + 5.0, 16))
	base.game.player.entered_car.connect(_on_entered)
	forces.garrison = self
	add_child(forces)


# --- Who stands where -----------------------------------------------------------------------------------------------

func _lay_out_posts() -> void:
	# Points in metres from the middle of the island.
	_post([Vector2(-411.5, -30.4)], {"face": Vector2(-1, 0.4)})
	_post([Vector2(-419, -30.4)], {"face": Vector2(-1, 0.4)})
	_post([Vector2(-396, -60), Vector2(-380, 60)])
	for i in 2:
		_post([Vector2(-66, -360), Vector2(38, -360), Vector2(38, -190), Vector2(-66, -190)], {"from": i * 2})
		_post([Vector2(-66, -150), Vector2(38, -150), Vector2(38, 30), Vector2(-66, 30)], {"from": i * 2})
		_post([Vector2(-72, 336), Vector2(44, 336), Vector2(44, 474), Vector2(-72, 474)], {"from": i * 2})
		_post([Vector2(-199, 30), Vector2(-199, 215)], {"from": i})
		_post([Vector2(-199, -430), Vector2(-199, -512), Vector2(-262, -512), Vector2(-262, -430)], {"from": i * 2})
	for z: float in [-318.0, -250.0, -182.0]:
		_post([Vector2(-79, z)], {"face": Vector2.RIGHT})
	_post([Vector2(-96, -352), Vector2(-120, -352), Vector2(-120, -326)])
	_post([Vector2(-96, -196), Vector2(-121, -212)])
	_post([Vector2(-82, -114)], {"face": Vector2.RIGHT})
	_post([Vector2(-98.0, -130.6)], {"face": Vector2.RIGHT, "stays": true, "high": FieldSites.CAB})
	_post([Vector2(-201, -96)], {"face": Vector2.RIGHT})
	_post([Vector2(-210.5, -103), Vector2(-210.5, -96.5)])
	for z: float in [-196.4, -203.6]:
		_post([Vector2(-204.5, z)], {"face": Vector2.RIGHT})
	_post([Vector2(-150, 148), Vector2(-150, 214)])
	_post([Vector2(-404, 576), Vector2(-404, 700)])
	_post([Vector2(-402, 655)], {"face": Vector2.LEFT})
	_post([Vector2(-318, 888), Vector2(-333, 888)])
	for id: StringName in [&"lookout_north", &"lookout_east", &"lookout_south", &"lookout_harbour"]:
		var middle := base.spot(id, Vector3(0, 6.2, 4.0))
		posts.append({"at": [middle] as Array[Vector3], "face": base.spot(id, Vector3(0, 6.2, 9.0)) - middle, "stays": true, "from": 0})
	_post([Vector2(-330, -760), Vector2(-250, -1040)])
	_post([Vector2(300, -700), Vector2(300, -200)])
	_post([Vector2(300, 300), Vector2(300, 720)])
	_post([Vector2(-150, 1010), Vector2(80, 1050)])
	for i in 12:  # drill, up and down the apron
		var off := Vector2((i % 3) * 1.9, (i / 3) * 1.9)
		_post([Vector2(-58, 80) + off, Vector2(-58, 230) + off], {"drill": true, "hours": [Vector2(8, 10.5), Vector2(15.5, 18)]})


func _post(points: Array, more := {}) -> void:
	var at: Array[Vector3] = []
	for p: Vector2 in points:
		var w := SollenMap.at(p)
		at.append(Vector3(w.x, SollenMap.LEVEL + float(more.high) if more.has("high") else maxf(base.island.map.height(w.x, w.y), 0.5) + 0.12, w.y))
	var entry := {"at": at, "from": 0, "stays": false}
	entry.merge(more, true)
	if entry.has("face"):
		entry.face = Vector3(entry.face.x, 0, entry.face.y)
	posts.append(entry)


func _physics_process(delta: float) -> void:
	_clock += delta
	_watch_over(delta)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.12
	_fill()


## At most one man is made at a time, for a model takes a moment.
func _fill() -> void:
	var here := Aircraft.below(base.game.player)
	var hour: float = base.game.profile.hour
	var night := base.island.night
	sight = lerpf(DAY_SIGHT, NIGHT_SIGHT if base.lights.burning else DARK_SIGHT, night)
	var manned := {}
	for soldier: Variant in soldiers.duplicate():
		if not is_instance_valid(soldier):
			soldiers.erase(soldier)
			continue
		var gone: float = soldier.global_position.distance_to(here)
		if gone > FAR or not base.is_solid.call(soldier.global_position):
			soldiers.erase(soldier)
			soldier.queue_free()
			continue
		manned[soldier.post] = true
	for man: Variant in fallen.duplicate():
		if not is_instance_valid(man) or man.global_position.distance_to(here) > FAR:
			fallen.erase(man)
			if is_instance_valid(man):
				man.queue_free()
	if soldiers.size() >= MOST or SollenMap.off_shore(here) > NEAR:
		return
	var best := -1
	var least := NEAR
	for i in posts.size():
		if manned.has(i) or _empty_until.get(i, 0.0) > _clock or posts[i].has("hours") and not posts[i].hours.any(func(span: Vector2) -> bool: return hour > span.x and hour < span.y):
			continue
		var spot: Vector3 = posts[i].at[posts[i].from % posts[i].at.size()]
		var away := spot.distance_to(here)
		if away < least and base.is_solid.call(spot) and (away > POPS or not base.game.population._in_view(spot)):
			best = i
			least = away
	if best >= 0:
		_man(best)
	elif state == State.ALARM and _backup < BACKUP:
		_send_backup(here)


func _man(i: int) -> Soldier:
	var entry := posts[i]
	var from: int = entry.from % entry.at.size()
	var soldier := _make(entry.at[from])
	soldier.post = i
	soldier.stays = entry.stays
	soldier.drill = entry.get("drill", false)
	if entry.at.size() > 1:
		soldier.rounds.assign(entry.at)
		soldier._stop = (from + 1) % entry.at.size()
		var way: Vector3 = entry.at[soldier._stop] - entry.at[from]
		soldier.rotation.y = atan2(-way.x, -way.z)
	elif entry.has("face"):
		soldier.rotation.y = atan2(-entry.face.x, -entry.face.z)
	return soldier


func _make(at: Vector3) -> Soldier:
	var soldier := Soldier.new()
	soldier.garrison = self
	soldier.suspect = base.game.player
	soldier.rng.seed = _rng.randi()
	soldier.model = CharacterModel.create(CharacterModel.random_look(_rng, &"soldier"))
	soldier.position = at
	add_child(soldier)
	soldiers.append(soldier)
	if state == State.ALARM:
		soldier.heat.last_seen = last_seen
		soldier.raise_alarm()
	return soldier


## One of the men a car has brought.
func step_out(at: Vector3) -> void:
	if soldiers.size() < MOST:
		_make(at)


## They come out of the barracks, or from behind the nearest corner she cannot see.
func _send_backup(here: Vector3) -> void:
	for attempt in 6:
		var turn := _rng.randf() * TAU
		var spot := here + Vector3(cos(turn), 0, sin(turn)) * _rng.randf_range(55.0, 95.0)
		var p := SollenMap.local(spot.x, spot.z)
		if absf(p.x) > SollenMap.HALF_SIZE.x - 90.0 or absf(p.y) > SollenMap.HALF_SIZE.y - 120.0 or base.island.map.is_built(spot.x, spot.z, 1.0):
			continue
		spot.y = base.island.map.height(spot.x, spot.z) + 0.15
		if base.is_solid.call(spot) and not base.game.population._in_view(spot):
			_backup += 1
			_make(spot)
			return


func lost(soldier: Soldier) -> void:
	soldiers.erase(soldier)
	fallen.append(soldier)
	if soldier.post >= 0:
		_empty_until[soldier.post] = _clock + REFILL


# --- What they make of her --------------------------------------------------------------------------------------------

func is_on_base(at: Vector3) -> bool:
	return SollenMap.off_shore(at) <= 0.0 and base.island.map.height(at.x, at.z) > 0.0 and at.x > SollenWay.gate().x - 6.0


## How much somebody at a distance cares about her, from not at all to fully.
func interest(away: float) -> float:
	var player := base.game.player
	if state == State.ALARM:
		return 1.0
	if player.health.dead or not is_on_base(player.global_position):
		return 0.0
	var craft := player.car as Aircraft
	if craft and player.global_position.y > SollenMap.LEVEL + 70.0:
		return 0.0
	if exposed:
		return 1.0
	if is_open_day():
		return 0.0
	if is_expected():
		return 0.35 if away < 5.0 else 0.0
	if base.desks.in_uniform() and (player.car == null or craft == _taken):
		return 0.0 if away > 3.5 or player.velocity.length() < 0.3 and away > 1.6 else 0.4
	return 1.0


## Once the parish is back in the register, visitors may look round by day. Not while she is here on a job.
func is_open_day() -> bool:
	var profile := base.game.profile
	var job := base.game.director.mission
	return profile.finished.has(StoryThree.ORDER[-1]) and profile.hour > OPEN.x and profile.hour < OPEN.y and not (job and StoryThree.ORDER.has(job.id))


## At the wheel of a lorry she brings the kerosene, or whatever it is today.
func is_expected() -> bool:
	var car := base.game.player.car
	return car != null and car.spec.id in LORRIES and not exposed


## Someone has made her out.
## `by` is null when it was somebody in a car.
func challenge(by: Soldier) -> void:
	_unseen = 0.0
	if state != State.CALM:
		return
	exposed = true
	_left = GRACE
	_set_state(State.WARNING)
	AudioDirector.play_ui(&"ui_heat_up")
	Events.message.emit("Sentry: Halt! This field is closed. Turn round and go the way you came.", 5.0)
	base.game.hud.note("Sollen Field", "Leave, or they sound the alarm")
	if by:
		by.notice = 1.0


func sound_alarm() -> void:
	if state == State.ALARM:
		return
	exposed = true
	_unseen = 0.0
	_off = 0.0
	_backup = 0
	last_seen = base.game.player.global_position
	_set_state(State.ALARM)
	for soldier in soldiers:
		soldier.heat.last_seen = last_seen
		soldier.raise_alarm()
	AudioDirector.play_ui(&"ui_heat_up")
	_howl = AudioDirector.play_on(&"field_siren", siren)
	base.game.hud.note("Alarm on Sollen Field", "Get off the island, or out of sight")


func call_off(words: String) -> void:
	if state == State.CALM:
		return
	var was := state
	_set_state(State.CALM)
	for soldier in soldiers:
		soldier.stand_down()
	exposed = false
	_taken = null
	if is_instance_valid(_howl):
		AudioDirector.stop_on(_howl, 1.5)
	if was == State.ALARM:
		AudioDirector.play_ui(&"ui_heat_clear")
	if words != "":
		base.game.hud.note("Sollen Field", words)


func _set_state(to: State) -> void:
	state = to
	changed.emit(state)


func _watch_over(delta: float) -> void:
	var player := base.game.player
	if _taken:
		if not is_instance_valid(_taken) or player.car != _taken:
			_taken = null
		elif state != State.ALARM and _taken.grounded_wheels == 0 and _taken.global_position.y > SollenMap.LEVEL + 3.0:
			sound_alarm()  # nobody signed for that
	if state == State.CALM:
		return
	if player.health.dead:
		call_off("")
		return
	var seen := false
	for soldier in soldiers:
		if is_instance_valid(soldier) and soldier.sees_her():
			seen = true
			break
	var chased := state == State.ALARM and is_instance_valid(forces.pilot) and forces.pilot.sees
	for car in forces.cars:
		if is_instance_valid(car) and car.get_children().any(func(child: Node) -> bool: return child is FieldDriver and child.sees):
			seen = true
	seen = seen or chased
	_unseen = 0.0 if seen else _unseen + delta
	var here := player.global_position
	if state == State.WARNING:
		_left -= delta
		if not is_on_base(here) and _unseen > 2.0 or _unseen > FORGET:
			call_off("They let you go")
		elif _left < 0.0 and seen and is_on_base(here):
			sound_alarm()
		return
	if seen:
		last_seen = here
		for soldier in soldiers:
			soldier.heat.last_seen = here
	_off = _off + delta if SollenMap.off_shore(here) > AWAY and not chased else 0.0
	if _off > 6.0 or _unseen > LOST:
		call_off("They have lost you")


func _on_entered(car: Car) -> void:
	if not car.has_meta(&"field") or state == State.ALARM or base.game.helipads.claim(car):
		return
	if car == forces.patrol or car in forces.cars:  # somebody was sitting in it
		sound_alarm()
		return
	_taken = car as Aircraft
	if not base.desks.in_uniform():
		for soldier in soldiers:
			if soldier.global_position.distance_to(car.global_position) < 90.0:
				sound_alarm()
				return


func _exit_tree() -> void:
	if is_instance_valid(_howl):
		AudioDirector.stop_on(_howl)
