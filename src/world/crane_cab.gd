class_name CraneCab
extends Node3D
## The driver's seat of crane number 3. Ines climbs in at the foot of its stairs, runs the trolley out over the ship, lets the spreader down, locks it on
## to a container and sets that down on the marked place. The load swings on its ropes. A paid shift can be built on begin(), next_target() and set_down.

## A container has come down where it was wanted. quality runs from 0 to 1: how near the mark, how gently, and with how few knocks on the way.
signal set_down(quality: float)
signal left  ## She has climbed down, or been sent down.

const REACH := 2.6  # metres from the foot of the stairs
const TROLLEY := Vector2(3.6, 1.0)  # top speed and how soon it gets there
const HOIST := Vector2(2.6, 2.4)
const LADEN := 0.62  # of that speed with a container on the ropes
const ROLL := Vector2(0.55, 0.5)  # along the rails
const ROLL_REACH := 3.0  # metres to either side of her bay
const OUTREACH := Vector2(-38.0, 22.0)  # of the trolley
const HIGHEST := 40.0
const NEAR_ENOUGH := 0.5  # metres off at which the locks still find their holes
const ON_MARK := 1.15  # and at which a container can be let go
const SEA := -3.0
const BACK := 320.0  # metres she has to be away before the crane goes back to its own work
const EYE := Vector3(0.0, 1.32, -0.75)  # from the floor of the cab

var cranes: TarrowCranes
var crane: TarrowCranes.Crane
var game: Game

var ashore := true  # whether containers come from the ship, or go to it
var knocks := 0
var done := 0  # containers set down since she climbed in

var _working := false
var _climbing := false
var _speed := Vector3.ZERO  # along the rails, of the hoist, and of the trolley
var _swing := Vector2.ZERO  # speed of the sway
var _resting := false  # what hangs there stands on something
var _touch := 0.0  # how fast it came down
var _camera := Camera3D.new()
var _look := Vector2.ZERO  # where she turns her head, and
var _aimed := Vector2.ZERO  # where she looks
var _mark: MeshInstance3D
var _gauge := CanvasLayer.new()
var _plate := Control.new()
var _hints := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.near = 0.08
	_camera.far = 4000.0
	_camera.fov = 64.0
	add_child(_camera)
	_mark = MeshInstance3D.new()
	_mark.mesh = cranes._meshes[&"mark"]
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.visible = false
	add_child(_mark)
	_gauge.visible = false
	add_child(_gauge)
	_plate.set_anchors_preset(Control.PRESET_FULL_RECT)
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.draw.connect(_draw_gauge)
	_gauge.add_child(_plate)
	_gauge.layer = cranes.port.game.hud.layer


func _exit_tree() -> void:
	if _working and is_instance_valid(game) and is_instance_valid(game.player):
		game.player.occupied = false


func is_working() -> bool:
	return _working


# --- What Counters asks ------------------------------------------------------------------------------------------------

func is_near(at: Vector3) -> bool:
	return _working or not _climbing and foot().distance_to(at) < REACH


func prompt() -> Array:
	if _working:
		return _next_move()
	var why := refusal()
	return [&"interact", "Climb up and work the crane"] if why == "" else [&"", why]


func use() -> void:
	if _working:
		act()
		return
	if _climbing or refusal() != "":
		return
	_climbing = true
	var on := cranes.port.game
	AudioDirector.play_at(&"door_metal", foot(), -4.0)
	await on.races.curtain(1.0)
	begin(on)
	for i in 4:
		await get_tree().physics_frame
	await on.races.curtain(0.0)
	_climbing = false


## Why she cannot work it now, or nothing.
func refusal() -> String:
	var on := cranes.port.game
	var now := cranes.alongside()
	if now.x < 0.0:
		return "No ship alongside, and the boom is up"
	if now.y < TarrowCranes.SETTLES:
		return "She sails soon: the boom is going up"
	if crane.down < 0.999:
		return "The boom is still coming down"
	if on.heat.level > 0:
		return "Nowhere to run to up there"
	return ""


## Where she stands to climb in.
func foot() -> Vector3:
	return crane.root.global_transform * CraneKit.STAIR_FOOT


# --- Coming and going ----------------------------------------------------------------------------------------------------

## Seats her at the controls at once. False if there is nothing to work on.
func begin(on: Game) -> bool:
	if _working or cranes.alongside().x < 0.0 or crane.down < 0.999 or on.player.car or on.player.health.dead:
		return false
	game = on
	_working = true
	crane.held = true
	ashore = crane.cycle % 6 < 3 if crane.cycle >= 0 else true
	knocks = 0
	done = 0
	_speed = Vector3.ZERO
	_swing = Vector2.ZERO
	_resting = false
	_look = Vector2.ZERO
	_hints = 14.0
	game.player.occupied = true
	game.player.visible = false
	game.player.place(_seat())
	_camera.make_current()
	_aim(1.0)
	_gauge.visible = true
	return true


## Lets her climb down again. What hangs on the ropes stays there.
func leave() -> void:
	if not _working:
		return
	_working = false
	_gauge.visible = false
	_mark.visible = false
	var player := game.player
	player.occupied = false
	player.visible = true
	if player.global_position.distance_to(_seat().origin) < 30.0:  # unless she has been fetched away
		var down := crane.root.global_transform * Transform3D(Basis(Vector3.UP, PI), CraneKit.STAIR_FOOT + Vector3(0, TarrowCranes.GROUND + 0.1, 0.6))
		player.place(down)
		player.rig.yaw = player.rotation.y
	player.rig.camera.make_current()
	left.emit()


func _climb_down() -> void:
	if _climbing:
		return
	_climbing = true
	await game.races.curtain(1.0)
	leave()
	for i in 6:
		await get_tree().physics_frame
	await cranes.port.game.races.curtain(0.0)
	_climbing = false


func _seat() -> Transform3D:
	return crane.trolley.global_transform * Transform3D(Basis.IDENTITY, CraneKit.CAB + Vector3(0, 0.02, 0.3))


func _unhandled_input(event: InputEvent) -> void:
	if not _working or _climbing or not Screen.showing.is_empty():
		return
	if event.is_action_pressed("enter_vehicle"):
		get_viewport().set_input_as_handled()
		_climb_down()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_turn(-(event as InputEventMouseMotion).screen_relative * CameraRig.MOUSE_SENSITIVITY * 0.7)


func _turn(by: Vector2) -> void:
	by *= CameraRig.look_scale
	if CameraRig.look_invert:
		by.y = -by.y
	_look = (_look + by).clamp(Vector2(-1.1, -0.35), Vector2(1.1, 1.45))


# --- What is to be done --------------------------------------------------------------------------------------------------

## The container to take up next, or the place to set down the one on the ropes:
## {"what": &"take" | &"set", "at": the middle of its foot in the world, "aboard": on the ship or not, "number": which of the three}.
func next_target() -> Dictionary:
	var full := crane.carries >= 0
	var on_ship := ashore != full
	var row := crane.aboard if on_ship else crane.slots
	if not full and row.all(func(colour: int) -> bool: return colour < 0):  # all of them moved: now the other way
		ashore = not ashore
		on_ship = not on_ship
		row = crane.aboard if on_ship else crane.slots
	var order := range(TarrowCranes.SLOTS.size())
	if not ashore:
		order.reverse()
	for s: int in order:
		if (row[s] >= 0) != full:
			return {"what": &"set" if full else &"take", "at": _place(on_ship, s), "aboard": on_ship, "number": s}
	return {}


func _place(on_ship: bool, s: int) -> Vector3:
	var at := Vector3(TarrowCranes.bay_along(crane.index), TarrowCranes.GROUND, TarrowCranes.SLOTS[s])
	if on_ship:
		at.y = crane.berths[s].y
		at.z = crane.berths[s].x
	return cranes._quay * at


## Where the middle of the spreader is, along the quay and inland of its edge.
func _hangs() -> Vector2:
	return Vector2(crane.at + crane.sway.x, crane.out + crane.sway.y)


## [on the ship, which] of the place under the spreader, `filled` or free, or nothing.
func _under(filled: bool, within: float) -> Array:
	var p := _hangs()
	for on_ship: bool in [false, true]:
		for s in TarrowCranes.SLOTS.size():
			var z := crane.berths[s].x if on_ship else TarrowCranes.SLOTS[s]
			var foot_at := crane.berths[s].y if on_ship else TarrowCranes.GROUND
			var there := (crane.aboard[s] if on_ship else crane.slots[s]) >= 0
			if there == filled and Vector2(TarrowCranes.bay_along(crane.index), z).distance_to(p) < within and absf(crane.height - foot_at - CraneKit.BOX.y) < 0.08:
				return [on_ship, s]
	return []


func _next_move() -> Array:
	if crane.carries < 0:
		if not _under(true, NEAR_ENOUGH).is_empty():
			return [&"interact", "Lock on"]
		return [&"", "Not straight over it yet"] if _resting else []
	if not _under(false, ON_MARK).is_empty():
		return [&"interact", "Let go"]
	return [&"", "It cannot stand there"] if _resting else []


## Locks on or lets go, whichever there is to do. True if it did.
func act() -> bool:
	if crane.carries < 0:
		var found := _under(true, NEAR_ENOUGH)
		if found.is_empty():
			AudioDirector.play_ui(&"ui_error")
			return false
		var row: Array[int] = crane.aboard if found[0] else crane.slots
		crane.carries = row[found[1]]
		row[found[1]] = -1
		knocks = 0
		_hints = minf(_hints, 4.0)
		AudioDirector.play_at(&"door_metal", crane.spreader.global_position, 4.0, 0.6)
		return true
	var place := _under(false, ON_MARK)
	if place.is_empty():
		AudioDirector.play_ui(&"ui_error")
		return false
	var wanted: bool = place[0] != ashore
	var off := Vector2(TarrowCranes.bay_along(crane.index), crane.berths[place[1]].x if place[0] else TarrowCranes.SLOTS[place[1]]).distance_to(_hangs())
	var onto: Array[int] = crane.aboard if place[0] else crane.slots
	onto[place[1]] = crane.carries
	crane.carries = -1
	AudioDirector.play_at(&"door_metal", crane.spreader.global_position, 4.0, 0.7)
	if wanted:
		var quality := quality_of(off, _touch, knocks)
		done += 1
		_say(quality)
		set_down.emit(quality)
	return true


static func quality_of(off: float, touch: float, knocked: int) -> float:
	return clampf(0.65 * (1.0 - clampf((off - 0.12) / (ON_MARK - 0.12), 0.0, 1.0)) + 0.35 * (1.0 - clampf((touch - 0.45) / 1.3, 0.0, 1.0)) - 0.15 * knocked, 0.0, 1.0)


func _say(quality: float) -> void:
	var words := "Set down like an egg" if quality > 0.9 else "Clean work" if quality > 0.7 else "It stands" if quality > 0.4 else "They heard that in the office"
	game.hud.note("Crane 3", words)
	AudioDirector.play_ui(&"ui_confirm" if quality > 0.4 else &"ui_move")


# --- Each frame ------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not crane.held:
		return
	if not _working:
		_stand_by(delta)
		return
	if game.player.health.dead or not game.player.occupied or game.player.global_position.distance_to(_seat().origin) > 30.0:
		leave()  # somebody has fetched her
		return
	if cranes.alongside().y < TarrowCranes.SETTLES and not _climbing:
		Events.message.emit("Tally clerk: That is all. She sails, and your boom goes up. Down you come.", 5.0)
		_climb_down()
	var wish := Vector3.ZERO
	if Screen.showing.is_empty() and not _climbing:
		wish = Vector3(Input.get_axis("move_left", "move_right"), Input.get_axis("fly_sink", "fly_rise"), Input.get_axis("move_forward", "move_back"))
		var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
		_turn(-stick * 1.8 * delta)
	drive(wish, minf(delta, 0.05))
	cranes.show_work(crane)
	game.player.global_transform = _seat()
	_aim(1.0 - exp(-7.0 * delta))
	_show_mark()
	_hints -= delta
	_prompts()
	_gauge.visible = game.hud.visible
	_plate.queue_redraw()


## One step of the crane. wish: along the rails, up, and inland, each from -1 to 1. Tests write it, and the keys.
func drive(wish: Vector3, delta: float) -> void:
	var laden := LADEN if crane.carries >= 0 else 1.0
	var was := _speed.z
	_speed.x = move_toward(_speed.x, wish.x * ROLL.x, ROLL.y * delta)
	_speed.z = move_toward(_speed.z, wish.z * TROLLEY.x, TROLLEY.y * (1.0 if absf(wish.z) > 0.05 else 1.5) * delta)
	_speed.y = move_toward(_speed.y, wish.y * HOIST.x * laden, HOIST.y * delta)
	var home := TarrowCranes.bay_along(crane.index)
	var at := clampf(crane.at + _speed.x * delta, home - ROLL_REACH, home + ROLL_REACH)
	_speed.x = (at - crane.at) / delta
	var out := clampf(crane.out + _speed.z * delta, OUTREACH.x, OUTREACH.y)
	_speed.z = (out - crane.out) / delta
	# What hangs swings back as the trolley runs off, and the more slowly the longer the ropes. Left alone it comes to rest.
	var long := maxf(CraneKit.TROLLEY_LOW - crane.height, 5.0)
	var sway := crane.sway
	if _resting:
		_swing = Vector2.ZERO
		sway -= Vector2(at - crane.at, out - crane.out)  # it stays put while the trolley moves over it
	else:
		_swing += (-sway * 9.8 / long - _swing * (0.45 if absf(wish.z) > 0.05 else 1.15) - Vector2(0.0, (_speed.z - was) / delta)) * delta
		sway += _swing * delta
	sway = sway.limit_length(5.0)
	var bottom := crane.height - (CraneKit.BOX.y if crane.carries >= 0 else 0.0)
	if support(Vector2(at + sway.x, out + sway.y)) > bottom + 0.03:  # it strikes something
		if absf(_speed.z) + _swing.length() > 0.5:
			knocks += 1
			AudioDirector.play_at(&"impact_heavy_real", crane.spreader.global_position, 2.0, 0.6)
		sway = _hangs() - Vector2(crane.at, crane.out)
		at = crane.at
		out = crane.out
		_speed.z = -_speed.z * 0.15
		_speed.x = 0.0
		_swing *= -0.25
	crane.at = at
	crane.out = out
	crane.sway = sway
	# Down, until it stands on something.
	var under := support(_hangs()) + crane.height - bottom
	var height := minf(crane.height + _speed.y * delta, HIGHEST)
	if height <= under + 0.002:
		if not _resting:
			_touch = maxf(-_speed.y, 0.0)
			AudioDirector.play_at(&"impact_prop_real", crane.spreader.global_position, lerpf(-8.0, 4.0, clampf(_touch / HOIST.x, 0.0, 1.0)), 0.5)
		_resting = true
		height = under
		_speed.y = maxf(_speed.y, 0.0)
	elif height > under + 0.03:
		_resting = false
	if height >= HIGHEST:
		_speed.y = minf(_speed.y, 0.0)
	crane.height = height


## The highest thing that whatever hangs there would stand on, over the ground of the quay.
func support(at: Vector2) -> float:
	var best := SEA
	if at.y > -Tarrow.FACE - 1.2:
		best = TarrowCranes.GROUND + (0.2 if at.y < 0.5 else 0.0)
	if absf(at.y - CraneKit.WATER_RAIL) < 2.3:
		best = 17.95  # the tie between the legs, and it goes over that
	var wide := CraneKit.BOX.z - 0.5  # guides between the stacks pull it straight
	var beside := absf(at.x - TarrowCranes.bay_along(crane.index)) < CraneKit.BOX.x
	for s in TarrowCranes.SLOTS.size():
		if beside and crane.slots[s] >= 0 and absf(at.y - TarrowCranes.SLOTS[s]) < wide:
			best = maxf(best, TarrowCranes.GROUND + CraneKit.BOX.y)
		if beside and crane.aboard[s] >= 0 and absf(at.y - crane.berths[s].x) < wide:
			best = maxf(best, crane.berths[s].y + CraneKit.BOX.y)
	var across := at.y + TarrowCranes.SHIP_OUT
	if absf(across) < 16.0 + 1.2:
		best = maxf(best, 5.5)
		var row := across / TarrowCranes.ROW + TarrowCranes.ROWS / 2
		for r: int in [floori(row), ceili(row)]:
			if r >= 0 and r < TarrowCranes.ROWS and absf(row - r) * TarrowCranes.ROW < wide:
				best = maxf(best, TarrowCranes.HATCH + TarrowCranes.tiers(TarrowCranes.BAYS[crane.index], r) * TarrowCranes.TIER)
	return best


## Nobody in the seat: it comes to rest, and goes back to its own work once she is far away or the ship has gone.
func _stand_by(delta: float) -> void:
	var here := cranes.port.game.player.global_position
	if cranes.alongside().x < 0.0 or crane.root.global_position.distance_to(here) > BACK:
		crane.held = false
		return
	crane.sway = crane.sway.lerp(Vector2.ZERO, 1.0 - exp(-0.6 * delta))
	crane.height = move_toward(crane.height, TarrowCranes.HIGH, 1.5 * delta)
	if crane.height > 21.0:
		crane.out = move_toward(crane.out, TarrowCranes.SLOTS[0], 2.0 * delta)
	if cranes.alongside().y < 0.28:
		crane.at = TarrowCranes.place_at(crane.index, cranes.alongside())
	cranes.show_work(crane, 100.0)


func _aim(share: float) -> void:
	var eye := crane.trolley.global_transform * (CraneKit.CAB + EYE)
	var to := crane.spreader.global_position
	var flat := crane.root.global_basis.inverse() * (to - eye)
	# Down along the ropes, but never so steeply that the sea and the ship go out of sight.
	var wanted := Vector2(_look.x, clampf(atan2(flat.y, -flat.z), -1.28, -0.5) + _look.y)
	_aimed = _aimed.lerp(wanted, share)
	_camera.global_transform = Transform3D(crane.root.global_basis * Basis.from_euler(Vector3(_aimed.y, _aimed.x, 0.0)), eye)


func _show_mark() -> void:
	var target := next_target()
	_mark.visible = not target.is_empty()
	if not _mark.visible:
		return
	var up: float = CraneKit.BOX.y + 0.06 if target.what == &"take" else 0.06
	_mark.global_transform = Transform3D(cranes._quay.basis, (target.at as Vector3) + Vector3.UP * up)


func _prompts() -> void:
	var hud := game.hud
	if _hints > 0.0:
		hud.prompts.append([&"move_forward", "Out"])
		hud.prompts.append([&"move_back", "In"])
	hud.prompts.append([&"fly_rise", "Hoist"])
	hud.prompts.append([&"fly_sink", "Lower"])
	hud.prompts.append([&"enter_vehicle", "Climb down"])


# --- The instrument ----------------------------------------------------------------------------------------------------------

## Seen from above: the spreader in the middle, and where it has to go. Beside it how far down that is.
func _draw_gauge() -> void:
	var target := next_target()
	if not _working or target.is_empty():
		return
	var local := cranes._quay.affine_inverse() * (target.at as Vector3)
	var off := Vector2(local.x, local.z) - _hangs()
	var size := Vector2(300, 210)
	var area := Rect2(Vector2(_plate.size.x - size.x - 60.0, _plate.size.y * 0.5 - size.y * 0.5), size)
	UiStyle.plate(_plate, area.grow_individual(30, 52, 30, 64), UiStyle.SHADE, 30, 30)
	UiStyle.write(_plate, UiStyle.label(), area.position + Vector2(0, -20), "%s  %s" % ["Take up" if target.what == &"take" else "Set down", "on the ship" if target.aboard else "ashore"], 20, UiStyle.TEAL)
	var scale := 12.0
	var middle := area.get_center()
	var half := Vector2(CraneKit.BOX.x, CraneKit.BOX.z) * 0.5 * scale
	var good := off.length() < (NEAR_ENOUGH if target.what == &"take" else 0.35)
	_plate.draw_rect(area, UiStyle.RULE, false, 1.0)
	_plate.draw_line(Vector2(area.position.x, middle.y), Vector2(area.end.x, middle.y), Color(UiStyle.INK, 0.12), 1.0)
	_plate.draw_line(Vector2(middle.x, area.position.y), Vector2(middle.x, area.end.y), Color(UiStyle.INK, 0.12), 1.0)
	var reach := size * 0.5 - half - Vector2(4, 4)
	var shown := (off * scale).clamp(-reach.abs(), reach.abs())
	_plate.draw_rect(Rect2(middle + shown - half, half * 2.0), Color(UiStyle.TEAL if good else UiStyle.BUFF, 0.35))
	_plate.draw_rect(Rect2(middle + shown - half, half * 2.0), UiStyle.TEAL if good else UiStyle.BUFF, false, 2.0)
	for x: float in [-1.0, 1.0]:  # the spreader, as four corners
		for y: float in [-1.0, 1.0]:
			var corner := middle + half * Vector2(x, y)
			_plate.draw_line(corner, corner - Vector2(x * 16.0, 0), UiStyle.INK, 3.0)
			_plate.draw_line(corner, corner - Vector2(0, y * 10.0), UiStyle.INK, 3.0)
	if absf(off.y) * scale > reach.y:  # too far off to show: how far, and which way
		var way := signf(off.y)
		UiStyle.write(_plate, UiStyle.figures(), Vector2(middle.x, middle.y + way * 52.0 + 8.0), "%d m %s" % [roundi(absf(off.y)), "out" if way < 0.0 else "in"], 26, UiStyle.BUFF, 0.5)
	var drop := crane.height - local.y - CraneKit.BOX.y
	UiStyle.write(_plate, UiStyle.label(), Vector2(area.position.x, area.end.y + 36), "Above it", 19, UiStyle.DIM)
	UiStyle.write(_plate, UiStyle.figures(), Vector2(area.end.x, area.end.y + 42), "%.1f m" % maxf(drop, 0.0), 34, UiStyle.INK, 1.0)
