class_name PortJobs
extends Node
## Paid work at Tarrowmouth. SideJobs offers it with the rest while Ines is on Skelmar, runs it and saves it; here is what each kind consists of and what it needs beside her.

const KINDS: Array[StringName] = [&"smuggle", &"crane"]
const BUOY := Vector2(-2060, 1560)  # in the island's metres, outside the western mole
const LANDING := Vector3(3340, 0, 540)  # below the first bridges of The Cut
const BOXES := 4  # in a crane shift
const BOX_PAY := 150  # for each, set down without a sound
const SHIP_STAYS := 1.5  # hours the ship has to lie there yet for a shift to be worth beginning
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
		_:
			mission.free()
			return null
	return mission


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
	if step.has("crane") and not port.cranes.cab.is_working() and port.cranes.alongside().x < 0.0:
		mission.fail("The ship has sailed")


func _begin(step: Dictionary) -> void:
	_loading = 0.0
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


## The lent boat goes with the others once nobody looks.
func _let_go() -> void:
	if is_instance_valid(_skiff) and game.player.car != _skiff:
		game.population.cars.append(_skiff)
	_skiff = null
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
