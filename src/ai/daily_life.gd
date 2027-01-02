class_name DailyLife
extends RefCounted
## Who is about in a district at an hour: how many people and cars, what they do for a living, and what the cars are.
## Port Maren has no entries, so it stays as busy at every hour as it always was.

const HOURS: Array[float] = [0.0, 3.0, 5.0, 7.0, 8.5, 10.5, 12.75, 15.0, 17.25, 19.5, 22.0, 24.0]
## Shares of the most people and cars there can be, at those hours of a working day.
const PEOPLE := {
	&"sollen": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],  # nobody strolls on the air base; its garrison is another matter
	&"tarrow": [0.30, 0.22, 0.55, 0.70, 0.75, 0.70, 0.75, 0.70, 0.75, 0.55, 0.42, 0.30],
	&"landfall": [0.28, 0.16, 0.25, 0.45, 0.45, 0.40, 0.55, 0.42, 0.50, 0.50, 0.42, 0.28],
	&"cut": [0.70, 0.18, 0.12, 0.30, 0.45, 0.50, 0.70, 0.55, 0.80, 1.00, 1.00, 0.70],
	&"mercery": [0.10, 0.03, 0.08, 0.55, 1.00, 0.65, 1.00, 0.65, 1.00, 0.50, 0.22, 0.10],
	&"court": [0.22, 0.06, 0.10, 0.45, 0.80, 0.75, 0.95, 0.80, 0.90, 0.70, 0.42, 0.22],
	&"southside": [0.12, 0.04, 0.12, 0.60, 0.70, 0.45, 0.50, 0.60, 0.80, 0.60, 0.28, 0.12],
	&"hollin": [0.05, 0.02, 0.08, 0.40, 0.45, 0.25, 0.25, 0.45, 0.50, 0.35, 0.12, 0.05],
	&"acre": [0.03, 0.02, 0.10, 0.22, 0.22, 0.20, 0.16, 0.20, 0.18, 0.10, 0.05, 0.03],
	&"saltmarsh": [0.03, 0.02, 0.10, 0.20, 0.20, 0.18, 0.18, 0.20, 0.25, 0.18, 0.08, 0.03],
	&"glassback": [0.0, 0.0, 0.02, 0.06, 0.10, 0.14, 0.14, 0.14, 0.10, 0.04, 0.0, 0.0],
	&"sound": [0.0, 0.0, 0.03, 0.10, 0.12, 0.14, 0.16, 0.16, 0.16, 0.10, 0.03, 0.0],
}
const CARS := {
	&"sollen": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	&"tarrow": [0.35, 0.30, 0.60, 0.80, 0.80, 0.75, 0.70, 0.75, 0.80, 0.55, 0.45, 0.35],
	&"landfall": [0.40, 0.30, 0.50, 0.85, 0.90, 0.80, 0.80, 0.85, 0.95, 0.65, 0.50, 0.40],
	&"cut": [0.40, 0.15, 0.20, 0.55, 0.75, 0.65, 0.65, 0.65, 0.85, 0.75, 0.60, 0.40],
	&"mercery": [0.25, 0.12, 0.25, 0.85, 1.00, 0.75, 0.80, 0.80, 1.00, 0.60, 0.40, 0.25],
	&"court": [0.25, 0.12, 0.20, 0.70, 0.90, 0.70, 0.75, 0.75, 0.95, 0.65, 0.40, 0.25],
	&"southside": [0.18, 0.08, 0.20, 0.75, 0.80, 0.50, 0.55, 0.65, 0.90, 0.60, 0.35, 0.18],
	&"hollin": [0.10, 0.05, 0.15, 0.60, 0.60, 0.30, 0.30, 0.45, 0.65, 0.45, 0.20, 0.10],
	&"acre": [0.10, 0.08, 0.20, 0.45, 0.45, 0.40, 0.35, 0.40, 0.50, 0.30, 0.15, 0.10],
	&"saltmarsh": [0.08, 0.05, 0.15, 0.35, 0.35, 0.30, 0.30, 0.30, 0.40, 0.25, 0.12, 0.08],
	&"glassback": [0.06, 0.04, 0.10, 0.25, 0.30, 0.30, 0.30, 0.30, 0.30, 0.18, 0.10, 0.06],
	&"sound": [0.30, 0.20, 0.45, 0.85, 0.85, 0.70, 0.70, 0.75, 0.90, 0.60, 0.40, 0.30],
}
## What people are, by part of the day: [until this hour, {role: weight}]. The last entry also covers the hours after midnight.
const ROLES := {
	&"tarrow": [[24.0, {&"dockworker": 5.0, &"civilian": 2.0, &"office": 0.6}]],
	&"landfall": [[9.0, {&"dockworker": 3.0, &"civilian": 1.0}], [17.0, {&"dockworker": 2.0, &"civilian": 2.0, &"shopkeeper": 1.0}], [24.0, {&"dockworker": 2.0, &"civilian": 2.0, &"gang": 0.6}]],
	&"cut": [[17.0, {&"civilian": 3.0, &"shopkeeper": 2.0, &"dockworker": 1.0, &"office": 1.0}], [24.0, {&"civilian": 4.0, &"office": 1.5, &"gang": 0.4}]],
	&"mercery": [[19.0, {&"office": 5.0, &"civilian": 1.2, &"shopkeeper": 0.5}], [24.0, {&"civilian": 3.0, &"office": 1.0}]],
	&"court": [[18.0, {&"civilian": 3.0, &"office": 3.0, &"shopkeeper": 1.0}], [24.0, {&"civilian": 4.0, &"office": 1.0}]],
	&"southside": [[24.0, {&"civilian": 5.0, &"office": 1.0, &"dockworker": 1.0, &"shopkeeper": 1.0}]],
	&"hollin": [[24.0, {&"civilian": 6.0, &"office": 1.2}]],
	&"acre": [[24.0, {&"dockworker": 2.0, &"civilian": 2.0}]],
	&"saltmarsh": [[24.0, {&"dockworker": 3.0, &"civilian": 2.0}]],
	&"glassback": [[24.0, {&"civilian": 2.0, &"dockworker": 2.0}]],
	&"sound": [[24.0, {&"civilian": 1.0}]],
}
const MIX := {&"tarrow": &"docks", &"landfall": &"docks", &"cut": &"city", &"mercery": &"city", &"court": &"city", &"southside": &"city", &"hollin": &"city", &"acre": &"farm",
	&"saltmarsh": &"farm", &"glassback": &"farm", &"sound": &"docks"}
## At the weekend offices are shut, and the bars, shops and parks do better.
const WEEKEND := {&"mercery": 0.3, &"landfall": 0.7, &"cut": 1.3, &"court": 1.05, &"hollin": 1.25}
const RAIN := 0.5  # share of people who go out in it all the same
const DAYS: Array[String] = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]

## Set by the world.
var hour := 12.0
var day := 0  # counted from a Monday
var wet := false
var district := &""
var district_at := func(_at: Vector3) -> StringName: return &""
var spots_near := func(_at: Vector3, _reach: float) -> Array: return []  # Array of Spot
var is_deserted := func(_at: Vector3) -> bool: return false  # nobody works or waits there for now, whatever the hour
var doors_near := func(_at: Vector3, _reach: float) -> Array: return []  # Array of Transform3D in front of doors, facing the street


## Something somebody does in one place at certain hours: sits on a bench, waits for the tram, sells fish.
class Spot:
	var at: Transform3D  # -Z is where they look
	var clip: StringName
	var role: StringName
	var from := 0.0
	var until := 24.0  # may be less than from: over midnight
	var share := 1.0  # how likely it is taken at any one time
	var days := 0  # 0 every day, 1 working days, 2 weekends, 3 market days, LINER
	var dry := true  # out in the open, so nobody is there in the rain
	var ticket := 0  # tells spots apart
	var way := PackedVector3Array()  # for those who walk instead of staying: their path, at this pace. goes: see Pedestrian
	var pace := 1.4
	var goes := &""
	var rest := 0.0  # how likely they stop for a moment at each turn of the way

	func open(hour_now: float, day_now: int, wet_now: bool) -> bool:
		if dry and wet_now or not DailyLife.is_on(days, day_now):
			return false
		if not (hour_now >= from and hour_now < until if from <= until else hour_now >= from or hour_now < until):
			return false
		# The same people keep a spot for a while, then others may.
		var turn := day_now * 24 + int(hour_now) + ticket % 7
		return absi(hash([ticket, turn / 2])) % 1000 < int(share * 1000.0)


static func spot(at: Transform3D, clip: StringName, role: StringName, hours := Vector2(0, 24), share := 1.0, days := 0, dry := true) -> Spot:
	var out := Spot.new()
	out.at = at
	out.clip = clip
	out.role = role
	out.from = hours.x
	out.until = hours.y
	out.share = share
	out.days = days
	out.dry = dry
	out.ticket = absi(hash(at.origin.snappedf(0.1)))
	return out


static func is_weekend(on: int) -> bool:
	return on % 7 >= 5


const LINER := 4  # for `days`: whenever the liner calls at Tarrowmouth


## Market is held on Wednesdays and Saturdays.
static func is_on(days: int, on: int) -> bool:
	match days:
		1: return not is_weekend(on)
		2: return is_weekend(on)
		3: return on % 7 in [2, 5]
		LINER: return on % 7 in TarrowTimes.SHIPS[&"liner"].days
	return true


static func _share(table: Dictionary, which: StringName, at: float) -> float:
	if not table.has(which):
		return 1.0
	var row: Array = table[which]
	for i in range(1, HOURS.size()):
		if at <= HOURS[i]:
			return lerpf(row[i - 1], row[i], (at - HOURS[i - 1]) / (HOURS[i] - HOURS[i - 1]))
	return row[-1]


func people() -> float:
	var share := _share(PEOPLE, district, hour)
	if PEOPLE.has(district):
		share *= (WEEKEND.get(district, 1.0) if is_weekend(day) else 1.0) * (RAIN if wet else 1.0)
	return clampf(share, 0.0, 1.0)


func cars() -> float:
	var share := _share(CARS, district, hour)
	if CARS.has(district) and is_weekend(day):
		share *= 0.45 if district == &"mercery" else 0.8
	return clampf(share, 0.0, 1.0)


func mix(at: Vector3) -> StringName:
	return MIX.get(district_at.call(at), &"town")


## A role drawn for someone met in this district now, or an empty name where anybody may be met.
func role(rng: RandomNumberGenerator, at: Vector3) -> StringName:
	var school_run := SchoolRule.pupils_about(at, hour, day)
	if school_run > 0.0 and rng.randf() < school_run:
		return &"pupil"
	var parts: Array = ROLES.get(district_at.call(at), [])
	for part: Array in parts:
		if hour <= part[0] and hour >= 4.0 or part == parts[-1]:
			var total := 0.0
			for weight: float in part[1].values():
				total += weight
			var roll := rng.randf() * total
			for name: StringName in part[1]:
				roll -= part[1][name]
				if roll <= 0.0:
					return name
	return &""
