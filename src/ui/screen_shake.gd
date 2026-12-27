class_name ScreenShake
extends Node
## Shakes the view when a car hits something, a blast goes off nearby or Ines is struck. Off in the settings for those it troubles.

static var enabled := true

const REACH := 0.055  # metres of travel at full strength
const SETTLE := 2.4  # strength lost each second

var game: Game
var strength := 0.0
var _pad := -1  # the controller last used, or -1 while she plays with keys and mouse

var _time := 0.0


func _ready() -> void:
	game.player.health.hurt.connect(func(info: DamageInfo) -> void: add(clampf(info.amount / 60.0, 0.15, 0.6)))
	game.player.shot.connect(_on_shot)
	game.player.health.hurt.connect(func(info: DamageInfo) -> void: rumble(0.4, clampf(info.amount / 30.0, 0.3, 1.0), 0.2))
	game.player.entered_car.connect(func(car: Car) -> void: car.impact.connect(_on_impact))
	game.player.exited_car.connect(func(car: Car) -> void:
		if car.impact.is_connected(_on_impact):
			car.impact.disconnect(_on_impact))
	Events.noise_made.connect(func(at: Vector3, radius: float, source: Node) -> void:
		if source is Car and radius > 100.0:
			add(clampf(1.2 - at.distance_to(game.player.global_position) / 60.0, 0.0, 1.0)))


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion and absf(event.axis_value) > 0.4:
		_pad = event.device
	elif event is InputEventKey or event is InputEventMouseButton:
		_pad = -1


## Shakes the controller: `light` is the quick motor, `heavy` the slow one.
func rumble(light: float, heavy: float, seconds: float) -> void:
	if enabled and _pad >= 0:
		Input.start_joy_vibration(_pad, clampf(light, 0.0, 1.0), clampf(heavy, 0.0, 1.0), seconds)


func _on_shot(traces: Array[Dictionary]) -> void:
	var weapon := game.player.weapon()
	if weapon.is_melee():
		if traces.any(func(trace: Dictionary) -> bool: return trace.hit):
			rumble(0.3, 0.7, 0.12)
	else:
		rumble(0.35 + weapon.recoil * 8.0, weapon.recoil * 18.0, 0.07 + weapon.recoil * 2.2)


func _on_impact(force: float, _at: Vector3) -> void:
	add(clampf((force - 1.5) / 14.0, 0.0, 0.8))
	if force > 1.5:
		rumble(0.2, clampf(force / 12.0, 0.2, 1.0), 0.18)


func add(amount: float) -> void:
	if enabled:
		strength = minf(strength + amount, 1.0)


func _process(delta: float) -> void:
	var burn := game.player.car.burn if game.player.car else 0.0
	if burn > 0.0 and enabled:
		strength = maxf(strength, burn * 0.42)
		rumble(0.15, burn * 0.5, 0.1)
	if strength <= 0.0:
		return
	_time += delta
	strength = maxf(strength - SETTLE * delta, 0.0) if enabled else 0.0
	var camera := game.player.rig.camera
	var reach := REACH * strength * strength * (4.0 if game.player.car else 1.5)
	camera.h_offset = sin(_time * 47.0) * reach
	camera.v_offset = sin(_time * 61.0 + 1.0) * reach
