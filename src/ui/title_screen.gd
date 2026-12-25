class_name TitleScreen
extends SheetScreen
## The title over a slow flight around the living harbour: Continue, New game, Settings, Quit.
## Shown when the game is started by itself. Tests and captures place the city in another scene and go straight into play;
## `--title` asks for the title there, and `--play` skips it in the game.

const FLIGHT: Array[Vector3] = [Vector3(-60, 24, 640), Vector3(-20, 19, 540), Vector3(60, 22, 500), Vector3(150, 28, 560),
	Vector3(160, 34, 660), Vector3(50, 32, 710)]
const BAY := Vector3(40, 0, 600)
const SHORE := 300.0  # from the middle of the bay to the waterfront
const PACE := 3.0
const HOUR := 17.1
const FADE := 0.9

var world: PortMaren

var _camera := Camera3D.new()
var _curve := Curve3D.new()
var _travelled := 0.0
var _cover := ColorRect.new()
var _mark := Control.new()
var _saved: Profile
var _leaving := false


static func wanted(world: PortMaren) -> bool:
	var arguments := OS.get_cmdline_user_args()
	if arguments.has("--title"):
		return true
	return world.get_tree().current_scene == world and not arguments.has("--play") and DisplayServer.get_name() != "headless"


static func over(which: PortMaren) -> TitleScreen:
	var title := TitleScreen.new()
	title.world = which
	return title


func _init() -> void:
	super()
	stops_game = false
	layer = 25


func _ready() -> void:
	hints = [[&"ui_accept", "Select"]]
	_shade.color = Color.TRANSPARENT
	var style := StyleBoxTexture.new()  # the sheet fades into the view instead of ending at a line
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	fade.gradient.set_color(0, Color(UiStyle.DEEP, 0.95))
	fade.gradient.set_color(1, Color(UiStyle.DEEP, 0.0))
	fade.gradient.add_point(0.3, Color(UiStyle.DEEP, 0.84))
	fade.gradient.add_point(0.65, Color(UiStyle.DEEP, 0.36))
	style.texture = fade
	style.content_margin_left = 110
	style.content_margin_right = 620
	style.content_margin_top = 360
	style.content_margin_bottom = 84
	_sheet.add_theme_stylebox_override("panel", style)
	_mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.draw.connect(_draw_mark)
	root.add_child(_mark)
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.color = UiStyle.DEEP
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_cover)
	for i in FLIGHT.size() + 1:
		var at := FLIGHT[i % FLIGHT.size()]
		var pull := (FLIGHT[(i + 1) % FLIGHT.size()] - FLIGHT[(i - 1 + FLIGHT.size()) % FLIGHT.size()]) / 6.0
		_curve.add_point(at, -pull, pull)
	_camera.fov = 40.0
	_camera.far = 9000.0
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	world.add_child(_camera)
	_hold(true)
	_fly(0.0)
	_camera.make_current()
	world.city.load_around(_camera.global_position + Vector3(0, 0, -60), 260.0)
	world.city.focus = _camera
	world.game.population.focus = _camera
	world.day.hour = HOUR
	_saved = Profile.restore(world.game.director.save_path)
	open()
	show_title()
	create_tween().tween_property(_cover, "color:a", 0.0, 1.6).set_delay(0.3)


## Keeps Ines, her story and the HUD out of the way while the title is up.
func _hold(on: bool) -> void:
	var game := world.game
	var mode := Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	game.player.process_mode = mode
	game.director.process_mode = mode
	game.set_physics_process(not on)
	game.interface.enabled = not on
	game.menu.enabled = not on


func _process(delta: float) -> void:
	_fly(delta)
	_mark.queue_redraw()


func _fly(delta: float) -> void:
	_travelled = fposmod(_travelled + delta * PACE, _curve.get_baked_length())
	var at := _curve.sample_baked(_travelled, true)
	# The gaze wanders along the waterfront, from the terraces to the towers and back.
	var way := sin(_travelled / _curve.get_baked_length() * TAU) * 0.55 + 0.12
	_camera.look_at_from_position(at, BAY + Vector3(sin(way), 0.055, -cos(way)) * SHORE)


func _draw_mark() -> void:
	var left := 128.0
	UiStyle.write(_mark, UiStyle.title(), Vector2(left - 6, 238), "Tidebreak", 136, UiStyle.INK, 0.0, true)
	# The day's tide runs under the name.
	var line := PackedVector2Array()
	for i in 121:
		line.append(Vector2(left + i * 5.2, 288.0 - 15.0 * cos((i / 120.0 * 24.0 - Tide.HIGH_WATER) / Tide.PERIOD * TAU)))
	_mark.draw_polyline(line, UiStyle.TEAL, 2.5, true)
	var x := 624.0 * fposmod(world.day.hour, 24.0) / 24.0
	var now := Vector2(left + x, 288.0 - 15.0 * cos((world.day.hour - Tide.HIGH_WATER) / Tide.PERIOD * TAU))
	UiStyle.diamond(_mark, now, 9.0, UiStyle.DEEP)
	UiStyle.diamond(_mark, now, 7.0, UiStyle.BUFF)


func go_back() -> void:
	if _back.is_valid():
		super()


func show_title() -> void:
	set_width(1330)
	page("Port Maren")
	_head.visible = false
	_mark.visible = true
	if _saved:
		button("Continue", _begin.bind(_saved), 38).grab_focus()
		var summary := words("     %s, %s marks, %d of %d story jobs done" % [Interface._played(_saved.seconds_played), UiStyle.grouped(_saved.money),
			_saved.finished.size(), Story.whole.size()], 22)
		summary.autowrap_mode = TextServer.AUTOWRAP_OFF
		gap(12)
	var fresh := button("New game", _new_game, 38)
	if _saved == null:
		fresh.grab_focus()
	button("Settings", _show_settings, 38)
	button("Quit", func() -> void: get_tree().quit(), 38)


func _show_settings() -> void:
	var menu := world.game.menu
	visible = false
	menu.stops_game = false
	menu.can_quit_to_title = false
	Screen.showing.append(menu)
	menu.visible = true
	menu.show_settings(func() -> void:
		menu.visible = false
		menu.stops_game = true
		Screen.showing.erase(menu)
		visible = true
		show_title())


func _new_game() -> void:
	if _saved == null:
		_begin(Profile.new())
		return
	_head.visible = true
	ask("Start again?", "Your saved game, with %s marks and %d of %d story jobs, will be replaced. This cannot be undone." % [
		UiStyle.grouped(_saved.money), _saved.finished.size(), Story.whole.size()],
		"Replace it and start again", "Keep my saved game", _begin.bind(Profile.new(), true), show_title)


func _begin(profile: Profile, replace := false) -> void:
	if _leaving:
		return
	_leaving = true
	if replace:
		var error := profile.save(world.game.director.save_path)
		if error != OK:
			push_error("Could not save: %s" % error_string(error))
	root.process_mode = Node.PROCESS_MODE_DISABLED
	var tween := create_tween()
	tween.tween_property(_cover, "color:a", 1.0, FADE)
	await tween.finished
	world.enter(profile)
	_hold(false)
	close()
	visible = true  # the cover stays up while the streets fill
	_sheet.visible = false
	_mark.visible = false
	_hint_bar.visible = false
	set_process(false)
	tween = create_tween()
	tween.tween_property(_cover, "color:a", 0.0, FADE).set_delay(0.6)
	await tween.finished
	_camera.queue_free()
	queue_free()
