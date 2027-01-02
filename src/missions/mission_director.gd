class_name MissionDirector
extends Node
## Offers the next story mission, runs it in the game world, and handles failure, retry, payment and saving.

const OFFER_RANGE := 5.0
const RETRY_DELAY := 2.5
const LINE_TIME := 3.8
const REPLAY_SHARE := 0.25  # what a job pays when it is played again
const CAR_NEAR := 40.0  # a car she left within this distance is saved with a checkpoint

var game: Game
var mission: Mission
var guards: Array[Guard] = []
var quarry: Quarry
var stage := Stage.new()
var spots: Dictionary[StringName, Transform3D] = {}  # what only the story knows by name, so it is not on the map
var seen := false  # by a guard on watch, during this job
var save_path := "user://tidebreak.save"

var _lines: Array[Array] = []
var _line_wait := 0.0
var _failed_for := -1.0
var _checkpoint_at := Transform3D.IDENTITY
var _rng := RandomNumberGenerator.new()
var _ride: Car  # the last car she drove
var _boat: Boat  # left at a jetty for a job
var _checkpoint_boat := {}  # the boat she was in at the checkpoint, or nothing
var _met: CharacterModel  # someone from the story who stands here for this step


func _ready() -> void:
	game.defeated.connect(_on_defeated)
	Events.character_died.connect(_on_death)
	game.player.entered_car.connect(func(car: Car) -> void: _ride = car)
	stage.game = game
	add_child(stage)


## Every place a job can name: those of the map, and the story's own spots.
func places() -> Dictionary[StringName, Transform3D]:
	return game.places if spots.is_empty() else game.places.merged(spots)


func offered() -> StringName:
	var next := Story.next(game.profile.finished) if mission == null else &""
	return next if next != &"" and Story.is_reachable(next, places()) else &""


func start(id: StringName) -> void:
	run(Story.build(id, places()))


## Plays a finished job again from the start, for a quarter of the pay. The story itself stays where it is.
func replay(id: StringName) -> void:
	var again := Story.build(id, places())
	_cheapen(again)
	run(again)


static func _cheapen(again: Mission) -> void:
	again.reward = int(again.reward * REPLAY_SHARE)
	for step in again.steps:
		if step.has("bonus"):
			step.bonus = int(step.bonus * REPLAY_SHARE)


## Takes up the job the profile was saved in: a story job from its last checkpoint, a side job from where she was. False if there is none.
func resume() -> bool:
	var job := game.profile.job
	if job.get("side", false):
		if mission or job.step >= job.steps.size():
			return false
		_put_back(job)
		return game.jobs.resume(job)
	if mission or not Story.jobs.has(job.get("id", &"")) or (game.profile.finished.has(job.id) and not job.get("replay", false)):
		return false
	var next := Story.build(job.id, places())
	if next == null:
		return false
	# The job may have been saved when the mission had other steps.
	if job.get("steps", Story.OLD_STEPS.get(job.id, next.steps.size())) != next.steps.size() or job.step >= next.steps.size():
		job.step = 0
	if job.get("replay", false):
		_cheapen(next)
	_put_back(job)
	run(next, job.step)
	_checkpoint_at = job.at
	_checkpoint_boat = job.car if game.player.car is Boat else {}
	return true


## Ines and the car she had, as a saved job left them.
func _put_back(job: Dictionary) -> void:
	game.prepare_ground.call(job.at.origin)
	game.player.place((job.at as Transform3D).translated(Vector3.UP * 0.1))
	if not job.car.is_empty():
		_ride = _make_car(job.car)
		if job.car.driven:
			game.player.enter_car(_ride)


## Runs any mission in the world: a story mission or a side job.
func run(next: Mission, from := 0) -> void:
	if next == null:
		return
	mission = next
	mission.read_state = _state
	mission.step_started.connect(_on_step)
	mission.line_spoken.connect(func(speaker: String, text: String) -> void: _lines.append([speaker, text]))
	mission.succeeded.connect(_on_success)
	mission.failed.connect(_on_failed)
	add_child(mission)
	_checkpoint_at = game.player.global_transform
	Events.message.emit(mission.title, 3.0)
	AudioDirector.play_ui(&"ui_mission_start")
	_line_wait = 2.0
	mission.begin(from)
	_keep_job()


## Saves the story job at its checkpoint, so that quitting does not lose it. SideJobs.note() does the same for side jobs.
func _keep_job() -> void:
	if mission == null or not Story.jobs.has(mission.id):
		return
	var job := game.profile.job
	if job.get("id", &"") == mission.id and job.step == mission.checkpoint:
		return  # a second try; what was saved the first time still holds
	game.profile.job = {"id": mission.id, "step": mission.checkpoint, "steps": mission.steps.size(), "at": _checkpoint_at, "car": _note_car(),
		"replay": game.profile.finished.has(mission.id)}
	game.interface.save_game()


## The last car she drove, if it still runs and stands within a distance of her.
func own_car(within: float) -> Car:
	if is_instance_valid(_ride) and not _ride.wrecked and _ride.driver in [null, game.player] and _ride.global_position.distance_to(game.player.global_position) < within:
		return _ride
	return null


## The car she is in or has just left. No aircraft: hers are kept by Helipads, and others go back to where they came from.
func _note_car() -> Dictionary:
	if not is_instance_valid(_ride) or _ride is Aircraft or _ride.wrecked or _ride.global_position.distance_to(game.player.global_position) > CAR_NEAR:
		return {}
	if _ride.driver != null and _ride.driver != game.player:
		return {}
	if CarShop.is_anothers(_ride):  # back with its firm by the time she comes back to this
		return {}
	var note := CarShop.describe(_ride)
	note.at = Transform3D(Basis(Vector3.UP, _ride.global_rotation.y), _ride.global_position)
	note.driven = game.player.car == _ride
	var bay := CarDelivery.bay_of(_ride)
	if bay.get("hired", false):
		note.hired = true
	elif not bay.is_empty():
		note.bay = bay.id
	var slip := Moorings.slip_of(_ride)
	for i in game.profile.boats.size():
		if is_same(game.profile.boats[i], slip):
			note.slip = i
	return note


func _make_car(kept: Dictionary) -> Car:
	# One of her own from the garage comes out of its bay again, as it was last seen, or there would be two of it.
	var bay := game.delivery.find(kept.bay) if kept.has("bay") else {}
	if bay.get("wreck", false):  # it was whole when she stood here
		bay.merge({"health": kept.health, "wreck": false}, true)
	var car := CarShop.bring_out(kept if bay.is_empty() else bay, (kept.at as Transform3D).translated(Vector3.UP * 0.2), game)
	if not bay.is_empty():
		CarDelivery.link(car, bay)
	elif kept.get("hired", false):
		CarDelivery.link(car, CarDelivery.hire_note(kept.type).merged(CarShop.describe(car), true))
	elif int(kept.get("slip", -1)) in range(game.profile.boats.size()):  # it is out with her, not at the yard
		var berthed := game.moorings.boat_of(game.profile.boats[kept.slip])
		if berthed:
			berthed.queue_free()
		car.set_meta(&"slip", game.profile.boats[kept.slip])
	return car


func abandon() -> void:
	_clear_scene()
	_lines.clear()
	_failed_for = -1.0
	game.profile.job = {}
	if mission:
		mission.running = false  # it lives until the end of the frame
		mission.queue_free()
		mission = null


func _state() -> Dictionary:
	var player := game.player
	return {
		"position": player.global_position, "in_car": player.car != null, "afloat": player.car is Boat, "heat": game.heat.level,
		"speed": player.car.linear_velocity.length() if player.car else 0.0,
		"using": Input.is_action_pressed("interact") and not player.health.dead,
		"in_wheels": player.car != null and player.car == stage.wheels, "seen": seen, "foes": guards.filter(func(guard: Variant) -> bool: return is_instance_valid(guard) and not guard.health.dead).size(),
	}


func _process(delta: float) -> void:
	_speak(delta)
	_update_hud()
	if mission == null:
		var id := offered()
		if id != &"" and game.places.has(Story.jobs[id].start):
			var spot := game.places[Story.jobs[id].start].origin
			if game.player.global_position.distance_to(spot) < OFFER_RANGE and Input.is_action_just_pressed("interact"):
				start(id)
	elif _failed_for >= 0.0:
		_failed_for += delta
		if _failed_for > RETRY_DELAY:
			if Input.is_action_just_pressed("interact"):
				_retry()
			elif Input.is_action_just_pressed("phone"):
				abandon()


func _speak(delta: float) -> void:
	_line_wait -= delta
	if _line_wait <= 0.0 and not _lines.is_empty():
		var line: Array = _lines.pop_front()
		Events.message.emit("%s: %s" % line, LINE_TIME)
		_line_wait = LINE_TIME


func _update_hud() -> void:
	var hud := game.hud
	hud.goal_at = Vector3.INF
	hud.hold = {}
	if mission == null:
		var id := offered()
		hud.goal = ""
		if id != &"" and game.places.has(Story.jobs[id].start):
			hud.goal_at = game.places[Story.jobs[id].start].origin
			if game.player.global_position.distance_to(hud.goal_at) < OFFER_RANGE:
				hud.goal = "Interact to start: %s" % Story.jobs[id].title
	elif _failed_for >= 0.0:
		hud.goal = "Interact to retry from the checkpoint, or open the phone to give up"
	else:
		var step := mission.current()
		hud.goal = step.seen_goal if seen and step.has("seen_goal") else step.get("goal", "")
		if step.has("limit"):
			var left := ceili(mission.time_left())
			hud.goal += "   %d:%02d" % [left / 60, left % 60]
		if step.has("quarry") and quarry and is_instance_valid(quarry.car):
			hud.goal += "   %d%%" % ceili(quarry.driver.nerve() * 100.0)
			step.at = quarry.car.global_position
		if step.has("shadow") and quarry is Shadow and is_instance_valid(quarry.car):
			hud.goal += "   noticed %d%%" % roundi((quarry as Shadow).suspicion * 100.0)
			step.at = quarry.car.global_position
		if mission.can_use() and not game.player.health.dead:
			hud.hold = {"text": step.goal, "share": mission.use_time / step.seconds}
		if step.has("at") and step.kind != "slip":
			hud.goal_at = step.at
		if step.has("with") and game.player.car == null and is_instance_valid(stage.companion):
			hud.goal_at = stage.companion.global_position  # he waits in the car


func _on_step(index: int, step: Dictionary) -> void:
	if index > 0 and mission.steps[index - 1].has("gives"):  # before the checkpoint is saved
		_hand_over(mission.steps[index - 1].gives)
	if step.get("checkpoint", false):
		_checkpoint_at = Transform3D(Basis(Vector3.UP, game.player.global_rotation.y), game.interface._where_to_wake() if game.player.car is Aircraft else game.player.global_position)
		_checkpoint_boat = _note_car() if game.player.car is Boat else {}
		_keep_job()
	if step.get("clears_heat", false):
		game.heat.clear()
	if step.has("heat"):
		game.heat.raise_to(step.heat, game.player.global_position)
		game.heat.spotted(game.player.global_position)  # a search that was about to end starts again
	_say_goodbye()
	stage.set_up(step)
	if step.has("meets"):
		_meet(step.meets)
		if step.has("stands"):  # at a set place instead of beside her
			_met.global_transform = places()[step.place] * Transform3D(Basis(Vector3.UP, deg_to_rad(step.stands[1])), step.stands[0])
	if step.has("quarry"):
		_start_chase(step.quarry)
	elif step.has("shadow"):
		_start_shadow(step)
	elif step.get("where", &"") == &"quarry" and quarry and is_instance_valid(quarry.car):
		step.at = quarry.car.global_position
	if step.has("berth"):
		_moor(step)
	if step.has("sentries"):
		_post_sentries(step)
	if step.has("guards"):
		_spawn_guards(step.guards, step.get("armed", &"pistol"), step.at if step.has("place") else game.player.global_position)
		if game.player.ready_a_tool():
			Events.message.emit("The wrench is in your hand. For next time: Keel Street Arms, on the map, sells guns.", 7.0)
	if mission == game.jobs.current:
		game.interface.save_game()


func _hand_over(weapon: StringName) -> void:
	if not game.player.weapons.any(func(owned: Weapon) -> bool: return owned.id == weapon):
		game.player.give(weapon)


## Guards on their rounds inside a room, unaware of her.
func _post_sentries(step: Dictionary) -> void:
	_clear_guards()
	seen = false
	var hall: Transform3D = step.hall if step.has("hall") else game.places[step.place] * Transform3D(Basis.IDENTITY, Vector3(0, 0, FerryHall.START))
	var bounds: AABB = step.get("bounds", AABB(Vector3(-FerryHall.WIDE * 0.5, -1.0, -0.5), Vector3(FerryHall.WIDE, FerryHall.TALL, FerryHall.DEEP + 1.0)))
	if step.has("room"):  # measured from the front of its plot
		hall = game.places[step.place] * Transform3D(Basis.IDENTITY, Vector3(0, step.floor, 0))
		bounds = OldCitySites.COURT_ROOMS
	var posted: Array[Sentry] = []
	for path: PackedVector2Array in step.sentries:
		var man := Sentry.new()
		for spot in path:
			man.rounds.append(hall * Vector3(spot.x, 0.0, spot.y))
		man.watched = func(at: Vector3) -> bool: return bounds.has_point(hall.affine_inverse() * at)
		man.alarmed.connect(_on_alarm)
		_arm(man, step.get("armed", &"pistol"), step.get("look", &"gang"))
		man.position = man.rounds[0] + Vector3.UP * 0.1
		man._stop = 1
		game.add_child(man)
		man.look_at(Vector3(man.rounds[1].x, man.global_position.y, man.rounds[1].z), Vector3.UP)
		guards.append(man)
		posted.append(man)
	for man in posted:
		man.others = posted


func _on_alarm() -> void:
	if not seen:
		seen = true
		Events.message.emit("They have seen you.", 3.0)
		AudioDirector.play_ui(&"ui_heat_up")
		game.player.ready_a_tool()
	for man in guards:
		if is_instance_valid(man) and man is Sentry:
			(man as Sentry).raise_alarm()


func _arm(guard: Guard, armed: StringName, look := &"gang") -> void:
	guard.suspect = game.player
	guard.weapon = Weapon.make(armed)
	guard.rng.seed = _rng.randi()
	guard.model = CharacterModel.create(CharacterModel.random_look(_rng, look))


## Someone drives off on an errand, and she is to follow him there without being noticed.
func _start_shadow(step: Dictionary) -> void:
	var shadow := Shadow.new()
	shadow.errand.to = places()[step.to].origin
	shadow.arrived.connect(func() -> void:
		if mission:
			mission.raise_flag(step.flag))
	shadow.noticed.connect(func() -> void:
		if mission:
			mission.fail("He noticed you"))
	_start_chase(step.shadow, shadow)


func _start_chase(type: StringName, chase := Quarry.new()) -> void:
	_clear_quarry()
	quarry = chase
	quarry.game = game
	quarry.type = type
	quarry.caught.connect(func() -> void:
		if mission:
			mission.raise_flag(&"quarry_stopped"))
	quarry.lost.connect(func() -> void:
		if mission:
			mission.fail("He got away"))
	add_child(quarry)


func _clear_quarry(at_once := true) -> void:
	if is_instance_valid(quarry):
		quarry.clear(at_once)
	quarry = null


## Marks a jetty and, if the step brings a boat, ties it up there, unless she is already in one.
func _moor(step: Dictionary) -> void:
	step.at = Berths.landing(step.berth)
	if not step.has("boat") or game.player.car is Boat:
		return
	if is_instance_valid(_boat) and _boat.driver == null:
		_boat.queue_free()
	_boat = Boat.create(step.boat) as Boat
	_boat.transform = Berths.mooring(step.berth).translated(Vector3.DOWN * _boat.spec.draft)
	_boat.handbrake = true
	game.add_child(_boat)


## Someone from the story waits beside her, turned her way.
func _meet(who: StringName) -> void:
	_met = Cast.create(who)
	var at := game.player.global_position
	var side := Vector3.ZERO
	for turn in 8:  # not in the road
		side = Vector3(1.6, 0, 0).rotated(Vector3.UP, game.player.global_rotation.y + turn * PI / 4.0)
		if game.map == null or _is_pavement(at + side):
			break
	game.add_child(_met)
	_met.global_position = at + side
	_met.look_at(_met.global_position - side, Vector3.UP)
	_met.move(0.0)


func _is_pavement(at: Vector3) -> bool:
	var near := game.graph.nearest_road(at)
	return near.distance > game.map.info[near.road].half_width + 0.4 and not game.map.is_built(at.x, at.z, 0.4)


func _say_goodbye() -> void:
	if is_instance_valid(_met):
		_met.queue_free()
	_met = null


func _clear_scene() -> void:
	_clear_guards()
	_clear_quarry()
	_say_goodbye()
	stage.clear()


func _spawn_guards(count: int, armed: StringName, centre: Vector3) -> void:
	_clear_guards()
	var space := game.get_world_3d().direct_space_state
	var room := SphereShape3D.new()
	room.radius = 0.6
	for i in count:
		var spot := centre
		for attempt in 60:
			var way := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(11.0, 20.0)
			var above := centre + Vector3(way.x, 6.0, way.y)
			var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(above, above + Vector3.DOWN * 14.0, 1))
			if ground.is_empty() or absf(ground.position.y - centre.y) > 3.0:
				continue
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = room
			query.transform.origin = ground.position + Vector3.UP
			query.collision_mask = 0b111
			if space.intersect_shape(query, 1).is_empty() and _is_open(space, ground.position, centre):
				spot = ground.position
				break
		var guard := Guard.new()
		_arm(guard, armed)
		guard.position = spot + Vector3.UP * 0.1
		game.add_child(guard)
		guards.append(guard)


## Nothing between two spots at knee or chest height. A guard behind a wall could neither reach her nor be reached.
static func _is_open(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
	for high: float in [0.45, 1.3]:
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP * high, to + Vector3.UP * high, 1)).is_empty():
			return false
	return true


func _clear_guards() -> void:
	for guard in guards:
		if is_instance_valid(guard):
			guard.queue_free()
	guards.clear()
	seen = false


func _on_death(victim: Node3D, _attacker: Node3D) -> void:
	if mission and victim is Guard and guards.has(victim):
		mission.raise_flag(&"guard_down")


func _on_defeated() -> void:
	if mission and mission.running:
		mission.fail("Ines was taken out of action")


func _on_failed(reason: String) -> void:
	_lines.clear()
	_clear_scene()
	_failed_for = 0.0
	Events.message.emit(reason, 4.0)
	AudioDirector.play_ui(&"ui_mission_failed")


func _retry() -> void:
	_failed_for = -1.0
	var player := game.player
	if player.car:
		player.leave_car()
	game.heat.clear()
	if game.field:
		game.field.garrison.call_off("")
	player.health.revive()
	game.prepare_ground.call(_checkpoint_at.origin)
	player.wake()
	player.place(_checkpoint_at.translated(Vector3.UP * 0.1))
	if not _checkpoint_boat.is_empty():  # out at sea she needs it back
		if is_instance_valid(_ride) and _ride is Boat:
			_ride.queue_free()
		_ride = _make_car(_checkpoint_boat)
		_ride.health = maxf(_ride.health, _ride.spec.health * 0.7)
		player.enter_car(_ride)
	mission.retry()


func _on_success(id: StringName, reward: int) -> void:
	_clear_quarry(false)
	_clear_scene()
	if Story.jobs.has(id):
		game.profile.finish(id)
	game.profile.job = {}
	game.profile.earn(reward)
	AudioDirector.play_ui(&"ui_mission_complete")
	game.profile.position = game.interface._where_to_wake()
	var error := game.profile.save(save_path)
	if error != OK:
		push_error("Could not save: %s" % error_string(error))
	if reward > 0:  # a shift has paid for every piece of it already
		_lines.append(["Paid", "%d marks" % reward])
	mission.queue_free()
	mission = null
