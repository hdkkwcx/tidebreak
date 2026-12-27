class_name Heat
extends Node
## How badly the constabulary wants Ines. Crimes only count once someone who saw them reports it.
## Levels run 0 to 5. Police search around the last confirmed sighting, and the search cools once she stays unseen.

signal level_changed(level: int)
signal search_moved(centre: Vector3, radius: float)
signal reported(kind: StringName)

const THRESHOLDS: Array[float] = [1.0, 4.0, 10.0, 22.0, 42.0]
const SEARCH_RADIUS: Array[float] = [0.0, 70.0, 110.0, 160.0, 220.0, 290.0]
const COOL_TIME: Array[float] = [0.0, 14.0, 24.0, 38.0, 55.0, 75.0]
const CALL_TIME := 5.0
const WITNESS_RANGE := 45.0

var level := 0
var points := 0.0
var last_seen := Vector3.ZERO
var unseen_for := 0.0
var ease := 1.0  # how much sooner a search ends, for someone who no longer fits the description

## Set by the game: returns the nodes able to see a position within a range.
var find_witnesses := func(_position: Vector3, _range: float) -> Array: return []

## How long people there think before they call, as a share of the usual. Set by the town.
var patience := func(_position: Vector3) -> float: return 1.0

var _calls: Array[Dictionary] = []


func _ready() -> void:
	Events.crime_committed.connect(_on_crime)


func _on_crime(kind: StringName, position: Vector3, severity: float) -> void:
	for witness: Node in find_witnesses.call(position, WITNESS_RANGE):
		if witness.is_in_group("police"):
			_report(kind, position, severity)
			return
		_calls.append({"by": witness, "kind": kind, "at": position, "severity": severity, "left": CALL_TIME * patience.call(position)})
		return


## Police call this every time they have a clear view of the player.
func spotted(position: Vector3) -> void:
	if level == 0:
		return
	last_seen = position
	unseen_for = 0.0
	search_moved.emit(last_seen, search_radius())


func search_radius() -> float:
	return SEARCH_RADIUS[level]


## 0 when just seen, 1 when the search is about to end.
func cooling() -> float:
	return 0.0 if level == 0 else clampf(unseen_for / COOL_TIME[level], 0.0, 1.0)


## Used by missions: the constabulary already knows, so no witness is needed.
func raise_to(target: int, position: Vector3) -> void:
	if target <= level:
		return
	points = maxf(points, THRESHOLDS[target - 1])
	last_seen = position
	unseen_for = 0.0
	_set_level(target)
	search_moved.emit(last_seen, search_radius())


## Somebody who needs no witness tells them, such as an alarm.
func report(kind: StringName, position: Vector3, severity: float) -> void:
	_report(kind, position, severity)


func clear() -> void:
	_calls.clear()
	points = 0.0
	unseen_for = 0.0
	_set_level(0)


func advance(delta: float, player_position: Vector3) -> void:
	for i in range(_calls.size() - 1, -1, -1):
		var call := _calls[i]
		# A witness who is stopped or scared off never finishes the call.
		if not is_instance_valid(call.by) or call.by.is_queued_for_deletion() or call.by.get("silenced") == true:
			_calls.remove_at(i)
			continue
		call.left -= delta
		if call.left <= 0.0:
			_calls.remove_at(i)
			_report(call.kind, call.at, call.severity)
	if level == 0:
		return
	# Staying inside the search area cools at half speed; getting out of it is the way to escape.
	var inside := Vector2(player_position.x - last_seen.x, player_position.z - last_seen.z).length() < search_radius()
	unseen_for += delta * ease * (0.5 if inside else 1.0)
	if unseen_for >= COOL_TIME[level]:
		clear()


func pending_calls() -> int:
	return _calls.size()


func _report(kind: StringName, position: Vector3, severity: float) -> void:
	points += severity
	last_seen = position
	unseen_for = 0.0
	var next := 0
	for threshold in THRESHOLDS:
		if points >= threshold:
			next += 1
	reported.emit(kind)
	_set_level(maxi(next, level))
	search_moved.emit(last_seen, search_radius())


func _set_level(next: int) -> void:
	if next == level:
		return
	level = next
	level_changed.emit(level)
	Events.heat_changed.emit(level)
