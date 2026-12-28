class_name Menu
extends SheetScreen
## Pause menu, settings and the list of keys.

signal resumed
signal quit_to_desktop
signal quit_to_title
signal wants_map
signal wants_phone

const SIZES := [22, 28, 35]
## [words, action, or an array of actions]
const KEY_LIST := [
	["Move", [&"move_forward", &"move_left", &"move_back", &"move_right"]], ["Run", &"sprint"], ["Jump", &"jump"], ["Crouch", &"crouch"], ["Take cover", &"cover"],
	["Interact", &"interact"], ["Get in or out", &"enter_vehicle"], ["Aim", &"aim"], ["Fire or strike", &"fire"], ["Reload", &"reload"],
	["Next weapon", &"weapon_next"], ["Previous weapon", &"weapon_previous"], ["Accelerate", &"accelerate"], ["Brake or reverse", &"brake"],
	["Handbrake", &"handbrake"], ["Rocket, on the truck", &"rocket"],
	["Helicopter: up", &"fly_rise"], ["Helicopter: down", &"fly_sink"], ["Helicopter: slide sideways", [&"fly_left", &"fly_right"]], ["Helicopter: searchlight", &"searchlight"], ["Plane: engine", [&"move_forward", &"move_back"]], ["Plane: climb", &"fly_rise"], ["Plane: descend", &"fly_sink"], ["Armed helicopter: gun", &"craft_gun"], ["Armed helicopter: rocket", &"craft_rocket"],
	["Next radio station", &"radio_next"], ["Map", &"map"], ["Phone", &"phone"], ["Pause", &"pause"],
]

var settings := Settings.new()
var environment: Environment
var settings_path := Settings.PATH
## False while the title is up, when Escape must not open the pause menu.
var enabled := true
## Filled in by the interface: money, story progress and time played, as [label, value].
var facts := func() -> Array: return []
var hour := func() -> float: return 8.0
var can_quit_to_title := false

var _plot := TidePlot.new()
var _facts := Control.new()


func _ready() -> void:
	_plot.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_plot.offset_left = -740
	_plot.offset_right = -120
	_plot.offset_top = -40
	_plot.offset_bottom = 290
	_facts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_facts.offset_left = -740
	_facts.offset_right = -120
	_facts.offset_top = -230
	_facts.offset_bottom = -80
	_facts.draw.connect(_draw_facts)
	root.add_child(_facts)
	root.add_child(_plot)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if visible and is_front():
			get_viewport().set_input_as_handled()
			if event is InputEventKey:  # Escape goes back a page; Start always returns to the game
				go_back()
			else:
				leave()
		elif enabled and not visible and Screen.showing.is_empty():
			get_viewport().set_input_as_handled()
			AudioDirector.play_ui(&"ui_open")
			open()
	else:
		super(event)


func open() -> void:
	super()
	show_main()


func close() -> void:
	super()
	resumed.emit()


func _show_beside(on: bool) -> void:
	_plot.visible = on
	_facts.visible = on
	if on:
		_plot.hour = hour.call()
		_plot.queue_redraw()
		_facts.queue_redraw()


func show_main() -> void:
	set_width(620)
	page("Port Maren", "Paused")
	_show_beside(true)
	button("Resume", leave).grab_focus()
	button("Map", func() -> void: wants_map.emit())
	button("Phone", func() -> void: wants_phone.emit())
	button("Settings", show_settings)
	button("Keys and buttons", show_keys)
	gap(20)
	if can_quit_to_title:
		button("Quit to title", func() -> void: quit_to_title.emit())
	button("Quit to desktop", func() -> void: quit_to_desktop.emit())


func show_settings(back := show_main) -> void:
	set_width(900)
	page("Settings", "", back)
	_show_beside(false)
	var on_off := PackedStringArray(["Off", "On"])
	section("Picture")
	_row(SettingRow.choice("Quality", PackedStringArray(Settings.QUALITY), settings.quality, func(v: float) -> void: settings.quality = int(v))).grab_focus()
	_row(SettingRow.choice("Fullscreen", on_off, int(settings.fullscreen), func(v: float) -> void: settings.fullscreen = v > 0.5))
	_row(SettingRow.choice("Camera shake", on_off, int(settings.shake), func(v: float) -> void: settings.shake = v > 0.5))
	_row(SettingRow.choice("Subtitle size", PackedStringArray(["Small", "Medium", "Large"]), settings.subtitles, func(v: float) -> void: settings.subtitles = int(v)))
	section("Sound")
	for entry: Array in [["Everything", "volume"], ["Music and radio", "music"], ["Effects", "effects"], ["Surroundings", "ambience"], ["Interface", "interface"]]:
		_row(SettingRow.level(entry[0], settings.get(entry[1]), 0.0, 1.0, 0.05, func(v: float) -> void: settings.set(entry[1], v)))
	section("Looking around")
	_row(SettingRow.level("Look speed", settings.look_speed, 0.2, 3.0, 0.1, func(v: float) -> void: settings.look_speed = v))
	_row(SettingRow.choice("Invert up and down", on_off, int(settings.invert_look), func(v: float) -> void: settings.invert_look = v > 0.5))
	gap(14)
	button("Back", go_back, 27)


func _row(row: SettingRow) -> SettingRow:
	column.add_child(row)
	row.changed.connect(func(_value: float) -> void: _changed())
	return row


func show_keys(back := show_main) -> void:
	set_width(900)
	page("Keys and buttons", "", back)
	_show_beside(false)
	var list := Control.new()
	list.custom_minimum_size.y = KEY_LIST.size() * 40.0 + 40.0
	list.focus_mode = Control.FOCUS_ALL  # so arrows and the stick can scroll it
	list.draw.connect(_draw_keys.bind(list))
	list.gui_input.connect(func(event: InputEvent) -> void:
		for pair: Array in [[&"ui_up", -80], [&"ui_down", 80]]:
			if event.is_action_pressed(pair[0], true):
				_scroll.scroll_vertical += pair[1]
				list.accept_event())
	column.add_child(list)
	list.grab_focus()


func _draw_keys(on: Control) -> void:
	var was := UiStyle.pad
	var pads := on.size.x - 210.0
	UiStyle.write(on, UiStyle.label(), Vector2(330, 22), "Keyboard and mouse", 20, UiStyle.TEAL)
	UiStyle.write(on, UiStyle.label(), Vector2(pads, 22), "Gamepad", 20, UiStyle.TEAL)
	for i in KEY_LIST.size():
		var y := 60.0 + i * 40.0
		if i % 2 == 0:
			on.draw_rect(Rect2(0, y - 20, on.size.x, 40), Color(UiStyle.INK, 0.035))
		UiStyle.write(on, UiStyle.body(), Vector2(14, y + 8), KEY_LIST[i][0], 23, UiStyle.INK)
		var actions: Array = KEY_LIST[i][1] if KEY_LIST[i][1] is Array else [KEY_LIST[i][1]]
		UiStyle.pad = false
		var x := 330.0
		for action: StringName in actions:
			x += UiStyle.key_cap(on, action, Vector2(x, y), 31.0) + 6.0
		UiStyle.pad = true
		UiStyle.key_cap(on, actions[0], Vector2(pads, y), 31.0)
	UiStyle.pad = was


func _draw_facts() -> void:
	var list: Array = facts.call()
	var column_width := _facts.size.x / maxf(list.size(), 1)
	for i in list.size():
		UiStyle.write(_facts, UiStyle.label(), Vector2(column_width * i, 60), list[i][0], 20, UiStyle.DIM)
		UiStyle.write(_facts, UiStyle.figures(), Vector2(column_width * i, 100), list[i][1], 36, UiStyle.INK)


func _changed() -> void:
	settings.apply(get_viewport(), environment)
	settings.save(settings_path)
