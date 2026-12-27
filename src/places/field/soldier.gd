class_name Soldier
extends Sentry
## One of the garrison of Sollen Field, on his post or his round. What he notices he tells the Garrison, which decides what comes of it.

const STEER_AGAIN := 0.2  # looking for a way round things costs rays, and there are many of him

var garrison: Garrison
var stays := false  ## On a lookout or up in the tower: he never leaves his place.
var drill := false  ## Marches with others, in step and without looking about.
var post := -1

var _steer_wait := 0.0
var _steer := Vector3.ZERO


func _init() -> void:
	weapon = Weapon.make(&"rifle")


func _ready() -> void:
	super()
	add_to_group("soldiers")
	if model:
		_in_hand = WeaponModel.give(model, weapon.id)
	_peek = rng.randf() * 0.1  # not all in the same tick


## Off the base she may do as she likes, and a uniform or a lorry goes a long way.
func _noticing() -> float:
	if garrison == null:
		return super()
	for fallen in garrison.fallen:
		if is_instance_valid(fallen) and fallen != self and _sees_spot(fallen.global_position + Vector3.UP * 0.3, 24.0):
			garrison.sound_alarm()
			return 0.0
	var interest := garrison.interest(global_position.distance_to(suspect.global_position))
	if interest <= 0.0:
		return 0.0
	sight = garrison.sight * (1.5 if stays else 1.0)
	return super() * interest


func _listen(delta: float) -> void:
	if garrison == null or garrison.interest(global_position.distance_to(suspect.global_position)) > 0.3:
		super(delta)


func raise_alarm() -> void:
	if garrison == null or garrison.state == Garrison.State.ALARM:
		super()
		return
	garrison.challenge(self)
	var offset := _flat(suspect.global_position - global_position)
	_move(Vector3.INF, 0.0, get_physics_process_delta_time())
	_face(offset, get_physics_process_delta_time())
	if model:
		if _in_hand == null:
			_in_hand = WeaponModel.give(model, weapon.id)
		model.aim(true)


## Back to the ordinary round.
func stand_down() -> void:
	if mood == Mood.DOWN:
		return
	watch = Watch.ROUNDS
	mood = Mood.PATROL
	notice = 0.0
	_look_at = Vector3.INF
	_sees = false
	_reset_aim()


func sees_her() -> bool:
	return mood != Mood.DOWN and (_sees if watch == Watch.ALARM else _gain > 0.0)


func _on_noise(at: Vector3, radius: float, source: Node) -> void:
	if garrison and source == suspect and radius > 30.0 and mood != Mood.DOWN and global_position.distance_to(at) < radius and garrison.is_on_base(at):
		garrison.sound_alarm()
		return
	super(at, radius, source)


func take_damage(info: DamageInfo) -> void:
	var quiet := watch != Watch.ALARM and info.kind == &"blunt"
	super(info)
	if garrison and info.attacker == suspect and not (quiet and mood == Mood.DOWN):
		garrison.sound_alarm()


func _on_died(info: DamageInfo) -> void:
	super(info)
	if garrison:
		garrison.lost(self)


func _walk_rounds(delta: float) -> void:
	if drill:
		var goal := rounds[_stop]
		if _pause > 0.0:
			_pause -= delta
			_move(Vector3.INF, 0.0, delta)
			_face(rounds[(_stop + 1) % rounds.size()] - goal, delta)
			return
		_move(goal, STROLL, delta)
		if _flat(goal - global_position).length() < 0.7:
			_stop = (_stop + 1) % rounds.size()
			_pause = 2.0
		return
	super(delta)


func _move(goal: Vector3, pace: float, delta: float) -> void:
	super(Vector3.INF if stays else goal, pace, delta)


func _steer_clear(way: Vector3) -> Vector3:
	if drill and watch != Watch.ALARM:
		return way
	_steer_wait -= get_physics_process_delta_time()
	if _steer_wait <= 0.0 or _steer.dot(way) < 0.0:
		_steer_wait = STEER_AGAIN
		_steer = super(way)
	return _steer
