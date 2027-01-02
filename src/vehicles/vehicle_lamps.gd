class_name VehicleLamps
extends Node3D
## Head, tail, brake, reversing, indicator and roof lamps: glowing lenses plus the light they throw.

const NIGHT_FROM := 18.75
const NIGHT_TO := 6.25
const PLAIN := Color(1.0, 0.95, 0.86)

var car: Car
var broken_front := false
var broken_rear := false
var tint := PLAIN: set = _set_tint  ## Colour of the headlamps.

var _cab: OmniLight3D
var _beams: Array[SpotLight3D] = []
var _beacon_lights: Array[OmniLight3D] = []
var _shown: Array[Vector4] = [Vector4.INF, Vector4.INF, Vector4.INF]
var _clock := randf()


func _ready() -> void:
	Events.time_changed.connect(_on_time_changed)
	if tint != PLAIN:
		_set_tint(tint)


func _on_time_changed(hour: float) -> void:
	Car.hour = hour


func _set_tint(next: Color) -> void:
	tint = next
	for beam in _beams:
		beam.light_color = tint
	if is_node_ready() or is_inside_tree():
		car.model.put(&"lamp_tint", Vector4(tint.r / PLAIN.r, tint.g / PLAIN.g, tint.b / PLAIN.b, 1.0))


static func is_night() -> bool:
	return Car.hour >= NIGHT_FROM or Car.hour < NIGHT_TO


func _process(delta: float) -> void:
	_clock += delta
	var on := car.is_running()
	var night := is_night()
	var head := 1.0 if on and night and not broken_front else 0.0
	var running := 1.0 if on and not broken_front else 0.0
	var tail := 1.0 if on and night and not broken_rear else 0.0
	var reversing := on and car.is_reversing()
	var braking := on and not broken_rear and not reversing and (car.brake > 0.05 or car.handbrake)
	var blink := fmod(_clock, 0.8) < 0.42
	var hazards := car.indicator == 2 and not car.wrecked  # these work with the engine off
	var left := 1.0 if blink and (hazards or on and car.indicator == -1) else 0.0
	var right := 1.0 if blink and (hazards or on and car.indicator == 1) else 0.0
	_show(0, &"lamps_a", Vector4(head, running, tail, 1.0 if braking else 0.0))
	_show(1, &"lamps_b", Vector4(1.0 if reversing and not broken_rear else 0.0, left, right, 1.0 if not car.wrecked and car.spec.id == &"taxi" else 0.0))
	_flash()
	_aim(head > 0.0)
	_light_cab(on and night)


func _show(slot: int, parameter: StringName, value: Vector4) -> void:
	if _shown[slot] != value:
		_shown[slot] = value
		car.model.put(parameter, value)


## The glow of dials and a reading lamp, so that somebody can be seen at the wheel.
func _light_cab(on: bool) -> void:
	if _cab == null:
		if not on or car.spec.cab_lamp == Vector3.ZERO:
			return
		_cab = OmniLight3D.new()
		_cab.light_color = Color(1.0, 0.80, 0.56)
		_cab.light_energy = 1.3
		_cab.omni_range = 1.7
		_cab.position = car.spec.cab_lamp
		_cab.distance_fade_enabled = true
		_cab.distance_fade_begin = 50.0
		_cab.distance_fade_length = 20.0
		add_child(_cab)
	_cab.visible = on


## Double pulses that swap sides.
func _flash() -> void:
	var a := 0.0
	var b := 0.0
	if car.beacons and car.spec.beacons and not car.wrecked:
		var t := fmod(_clock, 0.84) / 0.84
		var pulse := 1.0 if fmod(t * 2.0, 1.0) < 0.62 and fmod(t * 8.0, 1.0) < 0.6 else 0.0
		a = pulse if t < 0.5 else 0.0
		b = pulse if t >= 0.5 else 0.0
		if _beacon_lights.is_empty():
			for side in [1.0, -1.0]:
				var light := OmniLight3D.new()
				light.light_color = car.spec.beacon_light
				light.omni_range = 16.0
				light.position = Vector3(side * 0.45, car.spec.body_size.y + 0.25, car.spec.beacon_z)
				light.distance_fade_enabled = true
				light.distance_fade_begin = 90.0
				light.distance_fade_length = 20.0
				add_child(light)
				_beacon_lights.append(light)
	for i in _beacon_lights.size():
		_beacon_lights[i].light_energy = (a if i == 0 else b) * 5.0
		_beacon_lights[i].visible = _beacon_lights[i].light_energy > 0.0
	car.damage.show_wear(a, b)


func _aim(on: bool) -> void:
	if not on:
		for beam in _beams:
			beam.visible = false
		return
	# The player's car gets a shadowed pair; everyone else one cheap beam that fades with distance.
	var mine := car.driver != null and car.driver.is_in_group("player")
	if _beams.is_empty():
		for i in 2:
			var beam := SpotLight3D.new()
			beam.light_color = tint
			beam.spot_angle_attenuation = 1.4
			beam.spot_attenuation = 0.9
			beam.rotation.x = deg_to_rad(-4.0)
			add_child(beam)
			_beams.append(beam)
	for i in 2:
		var beam := _beams[i]
		beam.visible = i == 0 or mine and car.spec.headlamp.x > 0.0  # a motorcycle has one, in the middle
		beam.shadow_enabled = mine
		beam.position = car.spec.headlamp * Vector3((1.0 if i == 0 else -1.0) if mine else 0.0, 1, 1) + Vector3(0, 0, -0.28)
		beam.spot_range = 48.0 if mine else 26.0
		beam.spot_angle = 34.0 if mine else 40.0
		beam.light_energy = 9.0 if mine else 6.0
		beam.distance_fade_enabled = not mine
		beam.distance_fade_begin = 70.0
		beam.distance_fade_length = 25.0
