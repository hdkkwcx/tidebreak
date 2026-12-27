class_name ChasePilot
extends Node
## Flies its parent helicopter after her with a gunner at the door. It writes the same four controls as the player's hands.
## It follows her out to sea for a while and then turns back; it lands where it came from.

const SIGHT := 260.0
const NIGHT_SIGHT := 170.0
const APART := 42.0  # metres it keeps from her
const OVER := 20.0  # and above her
const LOWEST := 34.0  # metres above the sea over the base, for the hangars and the tower
const LOWEST_AT_SEA := 16.0
const TURNS_BACK := 750.0  # metres off the shore
const SHOT_RANGE := 95.0
const DAMAGE := 8.0
const EASE := 2.2  # metres per second squared it reckons with when it slows down
const PACE := 0.86  # of its top speed: hers is a little faster if she keeps her nose down

var garrison: Garrison
var home := Vector3.ZERO
var gunner: CharacterModel
var rng := RandomNumberGenerator.new()
var sees := false

var _craft: Aircraft
var _look_wait := 0.0
var _side := 1.0
var _switch := 9.0
var _gun := Weapon.make(&"rifle")
var _in_hand: WeaponModel
var _burst := 0
var _shot_wait := 3.0
var _aimed := 0.0


func _ready() -> void:
	_craft = get_parent() as Aircraft
	_craft.engine_on = true
	_gun.damage = DAMAGE
	_gun.reserve = 99999
	_side = 1.0 if rng.randf() < 0.5 else -1.0


func _physics_process(delta: float) -> void:
	if _craft.driver != null or _craft.wrecked:
		_craft.engine_on = false
		if gunner:
			gunner.queue_free()
			gunner = null
		_craft.searchlight = false
		queue_free()
		return
	var hunting := garrison.state == Garrison.State.ALARM
	_look(delta, hunting)
	var player := garrison.base.game.player
	var at := _craft.global_position
	var mark := player.global_position if sees else garrison.last_seen
	var pace := Vector3.ZERO
	if sees and player.car:
		pace = player.car.linear_velocity * Vector3(1, 0, 1)
	_craft.searchlight = hunting and garrison.base.island.night > 0.35
	_craft.look_at_point = mark + Vector3.UP if hunting else Vector3.INF
	if not hunting:
		_go_home()
		return
	_switch -= delta
	if _switch < 0.0:
		_switch = rng.randf_range(8.0, 15.0)
		_side = -_side
	var off := (at - mark) * Vector3(1, 0, 1)
	if off.length() < 1.0:
		off = Vector3(1, 0, 0)
	# Round her at a distance, with the door towards her.
	var place := mark + off.normalized().rotated(Vector3.UP, _side * 0.45) * APART
	if SollenMap.off_shore(place) > TURNS_BACK:
		place = at
		pace = Vector3.ZERO
	var low := LOWEST if SollenMap.off_shore(at) < 60.0 else LOWEST_AT_SEA
	fly(place, maxf(mark.y + OVER, low), pace, mark)
	_shoot(delta, player)


## Heads for a place at a height, moving along with whoever it follows, nose towards `face`.
func fly(place: Vector3, height: float, along: Vector3, face: Vector3) -> void:
	var at := _craft.global_position
	var kind := _craft.flight()
	var way := (place - at) * Vector3(1, 0, 1)
	# As fast as it can still stop from: it gathers and loses speed only by leaning.
	var wanted := (way.normalized() * minf(way.length() * 0.45, sqrt(2.0 * EASE * way.length())) + along).limit_length(kind.top_speed * PACE)
	var ahead := (-_craft.global_basis.z * Vector3(1, 0, 1)).normalized()
	var side := ahead.cross(Vector3.UP)
	# Far to go: nose to where it is going. Near: nose to her.
	var nose := wanted if wanted.length() > 16.0 else (face - at) * Vector3(1, 0, 1)
	var turn := ahead.signed_angle_to(nose, Vector3.UP) if nose.length() > 0.5 else 0.0
	_craft.steer = clampf(-turn * 1.4, -1.0, 1.0)
	var forward := wanted.dot(ahead)
	_craft.lean = clampf(forward / kind.top_speed if forward > 0.0 else forward / (kind.top_speed * 0.3), -1.0, 1.0)
	if absf(_craft.lean) < 0.06:
		_craft.lean = signf(_craft.lean) * 0.06
	_craft.slip = clampf(wanted.dot(side) / 13.0, -1.0, 1.0)
	if _craft.clearance < 5.0 and height > at.y + 5.0:  # straight up first
		_craft.lean = 0.0
		_craft.slip = 0.0
	_craft.rise = clampf((height - at.y) * 0.16, -0.8, 1.0)


func _go_home() -> void:
	gunner_rests()
	var at := _craft.global_position
	var gap := Vector2(home.x - at.x, home.z - at.z).length()
	if gap > 5.0:
		fly(home, LOWEST if gap > 12.0 else maxf(home.y + 6.0, at.y - 2.0), Vector3.ZERO, home)
		return
	fly(home, home.y - 8.0, Vector3.ZERO, home + _craft.global_basis.z * -20.0)
	_craft.rise = minf(_craft.rise, -0.5)
	if _craft.grounded_wheels >= 3 or at.y < home.y + 0.4 and not garrison.base.is_solid.call(at):  # far from her there is only a picture of the pad
		_craft.let_go()
		_craft.engine_on = false


func gunner_rests() -> void:
	if gunner:
		gunner.aim(false)


func _look(delta: float, hunting: bool) -> void:
	_look_wait -= delta
	if _look_wait > 0.0:
		return
	_look_wait = 0.25
	var player := garrison.base.game.player
	var from := _craft.global_position
	var to := player.global_position + Vector3.UP
	var reach := lerpf(SIGHT, NIGHT_SIGHT, garrison.base.island.night)
	sees = hunting and not player.health.dead and from.distance_to(to) < reach and SollenMap.off_shore(to) < TURNS_BACK
	if sees:
		sees = _craft.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1, [_craft.get_rid()])).is_empty()


func _shoot(delta: float, player: Player) -> void:
	_shot_wait -= delta
	_gun.tick(delta)
	if gunner == null:
		return
	var seat := gunner.global_position + Vector3.UP * 1.0
	var to := player.global_position + Vector3.UP * (Constable.showing(player) * 0.6) - seat
	var ready := sees and to.length() < SHOT_RANGE
	_aimed = _aimed + delta if ready else 0.0
	if ready:
		if _in_hand == null:
			_in_hand = WeaponModel.give(gunner, _gun.id)
		var local := _craft.global_basis.inverse() * to
		gunner.rotation.y = lerp_angle(gunner.rotation.y, atan2(-local.x, -local.z), 1.0 - exp(-6.0 * delta))
	gunner.aim(ready, atan2(to.y, Vector2(to.x, to.z).length()))
	if not ready or _aimed < 1.0 or _shot_wait > 0.0:
		return
	if _burst <= 0:
		_burst = rng.randi_range(3, 5)
	if _gun.loaded == 0:
		_gun.loaded = _gun.magazine
	if not _gun.try_fire():
		return
	_burst -= 1
	_shot_wait = 0.17 if _burst > 0 else rng.randf_range(2.4, 4.0)
	var theirs := player.car.linear_velocity if player.car else player.velocity
	var miss := 0.026 + to.length() * 0.0005 + (theirs - _craft.linear_velocity).length() * 0.0016
	var from := seat + to.normalized() * 1.2
	var aim := to.normalized() + Vector3(rng.randfn(0, miss), rng.randfn(0, miss), rng.randfn(0, miss))
	var traces := Ballistics.fire(_gun, _craft.get_world_3d().direct_space_state, from, aim, _craft, rng, 1.0, [_craft.get_rid()])
	gunner.fire()
	Events.noise_made.emit(from, _gun.noise, _craft)
	Events.shot_fired.emit(_in_hand.muzzle() if _in_hand else from, traces, _gun.id)
