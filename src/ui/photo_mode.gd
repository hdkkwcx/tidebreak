class_name PhotoMode
extends Screen
## The handset's camera: the world stands still and the view flies free. Pictures go to user://photos.

const REACH := 45.0  # metres from Ines
const FOLDER := "user://photos"

var game: Game
var last_saved := ""

var _camera := Camera3D.new()
var _before: Camera3D
var _turn := Vector3.ZERO  # pitch, yaw, roll
var _frame := Control.new()
var _flash := 0.0
var _note := ""
var _taking := false


func _init() -> void:
	super()
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.draw.connect(_draw_frame)
	root.add_child(_frame)
	root.move_child(_hint_bar, -1)
	hints = [[&"photo_take", "Take picture"], [[&"map_wider", &"map_closer"], "Lens"], [[&"photo_sink", &"photo_rise"], "Down, up"], [[&"photo_left", &"photo_right"], "Tilt"], [&"ui_cancel", "Done"]]


func open() -> void:
	_before = get_viewport().get_camera_3d()
	super()
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _camera.get_parent() == null:
		add_child(_camera)
	if _before:
		_camera.global_transform = _before.global_transform
		_camera.fov = _before.fov
		_camera.far = _before.far
		_camera.near = _before.near
	_turn = _camera.global_rotation
	_note = ""
	_camera.make_current()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func close() -> void:
	if is_instance_valid(_before):
		_before.make_current()
	super()


func _input(event: InputEvent) -> void:
	if not is_front() or _taking:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()
	elif event.is_action_pressed("photo_take") or (event is InputEventMouseButton and event.is_action_pressed("fire")):
		get_viewport().set_input_as_handled()
		take()
	elif event is InputEventMouseMotion:
		_look(-event.screen_relative * 0.0016)


func _look(amount: Vector2) -> void:
	amount *= _camera.fov / 62.0
	_turn.y += amount.x
	_turn.x = clampf(_turn.x + amount.y, -1.5, 1.5)


func _process(delta: float) -> void:
	if not visible:
		return
	_flash = maxf(_flash - delta * 2.5, 0.0)
	_frame.queue_redraw()
	_look(-Input.get_vector("look_left", "look_right", "look_up", "look_down") * 1.6 * delta)
	_turn.z = clampf(_turn.z + Input.get_axis("photo_right", "photo_left") * 0.7 * delta, -0.8, 0.8)
	_camera.fov = clampf(_camera.fov * exp(Input.get_axis("map_closer", "map_wider") * 0.9 * delta), 12.0, 95.0)
	var way := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	_camera.global_rotation = _turn
	var step := _camera.global_basis * Vector3(way.x, 0, way.y) + Vector3.UP * Input.get_axis("photo_sink", "photo_rise")
	move(step * (9.0 if Input.is_action_pressed("sprint") else 3.2) * delta)


## Moves the camera, short of walls, the ground and the length of its lead.
func move(by: Vector3) -> void:
	if by.is_zero_approx():
		return
	var next := _camera.global_position + by
	var home := game.player.global_position
	next = home + (next - home).limit_length(REACH)
	var query := PhysicsRayQueryParameters3D.create(_camera.global_position, next + by.normalized() * 0.25, 1)
	if game.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		_camera.global_position = next


func take() -> void:
	_taking = true
	root.visible = false
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(FOLDER)
		var file := "%s/port_maren_%s.png" % [FOLDER, Time.get_datetime_string_from_system().replace(":", "").replace("T", "_")]
		if get_viewport().get_texture().get_image().save_png(file) == OK:
			last_saved = file
			_note = "Kept in the photos folder"
	AudioDirector.play_ui(&"ui_confirm")
	root.visible = true
	_flash = 1.0
	_taking = false


func _draw_frame() -> void:
	var area := Rect2(Vector2.ZERO, _frame.size).grow(-54)
	for i: float in [1.0 / 3.0, 2.0 / 3.0]:
		_frame.draw_line(area.position + Vector2(area.size.x * i, 0), Vector2(area.position.x + area.size.x * i, area.end.y), Color(UiStyle.INK, 0.16), 1.0)
		_frame.draw_line(area.position + Vector2(0, area.size.y * i), Vector2(area.end.x, area.position.y + area.size.y * i), Color(UiStyle.INK, 0.16), 1.0)
	for corner: Vector2 in [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]:
		var inward := (area.get_center() - corner).sign()
		_frame.draw_line(corner, corner + Vector2(inward.x * 44, 0), UiStyle.INK, 2.5)
		_frame.draw_line(corner, corner + Vector2(0, inward.y * 44), UiStyle.INK, 2.5)
	UiStyle.write(_frame, UiStyle.figures(), area.position + Vector2(24, 44), "%d mm" % roundi(24.0 / (2.0 * tan(deg_to_rad(_camera.fov) * 0.5))), 28, UiStyle.INK, 0.0, true)
	UiStyle.write(_frame, UiStyle.body(), area.position + Vector2(24, 76), _note, 22, UiStyle.TEAL, 0.0, true)
	if _flash > 0.0:
		_frame.draw_rect(Rect2(Vector2.ZERO, _frame.size), Color(UiStyle.INK, _flash * 0.6))
