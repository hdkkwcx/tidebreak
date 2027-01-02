class_name VehicleDamage
extends Node3D
## Turns knocks and bullets into lost health, dents, hanging panels, cracked glass, smoke, fire and a blast.

const BLAST_RADIUS := 7.5
const BLAST_DAMAGE := 260.0
const STRUCK := 0.55  # health somebody on foot loses for each (m/s)2
const DENTS := 4
const LOOSE := 1
const BURNS := 14.0  # seconds a wreck burns by itself
const BURNS_AWAITED := 150.0  # the same while somebody is coming to put it out
const GONE := 2
const REAR_ENGINES: Array[StringName] = [&"sports", &"supercar"]

var car: Car
var burning := false
## A fire engine is on its way: the wreck goes on burning until it is put out, though not for ever.
var awaited := false
var heat := 1.0  # of the fire. Water brings it down
var kept := false  # by a Blaze, which alone says when it is out

var _dents: Array[Dictionary] = []
var _panel_state: Dictionary[StringName, int] = {}
var _panel_knock: Dictionary[StringName, float] = {}
var _rest: Dictionary[StringName, Transform3D] = {}
var _glass := 0.0
var _soot := 0.0
var _wear := Vector4.INF
var _fuse := 0.0
var _culprit: Node3D
var _smoke: GPUParticles3D
var _fire: GPUParticles3D
var _fire_light: OmniLight3D
var _clock := randf() * 10.0
var _struck: Dictionary[int, int] = {}


func _ready() -> void:
	for id in car.model.panels:
		_panel_state[id] = 0
		_panel_knock[id] = 0.0
		_rest[id] = car.model.panels[id].transform


## A collision of the given strength (metres per second of speed change) at a world position.
func hit(strength: float, at: Vector3, normal: Vector3, other: Object) -> void:
	if other is Car:
		_culprit = other.answerable()
	var local := car.to_local(at)
	# Kerbs and landings scrape the floor without folding the bodywork.
	var from_below := (car.global_basis.inverse() * normal).y > 0.75 and local.y < car.spec.wheel_radius
	dent(local, car.global_basis.inverse() * normal, strength * (0.25 if from_below else 1.0))
	# The sea gives way behind a hull, so a knock costs a boat less.
	lose((strength - 1.2) * (9.0 if from_below else 14.0 if car is Boat else 27.0) * car.spec.frailty)


func take(info: DamageInfo) -> void:
	if info.attacker:
		_culprit = info.attacker
	var local := car.to_local(info.position)
	var push := (car.global_basis.inverse() * info.direction).normalized()
	match info.kind:
		&"bullet":
			dent(local, push, 1.4, 0.16)
			_crack(0.10 * car.spec.frailty if local.y > car.spec.body_size.y * 0.62 else 0.0)
		&"fire":
			pass
		_:
			dent(local, push, clampf(info.amount / 40.0, 1.0, 9.0))
	lose(info.amount * car.spec.frailty)


func lose(amount: float) -> void:
	if car.wrecked or amount <= 0.0 or car.flooded > 1.0:  # nothing burns under water
		return
	car.health = maxf(car.health - amount, 0.0)
	car.damaged.emit(car.health)
	if car.health <= 0.0 and not burning:
		ignite()


## Remembers a hit in car space. The nearest old dent takes it if they overlap; the weakest is dropped when full.
func dent(at: Vector3, push: Vector3, strength: float, size := 0.0) -> void:
	var depth := clampf(strength * 0.022, 0.0, 0.20) * car.spec.frailty
	strength *= car.spec.frailty  # panels, glass and lamps hold out longer in the same measure
	var radius := size if size > 0.0 else clampf(0.30 + strength * 0.045, 0.3, 0.75)
	var found := -1
	for i in _dents.size():
		if _dents[i].at.distance_to(at) < _dents[i].radius * 0.6:
			found = i
	if found >= 0:
		var old := _dents[found]
		old.push = (old.push + push.normalized() * depth * 0.7).limit_length(0.26)
		old.radius = maxf(old.radius, radius)
	elif _dents.size() < DENTS:
		_dents.append({"at": at, "push": push.normalized() * depth, "radius": radius})
	else:
		_dents.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.push.length() < b.push.length())
		if _dents[0].push.length() < depth:
			_dents[0] = {"at": at, "push": push.normalized() * depth, "radius": radius}
	for i in _dents.size():
		var d := _dents[i]
		var letter: String = "abcd"[i]
		car.model.put(StringName("dent_" + letter), Vector4(d.at.x, d.at.y, d.at.z, d.radius))
		car.model.put(StringName("push_" + letter), Vector4(d.push.x, d.push.y, d.push.z, 0))
	if strength > 4.0:
		if at.z < car.spec.wheel_positions[0].z:
			car.lamps.broken_front = true
		elif at.z > car.spec.wheel_positions[2].z:
			car.lamps.broken_rear = true
	if size <= 0.0:
		_crack(maxf(strength - 3.0, 0.0) * 0.09)
		_knock(at, strength)


func _crack(amount: float) -> void:
	if amount <= 0.0:
		return
	_glass = minf(_glass + amount, 1.2)
	car.model.put(&"cracked", _glass)


## Weakens the panel that was struck: first it hangs loose, then it comes away.
func _knock(at: Vector3, strength: float) -> void:
	var best := &""
	var nearest := 1.1
	for id in car.model.panels:
		if _panel_state[id] == GONE:
			continue
		var box := car.model.panels[id].get_aabb()
		box.position += _rest[id].origin
		var distance := at.distance_to(at.clamp(box.position, box.end))
		if distance < nearest:
			nearest = distance
			best = id
	if best == &"" or strength < 2.0:
		return
	_panel_knock[best] += strength
	if _panel_state[best] == 0 and _panel_knock[best] > 5.0:
		_panel_state[best] = LOOSE
	elif _panel_state[best] == LOOSE and _panel_knock[best] > 13.0:
		throw_panel(best, car.global_basis.y * 1.5)


func throw_panel(id: StringName, kick: Vector3) -> void:
	var panel := car.model.panels[id]
	_panel_state[id] = GONE
	var body := RigidBody3D.new()
	body.mass = 14.0
	body.collision_layer = 1 << 3
	body.collision_mask = 0b101  # cars too, or it would count as immovable and stop them dead
	var box := panel.get_aabb()
	var shape := BoxShape3D.new()
	shape.size = box.size.max(Vector3.ONE * 0.06)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = box.get_center()
	body.add_child(collider)
	var at := panel.global_transform.orthonormalized()
	panel.get_parent().remove_child(panel)
	body.add_child(panel)
	panel.transform = Transform3D.IDENTITY
	body.transform = at
	car.get_parent().add_child(body)
	body.global_transform = at
	body.add_collision_exception_with(car)
	car.add_collision_exception_with(body)
	body.reset_physics_interpolation()
	body.linear_velocity = car.linear_velocity * 0.8 + kick
	body.angular_velocity = Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3))
	car.model.panels.erase(id)
	car.model.forget(panel)
	body.get_tree().create_timer(25.0).timeout.connect(body.queue_free)


func panel_state(id: StringName) -> int:
	return _panel_state.get(id, 0)


func _process(delta: float) -> void:
	_clock += delta
	_swing()
	_steam()


func _physics_process(delta: float) -> void:
	if not burning:
		return
	_fuse -= delta
	_soot = maxf(_soot, move_toward(_soot, 0.65, delta * 0.12))
	if _fuse <= 0.0 and not car.wrecked:
		explode()
	elif car.wrecked and not kept and _fuse < -(BURNS_AWAITED if awaited else BURNS):
		_go_out()


func _go_out() -> void:
	burning = false
	awaited = false
	_fire.emitting = false
	_fire_light.queue_free()


## Water on the fire. `share` of 1 puts out the whole of it, and below 0 feeds it.
func douse(share: float) -> void:
	if not burning:
		return
	heat = clampf(heat - share, 0.0, 1.0)
	_fire.amount_ratio = lerpf(0.15, 1.0, heat)
	_fire_light.light_energy = 3.0 * heat
	if heat <= 0.0:
		_go_out()


## Where the flames are, in the world.
func seat_of_fire() -> Vector3:
	return car.to_global(_engine())


## Loose panels flap with the airflow.
func _swing() -> void:
	var wind := clampf(absf(car.speed) / 25.0, 0.0, 1.0)
	for id in car.model.panels:
		if _panel_state[id] != LOOSE:
			continue
		var flap := sin(_clock * (7.0 + 9.0 * wind)) * (0.02 + 0.07 * wind)
		var turn := Vector3.ZERO
		match id:
			&"Hood":
				turn.x = 0.10 + 0.30 * wind + flap
			&"Trunk":
				turn.x = -(0.22 + flap)
			&"DoorL":
				turn.y = -(0.20 + flap * 1.5)
			&"DoorR":
				turn.y = 0.20 + flap * 1.5
			&"BumperF", &"BumperR":
				turn.z = 0.085 + flap * 0.3
				turn.x = 0.05 if id == &"BumperF" else -0.05
		car.model.panels[id].transform = _rest[id] * Transform3D(Basis.from_euler(turn), Vector3.ZERO)


func _steam() -> void:
	var left := car.health / car.spec.health
	if left > 0.38 or (car.wrecked and not burning):
		if _smoke:
			_smoke.emitting = false
		return
	var dark := left < 0.18
	if _smoke == null or _smoke.get_meta("dark") != dark:
		if _smoke:
			_smoke.queue_free()
		_smoke = VehicleFx.engine_smoke(dark)
		_smoke.set_meta("dark", dark)
		_smoke.position = _engine()
		add_child(_smoke)
	_smoke.amount_ratio = clampf(1.1 - left * 2.2, 0.2, 1.0)


func _engine() -> Vector3:
	if car is Aircraft:
		return (car as Aircraft).flight().point(&"engine")
	if car is Bike or car is Trailer:
		return car.spec.centre_of_mass
	var front := car.spec.wheel_positions[0].z
	var rear := car.spec.wheel_positions[2].z
	return Vector3(0, minf(car.spec.body_size.y * 0.66, 1.5), rear * 0.8 if car.spec.id in REAR_ENGINES else front)


func ignite() -> void:
	burning = true
	_fuse = randf_range(5.0, 7.0)
	_fire = VehicleFx.fire(0.45 if car is Bike else 1.0)
	_fire.position = _engine()
	add_child(_fire)
	_fire_light = OmniLight3D.new()
	_fire_light.light_color = Color(1.0, 0.5, 0.18)
	_fire_light.light_energy = 3.0
	_fire_light.omni_range = 8.0
	_fire_light.position = _engine() + Vector3.UP * 0.7
	add_child(_fire_light)
	car.caught_fire.emit()
	Events.car_on_fire.emit(car)


## A wreck in flames, black and without a pane left. By itself this is one that went up before anybody came by.
func burn_down() -> void:
	car.wrecked = true
	car.health = 0.0
	if not burning:
		ignite()
	_fuse = 0.0
	_soot = 1.0
	_glass = 1.2
	car.model.put(&"cracked", _glass)


func explode() -> void:
	if car.wrecked:
		return
	burn_down()
	for id in car.model.panels.keys():
		if randf() < 0.7:
			throw_panel(id, Vector3(randf_range(-4, 4), randf_range(4, 9), randf_range(-4, 4)))
	var centre := car.global_position + Vector3.UP * 0.7
	VehicleFx.explosion(car.get_parent(), centre)
	_blast(centre)
	car.apply_central_impulse(Vector3.UP * car.mass * 4.2)
	car.apply_torque_impulse(car.global_basis * Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * car.mass * 1.6)
	Events.noise_made.emit(centre, 160.0, car)
	car.exploded.emit()


func _blast(centre: Vector3) -> void:
	burst(get_world_3d().direct_space_state, centre, _culprit if is_instance_valid(_culprit) else null, [car.get_rid()], car.driver)


## Throws aside and hurts everything round a place, whoever sits in the middle of it most. Buildings feel nothing.
static func burst(space: PhysicsDirectSpaceState3D, centre: Vector3, by: Node3D, spared: Array[RID], inside: Node3D = null) -> void:
	var sphere := SphereShape3D.new()
	sphere.radius = BLAST_RADIUS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, centre)
	query.collision_mask = 0b1110
	query.exclude = spared
	var reached: Array[Node3D] = []
	for found in space.intersect_shape(query, 64):
		var body := found.collider as Node3D
		if body and body not in reached:
			reached.append(body)
	if inside and inside not in reached:
		reached.append(inside)
	for body in reached:
		var away := body.global_position + Vector3.UP * 0.5 - centre
		var strength := 1.0 if body == inside else clampf(1.15 - away.length() / BLAST_RADIUS, 0.0, 1.0)
		if strength <= 0.0:
			continue
		if body is RigidBody3D:
			body.apply_impulse((away.normalized() + Vector3.UP * 0.6) * minf(body.mass, 1200.0) * 7.0 * strength)
		if body.has_method("take_damage"):
			body.take_damage(DamageInfo.make(BLAST_DAMAGE * strength * (2.2 if body is Car else 1.0), &"fire", centre, away.normalized(), by))


## A person struck by the moving car.
func run_over(person: Node3D, velocity: Vector3) -> void:
	if not is_instance_valid(person) or person == car.answerable() or not person.has_method("take_damage"):
		return
	var pace := velocity.length()
	var now := Time.get_ticks_msec()
	if pace < 3.0 or now - _struck.get(person.get_instance_id(), -1000) < 700:
		return
	_struck[person.get_instance_id()] = now
	person.take_damage(DamageInfo.make(pace * pace * STRUCK, &"vehicle", person.global_position, velocity.normalized(), car.answerable()))


## Roof beacons share a shader slot with soot and dirt.
func show_wear(beacon_a: float, beacon_b: float) -> void:
	var next := Vector4(beacon_a, beacon_b, _soot, car.spec.grime)
	if next != _wear:
		_wear = next
		car.model.put(&"wear", next)
