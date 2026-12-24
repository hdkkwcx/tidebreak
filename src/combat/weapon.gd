class_name Weapon
extends Resource
## Static numbers for one weapon, plus its firing and ammunition rules.

@export var id := &"fists"
@export var title := "Fists"
@export var damage := 12.0
@export var pellets := 1
@export var interval := 0.45  # seconds between shots
@export var automatic := false
@export var magazine := 0  # 0 means melee
@export var reload_time := 1.7
@export var reach := 1.6
@export var falloff_start := 25.0
@export var spread := 0.0  # radians, standing and aiming
@export var bloom := 0.0  # added by each shot
@export var bloom_recovery := 0.12  # per second
@export var recoil := 0.0
@export var noise := 4.0  # metres
@export var price := 0

var loaded := 0
var reserve := 0
var heat := 0.0

var _wait := 0.0
var _reloading := 0.0


static func make(kind: StringName) -> Weapon:
	var w := Weapon.new()
	w.id = kind
	match kind:
		&"wrench":
			w._set_up("Deck Wrench", 28.0, 0.7, 0, 2.0, 0)
		&"pistol":
			w._set_up("Tern 9", 26.0, 0.2, 12, 90.0, 450)
			w._ballistics(0.008, 0.012, 0.014, 110.0)
		&"shotgun":
			w._set_up("Breakwater 12", 14.0, 0.85, 6, 45.0, 1400)
			w._ballistics(0.055, 0.02, 0.05, 140.0)
			w.pellets = 8
			w.falloff_start = 9.0
			w.reload_time = 2.8
		&"smg":
			w._set_up("Rill Compact", 17.0, 0.08, 30, 70.0, 2200)
			w._ballistics(0.014, 0.007, 0.009, 105.0)
			w.automatic = true
		&"rifle":
			w._set_up("Harrow Mk II", 34.0, 0.115, 28, 180.0, 4800)
			w._ballistics(0.006, 0.008, 0.013, 160.0)
			w.automatic = true
			w.falloff_start = 70.0
			w.reload_time = 2.3
	w.loaded = w.magazine
	return w


func _set_up(name: String, hurt: float, wait: float, rounds: int, distance: float, cost: int) -> void:
	title = name
	damage = hurt
	interval = wait
	magazine = rounds
	reach = distance
	price = cost


func _ballistics(cone: float, growth: float, kick: float, loudness: float) -> void:
	spread = cone
	bloom = growth
	recoil = kick
	noise = loudness


func is_melee() -> bool:
	return magazine == 0


func is_reloading() -> bool:
	return _reloading > 0.0


func ready_to_fire() -> bool:
	return _wait <= 0.0 and _reloading <= 0.0 and (is_melee() or loaded > 0)


## Uses a round if it can. Returns whether a shot went off.
func try_fire() -> bool:
	if not ready_to_fire():
		return false
	_wait = interval
	if not is_melee():
		loaded -= 1
		heat = minf(heat + bloom, 0.09)
	return true


func start_reload() -> bool:
	if is_melee() or is_reloading() or loaded == magazine or reserve <= 0:
		return false
	_reloading = reload_time
	return true


func tick(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	heat = maxf(heat - bloom_recovery * delta, 0.0)
	if _reloading > 0.0:
		_reloading -= delta
		if _reloading <= 0.0:
			var moved := mini(magazine - loaded, reserve)
			loaded += moved
			reserve -= moved


func damage_at(distance: float) -> float:
	if is_melee() or distance <= falloff_start:
		return damage
	return damage * lerpf(1.0, 0.35, clampf((distance - falloff_start) / maxf(reach - falloff_start, 1.0), 0.0, 1.0))
