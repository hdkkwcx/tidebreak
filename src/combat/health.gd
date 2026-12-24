class_name Health
extends Node
## Hit points with armour and slow recovery up to a floor. Add to anything that can be hurt.

signal hurt(info: DamageInfo)
signal died(info: DamageInfo)

@export var maximum := 100.0
@export var recovers_to := 0.5  # share of maximum
@export var recovery_delay := 6.0
@export var recovery_rate := 6.0

var current := 100.0
var armour := 0.0
var dead := false

var _since_hurt := 0.0


func _ready() -> void:
	current = maximum


func take_damage(info: DamageInfo) -> void:
	if dead or info.amount <= 0.0:
		return
	_since_hurt = 0.0
	var amount := info.amount
	if info.kind == &"bullet" or info.kind == &"blunt":
		var absorbed := minf(armour, amount * 0.7)
		armour -= absorbed
		amount -= absorbed
	current = maxf(current - amount, 0.0)
	hurt.emit(info)
	if current <= 0.0:
		dead = true
		died.emit(info)


func heal(amount: float) -> void:
	if not dead:
		current = minf(current + amount, maximum)


func revive() -> void:
	dead = false
	current = maximum
	_since_hurt = 0.0


func _physics_process(delta: float) -> void:
	_since_hurt += delta
	if not dead and _since_hurt > recovery_delay and current < maximum * recovers_to:
		current = minf(current + recovery_rate * delta, maximum * recovers_to)
