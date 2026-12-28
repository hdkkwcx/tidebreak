class_name TrawlerService
extends Node3D
## Runs the trawler Marthe Elin. Her place follows from the clock (see TrawlerDay). Near Ines she is a real boat with two people aboard,
## further off only a picture of one. It looks ahead for her, carries Ines along on the deck, and makes up a new day when the boat is lost.

const BECOMES_REAL := 600.0  # metres from her
const FADES_AT := 720.0
const SHOWN := 2600.0
const LATE_BY := 1.3  # metres per second more than planned, to make up for lost time
const TOP := 4.9
const GATHERS := 0.35  # metres per second squared
const BRAKES := 0.6
const LOOK_EVERY := 0.2
const LOOK_AHEAD := 46.0  # metres before her bow
const GAP := 7.0  # left between her and whatever she stops for
const LANES: Array[float] = [9.0, -9.0, 15.0, -15.0, 22.0, -22.0]  # metres beside her course
const VEER := 0.3  # metres to the side for each metre ahead
const DEEP := 3.4
const PATIENCE := 7.0  # seconds before a thing that does not move is one to go round
const ALMOST_LEFT := 260.0
const CREW_ROOM := Vector2(1.5, -2.2)

## What the two of them do, by the leg of the day: {at, turn, clip, high}.
const HELM := {"at": Vector2(0, -2.94), "turn": 0.0, "clip": &"Driving", "high": 0.0}
const POSTS := {
	TrawlerDay.Leg.BERTH: [{"at": Vector2(-1.45, 1.2), "turn": 90.0, "clip": &"Idle_FoldArms", "high": 0.0}, {"at": Vector2(-0.62, 3.3), "turn": 90.0, "clip": &"Sitting_Idle", "high": 0.0}],
	TrawlerDay.Leg.OUT: [HELM, {"at": Vector2(-0.62, 3.3), "turn": 90.0, "clip": &"Sitting_Idle", "high": 0.0}],
	TrawlerDay.Leg.TOW: [HELM, {"at": Vector2(1.55, 5.15), "turn": 180.0, "clip": &"Idle_FoldArms", "high": 0.0}],
	TrawlerDay.Leg.HAUL: [HELM, {"at": Vector2(-1.2, 7.75), "turn": 180.0, "clip": &"Interact", "high": 0.0}],
	TrawlerDay.Leg.TURN: [HELM, {"at": Vector2(1.55, 5.15), "turn": 180.0, "clip": &"Idle_FoldArms", "high": 0.0}],
	TrawlerDay.Leg.HOME: [HELM, {"at": Vector2(-1.2, 7.75), "turn": 180.0, "clip": &"Fixing_Kneeling", "high": 0.0}],
}

var game: Game
var day: DayCycle

var along := 0.0  ## metres of her course done
var aside := 0.0  ## metres to the right of it, to get round something
var speed := 0.0
var trawler: Trawler  ## while she is real, and also once she is taken, until she is given up
var hers := false  ## in Ines's hands, or nobody's: no longer going by the clock
var crew: Array[Deckhand] = []  # skipper, deckhand

var _picture := VehicleModel.new()
var _plank: AnimatableBody3D
var _plank_out := 1.0
var _gulls: Gulls
var _look := PhysicsShapeQueryParameters3D.new()
var _box := BoxShape3D.new()
var _look_wait := 0.0
var _free := LOOK_AHEAD  # metres of clear water before her bow
var _stands := 0.0  # seconds that something has been in the way
var _lane := 0.0
var _horn := 0.0
var _gull_wait := 0.0
var _said := 0.0
var _hour := -1.0
var _was := Transform3D.IDENTITY  # her deck a tick ago
var _astern := 0.0


func _init(of: Game = null, by: DayCycle = null) -> void:
	game = of
	day = by


func _ready() -> void:
	process_physics_priority = -5  # before Ines moves, as the deck does
	var spec := CarSpec.named(&"trawler")
	_picture.build(spec.model, spec.wheel_positions)
	_picture.put(&"paint", spec.paints[0])
	_picture.visible = false
	add_child(_picture)
	for part in _picture.get_children():
		if part is GeometryInstance3D and part.name != &"Far" and part.name != &"Lid":
			(part as Node3D).visible = false  # never close enough to be looked at
	_look.shape = _box
	_look.collision_mask = 0b110
	_gulls = Gulls.flock(9)
	_gulls.visible = false
	add_child(_gulls)
	_build_plank()
	game.player.entered_car.connect(_on_entered)
	game.player.exited_car.connect(_on_exited)
	if not is_lost():
		_settle()


func _exit_tree() -> void:
	_step_off()


## She was taken or sunk, and the owners need until the next day to find another.
func is_lost() -> bool:
	return game.profile.trawler_lost >= 0


## Metres of the course she should have done by now.
func due() -> float:
	var at := TrawlerDay.due(day.hour)
	if at < 1.0 and along > 1.0 or at < along - 40.0:
		return TrawlerDay.length()  # late: the old day is finished first
	return at


## What they are at.
func leg() -> TrawlerDay.Leg:
	return TrawlerDay.leg_at(along, day.hour)


## Where she is, real or not, at the height of the sea.
func place() -> Transform3D:
	if is_instance_valid(trawler):
		return trawler.global_transform
	var at := _course()
	at.origin.y = Sea.height(at.origin.x, at.origin.z) - CarSpec.named(&"trawler").draft
	return at


func holds(at: Vector3) -> bool:
	return is_instance_valid(trawler) and trawler.over_deck(at)


func _physics_process(delta: float) -> void:
	if game.map == null:
		return
	_said -= delta
	if is_lost():
		_wait_for_another()
	else:
		_keep_time(delta)
	if is_instance_valid(trawler):
		_tend(delta)
	else:
		_picture.visible = not is_lost() and _away(_course().origin) < SHOWN
		if _picture.visible:
			_picture.global_transform = place()
		_gulls.visible = false
	_carry()
	_move_plank(delta)


# --- By the clock -------------------------------------------------------------------------------------------------

func _keep_time(delta: float) -> void:
	var jumped := _hour >= 0.0 and fposmod(day.hour - _hour, 24.0) > 0.04 and fposmod(day.hour - _hour, 24.0) < 23.99
	_hour = day.hour
	if jumped and game.player.on_deck == null and not hers:
		_settle()
	if hers:
		return
	if along > TrawlerDay.length() - 0.5 and day.hour > TrawlerDay.LEAVES and day.hour < TrawlerDay.HOME_BY:
		along = 0.0
	var goal := due()
	var runs := day.hours_per_second / TrawlerDay.HOURS_PER_SECOND
	var soon := day.hour + speed / BRAKES * 0.5 * TrawlerDay.HOURS_PER_SECOND  # so that she has stopped when the plan stops
	var rate := minf(_rate_at(day.hour), _rate_at(soon)) * runs
	if goal != TrawlerDay.due(day.hour):
		rate = 0.0
	var wanted := clampf(rate + clampf((goal - along) * 0.08, -rate, LATE_BY if leg() == TrawlerDay.Leg.TOW else TOP), 0.0, TOP)
	if goal > along + 15.0 and rate == 0.0:
		wanted = TrawlerDay.STEAMING
	var end := _limit()
	wanted = minf(wanted, sqrt(2.0 * 0.12 * maxf(end - along, 0.0)))
	if is_instance_valid(trawler):
		_look_out(delta)
		if _astern > 0.0:
			_astern -= delta
			wanted = -1.0 if along > 4.0 and _is_clear(along, aside, -14.0) else 0.0
		else:
			wanted = minf(wanted, sqrt(2.0 * BRAKES * maxf(_free - GAP, 0.0)))
		speed = move_toward(speed, wanted, (GATHERS if wanted > speed else BRAKES) * delta)
		# Pushed off her place, she waits for herself.
		var off := trawler.global_position - _course().origin
		if Vector2(off.x, off.z).length() < 6.0:
			along = clampf(along + speed * delta, 0.0, end if speed > 0.0 else INF)
		var before := aside
		aside = move_toward(aside, _lane, absf(speed) * VEER * delta)
		_guide(delta, (aside - before) / delta)
	else:
		aside = 0.0
		_lane = 0.0
		speed = rate
		# Nobody is near: she makes up for what was lost, at once if nobody can see it.
		along = minf(move_toward(along, goal, (rate + (4.0 if _away(_course().origin) < SHOWN else 1e6)) * delta), end)
		if _away(_course().origin) < BECOMES_REAL:
			_make_real()


## Metres per second that the plan asks for.
static func _rate_at(hour: float) -> float:
	return maxf(TrawlerDay.due(hour + 0.002) - TrawlerDay.due(hour), 0.0) / (0.002 / TrawlerDay.HOURS_PER_SECOND)


## Straight to where the hour wants her.
func _settle() -> void:
	along = 0.0
	along = minf(TrawlerDay.due(day.hour), _limit())
	aside = 0.0
	_lane = 0.0
	_astern = 0.0
	speed = 0.0
	if is_instance_valid(trawler) and not hers:
		_unmake()
	_plank_out = 1.0 if _lies() else 0.0


func _lies() -> bool:
	return not is_lost() and not hers and (along < 0.5 or along > TrawlerDay.length() - 0.5)


## While others need the harbour she stays at the quay, or waits outside.
func _limit() -> float:
	var mouth := TrawlerDay.mouth()
	if along < 0.5 and (_harbour_busy() or _plank_out > 0.01 and TrawlerDay.due(day.hour) > 0.0 and is_instance_valid(trawler) and _tread_on_plank()):
		return 0.0
	if along > mouth.x and along <= mouth.y and _harbour_busy():
		return mouth.y
	return TrawlerDay.length()


func _harbour_busy() -> bool:
	if game.races and game.races.running != &"" and game.races.course(game.races.running).get("boat", false):
		return true
	var mission := game.director.mission
	return mission != null and mission.steps.any(func(step: Dictionary) -> bool: return step.has("boat") or step.has("berth"))


func _course() -> Transform3D:
	return TrawlerDay.pose(along, aside)


func _away(at: Vector3) -> float:
	return at.distance_to(game.player.global_position)


# --- As a real boat -----------------------------------------------------------------------------------------------

func _make_real() -> void:
	trawler = Car.create(&"trawler") as Trawler
	trawler.transform = place_of_picture()
	trawler.crewed = true
	trawler.engine_on = true
	game.add_child(trawler)
	trawler.linear_velocity = -trawler.basis.z * speed
	_was = trawler.global_transform
	_look.exclude = [trawler.get_rid()]
	_free = LOOK_AHEAD
	_stands = 0.0
	_picture.visible = false
	var looks := RandomNumberGenerator.new()
	for i in 2:
		looks.seed = 4100 + i * 7  # the same two every day
		var hand := Deckhand.new()
		hand.boat = trawler
		hand.model = CharacterModel.create(CharacterModel.random_look(looks, &"dockworker"))
		trawler.add_child(hand)
		hand.send(POSTS[leg()][i], true)
		crew.append(hand)
	_guide(1.0, 0.0)


func place_of_picture() -> Transform3D:
	var at := _course()
	at.origin.y = Sea.height(at.origin.x, at.origin.z) - CarSpec.named(&"trawler").draft
	return at


func _unmake() -> void:
	_step_off()
	if is_instance_valid(trawler):
		trawler.queue_free()
	trawler = null
	crew.clear()


## Tells the helm where it wants her now.
func _guide(delta: float, sideways: float) -> void:
	var at := _course()
	var next := TrawlerDay.pose(along + 2.0, aside)
	var bend := (-at.basis.z).signed_angle_to(-next.basis.z, Vector3.UP) / 2.0
	var veer := clampf(atan2(sideways, maxf(absf(speed), 0.8)), -0.4, 0.4)
	trawler.pace = -at.basis.z * speed + at.basis.x * sideways
	at.basis = Basis(Vector3.UP, -veer) * at.basis
	trawler.goal = at
	trawler.swing = bend * speed
	trawler.throttle = trawler.throttle_for(speed)
	trawler.handbrake = false


func _tend(delta: float) -> void:
	if _away(trawler.global_position) > FADES_AT and not hers and game.player.on_deck == null:
		_unmake()
		return
	if hers:
		trawler.show_gear(false, false)
		_gulls.visible = false
		if trawler.wrecked and game.player.car != trawler:
			_lose()
		return
	if trawler.wrecked or crew.any(func(hand: Deckhand) -> bool: return not is_instance_valid(hand) or hand.mood in [Pedestrian.Mood.FLEE, Pedestrian.Mood.DOWN]):
		_abandon()
		return
	var now := leg()
	trawler.show_gear(now == TrawlerDay.Leg.TOW, now == TrawlerDay.Leg.HAUL)
	for i in 2:
		crew[i].send(POSTS[now][i])
	var fishing := now in [TrawlerDay.Leg.TOW, TrawlerDay.Leg.HAUL, TrawlerDay.Leg.TURN] and day.hour > 6.5
	_gulls.visible = fishing
	if fishing:
		_gulls.global_position = trawler.global_transform * Vector3(0, 3.5, 16.0)
		_gull_wait -= delta
		if _gull_wait <= 0.0:
			_gull_wait = randf_range(2.5, 8.0)
			AudioDirector.play_at(&"gull", _gulls.global_position + Vector3(randf_range(-8, 8), 5, randf_range(-8, 8)), -4.0, randf_range(0.92, 1.1))


## What lies before her. She slows down for it, sounds the horn, and goes round it if it stays.
func _look_out(delta: float) -> void:
	_horn -= delta
	_look_wait -= delta
	if _look_wait > 0.0:
		return
	_look_wait = LOOK_EVERY
	if absf(speed) < 0.05 and TrawlerDay.due(day.hour) - along < 0.05:
		_free = LOOK_AHEAD
		return
	_free = _clear_for(_lane)
	if _free >= LOOK_AHEAD:
		_stands = 0.0
		if _lane != 0.0 and _is_clear(along - 12.0, 0.0, LOOK_AHEAD + 22.0) and _clear_for(0.0) >= LOOK_AHEAD:
			_lane = 0.0
		return
	_stands += LOOK_EVERY
	if _horn <= 0.0 and _free < 30.0:
		_horn = 14.0
		AudioDirector.play_at(&"ferry_horn", trawler.global_transform * Vector3(0, 7, -2), 0.0, 1.45)
	if _stands < (1.0 if _free > 24.0 else PATIENCE) or _astern > 0.0:
		return
	for lane in LANES:
		if _lane_is_good(lane) and _clear_for(lane) >= LOOK_AHEAD:
			_lane = lane
			_stands = 0.0
			return
	if _free < 30.0:  # too close to swing round it
		_lane = aside
		_astern = 12.0


## Metres free before the bow, up to LOOK_AHEAD, on the way over to a line `lane` metres beside the course.
func _clear_for(lane: float) -> float:
	var steps: Array[float] = [6.0, 12.0, 20.0, 30.0, LOOK_AHEAD]
	var last := 0.0
	for reach in steps:
		for at: float in [last, reach]:
			if not _is_clear(along + last, move_toward(aside, lane, at * VEER), reach - last):
				return last
		last = reach
	return LOOK_AHEAD


## Whether a stretch ahead of the bow (or behind the stern, if it is negative) has nobody and nothing in it.
func _is_clear(from: float, off: float, long: float) -> bool:
	var half: float = trawler.body_size.z * 0.5
	var middle := from + (half if long > 0.0 else -half) + long * 0.5
	var at := TrawlerDay.pose(clampf(middle, 0.0, TrawlerDay.length()), off)
	_box.size = Vector3(trawler.body_size.x + 2.4, 5.0, absf(long))
	_look.transform = at.translated(Vector3.UP * 0.4)
	for hit in trawler.get_world_3d().direct_space_state.intersect_shape(_look, 6):
		var body: Object = hit.collider
		if body is Deckhand or body == game.player and game.player.on_deck == trawler or not body is CharacterBody3D and not body is Car and not body is AnimatableBody3D:
			continue
		return false
	return true


func _lane_is_good(lane: float) -> bool:
	if lane == _lane or absf(lane - aside) < 6.0:
		return false
	for ahead: float in [0.0, 15.0, 30.0, 45.0, 60.0]:
		for side: float in [-4.0, 4.0]:
			var at := TrawlerDay.pose(along + ahead, lane + side).origin
			if Sea.depth(at.x, at.z) < DEEP:
				return false
	return true


# --- Ines on deck -------------------------------------------------------------------------------------------------

func _carry() -> void:
	var player := game.player
	if not is_instance_valid(trawler) or trawler.is_queued_for_deletion():
		_step_off()
		return
	var now := trawler.global_transform
	if player.on_deck == trawler:
		player.carry(now * _was.affine_inverse())
	_was = now
	var stands := _stands_on_her()
	if stands and player.on_deck == null:
		player.on_deck = trawler
		player.velocity -= trawler.linear_velocity * Vector3(1, 0, 1)
		player.platform_floor_layers = 0  # it is this service that moves her, not the floor
		player.platform_wall_layers = 0
		if not hers and _said <= 0.0:
			_said = 40.0
			Events.message.emit("Skipper: You there! This is a working boat, not a ferry." if _lies() or crew.size() < 2 else "Skipper: How did you — no. Sit down, touch nothing, mind the winch.", 4.0)
	elif not stands and player.on_deck == trawler:
		_step_off()


func _stands_on_her() -> bool:
	var player := game.player
	if player.car or player.health.dead or player.swimming or not trawler.over_deck(player.global_position):
		return false
	var from := player.global_position + Vector3.UP * 0.5
	var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.1, 0b101, [player.get_rid()]))
	if hit.is_empty():
		return player.on_deck == trawler  # in the air over it
	return hit.collider == trawler


func _step_off() -> void:
	if not is_instance_valid(game) or not is_instance_valid(game.player) or game.player.on_deck == null:
		return
	var player := game.player
	if is_instance_valid(trawler) and player.car == null and _away(trawler.global_position) < 14.0:  # not when she was set down elsewhere
		player.velocity += trawler.linear_velocity * Vector3(1, 0, 1)
	player.on_deck = null
	player.platform_floor_layers = 0xFFFFFFFF


func _on_exited(car: Car) -> void:
	if car == trawler:
		game.player.velocity = Vector3.ZERO


# --- Taken, left, sunk --------------------------------------------------------------------------------------------

func _on_entered(car: Car) -> void:
	if car != trawler or hers:
		return
	Events.message.emit("Skipper: That is my boat! Forty years I have — oh, for pity's sake. Jump, lad!", 4.5)
	_abandon()


## The crew leave her to whoever wants her. Nobody but the calendar brings another.
func _abandon() -> void:
	hers = true
	trawler.crewed = false
	trawler.engine_on = game.player.car == trawler  # so that the game counts it as stolen under way
	trawler.throttle = 0.0
	var at := trawler.global_transform
	var berth := _plank_place()
	var by_quay := berth.origin.distance_to(at.origin) < 14.0
	for i in crew.size():
		var hand := crew[i]
		if not is_instance_valid(hand) or hand.mood == Pedestrian.Mood.DOWN:
			continue
		if by_quay:
			hand.over_the_side(berth * Vector3(-1.4 - i, 0.1, 2.0 + i * 1.5), -berth.basis.x * 3.0, game.population)
		else:
			var side := -1.0 if i == 0 else 1.0
			hand.over_the_side(at * Vector3(side * 4.0, 4.4, CREW_ROOM.y + i * 6.0), at.basis.x * side * 3.0 + Vector3.UP * 2.0 + trawler.linear_velocity, game.population)
	crew.clear()
	if game.profile.trawler_lost < 0:
		game.profile.trawler_lost = game.profile.day


## Another is found once the next working day has begun, and only where nobody sees her come.
func _wait_for_another() -> void:
	if game.profile.day <= game.profile.trawler_lost or day.hour < TrawlerDay.LEAVES - 2.0 and game.profile.day == game.profile.trawler_lost + 1:
		return
	if is_instance_valid(trawler) and (game.player.car == trawler or game.player.on_deck == trawler or _away(trawler.global_position) < ALMOST_LEFT or game.population._in_view(trawler.global_position)):
		return
	var at := TrawlerDay.pose(TrawlerDay.due(day.hour)).origin
	if _away(at) < ALMOST_LEFT or game.population._in_view(at):
		return
	_unmake()
	hers = false
	game.profile.trawler_lost = -1
	_settle()


func _lose() -> void:
	if game.profile.trawler_lost < 0:
		game.profile.trawler_lost = game.profile.day


# --- The gangway --------------------------------------------------------------------------------------------------

const PLANK := Vector2(0.95, 4.1)  # metres wide and long
const PLANK_Z := 3.3  # along her from amidships


## At the edge of the quay beside her, x towards the water.
func _plank_place() -> Transform3D:
	var berth := TrawlerDay.berth()
	return Transform3D(berth.basis, berth * Vector3(-TrawlerDay.OFF_QUAY, 0, PLANK_Z) + Vector3.UP * WorldMap.QUAY_HEIGHT)


func _build_plank() -> void:
	_plank = AnimatableBody3D.new()
	_plank.sync_to_physics = false
	_plank.collision_layer = 1
	_plank.collision_mask = 0
	_plank.set_meta(&"underfoot", &"wood")
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.27, 0.18)
	wood.roughness = 0.9
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.72, 0.52, 0.16)
	iron.roughness = 0.6
	for part: Array in [[Vector3(PLANK.y, 0.07, PLANK.x), Vector3.ZERO, wood], [Vector3(PLANK.y, 0.05, 0.05), Vector3(0, 0.95, -PLANK.x * 0.5), iron], [Vector3(PLANK.y, 0.05, 0.05), Vector3(0, 0.95, PLANK.x * 0.5), iron]]:
		_add_part(part[0], part[1], part[2])
	for x: float in [-1.9, -0.65, 0.65, 1.9]:
		for z: float in [-PLANK.x * 0.5, PLANK.x * 0.5]:
			_add_part(Vector3(0.05, 0.95, 0.05), Vector3(x, 0.48, z), iron)
		_add_part(Vector3(0.05, 0.03, PLANK.x), Vector3(x * 0.8, 0.045, 0), wood)
	var shape := BoxShape3D.new()
	shape.size = Vector3(PLANK.y, 0.07, PLANK.x)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	_plank.add_child(collider)
	_plank_out = 1.0 if _lies() else 0.0
	add_child(_plank)
	_set_plank()


func _add_part(size: Vector3, at: Vector3, look: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	box.material = look
	var part := MeshInstance3D.new()
	part.mesh = box
	part.position = at
	part.visibility_range_end = 160.0
	_plank.add_child(part)


func _tread_on_plank() -> bool:
	var p := _plank.global_transform.affine_inverse() * game.player.global_position
	return absf(p.x) < PLANK.y * 0.5 + 0.3 and absf(p.z) < 0.9 and absf(p.y) < 1.5


## Put out when she is fast, drawn back onto the quay before she leaves.
func _move_plank(delta: float) -> void:
	var out := 1.0 if _lies() and TrawlerDay.due(day.hour) in [0.0, TrawlerDay.length()] and speed < 0.05 else 0.0
	if out < 1.0 and _tread_on_plank():
		return
	if _plank_out != out:
		_plank_out = move_toward(_plank_out, out, delta / 3.0)
		_set_plank()


func _set_plank() -> void:
	var place := _plank_place()
	var drop := 1.30  # from the quay down to just over her rail
	var slope := atan2(drop, sqrt(PLANK.y ** 2 - drop ** 2))
	var tip := smoothstep(0.35, 1.0, _plank_out) * slope
	var slide := lerpf(-PLANK.y * 0.5 - 0.6, cos(slope) * PLANK.y * 0.5 - 0.35, _plank_out)
	var lower := lerpf(0.05, 0.07 - drop * 0.5 + 0.12, smoothstep(0.35, 1.0, _plank_out))
	_plank.global_transform = place * Transform3D(Basis(Vector3.BACK, -tip), Vector3(slide, lower, 0))
