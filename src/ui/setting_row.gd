class_name SettingRow
extends Button
## One setting on one line. Left and right change it, Select steps it, and the mouse can click either side of the value.

signal changed(value: float)

const VALUE_WIDTH := 330.0
const BLOCKS := 10

var title := ""
var options: PackedStringArray = []  # named choices; without them the row is a level
var value := 0.0
var low := 0.0
var high := 1.0
var step := 0.1


static func choice(name: String, names: PackedStringArray, picked: int, on_change: Callable) -> SettingRow:
	var row := SettingRow.new()
	row.title = name
	row.options = names
	row.high = names.size() - 1
	row.step = 1.0
	row.value = picked
	row.changed.connect(on_change)
	return row


static func level(name: String, now: float, from: float, to: float, by: float, on_change: Callable) -> SettingRow:
	var row := SettingRow.new()
	row.title = name
	row.low = from
	row.high = to
	row.step = by
	row.value = now
	row.changed.connect(on_change)
	return row


func _init() -> void:
	custom_minimum_size.y = 52
	pressed.connect(_on_pressed)


func _gui_input(event: InputEvent) -> void:
	for pair: Array in [[&"ui_left", -1.0], [&"ui_right", 1.0]]:
		if event.is_action_pressed(pair[0], true):
			put(value + step * pair[1])
			accept_event()


func _on_pressed() -> void:
	var at := get_local_mouse_position().x - (size.x - VALUE_WIDTH)
	if Input.is_action_pressed("ui_accept") or at < 0.0:
		put(low if value >= high - 0.001 else value + step)
	elif options.is_empty():
		put(low + (high - low) * clampf((at - 18.0) / (VALUE_WIDTH - 110.0), 0.0, 1.0))
	else:
		put(value + (step if at > VALUE_WIDTH * 0.5 else -step))


func put(next: float) -> void:
	next = clampf(snappedf(next, step), low, high)
	if is_equal_approx(next, value):
		return
	value = next
	AudioDirector.play_ui(&"ui_move")
	changed.emit(value)
	queue_redraw()


func _draw() -> void:
	var middle := size.y * 0.5
	var lit := has_focus() or is_hovered()
	UiStyle.write(self, UiStyle.body(), Vector2(20, middle + 9), title, 25, UiStyle.INK)
	var left := size.x - VALUE_WIDTH
	if options.is_empty():
		var width := (VALUE_WIDTH - 110.0) / BLOCKS
		var share := (value - low) / (high - low)
		for i in BLOCKS:
			var filled := share * BLOCKS >= i + 0.5
			draw_rect(Rect2(left + 18 + width * i, middle - 9, width - 3, 18), Color(UiStyle.TEAL if filled else UiStyle.INK, 1.0 if filled else 0.14))
		var text := "%d" % roundi(share * 100.0) if low == 0.0 else "%.1f" % value
		UiStyle.write(self, UiStyle.figures(), Vector2(size.x - 18, middle + 9), text, 25, UiStyle.INK if lit else UiStyle.DIM, 1.0)
		return
	var centre := left + VALUE_WIDTH * 0.5
	UiStyle.write(self, UiStyle.strong(), Vector2(centre, middle + 9), options[int(value)], 25, UiStyle.INK, 0.5)
	for side: float in [-1.0, 1.0]:
		var can := value > low if side < 0.0 else value < high
		var tip := Vector2(centre + side * (VALUE_WIDTH * 0.5 - 16.0), middle)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-side * 11, -8), tip + Vector2(-side * 11, 8)]), Color(UiStyle.TEAL if can else UiStyle.INK, (1.0 if lit else 0.7) if can else 0.18))
