class_name Weather
extends Node3D
## What the weather is doing and what it will do next. DayCycle reads `overcast`, `mist` and `wind` from here;
## everything that is wet reads `wetness`, or the shader globals `wetness` and `rainfall`.
##
## Weather lasts some game hours and then moves on to one of its neighbours, blending over most of a minute.
## Events.weather_changed fires when the new weather can be seen and heard, not when the change begins.

## overcast, mist, rain and wind from 0 to 1, then the shortest and longest stay in game hours.
const KINDS := {
	&"clear": [0.12, 0.0, 0.0, 0.25, 4.0, 9.0],
	&"cloudy": [0.55, 0.0, 0.0, 0.45, 2.0, 5.0],
	&"mist": [0.4, 1.0, 0.0, 0.05, 1.5, 3.0],
	&"rain": [0.88, 0.12, 0.5, 0.55, 1.5, 4.0],
	&"storm": [1.0, 0.2, 1.0, 1.0, 1.0, 2.0],
}
## Relative odds of what follows. Rain always arrives under cloud, and a storm grows out of rain.
const NEXT := {
	&"clear": {&"cloudy": 0.75, &"mist": 0.25},
	&"cloudy": {&"clear": 0.52, &"rain": 0.36, &"mist": 0.12},
	&"mist": {&"clear": 0.6, &"cloudy": 0.4},
	&"rain": {&"cloudy": 0.55, &"clear": 0.2, &"storm": 0.25},
	&"storm": {&"rain": 0.7, &"cloudy": 0.3},
}
const BLEND_SECONDS := 50.0
const SOAK_SECONDS := 45.0  # from dry to soaked in a downpour
const DRY_SECONDS := 260.0  # and back again under a clear sky

## 0 dry, 1 soaked. Static so that tyres and footsteps can read it without finding this node.
static var wetness := 0.0

var kind := &"clear"  ## The weather now, or the one being blended in.
var overcast := 0.12
var mist := 0.0
var rain := 0.0
var wind := 0.25
## Keeps the present weather until change_to() or set_now() is called without it. For missions and screenshots.
var hold := false
var hours_left := 6.0

var _from: Array[float] = [0.12, 0.0, 0.0, 0.25]
var _blend := 1.0
var _announced := &""
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	_random.randomize()
	hours_left = _stay(kind)
	_share()


func _exit_tree() -> void:
	wetness = 0.0
	_share()


## Share of dry grip that tyres keep on the road as it is now.
static func grip() -> float:
	return lerpf(1.0, 0.8, wetness)


## Moves the weather on. `hour` is the time of day and `hours` the game time that has passed.
func advance(delta: float, hours: float, hour: float) -> void:
	if not hold:
		hours_left -= hours
		if hours_left <= 0.0:
			change_to(choose(kind, hour, _random.randf()))
	if _blend < 1.0:
		_blend = minf(_blend + delta / BLEND_SECONDS, 1.0)
		_mix()
	if rain > 0.02:
		wetness = minf(wetness + delta / SOAK_SECONDS * (0.35 + rain), 1.0)
	else:
		wetness = maxf(wetness - delta / DRY_SECONDS * lerpf(1.0, 0.35, maxf(overcast, mist)), 0.0)
	_share()
	if _blend > 0.45 and _announced != kind:
		_announced = kind
		Events.weather_changed.emit(kind)


## Starts blending toward another kind of weather.
func change_to(next: StringName, keep := false) -> void:
	if not KINDS.has(next):
		push_error("Unknown weather: " + next)
		return
	hold = keep
	hours_left = _stay(next)
	if next == kind:
		return
	kind = next
	_from = [overcast, mist, rain, wind]
	_blend = 0.0


## Switches at once, with streets as wet as that weather leaves them.
func set_now(next: StringName, keep := true) -> void:
	if not KINDS.has(next):
		push_error("Unknown weather: " + next)
		return
	change_to(next, keep)
	_blend = 1.0
	_mix()
	wetness = clampf(rain + 0.45, 0.0, 1.0) if rain > 0.0 else 0.0
	_share()


## What follows `now`, for a roll between 0 and 1. Mist belongs to the night and the early morning.
static func choose(now: StringName, hour: float, roll: float) -> StringName:
	var odds: Dictionary = NEXT[now].duplicate()
	if odds.has(&"mist"):
		odds[&"mist"] *= 1.8 if hour < 9.0 or hour > 21.0 else 0.15
	var total := 0.0
	for share: float in odds.values():
		total += share
	roll *= total
	for next: StringName in odds:
		roll -= odds[next]
		if roll <= 0.0:
			return next
	return odds.keys()[-1]


func _stay(at: StringName) -> float:
	return _random.randf_range(KINDS[at][4], KINDS[at][5])


func _mix() -> void:
	var to: Array = KINDS[kind]
	var part := smoothstep(0.0, 1.0, _blend)
	overcast = lerpf(_from[0], to[0], part)
	mist = lerpf(_from[1], to[1], part)
	# Rain needs its clouds first, and stops before they part.
	rain = lerpf(_from[2], to[2], smoothstep(0.35, 1.0, _blend) if to[2] > _from[2] else smoothstep(0.0, 0.6, _blend))
	wind = lerpf(_from[3], to[3], part)


func _share() -> void:
	RenderingServer.global_shader_parameter_set(&"wetness", wetness)
	RenderingServer.global_shader_parameter_set(&"rainfall", rain)
