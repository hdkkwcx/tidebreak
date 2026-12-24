class_name DamageInfo
extends RefCounted
## Passed to take_damage(info) on anything that can be hurt.

var amount := 0.0
var kind := &"blunt"  # blunt, bullet, vehicle, fall, fire
var position := Vector3.ZERO
var direction := Vector3.ZERO
var attacker: Node3D


static func make(damage: float, type: StringName, at: Vector3, towards: Vector3, by: Node3D = null) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = damage
	info.kind = type
	info.position = at
	info.direction = towards
	info.attacker = by
	return info
