class_name Boat
extends Car
## A planing motor boat. It is a Car to everyone who drives, damages, sells or listens to it; only what carries it differs.
## Local y = 0 is the bottom of the keel, and it floats with spec.draft below the water.

const RIGHTING := 7.0
const HEAVE := 4.4  # damping of the bobbing
const REVERSE_SPEED := 4.5
const FEEL: Array[float] = [7.0, 16.0, 28.0, 44.0]  # how far ahead a helmsman looks
const CURRENT_RANGE := 1120.0  # beyond this the sea carries her back

static var _rope: ArrayMesh

var wet := 0.0  ## Share of the hull in the water, 0 in mid-air or ashore.

## True while ropes hold her in place.
var moored := false

var _plane := 0.0
var _fell := 0.0
var _slap_wait := 0.0
var _outboard: Node3D
var _bow: Array[GPUParticles3D] = []
var _splash: GPUParticles3D
var _wash: AudioStreamPlayer3D
var _wash_level := -80.0
var _berth := Transform3D.IDENTITY
var _ropes: Array[Dictionary] = []  # node, cleat in the boat, bollard in the world


func _ready() -> void:
	super()
	add_to_group("boats")
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = 0.0
	tyres.queue_free()
	_outboard = model.get_node_or_null("Outboard")
	if _outboard:
		_outboard.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if DisplayServer.get_name() == "headless":
		return
	var wake := BoatWake.new()
	wake.ship = self
	wake.hull = spec.body_size
	wake.full = _foams_at()
	wake.lasts = _foam_lasts()
	add_child(wake)
	for side: float in [-1.0, 1.0]:
		var spray := VehicleFx.spray(260, 0.2, false, side)
		spray.position = Vector3(side * spec.body_size.x * 0.40, spec.draft + 0.05, -spec.body_size.z * 0.14)
		spray.emitting = false
		add_child(spray)
		_bow.append(spray)
	_splash = VehicleFx.spray(110, spec.body_size.x * 0.5, true)
	_splash.position = Vector3(0, spec.draft, -spec.body_size.z * 0.25)
	add_child(_splash)


## Metres per second at which her wake is at its whitest.
func _foams_at() -> float:
	return 8.0


## Seconds until it is gone.
func _foam_lasts() -> float:
	return BoatWake.LIFE


func _mount_wheels() -> void:
	_mounts = spec.wheel_positions  # the four places that are held up by the water


## Ties her up where she lies: ropes from two cleats to the jetty beside her, if there is one.
func moor() -> void:
	cast_off()
	moored = true
	_berth = Transform3D(Basis(Vector3.UP, global_rotation.y), global_position)
	var near := Berths.nearest(global_position)
	if near.away > 6.0 or DisplayServer.get_name() == "headless":
		return
	var jetty := Berths.frame(near.id)
	var side := signf((global_transform.affine_inverse() * jetty.origin).x) if absf((jetty.affine_inverse() * global_position).x) < 0.1 else signf((global_transform.affine_inverse() * (jetty * Vector3(0, 0, (jetty.affine_inverse() * global_position).z))).x)
	for along: float in [-0.36, 0.40]:
		var cleat := Vector3(side * spec.body_size.x * 0.40, spec.body_size.y + 0.08, spec.body_size.z * along)
		var there := jetty.affine_inverse() * (global_transform * (cleat + Vector3(0, 0, signf(along) * 1.1)))
		var bollard := jetty * Vector3(signf(there.x) * 1.3, Berths.DECK + 0.05, clampf(there.z, 1.0, Berths.JETTIES[near.id].long - 0.3))
		var rope := MeshInstance3D.new()
		rope.mesh = _rope_mesh()
		rope.top_level = true
		rope.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		rope.visibility_range_end = 90.0
		add_child(rope)
		_ropes.append({"node": rope, "cleat": cleat, "bollard": bollard})


func cast_off() -> void:
	moored = false
	for rope in _ropes:
		rope.node.queue_free()
	_ropes.clear()


## A slack line of unit length, hanging between its ends.
static func _rope_mesh() -> ArrayMesh:
	if _rope == null:
		var line := SurfaceTool.new()
		line.begin(Mesh.PRIMITIVE_TRIANGLES)
		const PARTS := 8
		for i in PARTS:
			for corner in 5:
				var quad: Array[Vector3] = []
				for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var t := float(i + step.x) / PARTS
					var angle := TAU * (corner + step.y) / 5.0
					quad.append(Vector3(cos(angle) * 0.014, sin(angle) * 0.014 - 4.0 * t * (1.0 - t) * 0.13, -t))
				for k: int in [0, 1, 2, 0, 2, 3]:
					line.add_vertex(quad[k])
		line.generate_normals()
		_rope = line.commit()
		var look := StandardMaterial3D.new()
		look.albedo_color = Color(0.62, 0.55, 0.40)
		look.roughness = 0.95
		look.cull_mode = BaseMaterial3D.CULL_DISABLED
		_rope.surface_set_material(0, look)
	return _rope


func _draw_ropes() -> void:
	var body := get_global_transform_interpolated()
	for rope in _ropes:
		var from: Vector3 = body * (rope.cleat as Vector3)
		var to: Vector3 = rope.bollard
		var long := from.distance_to(to)
		if long > 0.2:
			(rope.node as Node3D).global_transform = Transform3D(Basis.looking_at(to - from, Vector3.UP).scaled_local(Vector3(1, 1, long)), from)


func afloat() -> bool:
	return wet > 0.05


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	var xf := state.transform
	var forward := -xf.basis.z
	speed = state.linear_velocity.dot(forward)
	steer_angle = move_toward(steer_angle, clampf(steer, -1.0, 1.0) * max_steer, 2.2 * dt)
	_plane = lerpf(_plane, smoothstep(3.5, 11.0, speed), 1.0 - exp(-2.2 * dt))

	var was := wet
	wet = 0.0
	var weight := mass * 9.8 * 0.25
	var sound := maxf(1.0 - flooded / 7.0, 0.0)  # holed boats fill and go down
	var lean := steer_angle / max_steer * _plane * 0.17
	for i in 4:
		var at := xf * _mounts[i]
		# At speed the hull climbs, bow first, and leans into its turns.
		var climb := _plane * (0.24 if i <= FRONT_RIGHT else 0.10) - lean * signf(_mounts[i].x)
		var sunk := clampf((Sea.height(at.x, at.z) - at.y + climb) / spec.draft, 0.0, 2.4)
		if sunk <= 0.0:
			continue
		wet += minf(sunk, 1.0) * 0.25
		var arm := at - xf.origin
		var rising := state.get_velocity_at_local_position(arm).y
		state.apply_force(Vector3.UP * (weight * sunk * sound - rising * mass * 0.25 * HEAVE * minf(sunk, 1.0)), arm)
	_touch_down(state, was, dt)

	var drive := _push(dt)
	var level := Vector3(forward.x, 0.0, forward.z).normalized()
	if wet > 0.0 and level != Vector3.ZERO:
		var screw := xf * Vector3(0, 0.05, spec.body_size.z * 0.5)
		if screw.y < Sea.height(screw.x, screw.z):  # it bites only under water
			var arm := (screw - xf.origin) * 0.45 + Vector3.UP * center_of_mass.y * 0.4
			state.apply_force(level * drive, arm)
		var side := level.cross(Vector3.UP)
		var ahead := state.linear_velocity.dot(level)
		var slip := state.linear_velocity.dot(side)
		var drag := spec.hull_drag
		state.apply_central_force(-level * (ahead * drag.x + ahead * absf(ahead) * drag.y) * wet)
		state.apply_central_force(-side * clampf(slip * 2.7, -11.0, 11.0) * mass * wet)
		# The helm works by the jet of the screw and by the water flowing past.
		var way := clampf(ahead / 4.0 + throttle * 0.55 * (1.0 if ahead > -0.5 else 0.0), -0.7, 1.0)
		var wanted := -steer_angle / max_steer * spec.turn_rate * way * lerpf(1.0, 0.72, smoothstep(10.0, 20.0, ahead))
		var spin := state.angular_velocity
		var inertia := mass * (spec.body_size.z ** 2 + spec.body_size.x ** 2) / 12.0
		state.apply_torque(Vector3.UP * (wanted - spin.y) * inertia * spec.helm * wet)
		var up := xf.basis.y
		if up.y < 0.35:  # knocked over: rolled back up about her length, whichever side is nearer
			state.apply_torque(forward * (-1.0 if xf.basis.x.y > 0.0 else 1.0) * -1.0 * mass * RIGHTING * 3.4)
		else:
			state.apply_torque(up.cross(Vector3.UP) * mass * RIGHTING * wet)
		state.apply_torque(-(spin - Vector3.UP * spin.y) * inertia * 0.55 * wet)
	var v := state.linear_velocity
	state.apply_central_force(-v * v.length() * AIR_DENSITY_HALF * drag_area)
	if moored and not wrecked:
		_hold_fast(state)
	_drift_back(state)
	if wrecked:
		flooded += dt
	_report_impacts(state)


## The pull of the mooring lines, back to her berth and in line with it.
func _hold_fast(state: PhysicsDirectBodyState3D) -> void:
	var off := _berth.origin - state.transform.origin
	off.y = 0.0
	var v := state.linear_velocity
	state.apply_central_force((off.limit_length(3.0) * 1.6 - Vector3(v.x, 0, v.z) * 1.2) * mass)
	var turn := (-state.transform.basis.z).signed_angle_to(-_berth.basis.z, Vector3.UP)
	state.apply_torque(Vector3.UP * (turn * 1.4 - state.angular_velocity.y * 1.2) * mass * body_size.z * 0.8)


## Newtons from the engine, astern when the brake is held.
func _push(dt: float) -> float:
	_reversing = brake > 0.0 and throttle <= 0.0 and speed < 1.0
	if wrecked:
		rpm = move_toward(rpm, 0.0, 4000.0 * dt)
		return 0.0
	var strength := 1.0 - 0.4 * smoothstep(0.35, 0.0, health / spec.health)
	var load := clampf(maxf(throttle, brake * 0.6), 0.0, 1.0)
	# A screw slips, so the revs rise with the throttle first and with the speed after. Out of the water they run away.
	var loose := 0.25 if wet < 0.3 else 0.0
	var share := clampf(load * 0.5 + absf(speed) / 24.0 * 0.5 + load * loose, 0.0, 1.0)
	rpm = lerpf(rpm, lerpf(idle_rpm, redline_rpm, share), 1.0 - exp(-5.0 * dt))
	if brake > 0.0 and throttle <= 0.0:
		return -brake * max_drive_force * 0.55 * clampf(1.0 + speed / REVERSE_SPEED, 0.0, 1.0) * strength
	return clampf(throttle, 0.0, 1.0) * minf(max_drive_force, engine_power / maxf(absf(speed), 1.0)) * strength


## Spray and a slap when the hull comes down on the water.
func _touch_down(state: PhysicsDirectBodyState3D, was: float, dt: float) -> void:
	_slap_wait = maxf(_slap_wait - dt, 0.0)
	_fell = minf(_fell, state.linear_velocity.y) if wet < 0.55 else 0.0 if _slap_wait > 0.0 else _fell
	if _fell < -1.3 and wet >= 0.55 and was < wet:
		_slap.call_deferred(clampf(-_fell / 5.0, 0.0, 1.0))
		_slap_wait = 0.7
		_fell = 0.0


func _slap(hard: float) -> void:
	AudioDirector.play_at(&"boat_slap", global_position, lerpf(-10.0, 2.0, hard))
	if _splash:
		_splash.amount_ratio = lerpf(0.35, 1.0, hard)
		_splash.restart()


func _drift_back(state: PhysicsDirectBodyState3D) -> void:
	var back := Sea.adrift(state.transform.origin.x, state.transform.origin.z, CURRENT_RANGE)
	var out := back.length()
	if out > 0.0:
		state.apply_central_force(back.normalized() * mass * minf(out * 0.12, 9.0))
		if driver and driver.is_in_group("player") and out < 1.0:
			Events.message.emit("The current out here is too strong, even for a boat.", 3.0)


func _process(delta: float) -> void:
	var turn := Basis(Vector3.UP, -steer_angle)
	if _outboard:
		_outboard.basis = turn
	if model.steering:
		var column := Basis(Vector3.RIGHT, deg_to_rad(spec.column))
		model.steering.basis = column * Basis(Vector3.BACK, clampf(-steer_angle * 1.1, -0.6, 0.6)) * column.inverse()
	if not _ropes.is_empty():
		_draw_ropes()
	if _bow.is_empty():
		return
	var pace := smoothstep(3.0, 16.0, speed) * minf(wet * 1.4, 1.0)
	for i in 2:
		# The side she turns toward digs in and throws more.
		var side := -1.0 if i == 0 else 1.0
		_bow[i].emitting = pace > 0.04
		_bow[i].amount_ratio = clampf(pace * (0.75 + 0.5 * side * steer_angle / max_steer), 0.05, 1.0)
	_wash_sound(delta)


func _wash_sound(delta: float) -> void:
	var level := clampf(absf(speed) / 17.0, 0.0, 1.0) * minf(wet * 1.3, 1.0)
	if level < 0.03 and not is_instance_valid(_wash):
		return
	if not is_instance_valid(_wash):
		_wash = AudioDirector.play_on(&"boat_wash", self, -80.0)
		_wash_level = -60.0
	if not is_instance_valid(_wash):
		return
	var wanted := lerpf(-26.0, float(AudioDirector.sound_info(&"boat_wash").volume), level ** 0.6) if level > 0.03 else -60.0
	_wash_level = lerpf(_wash_level, wanted, 1.0 - exp(-6.0 * delta))
	_wash.volume_db = _wash_level
	_wash.pitch_scale = 0.75 + 0.4 * level
	if level <= 0.03 and _wash_level < -50.0:
		_wash.queue_free()
		_wash = null


## Where someone leaving the boat can go: onto a jetty, a quay or a beach within a long step, or else over the side.
func way_ashore(body: Shape3D) -> Vector3:
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = 0b101
	query.exclude = [get_rid()]
	if driver is CollisionObject3D:
		query.exclude = [get_rid(), (driver as CollisionObject3D).get_rid()]
	var deck := Trawler.alongside(self)
	if deck.is_finite():
		return deck
	var side := body_size.x * 0.5
	var highest := CanalQuay.TOP + 0.3 if CanalQuay.has_rungs(global_position) else 2.4
	for out: float in [0.7, 1.3, 1.9]:
		for along: float in [0.0, -1.6, 1.6, -3.0]:
			for way: float in [-1.0, 1.0]:
				var over := global_transform * Vector3(way * (side + out), 0.0, along)
				over.y = highest + 0.8
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * (highest + 1.6), 1, query.exclude))
				if hit.is_empty() or hit.normal.y < 0.6 or hit.position.y > highest or hit.position.y < -0.7:
					continue
				query.transform = Transform3D(Basis.IDENTITY, hit.position + Vector3.UP * 1.05)
				if space.intersect_shape(query, 1).is_empty():
					return hit.position + Vector3.UP * 0.08
	var spot := global_transform * Vector3(-side - 0.7, 0.0, 0.6)
	return Vector3(spot.x, -Sea.FLOAT_DEPTH, spot.z)


## The heading nearest to the wanted one with enough water and nothing standing in it.
func clear_way(wanted: Vector3, shallow := 1.0, ignored: Object = null) -> Vector3:
	var ahead := -global_basis.z
	wanted.y = 0.0
	wanted = wanted.normalized() if wanted.length() > 0.5 else Vector3(ahead.x, 0, ahead.z).normalized()
	var best := wanted
	var most := -INF
	for turn: float in [0.0, 0.3, -0.3, 0.6, -0.6, 1.0, -1.0, 1.5, -1.5, 2.2, -2.2, PI]:
		var way := wanted.rotated(Vector3.UP, turn)
		var worth := clear_water(way, shallow, ignored) - absf(turn) * 0.32 - absf(ahead.signed_angle_to(way, Vector3.UP)) * 0.06
		if worth > most:
			most = worth
			best = way
		if turn == 0.0 and worth > 0.9:
			break
	return best


## How far the way is clear, from 0 to 1 of the distance the boat needs at this speed.
func clear_water(way: Vector3, shallow := 1.0, ignored: Object = null) -> float:
	var at := global_position
	var reach := clampf(speed * 2.4, 16.0, FEEL[-1])
	for i in FEEL.size():
		if FEEL[i] > reach + 0.1:
			break
		if Sea.depth(at.x + way.x * FEEL[i], at.z + way.z * FEEL[i]) < shallow:
			return float(i) / FEEL.size()
	var space := get_world_3d().direct_space_state
	var side := way.cross(Vector3.UP) * body_size.x * 0.75
	var nearest := reach
	for offset: Vector3 in [Vector3.ZERO, side, -side]:
		var from := Vector3(at.x + offset.x, 0.4, at.z + offset.z)  # low enough to find a floating jetty
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * reach, 0b101, [get_rid()]))
		if not hit.is_empty() and (ignored == null or hit.collider != ignored):
			nearest = minf(nearest, from.distance_to(hit.position))
	return nearest / reach


func exit_position() -> Vector3:
	return global_transform * Vector3(-body_size.x * 0.5 - 0.75, 0.0, 0.1)


func wheel_slide(_i: int) -> float:
	return 0.0
