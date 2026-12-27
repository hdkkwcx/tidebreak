class_name Doors
extends Node3D
## Real doors for places that close: two leaves that stand open while someone serves, and are shut and locked after
## hours. Whoever is still inside is let out. The older shops have none and never close.

const NEAR := 60.0
const SWING := deg_to_rad(104.0)

class Pair:
	var place: StringName
	var frame: Transform3D  # the doorway's middle at the floor, looking in along z
	var wide: float
	var leaves: Array[Node3D] = []
	var body: StaticBody3D
	var open := 1.0
	var hours: Label3D
	var private := false  # hers alone: it opens as she comes to it and shuts behind her

var game: Game
var pairs: Dictionary[StringName, Pair] = {}
var is_shut := func(_place: StringName) -> bool: return false

## Doors whose lock she has picked. They stay unlocked until she is well away.
var forced: Dictionary[StringName, bool] = {}

var _wait := 0.0


func hang(place: StringName, frame: Transform3D, wide: float, high: float, paint: Color, hours: Vector2) -> void:
	var pair := Pair.new()
	pair.place = place
	pair.frame = frame
	pair.wide = wide
	pair.body = StaticBody3D.new()
	pair.body.collision_layer = 1
	pair.body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(wide, high, 0.08)
	shape.shape = box
	shape.position = Vector3(0, high * 0.5, 0)
	shape.disabled = true
	pair.body.add_child(shape)
	pair.body.transform = frame
	add_child(pair.body)
	for side: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.transform = frame * Transform3D(Basis.IDENTITY, Vector3(side * wide * 0.5, 0, 0))
		hinge.set_meta(&"side", side)
		var leaf := MeshInstance3D.new()
		leaf.mesh = _leaf(wide * 0.5 - 0.01, high - 0.03, -side, paint)
		hinge.add_child(leaf)
		add_child(hinge)
		pair.leaves.append(hinge)
		if side < 0.0 and hours != Vector2.ZERO:
			pair.hours = _card(hours)
			pair.hours.position = Vector3(-side * wide * 0.25, 1.62, -0.055)
			leaf.add_child(pair.hours)
	pairs[place] = pair
	pair.private = hours == Vector2.ZERO
	_swing(pair, 0.0 if pair.private else 1.0)


## One leaf from its hinge at x = 0 toward `way`: a frame, a pane above and a panel below.
static func _leaf(wide: float, high: float, way: float, paint: Color) -> ArrayMesh:
	var wood := MeshBatch.new()
	var pane := MeshBatch.new()
	var bar := func(x0: float, x1: float, y0: float, y1: float, deep: float, colour: Color) -> void:
		wood.box(Transform3D.IDENTITY, Vector3(minf(way * x0, way * x1), y0, -deep), Vector3(maxf(way * x0, way * x1), y1, deep), MeshBatch.tint(colour, 11))
	bar.call(0.0, 0.1, 0.01, high, 0.028, paint)
	bar.call(wide - 0.1, wide, 0.01, high, 0.028, paint)
	bar.call(0.1, wide - 0.1, high - 0.12, high, 0.028, paint)
	bar.call(0.1, wide - 0.1, 0.01, 0.16, 0.028, paint)
	bar.call(0.1, wide - 0.1, 0.86, 0.98, 0.028, paint)
	bar.call(0.1, wide - 0.1, 0.16, 0.86, 0.014, paint.darkened(0.12))
	bar.call(wide - 0.075, wide - 0.035, 1.0, 1.3, 0.05, Color(0.70, 0.54, 0.26))
	pane.box(Transform3D.IDENTITY, Vector3(minf(way * 0.1, way * (wide - 0.1)), 0.98, -0.004), Vector3(maxf(way * 0.1, way * (wide - 0.1)), high - 0.12, 0.004), Color.WHITE)
	var mesh := ArrayMesh.new()
	var painted := StandardMaterial3D.new()
	painted.vertex_color_use_as_albedo = true
	painted.roughness = 0.55
	wood.add_to(mesh, painted)
	var clear := StandardMaterial3D.new()
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color = Color(0.55, 0.66, 0.66, 0.22)
	clear.roughness = 0.08
	pane.add_to(mesh, clear)
	return mesh


## The card on the glass: its hours.
static func _card(hours: Vector2) -> Label3D:
	var card := Label3D.new()
	card.text = "OPEN\n%s to %s" % [clock(hours.x), clock(hours.y)]
	card.font = UiStyle.strong()
	card.font_size = 48
	card.pixel_size = 0.0011
	card.modulate = Color(0.95, 0.90, 0.76)
	card.outline_size = 10
	card.outline_modulate = Color(0.05, 0.07, 0.07)
	card.rotation.y = PI
	card.double_sided = false
	card.visibility_range_end = 14.0
	return card


static func clock(hour: float) -> String:
	return "%d:%02d" % [int(hour) % 24, roundi(fmod(hour, 1.0) * 60.0)]


func _swing(pair: Pair, open: float) -> void:
	pair.open = open
	for hinge in pair.leaves:
		var side: float = hinge.get_meta(&"side")
		hinge.transform.basis = pair.frame.basis * Basis(Vector3.UP, side * SWING * open)
	(pair.body.get_child(0) as CollisionShape3D).set_deferred(&"disabled", open > 0.25)


func is_locked(place: StringName) -> bool:
	return pairs.has(place) and pairs[place].open < 0.05


func _holds(place: StringName) -> bool:
	return is_shut.call(place) and not forced.has(place)


func _physics_process(delta: float) -> void:
	var here := game.player.global_position
	for place in pairs:
		var pair := pairs[place]
		if pair.frame.origin.distance_squared_to(here) > NEAR * NEAR:
			var far := 0.0 if _holds(place) or pair.private else 1.0
			if pair.open != far:
				_swing(pair, far)
			continue
		var local := pair.frame.affine_inverse() * here
		var inside := local.z > -0.2 and game.map.interior_at(here) == place
		var in_the_way := absf(local.x) < pair.wide * 0.5 + 0.4 and absf(local.z) < 1.3
		var wanted := 0.0 if _holds(place) and not inside and not in_the_way else 1.0
		if _holds(place) and in_the_way and not inside and pair.open < 0.5:
			wanted = 0.0  # a locked door does not open for whoever stands before it
		if pair.private and wanted > 0.5 and not (absf(local.x) < pair.wide * 0.5 + 0.9 and absf(local.z) < 2.4):
			wanted = 0.0
		if is_equal_approx(pair.open, wanted):
			continue
		if pair.open == 1.0 or pair.open == 0.0:
			AudioDirector.play_at(&"door_open" if wanted > 0.5 else &"door_close", pair.frame.origin + Vector3.UP, -4.0)
		_swing(pair, move_toward(pair.open, wanted, delta * 1.6))
