extends TestCase

const TICKS := 120
var _made: Array[Node] = []


func _block(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	body.position = at
	add_child(body)


## A floor, a wall 4 m wide in front of the player, and the player just behind it, looking along -Z.
func _player(wall_height: float) -> Player:
	_block(Vector3(0, -1, 0), Vector3(200, 2, 200))
	_block(Vector3(0, wall_height * 0.5, -1.2), Vector3(4, wall_height, 0.4))
	var player := Player.new()
	player.position.y = 0.05
	add_child(player)
	await physics_frames(20)
	return player


func _tap(action: String) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)
	await physics_frames(2)
	press = InputEventAction.new()
	press.action = action
	Input.parse_input_event(press)
	await physics_frames(2)


func test_low_cover_hides_her_until_she_aims() -> void:
	var player := await _player(1.15)
	await _tap("cover")
	check(player.cover != null and player.cover.low, "did not take low cover")
	if player.cover == null:
		return
	await physics_frames(TICKS)
	check(player.height < 1.2, "still %.2f m tall" % player.height)
	check(absf(player.global_position.z + 0.62) < 0.12, "stands at z %.2f" % player.global_position.z)
	var officer := Constable.new()
	officer.suspect = player
	officer.heat = Heat.new()
	officer.add_child(officer.heat)
	officer.position = Vector3(0, 0.05, -15)
	officer.rotation.y = PI
	officer.set_physics_process(false)
	add_child(officer)
	await physics_frames(3)
	var sees := func() -> bool: return officer.can_see(player.global_position + Vector3.UP * (Constable.showing(player) * 0.9 - 1.0), 60.0)
	check(not sees.call(), "visible while ducking")
	player.weapons.append(Weapon.make(&"pistol"))
	player.held = 1
	Input.action_press("aim")
	await physics_frames(TICKS)
	check(player.height > 1.7 and sees.call(), "did not rise to aim, %.2f m" % player.height)
	Input.action_release("aim")
	await physics_frames(TICKS)
	check(player.height < 1.2 and player.cover != null, "did not duck again")
	await _tap("cover")
	await physics_frames(TICKS)
	check(player.cover == null and player.height > 1.7, "did not leave cover standing")


func test_moves_to_the_end_of_a_wall_and_steps_out_to_aim() -> void:
	var player := await _player(3.0)
	await _tap("cover")
	check(player.cover != null and not player.cover.low, "did not take high cover")
	if player.cover == null:
		return
	Input.action_press("move_right")
	await physics_frames(TICKS * 4)
	Input.action_release("move_right")
	await physics_frames(30)
	var end := player.global_position.x
	check(player.cover != null and end > 1.2 and end < 2.05, "stopped at x %.2f, the wall ends at 2" % end)
	player.weapons.append(Weapon.make(&"pistol"))
	player.held = 1
	Input.action_press("aim")
	await physics_frames(TICKS)
	check(player.global_position.x > end + 0.45, "stepped out only %.2f m" % (player.global_position.x - end))
	Input.action_release("aim")
	await physics_frames(TICKS)
	check(absf(player.global_position.x - end) < 0.15, "did not step back")
	Input.action_press("move_back")
	await physics_frames(TICKS)
	Input.action_release("move_back")
	check(player.cover == null, "still in cover after walking away")


func test_no_cover_in_the_open() -> void:
	_block(Vector3(0, -1, 0), Vector3(200, 2, 200))
	var player := Player.new()
	add_child(player)
	await physics_frames(20)
	await _tap("cover")
	check(player.cover == null, "sheltered behind nothing")
