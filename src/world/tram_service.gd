class_name TramService
extends Node3D
## Runs the trams of Skelmar. Every tram has its place on a line at any time; only those near Ines are real, with a body that
## drives, stops and opens its doors. The others go by the timetable. It also carries her along when she rides, and seats passengers.

const BECOMES_REAL := 430.0  # metres from her
const FADES_AT := 520.0  # beyond this a real one goes back to being a number
const UNSEEN := 400.0  # from here on nobody notices one appear in a street
const HELD_AT := 330.0  # one that may not appear yet waits here for its chance
const MOST_REAL := 12
const PLAN_EVERY := 0.5
const FARE := 2
const MOST_WRECKS := 3
const WRECK_STAYS := 20.0  # seconds
const CLOSE := 45.0  # metres a tram keeps from the next while both are only numbers
const SEATED := 70.0  # metres up to which one sees who sits inside
const MOST_SEATED := 13
const ANIMATED := 30.0
const BY_DEPOT := 260.0  # as near as this she may see them come and go
const CALLED_HOME := 600.0  # metres before the last stop from which one may be sent home
## Places for passengers: [x, z, degrees, clip]. Turned by 0 degrees they look ahead.
const PLACES: Array[Array] = [[-0.86, -1.66, 0.0, &"Sitting_Idle"], [0.86, 0.86, 180.0, &"Sitting_Idle"], [-0.83, 4.2, -90.0, &"Sitting_Talking"], [0.86, -0.86, 0.0, &"Sitting_Idle"],
	[-0.41, 1.66, 180.0, &"Sitting_Idle"], [-0.62, -3.3, -90.0, &"Idle_TalkingPhone"], [0.83, -4.2, 90.0, &"Sitting_Idle"], [-0.86, 0.86, 180.0, &"Sitting_Idle"],
	[-0.62, 2.7, -60.0, &"Idle_FoldArms"], [-0.83, -5.0, -90.0, &"Sitting_Idle"], [0.83, 5.0, 90.0, &"Sitting_Idle"]]


## One tram of the timetable.
class Run:
	var line: TramLines.Line
	var seconds := 0.0  # into its round
	var along := 0.0
	var tram: Tram  # while it is real
	var full := 0.5
	var bound := 0  # -1 on its way home to the depot, 1 on its way out of it


class Seat:
	var model: CharacterModel
	var tram: Tram


var game: Game
var day: DayCycle
var lines: TramLines
var graph: RoadGraph
var signals: TrafficSignals
var first_road := 0
var first_junction := 0
var runs: Array[Run] = []
var real: Array[Tram] = []
var rider: Tram  # the one Ines is in
var wrecks: Array[TramWreck] = []
var held := false  # no tram runs while a race uses or crosses their streets

var _spare: Array[Tram] = []
var _asleep: Array[Tram] = []  # in the depot
var _sleeping := 0
var _arrived: Array[Tram] = []  # come to rest in the hall in this tick
var _wait := 0.0
var _hour := -1.0
var _was_at := Vector3.INF
var _fresh := 2  # plans during which trams may appear anywhere, because she has only just arrived herself
var _paid := false
var _seats: Array[Seat] = []
var _refresh := 0.0
var _boarding: Array[Array] = []  # [pedestrian, tram]
var _rng := RandomNumberGenerator.new()


func _init(on: Game, clock: DayCycle, plan: TramLines, of: Atlas.Region) -> void:
	game = on
	day = clock
	lines = plan
	graph = on.graph
	signals = on.population.signals
	first_road = of.first_road
	first_junction = of.first_junction
	process_physics_priority = 10  # after she has taken her own step


func _ready() -> void:
	_rng.randomize()
	for at in lines.setbacks:
		graph.setbacks[Vector3i(at.x + first_road, at.y, at.z)] = lines.setbacks[at]
	game.races.roads_taken.connect(_make_way_for_race)


func _exit_tree() -> void:
	_let_go()


func may_go(gate: TramLines.Gate) -> bool:
	return signals.may_go(first_junction + gate.junction, gate.heading, first_road + gate.road)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = PLAN_EVERY
		_plan(PLAN_EVERY)
		_tend_wrecks()
	var player := game.player
	var here := player.global_position
	if rider == null and player.car == null and not player.health.dead:
		for tram in real:
			if tram.global_position.distance_squared_to(here) < 90.0 and tram.holds(here):
				_take_aboard(tram)
	elif rider and (player.car or not _still_in()):
		_let_go()
	for tram in real:
		var away := tram.global_position.distance_to(here)
		if away < 12.0 and tram.state != Tram.State.ROLL and _in_door(tram, here):
			tram.held_open = true
		var before := tram.global_transform
		if tram.tick(delta, away):
			var after := tram.pose()
			tram.global_transform = after
			if tram == rider:
				player.carry(after * before.affine_inverse())
	for tram in _arrived:
		_put_to_bed(tram)
	_arrived.clear()


# --- The timetable ------------------------------------------------------------------------------------------------

func _plan(delta: float) -> void:
	var here := game.player.global_position
	var arrived := not _was_at.is_finite() or _was_at.distance_to(here) > 60.0  # by a jump, not on the road
	if arrived:
		_fresh = 3
	_was_at = here
	_fresh -= 1
	var slept := _hour < 0.0 or absf(wrapf(day.hour - _hour, -12.0, 12.0)) > 0.4
	_hour = day.hour
	if slept:
		for run in runs.duplicate():
			if run.tram == null or run.tram != rider and not _seen(run.tram.global_position):
				_drop(run)
	if held:
		return
	_change_tracks()
	for number: int in lines.lines:
		_staff(number, slept)
	for run in runs:
		if run.tram:
			var way := run.tram.line
			if way == run.line:
				run.along = run.tram.along
			else:  # on the depot's rails: where it leaves the line, or will come on to it
				run.along = way.offset + (maxf(run.tram.along, way.joins) if run.bound > 0 else minf(run.tram.along, way.joins))
			run.seconds = run.line.seconds_at(run.along)
			continue
		var place := run.line.track.place(run.along)
		var away := place.distance_to(here)
		if away < BECOMES_REAL and real.size() < MOST_REAL and _may_appear(run, place, away):
			_make_real(run)
		elif away > HELD_AT and _gap(run) > CLOSE:
			run.seconds = fposmod(run.seconds + delta * _haste(run), run.line.round)
			run.along = run.line.along(run.seconds)
	for i in range(real.size() - 1, -1, -1):
		if real[i] != rider and real[i].global_position.distance_to(here) > FADES_AT:
			_retire(i)
	_fill_depot(here, arrived)
	if real.size() + _spare.size() < 3:  # one at a time, long before they are needed
		_spare.append(_new_tram())


## A race on their streets sends them all home: at its start, behind the curtain, where she cannot see them go.
func _make_way_for_race() -> void:
	var on := false
	for number: int in lines.lines:
		for leg in lines.lines[number].legs:
			on = on or game.races.holds(first_road + leg.road) or Array(graph.links[first_junction + leg.junction]).any(game.races.holds)
	if on and not held:
		for i in range(real.size() - 1, -1, -1):
			if real[i] != rider:
				_retire(i)
	held = on


## Puts as many trams on a line as the hour asks for, and takes them off where nobody is near.
func _staff(number: int, at_once: bool) -> void:
	var line := lines.lines[number]
	var wanted := TramLines.service(number, day.hour)
	var mine := runs.filter(func(run: Run) -> bool: return run.line == line and run.bound >= 0)
	if at_once and mine.is_empty():
		for i in wanted:
			_add(line, fposmod(line.round * i / wanted + day.hour * 3600.0 / 30.0, line.round))
		return
	if number == TramLines.HOME_LINE and _by_depot() and (mine.size() < wanted and _send_out(line) or mine.size() > wanted and _call_home(line, mine)):
		return
	if mine.size() < wanted:
		# In the middle of the longest gap.
		var longest := 0.0
		var from := 0.0
		for run: Run in mine:
			var gap := _gap(run)
			if gap > longest:
				longest = gap
				from = run.along
		var at := fposmod(from + longest * 0.5, line.track.length)
		if mine.is_empty() or line.track.place(at).distance_to(game.player.global_position) > BECOMES_REAL:
			_add(line, line.seconds_at(at))
	elif mine.size() > wanted:
		for run: Run in mine:
			if run.tram == null:
				_drop(run)
				return


# --- To the depot and out of it ------------------------------------------------------------------------------------

func _by_depot() -> bool:
	return lines._home != null and lines._home.middle().distance_to(game.player.global_position) < BY_DEPOT


## A tram from the front of the hall sets out, one at a time.
func _send_out(line: TramLines.Line) -> bool:
	if real.size() >= MOST_REAL or runs.any(func(run: Run) -> bool: return run.bound > 0):
		return false
	for way in lines.ways_out:
		var tram := _standing_at(way)
		if tram == null or not tram in _asleep:
			continue
		_asleep.erase(tram)
		_sleeping -= 1
		_add(line, line.seconds_at(way.offset + way.joins))
		var run := runs[-1]
		run.bound = 1
		run.tram = tram
		run.full = 0.0
		tram.start(way, way.berth)
		tram.speed = 0.0
		tram.full = 0.0
		tram._since_start = 0.0
		real.append(tram)
		tram.refresh(day.night > 0.3, 999.0)
		return true
	return false


## The next tram that comes to the last stop before the depot goes home from there.
func _call_home(line: TramLines.Line, mine: Array) -> bool:
	if runs.filter(func(run: Run) -> bool: return run.bound < 0).size() >= lines.ways_home.size() or _way_home() == null:
		return false
	var way := lines.ways_home[0]
	var best: Run
	var least := CALLED_HOME
	for run: Run in mine:
		var left := fposmod(way.offset - run.along, line.track.length)
		if run.bound == 0 and left < least and (run.tram == null or run.tram != rider):
			least = left
			best = run
	if best == null:
		return false
	best.bound = -1
	if best.tram:
		best.tram.destination = way.board
	return true


## A way home with a free place at its end, that no other tram is on.
func _way_home() -> TramLines.Line:
	for way in lines.ways_home:
		if _standing_at(way) == null and not real.any(func(tram: Tram) -> bool: return tram.line == way):
			return way
	return null


## The tram in the hall at the depot's end of a way.
func _standing_at(way: TramLines.Line) -> Tram:
	var place := way.track.place(way.berth)
	for tram in _asleep + real:
		if tram.global_position.distance_to(place) < 5.0:
			return tram
	return null


## Moves trams from the line to the depot's rails and back, on the stretch where both are the same.
func _change_tracks() -> void:
	for run: Run in runs.duplicate():
		if run.bound == 0:
			continue
		var tram := run.tram
		if run.bound > 0:
			if tram == null:
				run.bound = 0
			elif tram.along > tram.line.joins + TramLines.NOSE + 1.0:
				tram.change_to(run.line, tram.along + tram.line.offset)
				tram.full = 0.1
				run.bound = 0
			continue
		if tram and tram.line != run.line:
			continue
		var way := lines.ways_home[0]
		var at := fposmod(run.along - way.offset if tram == null else tram.along - way.offset, run.line.track.length)
		var last := way.gates[0].halt - TramLines.NOSE - 9.0  # before it asks for the junction as a tram of the line
		if at > way.joins + 200.0:  # not there yet
			if tram and tram != rider:
				tram.destination = way.board
		elif tram == null:
			if at > last:
				runs.erase(run)
		elif tram == rider or at > last:
			run.bound = 0  # she is taken where she wanted to go
			tram.destination = ""
		elif tram.state == Tram.State.ROLL and tram.line.halts[tram.stop_at] != _last_halt(way):
			way = _way_home()
			if way:
				tram.change_to(way, at)


## Where the last stop before the depot is on the line.
func _last_halt(way: TramLines.Line) -> float:
	for halt in lines.lines[TramLines.HOME_LINE].halts:
		if halt > way.offset and halt < way.offset + way.joins:
			return halt
	return -1.0


## Called by a tram that has reached its place in the hall.
func came_home(tram: Tram) -> void:
	if not tram in _arrived:
		_arrived.append(tram)


func _put_to_bed(tram: Tram) -> void:
	for run: Run in runs.duplicate():
		if run.tram == tram:
			runs.erase(run)
	for seat in _seats:
		if seat.tram == tram:
			seat.tram = null
			seat.model.visible = false
	real.erase(tram)
	tram.park(tram.global_transform)
	_asleep.append(tram)
	_sleeping = maxi(_sleeping, _asleep.size())


func _add(line: TramLines.Line, seconds: float) -> void:
	var run := Run.new()
	run.line = line
	run.seconds = seconds
	run.along = line.along(seconds)
	run.full = _crowd(day.hour)
	runs.append(run)


func _drop(run: Run) -> void:
	if run.tram:
		_retire(real.find(run.tram))
	runs.erase(run)


static func _crowd(hour: float) -> float:
	if hour > 6.5 and hour < 9.5 or hour > 15.3 and hour < 18.8:
		return randf_range(0.75, 1.0)
	return randf_range(0.3, 0.6) if hour > 6.0 and hour < 22.0 else randf_range(0.0, 0.3)


## Metres to the next tram of the same line.
func _gap(run: Run) -> float:
	var best := run.line.track.length
	for other in runs:
		if other != run and other.line == run.line:
			best = minf(best, fposmod(other.along - run.along, run.line.track.length))
	return best


## Those that come too close to the next one dawdle, and those left behind hurry.
func _haste(run: Run) -> float:
	var mean := run.line.track.length / maxf(TramLines.service(run.line.number, day.hour), 1.0)
	return clampf(remap(_gap(run) / mean, 0.4, 1.6, 0.75, 1.25), 0.75, 1.25)


## The trams that have no work stand in the hall of the depot, while she is near enough to see them. They come one at a time and only
## where she cannot see it happen; if she has just been set down here, they are all there at once.
func _fill_depot(here: Vector3, at_once: bool) -> void:
	if lines._home == null:
		return
	var away := lines._home.middle().distance_to(here)
	if away > 260.0 and not _asleep.is_empty():
		_spare.append(_asleep.pop_back())
		_spare[-1].put_away()
	elif away < 220.0:
		if _asleep.is_empty():
			var out := TramLines.service(1, day.hour) + TramLines.service(2, day.hour)
			_sleeping = clampi(roundi(8.0 - out * 0.32), 2, 8)
		var berths := TramDepot.berths(lines._home)
		for berth in berths:
			if _asleep.size() >= _sleeping:
				break
			if (_asleep + real).any(func(one: Tram) -> bool: return one.global_position.distance_to(berth.origin) < 5.0):
				continue
			if not at_once and _in_sight(berth):
				break
			var tram: Tram = _spare.pop_back() if not _spare.is_empty() else _new_tram()
			tram.park(berth)
			_asleep.append(tram)
			if not at_once:
				break


## Whether she could see any part of a tram standing there: in the picture, with no wall in between.
func _in_sight(at: Transform3D) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	for along: float in [-6.5, 0.0, 6.5]:
		for high: float in [0.8, 2.8]:
			var point := at * Vector3(0, high, along)
			if camera.is_position_in_frustum(point) and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)).is_empty():
				return true
	return false


# --- Real ones ----------------------------------------------------------------------------------------------------

func _new_tram() -> Tram:
	var tram := Tram.new()
	tram.service = self
	tram.position = Vector3(SkelmarMap.MIDDLE.x, -80.0, SkelmarMap.MIDDLE.y)
	add_child(tram)
	return tram


func _seen(at: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or at.distance_to(camera.global_position) > UNSEEN:
		return false
	return camera.is_position_in_frustum(at + Vector3.UP * 1.5)


func _may_appear(run: Run, place: Vector3, away: float) -> bool:
	for tram in real:
		if tram.global_position.distance_to(place) < 20.0:
			return false
	for wreck in wrecks:
		if wreck.global_position.distance_to(place) < 40.0:
			return false
	for gate in run.line.gates:  # not in the middle of a junction
		if fposmod(run.along + Tram.NOSE - gate.halt + 1.0, run.line.track.length) < fposmod(gate.leave - gate.halt, run.line.track.length) + 18.0:
			return false
	var pose := run.line.track.pose(run.along)
	if _fresh <= 0 and away < UNSEEN and (_seen(place) or _seen(pose * Vector3(0, 0, 7.0)) or _seen(pose * Vector3(0, 0, -7.0))):
		return false
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.5, 1.4, 15.5)
	query.shape = box
	query.transform = pose * Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0))
	query.collision_mask = 0b110
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _make_real(run: Run) -> void:
	var tram: Tram = _spare.pop_back() if not _spare.is_empty() else _new_tram()
	tram.start(run.line, run.along)
	tram.full = run.full
	run.tram = tram
	real.append(tram)
	tram.refresh(day.night > 0.3, 999.0)


func _retire(i: int) -> void:
	var tram := real[i]
	for run: Run in runs.duplicate():
		if run.tram == tram:
			run.tram = null
			if run.bound < 0 and tram.line != run.line:
				runs.erase(run)
	for seat in _seats:
		if seat.tram == tram:
			seat.tram = null
			seat.model.visible = false
	real.remove_at(i)
	tram.put_away()
	_spare.append(tram)


## Knocks a tram off its rails. It leaves the timetable, and a loose shell takes its place. Returns null if Ines is inside.
func derail(tram: Tram) -> TramWreck:
	if tram == rider or not tram.visible:
		return null
	var at := tram.global_transform
	var going := -at.basis.z * tram.speed
	var inside := roundi(tram.full * 3.0) if tram in real else 0
	var wreck := TramWreck.new(tram.shell(), at.translated(Vector3.UP * 0.2))  # or it would start inside the road
	if tram in real:
		for run: Run in runs.duplicate():
			if run.tram == tram:
				_drop(run)
	elif tram in _asleep:
		_asleep.erase(tram)
		_sleeping -= 1
		tram.put_away()
		_spare.append(tram)
	while wrecks.size() >= MOST_WRECKS:
		_clear_away(wrecks[0])
	add_child(wreck)
	wreck.linear_velocity = going
	wreck.reset_physics_interpolation()
	wrecks.append(wreck)
	wreck.set_meta(&"inside", inside)
	return wreck


## Those who were inside climb out once it lies still. The shell goes when nobody sees it, or when she is far away.
func _tend_wrecks() -> void:
	for wreck: TramWreck in wrecks.duplicate():
		var inside: int = wreck.get_meta(&"inside")
		if inside > 0 and wreck.age > 1.5 and wreck.linear_velocity.length() < 1.0:
			wreck.set_meta(&"inside", inside - 1)
			var side := 2.6 if inside % 2 == 0 else -2.6
			var out := wreck.global_position + wreck.global_basis.z.slide(Vector3.UP).normalized() * (inside - 2) * 2.5 + wreck.global_basis.z.cross(Vector3.UP).normalized() * side
			var before := game.population.people.size()
			if game.population.step_off(Vector3(out.x, wreck.global_position.y + 0.1, out.z)) and game.population.people.size() > before:
				(game.population.people[-1] as Pedestrian).flee(wreck.global_position)
		var away := wreck.global_position.distance_to(game.player.global_position)
		if away > UNSEEN or wreck.age > WRECK_STAYS and away > 60.0 and not _seen(wreck.global_position) or wreck.global_position.y < -20.0:
			_clear_away(wreck)


func _clear_away(wreck: TramWreck) -> void:
	wrecks.erase(wreck)
	wreck.queue_free()


# --- Ines aboard --------------------------------------------------------------------------------------------------

## Whether she stands in one of its doorways, or is about to.
static func _in_door(tram: Tram, at: Vector3) -> bool:
	var p := tram.global_transform.affine_inverse() * at
	var patience := 1.3 if tram.state == Tram.State.OPEN and tram._clock > TramLines.DWELL + 8.0 else 1.6
	return p.x > 0.6 and p.x < patience and p.y > -0.4 and p.y < 1.5 and absf(absf(p.z) - TramLines.DOOR) < 0.85


func _take_aboard(tram: Tram) -> void:
	rider = tram
	tram.ridden = true
	_paid = false
	game.player.aboard = tram
	game.player.platform_floor_layers = 0  # it is this service that moves her, not the floor
	game.player.platform_wall_layers = 0
	game.player.rig.cabin = tram
	Rain.in_cabin = true


func _let_go() -> void:
	if rider:
		rider.ridden = false
	rider = null
	Rain.in_cabin = false
	if is_instance_valid(game) and is_instance_valid(game.player):
		game.player.aboard = null
		game.player.platform_floor_layers = 0xFFFFFFFF
		game.player.rig.cabin = null


## She may walk about in it as she likes, but while it rolls she cannot fall out, whatever happens.
func _still_in() -> bool:
	var player := game.player
	if rider.holds(player.global_position):
		return true
	if rider.state != Tram.State.ROLL or player.global_position.distance_to(rider.global_position) > 9.0:
		return false  # got off, or was taken somewhere else
	var p := rider.global_transform.affine_inverse() * player.global_position
	player.global_position = rider.global_transform * Vector3(clampf(p.x, -0.75, 0.75), clampf(p.y, TramModel.FLOOR + 0.01, 1.2), clampf(p.z, -5.2, 5.2))
	return true


## Called by a tram that has come to rest at a platform.
func reached_stop(tram: Tram) -> void:
	if tram.destination != "":  # everybody out
		tram.full = 0.0
		return
	tram.full = clampf(tram.full + _rng.randf_range(-0.25, 0.25), 0.0, _crowd(day.hour) + 0.1)
	var stop := tram.line.stops[tram.stop_at]
	if tram.global_position.distance_to(game.player.global_position) > 90.0:
		return
	var town := game.population
	var going := _rng.randi_range(1, 3)
	for person in town.people:
		if going <= 0:
			break
		if is_instance_valid(person) and person.pose != &"" and person.mood != Pedestrian.Mood.DOWN and absf((stop.at.affine_inverse() * person.global_position).z + float(stop.berths[tram.line.number])) < 9.0 \
				and lines.near_stop(person.global_position):
			going -= 1
			_boarding.append([person, tram])


## Someone who is inside becomes one of the passengers, who are only there to be seen.
func _swallow(person: Pedestrian) -> void:
	game.population.people.erase(person)
	person.queue_free()


## The doors have shut and it sets off.
func left_stop(tram: Tram) -> void:
	for person: Variant in game.population.people.duplicate():
		if is_instance_valid(person) and tram.holds(person.global_position):
			_swallow(person)
	for pair in _boarding:
		if pair[1] == tram and is_instance_valid(pair[0]) and (pair[0] as Pedestrian)._door.is_finite():
			(pair[0] as Pedestrian)._door = Vector3.INF  # missed it
			(pair[0] as Pedestrian).pose = &"Stand"
	_boarding = _boarding.filter(func(pair: Array) -> bool: return pair[1] != tram)
	if tram != rider:
		return
	if not _paid:
		_paid = true
		if game.profile.spend(FARE):
			game.hud.note("Tram", "Fare: %d marks" % FARE)
		else:
			game.hud.note("Tram", "No fare. The driver looks the other way.")
	game.hud.note("Next stop", tram.line.stops[tram.stop_at].name)


## Those who wait walk to the door once it is open, and a few passengers get off.
func _board() -> void:
	for i in range(_boarding.size() - 1, -1, -1):
		var person: Variant = _boarding[i][0]
		var tram: Tram = _boarding[i][1]
		if not is_instance_valid(person) or tram.line == null:
			_boarding.remove_at(i)
			continue
		var who := person as Pedestrian
		if tram.state != Tram.State.OPEN or who.mood == Pedestrian.Mood.FLEE:
			continue
		if who.pose != &"":
			if tram._clock > 1.0:
				var p := tram.global_transform.affine_inverse() * who.global_position
				game.population.send_in(who, tram.by_door(0 if p.z < 0.0 else 1, 0.35))
	for tram in real:
		if tram.state != Tram.State.OPEN and tram.state != Tram.State.CLOSING:
			continue
		tram.held_open = false
		if tram.global_position.distance_to(game.player.global_position) > 100.0:
			continue
		for person: Variant in game.population.people.duplicate():
			if not is_instance_valid(person) or person.global_position.distance_squared_to(tram.global_position) > 80.0:
				continue
			if person._door.is_finite() and tram.holds(person.global_position) and (tram.global_transform.affine_inverse() * person.global_position).x < 0.85:
				_swallow(person)
			elif _in_door(tram, person.global_position):
				if tram._clock > TramLines.DWELL + 20.0 and tram.state == Tram.State.OPEN:
					_swallow(person)  # stuck there, and the tram behind is waiting
				else:
					tram.held_open = true
	for tram in real:
		if tram.state == Tram.State.OPEN and tram._clock > 0.4 and not tram.has_meta(&"let_out") and tram.global_position.distance_to(game.player.global_position) < 80.0:
			tram.set_meta(&"let_out", true)
			for which in 2:
				if tram.full > 0.1 and _rng.randf() < 0.45:
					game.population.step_off(tram.by_door(which, 0.35))
		elif tram.state == Tram.State.ROLL and tram.has_meta(&"let_out"):
			tram.remove_meta(&"let_out")


## Something has stood on the track for long. People are rung away, drivers who came from elsewhere back up, and cars nobody watches are
## towed. A van on its round or a fire engine is none of the ordinary traffic: it and the tram used to wait for each other.
func make_way(tram: Tram, who: Node3D) -> void:
	if who is Pedestrian:
		(who as Pedestrian).flee(tram.global_position)
		return
	if who is Car and (who as Car).driver == null and tram.global_basis.z.dot((who as Car).global_basis.z) < 0.5:
		for child in who.get_children():
			if child is TrafficDriver:
				(child as TrafficDriver).give_way()
	if who is Car and tram.blocked_for > 25.0 and (who as Car) in game.population.cars and (who as Car).driver == null:
		game.population._on_stranded(who)
	elif who is Trailer and tram.blocked_for > 25.0:
		game.population.tow_trailer(who as Trailer)


# --- Passengers, lamps, sounds ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var here := game.player.global_position
	for tram in real:
		tram.sound(delta)
	_refresh -= delta
	if _refresh > 0.0:
		return
	_refresh = 0.12
	for tram in real:
		tram.refresh(day.night > 0.3, tram.global_position.distance_to(here))
	_board()
	_seat(here)


## One change at a time: a passenger is made, or moves to the tram that needs one most.
func _seat(here: Vector3) -> void:
	var near := real.filter(func(tram: Tram) -> bool: return tram.global_position.distance_squared_to(here) < SEATED * SEATED)
	near.sort_custom(func(a: Tram, b: Tram) -> bool: return a.global_position.distance_squared_to(here) < b.global_position.distance_squared_to(here))
	var left := MOST_SEATED
	var idle: Array[Seat] = []
	for seat in _seats:
		if seat.tram and not seat.tram in near:
			seat.tram = null
			seat.model.visible = false
		if seat.tram == null:
			idle.append(seat)
		else:
			var away := seat.tram.global_position.distance_to(here)
			_animate(seat.model, away < ANIMATED)
	for tram: Tram in near:
		var wanted := mini(mini(roundi(tram.full * PLACES.size()), left), 7 if tram == near[0] else 4)
		var mine := _seats.filter(func(seat: Seat) -> bool: return seat.tram == tram)
		left -= wanted
		if mine.size() < wanted:
			# Nobody pops up in front of her while the tram stands beside her with its doors shut.
			var seat: Seat = idle.pop_back() if not idle.is_empty() else null
			if seat == null and _seats.size() < MOST_SEATED:
				seat = Seat.new()
				seat.model = CharacterModel.create(CharacterModel.random_look(_rng, &"civilian"))
				_seats.append(seat)
			if seat:
				_sit(seat, tram, mine)
			return
		if mine.size() > wanted + (1 if tram.full > 0.0 else 0) and tram.state == Tram.State.OPEN:
			(mine[-1] as Seat).tram = null
			(mine[-1] as Seat).model.visible = false
			return


func _sit(seat: Seat, tram: Tram, others: Array) -> void:
	var taken := others.map(func(other: Seat) -> int: return other.model.get_meta(&"place"))
	for i in PLACES.size():
		var k := (i + tram.get_index()) % PLACES.size()
		if k in taken:
			continue
		var place := PLACES[k]
		var model := seat.model
		if model.get_parent() != tram:
			if model.get_parent():
				model.get_parent().remove_child(model)
			tram.add_child(model)
		model.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(place[2])), Vector3(place[0], TramModel.FLOOR, place[1]))
		model.reset_physics_interpolation()
		model.set_meta(&"place", k)
		model.visible = true
		model.process_mode = Node.PROCESS_MODE_INHERIT
		model.play(place[3], 0.0)
		seat.tram = tram
		return


static func _animate(model: CharacterModel, on: bool) -> void:
	var mode := Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	if model.process_mode != mode:
		model.process_mode = mode
		if not on:
			model._show_full(false)
