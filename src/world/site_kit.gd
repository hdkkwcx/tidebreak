class_name SiteKit
extends RefCounted
## What a site is built with. A site is a levelled plot beside a road with something of its own on it: a filling station, a park,
## a school. Its space: x along the front, y up from the pavement, z away from the road, the middle of the front edge at zero, so
## someone who faces the site from the road looks along +z and has +x on their left.
## Drawn on a worker thread, together with the chunk that holds the middle of the plot.

const STEEL := Color(0.42, 0.45, 0.46)
const DARK := Color(0.13, 0.15, 0.16)
const PALE := Color(0.82, 0.81, 0.77)
const CONCRETE := Color(0.62, 0.62, 0.60)
const WOOD := Color(0.46, 0.35, 0.24)

var parts: CityParts
var map: WorldMap
var site: WorldMap.Site
var xf: Transform3D  # from the site to the chunk
var random := RandomNumberGenerator.new()


func _init(into: CityParts, on: WorldMap.Site) -> void:
	parts = into
	map = into.land
	site = on
	xf = Transform3D(on.front.basis, on.front.origin - into.origin)
	random.seed = hash([on.id, "site"])


static func paint(colour: Color, layer := 11) -> Color:
	return MeshBatch.tint(colour, layer)


## A box nobody can walk through. Layers of texture are listed in Building.LAYER_COLOUR.
func block(low: Vector3, high: Vector3, colour: Color, layer := 11, made_of := &"") -> void:
	box(low, high, colour, layer)
	wall(low, high, made_of)


func box(low: Vector3, high: Vector3, colour: Color, layer := 11, faces := 63) -> void:
	parts.solid.box(xf, low, high, paint(colour, layer), faces, 3.0)


## Only the obstacle, without a look.
func wall(low: Vector3, high: Vector3, made_of := &"") -> void:
	var at := xf * Transform3D(Basis.IDENTITY, (low + high) * 0.5)
	parts.boxes.append([at, high - low, made_of] if made_of != &"" else [at, high - low])


func rod(from: Vector3, to: Vector3, radius: float, colour: Color, sides := 5) -> void:
	parts.solid.rod(xf * from, xf * to, radius, paint(colour), sides)


func column(at: Vector3, low_radius: float, high_radius: float, tall: float, colour: Color, sides := 10, layer := 11, solid := true) -> void:
	parts.solid.column(xf * Transform3D(Basis.IDENTITY, at), low_radius, high_radius, 0.0, tall, sides, paint(colour, layer), true, 3.0)
	if solid:
		var r := maxf(low_radius, high_radius) * 0.9
		wall(at - Vector3(r, 0, r), at + Vector3(r, tall, r))


## Ground laid flat over the plot: tarmac 12, cobbles 13 or 14, plain concrete 11. It is thin, solid and reaches down over any dip.
func paving(x0: float, z0: float, x1: float, z1: float, colour: Color, layer := 11, high := 0.04, deep := 1.2) -> void:
	box(Vector3(x0, high - deep, z0), Vector3(x1, high, z1), colour, layer, 63 - 8)
	wall(Vector3(x0, high - deep, z0), Vector3(x1, high, z1), &"stone")


## A stripe on the paving.
func stripe(x0: float, z0: float, x1: float, z1: float, colour := Color(0.92, 0.92, 0.88), high := 0.055) -> void:
	box(Vector3(x0, high - 0.02, z0), Vector3(x1, high, z1), colour, 11, 4)


func light(low: Vector3, high: Vector3, colour: Color, day := 0.2, night := 3.0) -> void:
	parts.light(xf, low, high, colour, day, night)


## A street lamp that is really lit when near. It leans towards -z, turned by degrees.
func lamp(at: Vector3, degrees := 0.0) -> void:
	var place := site.front * Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), at)
	parts.lamps.append(place)
	parts.place(&"lamp", place)


func prop(name: StringName, at: Vector3, degrees := 0.0, size := 1.0) -> void:
	parts.place(name, site.front * Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)).scaled(Vector3.ONE * size), at))


## Lettering `high` metres tall. Turned by 0 degrees it is read from the road.
func words(text: String, at: Vector3, high: float, colour: Color, lit := 0.0, degrees := 0.0, face := &"strong") -> void:
	parts.words.append([text, xf * Transform3D(Basis(Vector3.UP, PI + deg_to_rad(degrees)), at), high, colour, lit, face])


## Glass with rooms behind it, on a wall that looks along `out` (a unit axis). use: 0 home, 0.33 office, 0.66 shop, 1 works.
func pane(middle: Vector3, wide: float, high: float, out: Vector3, use := 0.66) -> void:
	var x := Vector3.UP.cross(out)
	var bays := maxi(roundi(wide / 3.0), 1)
	for i in bays:
		var a := middle + x * wide * (float(i) / bays - 0.5) - Vector3.UP * high * 0.5
		var b := middle + x * wide * ((i + 1.0) / bays - 0.5) - Vector3.UP * high * 0.5
		var up := Vector3.UP * high
		var h := random.randf()
		parts.glass.quad(xf * a, xf * b, xf * (b + up), xf * (a + up), Color(h, fposmod(h * 7.7, 1.0), 0.2, use), Vector2(0, 0), Vector2(3, 0), Vector2(3, minf(high, 3.2)), Vector2(0, minf(high, 3.2)))


## Posts and rails, or wire when `mesh` is set.
func fence(from: Vector3, to: Vector3, high := 1.1, colour := STEEL, mesh := false) -> void:
	var run := to - from
	var count := maxi(roundi(run.length() / 2.5), 1)
	for i in count + 1:
		var p := from + run * i / count
		rod(p, p + Vector3.UP * high, 0.035, colour, 4)
	for i in (6 if mesh else 2):
		var y := high * (i + 1.0) / (6 if mesh else 2)
		rod(from + Vector3.UP * y, to + Vector3.UP * y, 0.012 if mesh and i < 5 else 0.025, colour, 3)
	if mesh:
		for i in int(run.length() / 0.5):
			var p := from + run * (i + 0.5) / int(run.length() / 0.5)
			rod(p, p + Vector3.UP * high, 0.008, colour, 3)
	var turn := Basis.looking_at(run.normalized(), Vector3.UP)
	parts.boxes.append([xf * Transform3D(turn, (from + to) * 0.5 + Vector3.UP * high * 0.5), Vector3(0.08, high, run.length()), &"metal"])


## Somebody who does something here at certain hours. Turned by 0 degrees they look towards the road.
func spot(at: Vector3, degrees: float, clip: StringName, role := &"civilian", hours := Vector2(0, 24), share := 1.0, days := 0, dry := true) -> void:
	parts.spots.append(DailyLife.spot(site.front * Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), at), clip, role, hours, share, days, dry))


## A place where a car may stand parked. Turned by 0 degrees its nose points to the road.
func in_world(at: Vector3, degrees := 0.0) -> Transform3D:
	return site.front * Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), at)


## A table with two chairs and perhaps a parasol, and those who may sit there.
func table(at: Vector3, degrees: float, hours: Vector2, share := 0.6, shade := false) -> void:
	var turn := Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), at)
	column(at, 0.03, 0.03, 0.74, DARK, 6, 11, false)
	column(at + Vector3.UP * 0.72, 0.36, 0.36, 0.03, WOOD, 12, 11, false)
	wall(at - Vector3(0.3, 0, 0.3), at + Vector3(0.3, 0.75, 0.3), &"wood")
	for side: float in [-1.0, 1.0]:
		var seat := turn * Vector3(side * 0.72, 0, 0)
		var back := (turn.basis * Vector3(side, 0, 0))
		for leg: Vector3 in [Vector3(-0.17, 0, -0.17), Vector3(0.17, 0, -0.17), Vector3(-0.17, 0, 0.17), Vector3(0.17, 0, 0.17)]:
			rod(seat + leg, seat + leg + Vector3.UP * 0.45, 0.014, DARK, 3)
		box(seat + Vector3(-0.2, 0.44, -0.2), seat + Vector3(0.2, 0.47, 0.2), WOOD)
		rod(seat + back * 0.2 + Vector3.UP * 0.45, seat + back * 0.24 + Vector3.UP * 0.86, 0.02, DARK, 3)
		rod(seat + back * 0.24 + turn.basis.z * 0.2 + Vector3.UP * 0.8, seat + back * 0.24 - turn.basis.z * 0.2 + Vector3.UP * 0.8, 0.05, WOOD, 4)
		spot(seat, degrees + 90.0 * side, &"Sitting_Talking" if side > 0.0 else &"Sitting_Idle", &"civilian", hours, share)
	if shade:
		rod(at, at + Vector3.UP * 2.5, 0.025, PALE, 5)
		parts.solid.column(xf * Transform3D(Basis.IDENTITY, at), 1.35, 0.05, 2.1, 2.6, 8, paint([Color(0.72, 0.33, 0.22), Color(0.86, 0.80, 0.66), Color(0.20, 0.42, 0.42)][random.randi() % 3]), false)


## The inside of a room Ines can enter. `lining` holds walls, floor and furniture in the space of the site (draw them with
## MeshBatch.box(Transform3D.IDENTITY, ...)), low and high are its corners, and lamps hang at the given points.
## Obstacles still go through wall(). The same place needs an entry in the builder's rooms(), or it will rain inside.
func room(place: StringName, lining: MeshBatch, low: Vector3, high: Vector3, lamps: Array[Vector3]) -> void:
	var foot := Vector3((low.x + high.x) * 0.5, low.y, low.z)
	var space := xf * Transform3D(Basis.IDENTITY, foot)
	var moved := MeshBatch.new()
	moved.merge(lining, xf)
	var hung: Array[Vector3] = []
	for at in lamps:
		hung.append(at - foot)
	parts.rooms.append({"place": place, "mesh": moved, "lamps": hung, "xf": space, "size": high - low})


## What rooms() says about a room: see Interiors.plan(). door and counter are places in the site, with their turn in degrees.
static func describe(on: WorldMap.Site, low: Vector3, high: Vector3, door: Vector3, counter: Vector3, counter_turn: float, clerk: Vector3, clerk_turn: float) -> Dictionary:
	var spot := func(at: Vector3, degrees: float) -> Transform3D: return on.front * Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), at)
	return {"door": spot.call(door, 0.0), "counter": spot.call(counter, counter_turn), "clerk": spot.call(clerk, clerk_turn),
		"bounds": spot.call((low + high) * 0.5, 0.0), "size": high - low}
