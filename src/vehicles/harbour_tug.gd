class_name HarbourTug
extends Boat
## A tug of Tarrowmouth: three hundred tonnes, slow, and strong enough to move what cannot move itself. Ines steers it like any boat; `hook` makes fast
## whatever lies near enough, and the hawser pulls both ways.

const HOOK := Vector3(0, 5.30, 3.35)
const LINE := 32.0  # metres of hawser
const THROW := 12.0  # further than its length a line cannot be passed across
const STIFF := 300000.0  # newtons for each metre of stretch
const TIRES := 220000.0  # and for each metre per second of it
const PARTS_AT := 2.2e6  # newtons
const DECK := 4.10  # above the keel
const BOAT_DECK := 6.70  # the roof of the house, as high as a quay
const QUAYS := Vector2(1.5, 4.9)  # heights above the sea at which one can step across

signal parted  ## The line broke.

var towed: RigidBody3D
var strain := 0.0  ## Newtons on the hawser.

var _line: TowLine


func _init() -> void:
	super()


func _ready() -> void:
	super()
	add_to_group("tugs")
	collision_mask &= ~(1 << 1)
	_line = TowLine.new()
	add_child(_line)


## Makes something fast to the hook. It is pulled at its `tow_point(from)`, if it has one, or else at its middle. False if it is out of reach.
func hook(node: Node3D) -> bool:
	if node == self or not node is RigidBody3D or wrecked:
		return false
	if (global_transform * HOOK).distance_to(_held_at(node)) > LINE + THROW:
		return false
	towed = node
	if towed.has_method(&"cast_off"):
		towed.call(&"cast_off")
	cast_off()
	sleeping = false
	towed.sleeping = false
	return true


func unhook() -> void:
	towed = null
	strain = 0.0
	if _line:
		_line.visible = false


func is_towing() -> bool:
	return is_instance_valid(towed) and not towed.is_queued_for_deletion()


func _held_at(node: Node3D, xf := Transform3D.IDENTITY) -> Vector3:
	var at := node.global_transform if xf == Transform3D.IDENTITY else xf
	return at * (node.call(&"tow_point", at.affine_inverse() * (global_transform * HOOK)) as Vector3) if node.has_method(&"tow_point") else at.origin


func _physics_process(_delta: float) -> void:
	if towed == null:
		return
	if not is_towing() or wrecked:
		unhook()
		return
	var from := global_transform * HOOK
	var to := _held_at(towed)
	var way := to - from
	var apart := way.length()
	strain = 0.0
	if apart > LINE:
		way /= apart
		var opening := (towed.linear_velocity + towed.angular_velocity.cross(to - towed.global_transform * towed.center_of_mass)
			- linear_velocity - angular_velocity.cross(from - global_transform * center_of_mass)).dot(way)
		strain = maxf((apart - LINE) * STIFF + opening * TIRES, 0.0)
		if strain > PARTS_AT:
			unhook()
			parted.emit()
			return
		# Low on the hull, as the hook lies low in a real tug: she heels to the pull but does not lie down.
		apply_force(way * strain, global_basis * Vector3(HOOK.x, center_of_mass.y + 0.5, HOOK.z))
		towed.apply_force(-way * strain, to - towed.global_position)


func _process(delta: float) -> void:
	super(delta)
	if is_towing():
		_line.draw(get_global_transform_interpolated() * HOOK, _held_at(towed, towed.get_global_transform_interpolated()), LINE)


## How far somebody is from getting in: aboard, on the quay beside her, or in a boat or the water at her side. INF out of reach.
func reach_from(at: Vector3) -> float:
	var p := global_transform.affine_inverse() * at
	var side := absf(p.x) - body_size.x * 0.5
	var end := absf(p.z) - body_size.z * 0.5
	if p.y < 1.0 or p.y > 10.0 or end > 0.0:
		return INF
	return 1.0 if side < 0.0 else side if side < 3.3 else INF


## Onto a quay or a jetty beside her, or else onto her own boat deck.
func way_ashore(body: Shape3D) -> Vector3:
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = 0b101
	query.exclude = [get_rid()]
	if driver is CollisionObject3D:
		query.exclude = [get_rid(), (driver as CollisionObject3D).get_rid()]
	for out: float in [1.0, 1.7, 2.4, 3.1]:
		for along: float in [-3.0, -1.0, 1.0, -5.0, 3.0, 6.0]:
			for way: float in [-1.0, 1.0]:
				var over := global_transform * Vector3(way * (body_size.x * 0.5 + out), 0.0, along)
				over.y = QUAYS.y + 0.8
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(over, Vector3(over.x, QUAYS.x - 0.5, over.z), 1, query.exclude))
				if hit.is_empty() or hit.normal.y < 0.6 or hit.position.y > QUAYS.y:
					continue
				query.transform = Transform3D(Basis.IDENTITY, hit.position + Vector3.UP * 1.05)
				if space.intersect_shape(query, 1).is_empty():
					return hit.position + Vector3.UP * 0.08
	return global_transform * Vector3(0, BOAT_DECK + 0.08, -0.55)


func exit_position() -> Vector3:
	return global_transform * Vector3(0, BOAT_DECK + 0.08, -0.55)
