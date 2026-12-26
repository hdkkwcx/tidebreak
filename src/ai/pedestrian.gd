class_name Pedestrian
extends CharacterBody3D
## Someone going about their day in Port Maren. Walks a footpath, runs from danger and can witness crimes.

signal gone(pedestrian: Pedestrian)

enum Mood { STROLL, PAUSE, FLEE, DOWN }

const GRAVITY := 13.5
const STEEPEST := deg_to_rad(45)
const FLEE_TIME := 9.0

var path: PackedVector3Array = []
var step := 1
var mood := Mood.STROLL
var stroll_pace := 1.4
var health := Health.new()
var rng := RandomNumberGenerator.new()
## A clip to hold while nothing is wrong, for people who sit or lean somewhere. They leave it for good when they run.
var pose := &""
var rest := 0.0  # how likely someone on a round stops for a moment at each turn
var silenced := false  # read by Heat: a downed witness never finishes a call

## Optional, so the behaviour can be tested without a model.
var model: CharacterModel

## For those with somewhere to go: they walk on from street to street, and after so many seconds turn in at a door.
var town: Population
var errand := 0.0
## What happens at the end of the path: lap starts over, once is gone, anything else turns back.
var goes := &""

var _door := Vector3.INF
var _backwards := false
var _swims := false
var _timer := 0.0
var _danger := Vector3.ZERO
var _haste := 0.0  # how fast they jump out of a car's way


func _ready() -> void:
	add_to_group("pedestrians")
	collision_layer = 1 << 1
	collision_mask = 0b1001
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.75
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = 0.88
	add_child(collider)
	health.maximum = 60.0
	add_child(health)
	health.died.connect(_on_died)
	stroll_pace = rng.randf_range(1.15, 1.7)
	Events.noise_made.connect(_on_noise)
	if model:
		add_child(model)
		if model.look.get("pupil", false):
			add_to_group(SchoolRule.PUPILS)


func take_damage(info: DamageInfo) -> void:
	if SchoolRule.spares(self):
		flee(info.attacker.global_position if info.attacker else info.position)
		return
	health.take_damage(info)
	if model and mood != Mood.DOWN:
		model.flinch(info.direction, clampf(info.amount / 24.0, 0.6, 1.6), info.position)
	if mood != Mood.DOWN:
		flee(info.attacker.global_position if info.attacker else info.position)


func flee(from: Vector3) -> void:
	if mood == Mood.DOWN:
		return
	_danger = from
	_door = Vector3.INF
	_timer = FLEE_TIME
	_haste = 0.0
	mood = Mood.FLEE


## Gets out of the way of a car: `way` leads clear of it and is as long as there is to go.
func jump_aside(way: Vector3) -> void:
	if mood == Mood.DOWN:
		return
	flee(global_position - way)
	_timer = 1.1
	_haste = clampf(way.length() * 5.0, 5.4, 9.0)
	velocity.x = way.normalized().x * _haste
	velocity.z = way.normalized().z * _haste


## True if this person has a clear view of the spot.
func can_see(at: Vector3, reach: float) -> bool:
	if mood == Mood.DOWN:
		return false
	var eyes := global_position + Vector3.UP * 1.6
	var offset := at + Vector3.UP - eyes
	if offset.length() > reach:
		return false
	# People notice anything close by, but need to be facing things further away.
	if offset.length() > 9.0 and (-global_basis.z).dot(offset.normalized()) < 0.1:
		return false
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, at + Vector3.UP, 1)).is_empty()


func _on_noise(at: Vector3, radius: float, _source: Node) -> void:
	if at.distance_to(global_position) < radius:
		flee(at)


func _on_died(info: DamageInfo) -> void:
	mood = Mood.DOWN
	silenced = true
	collision_layer = 0
	if model:
		model.go_limp(velocity, info.direction * minf(info.amount, 60.0), info.position)
	velocity = Vector3.ZERO
	Events.character_died.emit(self, info.attacker)


func _physics_process(delta: float) -> void:
	if mood == Mood.DOWN:
		return
	_timer -= delta
	if pose != &"":
		if mood == Mood.FLEE:
			pose = &""
		else:
			if model:
				model.play(pose, 0.3)
			return
	var way := Vector3.ZERO
	var pace := 0.0
	match mood:
		Mood.PAUSE:
			if _timer <= 0.0:
				mood = Mood.STROLL
		Mood.FLEE:
			way = global_position - _danger
			pace = maxf(_haste, 5.4)
			if town:
				way = town.dry_way(global_position, way)
			if _timer <= 0.0:
				mood = Mood.STROLL
				_rejoin()
		Mood.STROLL:
			errand -= delta
			if _door.is_finite():
				way = _door - global_position
				pace = stroll_pace
				if Vector2(way.x, way.z).length() < 0.5 or _timer < -25.0:
					gone.emit(self)
					return
			elif path.size() > 1:
				way = path[step] - global_position
				pace = stroll_pace
				if Vector2(way.x, way.z).length() < 0.7:
					_next_step()
	_walk(way, pace, delta)


## One step of the body: over kerbs, through water, with the gait that fits.
func _walk(way: Vector3, pace: float, delta: float) -> void:
	way.y = 0.0
	way = way.normalized() * pace
	var grip := 14.0 if mood != Mood.FLEE else 26.0
	velocity.x = move_toward(velocity.x, way.x, grip * delta)
	velocity.z = move_toward(velocity.z, way.z, grip * delta)
	_swims = Sea.is_swimming(global_position.y - Sea.level(global_position.x, global_position.z), _swims)
	if _swims:
		velocity = Vector3(velocity.x * 0.96, Sea.rise(global_position.y - Sea.level(global_position.x, global_position.z), velocity.y, delta), velocity.z * 0.96)
	else:
		velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	if way.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-8.0 * delta))
	if not _swims:
		Footing.over_kerbs(self, STEEPEST, delta)
	move_and_slide()
	if model:
		var moving := Vector2(velocity.x, velocity.z).length()
		if _swims:
			Sea.swim_clip(model, moving)
		else:
			_show_gait(moving)


func _show_gait(moving: float) -> void:
	model.move(moving)


func _next_step() -> void:
	step += -1 if _backwards else 1
	if town and errand < 0.0:
		_door = town.door_by(global_position)
		_timer = 0.0
		if _door.is_finite():
			return
	if step >= path.size() and goes in [&"lap", &"once"]:
		if goes == &"lap":
			step = 0
		else:
			step = path.size() - 1
			gone.emit(self)
			return
	if goes == &"lap":
		if rng.randf() < rest:
			mood = Mood.PAUSE
			_timer = rng.randf_range(0.6, 3.5)
		return
	if step < 0 or step >= path.size():
		var next := town.onward(path, step > 0, rng) if town else []
		if not next.is_empty():
			path = next[0]
			step = next[1]
			_backwards = next[2]
			return
		_backwards = not _backwards
		step = clampi(step, 0, path.size() - 1)
		mood = Mood.PAUSE
		_timer = rng.randf_range(1.5, 6.0)


func _rejoin() -> void:
	var best := INF
	for i in path.size():
		var distance := path[i].distance_squared_to(global_position)
		if distance < best:
			best = distance
			step = i
