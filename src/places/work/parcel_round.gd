class_name ParcelRound
extends DriveShift
## A loaded van and five doors, in the order she likes, against the clock. What breaks on the way comes off the pay.
## Mission wants its steps in a fixed order, so each of the five is "one more parcel", and leads to whichever open door is
## nearest, or to the one she has set as her waypoint.

const DOORS := 5
const RATE := 100.0  # marks a minute, before the grade
const PER_DOOR := 14.0  # seconds from the wheel to the door and back
const PACE := 9.4
const SLACK: Array[float] = [1.35, 1.28, 1.22, 1.16]  # how much more than that she has, by grade
const REACH := 60.0  # metres from the van a parcel is carried
const STAYS := 14.0  # this near to a door the goal does not change any more
const NEARER := 45.0  # nor for another that is only a little closer
const CHOSEN := 25.0  # a waypoint this near to a door means that door
const LIVERIES := {&"garage": Color(0.84, 0.84, 0.82, 0.0), &"landfall_garage": Color(0.20, 0.29, 0.40, 0.1)}
const BROKE: Array[String] = ["Something in the back has become two things.", "That was glass. That was glass, before.", "The heavy one is on top of the light one now.", "'This way up,' it says. It is a matter of opinion."]

var from := &"garage"
var doors: Array[Transform3D] = []  # on the pavement, looking at the road
var open: Array[int] = []
var feel := RideFeel.new()
var par := 0.0  # seconds a steady driver takes
var left := 0.0
var rng := RandomNumberGenerator.new()

var _part := &""
var _aim := 0
var _dropped: Array[MeshInstance3D] = []
var _said := 0.0


func begin() -> void:
	kind = &"parcels"
	scrap = "The van is scrap, and so is the post"
	feel.tender = 0.75  # it is packed well
	feel.mends = 0.0  # nothing in there gets well again
	feel.brakes = 7.6
	feel.bends = 7.0
	if doors.is_empty():
		rng.randomize()
		plan()
	open.assign(range(doors.size()))
	left = ceilf(par * SLACK[grade] / 10.0) * 10.0
	var boss := "Dray" if from == &"landfall_garage" else "Coldwell"
	var steps: Array[Dictionary] = [{"goal": "Take the loaded van", "kind": "flag", "flag": &"done", "part": &"van", "at": game.places[from].origin,
		"lines": [[boss, "Five doors, and the order is yours. They are all on the chart. It rattles if you do, so do not."]]}]
	for i in doors.size():
		steps.append({"goal": "", "kind": "use", "part": &"door", "at": doors[0].origin, "radius": 2.6, "seconds": 0.9})
	steps.append({"goal": "Take the van back to %s" % Places.title(from), "kind": "flag", "flag": &"done", "part": &"home", "at": game.places[from].origin})
	bring(&"van", kerb_before(from), LIVERIES[from])
	run("Parcel Round", steps)


## Five kerbs round the garage, well apart, and what a steady driver needs for them.
func plan() -> void:
	var home := game.places[from].origin
	doors.clear()
	var apart := 170.0
	while doors.size() < DOORS:
		var kerb := game.jobs._kerb(home, 130.0, 560.0)
		if doors.all(func(door: Transform3D) -> bool: return door.origin.distance_to(kerb.origin) > apart):
			doors.append(game.jobs._pavement(kerb))
		apart *= 0.97  # a small island has only so many corners
	par = 0.0
	var at := home
	var rest := doors.duplicate()
	while not rest.is_empty():
		rest.sort_custom(func(a: Transform3D, b: Transform3D) -> bool: return a.origin.distance_squared_to(at) < b.origin.distance_squared_to(at))
		var next: Transform3D = rest.pop_front()
		par += game.jobs._drive_length(at, next.origin) / PACE + PER_DOOR
		at = next.origin
	par += 10.0  # to walk to the van


func _on_step(index: int, step: Dictionary) -> void:
	if _part == &"door":
		_hand_in()
	_part = step.part
	match _part:
		&"door":
			if open.size() == DOORS and is_instance_valid(car):
				feel.watch(car)
			_aim = _nearest()
			step.goal = "Parcel %d of %d, to any door you like" % [index, DOORS]
			_point(step)
		&"home": game.hud.stops = []


## One parcel has reached its door.
func _hand_in() -> void:
	open.erase(_aim)
	pay(par / 60.0 * RATE * 0.86 / DOORS * feel.level)
	AudioDirector.play_ui(&"ui_money")
	game.player.act(&"Interact", 0.6)
	var box := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(0.42, 0.28, 0.32)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.58, 0.44, 0.29)
	paper.roughness = 0.9
	shape.material = paper
	box.mesh = shape
	box.transform = doors[_aim] * Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.0, 0.14, 0.75))
	box.visibility_range_end = 60.0
	game.add_child(box)
	_dropped.append(box)
	AudioDirector.play_at(&"trunk_lid", box.position, -14.0)


func _nearest() -> int:
	var best := open[0]
	for i in open:
		if doors[i].origin.distance_to(game.player.global_position) < doors[best].origin.distance_to(game.player.global_position):
			best = i
	return best


## Keeps the goal on a door she means: the one she stands at, the one she has marked, or else the nearest.
func _point(step: Dictionary) -> void:
	var here := game.player.global_position
	if not open.has(_aim) or here.distance_to(doors[_aim].origin) > STAYS:
		var near := _nearest()
		if not open.has(_aim) or doors[near].origin.distance_to(here) < minf(doors[_aim].origin.distance_to(here) - NEARER, doors[_aim].origin.distance_to(here) * 0.7) or doors[near].origin.distance_to(here) < STAYS:
			_aim = near
		for i in open:
			if game.interface.waypoint.is_finite() and Course._flat(game.interface.waypoint, doors[i].origin) < CHOSEN and doors[near].origin.distance_to(here) >= STAYS:
				_aim = i
	var with_her := is_aboard() or not is_instance_valid(car) or car.global_position.distance_to(doors[_aim].origin) < REACH
	step.at = doors[_aim].origin if with_her else car.global_position
	step.radius = 2.6 if with_her else -1.0
	var rest: Array[Vector3] = []
	for i in open:
		if i != _aim or not with_her:
			rest.append(doors[i].origin)
	game.hud.stops = rest


func _watch(delta: float) -> void:
	_said -= delta
	var step := mission.current()
	if step.is_empty():
		return
	match _part:
		&"van":
			step.at = car.global_position
			if is_aboard():
				mission.raise_flag(&"done")
		&"door":
			left -= delta
			_drive_on(delta)
			_point(step)
			if left <= 0.0:
				mission.fail("Out of time. The rest goes back on the rack")
				return
		&"home":
			_drive_on(delta)
			var at := game.places[from] * Vector3(0, 0, -6.0)
			step.at = at if is_aboard() else car.global_position
			if has_drawn_up(at, 14.0):
				pay(par / 60.0 * RATE * 0.14 * feel.level)
				mission.raise_flag(&"done")
	_show()


func _drive_on(delta: float) -> void:
	if feel.step(delta) == &"knock" and _said <= 0.0:
		_said = 6.0
		Events.message.emit(BROKE[rng.randi() % BROKE.size()], 3.0)


func _show() -> void:
	var shown := {"title": "Parcel round", "right": "%d marks" % earned, "gauge": feel.level, "gauge_name": "Load", "gauge_words": "%d%% in one piece" % roundi(feel.level * 100.0)}
	if _part == &"door":
		shown.left = maxf(left, 0.0)
	game.hud.shift = shown


func _clear() -> void:
	feel.leave()
	for box in _dropped:
		if is_instance_valid(box):
			box.queue_free()
	_dropped.clear()
