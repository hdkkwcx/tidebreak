class_name SchoolRule
extends RefCounted
## The fixed rule of Hollin Road High School, in one place:
## - inside the gates weapons stay away: Player puts hers in the bag and strikes nobody, constables and guards do not fire or swing;
## - pupils cannot be hurt anywhere, and neither can anybody else while they are on the campus. Bullets and blows pass them by,
##   Pedestrian.take_damage() lets nothing through, and Population has them step out of the way of cars;
## - no job, fight or road block is set near the campus (SideJobs, Dispatch).
## Everything that could break it asks here. It also knows the school day.

const GATES := 3.4  # metres from the front edge of the plot to the railings
const PUPILS := &"pupils"  # the group of everyone it protects wherever they go
const KEEP_OFF := 70.0  # no job is set this near the campus
const WARNING := 1.6  # seconds before a car driven by Ines would reach a pupil at which they jump aside
const TRAFFIC_WARNING := 0.7  # for other cars, which follow the bends of their road
const REMINDER := "Hollin Road High School: weapons stay in the bag inside the gates."
const NEAR_SCHOOL := 430.0  # pupils walk the streets this far out
const SCHOOL_RUNS: Array[Vector2] = [Vector2(7.4, 8.4), Vector2(15.2, 16.9)]
const DAY := Vector2(7.3, 17.0)  # while most of the people near the campus are there for the school
const BELLS: Array[float] = [8.33, 10.33, 10.67, 12.0, 13.0, 15.25]

static var site: WorldMap.Site  # none until the second island is there

static var _into: Transform3D


static func open(on: WorldMap) -> void:
	for each in on.sites:
		if each.kind == &"school":
			site = each
			_into = each.front.affine_inverse()


static func close() -> void:
	site = null


## Whether a place lies inside the gates. A margin above 0 takes in the ground round the campus as well.
static func covers(at: Vector3, margin := 0.0) -> bool:
	if site == null:
		return false
	var p := _into * at
	return absf(p.x) < site.width * 0.5 + margin and p.z > GATES - margin and p.z < site.depth + margin and absf(p.y) < 40.0


## Whether nothing may hurt somebody: pupils always, the rest of the bystanders on the campus.
static func spares(who: Object) -> bool:
	var person := who as Pedestrian
	return person != null and (person.is_in_group(PUPILS) or site != null and covers(person.global_position))


## Whether somebody armed has to leave somebody else alone.
static func holds_back(who: Node3D, from: Node3D) -> bool:
	return site != null and (covers(who.global_position) or from != null and covers(from.global_position))


## Whether no job, fight or road block may be put at a place.
static func is_off_limits(at: Vector3) -> bool:
	return covers(at, KEEP_OFF)


static func in_session(hour: float, day: int) -> bool:
	return not DailyLife.is_weekend(day) and hour > DAY.x and hour < DAY.y


## The least share of all the people there can be who are out near the campus: a full school however quiet the district is.
static func crowd(at: Vector3, hour: float, day: int) -> float:
	return 0.92 if site != null and in_session(hour, day) and covers(at, 60.0) else 0.0


## The chance that someone met in a street is on the way to school or back.
static func pupils_about(at: Vector3, hour: float, day: int) -> float:
	if site == null or DailyLife.is_weekend(day) or not SCHOOL_RUNS.any(func(run: Vector2) -> bool: return hour > run.x and hour < run.y):
		return 0.0
	return 0.55 * smoothstep(NEAR_SCHOOL, NEAR_SCHOOL * 0.4, at.distance_to(site.front.origin))


## Whether the bell goes between two times of a school day.
static func rings(before: float, now: float, day: int) -> bool:
	return not DailyLife.is_weekend(day) and now - before < 0.5 and BELLS.any(func(bell: float) -> bool: return before < bell and now >= bell)


## Which way somebody has to jump to be out of a car's way, with the length in metres to go, or zero if it will miss them.
static func way_out(person: Vector3, car: Car) -> Vector3:
	var flat := Vector3(car.linear_velocity.x, 0.0, car.linear_velocity.z)
	var pace := flat.length()
	var offset := person - car.global_position
	if pace < 1.0 or absf(offset.y) > 2.5:
		return Vector3.ZERO
	var along := offset.dot(flat) / pace
	if along < -car.body_size.z * 0.5 - 0.6 or along > car.body_size.z * 0.5 + 1.0 + pace * (WARNING if car.driver else TRAFFIC_WARNING):
		return Vector3.ZERO
	var side := (flat / pace).cross(Vector3.UP)
	var across := offset.dot(side)
	var short := car.body_size.x * 0.5 + 0.85 - absf(across)
	return side * (short if across >= 0.0 else -short) if short > 0.0 else Vector3.ZERO
