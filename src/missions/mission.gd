class_name Mission
extends Node
## Runs one mission as a list of steps. Each step has a goal; some are checkpoints to restart from.
##
## Step keys: goal (text shown), kind, and what that kind needs:
##   reach   at: Vector3, radius: float, by_car: bool (optional), slow: bool (optional, must be nearly stopped)
##   board   finished when she is at the helm of a boat
##   wait    seconds: float
##   flag    flag: StringName, count: int (optional) - finished by calling raise_flag
##   escape  finished when heat is back to 0
##   use     at: Vector3, radius: float, seconds: float - hold interact at a spot. With call: StringName, ringing that contact
##           from within CALL_RANGE does it too, and away: String is what they say to a call from anywhere else
##   slip    at: Vector3, radius: float - get that far away without being seen, or put down everyone who saw her. In the
##           second case seen_goal is shown. bonus: int is paid, and unseen lines said, only if nobody ever saw her
## Optional on any step: checkpoint: bool, limit: float (seconds), lines: Array of [speaker, text] said as it begins,
## after: the same, said once it is done, gives: StringName, a weapon she has from then on, guards: int, and armed: StringName, what they
## carry instead of pistols, quarry: StringName, the kind of car of someone to chase, and meets: StringName, who from Cast is there.
## sentries: Array[PackedVector2Array], rounds for guards on watch (see FerryHall.ROUNDS), who stay for the steps after it.
## boat: StringName, a boat that waits for her at the jetty named by berth: StringName (see Berths.JETTIES).
## Chapter two adds: on_foot: bool and afloat: bool, how she has to arrive. meets with stands: [spot from the front of the plot, degrees],
## where that person waits (0 degrees looks at the street). until: a time of day or tide that is waited for behind a dark screen, see
## MissionDirector.WAITS. shadow: StringName, the kind of car to follow unnoticed, and to: the place it goes. wheels: StringName, a vehicle
## that stands at the place to be taken, and needs_wheels on the steps that need it whole. with: StringName, who rides beside her, and
## leaves: StringName, a car put ready if she has none. room and floor: which room the sentries watch, and how high it lies.
## Guards on a step with a place come out around that place instead of around her. lies: a place in the water where the step's boat waits. barge: the court's barge sets off, keeps_barge: and stays.
## Chapter three adds craft, needs_craft and plane, see StoryThree.
## A step with where: &"berth" is at that jetty. A step with where: &"quarry" instead of a place happens at the car that was chased.

signal step_started(index: int, step: Dictionary)
signal line_spoken(speaker: String, text: String)
signal succeeded(id: StringName, reward: int)
signal failed(reason: String)

const CALL_RANGE := 25.0

var id := &""
var title := ""
var reward := 0
var steps: Array[Dictionary] = []

var index := -1
var checkpoint := 0
var running := false
var step_time := 0.0
var use_time := 0.0

## Set by the game: () -> Dictionary with position: Vector3, in_car: bool, heat: int, using: bool.
var read_state := func() -> Dictionary: return {"position": Vector3.ZERO, "in_car": false, "heat": 0, "using": false}  # and afloat: bool in a boat, seen: bool, foes: int, while guards are on watch

var _flags: Dictionary[StringName, int] = {}
var _called := false


func begin(from := 0) -> void:
	running = true
	checkpoint = from
	_enter(from)


func retry() -> void:
	begin(checkpoint)


func fail(reason: String) -> void:
	if running:
		running = false
		failed.emit(reason)


func raise_flag(flag: StringName) -> void:
	if running:
		_flags[flag] = _flags.get(flag, 0) + 1


## Goes on with a later step at once, because those before it have nothing left to do.
func skip_to(next: int) -> void:
	if running and next > index and next < steps.size():
		_enter(next)


## Ines rings someone. Returns "" if the job was not waiting for that call, "done" if it was, or else what they answer.
func ring(contact: StringName) -> String:
	var step := current()
	if step.get("call", &"") != contact:
		return ""
	if (read_state.call().position as Vector3).distance_to(step.at) > CALL_RANGE:
		return step.away
	_called = true
	return "done"


## True while she stands where the step wants interact held.
func can_use() -> bool:
	var step := current()
	if step.get("kind", "") != "use":
		return false
	var state: Dictionary = read_state.call()
	return state.position.distance_to(step.at) <= step.radius and not state.in_car


func current() -> Dictionary:
	return steps[index] if running and index >= 0 and index < steps.size() else {}


func time_left() -> float:
	var step := current()
	return maxf(step.limit - step_time, 0.0) if step.has("limit") else INF


func _physics_process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if not running:
		return
	step_time += delta
	_track_use(delta)
	var step := steps[index]
	if _is_done(step):
		_say(step.get("after", []))
		if step.kind == "slip" and not read_state.call().get("seen", false):
			reward += step.get("bonus", 0)
			_say(step.get("unseen", []))
		if index + 1 >= steps.size():
			running = false
			succeeded.emit(id, reward)
		else:
			_enter(index + 1)
	elif step.has("limit") and step_time >= step.limit:
		fail("Out of time")


func _enter(next: int) -> void:
	index = next
	step_time = 0.0
	use_time = 0.0
	_called = false
	_flags.clear()
	var step := steps[index]
	if step.get("checkpoint", false):
		checkpoint = index
	step_started.emit(index, step)
	_say(step.get("lines", []))


func _say(lines: Array) -> void:
	for line: Array in lines:
		line_spoken.emit(line[0], line[1])


func _track_use(delta: float) -> void:
	if steps[index].kind == "use":
		use_time = use_time + delta if can_use() and read_state.call().get("using", false) else 0.0


func _is_done(step: Dictionary) -> bool:
	var state: Dictionary = read_state.call()
	match step.kind:
		"reach":
			if step.get("by_car", false) and not state.in_car:
				return false
			if step.get("needs_wheels", false) and not state.get("in_wheels", false):
				return false
			if step.get("on_foot", false) and state.in_car or step.get("afloat", false) and not state.get("afloat", false):
				return false
			if step.get("slow", false) and state.get("speed", 0.0) > 2.0:
				return false
			return state.position.distance_to(step.at) <= step.radius
		"board":
			return state.get("afloat", false)
		"wait":
			return step_time >= step.seconds
		"flag":
			return _flags.get(step.flag, 0) >= step.get("count", 1)
		"escape":
			return state.heat == 0
		"slip":
			return state.get("foes", 0) == 0 if state.get("seen", false) else state.position.distance_to(step.at) > step.radius
		"use":
			return _called or use_time >= step.seconds
	push_error("Mission %s: unknown step kind '%s'" % [id, step.kind])
	return false
