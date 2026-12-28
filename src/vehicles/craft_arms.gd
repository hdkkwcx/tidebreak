class_name CraftArms
extends Node3D
## What is bolted to the sides of a light helicopter in her own hangar: a gun in one pod, a few unguided rockets in the other. It hangs on its
## machine and reads `Aircraft.guns` and `Aircraft.launches`. They hurt whatever can be hurt, through the same damage as all other weapons, and
## no building. It keeps shut over the school, during jobs, races and shifts, and whoever hears it over a town calls everybody there is.

const SLOT := &"arms"
const FITTED := &"pods"
const STOWED := &"stowed"  ## Paid for, and lying in the hangar.
const PRICE := 65000
const ROUNDS := 360
const ROCKETS := 8
const ROUND_PRICE := 3
const ROCKET_PRICE := 450
const CONE := 20.0  ## Degrees round the nose within which both can be pointed. Once off, nothing steers a rocket.
const REACH := 330.0
const GAP := 0.55  # seconds between two rockets
const SCHOOL := 45.0  # metres round the campus where it stays shut
const TOWN := 90.0  # so near a road there are people about

static var _steel: StandardMaterial3D
static var _dark: StandardMaterial3D
static var _glow: StandardMaterial3D

var craft: Aircraft
var rounds := 0
var rockets := 0
var aim_point := Vector3.INF  ## Where the gun points now.
var shut := ""  ## Why it does not fire, or "".

var _gun := Weapon.new()
var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _look := 0.0
var _side := 1.0


## True for a machine that has them on.
static func on(kept: Dictionary) -> bool:
	return kept.get(SLOT, &"") == FITTED


static func fits(kind: CarSpec) -> bool:
	return kind is AircraftSpec and (kind as AircraftSpec).slots.has(SLOT)


## Hangs the pods on a model, or takes them off.
static func dress(model: Node3D, kind: AircraftSpec, fitted: bool) -> void:
	var there := model.get_node_or_null(^"Pods")
	if fitted == (there != null):
		return
	if there:
		model.remove_child(there)
		there.queue_free()
		return
	if _steel == null:
		_steel = _look_of(Color(0.13, 0.15, 0.14), 0.55, 0.4)
		_dark = _look_of(Color(0.03, 0.03, 0.035), 0.6, 0.3)
		_glow = _look_of(Color(0.62, 0.30, 0.10), 0.5, 0.0)
	var pods := Node3D.new()
	pods.name = "Pods"
	for left: bool in [true, false]:
		var at := kind.point(&"hang_left" if left else &"hang_right")
		var out := -1.0 if left else 1.0
		_part(pods, _box(Vector3(0.52, 0.06, 0.34)), at + Vector3(-out * 0.24, 0.24, 0.0), _steel)
		_part(pods, _box(Vector3(0.05, 0.16, 0.30)), at + Vector3(0, 0.16, 0.0), _steel)
		if left:  # the gun: a long box with three barrels
			_part(pods, _box(Vector3(0.26, 0.28, 1.10)), at + Vector3(0, -0.04, 0.10), _steel)
			_part(pods, _tube(0.13, 0.11, 0.30), at + Vector3(0, -0.04, -0.58), _steel, true)
			for k in 3:
				var turn := TAU * k / 3.0
				_part(pods, _tube(0.024, 0.024, 0.62), at + Vector3(cos(turn) * 0.05, -0.04 + sin(turn) * 0.05, -0.92), _dark, true)
			_part(pods, _tube(0.075, 0.075, 0.05), at + Vector3(0, -0.04, -1.06), _dark, true)
		else:  # the rockets: seven tubes and one in the middle, in a drum
			_part(pods, _tube(0.20, 0.20, 1.30), at + Vector3(0, -0.06, 0.0), _steel, true)
			_part(pods, _tube(0.12, 0.20, 0.22), at + Vector3(0, -0.06, 0.76), _steel, true)
			for k in ROCKETS:
				var off := Vector3.ZERO if k == ROCKETS - 1 else Vector3(cos(TAU * k / 7.0), sin(TAU * k / 7.0), 0.0) * 0.128
				_part(pods, _tube(0.046, 0.046, 0.03), at + Vector3(0, -0.06, -0.655) + off, _dark, true)
				var tip := _part(pods, _tube(0.0, 0.030, 0.07), at + Vector3(0, -0.06, -0.665) + off, _glow, true)
				tip.name = "Tip%d" % k
	model.add_child(pods)


static func _look_of(colour: Color, rough: float, metal: float) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.albedo_color = colour
	look.roughness = rough
	look.metallic = metal
	return look


static func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


## `front` and `back` are its radii.
static func _tube(front: float, back: float, long: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = front
	mesh.bottom_radius = back
	mesh.height = long
	mesh.radial_segments = 16
	mesh.rings = 1
	return mesh


static func _part(on_what: Node3D, mesh: Mesh, at: Vector3, look: Material, lies := false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = look
	part.position = at
	if lies:
		part.rotation.x = -PI * 0.5  # its top to the front
	part.visibility_range_end = 220.0
	on_what.add_child(part)
	return part


func _ready() -> void:
	craft = get_parent() as Aircraft
	_gun.id = &"rifle"  # sounds and flashes like one
	_gun.title = "Pod gun"
	_gun.damage = 30.0
	_gun.interval = 0.075
	_gun.magazine = ROUNDS
	_gun.reach = REACH
	_gun.falloff_start = 160.0
	_gun.spread = 0.007
	_gun.bloom = 0.0012
	_gun.noise = 220.0
	_show_tips()


func _show_tips() -> void:
	for k in ROCKETS:
		var tip := craft.model.get_node_or_null(NodePath("Pods/Tip%d" % k)) as Node3D
		if tip:
			tip.visible = k < rockets


func load_up(with_rounds: int, with_rockets: int) -> void:
	rounds = clampi(with_rounds, 0, ROUNDS)
	rockets = clampi(with_rockets, 0, ROCKETS)
	if is_node_ready():
		_show_tips()


func _game() -> Game:
	return craft.driver.get_parent() as Game if craft.driver is Player else null


## Why nothing may be fired from here at that place, or "".
func refusal(game: Game, target: Vector3) -> String:
	if SchoolRule.covers(craft.ground, SCHOOL) or SchoolRule.covers(craft.global_position * Vector3(1, 0, 1) + Vector3.UP * craft.ground.y, SCHOOL) or SchoolRule.covers(target, SCHOOL):
		return "Not near the school"
	if game.director.mission or game.races.running != &"" or game.town.shift or game.town.drive:
		return "The pods stay shut on a job"
	return ""


func _physics_process(delta: float) -> void:
	_gun.tick(delta)
	_wait -= delta
	var game := _game()
	if game == null or craft.wrecked or craft.flooded > 1.0:
		aim_point = Vector3.INF
		return
	_look -= delta
	if _look <= 0.0 or craft.guns or craft.launches:
		_look = 0.1
		aim_point = _find(game.player.rig.global_transform)
		shut = refusal(game, aim_point)
	if craft.grounded_wheels > 0 or not craft.is_ready():
		craft.launches = false
		return
	if craft.guns and rounds > 0 and shut == "":
		_fire_gun(game)
	if craft.launches:
		craft.launches = false
		if rockets > 0 and _wait <= 0.0 and refusal(game, _find(game.player.rig.global_transform)) == "":
			_wait = GAP
			_fire_rocket(game)


## What lies in the middle of her view, as far as the pods turn that way.
func _find(eye: Transform3D) -> Vector3:
	var sight := -eye.basis.z
	var past := eye.origin + sight * eye.origin.distance_to(craft.global_position)  # not what is between her and the machine
	var seen := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(past, past + sight * REACH, Ballistics.MASK, [craft.get_rid()]))
	var from := _muzzle(true)
	var way := _way((past + sight * REACH if seen.is_empty() else seen.position as Vector3) - from)
	var query := PhysicsRayQueryParameters3D.create(from, from + way * REACH, Ballistics.MASK, [craft.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return query.to if hit.is_empty() else hit.position


func _way(wish: Vector3) -> Vector3:
	var nose := -craft.global_basis.z
	var off := nose.angle_to(wish)
	var most := deg_to_rad(CONE)
	return wish.normalized() if off <= most else nose.slerp(wish.normalized(), most / off)


func _muzzle(gun: bool) -> Vector3:
	return craft.to_global(craft.flight().point(&"hang_left" if gun else &"hang_right") + (Vector3(0, -0.04, -1.3) if gun else Vector3(0, -0.06, -0.9)))


func _fire_gun(game: Game) -> void:
	_gun.loaded = rounds
	if not _gun.try_fire():
		return
	rounds -= 1
	var from := _muzzle(true)
	var traces := Ballistics.fire(_gun, get_world_3d().direct_space_state, from, aim_point - from, game.player, _rng, 1.0, [craft.get_rid(), game.player.get_rid()])
	Events.shot_fired.emit(from, traces, _gun.id)
	Events.noise_made.emit(from, _gun.noise, game.player)
	game._on_shot(traces)
	game.hud._on_shot(traces)
	_raise_hell(game, 4)


func _fire_rocket(game: Game) -> void:
	rockets -= 1
	_show_tips()
	var from := _muzzle(false)
	var way := _way(_find(game.player.rig.global_transform) - from)
	var rocket := CraftRocket.new()
	rocket.velocity = craft.linear_velocity + way * CraftRocket.PACE
	rocket.shooter = game.player
	rocket.spared = [craft.get_rid(), game.player.get_rid()]
	craft.get_parent().add_child(rocket)
	rocket.global_position = from
	rocket.look_at(from + way, Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT)
	rocket.reset_physics_interpolation()
	AudioDirector.play_at(&"rocket_light", from, 4.0, 1.25)
	Events.noise_made.emit(from, 200.0, game.player)
	_raise_hell(game, 5)


## Over a town nobody needs to be asked who that was. On Sollen it is the garrison's affair, and out at sea nobody hears.
func _raise_hell(game: Game, level: int) -> void:
	var at := craft.global_position
	if game.field and (SollenMap.off_shore(at) < 250.0 or SollenMap.off_shore(aim_point) <= 0.0):
		game.field.garrison.sound_alarm()
		return
	if near_people(game, aim_point) or not craft.over_water and near_people(game, craft.ground):  # from the fields into a town counts too
		game.heat.raise_to(level, craft.ground)
		game.heat.spotted(craft.ground)


static func near_people(game: Game, at: Vector3) -> bool:
	return not game.graph.roads_near(at, TOWN).is_empty()
