class_name TarrowCraft
extends Node3D
## The small boats of Tarrowmouth: a tug, which anybody can take, with its place at the fish quay, and the fishing boats and launches
## that lie along &"fish" and &"first_head" and do nothing but nod on the swell.

const TUG_ALONG := 158.0  # metres along the fish quay to the middle of the tug
const NEAR := 260.0
const POPS := 150.0
const LEFT_BEHIND := 300.0
const TAKEN := 16.0  # metres from its berth
const SHOWN := 900.0
const NODS := 420.0  # beyond this they lie still
const SOLID := 220.0
## quay, metres along, kind, which livery, whether the bow points along the quay
const MOORED: Array[Array] = [
	[&"fish", 16.0, &"cutter", 0, true], [&"fish", 37.0, &"cutter", 1, false], [&"fish", 59.0, &"cutter", 2, true], [&"fish", 80.0, &"cutter", 3, true],
	[&"fish", 104.0, &"cutter", 4, false], [&"first_head", 22.0, &"launch", 0, true], [&"first_head", 44.0, &"launch", 1, true]]

var port: TarrowPort
var tug: HarbourTug  ## the one that lies at the quay, or that Ines has taken from there

var _craft: Array[Dictionary] = []  # node, body, at, size
var _wait := 0.0


func _ready() -> void:
	if port.game:
		port.game.player.exited_car.connect(func(car: Car) -> void:
			if car is HarbourTug:
				tie_up(car as HarbourTug))
	for entry in MOORED:
		var made := TarrowSmallDesigns.build(entry[2], entry[3])
		var at := berth(entry[0], entry[1], made.hull.half, 0.0, entry[4])
		var node := MeshInstance3D.new()
		node.mesh = TarrowShips._mesh(made.big, TarrowShips.looks()[&"near"])
		node.visibility_range_end = SHOWN
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(node)
		node.global_transform = at
		for words: Array in made.names:
			node.add_child(TarrowShips.letters(made, words))
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.set_meta(&"underfoot", &"wood")
		for points in made.hulls:
			var shape := ConvexPolygonShape3D.new()
			shape.points = points
			City._shape(body, shape, Transform3D.IDENTITY)
		for box: Array in made.boxes:
			var shape := BoxShape3D.new()
			shape.size = box[1]
			City._shape(body, shape, box[0])
		body.transform = at
		_craft.append({"node": node, "body": body, "at": at, "size": Vector2(made.hull.length, made.hull.half)})


func _exit_tree() -> void:
	for one in _craft:
		if not (one.body as Node).is_inside_tree():
			one.body.free()


## Where a boat lies alongside, its keel at the depth it draws.
static func berth(quay: StringName, along: float, half: float, draft: float, ahead: bool) -> Transform3D:
	var at := Tarrow.quay(quay, along, -(Tarrow.FACE + 0.62 + 0.25 + half))
	at.origin.y = -draft
	return at * Transform3D(Basis(Vector3.UP, -PI * 0.5 if ahead else PI * 0.5), Vector3.ZERO)


static func tug_berth() -> Transform3D:
	var spec := CarSpec.named(&"harbour_tug")
	return berth(&"fish", TUG_ALONG, spec.body_size.x * 0.5 + 0.35, spec.draft, true)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var eye := camera.global_position if camera else Vector3.ZERO
	for i in _craft.size():
		var one := _craft[i]
		var at: Transform3D = one.at
		var away := eye.distance_to(at.origin)
		if away > NODS or away > 90.0 and (Engine.get_process_frames() + i) % 3 != 0:  # from there nobody sees every frame of it
			continue
		var ahead := -at.basis.z * (one.size.x as float) * 0.36
		var side := at.basis.x * (one.size.y as float) * 0.8
		var bow := Sea.height(at.origin.x + ahead.x, at.origin.z + ahead.z)
		var stern := Sea.height(at.origin.x - ahead.x, at.origin.z - ahead.z)
		var right := Sea.height(at.origin.x + side.x, at.origin.z + side.z)
		var left := Sea.height(at.origin.x - side.x, at.origin.z - side.z)
		var tilt := Basis(Vector3.RIGHT, atan2(bow - stern, ahead.length() * 2.0)) * Basis(Vector3.BACK, clampf((right - left) * 0.16, -0.1, 0.1) + sin(Sea.clock * 1.3 + i * 1.7) * 0.016)
		(one.node as Node3D).global_transform = Transform3D(at.basis * tilt, at.origin + Vector3.UP * (bow + stern + right + left) * 0.25)
	_wait -= delta
	if _wait > 0.0 or port.game == null or port.game.map == null:
		return
	_wait = 0.5
	var her := port.game.player.global_position
	for one in _craft:
		var body: StaticBody3D = one.body
		var close := her.distance_to((one.at as Transform3D).origin) < SOLID
		if close and not body.is_inside_tree():
			add_child(body)
		elif not close and body.is_inside_tree():
			remove_child(body)
	_tend_tug()


# --- The tug ------------------------------------------------------------------------------------------------------

## One lies at the quay whenever Ines comes, unless she has it. Left somewhere, it is fetched back once she is far away.
func _tend_tug() -> void:
	var player := port.game.player
	var at := tug_berth()
	if is_instance_valid(tug) and not tug.is_queued_for_deletion():
		var off := tug.global_position - at.origin
		if player.car == tug or Vector2(off.x, off.z).length() < TAKEN and not tug.wrecked and tug.global_position.distance_to(player.global_position) < LEFT_BEHIND:
			return
		var away := tug.global_position.distance_to(player.global_position)
		if away > LEFT_BEHIND and not tug.is_towing() and (away > LEFT_BEHIND * 1.7 or not port.game.population._in_view(tug.global_position)):
			tug.queue_free()
			tug = null
		return
	var away := at.origin.distance_to(player.global_position)
	if away < NEAR and port.game.moorings.is_free(at.origin) and (away > POPS or Engine.get_process_frames() < 60 or not port.game.population._in_view(at.origin)):
		tug = Car.create(&"harbour_tug") as HarbourTug
		tug.transform = at
		port.game.add_child(tug)
		tug.moor()


## Puts a lighter into the water, held by ropes until something pulls it away. y does not matter: it floats.
func put_lighter(at: Transform3D) -> TowBarge:
	var barge := TowBarge.create()
	barge.transform = Transform3D(Basis(Vector3.UP, at.basis.get_euler().y), Vector3(at.origin.x, Sea.height(at.origin.x, at.origin.z) - TowBarge.DRAFT, at.origin.z))
	port.game.add_child(barge)
	barge.moor()
	return barge


## Takes it away again, and the hawser off it.
func take_lighter(barge: TowBarge) -> void:
	if not is_instance_valid(barge):
		return
	for node in get_tree().get_nodes_in_group("tugs"):
		if (node as HarbourTug).towed == barge:
			(node as HarbourTug).unhook()
	barge.queue_free()


## Lets a tug lie still when she leaves it beside a quay of this port. Called when she gets out.
func tie_up(boat: HarbourTug) -> void:
	if not boat.wrecked and absf(boat.speed) < 1.0 and not boat.is_towing() and port.game.player.global_position.y > 2.0 and boat.reach_from(port.game.player.global_position) != 1.0:
		boat.moor()
