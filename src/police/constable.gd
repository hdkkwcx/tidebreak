class_name Constable
extends CharacterBody3D
## An officer of the Port Maren Constabulary on foot.
## Heat 1 and 2: tries to arrest. Heat 3 and up: shoots, keeping some distance.

signal arrested

enum Mood { PATROL, CHASE, SEARCH, DOWN }

const GRAVITY := 13.5
const STEEPEST := deg_to_rad(45)
const SIGHT := 60.0
const RUN := 5.9
const ARREST_RANGE := 1.7
const ARREST_TIME := 1.6
const CAR_ARREST_RANGE := 2.9  # from the middle of a stopped car
const FIRE_RANGE := 32.0
const SHOT_DAMAGE := 9.0
const MAX_SHOOTERS := 3  # at once, so a crowd is dangerous but not instantly fatal
const TURN_TIME := 2.6  # seconds before letting someone else shoot

static var _shooters: Array[Constable] = []

var heat: Heat
var suspect: Node3D
var came_in: Car  # the patrol car this one got out of, or stands behind at a road block
var mood := Mood.PATROL
var health := Health.new()
var weapon := Weapon.make(&"pistol")
var rng := RandomNumberGenerator.new()
var model: CharacterModel  # optional, for tests
var _in_hand: WeaponModel
var hold := 0.0  # progress of an arrest, in seconds

var _sees := false
var _swims := false
var _look_wait := 0.0
var _aim := 0.0
var _burst_wait := 0.0
var _turn := 0.0
var _goal := Vector3.INF


func _ready() -> void:
	add_to_group("police")
	collision_layer = 1 << 1
	collision_mask = 0b1001
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.8
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = 0.9
	add_child(collider)
	add_child(health)
	health.died.connect(_on_died)
	weapon.reserve = 600
	weapon.damage = SHOT_DAMAGE
	if model:
		add_child(model)


func take_damage(info: DamageInfo) -> void:
	health.take_damage(info)
	if model and mood != Mood.DOWN:
		model.flinch(info.direction, clampf(info.amount / 24.0, 0.6, 1.6), info.position)


## How much of someone stands above the ground: less when they crouch.
static func showing(person: Node3D) -> float:
	var tall: Variant = person.get("height")
	return tall if tall is float else 1.78


func can_see(at: Vector3, reach: float) -> bool:
	if mood == Mood.DOWN:
		return false
	var eyes := global_position + Vector3.UP * 1.65
	var offset := at + Vector3.UP - eyes
	if offset.length() > reach:
		return false
	if offset.length() > 10.0 and (-global_basis.z).dot(offset.normalized()) < 0.0:
		return false
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, at + Vector3.UP, 1)).is_empty()


func _physics_process(delta: float) -> void:
	if mood == Mood.DOWN:
		return
	weapon.tick(delta)
	_burst_wait -= delta
	_look_wait -= delta
	if _look_wait <= 0.0:  # looking costs a ray, so do it a few times a second
		_look_wait = 0.15
		_sees = suspect != null and heat.level > 0 and can_see(suspect.global_position + Vector3.UP * (showing(suspect) * 0.9 - 1.0), SIGHT)
	if heat.level == 0:
		mood = Mood.PATROL
		_goal = Vector3.INF
	elif _sees:
		mood = Mood.CHASE
		heat.spotted(suspect.global_position)
	elif mood != Mood.SEARCH:
		mood = Mood.SEARCH
		_goal = heat.last_seen

	match mood:
		Mood.CHASE:
			_chase(delta)
		Mood.SEARCH:
			_reset_aim()
			if _goal.is_finite() and _flat(_goal - global_position).length() < 2.5:
				var spot := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(8.0, heat.search_radius() * 0.5)
				_goal = heat.last_seen + Vector3(spot.x, 0, spot.y)
			_move(_goal, 3.6, delta)
		_:
			_reset_aim()
			_move(Vector3.INF, 0.0, delta)


func _chase(delta: float) -> void:
	var offset := _flat(suspect.global_position - global_position)
	var distance := offset.length()
	if heat.level >= 3 and not SchoolRule.holds_back(self, suspect):  # at the school they arrest, whatever she has done
		hold = 0.0
		var in_range := distance < FIRE_RANGE
		_move(suspect.global_position if not in_range else Vector3.INF, RUN, delta)
		if in_range:
			_face(offset, delta)
			_shoot(delta, distance)
		return
	_reset_aim(false)
	var theirs := suspect.get("car") as Car
	var reach := CAR_ARREST_RANGE if theirs else ARREST_RANGE
	_move(suspect.global_position if distance > reach * 0.8 else Vector3.INF, RUN, delta)
	# An arrest needs the suspect close and nearly still for a moment, on foot or in a stopped car.
	var pace: Vector3 = suspect.get("velocity") if suspect.get("velocity") != null else Vector3.ZERO
	if theirs:
		pace = theirs.linear_velocity
	if distance < reach and absf(suspect.global_position.y - global_position.y) < 2.5 and pace.length() < (1.0 if theirs else 2.0):
		hold += delta
		if hold >= ARREST_TIME:
			hold = 0.0
			arrested.emit()
	else:
		hold = maxf(hold - delta * 2.0, 0.0)


func _shoot(delta: float, distance: float) -> void:
	if model:
		if _in_hand == null:
			_in_hand = WeaponModel.give(model, weapon.id)
		var to := suspect.global_position - global_position
		model.aim(true, atan2(to.y, Vector2(to.x, to.z).length()))
	if not _take_turn(delta):
		_aim = 0.0
		return
	_aim += delta
	if weapon.loaded == 0:
		_end_turn()
		if weapon.start_reload() and model:
			model.reload(weapon.reload_time)
		return
	# A beat to raise the weapon gives the player time to react.
	if _aim < 0.7 or _burst_wait > 0.0 or not weapon.try_fire():
		return
	_burst_wait = rng.randf_range(0.28, 0.85)
	var from := global_position + Vector3.UP * 1.45 - global_basis.z * 0.45
	var at := suspect.global_position + Vector3.UP * showing(suspect) * 0.65
	var pace: Vector3 = suspect.get("velocity") if suspect.get("velocity") != null else Vector3.ZERO
	# Further away and faster targets are harder to hit.
	var miss := 0.012 + distance * 0.0007 + pace.length() * 0.004
	var aim := (at - from).normalized() + Vector3(rng.randfn(0, miss), rng.randfn(0, miss), rng.randfn(0, miss))
	var traces := Ballistics.fire(weapon, get_world_3d().direct_space_state, from, aim, self, rng, 1.0, [get_rid()])
	Events.noise_made.emit(global_position, weapon.noise, self)
	if model:
		model.fire(weapon.loaded == 0)
	Events.shot_fired.emit(_in_hand.muzzle() if _in_hand else from, traces, weapon.id)


## Shooters take turns. Returns whether this one may fire now.
func _take_turn(delta: float) -> bool:
	if _shooters.has(self):
		_turn -= delta
		if _turn > 0.0:
			return true
		_end_turn()
		return false
	for i in range(_shooters.size() - 1, -1, -1):
		if not is_instance_valid(_shooters[i]):
			_shooters.remove_at(i)
	_turn -= delta
	if _shooters.size() >= MAX_SHOOTERS or _turn > 0.0:
		return false
	_shooters.append(self)
	_turn = TURN_TIME
	return true


func _end_turn() -> void:
	if _shooters.has(self):
		_shooters.erase(self)
		_turn = rng.randf_range(0.6, 1.8)


func _exit_tree() -> void:
	_end_turn()


func _reset_aim(also_hold := true) -> void:
	_end_turn()
	_aim = 0.0
	if model:
		model.aim(false)
	if also_hold:
		hold = 0.0


func _move(goal: Vector3, pace: float, delta: float) -> void:
	var way := Vector3.ZERO
	if goal.is_finite():
		way = _flat(goal - global_position)
		way = _steer_clear(way.normalized()) * pace if way.length() > 0.6 else Vector3.ZERO
		if _is_water_ahead(way):
			way = Vector3.ZERO  # nobody pays them to swim
	velocity.x = move_toward(velocity.x, way.x, 18.0 * delta)
	velocity.z = move_toward(velocity.z, way.z, 18.0 * delta)
	_swims = Sea.is_swimming(global_position.y - Sea.level(global_position.x, global_position.z), _swims)
	if _swims:
		velocity = Vector3(velocity.x * 0.96, Sea.rise(global_position.y - Sea.level(global_position.x, global_position.z), velocity.y, delta), velocity.z * 0.96)
	else:
		velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	if way.length() > 0.2:
		_face(way, delta)
	if not _swims:
		Footing.over_kerbs(self, STEEPEST, delta)
	move_and_slide()
	if model:
		if _swims:
			Sea.swim_clip(model, _flat(velocity).length())
		else:
			model.move(_flat(velocity).length())


func _is_water_ahead(way: Vector3) -> bool:
	if _swims or way.is_zero_approx() or global_position.y > 6.0:
		return false
	var at := global_position + way.normalized() * 1.3 + Vector3.UP
	var ground := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 9.0, 1))
	return ground.is_empty() or ground.position.y < -Sea.DEEP


## Picks the clearest heading near the wanted one, so officers go round walls and parked cars.
func _steer_clear(way: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3.UP * 0.7
	var best := way
	var best_score := -INF
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		var heading := way.rotated(Vector3.UP, turn)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + heading * 3.5, 0b101, [get_rid()]))
		var room := 3.5 if hit.is_empty() else from.distance_to(hit.position)
		# Prefer the way already being taken, to avoid dithering at corners.
		var score := room * 1.4 + heading.dot(way) + heading.dot(-global_basis.z) * 0.6
		if score > best_score:
			best = heading
			best_score = score
	return best


func _face(way: Vector3, delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-10.0 * delta))


func _on_died(info: DamageInfo) -> void:
	mood = Mood.DOWN
	_end_turn()
	collision_layer = 0
	if model:
		model.aim(false)
		model.go_limp(velocity, info.direction * minf(info.amount, 60.0), info.position)
	velocity = Vector3.ZERO
	if is_in_group("police"):
		remove_from_group("police")
	Events.character_died.emit(self, info.attacker)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)
