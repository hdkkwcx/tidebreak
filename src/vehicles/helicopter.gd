class_name Helicopter
extends Aircraft
## Flies on the tilt of its rotor. The pilot asks for a speed, a climb and a turn; it leans as far as that takes, so with hands off
## it slows down and hangs level. All movement comes from the thrust along its mast, which is why it dips its nose to go.

const GRAVITY := 9.8
const HARD := 17.0  ## Metres per second lost at once that tear it apart on the spot.
const BANK := 48.0  ## Degrees it may lean into a bend, more than it does to gather speed.
const KEEL := 0.5  ## How much its flanks bring it round to where the nose points, for each metre per second of slip.
const STRIKE_WAIT := 0.22
const TAIL_LOST := 0.12  ## Share of health below which the tail rotor gives out.

var _main: MeshInstance3D
var _tail: MeshInstance3D
var _disc: MeshInstance3D
var _disc_material: ShaderMaterial
var _angle := randf() * TAU
var _strike := 0.0
var _sway := randf() * 100.0
var _landed := true
var _was := Vector3.ZERO  # its velocity a tick ago


func _ready() -> void:
	super()
	_main = model.extras.get(&"RotorMain")
	_tail = model.extras.get(&"RotorTail")
	for blades in [_main, _tail]:
		if blades:
			blades.visibility_range_end = 900.0  # a helicopter without blades looks wrong from any distance
	_add_disc()


func _add_disc() -> void:
	var kind := flight()
	_disc = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * kind.rotor_radius * 2.0
	_disc.mesh = plane
	_disc_material = disc_look(kind.rotor_blades)
	_disc.material_override = _disc_material
	_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_disc.position = kind.rotor_hub
	_disc.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_disc.visible = false
	add_child(_disc)


static func disc_look(blades: int) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/rotor_disc.gdshader")
	look.render_priority = 1  # or the sea covers it
	look.set_shader_parameter(&"blades", float(blades))
	return look


## The circle of the blades is solid too: flown into a wall, they get there first.
func _add_shapes() -> void:
	super()
	var disc := CylinderShape3D.new()
	disc.radius = flight().rotor_radius * 0.96
	disc.height = 0.12
	var collider := CollisionShape3D.new()
	collider.shape = disc
	collider.position = flight().rotor_hub
	add_child(collider)


func _is_blade(index: int) -> bool:
	var node := shape_owner_get_owner(shape_find_owner(index)) as CollisionShape3D
	return node != null and node.shape is CylinderShape3D


func _fly(state: PhysicsDirectBodyState3D, dt: float) -> void:
	var kind := flight()
	var xf := state.transform
	var up := xf.basis.y
	var velocity := state.linear_velocity
	var spin := state.angular_velocity
	var flat := Vector3(-xf.basis.z.x, 0, -xf.basis.z.z)
	if flat.length() < 0.05:  # nose straight up or down
		flat = Vector3(up.x, 0, up.z) * -signf(-xf.basis.z.y)
	var ahead_way := flat.normalized()
	var side_way := ahead_way.cross(Vector3.UP)
	var ahead := velocity.dot(ahead_way)
	var across := velocity.dot(side_way)
	var burning := damage.burning
	var health_left := health / spec.health
	var lift := smoothstep(0.35, 0.92, spool) * (0.74 if burning else 1.0)

	# Air: a tilt of about 16 degrees holds it at full speed.
	var thick := GRAVITY * tan(deg_to_rad(16.0)) / (kind.top_speed * kind.top_speed)
	var planar := Vector3(velocity.x, 0, velocity.z)
	var drag := planar * planar.length() * thick
	state.apply_central_force(-(drag + Vector3.UP * velocity.y * absf(velocity.y) * 0.012) * mass)
	if lift <= 0.0:
		state.apply_torque(state.inverse_inertia_tensor.inverse() * (-spin * 0.35))
		return

	_landed = grounded_wheels >= 3 and rise <= 0.05 and velocity.length() < 2.5 if not _landed else grounded_wheels > 0 and rise <= 0.05
	var most := GRAVITY * tan(deg_to_rad(kind.lean_limit))
	# At speed it can only turn as fast as the bank and its flanks pull it round, or it would fly on sideways.
	var side_most := GRAVITY * tan(deg_to_rad(BANK)) * clampf(kind.agility + 0.25, 0.0, 1.0)
	var turn := -steer * minf(kind.turn_rate, side_most * 1.6 / maxf(absf(ahead), 1.0))
	var wanted := Vector3.ZERO
	if not _landed:
		var free := absf(lean) < 0.05
		var goal := lean * kind.top_speed * (1.0 if lean > 0.0 else 0.3)
		wanted += ahead_way * clampf((goal - ahead) * (0.35 if free else 0.6), -most, 3.2 if free else most)
		wanted += drag
		var bend := clampf(clampf((slip * 13.0 - across) * 0.9, -most, most) - ahead * turn * 0.7, -side_most, side_most)
		_sway += dt
		var restless := 0.10 + 0.5 * Weather.wetness
		wanted += (ahead_way * sin(_sway * 0.9) + side_way * sin(_sway * 1.3 + 1.0)) * restless
		wanted = wanted.limit_length(most) + side_way * bend
		if absf(slip) < 0.05:
			state.apply_central_force(-side_way * clampf(across * KEEL, -8.0, 8.0) * mass)
	var room := clampf((kind.ceiling - xf.origin.y) * 0.4, -kind.sink, kind.climb)
	var pace := minf(rise * (kind.climb if rise > 0.0 else kind.sink), room)
	# It comes down gently by itself just above the ground, unless it is asked to drop faster.
	if clearance < 6.0 and pace < 0.0:
		pace = maxf(pace, -1.6 - clearance * 1.1)
	var heave := clampf((pace - velocity.y) * 2.2, -6.5, 6.0)
	if _landed:
		heave = -GRAVITY * 0.92
	var thrust := wanted + Vector3.UP * (GRAVITY + heave)
	var push := clampf(thrust.dot(up), 0.0, GRAVITY * 1.9) * lift
	state.apply_central_force(up * push * mass)

	# The tilt follows the thrust that is wanted, and the tail rotor holds or turns the nose.
	var aim := thrust.normalized() if not _landed else Vector3.UP
	var quick := kind.agility * lift
	var off := up.cross(aim)
	if up.dot(aim) < 0.0:
		off = off.normalized()
	var twist := off * 11.0 * quick - (spin - Vector3.UP * spin.dot(Vector3.UP)) * 5.2 * quick
	if _landed:
		twist *= 0.15
		turn = 0.0
	if burning or health_left < TAIL_LOST:  # no tail rotor: it spins against its own blades
		twist += Vector3.UP * (3.4 - spin.y) * 1.1
	else:
		twist += Vector3.UP * (turn - spin.y) * 3.6 * quick * (0.2 if _landed else 1.0)
		if health_left < 0.35 and not _landed:
			twist += Vector3(sin(_sway * 6.1), 0.6 * sin(_sway * 4.3), cos(_sway * 5.2)) * 1.1
	state.apply_torque(state.inverse_inertia_tensor.inverse() * twist)


func _report_impacts(state: PhysicsDirectBodyState3D) -> void:
	var lost := (state.linear_velocity - _was).length()
	_was = state.linear_velocity
	if lost > HARD and state.get_contact_count() > 0 and not wrecked:
		damage.explode.call_deferred()
		return
	_strike = maxf(_strike - state.step, 0.0)
	for i in state.get_contact_count():
		var at := state.get_contact_collider_position(i)
		if spool > 0.3 and not wrecked and _is_blade(state.get_contact_local_shape(i)):
			if _strike <= 0.0:
				_strike = STRIKE_WAIT
				_chip.call_deferred(at, state.get_contact_local_normal(i), state.get_contact_collider_object(i))
	super(state)


## The blades touch something: a loud knock and lost health for as long as it lasts.
func _chip(at: Vector3, normal: Vector3, other: Object) -> void:
	if wrecked:
		return
	struck_wall = false
	impact.emit(4.0 + 3.0 * spool, at)
	damage.hit(3.2 * spool, at, normal, other)
	Events.noise_made.emit(at, 60.0, self)


func _process(delta: float) -> void:
	super(delta)
	if _main == null:
		return
	var turns := flight().rotor_turns * spool
	_angle = wrapf(_angle + turns * TAU * delta, 0.0, TAU)
	var blur := smoothstep(0.35, 0.8, spool)
	_main.rotation.y = _angle
	_main.visible = blur < 0.98
	if _tail:
		_tail.rotation.x = wrapf(_angle * 4.7, 0.0, TAU)
	_disc.visible = blur > 0.01 and not wrecked
	if _disc.visible:
		# Seen at sixty pictures a second, real blades seem to creep round. The drawn ones do so on purpose.
		_disc_material.set_shader_parameter(&"turn", _angle if blur < 0.98 else fmod(Time.get_ticks_msec() * 0.0026, TAU))
		_disc_material.set_shader_parameter(&"blur", blur)
		# The disc tips the way it pulls.
		_disc.rotation = Vector3(-lean * 0.05, 0, -(slip + steer * 0.4) * 0.04)
