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
const SAFE_FALL := 15.0  # metres per second, after a drop of 8 m
const FALL_HURT := 7.5  # for each metre per second above that: 28 m, or a bit more with armour, is the end
const STEEPEST := deg_to_rad(48)
const REACH := 3.4
const THROWN_FIRST := 1.1  # seconds she tumbles at least, once off a motorcycle
const THROWN_LONGEST := 4.5
const THROWN_FASTEST := 24.0  # metres per second. Above that a limp body could pass through a thin wall
const LAID := 0.45  # seconds from however she lies to lying on her back, from where she gets up
const TOO_FAST := 7.0  # metres per second, from where on getting off a motorcycle is a fall
const STAND_HEIGHT := 1.78
const CROUCH_HEIGHT := 1.12
const COVER_GAP := 0.38
const PEEK := 0.68
const SWIM := 1.7
const SWIM_FAST := 2.9
const CURRENT_RANGE := 1150.0  # beyond this the sea carries her back

var rig := CameraRig.new()
var car: Car
var aboard: Node3D  # the tram or bus she rides in. TramService or BusService sets it and moves her along with carry().
var crouching := false
var aiming := false
var health := Health.new()
var weapons: Array[Weapon] = [Weapon.make(&"fists")]
var held := 0

var _model: CharacterModel
var _hands := SteeringHand.new()  # how she turns the wheel of a car
var _in_hand: WeaponModel
var _collider := CollisionShape3D.new()
var _capsule := CapsuleShape3D.new()
var _air_time := 0.0
var _landing := 0.0
var _falling := 0.0
var _asked_to_jump := -10000
var cover: Cover  # what she is sheltering behind, if anything
var height := STAND_HEIGHT  # how tall she stands now; enemies look for and aim at what shows

var swimming := false
var vigour := 1.0  # how fast she runs: more than 1 for a while after a good meal
var ladder: Ladder  # the one she is on

var _climb_from := Vector3.INF
var _climb_to := Vector3.INF
var _climb_time := 0.0
var _climb_length := 0.0
var _pushing := 0.0
var _climbed := 0.0  # metres up the ladder
var _climb_pose: ClimbPose
var _leaving := 0.0
var _edge := 0.0  # side of the shelter that is open: -1, 0 or 1
var _shelter_at := Vector3.ZERO
var occupied := false  # both hands and eyes on something small, such as a lock, while the game goes on
var disarmed := false  # her things are in a locker
var nozzle := false  # she holds a fire hose: she aims it like a gun, see FireHose
var _seated := &""  # the clip she sits with, or empty while she stands
var _stood := Transform3D.IDENTITY  # where she stood before she sat down
var _seat_time := 0.0
var _settling := 0  # physics ticks until she is solid again after being moved
var _reminded := 0.0  # seconds until the school's rule is mentioned again
var on_deck: Boat  ## The ship whose deck she stands on, which carries her along. See TrawlerService.
var _action := 0.0  # time left on a one-off clip such as a punch
var _thrown := -1.0  # seconds since a motorcycle threw her, or below 0
var _lain := 0.0  # seconds she has been still since then
var _up_again := -1.0  # seconds since she stopped tumbling
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("player")
	collision_layer = 1 << 1
	collision_mask = 0b1111
	floor_snap_length = 0.35
	floor_max_angle = STEEPEST
	_capsule.radius = 0.31
	_capsule.height = 1.78
	_collider.shape = _capsule
	_collider.position.y = 0.89
	add_child(_collider)
	_model = CharacterModel.create(CharacterModel.ines())
	_model.always_near = true
	add_child(_model)
	add_child(health)
	rig.target = self
	rig.yaw = rotation.y
	add_child(rig)
	_model.move(0.0)


func _unhandled_input(event: InputEvent) -> void:
	if is_seated() or occupied:
		return
	if event.is_action_pressed("enter_vehicle"):
		if car:
			if car is Bike and absf(car.speed) > TOO_FAST:
				(car as Bike).throw_rider()
			elif not _would_fall():
				leave_car()
		elif not is_thrown():
			var nearest := nearest_car()
			if nearest:
				enter_car(nearest)
	elif event.is_action_pressed("searchlight") and car is Aircraft:
		(car as Aircraft).searchlight = not (car as Aircraft).searchlight
	elif event.is_action_pressed("crouch") and car == null:
		crouching = not crouching
	elif event.is_action_pressed("cover") and car == null and not health.dead:
		if cover:
			_leave_cover()
		else:
			_take_cover()
	elif event.is_action_pressed("weapon_next"):
		_switch(1)
	elif event.is_action_pressed("weapon_previous"):
		_switch(-1)
	elif event.is_action_pressed("reload") and car == null and not nozzle and weapon().start_reload():
		_model.reload(weapon().reload_time)


func _physics_process(delta: float) -> void:
	_action = maxf(_action - delta, 0.0)
	weapon().tick(delta)
	if _settling > 0:
		_settling -= 1
		if _settling == 0 and car == null and not is_thrown():
			_collider.disabled = false
		return
	if health.dead:
		return
	_reminded -= delta
	if is_thrown():
		_tumble(delta)
		return
	if car:
		aiming = false
		_drive(delta)
	else:
		if is_seated():
			_stay_seated(delta)
			return
		if occupied:
			velocity = Vector3.ZERO
			aiming = false
			rig.aiming = false
			return
		if held != 0 and disarmed:
			held = maxi(weapons.find_custom(func(owned: Weapon) -> bool: return owned.id == &"fists"), 0)
		if held != 0 and SchoolRule.covers(global_position):
			held = maxi(weapons.find_custom(func(owned: Weapon) -> bool: return owned.id == &"fists"), 0)
			_remind()
		if _climb_to.is_finite():
			_climb(delta)
			return
		if ladder:
			_on_ladder(delta)
			return
		swimming = Sea.is_swimming(global_position.y - Sea.level(global_position.x, global_position.z), swimming)
		aiming = Input.is_action_pressed("aim") and not weapon().is_melee() and not swimming
		if nozzle:  # opening it is enough to raise it
			aiming = (Input.is_action_pressed("aim") or Input.is_action_pressed("fire")) and not swimming
		if swimming:
			_swim(delta)
		else:
			_walk(delta)
			_fight()
	rig.aiming = aiming


func _walk(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish := rig.planar(input)
	if cover and _hug(wish, delta):
		return
	_fit_height(delta)
	var sprinting := Input.is_action_pressed("sprint") and input.length() > 0.5 and not aiming and not nozzle
	if sprinting:
		crouching = false
	var pace := CROUCH if crouching else (SPRINT * vigour if sprinting else (WALK if input.length() < 0.55 or aiming else JOG))
	var planar := Vector3(velocity.x, 0, velocity.z)
	# Quick to start, slightly slower to stop, little control in the air.
	var rate := (24.0 if wish.length() > 0.05 else 19.0) if is_on_floor() else 5.0
	planar = planar.move_toward(wish.limit_length(1.0).normalized() * pace if wish.length() > 0.05 else Vector3.ZERO, rate * delta)
	velocity.x = planar.x
	velocity.z = planar.z

	if is_on_floor():
		if _air_time > 0.45:
			_landing = 0.28
			_hit_the_ground()
		_air_time = 0.0
		if Input.is_action_just_pressed("jump"):
			if _start_climb(0.45, 2.15):
				return
			velocity.y = JUMP
			crouching = false
	else:
		_air_time += delta
		velocity.y -= GRAVITY * delta
		_falling = -velocity.y
	_landing = maxf(_landing - delta, 0.0)

	if aiming:
		rotation.y = lerp_angle(rotation.y, rig.yaw, 1.0 - exp(-20.0 * delta))
	elif planar.length() > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(-planar.x, -planar.z), 1.0 - exp(-13.0 * delta))
	Footing.over_kerbs(self, STEEPEST, delta)
	move_and_slide()
	_push_props()
	_animate(Vector3(velocity.x, 0, velocity.z).length())


## A jump off a wall is nothing, off a house it hurts, and nobody walks away from a fall out of the sky.
func _hit_the_ground() -> void:
	if _falling > SAFE_FALL:
		var hurt := (_falling - SAFE_FALL) * FALL_HURT
		take_damage(DamageInfo.make(hurt, &"fall", global_position, Vector3.UP, null))
		AudioDirector.play_at(&"land", global_position, 6.0)
	_falling = 0.0


func _swim(delta: float) -> void:
	if cover:
		_leave_cover()
	crouching = false
	_fit_height(delta)
	var wish := rig.planar(Input.get_vector("move_left", "move_right", "move_forward", "move_back"))
	var pace := SWIM_FAST if Input.is_action_pressed("sprint") else SWIM
	var flat := Vector3(velocity.x, 0, velocity.z)
	var way := wish.limit_length(1.0) * pace
	var back := Sea.adrift(global_position.x, global_position.z, CURRENT_RANGE)
	if back != Vector3.ZERO:
		way += back.normalized() * minf(back.length() * 0.12, 6.0)
		if back.length() < 1.0:
			Events.message.emit("The current out here is too strong to swim against.", 3.0)
	flat = flat.move_toward(way, 5.0 * delta)
	if _air_time > 0.3 and velocity.y < -3.0:
		AudioDirector.play_at(&"splash", global_position)
	_air_time = 0.0
	velocity = Vector3(flat.x, Sea.rise(global_position.y - Sea.level(global_position.x, global_position.z), velocity.y, delta), flat.z)
	if flat.length() > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(-flat.x, -flat.z), 1.0 - exp(-5.0 * delta))
	move_and_slide()
	# Pushing against a quay or a boat climbs out.
	_pushing = _pushing + delta if wish.length() > 0.5 and (is_on_wall() or get_real_velocity().length() < 0.6) else 0.0
	if (_pushing > 0.3 or Input.is_action_just_pressed("jump")) and _start_climb(1.3, 6.2):
		return
	_show_weapon()
	_model.aim(false)
	Sea.swim_clip(_model, flat.length())


func _start_climb(lowest: float, highest: float) -> bool:
	var way := -global_basis.z
	var top := Climb.find(get_world_3d().direct_space_state, global_position, way, lowest, highest, [get_rid()])
	if not top.is_finite() and swimming:
		top = Climb.find_bank(get_world_3d().direct_space_state, global_position, way, 7.2, [get_rid()])
	if not top.is_finite():
		return false
	_climb_from = global_position
	_climb_to = top + Vector3.UP * 0.03
	_climb_time = 0.0
	_climb_length = 0.45 + 0.3 * (top.y - global_position.y)
	_pushing = 0.0
	_collider.disabled = true
	velocity = Vector3.ZERO
	_model.aim(false)
	_model.restart(&"ClimbUp_1m_RM", 0.1)
	AudioDirector.play_at(&"cloth", global_position)
	return true


## Takes hold of a ladder, at its foot or from the landing at its top.
func take_ladder(which: Ladder) -> void:
	if car or health.dead or ladder:
		return
	if cover:
		_leave_cover()
	crouching = false
	ladder = which
	_climbed = which.high - 0.9 if which.from_top(global_position) else 0.3
	_collider.disabled = true
	velocity = Vector3.ZERO
	_air_time = 0.0
	_model.aim(false)
	_model.play(&"Stand", 0.15)
	_climb_pose = ClimbPose.on(self, _model)
	global_transform = Transform3D(which.foot.basis, which.foot * Vector3(0, _climbed, 0))
	reset_physics_interpolation()


## Forward climbs, back goes down, sprinting is quicker. Jumping lets go.
func _on_ladder(delta: float) -> void:
	var wish := Input.get_axis("move_back", "move_forward")
	var before := _climbed
	_climbed += wish * (3.4 if Input.is_action_pressed("sprint") else 1.9) * delta
	if _climb_pose:
		_climb_pose.climbed = _climbed
	if floorf(before / (Ladder.RUNG * 2.0)) != floorf(_climbed / (Ladder.RUNG * 2.0)):
		AudioDirector.play_step(&"metal", global_position, 0.35)
	global_transform = Transform3D(ladder.foot.basis, ladder.foot * Vector3(0, _climbed, 0))
	if _climbed >= ladder.high:
		_leave_ladder(ladder.top)
	elif _climbed <= 0.0 or Input.is_action_just_pressed("jump"):
		_leave_ladder(ladder.foot * Vector3(0, maxf(_climbed, 0.0) + 0.02, 0))


func _leave_ladder(at: Vector3) -> void:
	var facing := ladder.foot.basis
	place(Transform3D(facing, at))
	_model.move(0.0)


## Up first, then over the edge.
func _climb(delta: float) -> void:
	_climb_time += delta
	var share := clampf(_climb_time / _climb_length, 0.0, 1.0)
	var up := smoothstep(0.0, 0.8, share)
	var over := smoothstep(0.65, 1.0, share)
	global_position = Vector3(lerpf(_climb_from.x, _climb_to.x, over), lerpf(_climb_from.y, _climb_to.y, up), lerpf(_climb_from.z, _climb_to.z, over))
	if share >= 1.0:
		var facing := global_rotation.y
		_climb_to = Vector3.INF
		swimming = false
		place(Transform3D(Basis(Vector3.UP, facing), global_position))
		_air_time = 0.0
		_model.move(0.0)


## Shrinks while crouched, and grows back only where there is headroom.
func _fit_height(delta: float) -> void:
	var wanted := CROUCH_HEIGHT if crouching else STAND_HEIGHT
	if wanted > height + 0.01:
		var up := global_position + Vector3.UP * 0.4
		var roof := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(up, global_position + Vector3.UP * (STAND_HEIGHT + 0.05), 0b1101, [get_rid()]))
		if not roof.is_empty():
			crouching = true
			return
	height = move_toward(height, wanted, delta * 4.5)
	_capsule.height = maxf(height, _capsule.radius * 2.0)
	_collider.position.y = height * 0.5


func _take_cover() -> void:
	var way := -rig.global_basis.z
	way.y = 0.0
	var found := Cover.find(get_world_3d().direct_space_state, global_position, way.normalized(), [get_rid()])
	if found == null:
		return
	cover = found
	_leaving = 0.0
	_edge = 0.0
	_shelter_at = found.point + found.normal * COVER_GAP


func _leave_cover() -> void:
	if cover and cover.low:
		crouching = false
	cover = null


## Moves along the shelter. Aiming rises above low cover or steps out from the open end of a wall.
## Returns false once she has left it.
func _hug(wish: Vector3, delta: float) -> bool:
	var space := get_world_3d().direct_space_state
	var skip: Array[RID] = [get_rid()]
	var side := cover.normal.cross(Vector3.UP)  # to the left when facing the wall
	_leaving = _leaving + delta if wish.dot(cover.normal) > 0.6 and not aiming else 0.0
	if _leaving > 0.22 or not is_on_floor() and _air_time > 0.2 or Input.is_action_just_pressed("jump") or (Input.is_action_pressed("sprint") and wish.length() > 0.5):
		_leave_cover()
		return false
	var target := _shelter_at
	if aiming:
		if not cover.low and _edge != 0.0:
			target += side * _edge * PEEK
		crouching = false
	else:
		crouching = cover.low
		var along := wish.dot(side)
		if absf(along) > 0.25:
			var step := side * signf(along) * CROUCH * 1.25 * delta
			var ahead := cover.follow(space, _shelter_at + side * signf(along) * 0.3, skip)
			if ahead:
				_shelter_at += step
				_edge = 0.0
			else:
				_edge = signf(along)
		if _edge == 0.0:
			# Standing at an open end counts even before trying to walk past it.
			for way: float in [1.0, -1.0]:
				if cover.follow(space, _shelter_at + side * way * 0.55, skip) == null:
					_edge = way
		var here := cover.follow(space, _shelter_at, skip)
		if here == null:  # a car that drove off, or a crate knocked away
			_leave_cover()
			return false
		cover = here
		_shelter_at = here.point + here.normal * COVER_GAP
		target = _shelter_at
	_fit_height(delta)
	var gap := target - global_position
	gap.y = 0.0
	var move := (gap * 11.0).limit_length(3.2)
	velocity = Vector3(move.x, 0.0 if is_on_floor() else velocity.y - GRAVITY * delta, move.z)
	var pace := Vector2(velocity.x, velocity.z).length()
	if aiming:
		rotation.y = lerp_angle(rotation.y, rig.yaw, 1.0 - exp(-20.0 * delta))
	else:
		var face := cover.normal if pace < 0.35 or not cover.low else velocity
		rotation.y = lerp_angle(rotation.y, atan2(-face.x, -face.z), 1.0 - exp(-11.0 * delta))
	move_and_slide()
	_animate(pace if pace > 0.3 else 0.0)
	return true


func _push_props() -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var body := hit.get_collider() as RigidBody3D
		if body and not body is Car:
			body.apply_impulse(-hit.get_normal() * minf(body.mass, 25.0) * 0.12, hit.get_position() - body.global_position)


func _animate(pace: float) -> void:
	_show_weapon()
	# A layer over the legs, so it goes on during every gait.
	_model.aim(aiming, asin(clampf(-rig.global_basis.z.y, -1.0, 1.0)))
	if _action > 0.0:
		return
	if _air_time > 0.12:
		_model.play(&"Jump", 0.18)
	elif _landing > 0.0 and pace < 2.0:
		_model.play(&"Jump_Land", 0.08)
	else:
		_model.move(pace, crouching)


## True when a foot has come down since the last call.
func foot_landed() -> bool:
	return _model.foot_landed()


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
	if is_thrown() and info.kind == &"vehicle":  # it is not her that lies where she came off, but some way on
		return
	health.take_damage(info)
	if car:
		return
	leave_seat()
	if health.dead:
		_model.aim(false)
		_model.go_limp(velocity, info.direction * minf(info.amount, 60.0), info.position)
	else:
		_model.flinch(info.direction, clampf(info.amount / 24.0, 0.6, 1.6), info.position)


## Changes her clothes. A look comes from CharacterModel or Wardrobe.
func dress(look: Dictionary) -> void:
	remove_child(_model)
	_model.queue_free()
	_model = CharacterModel.create(look)
	_model.always_near = true
	add_child(_model)
	_in_hand = null
	_show_weapon()
	if car:
		_model.play(&"Driving", 0.0)
		_model.wear_helmet(car is Bike)
		car.driver = self  # seats the new model at the wheel
	elif is_seated():
		_model.play(_seated, 0.0)
	else:
		_model.move(0.0)


func is_seated() -> bool:
	return _seated != &""


## Puts her on a seat, `at` being the floor or step her feet would be on. Moving or jumping gets her up where she stood before.
func take_seat(at: Transform3D, clip := &"Sitting_Idle") -> void:
	if car or health.dead:
		return
	_stood = global_transform
	place(at)
	_settling = 0  # she stays intangible until she gets up
	_seated = clip
	_seat_time = 0.0
	crouching = false
	aiming = false
	_model.aim(false)
	_show_weapon()
	_model.play(clip, 0.25)


## Where something she holds is fastened to.
func hand() -> Node3D:
	return _model.hand_attachment()


func leave_seat() -> void:
	if not is_seated():
		return
	_seated = &""
	place(_stood)
	_model.play(&"Stand", 0.2)


func _stay_seated(delta: float) -> void:
	_seat_time += delta
	velocity = Vector3.ZERO
	aiming = false
	rig.aiming = false
	_model.play(_seated, 0.3)
	var way := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if _seat_time > 0.5 and (way.length() > 0.5 or Input.is_action_just_pressed("jump")):
		leave_seat()


## Holds a clip for a while, such as fixing something on her knees. Walking off does not end it, so keep it short.
func act(clip: StringName, seconds: float) -> void:
	velocity = Vector3.ZERO
	_act(clip, seconds)


## Clears any one-off animation, so she stands up after a defeat.
func wake() -> void:
	_action = 0.0
	_model.stand_up()
	_model.play(&"Stand", 0.0)


## Takes up her best hand tool if she holds nothing and has no loaded gun to reach for. Returns whether she did.
func ready_a_tool() -> bool:
	if disarmed or SchoolRule.covers(global_position):
		return false
	if weapon().id != &"fists" or weapons.any(func(owned: Weapon) -> bool: return not owned.is_melee() and owned.loaded + owned.reserve > 0):
		return false
	var best := held
	for i in weapons.size():
		if weapons[i].is_melee() and weapons[i].damage > weapons[best].damage:
			best = i
	if best == held:
		return false
	held = best
	return true


func _switch(by: int) -> void:
	if disarmed or nozzle:
		return
	if SchoolRule.covers(global_position):
		if weapons.size() > 1:
			_remind()
		return
	held = wrapi(held + by, 0, weapons.size())


## Says why nothing is drawn at the school, but not at every key press.
func _remind() -> void:
	if _reminded <= 0.0:
		_reminded = 6.0
		Events.message.emit(SchoolRule.REMINDER, 3.5)


func _fight() -> void:
	if nozzle:
		return
	if SchoolRule.covers(global_position):
		if Input.is_action_just_pressed("fire"):
			_remind()
		return
	var tool := weapon()
	var pressed := Input.is_action_pressed("fire") if tool.automatic else Input.is_action_just_pressed("fire")
	if not pressed or (not tool.is_melee() and not aiming):
		return
	if not tool.is_melee() and tool.loaded == 0:
		if tool.start_reload():
			_model.reload(tool.reload_time)
		elif Input.is_action_just_pressed("fire") and not tool.is_reloading():
			AudioDirector.play_at(&"gun_empty", global_position + Vector3.UP * 1.3)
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
		if tool.id == &"wrench":
			_act("TreeChopping", 0.5, 1.9)
		else:
			_act("Punch_Cross" if _rng.randf() < 0.4 else "Punch_Jab", 0.4)
	else:
		_model.fire(tool.loaded == 0)
		Events.shot_fired.emit(_in_hand.muzzle() if _in_hand else from, traces, tool.id)
		Events.crime_committed.emit(&"gunfire", global_position, 1.5)
	shot.emit(traces)


## Shows the weapon she holds, and nothing while she drives.
func _show_weapon() -> void:
	var wanted: StringName = weapon().id if car == null and not is_seated() and not nozzle else &"fists"
	if wanted != (_in_hand.id if _in_hand else &"fists"):
		_in_hand = WeaponModel.give(_model, wanted)
		if _in_hand and _in_hand.id != &"wrench":
			AudioDirector.play_at(&"gun_draw", global_position + Vector3.UP * 1.2)


func _act(clip: StringName, seconds: float, rate := 1.0) -> void:
	_action = seconds
	_model.restart(clip, 0.06, rate)


func nearest_car() -> Car:
	if aboard or nozzle or is_thrown():
		return null
	var best: Car
	var best_distance := REACH
	for node in get_tree().get_nodes_in_group("cars"):
		var candidate := node as Car
		var distance := candidate.global_position.distance_to(global_position)
		if candidate is Boat and CanalQuay.has_rungs(candidate.global_position):  # down the wall
			distance = Vector2(candidate.global_position.x - global_position.x, candidate.global_position.z - global_position.z).length()
			distance = maxf(distance - 1.0, absf(candidate.global_position.y - global_position.y) - 2.0)
		elif candidate is Trawler:  # taken at the wheel and nowhere else
			distance = 0.0 if (candidate as Trawler).at_wheel(global_position) else INF
		elif candidate.spec.get_in != Vector3.ZERO:
			distance = candidate.to_global(candidate.spec.get_in).distance_to(global_position)
		elif candidate is not Boat and candidate.body_size.z > 6.0:  # the cab of a lorry is far from its middle
			distance = candidate.to_global(candidate.spec.seat * Vector3(0, 0, 1)).distance_to(global_position)
		if distance < best_distance and candidate.driver == null:
			best = candidate
			best_distance = distance
	return best


func enter_car(next: Car) -> void:
	if is_thrown():
		_end_tumble()
		_model.stand_up()
	_seated = &""
	car = next
	swimming = false
	car.driver = self
	_hands = SteeringHand.new()
	rig.car = car
	velocity = Vector3.ZERO
	crouching = false
	cover = null
	_collider.disabled = true
	_settling = 0
	_model.aim(false)
	_show_weapon()
	_model.play(&"Driving", 0.0)
	_model.wear_helmet(car is Bike)
	_sit()
	reset_physics_interpolation()
	entered_car.emit(car)


## High up, the first press only asks. A second one within three seconds means it.
func _would_fall() -> bool:
	var craft := car as Aircraft
	if craft == null or craft.clearance < Aircraft.JUMP_FROM or craft.wrecked:
		return false
	var now := Time.get_ticks_msec()
	if now - _asked_to_jump < 3000:
		return false
	_asked_to_jump = now
	Events.message.emit("You are %d m up. Press again to jump." % roundi(craft.clearance), 3.0)
	return true


## What lies under the middle of the view, for the searchlight.
func _seen_from_above() -> Vector3:
	var eye := rig.global_position
	var far := eye - rig.global_basis.z * 260.0
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, far, 1, [car.get_rid()]))
	return far if hit.is_empty() else hit.position


func leave_car() -> void:
	var old := car
	if old is Aircraft:
		(old as Aircraft).let_go()
	var spot := _exit_spot(old)
	_let_go_of(old)
	place(Transform3D(Basis(Vector3.UP, old.global_rotation.y), spot))
	velocity = old.linear_velocity * (0.8 if old is Aircraft else 0.4)
	_model.wear_helmet(false)
	exited_car.emit(old)


func _let_go_of(old: Car) -> void:
	old.throttle = 0.0
	old.boost = false
	old.brake = 0.0
	old.steer = 0.0
	old.handbrake = true
	old.drifting = false
	old.driver = null
	car = null
	rig.car = null


func is_thrown() -> bool:
	return _thrown >= 0.0


## Off a motorcycle against her will: she flies on the way she was going, tumbles, and gets up where she comes to rest.
func thrown_off(way: Vector3, hurt: float) -> void:
	var old := car
	if old == null:
		return
	var seat := global_transform
	_let_go_of(old)
	place(seat)
	_thrown = 0.0
	_lain = 0.0
	_up_again = -1.0
	_model.go_limp((way + Vector3.UP * minf(way.length() * 0.12, 2.0)).limit_length(THROWN_FASTEST))
	_model.ragdoll.spare(old)
	rig.limp = _model.ragdoll
	AudioDirector.play_at(&"land", global_position, 4.0)
	exited_car.emit(old)
	if hurt > 0.0:
		take_damage(DamageInfo.make(hurt, &"fall", global_position, Vector3.UP, null))


## The body leads and she stays where she came off, out of everyone's way, until it has come to rest.
func _tumble(delta: float) -> void:
	_thrown += delta
	velocity = Vector3.ZERO
	aiming = false
	rig.aiming = false
	if _up_again >= 0.0:
		_up_again += delta
		if _up_again >= LAID and _up_again - delta < LAID:
			_model.stand_up()
			_act(&"LayToIdle", 1.25, 1.2)
		elif _up_again > LAID + 0.1 and _action <= 0.0:
			_end_tumble()
			_model.wear_helmet(false)
			_model.move(0.0)
		return
	var limp := _model.ragdoll
	if limp == null:
		_end_tumble()
		return
	var hips := limp.position_now()
	if Sea.is_swimming(hips.y - 0.3 - Sea.level(hips.x, hips.z), false):
		_come_to(Transform3D(Basis(Vector3.UP, global_rotation.y), Vector3(hips.x, Sea.level(hips.x, hips.z) - 1.2, hips.z)))
		_model.stand_up()
		_model.wear_helmet(false)
		_end_tumble()
		return
	_lain = _lain + delta if limp.pace() < 0.7 else 0.0  # for a while, or the top of a bounce would count
	if _thrown > THROWN_LONGEST or _thrown > THROWN_FIRST and _lain > 0.3:
		limp.rest()
	if _model.is_still():
		var was := _model.skeleton.global_transform
		_come_to(_where_she_lies(hips, limp.lies_towards()))
		_model.lay_out(LAID, was)
		_up_again = 0.0


## `place` ends a tumble, as whoever else moves her wants her on her feet. This one move belongs to it.
func _come_to(at: Transform3D) -> void:
	var since := _thrown
	_thrown = -1.0
	place(at)
	_thrown = since
	rig.limp = null


func _end_tumble() -> void:
	_thrown = -1.0
	_up_again = -1.0
	_action = 0.0
	rig.limp = null
	if car == null:
		_settling = maxi(_settling, 1)


## On the ground under her hips, or as near to there as she has room to stand.
func _where_she_lies(hips: Vector3, feet: Vector3) -> Transform3D:
	var space := get_world_3d().direct_space_state
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = _capsule
	room.collision_mask = 0b101
	room.exclude = [get_rid()]
	var facing := Basis.looking_at(feet, Vector3.UP)
	for out: float in [0.0, 0.5, 1.0, 1.6, 2.4]:
		for turn in 8 if out > 0.0 else 1:
			var over := hips + feet * 0.23 + Vector3.FORWARD.rotated(Vector3.UP, turn * TAU / 8.0) * out + Vector3.UP * 0.9
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * 4.0, 0b101, [get_rid()]))
			if hit.is_empty() or hit.normal.y < 0.6 or hit.collider is Bike:
				continue
			room.transform = Transform3D(Basis.IDENTITY, hit.position + Vector3.UP * (_capsule.height * 0.5 + 0.12))
			if space.intersect_shape(room, 1).is_empty():
				return Transform3D(facing, hit.position + Vector3.UP * 0.03)
	return Transform3D(facing, global_position + Vector3.UP * 0.1)


## Moves her somewhere at once. A solid body moved in one tick counts as extremely fast and would fling
## whatever it touches, so she stays intangible until the move has settled.
func place(at: Transform3D) -> void:
	if is_thrown():
		if _model.ragdoll or _up_again >= 0.0:
			_model.stand_up()
			_model.wear_helmet(false)
		_end_tumble()
	_seated = &""
	cover = null
	ladder = null
	if is_instance_valid(_climb_pose):
		_climb_pose.queue_free()
		_climb_pose = null
	_climb_to = Vector3.INF
	_collider.disabled = true
	_settling = 3
	global_transform = at
	velocity = Vector3.ZERO
	reset_physics_interpolation()


## Moves her along with the floor she stands on, once a tick. She stays upright, and it does not count as speed of her own.
func carry(by: Transform3D) -> void:
	var turned := by.basis.get_euler().y
	global_transform = Transform3D(Basis(Vector3.UP, turned) * global_basis, by * global_position)
	velocity = velocity.rotated(Vector3.UP, turned)
	if is_seated():
		_stood = Transform3D(Basis(Vector3.UP, turned) * _stood.basis, by * _stood.origin)
	if cover:
		_leave_cover()
	if _climb_to.is_finite():
		_climb_from = by * _climb_from
		_climb_to = by * _climb_to


## Driver's side first, then passenger side, then the roof, whichever has room to stand.
func _exit_spot(from: Car) -> Vector3:
	if from is Boat:
		return (from as Boat).way_ashore(_capsule)
	var side := from.body_size.x * 0.5 + 0.75
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _capsule
	query.collision_mask = 0b101
	query.exclude = [from.get_rid(), get_rid()]
	var along := from.spec.seat.z if from is Aircraft else 0.1
	if from.spec.get_in != Vector3.ZERO:
		along = from.spec.get_in.z
	for local: Vector3 in [Vector3(-side, 0.35, along), Vector3(side, 0.35, along)]:
		var spot := from.global_transform * local
		query.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP * 0.92)
		if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			return spot
	return from.global_position + Vector3.UP * maxf(1.7, from.body_size.y + 0.05)


func _drive(delta: float) -> void:
	if car is Aircraft:
		var craft := car as Aircraft
		craft.read_controls()
		craft.look_at_point = _seen_from_above() if craft.searchlight else Vector3.INF
		_sit()
		return
	car.throttle = Input.get_action_strength("accelerate")
	car.brake = Input.get_action_strength("brake")
	car.handbrake = Input.is_action_pressed("handbrake")
	car.boost = Input.is_action_pressed("rocket")
	var wish := Input.get_axis("move_left", "move_right")
	car.steer = wish if car is Boat or car is Bike else _hands.turn(car, wish, delta)
	_sit()


func _sit() -> void:
	global_transform = car.seat_transform()
