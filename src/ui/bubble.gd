class_name Bubble
extends PanelContainer
## One message in a conversation: hers on the right, theirs on the left.


static func of(who: String, text: String) -> Bubble:
	var made := Bubble.new()
	var mine := who == "Ines"
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.27, 0.28) if mine else Color(0.085, 0.145, 0.155)
	box.set_corner_radius_all(4)
	box.border_color = UiStyle.TEAL if mine else UiStyle.DIM
	box.border_width_left = 0 if mine else 3
	box.border_width_right = 3 if mine else 0
	box.set_content_margin_all(13)
	made.add_theme_stylebox_override("panel", box)
	made.size_flags_horizontal = Control.SIZE_SHRINK_END if mine else Control.SIZE_SHRINK_BEGIN
	made.custom_minimum_size.x = 330
	made.add_child(SheetScreen.text_line(text, 22))
	return made
