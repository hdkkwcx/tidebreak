class_name Player
extends CharacterBody3D
## Ines on foot and at the wheel.

signal entered_car(car: Car)
signal exited_car(car: Car)
signal shot(traces: Array[Dictionary])

const WALK := 1.9
const JOG := 4.3
const SPRINT := 6.9
const CROUCH := 1.7
const JUMP := 4.9
const GRAVITY := 13.5
const REACH := 3.4
const MODEL := preload("res://assets/characters/ual1.glb")

var rig := CameraRig.new()
var car: Car
var crouching := false
var aiming := false
var health := Health.new()
var weapons: Array[Weapon] = [Weapon.make(&"fists")]
var held := 0

var _model: Node3D
var _animation: AnimationPlayer
var _clips := {}
var _collider := CollisionShape3D.new()
var _capsule := CapsuleShape3D.new()
var _air_time := 0.0
var _landing := 0.0
var _settling := 0  # physics ticks until she is solid again after being moved
var _action := 0.0  # time left on a one-off clip such as a punch
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("player")
	collision_layer = 1 << 1
	collision_mask = 0b1111
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(48)
	_capsule.radius = 0.31
	_capsule.height = 1.78
	_collider.shape = _capsule
	_collider.position.y = 0.89
	add_child(_collider)
	_model = MODEL.instantiate()
	_model.rotation.y = PI  # the rig faces +Z
	add_child(_model)
	_animation = _model.find_children("*", "AnimationPlayer", true, false)[0]
	for clip in _animation.get_animation_list():
		_clips[clip.trim_suffix("_Loop").trim_suffix("_loop")] = clip
	add_child(health)
	rig.target = self
	rig.yaw = rotation.y
	add_child(rig)
	_play("Idle")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("enter_vehicle"):
		if car:
			leave_car()
		else:
			var nearest := nearest_car()
			if nearest:
				enter_car(nearest)
	elif event.is_action_pressed("crouch") and car == null:
		crouching = not crouching
	elif event.is_action_pressed("weapon_next"):
		_switch(1)
	elif event.is_action_pressed("weapon_previous"):
		_switch(-1)
	elif event.is_action_pressed("reload") and car == null and weapon().start_reload():
		_act("Pistol_Reload", weapon().reload_time)


func _physics_process(delta: float) -> void:
	_action = maxf(_action - delta, 0.0)
	weapon().tick(delta)
	if _settling > 0:
		_settling -= 1
		if _settling == 0 and car == null:
			_collider.disabled = false
		return
	if health.dead:
		return
	if car:
		aiming = false
		_drive()
	else:
		aiming = Input.is_action_pressed("aim") and not weapon().is_melee()
		_walk(delta)
		_fight()
	rig.aiming = aiming


func _walk(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish := rig.planar(input)
	var sprinting := Input.is_action_pressed("sprint") and input.length() > 0.5 and not aiming
	if sprinting:
		crouching = false
	var pace := CROUCH if crouching else (SPRINT if sprinting else (WALK if input.length() < 0.55 or aiming else JOG))
	var planar := Vector3(velocity.x, 0, velocity.z)
	# Quick to start, slightly slower to stop, little control in the air.
	var rate := (24.0 if wish.length() > 0.05 else 19.0) if is_on_floor() else 5.0
	planar = planar.move_toward(wish.limit_length(1.0).normalized() * pace if wish.length() > 0.05 else Vector3.ZERO, rate * delta)
	velocity.x = planar.x
	velocity.z = planar.z

	if is_on_floor():
		if _air_time > 0.45:
			_landing = 0.28
		_air_time = 0.0
		if Input.is_action_just_pressed("jump"):
			velocity.y = JUMP
			crouching = false
	else:
		_air_time += delta
		velocity.y -= GRAVITY * delta
	_landing = maxf(_landing - delta, 0.0)

	if aiming:
		rotation.y = lerp_angle(rotation.y, rig.yaw, 1.0 - exp(-20.0 * delta))
	elif planar.length() > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(-planar.x, -planar.z), 1.0 - exp(-13.0 * delta))
	move_and_slide()
	_push_props()
	_animate(Vector3(velocity.x, 0, velocity.z).length())


func _push_props() -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var body := hit.get_collider() as RigidBody3D
		if body and not body is Car:
			body.apply_impulse(-hit.get_normal() * minf(body.mass, 25.0) * 0.12, hit.get_position() - body.global_position)


func _animate(pace: float) -> void:
	if _action > 0.0:
		return
	if aiming and pace < 0.25:
		_play("Pistol_Aim_Neutral", 0.12)
	elif _air_time > 0.12:
		_play("Jump", 0.18)
	elif _landing > 0.0 and pace < 2.0:
		_play("Jump_Land", 0.08)
	elif crouching:
		_play("Crouch_Fwd" if pace > 0.25 else "Crouch_Idle", 0.22, maxf(pace / 1.5, 0.6) if pace > 0.25 else 1.0)
	elif pace < 0.25:
		_play("Idle", 0.22)
	elif pace < 2.7:
		_play("Walk", 0.2, pace / 1.5)
	elif pace < 5.6:
		_play("Jog_Fwd", 0.18, pace / 4.2)
	else:
		_play("Sprint", 0.16, pace / 6.6)


func _play(clip: String, blend := 0.2, rate := 1.0) -> void:
	var name: String = _clips.get(clip, "")
	if name.is_empty():
		push_error("Missing animation clip: " + clip)
		return
	if _animation.current_animation != name:
		_animation.play(name, blend)
	_animation.speed_scale = rate


func weapon() -> Weapon:
	return weapons[held]


## Adds a weapon, or its ammunition if Ines already carries one.
func give(kind: StringName, rounds := 0) -> void:
	for owned in weapons:
		if owned.id == kind:
			owned.reserve += rounds
			return
	var added := Weapon.make(kind)
	added.reserve = rounds
	weapons.append(added)


func take_damage(info: DamageInfo) -> void:
	health.take_damage(info)
	if health.dead:
		_act("Death01", 100.0)
	elif car == null and _action <= 0.0:
		_act("Hit_Chest", 0.25)


## Clears any one-off animation, so she stands up after a defeat.
func wake() -> void:
	_action = 0.0
	_play("Idle", 0.0)


func _switch(by: int) -> void:
	held = wrapi(held + by, 0, weapons.size())


func _fight() -> void:
	var tool := weapon()
	var pressed := Input.is_action_pressed("fire") if tool.automatic else Input.is_action_just_pressed("fire")
	if not pressed or (not tool.is_melee() and not aiming):
		return
	if not tool.is_melee() and tool.loaded == 0:
		if tool.start_reload():
			_act("Pistol_Reload", tool.reload_time)
		return
	if not tool.try_fire():
		return
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3.UP * (1.05 if crouching else 1.42)
	var way := -global_basis.z
	if not tool.is_melee():
		# Shoot from Ines toward whatever is under the crosshair, not from the camera.
		var eye := rig.global_position
		var view := -rig.global_basis.z
		var query := PhysicsRayQueryParameters3D.create(eye, eye + view * tool.reach, Ballistics.MASK, [get_rid()])
		var under := space.intersect_ray(query)
		way = (query.to if under.is_empty() else under.position) - from
	var traces := Ballistics.fire(tool, space, from, way, self, _rng, 0.7 if crouching else 1.0, [get_rid()])
	rig.kick(tool.recoil)
	Events.noise_made.emit(global_position, tool.noise, self)
	if tool.is_melee():
		_act("Punch_Cross" if _rng.randf() < 0.4 else "Punch_Jab", 0.4)
	else:
		_act("Pistol_Shoot", 0.12)
		Events.crime_committed.emit(&"gunfire", global_position, 1.5)
	shot.emit(traces)


func _act(clip: String, seconds: float) -> void:
	_action = seconds
	_animation.stop(true)
	_play(clip, 0.06)


func nearest_car() -> Car:
	var best: Car
	var best_distance := REACH
	for node in get_tree().get_nodes_in_group("cars"):
		var candidate := node as Car
		var distance := candidate.global_position.distance_to(global_position)
		if distance < best_distance and candidate.driver == null:
			best = candidate
			best_distance = distance
	return best


func enter_car(next: Car) -> void:
	car = next
	car.driver = self
	rig.car = car
	velocity = Vector3.ZERO
	crouching = false
	_collider.disabled = true
	_settling = 0
	_play("Driving", 0.0)
	_sit()
	reset_physics_interpolation()
	entered_car.emit(car)


func leave_car() -> void:
	var old := car
	var spot := _exit_spot(old)
	old.throttle = 0.0
	old.brake = 0.0
	old.steer = 0.0
	old.handbrake = true
	old.driver = null
	car = null
	rig.car = null
	place(Transform3D(Basis(Vector3.UP, old.global_rotation.y), spot))
	velocity = old.linear_velocity * 0.4
	exited_car.emit(old)


## Moves her somewhere at once. A solid body moved in one tick counts as extremely fast and would fling
## whatever it touches, so she stays intangible until the move has settled.
func place(at: Transform3D) -> void:
	_collider.disabled = true
	_settling = 3
	global_transform = at
	velocity = Vector3.ZERO
	reset_physics_interpolation()


## Driver's side first, then passenger side, then the roof, whichever has room to stand.
func _exit_spot(from: Car) -> Vector3:
	var side := from.body_size.x * 0.5 + 0.75
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _capsule
	query.collision_mask = 0b101
	query.exclude = [from.get_rid(), get_rid()]
	for local: Vector3 in [Vector3(-side, 0.35, 0.1), Vector3(side, 0.35, 0.1)]:
		var spot := from.global_transform * local
		query.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP * 0.92)
		if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			return spot
	return from.global_position + Vector3.UP * 1.7


func _drive() -> void:
	car.throttle = Input.get_action_strength("accelerate")
	car.brake = Input.get_action_strength("brake")
	car.steer = Input.get_axis("move_left", "move_right")
	car.handbrake = Input.is_action_pressed("handbrake")
	_sit()


func _sit() -> void:
	global_transform = car.seat_transform()
