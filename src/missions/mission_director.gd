class_name MissionDirector
extends Node
## Offers the next story mission, runs it in the game world, and handles failure, retry, payment and saving.

const OFFER_RANGE := 5.0
const RETRY_DELAY := 2.5
const LINE_TIME := 3.8

var game: Game
var mission: Mission
var guards: Array[Guard] = []
var save_path := "user://tidebreak.save"

var _lines: Array[Array] = []
var _line_wait := 0.0
var _failed_for := -1.0
var _checkpoint_at := Transform3D.IDENTITY
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	game.defeated.connect(_on_defeated)
	Events.character_died.connect(_on_death)


func offered() -> StringName:
	return Story.next(game.profile.finished) if mission == null else &""


func start(id: StringName) -> void:
	run(Story.build(id, game.places))


## Runs any mission in the world: a story mission or a side job.
func run(next: Mission) -> void:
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
	mission.begin()


func abandon() -> void:
	_clear_guards()
	_lines.clear()
	_failed_for = -1.0
	if mission:
		mission.queue_free()
		mission = null


func _state() -> Dictionary:
	var player := game.player
	return {
		"position": player.global_position, "in_car": player.car != null, "heat": game.heat.level,
		"speed": player.car.linear_velocity.length() if player.car else 0.0,
		"using": Input.is_action_pressed("interact") and not player.health.dead,
	}


func _process(delta: float) -> void:
	_speak(delta)
	_update_hud()
	if mission == null:
		var id := offered()
		if id != &"" and game.places.has(Story.MISSIONS[id].start):
			var spot := game.places[Story.MISSIONS[id].start].origin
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
	if mission == null:
		var id := offered()
		hud.goal = ""
		if id != &"" and game.places.has(Story.MISSIONS[id].start):
			hud.goal_at = game.places[Story.MISSIONS[id].start].origin
			if game.player.global_position.distance_to(hud.goal_at) < OFFER_RANGE:
				hud.goal = "Interact to start: %s" % Story.MISSIONS[id].title
	elif _failed_for >= 0.0:
		hud.goal = "Interact to retry from the checkpoint, or open the phone to give up"
	else:
		var step := mission.current()
		hud.goal = step.get("goal", "")
		if step.has("limit"):
			var left := ceili(mission.time_left())
			hud.goal += "   %d:%02d" % [left / 60, left % 60]
		if step.kind == "use" and mission.use_time > 0.0:
			hud.goal += "   %d%%" % int(100.0 * mission.use_time / step.seconds)
		if step.has("at"):
			hud.goal_at = step.at


func _on_step(_index: int, step: Dictionary) -> void:
	if step.get("checkpoint", false):
		_checkpoint_at = Transform3D(Basis(Vector3.UP, game.player.global_rotation.y), game.player.global_position)
	if step.get("clears_heat", false):
		game.heat.clear()
	if step.has("heat"):
		game.heat.raise_to(step.heat, game.player.global_position)
	if step.has("guards"):
		_spawn_guards(step.guards)


func _spawn_guards(count: int) -> void:
	_clear_guards()
	var space := game.get_world_3d().direct_space_state
	var room := SphereShape3D.new()
	room.radius = 0.6
	for i in count:
		var spot := game.player.global_position
		for attempt in 16:
			var way := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(11.0, 20.0)
			var above := game.player.global_position + Vector3(way.x, 6.0, way.y)
			var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(above, above + Vector3.DOWN * 14.0, 1))
			if ground.is_empty() or absf(ground.position.y - game.player.global_position.y) > 3.0:
				continue
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = room
			query.transform.origin = ground.position + Vector3.UP
			query.collision_mask = 0b111
			if space.intersect_shape(query, 1).is_empty():
				spot = ground.position
				break
		var guard := Guard.new()
		guard.suspect = game.player
		guard.rng.seed = _rng.randi()
		guard.model = CharacterModel.create(CharacterModel.random_look(_rng, &"gang"))
		guard.position = spot + Vector3.UP * 0.1
		game.add_child(guard)
		guards.append(guard)


func _clear_guards() -> void:
	for guard in guards:
		if is_instance_valid(guard):
			guard.queue_free()
	guards.clear()


func _on_death(victim: Node3D, _attacker: Node3D) -> void:
	if mission and victim is Guard and guards.has(victim):
		mission.raise_flag(&"guard_down")


func _on_defeated() -> void:
	if mission and mission.running:
		mission.fail("Ines was taken out of action")


func _on_failed(reason: String) -> void:
	_lines.clear()
	_clear_guards()
	_failed_for = 0.0
	Events.message.emit(reason, 4.0)
	AudioDirector.play_ui(&"ui_mission_failed")


func _retry() -> void:
	_failed_for = -1.0
	var player := game.player
	if player.car:
		player.leave_car()
	game.heat.clear()
	player.health.revive()
	game.prepare_ground.call(_checkpoint_at.origin)
	player.wake()
	player.place(_checkpoint_at.translated(Vector3.UP * 0.1))
	mission.retry()


func _on_success(id: StringName, reward: int) -> void:
	_clear_guards()
	if Story.MISSIONS.has(id):
		game.profile.finish(id)
	game.profile.earn(reward)
	AudioDirector.play_ui(&"ui_mission_complete")
	game.profile.position = game.player.global_position
	var error := game.profile.save(save_path)
	if error != OK:
		push_error("Could not save: %s" % error_string(error))
	_lines.append(["Paid", "%d marks" % reward])
	mission.queue_free()
	mission = null
