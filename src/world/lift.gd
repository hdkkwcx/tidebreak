class_name Lift
extends Node3D
## The lift of Meridian House, and those of other towers built with between(). Its two ends look the same, so while the doors are shut and the numbers run she is moved from one to
## the other without seeing it. The doors open by themselves for whoever stands before them, at either end and at any hour.

const NEAR := 5.2  # how close to the doors makes them open
const SLIDE := 0.75  # seconds a door takes
const RIDE := 4.2  # seconds under way
const SHUT := SLIDE + 0.1
const ARRIVED := SHUT + RIDE

## Where it is, in the space of its site: the cabin, the wall with the doors, half their width, their height, the lower floor, and how far up the other is.
var cab := MeridianHouse.CAB
var core := MeridianHouse.CORE
var door := MeridianHouse.DOOR
var head := MeridianHouse.HEAD
var foot := MeridianHouse.FLOOR
var rise := MeridianHouse.DECK
var floors := Tower.MERIDIAN_FLOORS  # that the numbers run through between the two
var names: Array = ["LOBBY", "ROOF"]
var offers: Array = ["Up to the roof terrace", "Down to the lobby"]

var game: Game
var prepare := func(_at: Vector3) -> void: pass  # makes the ground at the other end solid

var riding := false

var _from := 0  # the end she got in at, 0 the lobby and 1 the roof
var _at := 0  # the end she is at now

var _doors: Array[Array] = []  # for each end: [left leaf, right leaf, blocker]
var _open: Array[float] = [0.0, 0.0]
var _shows: Array[Label3D] = []
var _time := 0.0
var _hum: AudioStreamPlayer3D


static func at(site: WorldMap.Site, for_game: Game) -> Lift:
	var out := Lift.new()
	out.transform = site.front
	out.game = for_game
	return out


## A lift of other measures: what differs, by the names of the variables above. Its doors look towards the front of the site.
static func between(site: WorldMap.Site, for_game: Game, measures: Dictionary) -> Lift:
	var out := at(site, for_game)
	for what: String in measures:
		out.set(what, measures[what])
	return out


func _ready() -> void:
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.46, 0.36, 0.21)
	look.metallic = 0.7
	look.roughness = 0.38
	var leaf := BoxMesh.new()
	leaf.size = Vector3(door, head, 0.05)
	leaf.material = look
	for end in 2:
		var y := _level(end)
		var pair: Array = []
		for side: float in [-1.0, 1.0]:
			var node := MeshInstance3D.new()
			node.mesh = leaf
			node.position = Vector3(side * door * 0.5, y + head * 0.5, core + 0.12)
			node.visibility_range_end = 90.0
			add_child(node)
			pair.append(node)
		var body := StaticBody3D.new()
		body.collision_layer = 1
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(door * 2.0, head, 0.12)
		shape.shape = box
		body.add_child(shape)
		body.position = Vector3(0, y + head * 0.5, core + 0.12)
		add_child(body)
		pair.append(shape)
		_doors.append(pair)
		var show := Label3D.new()
		show.font = UiStyle.strong()
		show.font_size = 64
		show.pixel_size = 0.0022
		show.modulate = Color(1.6, 0.9, 0.35)
		show.outline_size = 0
		show.double_sided = false
		show.position = Vector3(0, y + head + 0.1, cab.position.z + 0.02)
		show.visibility_range_end = 25.0
		add_child(show)
		_shows.append(show)
		var light := OmniLight3D.new()
		light.position = Vector3(0, y + 2.1, cab.get_center().z)
		light.light_color = MeridianHouse.WARM
		light.light_energy = 0.9
		light.omni_range = 2.6
		light.distance_fade_enabled = true
		light.distance_fade_begin = 25.0
		light.distance_fade_length = 10.0
		add_child(light)
	_say(0.0)


func _level(end: int) -> float:
	return foot + end * rise


## Which end she stands in with both feet, or -1.
func cabin_with(who: Vector3) -> int:
	var local := to_local(who)
	var room := cab
	for end in 2:
		if absf(local.x) < room.end.x and local.z > room.position.z - 0.12 and local.z < room.end.z and absf(local.y - _level(end)) < 0.8:
			return end
	return -1


# --- What Counters asks ------------------------------------------------------------------------------------------

func is_near(who: Vector3) -> bool:
	return not riding and cabin_with(who) >= 0


func prompt() -> Array:
	return [&"interact", offers[maxi(cabin_with(game.player.global_position), 0)]]


func use() -> void:
	var end := cabin_with(game.player.global_position)
	if riding or end < 0:
		return
	riding = true
	_from = end
	_at = end
	_time = 0.0
	AudioDirector.play_ui(&"ui_notify")


# --- Moving ------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if game == null or game.player == null:
		return
	var local := to_local(game.player.global_position)
	if absf(local.x) > 60.0 or local.z < -40.0 or local.z > 90.0:
		return
	for end in 2:
		var before := Vector2(local.x, local.z - core)
		var wanted := not riding and before.length() < NEAR and absf(local.y - _level(end)) < 2.5
		if riding and end == _at and _time > ARRIVED:
			wanted = true
		_move_doors(end, 1.0 if wanted else 0.0, delta)
	if riding:
		_ride(delta)


func _move_doors(end: int, to: float, delta: float) -> void:
	var was := _open[end]
	_open[end] = move_toward(was, to, delta / SLIDE)
	if _open[end] == was:
		return
	if was == 0.0 or was == 1.0:
		AudioDirector.play_at(&"door_metal", to_global(Vector3(0, _level(end) + 1.0, core)))
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		(_doors[end][k] as Node3D).position.x = side * (door * 0.5 + door * 0.97 * smoothstep(0.0, 1.0, _open[end]))
	(_doors[end][2] as CollisionShape3D).disabled = _open[end] > 0.6


func _ride(delta: float) -> void:
	var before := _time
	_time += delta
	if before < SHUT and _time >= SHUT:
		if cabin_with(game.player.global_position) < 0:
			riding = false  # she stepped out while the doors closed
			return
		_hum = AudioDirector.play_on(&"cable_car", game.player, -8.0)
	var share := clampf((_time - SHUT) / RIDE, 0.0, 1.0)
	_say(share if _from == 0 else 1.0 - share)
	if _at == _from and share >= 0.5:
		_change_over()
	if before < ARRIVED and _time >= ARRIVED:
		AudioDirector.stop_on(_hum, 0.3)
	if _time > ARRIVED + SLIDE:
		riding = false


## Straight up or down, so that she and the camera stand in the other cabin just as they did in this one.
func _change_over() -> void:
	_at = 1 - _from
	var shift := Vector3.UP * rise * (1.0 if _from == 0 else -1.0)
	var xf := game.player.global_transform.translated(shift + Vector3.UP * 0.03)
	prepare.call(xf.origin)
	game.player.place(xf)


func _say(share: float) -> void:
	var floor := roundi(share * (floors + 1))
	for show in _shows:
		show.text = names[0] if floor == 0 else names[1] if floor > floors else str(floor)
