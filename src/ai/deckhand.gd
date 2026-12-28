class_name Deckhand
extends Pedestrian
## One of the trawler's crew. Lives on her as a child of the boat, so the sea moves them all together. Goes from post to post on foot;
## frightened, gives up the post for good, and the service puts them over the side.

const PACE := 1.2
const HATCH := 0.46

## Where they are wanted: x and z on the boat, degrees from her bow, and what they do there.
var post := {"at": Vector2.ZERO, "turn": 0.0, "clip": &"Idle", "high": 0.0}
var boat: Trawler

var _way: Array[Vector2] = []
var _driving: DriverPose


func _ready() -> void:
	super()
	collision_mask = 0


## Height of whatever is walked on there.
static func floor_at(p: Vector2) -> float:
	return lerpf(Trawler.FLOOR, Trawler.DECK, clampf((p.y + 1.30) / 1.42, 0.0, 1.0))


## At once, for one just come aboard out of sight, or on foot. The wheelhouse has one door and the stairs behind it lead round the winch.
func send(to: Dictionary, at_once := false) -> void:
	if post == to and not at_once:
		return
	post = to
	_way.clear()
	if at_once:
		position = Vector3(to.at.x, floor_at(to.at) + to.high, to.at.y)
	else:
		var here := Vector2(position.x, position.z)
		const DOOR := Vector2(0, -1.7)
		const FOOT := Vector2(0, 0.4)
		const SIDE := Vector2(-1.7, 0.5)
		if here.y < 0.0:
			_way.append_array([DOOR, FOOT])
		if maxf(here.y, to.at.y) > 0.8:
			_way.append(SIDE if here.y < to.at.y else Vector2(SIDE.x, maxf(here.y, 0.6)))
			_way.append(Vector2(SIDE.x, to.at.y) if here.y < to.at.y else SIDE)
		if to.at.y < 0.0:
			_way.append_array([FOOT, DOOR])
		_way.append(to.at)
	_take_hold(false)


func _physics_process(delta: float) -> void:
	if mood == Mood.DOWN or mood == Mood.FLEE:
		return
	if not _way.is_empty():
		var here := Vector2(position.x, position.z)
		var next := here.move_toward(_way[0], PACE * delta)
		if next.is_equal_approx(_way[0]):
			_way.pop_front()
		else:
			rotation.y = lerp_angle(rotation.y, atan2(-(_way[0] - here).x, -(_way[0] - here).y), 1.0 - exp(-8.0 * delta))
		position = Vector3(next.x, floor_at(next), next.y)
		if model:
			model.move(PACE)
		return
	var driving: bool = post.clip == &"Driving"
	if driving:
		transform = boat.global_transform.affine_inverse() * boat.seat_transform()
	else:
		position = Vector3(post.at.x, floor_at(post.at) + post.high, post.at.y)
		rotation = Vector3(0, lerp_angle(rotation.y, deg_to_rad(post.turn), 1.0 - exp(-6.0 * delta)), 0)
	_take_hold(driving)
	if model:
		model.play(post.clip, 0.3)


func _take_hold(on: bool) -> void:
	if on and _driving == null and model:
		_driving = DriverPose.seat_in(boat, model)
	elif not on and is_instance_valid(_driving):
		_driving.queue_free()
		_driving = null
		rotation = Vector3(0, rotation.y, 0)


## Off the boat and into the town's keeping, at a place in the world with a push. They run or swim from there.
func over_the_side(at: Vector3, push: Vector3, into: Population) -> void:
	_take_hold(false)
	if not is_inside_tree() or mood == Mood.DOWN:
		return
	var other := Pedestrian.new()  # an ordinary person from here on, walls and water included
	other.rng.seed = into.rng.randi()
	other.health.maximum = health.maximum
	var body := model
	if body:
		remove_child(body)
		body.transform = Transform3D.IDENTITY
	other.model = body
	model = null
	other.position = at
	into.add_child(other)
	other.health.current = health.current
	other.velocity = push
	other.flee(at - push)
	into.take_in(other)
	queue_free()
