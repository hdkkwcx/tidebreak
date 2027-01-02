class_name Trawler
extends Boat
## The fishing boat Marthe Elin. With her crew at the wheel she keeps to the place the service gives her; without them she handles like any
## boat, only slowly. Her deck is a floor: whoever stands on it is carried by the service, not by friction.

const PULL := 0.9  # metres per second squared at most, towards where she should be
const DECK := 3.20  # above the keel
const FLOOR := 4.20  # of the wheelhouse
const RAIL := Vector2(2.9, 9.5)  # half her width and length
const REACH_OF_WHEEL := 1.7
const FOAMS_AT := 4.2  # metres per second, her pace on the way out
const FOAM_LASTS := 16.0  # seconds
const BLOCKS: Array[Vector3] = [Vector3(-1.70, 7.05, 8.35), Vector3(1.70, 7.05, 8.35)]  # where the warps leave the gallows

## Set by the service while the crew has the wheel.
var crewed := false
var goal := Transform3D.IDENTITY
var pace := Vector3.ZERO
var swing := 0.0  # radians per second the course turns

var _boards: Node3D
var _catch: Node3D
var _warps: Array[MeshInstance3D] = []


func _init() -> void:
	super()


func _ready() -> void:
	super()
	add_to_group("trawlers")
	collision_mask &= ~(1 << 1)  # people stand on her and stop at her side, but their weight does not push 48 tonnes about
	_boards = model.get_node_or_null("Boards")
	_catch = model.get_node_or_null("Catch")
	for i in 2:
		var warp := MeshInstance3D.new()
		var line := CylinderMesh.new()
		line.top_radius = 0.022
		line.bottom_radius = 0.022
		line.height = 1.0
		line.radial_segments = 5
		line.rings = 1
		var look := StandardMaterial3D.new()
		look.albedo_color = Color(0.17, 0.17, 0.17)
		look.metallic = 0.4
		look.roughness = 0.6
		line.material = look
		warp.mesh = line
		warp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(warp)
		_warps.append(warp)
	show_gear(false, false)


## The net in the sea behind her, or full at the gallows, or on its drum.
func show_gear(towing: bool, hauling: bool) -> void:
	if _boards:
		_boards.visible = not towing
	if _catch:
		_catch.visible = hauling
	for i in _warps.size():
		_warps[i].visible = towing
		if towing:
			var from := BLOCKS[i]
			var to := Vector3(signf(from.x) * 4.6, spec.draft - 0.4, 39.0)
			var way := to - from
			_warps[i].transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())).scaled_local(Vector3(1, way.length(), 1)), (from + to) * 0.5)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	super(state)
	if crewed and not wrecked:
		_keep_course(state)


func _keep_course(state: PhysicsDirectBodyState3D) -> void:
	var off := goal.origin - state.transform.origin
	var v := pace - state.linear_velocity
	off.y = 0.0
	v.y = 0.0
	state.apply_central_force((off.limit_length(4.0) * 0.5 + v * 1.1).limit_length(PULL) * mass)
	var turn := (-state.transform.basis.z).signed_angle_to(-goal.basis.z, Vector3.UP)
	var inertia := mass * (body_size.z ** 2 + body_size.x ** 2) / 12.0
	state.apply_torque(Vector3.UP * (clampf(turn, -0.5, 0.5) * 0.7 + (swing - state.angular_velocity.y) * 1.8 + swing * spec.helm * wet) * inertia)


## So heavy a hull pushes up white water long before it is fast.
func _foams_at() -> float:
	return FOAMS_AT


func _foam_lasts() -> float:
	return FOAM_LASTS


## Newtons of drag at a speed, as a share of what her engine has.
func throttle_for(metres_per_second: float) -> float:
	return clampf((metres_per_second * spec.hull_drag.x + metres_per_second ** 2 * spec.hull_drag.y) / spec.max_drive_force, 0.0, 1.0)


## Whether someone at this place in the world is over her deck, up to a jump high.
func over_deck(at: Vector3) -> bool:
	var p := global_transform.affine_inverse() * at
	return absf(p.x) < RAIL.x and absf(p.z) < RAIL.y and p.y > DECK - 0.4 and p.y < 9.0


func at_wheel(at: Vector3) -> bool:
	return at.distance_to(global_transform * Vector3(spec.seat.x, FLOOR, spec.seat.z)) < REACH_OF_WHEEL


## A place to stand just inside her rail for somebody coming over it from the water side, or INF if she is out of reach.
func deck_beside(from: Vector3, reach: float) -> Vector3:
	var p := global_transform.affine_inverse() * from
	if absf(p.x) > RAIL.x + reach or p.z < 0.0 or p.z > RAIL.y + reach:
		return Vector3.INF
	return global_transform * Vector3(signf(p.x) * 1.5, DECK + 0.05, clampf(p.z, 5.2, 5.5))


## Leaving the wheel does not mean leaving the ship.
func way_ashore(_body: Shape3D) -> Vector3:
	return global_transform * Vector3(0, FLOOR + 0.05, -2.05)


## The one within reach of a small boat's side, for stepping across.
static func alongside(boat: Boat) -> Vector3:
	for node in boat.get_tree().get_nodes_in_group("trawlers"):
		if node != boat and not node.is_queued_for_deletion():
			var spot := (node as Trawler).deck_beside(boat.global_position, boat.body_size.x * 0.5 + 2.2)
			if spot.is_finite():
				return spot
	return Vector3.INF
