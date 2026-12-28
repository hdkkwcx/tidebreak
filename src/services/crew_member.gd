class_name CrewMember
extends Pedestrian
## Someone from the ambulance or the fire engine at work: goes where the call sends them and does what it says there. Off duty,
## or once hurt, they are passers-by like everybody else.

const PACE := 2.1
const TURNS := 1.1  # radians a second at most while pushing something
const LOOKS_OUT := 2.4  # seconds ahead in which a car would be too close to step out in front of

var on_duty := true
var way := PackedVector3Array()  # points still to walk to
var pace := PACE
var doing := &"Stand"  # clip shown while standing
var facing := Vector3.INF  # what they look at while standing
var pushes := false  # with both hands on something
var ducks := false  # shots near by: stays low where they are
var ride: Car
var stood := 0.0  # seconds without getting any further on the way

var _last := Vector3.INF


func is_there() -> bool:
	return way.is_empty()


func _on_noise(at: Vector3, radius: float, source: Node) -> void:
	if not on_duty:
		super(at, radius, source)


func flee(from: Vector3) -> void:
	on_duty = false
	super(from)


func _physics_process(delta: float) -> void:
	if not on_duty or mood == Mood.DOWN:
		super(delta)
		return
	var ahead := Vector3.ZERO
	var fast := 0.0
	if not ducks and not way.is_empty():
		ahead = way[0] - global_position
		ahead.y = 0.0
		if ahead.length() < (0.16 if way.size() == 1 else 0.45):
			way.remove_at(0)
			ahead = way[0] - global_position if not way.is_empty() else Vector3.ZERO
			ahead.y = 0.0
		if not way.is_empty() and not _must_wait(ahead.normalized()):
			fast = pace if way.size() > 1 else minf(pace, 0.4 + ahead.length() * 2.5)
	if way.is_empty() or _last.distance_to(global_position) > 0.25:
		_last = global_position
		stood = 0.0
	elif fast > 0.0:
		stood += delta
	var before := rotation.y
	if pushes and fast > 0.0:  # what they push swings round with them, so they turn first and go on then
		fast *= clampf(1.0 - absf(angle_difference(before, atan2(-ahead.x, -ahead.z))) * 1.1, 0.0, 1.0)
		if fast < 0.2:
			fast = 0.0
			rotation.y = rotate_toward(before, atan2(-ahead.x, -ahead.z), TURNS * delta)
			before = rotation.y
			stood = 0.0
	_walk(ahead, fast, delta)
	if pushes:
		rotation.y = rotate_toward(before, rotation.y, TURNS * delta)
	if way.is_empty() and facing.is_finite():
		var look := facing - global_position
		if Vector2(look.x, look.z).length() > 0.1:
			rotation.y = lerp_angle(rotation.y, atan2(-look.x, -look.z), 1.0 - exp(-6.0 * delta))


func _show_gait(moving: float) -> void:
	if ducks and moving < 0.3:
		model.play(&"Crouch_Idle", 0.25)
	elif moving < 0.2 and way.is_empty():
		model.play(doing, 0.3)
	elif pushes:
		model.play(&"Walk_Carry", 0.25, clampf(moving / model.clip_speed(&"Walk_Carry"), 0.5, 1.9))
	else:
		model.move(moving)


## Whether a car is about to pass where the next step leads. One who is in its way already had better walk on.
func _must_wait(heading: Vector3) -> bool:
	var next := global_position + heading * 1.3
	for node in get_tree().get_nodes_in_group("vehicles"):
		var car := node as Car
		if car == ride or car.global_position.distance_squared_to(global_position) > 2500.0:
			continue
		var flat := Vector3(car.linear_velocity.x, 0.0, car.linear_velocity.z)
		var speed := flat.length()
		if speed < 2.0:
			continue
		var side := (flat / speed).cross(Vector3.UP)
		var offset := next - car.global_position
		var along := offset.dot(flat) / speed
		if absf(offset.y) > 2.5 or along < -car.body_size.z * 0.5 or along > car.body_size.z * 0.5 + speed * LOOKS_OUT:
			continue
		var wide := car.body_size.x * 0.5 + 0.8
		if absf(offset.dot(side)) < wide and absf((global_position - car.global_position).dot(side)) >= wide - 0.2:
			return true
	return false
