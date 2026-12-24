class_name SheetScreen
extends Screen
## A screen laid out like a page of a tide table: a dark sheet on the left with a heading and rows that can be stepped through.

var column := VBoxContainer.new()

var _shade := ColorRect.new()
var _sheet := PanelContainer.new()
var _head := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _back := Callable()


func _init() -> void:
	super()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.color = Color(UiStyle.DEEP, 0.45)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_shade)
	var style := StyleBoxFlat.new()
	style.bg_color = UiStyle.SHEET
	style.border_color = UiStyle.TEAL
	style.border_width_right = 2
	style.content_margin_left = 64
	style.content_margin_right = 52
	style.content_margin_top = 72
	style.content_margin_bottom = 84
	_sheet.add_theme_stylebox_override("panel", style)
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	root.add_child(_sheet)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 22)
	_sheet.add_child(stack)
	stack.add_child(_head)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 5)
	_scroll.add_child(column)
	stack.add_child(_scroll)
	set_width(640)
	root.move_child(_hint_bar, -1)


func set_width(width: float) -> void:
	_sheet.custom_minimum_size.x = width
	_sheet.offset_right = width


func _unhandled_input(event: InputEvent) -> void:
	if is_front() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func go_back() -> void:
	if _back.is_valid():
		AudioDirector.play_ui(&"ui_back")
		_back.call()
	else:
		leave()


## Starts a page. `back` is where Back leads; without it Back closes the screen.
func page(heading: String, over := "", back := Callable()) -> void:
	_back = back
	for box: Container in [_head, column]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	_scroll.scroll_vertical = 0
	if over != "":
		var small := text_line(over, 21, UiStyle.TEAL, UiStyle.label())
		_head.add_child(small)
	_head.add_child(text_line(heading, 56, UiStyle.INK, UiStyle.title()))
	var rule := ColorRect.new()
	rule.color = UiStyle.RULE
	rule.custom_minimum_size = Vector2(0, 1)
	_head.add_child(rule)


static func text_line(text: String, size := 24, tint := UiStyle.INK, font: Font = null) -> Label:
	var line := Label.new()
	line.text = text
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_override("font", font if font else UiStyle.body())
	line.add_theme_font_size_override("font_size", size)
	line.add_theme_color_override("font_color", tint)
	return line


func words(text: String, size := 24, tint := UiStyle.DIM) -> Label:
	var line := text_line(text, size, tint)
	column.add_child(line)
	return line


func section(text: String) -> void:
	var line := text_line(text, 21, UiStyle.TEAL, UiStyle.label())
	line.custom_minimum_size.y = 46
	line.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	column.add_child(line)


func button(text: String, action: Callable, size := 31) -> Button:
	var made := Button.new()
	made.text = text
	made.alignment = HORIZONTAL_ALIGNMENT_LEFT
	made.add_theme_font_size_override("font_size", size)
	made.pressed.connect(func() -> void:
		AudioDirector.play_ui(&"ui_confirm")
		action.call())
	column.add_child(made)
	return made


func gap(height: float) -> void:
	var space := Control.new()
	space.custom_minimum_size.y = height
	column.add_child(space)


## Asks before something that cannot be undone. The safe answer has the focus.
func ask(question: String, detail: String, yes: String, no: String, on_yes: Callable, on_no: Callable) -> void:
	page(question, "", on_no)
	words(detail, 25, UiStyle.INK)
	gap(18)
	button(no, on_no).grab_focus()
	button(yes, on_yes)
