class_name Gardens
extends RefCounted
## The suburb on the Long Acre side: every house with its drive, path, front garden and a fenced garden behind.

const DEEP := 13.0


## Keeps the ground behind a house free and level. Called for each house as it is placed.
static func plan(map: SkelmarMap, lots: SkelmarLots, lot: WorldMap.Lot) -> void:
	var out := lot.transform.basis.z
	var x := Vector2(lot.transform.basis.x.x, lot.transform.basis.x.z)
	var front := map.road_clearance(lot.transform.origin.x, lot.transform.origin.z)
	if front > 2.0:  # a mown lawn, without wild grass and trees
		var lawn := lot.transform.origin - out * (front * 0.5)
		lots._reserve(Vector2(lawn.x, lawn.z), x, Vector2(lot.width * 0.5 + 1.0, front * 0.5 - 0.6))
	for deep: float in [DEEP, 9.0, 6.0]:
		var middle := lot.transform.origin + out * (lot.depth + deep * 0.5 + 0.3)
		var half := Vector2(lot.width * 0.5 + 2.2, deep * 0.5)
		var free := true
		for a: float in [-1.0, 1.0]:
			for b: float in [-1.0, 1.0]:
				var p := Vector2(middle.x, middle.z) + x * half.x * a + Vector2(out.x, out.z) * half.y * b
				free = free and map.road_clearance(p.x, p.y) > 1.5 and minf(map.coast_distance(p).x, map.coast_distance(p).y) > 6.0
		if free and not lots._overlaps(lots._plot(Vector2(middle.x, middle.z), x, half)):
			lots._reserve(Vector2(middle.x, middle.z), x, half)
			map.gardens[lot.id] = deep
			map.level_area(lot.transform, lot.width + 3.0, lot.depth + deep)
			return


## Cars on the drives. Needs the shape of the house, which its number decides.
static func park(map: SkelmarMap) -> void:
	for lot in map.lots:
		if lot.style == &"house" and absi(hash([lot.id, "car"])) % 100 < 45:
			var garage := Building.new(lot, map.seed).masses[1]
			var at := lot.transform * Vector3((garage.x0 + garage.x1) * 0.5, 0, garage.z0 - 3.4)
			if map.road_clearance(at.x, at.z) > 2.2:
				at.y = map.height(at.x, at.z) + 0.08
				map.parking.append(Transform3D(lot.transform.basis.rotated(Vector3.UP, PI if lot.id % 3 else 0.0), at))
				map.parking_mix[map.parking.size() - 1] = &"town"


static func draw(parts: CityParts, map: SkelmarMap, building: Building) -> void:
	var lot := building.lot
	var plot := WorldMap.Site.new()
	plot.id = StringName("garden%d" % lot.id)
	plot.front = lot.transform
	plot.width = lot.width
	plot.depth = lot.depth
	var kit := SiteKit.new(parts, plot)
	var r := kit.random
	var garage := building.masses[1]
	var door := building.masses[0].x0 * 0.35
	var out := map.road_clearance(lot.transform.origin.x, lot.transform.origin.z)
	var slab: Color = [Color(0.62, 0.62, 0.60), Color(0.60, 0.42, 0.34), Color(0.40, 0.40, 0.41)][r.randi() % 3]
	_path(kit, (garage.x0 + garage.x1) * 0.5, garage.z0, -out - 0.3, minf(garage.x1 - garage.x0, 4.0) * 0.5 - 0.3, slab, 14 if slab.g < 0.5 else 11)
	_path(kit, door, 0.0, -out - 0.3, 0.6, Color(0.60, 0.59, 0.56), 11)
	# At the pavement: a post with a letter box, and the bin put out.
	var gate := Vector3(door + 1.15, _drop(kit, door + 1.15, -5.0), -5.0)
	kit.rod(gate, gate + Vector3.UP * 1.1, 0.04, SiteKit.WOOD, 5)
	kit.box(gate + Vector3(-0.12, 1.05, -0.2), gate + Vector3(0.12, 1.32, 0.22), [Color(0.55, 0.16, 0.12), Color(0.14, 0.30, 0.34), Color(0.85, 0.84, 0.78)][r.randi() % 3])
	kit.prop(&"bin", Vector3(garage.x0 + 0.4 if garage.x0 > 0 else garage.x1 - 0.4, 0.0, garage.z0 - 0.5))
	for i in r.randi_range(1, 4):
		kit.prop([&"pots", &"flowerbox", &"shrub"][r.randi() % 3], Vector3(r.randf_range(building.masses[0].x0 + 0.6, building.masses[0].x1 - 0.6), 0.0, -0.75), 0.0, 0.8)
	if not map.gardens.has(lot.id):
		return
	var deep: float = map.gardens[lot.id]
	var w := lot.width * 0.5 + 2.0
	var z0 := lot.depth
	var z1 := lot.depth + deep
	var boards: Color = [Color(0.50, 0.38, 0.26), Color(0.38, 0.32, 0.27), Color(0.80, 0.80, 0.76), Color(0.30, 0.40, 0.36)][r.randi() % 4]
	for run: Array in [[Vector3(-w, 0, z0 - 1.5), Vector3(-w, 0, z1)], [Vector3(-w, 0, z1), Vector3(w, 0, z1)], [Vector3(w, 0, z1), Vector3(w, 0, z0 - 1.5)]]:
		_boards(kit, run[0], run[1], boards)
	# A terrace behind the house, and what the family does with the rest.
	kit.paving(-lot.width * 0.32, z0, lot.width * 0.32, z0 + 3.0, Color(0.64, 0.60, 0.54), 11, 0.07, 0.8)
	kit.table(Vector3(-0.6, 0.07, z0 + 1.7), r.randf() * 90.0, Vector2(16.5, 21.0), 0.16, r.randf() < 0.6)
	if deep > 7.0:
		var side := 1.0 if r.randf() < 0.5 else -1.0
		_shed(kit, Vector3(side * (w - 1.7), 0, z1 - 1.6), boards)
		var free := Vector3(-side * (w - 2.6), 0, z1 - 2.8)
		match r.randi() % 5:
			0: _swing(kit, free)
			1, 2: _beds(kit, free)
			3: kit.prop(&"laundry", free + Vector3(0, 0, 0), 0.0)
			4: kit.prop(&"fig", free, r.randf() * 360.0, 0.5)
		kit.spot(free + Vector3(side * 1.9, 0.0, -1.2), r.randf() * 360.0, [&"Farm_Watering", &"Idle_FoldArms", &"Farm_PlantSeed"][r.randi() % 3], &"civilian", Vector2(9.0, 19.5), 0.13)
	kit.spot(gate + Vector3(-1.15, 0.05, 1.0), 0.0, [&"Idle_TalkingPhone", &"Idle_FoldArms"][r.randi() % 2], &"civilian", Vector2(7.5, 20.0), 0.08)


## How far the ground lies below the house at a place of its garden.
static func _drop(kit: SiteKit, x: float, z: float) -> float:
	var at := kit.site.front * Vector3(x, 0, z)
	return kit.map.height(at.x, at.z) - at.y


## Paving that follows the ground from the house down to the pavement.
static func _path(kit: SiteKit, x: float, from: float, to: float, half: float, colour: Color, layer: int) -> void:
	var count := maxi(ceili((from - to) / 1.6), 1)
	var solid := kit.parts.solid
	var last := kit.xf * Vector3(x, _drop(kit, x, from) + 0.06, from)
	for i in count:
		var z := lerpf(from, to, (i + 1.0) / count)
		var next := kit.xf * Vector3(x, _drop(kit, x, z) + 0.06, z)
		var side := kit.xf.basis.x * half
		var down := Vector3.UP * 0.3
		var tint := SiteKit.paint(colour, layer)
		solid.quad(last - side, last + side, next + side, next - side, tint, Vector2.ONE, Vector2.ONE, Vector2.ONE, Vector2.ONE)
		solid.quad(last + side, last + side - down, next + side - down, next + side, tint, Vector2.ONE, Vector2.ONE, Vector2.ONE, Vector2.ONE)
		solid.quad(next - side, next - side - down, last - side - down, last - side, tint, Vector2.ONE, Vector2.ONE, Vector2.ONE, Vector2.ONE)
		last = next


static func _boards(kit: SiteKit, from: Vector3, to: Vector3, colour: Color) -> void:
	var run := to - from
	var x := run.normalized()
	var on := Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), from)
	kit.parts.solid.box(kit.xf * on, Vector3(0, -0.4, -0.03), Vector3(run.length(), 1.5, 0.03), SiteKit.paint(colour, 8), 63 - 8, 1.0)
	for i in int(run.length() / 2.4) + 1:
		var p := from + x * i * 2.4
		kit.rod(p, p + Vector3.UP * 1.62, 0.05, colour, 4)
	kit.parts.boxes.append([kit.xf * on * Transform3D(Basis.IDENTITY, Vector3(run.length() * 0.5, 0.75, 0)), Vector3(run.length(), 1.5, 0.08), &"wood"])


static func _shed(kit: SiteKit, at: Vector3, colour: Color) -> void:
	kit.block(at + Vector3(-1.2, -0.2, -1.0), at + Vector3(1.2, 1.95, 1.0), colour, 8, &"wood")
	kit.box(at + Vector3(-1.35, 1.95, -1.2), at + Vector3(1.35, 2.07, 1.1), Color(0.24, 0.25, 0.26))
	kit.box(at + Vector3(-0.45, 0.0, -1.04), at + Vector3(0.35, 1.8, -1.0), colour * 0.7)


static func _swing(kit: SiteKit, at: Vector3) -> void:
	for x: float in [-1.5, 1.5]:
		for z: float in [-0.7, 0.7]:
			kit.rod(at + Vector3(x, 0, z), at + Vector3(x, 2.1, 0), 0.035, Color(0.60, 0.20, 0.15), 5)
	kit.rod(at + Vector3(-1.5, 2.1, 0), at + Vector3(1.5, 2.1, 0), 0.04, Color(0.60, 0.20, 0.15), 5)
	for x: float in [-0.7, 0.7]:
		for side: float in [-0.2, 0.2]:
			kit.rod(at + Vector3(x + side, 2.1, 0), at + Vector3(x + side, 0.5, 0), 0.01, SiteKit.DARK, 3)
		kit.box(at + Vector3(x - 0.24, 0.46, -0.1), at + Vector3(x + 0.24, 0.5, 0.1), SiteKit.DARK)


static func _beds(kit: SiteKit, at: Vector3) -> void:
	for i in 3:
		var z := at.z - 1.6 + i * 1.5
		kit.box(Vector3(at.x - 1.6, -0.1, z), Vector3(at.x + 1.6, 0.22, z + 0.9), SiteKit.WOOD)
		kit.box(Vector3(at.x - 1.52, 0.2, z + 0.08), Vector3(at.x + 1.52, 0.24, z + 0.82), Color(0.28, 0.20, 0.15), 0)
		for k in 5:
			kit.parts.solid.column(kit.xf * Transform3D(Basis.IDENTITY, Vector3(at.x - 1.25 + k * 0.62, 0.22, z + 0.45)), 0.2, 0.05, 0.0, 0.18 + 0.12 * i, 6, SiteKit.paint(Color(0.24, 0.42, 0.16), 0), true)
