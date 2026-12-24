class_name Player
extends CharacterBody3D
## Ines on foot and at the wheel.

signal entered_car(car: Car)
signal exited_car(car: Car)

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

var _model: Node3D
var _animation: AnimationPlayer
var _clips := {}
var _collider := CollisionShape3D.new()
var _capsule := CapsuleShape3D.new()
var _air_time := 0.0
var _landing := 0.0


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


func _physics_process(delta: float) -> void:
	if car:
		_drive()
	else:
		_walk(delta)


func _walk(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish := rig.planar(input)
	var sprinting := Input.is_action_pressed("sprint") and input.length() > 0.5
	if sprinting:
		crouching = false
	var pace := CROUCH if crouching else (SPRINT if sprinting else (WALK if input.length() < 0.55 else JOG))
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

	if planar.length() > 0.3:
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
	if _air_time > 0.12:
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
	global_transform = Transform3D(Basis(Vector3.UP, old.global_rotation.y), spot)
	velocity = old.linear_velocity * 0.4
	_collider.disabled = false
	reset_physics_interpolation()
	exited_car.emit(old)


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
