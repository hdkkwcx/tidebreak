class_name PortJobs
extends Node
## Paid work at Tarrowmouth. SideJobs offers it with the rest while Ines is on Skelmar, runs it and saves it; here is what each kind consists of and what it needs beside her.

const KINDS: Array[StringName] = [&"smuggle", &"crane", &"seal", &"tow"]
const BUOY := Vector2(-2060, 1560)  # in the island's metres, outside the western mole
const LANDING := Vector3(3340, 0, 540)  # below the first bridges of The Cut
const BOXES := 4  # in a crane shift
const BOX_PAY := 150  # for each, set down without a sound
const SHIP_STAYS := 1.5  # hours the ship has to lie there yet for a shift to be worth beginning
const DARK := Vector2(20.0, 4.0)  # the customs house is shut, and nobody counts containers
const SEALED := [&"containers", 480.0, 24.0]  # where the container with the seal stands, as in TarrowFleet.READY
const FETCHED := [&"fuel", 300.0, 15.0]  # and where the barge fetches it
const ROOM_FOR_ERROR := 7.0  # metres
const PATROL: Array[PackedVector2Array] = [  # from the front of the customs house: one in the hall, one in the store
	[Vector2(8.0, 20.6), Vector2(8.0, 12.0), Vector2(-3.0, 10.8), Vector2(-3.0, 15.0), Vector2(8.0, 12.0)],
	[Vector2(7.0, 35.0), Vector2(7.0, 26.6), Vector2(19.0, 27.4), Vector2(19.4, 35.6), Vector2(19.0, 27.4), Vector2(7.0, 26.6)],
]
const ADRIFT := Vector2(-760, 1960)  # where the lighter waits, clear of the way the ships take
const BROUGHT := Vector2(-955, 1470)  # and where it is wanted, between the floating dock and the liner's berth
const BROUGHT_WITHIN := 20.0
const BROUGHT_AT := 1.3  # metres per second: it takes its time about stopping, so she has to think of that early
const ALONGSIDE := 12.0  # metres from the buoy
const LOADING := 5.0  # seconds to fish the crates out
const NOTICED := 0.65  # how often the wardens' launch has seen her
const CARGO: Array[String] = ["Forty bottles without a label, and no questions.", "Lamp oil, the sort that is never declared.", "Watches. All of them say a different time.", "Seed potatoes. They are very insistent that it is seed potatoes."]

var port: TarrowPort
var game: Game

var _skiff: Boat  # lent for the job
var _buoy: MeshInstance3D
var _loading := 0.0
var _care := 0.0  # the sum of how well each container was set down
var _container: PortLoad  # the one with the seal
var _barge: TowBarge  # the lighter to be towed
var _step := -1


## A mission of that kind, or null while it cannot be had.
func build(kind: StringName, rng: RandomNumberGenerator) -> Mission:
	var mission := Mission.new()
	mission.id = StringName("job_%s" % kind)
	match kind:
		&"smuggle":
			var buoy := _at(BUOY)
			mission.title = "Nothing to Declare"
			mission.reward = 760 + 20 * rng.randi_range(0, 9)
			mission.set_meta(&"summary", "%s It hangs under a dark buoy west of Tarrowmouth. A boat is lent." % CARGO[rng.randi() % CARGO.size()])
			mission.steps = [
				{"goal": "Take the boat at the end of the second pier", "kind": "board", "at": skiff_berth().origin, "radius": 6.0, "skiff": true},
				{"goal": "Go out to the dark buoy west of the port", "kind": "reach", "at": buoy, "radius": ALONGSIDE, "afloat": true, "slow": true,
					"lines": [["A voice", "No lamp on it. If you can see it from the mole, so can they."]]},
				{"goal": "Lie still while the crates come up", "kind": "flag", "flag": &"loaded", "at": buoy, "radius": ALONGSIDE, "loads": true, "checkpoint": true},
				{"goal": "Shake off the wardens", "kind": "escape", "noticed": rng.randf() < NOTICED},
				{"goal": "Bring the crates up The Cut", "kind": "reach", "at": LANDING, "radius": 16.0, "afloat": true, "slow": true,
					"lines": [["A voice", "Under the second bridge. Whoever is fishing there is not fishing."]]},
			]
		&"crane":
			var cab := port.cranes.cab
			if cab == null or cab.refusal() != "" or port.cranes.alongside().y < SHIP_STAYS:
				mission.free()
				return null
			mission.title = "Heavy Hands"
			mission.reward = BOXES * BOX_PAY
			mission.set_meta(&"summary", "The driver of crane 3 has hurt a thumb. Move %d containers for him. The office pays for care, not for noise." % BOXES)
			mission.steps = [{"goal": "Work crane 3 and move %d containers" % BOXES, "kind": "flag", "flag": &"landed", "count": BOXES, "at": cab.foot(), "radius": 4.0, "crane": true,
				"lines": [["Office", "Out, down, up, in. In that order, please. It matters more than you would think."]]}]
		&"seal":
			var hour: float = port.hour.call()
			if customs() == null or hour < DARK.x and hour > DARK.y:
				mission.free()
				return null
			var front: Transform3D = customs()._front(TarrowCustoms.PLACE)
			var store := front * TarrowCustoms.GATE
			var box := Tarrow.quay(SEALED[0], SEALED[1], SEALED[2]).origin
			mission.title = "Donated Goods"
			mission.reward = 1080 + 20 * rng.randi_range(0, 9)
			mission.set_meta(&"summary", "A container was not declared, so customs kept it. Its papers lie in the strong-box of the House of Customs. Get them, then move the container before the morning.")
			mission.steps = [
				{"goal": "Work the lock of the customs store, past the guard", "seen_goal": "They have seen you: work the lock of the store", "kind": "use", "seconds": 3.0, "at": store + front.basis * Vector3(0, 0, -1.1), "radius": 1.7,
					"customs": true, "sentries": PATROL, "armed": &"wrench", "look": &"office", "hall": front * Transform3D(Basis.IDENTITY, Vector3.UP * TarrowCustoms.F), "bounds": AABB(Vector3(-27, -1, 8), Vector3(54, 9, 31)),
					"lines": [["A voice", "The front door will be open. Somebody forgot it, for forty marks. The store is another matter."]]},
				{"goal": "Take the papers from the strong-box", "seen_goal": "They have seen you: take the papers from the strong-box", "kind": "use", "seconds": 2.5, "at": front * Vector3(23.1, TarrowCustoms.F, 34.4), "radius": 1.7, "customs": true, "unlocked": true},
				{"goal": "Slip out of the customs house unseen", "seen_goal": "Fight off the customs guards", "kind": "slip", "at": front * Vector3(0, TarrowCustoms.F, 23.0), "radius": 38.0, "customs": true, "unlocked": true, "bonus": 200,
					"unseen": [["A voice", "Nobody rang, nobody shouted. They will blame the cat."]]},
				{"goal": "Pick up the container with the red seal. The straddle carrier stands on the pier", "kind": "flag", "flag": &"lifted", "at": box, "radius": 8.0, "sealed": true, "checkpoint": true,
					"lines": [["A voice", "With these papers it was never here. Now see to it that it is not."]]},
				{"goal": "Set it down at the dark end of the pier, where the barge comes", "kind": "flag", "flag": &"fetched", "at": Tarrow.quay(FETCHED[0], FETCHED[1], FETCHED[2]).origin, "radius": ROOM_FOR_ERROR, "sealed": true, "limit": 300.0},
			]
		&"tow":
			mission.title = "Dead Weight"
			mission.reward = 620 + 20 * rng.randi_range(0, 7)
			mission.set_meta(&"summary", "A lighter full of boiler parts lies off the entrance, and the dock waits for it. It weighs three hundred tonnes, has no engine and no brakes.")
			mission.steps = [
				{"goal": "Take the tug at the fish quay", "kind": "flag", "flag": &"aboard", "at": TarrowCraft.tug_berth().origin, "radius": 12.0, "tug": true},
				{"goal": "Make the line fast to the lighter off the entrance", "kind": "flag", "flag": &"fast", "at": _at(ADRIFT), "radius": 30.0, "tug": true, "lighter": true,
					"lines": [["Dockmaster", "Stern to her, not too near, and pass the line across. Then gently. She does not know you yet."]]},
				{"goal": "Bring it in to the floating dock, and to rest there", "kind": "flag", "flag": &"brought", "at": _at(BROUGHT), "radius": BROUGHT_WITHIN, "tug": true, "lighter": true,
					"lines": [["Dockmaster", "Mind: when you stop, she does not. Ease off long before you think you should."]]},
			]
		_:
			mission.free()
			return null
	return mission


## The houses of the port, or null where there are none.
func customs() -> PortHouses:
	var houses := game.town.part(PortHouses) as PortHouses if game.town else null
	return houses if houses and houses.store_door else null


## Alongside the head of the second pier, below its rungs.
static func skiff_berth() -> Transform3D:
	var at := Tarrow.quay(&"sheds_end", 64.0, -Tarrow.FACE - 2.4)
	at.origin.y = 0.0
	return Transform3D(at.basis.rotated(Vector3.UP, PI * 0.5), at.origin)


static func _at(p: Vector2) -> Vector3:
	var at := SkelmarMap.at(p)
	return Vector3(at.x, 0.0, at.y)


func _physics_process(delta: float) -> void:
	var mission := game.director.mission
	if mission == null or not mission.running or not String(mission.id).begins_with("job_") or not KINDS.has(StringName(String(mission.id).trim_prefix("job_"))):
		if _step != -1:
			_step = -1
			_let_go()
		return
	var step := mission.current()
	if mission.index != _step:
		_step = mission.index
		_begin(step)
	if is_instance_valid(_buoy):
		_buoy.global_position.y = Sea.height(_buoy.global_position.x, _buoy.global_position.z)
	if step.has("loads"):
		_load(mission, step, delta)
	if step.has("tug"):
		_mind_tow(mission, step)
	if step.has("sealed"):
		_mind_container(mission, step)
	if step.has("crane") and not port.cranes.cab.is_working() and port.cranes.alongside().x < 0.0:
		mission.fail("The ship has sailed")


func _begin(step: Dictionary) -> void:
	_loading = 0.0
	_let_in(step.get("customs", false), step.get("unlocked", false))
	if step.has("crane"):
		_care = 0.0
		if not port.cranes.cab.set_down.is_connected(_on_set_down):
			port.cranes.cab.set_down.connect(_on_set_down)
	if step.has("skiff") and not game.player.car is Boat and not is_instance_valid(_skiff):
		_skiff = Boat.create(&"tern") as Boat
		game.add_child(_skiff)
		_skiff.global_transform = skiff_berth().translated(Vector3.UP * -_skiff.spec.draft)
		_skiff.reset_physics_interpolation()
	if mission_needs_buoy(step) and not is_instance_valid(_buoy):
		_buoy = _dark_buoy()
	if step.get("noticed", false):
		game.heat.raise_to(2, game.player.global_position)
		Events.message.emit("A launch has put its lamp on you", 4.0)


## The pay falls with every bump. Whoever drops them all still gets something: they did arrive.
func _on_set_down(quality: float) -> void:
	var mission := game.director.mission
	if mission == null or not mission.running or not mission.current().has("crane"):
		return
	_care += quality
	var so_far: int = mission._flags.get(&"landed", 0) + 1
	mission.reward = SideJobs._round(BOXES * BOX_PAY * lerpf(0.35, 1.0, _care / so_far))
	mission.raise_flag(&"landed")


func _load(mission: Mission, step: Dictionary, delta: float) -> void:
	var boat := game.player.car as Boat
	var still := boat != null and absf(boat.speed) < 2.5 and boat.global_position.distance_to(step.at) < ALONGSIDE + 6.0
	_loading = _loading + delta if still else 0.0
	if _loading >= LOADING:
		_loading = 0.0
		Events.message.emit("The crates are aboard", 3.0)
		mission.raise_flag(step.flag)


func _mind_tow(mission: Mission, step: Dictionary) -> void:
	var tug := game.player.car as HarbourTug
	if step.flag == &"aboard":
		if tug:
			mission.raise_flag(&"aboard")
		return
	if not is_instance_valid(_barge):
		_barge = port.ships.craft.put_lighter(Transform3D(Basis(Vector3.UP, deg_to_rad(40.0)), _at(ADRIFT)))
	if step.flag == &"fast":
		if tug and tug.towed == _barge:
			mission.raise_flag(&"fast")
	elif _flat(_barge.global_position - step.at) < BROUGHT_WITHIN and _barge.linear_velocity.length() < BROUGHT_AT:
		mission.raise_flag(&"brought")


## For the time of the job the front door is not locked. The store is, until she has seen to it.
func _let_in(front: bool, store: bool) -> void:
	var houses := customs()
	if houses == null:
		return
	if front:
		game.town.doors.forced[TarrowCustoms.PLACE] = true
	else:
		game.town.doors.forced.erase(TarrowCustoms.PLACE)
	if store and not houses.is_open():
		AudioDirector.play_at(&"lock_opens", houses.store_door.global_position + Vector3.UP)
	houses.open(store)


func _mind_container(mission: Mission, step: Dictionary) -> void:
	if not is_instance_valid(_container):
		_container = PortLoad.create(&"box", 1, port.materials.building)
		_container.add_child(_seal())
		port.add_child(_container)
		_container.global_transform = _stand(SEALED)
		port.fleet.need_a_carrier()
	if _container.global_position.y < Tarrow.LEVEL - 1.5:
		_container.queue_free()
		_container = null
		mission.fail("The container lies in the harbour")
		return
	if step.flag == &"lifted":
		if _container.carrier:
			mission.raise_flag(&"lifted")
	elif _container.carrier == null and _flat(_container.global_position - step.at) < ROOM_FOR_ERROR:
		mission.raise_flag(&"fetched")


## Men of the dock take it over, and once she is well away it is gone.
func _leave_lighter(barge: TowBarge) -> void:
	for tug: HarbourTug in get_tree().get_nodes_in_group("tugs"):
		if tug.towed == barge:
			tug.unhook()
	barge.moor()
	port.fleet.take_over(barge)


static func _flat(way: Vector3) -> float:
	return Vector2(way.x, way.z).length()


## On a quay, along it, as TarrowFleet puts its own.
static func _stand(spot: Array) -> Transform3D:
	return Tarrow.quay(spot[0], spot[1], spot[2]) * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.UP * TarrowQuays.TOP)


## Two red bands and a lead seal, so that it is told from the others at a distance.
func _seal() -> MeshInstance3D:
	var batch := MeshBatch.new()
	var half := Vector3(CraneKit.BOX.z, CraneKit.BOX.y, CraneKit.BOX.x) * 0.5
	for z: float in [-half.z * 0.5, half.z * 0.5]:
		batch.box(Transform3D.IDENTITY, Vector3(-half.x - 0.02, 0.02, z - 0.22), Vector3(half.x + 0.02, CraneKit.BOX.y + 0.02, z + 0.22), SiteKit.paint(Color(0.62, 0.05, 0.04)))
	var mesh := ArrayMesh.new()
	batch.add_to(mesh, port.materials.building)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.visibility_range_end = 500.0
	return node


## The lent boat goes with the others once nobody looks.
func _let_go() -> void:
	if is_instance_valid(_skiff) and game.player.car != _skiff:
		game.population.cars.append(_skiff)
	_skiff = null
	_let_in(false, false)
	if is_instance_valid(_barge):
		_leave_lighter(_barge)
	_barge = null
	if is_instance_valid(_container):
		port.fleet.take_over(_container)
	_container = null
	if is_instance_valid(_buoy):
		_buoy.queue_free()


static func mission_needs_buoy(step: Dictionary) -> bool:
	return step.get("at", Vector3.ZERO) == _at(BUOY)


func _dark_buoy() -> MeshInstance3D:
	var batch := MeshBatch.new()
	var iron := SiteKit.paint(Color(0.10, 0.11, 0.12))
	batch.column(Transform3D.IDENTITY, 1.1, 1.1, -0.6, 0.7, 12, iron)
	batch.column(Transform3D.IDENTITY, 0.7, 0.12, 0.7, 2.9, 8, iron)
	batch.box(Transform3D.IDENTITY, Vector3(-0.35, 2.6, -0.04), Vector3(0.35, 3.3, 0.04), SiteKit.paint(Color(0.45, 0.16, 0.10)))
	var mesh := ArrayMesh.new()
	batch.add_to(mesh, port.materials.building)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = _at(BUOY)
	node.visibility_range_end = 700.0
	add_child(node)
	return node
