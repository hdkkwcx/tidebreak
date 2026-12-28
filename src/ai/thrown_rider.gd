class_name ThrownRider
extends Pedestrian
## Somebody who has come off a motorcycle: tumbles as Ines does, lies for a moment, and gets up and runs if that was not the end.

const UP := 1.2  # seconds of getting up, once laid out

var _since := -1.0  # seconds since coming off, below zero once up again
var _lain := 0.0
var _rises := -1.0


## `way` is how fast the bike went, `blow` what the fall costs.
func come_off(bike: Bike, way: Vector3, blow: DamageInfo) -> void:
	var seat := bike.global_transform * model.transform
	global_transform = Transform3D(Basis(Vector3.UP, bike.global_rotation.y), seat.origin)
	model.global_transform = seat
	reset_physics_interpolation()
	remove_from_group("pedestrians")  # nobody runs over somebody who lies there twice
	collision_layer = 0
	_since = 0.0
	_danger = blow.attacker.global_position if blow.attacker else bike.global_position
	model.go_limp((way + Vector3.UP * minf(way.length() * 0.12, 2.0)).limit_length(Player.THROWN_FASTEST))
	model.ragdoll.spare(bike)
	AudioDirector.play_at(&"land", global_position, 2.0)
	health.take_damage(blow)


func is_up() -> bool:
	return _since < 0.0


func take_damage(info: DamageInfo) -> void:
	if is_up():
		super(info)
	else:
		health.take_damage(info)


func flee(from: Vector3) -> void:
	if is_up():
		super(from)
	else:
		_danger = from


func jump_aside(way: Vector3) -> void:
	if is_up():
		super(way)


func can_see(at: Vector3, reach: float) -> bool:
	return is_up() and super(at, reach)


func _physics_process(delta: float) -> void:
	if is_up() or mood == Mood.DOWN:
		super(delta)
		return
	_since += delta
	if _rises >= 0.0:
		_rises += delta
		if _rises >= Player.LAID and _rises - delta < Player.LAID:
			model.stand_up()
			model.restart(&"LayToIdle", 0.0, 1.25)
		elif _rises > Player.LAID + UP:
			_get_going()
		return
	var limp := model.ragdoll
	if limp == null:
		_get_going()
		return
	var hips := limp.position_now()
	if Sea.is_swimming(hips.y - 0.3 - Sea.level(hips.x, hips.z), false):
		_come_to(Transform3D(global_basis, Vector3(hips.x, Sea.level(hips.x, hips.z) - 1.2, hips.z)))
		model.stand_up()
		_get_going()
		return
	_lain = _lain + delta if limp.pace() < 0.7 else 0.0
	if _since > Player.THROWN_LONGEST or _since > Player.THROWN_FIRST and _lain > 0.3:
		limp.rest()
	if model.is_still():
		var was := model.skeleton.global_transform
		_come_to(Footing.where_it_lies(self, (get_child(0) as CollisionShape3D).shape, hips, limp.lies_towards()))
		model.lay_out(Player.LAID, was)
		_rises = 0.0


func _come_to(at: Transform3D) -> void:
	global_transform = at
	model.transform = Transform3D.IDENTITY
	reset_physics_interpolation()


func _get_going() -> void:
	_since = -1.0
	velocity = Vector3.ZERO
	collision_layer = 1 << 1
	add_to_group("pedestrians")
	flee(_danger)
