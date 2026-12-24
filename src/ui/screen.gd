class_name Screen
extends CanvasLayer
## A full screen of the interface. The game stands still while one is open. Build the contents on `root`.

signal opened
signal closed

## Screens open now, so the game only runs again when the last one has gone.
static var showing: Array[Screen] = []

var root := Control.new()
var hides_hud := true
var stops_game := true
## Button hints along the bottom: [action, words].
var hints: Array[Array] = [[&"ui_accept", "Select"], [&"ui_cancel", "Back"]]

var _hint_bar := Control.new()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	visible = false
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiStyle.theme()
	add_child(root)
	_hint_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint_bar.offset_top = -64
	_hint_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_bar.z_index = 5
	_hint_bar.draw.connect(_draw_hints)
	root.add_child(_hint_bar)


func _exit_tree() -> void:
	if showing.has(self):
		showing.erase(self)
		if showing.is_empty():
			get_tree().paused = false


func open() -> void:
	if not showing.has(self):
		showing.append(self)
	visible = true
	if stops_game:
		get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_hint_bar.queue_redraw()
	opened.emit()


func close() -> void:
	showing.erase(self)
	visible = false
	if showing.is_empty():
		get_tree().paused = false
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()


## Closes on a button press. The game stays still for a moment longer, so the same press does not also make Ines jump or punch.
func leave() -> void:
	if not visible:
		return
	visible = false
	AudioDirector.play_ui(&"ui_close")
	for i in 3:
		await get_tree().physics_frame
	close()


## True when this screen is the one that should answer buttons.
func is_front() -> bool:
	return visible and not showing.is_empty() and showing[-1] == self


func set_hints(next: Array[Array]) -> void:
	hints = next
	_hint_bar.queue_redraw()


func _draw_hints() -> void:
	var x := _hint_bar.size.x - 64.0
	for i in range(hints.size() - 1, -1, -1):
		var words: String = hints[i][1]
		x -= UiStyle.write(_hint_bar, UiStyle.body(), Vector2(x, 32), words, 21, UiStyle.DIM, 1.0, true) + 10.0
		var actions: Array = hints[i][0] if hints[i][0] is Array else [hints[i][0]]
		for j in range(actions.size() - 1, -1, -1):
			x -= cap_width(actions[j])
			UiStyle.key_cap(_hint_bar, actions[j], Vector2(x, 25), 29.0)
			x -= 6.0
		x -= 28.0


static func cap_width(action: StringName, size := 29.0) -> float:
	if UiStyle.pad and (UiStyle.FACE_BUTTONS.has(UiStyle.pad_button(action)) or UiStyle.CROSS_BUTTONS.has(UiStyle.pad_button(action))):
		return size
	return maxf(UiStyle.strong().get_string_size(UiStyle.cap_text(action), HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * 0.56)).x + size * 0.5, size)
