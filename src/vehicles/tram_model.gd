class_name TramModel
extends VehicleModel
## Skelmar's city tram, to look at and to stand in. Origin at rail level in the middle, forward is -Z, doors on the right.
## `hulls` holds convex boxes that leave the doorways open, for whoever gives it a body.

const SCENE := preload("res://assets/vehicles/tram.glb")
const LIVERY := Color(0.045, 0.21, 0.22, 0.15)
const LENGTH := 14.0
const FLOOR := 0.35  ## Height of the floor over the rails.
const WIRE := 4.8  ## Height the collector reaches.
const BOGIES: Array[float] = [-4.95, 4.95]  ## z of the pivots, for putting it on a bend.
const DOORWAYS: Array[Vector2] = [Vector2(-3.8, -2.4), Vector2(2.4, 3.8)]  ## z from and to.
const LEAVES := {&"DoorFrontFore": -1.0, &"DoorFrontAft": 1.0, &"DoorRearFore": -1.0, &"DoorRearAft": 1.0}
const BOARD := Vector3(0.0, 2.56, -6.605)

var _boards: Array[Label3D] = []
var _lights: Array[OmniLight3D] = []
var _shut: Dictionary[StringName, Vector3] = {}


static func create(colour := LIVERY) -> TramModel:
	var tram := TramModel.new()
	tram.build(SCENE, [])
	tram.put(&"paint", colour)
	for leaf: StringName in LEAVES:
		tram._shut[leaf] = (tram.get_node(NodePath(leaf)) as Node3D).position
	return tram


## 0 shut, 1 wide open: the leaves step out of the wall, then slide along it.
func open_doors(amount: float) -> void:
	for leaf: StringName in LEAVES:
		var out := minf(amount * 5.0, 1.0) * 0.065
		var along := smoothstep(0.15, 1.0, amount) * 0.67
		(get_node(NodePath(leaf)) as Node3D).position = _shut[leaf] + Vector3(out, 0.0, along * float(LEAVES[leaf]))


## Outside lamps, and the light that falls on the seats at night. indicator: -1 left, 1 right, 2 both, and only while the caller's blink is on.
func light(running: bool, night: bool, braking := false, indicator := 0) -> void:
	put(&"lamps_a", Vector4(1.0 if running and night else 0.0, 1.0 if running else 0.0, 1.0 if running else 0.0, 1.0 if running and braking else 0.0))
	put(&"lamps_b", Vector4(0.0, 1.0 if indicator == -1 or indicator == 2 else 0.0, 1.0 if indicator == 1 or indicator == 2 else 0.0, 0.0))
	if running and night and _lights.is_empty():
		for z: float in [-3.1, 3.1]:
			var light_here := OmniLight3D.new()
			light_here.light_color = Color(1.0, 0.92, 0.78)
			light_here.light_energy = 1.3
			light_here.omni_range = 4.6
			light_here.position = Vector3(0.0, 2.45, z)
			light_here.distance_fade_enabled = true
			light_here.distance_fade_begin = FULL_DETAIL - 10.0
			light_here.distance_fade_length = 15.0
			add_child(light_here)
			_lights.append(light_here)
	for each in _lights:
		each.visible = running and night


## Writes the route board over both windscreens.
func show_destination(words: String) -> void:
	if _boards.is_empty():
		for end: float in [1.0, -1.0]:
			var board := Label3D.new()
			board.font = UiStyle.strong()
			board.font_size = 96
			board.modulate = Color(1.0, 0.72, 0.25)
			board.outline_size = 0
			board.double_sided = false
			board.position = BOARD * Vector3(1, 1, end)
			board.rotation.y = PI if end > 0.0 else 0.0
			board.visibility_range_end = FULL_DETAIL
			add_child(board)
			_boards.append(board)
	for board in _boards:
		board.text = words
		var wide := board.font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, board.font_size).x
		board.pixel_size = minf(0.0016, 1.22 / maxf(wide, 1.0))
