class_name ScreenShake
extends Node
## Shakes the view when a car hits something, a blast goes off nearby or Ines is struck. Off in the settings for those it troubles.

static var enabled := true

const REACH := 0.055  # metres of travel at full strength
const SETTLE := 2.4  # strength lost each second

var game: Game
var strength := 0.0

var _time := 0.0


func _ready() -> void:
	game.player.health.hurt.connect(func(info: DamageInfo) -> void: add(clampf(info.amount / 60.0, 0.15, 0.6)))
	game.player.entered_car.connect(func(car: Car) -> void: car.impact.connect(_on_impact))
	game.player.exited_car.connect(func(car: Car) -> void:
		if car.impact.is_connected(_on_impact):
			car.impact.disconnect(_on_impact))
	Events.noise_made.connect(func(at: Vector3, radius: float, source: Node) -> void:
		if source is Car and radius > 100.0:
			add(clampf(1.2 - at.distance_to(game.player.global_position) / 60.0, 0.0, 1.0)))


func _on_impact(force: float, _at: Vector3) -> void:
	add(clampf((force - 1.5) / 14.0, 0.0, 0.8))


func add(amount: float) -> void:
	if enabled:
		strength = minf(strength + amount, 1.0)


func _process(delta: float) -> void:
	if strength <= 0.0:
		return
	_time += delta
	strength = maxf(strength - SETTLE * delta, 0.0) if enabled else 0.0
	var camera := game.player.rig.camera
	var reach := REACH * strength * strength * (4.0 if game.player.car else 1.5)
	camera.h_offset = sin(_time * 47.0) * reach
	camera.v_offset = sin(_time * 61.0 + 1.0) * reach
