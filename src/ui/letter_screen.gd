class_name LetterScreen
extends Screen
## A letter held up to be read: old paper, a postmark, and how many she has found.

const PAPER := Color(0.87, 0.82, 0.70)
const PEN := Color(0.10, 0.11, 0.19)
const STAMP := Color(0.42, 0.13, 0.10)
const WIDE := 860.0

var game: Game

var _shade := ColorRect.new()
var _sheet := PanelContainer.new()
var _words := VBoxContainer.new()
var _index := 0


func _init() -> void:
	super()
	layer = 21  # over the phone
	hints = [[&"ui_accept", "Put it away"]]
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.color = Color(UiStyle.DEEP, 0.62)
	root.add_child(_shade)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	middle.offset_bottom = -40
	root.add_child(middle)
	var paper := StyleBoxFlat.new()
	paper.bg_color = PAPER
	paper.set_corner_radius_all(3)
	paper.shadow_color = Color(0, 0, 0, 0.55)
	paper.shadow_size = 34
	paper.content_margin_left = 84
	paper.content_margin_right = 84
	paper.content_margin_top = 62
	paper.content_margin_bottom = 62
	_sheet.add_theme_stylebox_override("panel", paper)
	_sheet.custom_minimum_size.x = WIDE
	middle.add_child(_sheet)
	var over := Control.new()
	over.draw.connect(_draw_marks.bind(over))
	_sheet.add_child(over)
	_words.add_theme_constant_override("separation", 10)
	_sheet.add_child(_words)


func read(index: int) -> void:
	_index = index
	for child in _words.get_children():
		_words.remove_child(child)
		child.queue_free()
	var letter := LettersText.ALL[index]
	_line("%s, the year they shut the boxes" % letter.when, 22, UiStyle.name_face())
	_line("To %s" % letter.to, 31, UiStyle.name_face()).custom_minimum_size.x = WIDE - 330
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	_words.add_child(gap)
	_line(letter.text, 27, UiStyle.title()).add_theme_constant_override("line_spacing", 6)
	open()


func _line(text: String, size: int, font: Font) -> Label:
	var line := SheetScreen.text_line(text, size, PEN, font)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	line.custom_minimum_size.x = WIDE - 170
	_words.add_child(line)
	return line


## Creases where it was folded, the postmark, and the count under the sheet.
func _draw_marks(on: Control) -> void:
	var size := on.size
	for share: float in [0.34, 0.67]:
		var y := size.y * share
		on.draw_line(Vector2(-84, y), Vector2(size.x + 84, y), Color(0.45, 0.38, 0.26, 0.20), 2.0)
		on.draw_line(Vector2(-84, y + 2), Vector2(size.x + 84, y + 2), Color(1, 1, 0.95, 0.22), 2.0)
	var middle := Vector2(size.x - 52, 34)
	on.draw_set_transform(middle, -0.16)
	on.draw_circle(Vector2.ZERO, 60, Color(STAMP, 0.72), false, 3.0, true)
	on.draw_circle(Vector2.ZERO, 42, Color(STAMP, 0.6), false, 2.0, true)
	UiStyle.write(on, UiStyle.title(), Vector2(0, 14), str(_index + 1), 42, Color(STAMP, 0.85), 0.5)
	var ring := "PORT MAREN  BOX  "
	for i in ring.length():
		var turn := TAU * i / ring.length() - PI * 0.75
		on.draw_set_transform(middle + Vector2(sin(turn), -cos(turn)).rotated(-0.16) * 46.0, turn - 0.16)
		on.draw_string(UiStyle.strong(), Vector2(-4, 0), ring[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(STAMP, 0.8))
	on.draw_set_transform(Vector2.ZERO)
	for k in 3:
		var wave := PackedVector2Array()
		for i in 21:
			wave.append(middle + Vector2(-62 - i * 6.0, -18 + k * 16 + sin(i * 0.8) * 4.0))
		on.draw_polyline(wave, Color(STAMP, 0.45), 2.0, true)
	var found := game.profile.letters.size()
	var under := "%d of %d letters" % [found, LettersText.ALL.size()]
	for goal in Letters.GIFTS:
		if found < goal:
			under += "    %d more, and somebody will hear of it" % (goal - found)
			break
	UiStyle.write(on, UiStyle.body(), Vector2(size.x * 0.5, size.y + 62 + 44), under, 23, UiStyle.DIM, 0.5)


func _unhandled_input(event: InputEvent) -> void:
	if not is_front():
		return
	for action: StringName in [&"ui_accept", &"ui_cancel", &"interact", &"phone"]:
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			leave()
			return
