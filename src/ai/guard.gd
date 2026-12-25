class_name Guard
extends Constable
## A hired guard. Fights like an armed constable, but answers to nobody and ignores the heat level.
## With a hand weapon he closes in and swings instead, and a blow puts him off his own.

const STRIKE_RANGE := 1.75
const STRIKE_DAMAGE := 12.0
const WIND_UP := 0.42  # long enough to see it coming and step back
const STAGGER := 0.7

var _swing := -1.0  # seconds until a raised arm lands, or below 0
var _rest := 0.0


func _ready() -> void:
	var own := Heat.new()
	own.level = 3
	add_child(own)
	own.last_seen = suspect.global_position
	heat = own
	super()
	remove_from_group("police")
	add_to_group("guards")
	health.maximum = 75.0
	health.current = 75.0
	if weapon.is_melee():
		weapon.damage = STRIKE_DAMAGE
		_rest = rng.randf_range(0.0, 0.8)
		if model:
			_in_hand = WeaponModel.give(model, weapon.id)


func take_damage(info: DamageInfo) -> void:
	super(info)
	if weapon.is_melee() and info.kind == &"blunt":
		_swing = -1.0
		_rest = maxf(_rest, STAGGER)


func _chase(delta: float) -> void:
	if SchoolRule.holds_back(self, suspect):  # nobody follows her through the school gates to fight
		_swing = -1.0
		_reset_aim()
		_move(Vector3.INF, 0.0, delta)
		return
	if not weapon.is_melee():
		super(delta)
		return
	var offset := _flat(suspect.global_position - global_position)
	_rest -= delta
	if _swing >= 0.0:
		_move(Vector3.INF, 0.0, delta)
		_face(offset, delta)
		_swing -= delta
		if _swing < 0.0:
			_strike()
		return
	_move(suspect.global_position if offset.length() > STRIKE_RANGE * 0.75 else Vector3.INF, RUN * 0.9, delta)
	_face(offset, delta)
	if offset.length() < STRIKE_RANGE and _rest <= 0.0:
		_swing = WIND_UP
		if model:
			if weapon.id == &"wrench":
				model.restart(&"TreeChopping", 0.12, 0.36 / WIND_UP)  # comes down just as the blow lands
			else:
				model.restart(&"Punch_Cross", 0.12)


func _strike() -> void:
	_rest = rng.randf_range(0.9, 1.7)
	var from := global_position + Vector3.UP * 1.3
	AudioDirector.play_at(&"swing", from)
	for trace in Ballistics.fire(weapon, get_world_3d().direct_space_state, from, -global_basis.z, self, rng, 1.0, [get_rid()]):
		if trace.collider == suspect:
			AudioDirector.play_at(&"punch_heavy", trace.to)
