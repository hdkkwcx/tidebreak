class_name Menu
extends CanvasLayer
## Pause menu and settings. Laid out like a tide table: a narrow column on a dark sea-green sheet.

signal resumed
signal quit_to_desktop

const INK := Color(0.93, 0.95, 0.9)
const SHEET := Color(0.03, 0.09, 0.105, 0.93)
const TEAL := Color(0.3, 0.75, 0.71)

var settings := Settings.new()
var environment: Environment
var settings_path := Settings.PATH

var _sheet := PanelContainer.new()
var _column := VBoxContainer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = SHEET
	style.border_color = TEAL
	style.border_width_right = 3
	style.content_margin_left = 72
	style.content_margin_right = 72
	style.content_margin_top = 120
	_sheet.add_theme_stylebox_override("panel", style)
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_sheet.custom_minimum_size.x = 620
	_column.add_theme_constant_override("separation", 14)
	_sheet.add_child(_column)
	add_child(_sheet)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()


func open() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show_main()


func close() -> void:
	visible = false
	get_tree().paused = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	resumed.emit()


func show_main() -> void:
	_clear("Tidebreak")
	_button("Resume", close).grab_focus()
	_button("Settings", show_settings)
	_button("Quit to desktop", func() -> void: quit_to_desktop.emit())


func show_settings() -> void:
	_clear("Settings")
	var quality := OptionButton.new()
	for title in Settings.QUALITY:
		quality.add_item(title)
	quality.selected = settings.quality
	quality.item_selected.connect(func(index: int) -> void: settings.quality = index; _changed())
	_row("Graphics", quality)
	_row("Fullscreen", _check(settings.fullscreen, func(on: bool) -> void: settings.fullscreen = on; _changed()))
	_row("Volume", _slider(settings.volume, 0.0, 1.0, func(value: float) -> void: settings.volume = value; _changed()))
	_row("Look speed", _slider(settings.look_speed, 0.2, 3.0, func(value: float) -> void: settings.look_speed = value; _changed()))
	_row("Invert look", _check(settings.invert_look, func(on: bool) -> void: settings.invert_look = on; _changed()))
	_button("Back", show_main).grab_focus()


func _changed() -> void:
	settings.apply(get_viewport(), environment)
	settings.save(settings_path)


func _clear(heading: String) -> void:
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	var label := Label.new()
	label.text = heading
	label.add_theme_font_size_override("font_size", 58)
	label.add_theme_color_override("font_color", INK)
	_column.add_child(label)
	var rule := ColorRect.new()
	rule.color = TEAL
	rule.custom_minimum_size = Vector2(0, 2)
	_column.add_child(rule)


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.flat = true
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 32)
	button.add_theme_color_override("font_color", INK)
	for state: String in ["font_hover_color", "font_focus_color", "font_pressed_color"]:
		button.add_theme_color_override(state, TEAL)
	button.pressed.connect(action)
	_column.add_child(button)
	return button


func _row(text: String, control: Control) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", INK)
	control.custom_minimum_size = Vector2(210, 44)
	row.add_child(label)
	row.add_child(control)
	_column.add_child(row)


func _slider(value: float, low: float, high: float, action: Callable) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = value
	slider.value_changed.connect(action)
	return slider


func _check(on: bool, action: Callable) -> CheckButton:
	var button := CheckButton.new()
	button.button_pressed = on
	button.toggled.connect(action)
	return button
