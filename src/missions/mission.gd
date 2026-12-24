class_name Mission
extends Node
## Runs one mission as a list of steps. Each step has a goal; some are checkpoints to restart from.
##
## Step keys: goal (text shown), kind, and what that kind needs:
##   reach   at: Vector3, radius: float, by_car: bool (optional)
##   wait    seconds: float
##   flag    flag: StringName, count: int (optional) - finished by calling raise_flag
##   escape  finished when heat is back to 0
## Optional on any step: checkpoint: bool, limit: float (seconds), lines: Array of [speaker, text]

signal step_started(index: int, step: Dictionary)
signal line_spoken(speaker: String, text: String)
signal succeeded(id: StringName, reward: int)
signal failed(reason: String)

var id := &""
var title := ""
var reward := 0
var steps: Array[Dictionary] = []

var index := -1
var checkpoint := 0
var running := false
var step_time := 0.0

## Set by the game: () -> Dictionary with position: Vector3, in_car: bool, heat: int.
var read_state := func() -> Dictionary: return {"position": Vector3.ZERO, "in_car": false, "heat": 0}

var _flags: Dictionary[StringName, int] = {}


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
	var step := steps[index]
	if _is_done(step):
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
	_flags.clear()
	var step := steps[index]
	if step.get("checkpoint", false):
		checkpoint = index
	step_started.emit(index, step)
	for line: Array in step.get("lines", []):
		line_spoken.emit(line[0], line[1])


func _is_done(step: Dictionary) -> bool:
	var state: Dictionary = read_state.call()
	match step.kind:
		"reach":
			if step.get("by_car", false) and not state.in_car:
				return false
			return state.position.distance_to(step.at) <= step.radius
		"wait":
			return step_time >= step.seconds
		"flag":
			return _flags.get(step.flag, 0) >= step.get("count", 1)
		"escape":
			return state.heat == 0
	push_error("Mission %s: unknown step kind '%s'" % [id, step.kind])
	return false
