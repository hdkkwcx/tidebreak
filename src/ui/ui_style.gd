class_name UiStyle
extends RefCounted
## The look shared by every screen: a harbour chart read at night. Colours, lettering, key caps and the control theme.
## Italic Caslon is for names and titles, as charts letter their waters; Archivo is for everything that must be read fast.

const INK := Color(0.93, 0.95, 0.9)
const DIM := Color(0.66, 0.74, 0.71)
const SHEET := Color(0.03, 0.09, 0.105, 0.95)
const DEEP := Color(0.02, 0.055, 0.066)
const SHADE := Color(0.015, 0.045, 0.053, 0.62)
const TEAL := Color(0.36, 0.8, 0.75)
const RUST := Color(0.93, 0.45, 0.27)
const BUFF := Color(0.91, 0.78, 0.53)  # a course pencilled on the chart, and prices
const RULE := Color(0.36, 0.8, 0.75, 0.38)

const ARCHIVO := preload("res://assets/fonts/archivo/archivo.ttf")
const CASLON := preload("res://assets/fonts/libre_caslon/upright.ttf")
const CASLON_ITALIC := preload("res://assets/fonts/libre_caslon/italic.ttf")

const FACE_BUTTONS := {JOY_BUTTON_A: Vector2.DOWN, JOY_BUTTON_B: Vector2.RIGHT, JOY_BUTTON_X: Vector2.LEFT, JOY_BUTTON_Y: Vector2.UP}
const CROSS_BUTTONS := {JOY_BUTTON_DPAD_DOWN: Vector2.DOWN, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT, JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_UP: Vector2.UP}
const PAD_NAMES := {JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_START: "Start", JOY_BUTTON_BACK: "Back",
	JOY_BUTTON_LEFT_STICK: "L stick", JOY_BUTTON_RIGHT_STICK: "R stick"}

## True while the gamepad is what the player last touched, so hints show its buttons.
static var pad := false

static var _fonts := {}
static var _theme: Theme


## Running text and labels.
static func body() -> Font:
	return _font(&"body", ARCHIVO, 500, 96)


static func strong() -> Font:
	return _font(&"strong", ARCHIVO, 680, 92)


## Narrow figures of equal width, so numbers do not jitter while they change.
static func figures() -> Font:
	return _font(&"figures", ARCHIVO, 620, 78, 0, true)


## Small spaced labels above a value.
static func label() -> Font:
	return _font(&"label", ARCHIVO, 640, 90, 1)


static func title() -> Font:
	return _font(&"title", CASLON, 400, 0)


static func name_face() -> Font:
	return _font(&"name", CASLON_ITALIC, 400, 0)


static func _font(id: StringName, base: Font, weight: int, width: int, spacing := 0, tabular := false) -> Font:
	if not _fonts.has(id):
		var made := FontVariation.new()
		made.base_font = base
		var server := TextServerManager.get_primary_interface()
		var axes := {server.name_to_tag("wght"): weight}
		if width > 0:
			axes[server.name_to_tag("wdth")] = width
		made.variation_opentype = axes
		made.spacing_glyph = spacing
		if tabular:
			made.opentype_features = {server.name_to_tag("tnum"): 1, server.name_to_tag("lnum"): 1}
		_fonts[id] = made
	return _fonts[id]


static func theme() -> Theme:
	if _theme:
		return _theme
	_theme = Theme.new()
	_theme.default_font = body()
	_theme.default_font_size = 24
	var clear := StyleBoxEmpty.new()
	for kind: String in ["Button", "OptionButton", "CheckButton"]:
		_theme.set_stylebox("normal", kind, row_box(Color.TRANSPARENT, Color.TRANSPARENT))
		_theme.set_stylebox("disabled", kind, row_box(Color.TRANSPARENT, Color.TRANSPARENT))
		_theme.set_stylebox("hover", kind, row_box(Color(TEAL, 0.09), Color.TRANSPARENT))
		_theme.set_stylebox("pressed", kind, row_box(Color(TEAL, 0.26), TEAL))
		_theme.set_stylebox("hover_pressed", kind, row_box(Color(TEAL, 0.26), TEAL))
		_theme.set_stylebox("focus", kind, row_box(Color(TEAL, 0.16), TEAL))
		for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			_theme.set_color(state, kind, INK)
		_theme.set_color("font_disabled_color", kind, Color(DIM, 0.6))
	_theme.set_color("font_color", "Label", INK)
	_theme.set_stylebox("focus", "HSlider", _slider_focus())
	_theme.set_stylebox("slider", "HSlider", _bar(Color(DIM, 0.3)))
	_theme.set_stylebox("grabber_area", "HSlider", _bar(TEAL))
	_theme.set_stylebox("grabber_area_highlight", "HSlider", _bar(TEAL))
	for icon: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		_theme.set_icon(icon, "HSlider", _knob())
	_theme.set_stylebox("panel", "PopupMenu", sheet_box(20))
	_theme.set_stylebox("hover", "PopupMenu", row_box(Color(TEAL, 0.2), TEAL))
	_theme.set_color("font_color", "PopupMenu", INK)
	_theme.set_color("font_hover_color", "PopupMenu", INK)
	_theme.set_constant("v_separation", "PopupMenu", 14)
	_theme.set_stylebox("panel", "ScrollContainer", clear)
	_theme.set_stylebox("scroll", "VScrollBar", _bar(Color(DIM, 0.12)))
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		_theme.set_stylebox(state, "VScrollBar", _bar(Color(TEAL, 0.6)))
	return _theme


## A row's background: a tint and a bar on its leading edge, like a marked line in a tide table.
static func row_box(fill: Color, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.border_width_left = 4
	box.content_margin_left = 18
	box.content_margin_right = 18
	box.content_margin_top = 9
	box.content_margin_bottom = 9
	return box


static func sheet_box(margin: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = SHEET
	box.border_color = RULE
	box.set_border_width_all(1)
	box.set_content_margin_all(margin)
	return box


static func _slider_focus() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = TEAL
	box.set_border_width_all(2)
	box.set_expand_margin_all(6)
	return box


static func _bar(tint: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = tint
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	box.content_margin_left = 3
	box.content_margin_right = 3
	return box


## A diamond, the mark this interface uses for "here".
static func _knob() -> Texture2D:
	var image := Image.create_empty(26, 26, false, Image.FORMAT_RGBA8)
	for y in 26:
		for x in 26:
			var out := absf(x - 12.5) + absf(y - 12.5) - 11.0
			image.set_pixel(x, y, Color(INK, clampf(0.5 - out, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)


## Writes one line and returns its width. `align` is 0 for left, 0.5 for centred and 1 for right of `at`.
static func write(on: CanvasItem, font: Font, at: Vector2, text: String, size: int, tint: Color, align := 0.0, shaded := false) -> float:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var start := (at - Vector2(width * align, 0)).round()
	if shaded:  # for figures that stand on the open scene
		on.draw_string_outline(font, start + Vector2(0, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(DEEP, 0.5 * tint.a))
	on.draw_string(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tint)
	return width


## A dark plate that fades out toward one side, or to both, so words stay readable over a bright street.
static func plate(on: CanvasItem, area: Rect2, tint: Color, fade_left: float, fade_right: float) -> void:
	var clear := Color(tint, 0.0)
	var x := [area.position.x, area.position.x + fade_left, area.end.x - fade_right, area.end.x]
	var shades := [clear, tint, tint, clear]
	for i in 3:
		if x[i + 1] - x[i] < 0.5:
			continue
		on.draw_polygon(PackedVector2Array([Vector2(x[i], area.position.y), Vector2(x[i + 1], area.position.y), Vector2(x[i + 1], area.end.y), Vector2(x[i], area.end.y)]),
			PackedColorArray([shades[i], shades[i + 1], shades[i + 1], shades[i]]))


static func diamond(on: CanvasItem, at: Vector2, size: float, tint: Color, filled := true) -> void:
	var points := PackedVector2Array([at + Vector2(0, -size), at + Vector2(size, 0), at + Vector2(0, size), at + Vector2(-size, 0)])
	if filled:
		on.draw_colored_polygon(points, tint)
	else:
		points.append(points[0])
		on.draw_polyline(points, tint, 2.0, true)


## Draws the key or button for an action, with its left middle at `at`. Returns the width used.
static func key_cap(on: CanvasItem, action: StringName, at: Vector2, size := 34.0, tint := INK) -> float:
	var button := pad_button(action) if pad else -1
	var middle := at + Vector2(size * 0.5, 0)
	if FACE_BUTTONS.has(button):
		for way: Vector2 in FACE_BUTTONS.values():
			if way == FACE_BUTTONS[button]:
				on.draw_circle(middle + way * size * 0.3, size * 0.2, TEAL, true, -1.0, true)
			else:
				on.draw_circle(middle + way * size * 0.3, size * 0.13, Color(tint, 0.75), false, 1.5, true)
		return size
	if CROSS_BUTTONS.has(button):
		for way: Vector2 in CROSS_BUTTONS.values():
			var arm := Rect2(middle + way * size * 0.29, Vector2.ZERO).grow(size * 0.13)
			on.draw_rect(arm, TEAL if way == CROSS_BUTTONS[button] else Color(tint, 0.35))
		return size
	var text := cap_text(action)
	var type := int(size * 0.56)
	var width := maxf(strong().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x + size * 0.5, size)
	var cap := Rect2(at.x, at.y - size * 0.5, width, size)
	on.draw_rect(cap, Color(DEEP, 0.8))
	on.draw_rect(cap.grow(-1), tint, false, 2.0)
	on.draw_line(Vector2(cap.position.x + 5, cap.end.y - 5), Vector2(cap.end.x - 5, cap.end.y - 5), Color(TEAL, 0.9), 2.0)
	write(on, strong(), Vector2(cap.get_center().x, at.y + type * 0.31), text, type, tint, 0.5)
	return width


static func pad_button(action: StringName) -> int:
	if InputMap.has_action(action):
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton:
				return event.button_index
	return -1


## What is printed on the key for an action, on the device in use.
static func cap_text(action: StringName, on_pad := pad) -> String:
	if not InputMap.has_action(action):
		return "?"
	for event in InputMap.action_get_events(action):
		if on_pad and event is InputEventJoypadButton:
			if FACE_BUTTONS.has(event.button_index):
				return ["Upper", "Right", "Lower", "Left"][[Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT].find(FACE_BUTTONS[event.button_index])]
			if CROSS_BUTTONS.has(event.button_index):
				return ["Pad up", "Pad right", "Pad down", "Pad left"][[Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT].find(CROSS_BUTTONS[event.button_index])]
			return PAD_NAMES.get(event.button_index, "Button %d" % event.button_index)
		if on_pad and event is InputEventJoypadMotion:
			match event.axis:
				JOY_AXIS_TRIGGER_LEFT: return "LT"
				JOY_AXIS_TRIGGER_RIGHT: return "RT"
				JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y: return "L stick"
				_: return "R stick"
		if not on_pad and event is InputEventKey:
			var code: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
			if event.physical_keycode != KEY_NONE and DisplayServer.get_name() != "headless":
				code = DisplayServer.keyboard_get_label_from_physical(code)
			return {"Escape": "Esc", "Minus": "-", "Equal": "+"}.get(OS.get_keycode_string(code), OS.get_keycode_string(code))
		if not on_pad and event is InputEventMouseButton:
			return {MOUSE_BUTTON_LEFT: "Left click", MOUSE_BUTTON_RIGHT: "Right click", MOUSE_BUTTON_WHEEL_DOWN: "Wheel down", MOUSE_BUTTON_WHEEL_UP: "Wheel up"}.get(event.button_index, "Mouse")
	return "-"


static func grouped(amount: int) -> String:
	var digits := str(absi(amount))
	for i in range(digits.length() - 3, 0, -3):
		digits = digits.insert(i, " ")
	return ("-" if amount < 0 else "") + digits


static func clock(hour: float) -> String:
	var minutes := int(fposmod(hour, 24.0) * 60.0)
	return "%02d:%02d" % [minutes / 60, minutes % 60]


static func distance(metres: float) -> String:
	return "%d m" % (roundi(metres / 10.0) * 10) if metres < 950.0 else "%.1f km" % (metres / 1000.0)
