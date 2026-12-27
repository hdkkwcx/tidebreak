class_name GarrisonSites
extends RefCounted
## Where the garrison works and lives: gatehouse, field office with the registry, armoury, barracks with the clothing store, and the
## lookouts along the fence.

const OLIVE := FieldSites.OLIVE
const PLASTER := FieldSites.PLASTER
const LAMP := FieldSites.LAMP
const FLOOR := Color(0.42, 0.41, 0.37)
const GREEN := Color(0.28, 0.36, 0.30)
const CREAM := Color(0.78, 0.76, 0.66)
const RISE := 3.5
const SKIN := 0.3
## Rooms: low and high corner in the space of the site, and where the thing she can use stands: [x, z, turn].
const ROOMS: Dictionary[StringName, Array] = {
	&"field_office": [Vector3(-10, 0, 6), Vector3(6, 3.3, 17), [-5.0, 14.6, 180.0]],
	&"armoury": [Vector3(-7, 0, 5), Vector3(7, 3.2, 15), [0.0, 13.1, 180.0]],
	&"barracks_one": [Vector3(-9, 0, 3), Vector3(9, 3.3, 14), [5.6, 12.4, 180.0]],
}


static func outline(site: WorldMap.Site) -> void:
	match site.kind:
		&"office":
			CivicKit.far_mass(site, Vector3(-22, 0, 6), Vector3(22, RISE * 2.0, 18), PLASTER * 0.9, 3.5, 3.4, 0.4)
			CivicKit.far_hip(site, -22.6, 22.6, 5.4, 18.6, RISE * 2.0, 0.4, OLIVE)
		&"barracks":
			CivicKit.far_mass(site, Vector3(-20, 0, 3), Vector3(20, RISE * 2.0, 15), PLASTER * 0.85, 3.5, 3.4, 0.4)
			CivicKit.far_hip(site, -20.5, 20.5, 2.5, 15.5, RISE * 2.0, 0.4, OLIVE)
		&"armoury":
			CivicKit.far_mass(site, Vector3(-9, 0, 4), Vector3(9, 4.0, 17), Color(0.50, 0.50, 0.47), 4.0, 4.0, 0.0)
		&"lookout":
			CivicKit.far_mass(site, Vector3(-1.7, 6.0, 2.3), Vector3(1.7, 9.2, 5.7), OLIVE, 3.2, 3.4, 0.0)


static func rooms(site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	if not ROOMS.has(site.id):
		return {}
	var room := ROOMS[site.id]
	var use: Array = room[2]
	var low: Vector3 = room[0]
	var door := Vector3(_door(site.id), 0.05, low.z - SKIN - 0.6)
	return {site.id: SiteKit.describe(site, low, room[1], door, Vector3(use[0], 0.05, use[1]), use[2], Vector3(use[0] + 1.6, 0.05, use[1] - 1.0), 0.0)}


static func _door(id: StringName) -> float:
	return {&"field_office": 0.0, &"armoury": 0.0, &"barracks_one": -4.0}.get(id, 0.0)


static func draw(kit: CivicKit) -> void:
	kit.wall_paint(PLASTER, 11, Color(0.62, 0.62, 0.54), Color(0.18, 0.23, 0.20))
	match kit.site.kind:
		&"gatehouse": _gatehouse(kit)
		&"office": _office(kit)
		&"armoury": _armoury(kit)
		&"barracks": _barracks(kit)
		&"lookout": _lookout(kit)


## Walls, floor and ceiling of a room with one door in its front, seen from inside. The outside is drawn by the caller.
static func _room(kit: CivicKit, high_paint := CREAM, low_paint := GREEN, windows: Array = []) -> Array[Vector3]:
	var room := ROOMS[kit.site.id]
	var a: Vector3 = room[0]
	var b: Vector3 = room[1]
	var door := _door(kit.site.id)
	kit.indoors()
	kit.box(Vector3(a.x, 0.0, a.z - SKIN - 0.02), Vector3(b.x, 0.068, b.z), FLOOR, 11, 4)
	kit.wall(Vector3(a.x, -0.3, a.z - SKIN), Vector3(b.x, 0.062, b.z), &"stone")
	kit.box(Vector3(a.x, b.y - 0.02, a.z), Vector3(b.x, b.y, b.z), Color(0.78, 0.77, 0.70), 11, 8)
	for band: Array in [[0.05, 1.25, low_paint], [1.25, 1.31, SiteKit.DARK], [1.31, b.y, high_paint]]:
		kit.box(Vector3(a.x, band[0], a.z), Vector3(a.x + 0.02, band[1], b.z), band[2], 11, 1)
		kit.box(Vector3(b.x - 0.02, band[0], a.z), Vector3(b.x, band[1], b.z), band[2], 11, 2)
		kit.box(Vector3(a.x, band[0], b.z - 0.02), Vector3(b.x, band[1], b.z), band[2], 11, 32)
		for part: Array in [[a.x, door - 0.8], [door + 0.8, b.x]]:
			kit.box(Vector3(part[0], band[0], a.z), Vector3(part[1], band[1], a.z + 0.02), band[2], 11, 16)
	kit.box(Vector3(door - 0.8, 2.4, a.z), Vector3(door + 0.8, b.y, a.z + 0.02), high_paint, 11, 16)
	for side: float in [-0.86, 0.8]:
		kit.box(Vector3(door + side, 0.05, a.z - SKIN), Vector3(door + side + 0.06, 2.4, a.z + 0.06), OLIVE)
	kit.box(Vector3(door + 0.8, 0.06, a.z + 0.05), Vector3(door + 0.86, 2.36, a.z + 1.45), OLIVE)  # the leaf, open
	for x: float in windows:  # blinds let down over the windows of the front
		kit.box(Vector3(x - 1.0, 1.1, a.z + 0.02), Vector3(x + 1.0, 2.6, a.z + 0.05), Color(0.70, 0.68, 0.56), 8)
	var lamps: Array[Vector3] = []
	for x: float in [lerpf(a.x, b.x, 0.27), lerpf(a.x, b.x, 0.73)]:
		var z := (a.z + b.z) * 0.5
		kit.box(Vector3(x - 0.75, b.y - 0.16, z - 0.12), Vector3(x + 0.75, b.y - 0.04, z + 0.12), SiteKit.PALE)
		kit.light(Vector3(x - 0.7, b.y - 0.18, z - 0.09), Vector3(x + 0.7, b.y - 0.16, z + 0.09), LAMP, 1.6, 3.0)
		lamps.append(Vector3(x, b.y - 0.3, z))
	return lamps


static func _close(kit: CivicKit, lamps: Array[Vector3]) -> void:
	kit.outdoors()
	var room := ROOMS[kit.site.id]
	kit.room(kit.site.id, kit.lining, room[0], room[1], lamps)


## The outer walls of a house whose ground floor holds a room: solid but for that room and its door.
static func _house(kit: CivicKit, x0: float, x1: float, z0: float, z1: float, floors: int) -> void:
	var tall := RISE * floors
	var has_room := ROOMS.has(kit.site.id)
	var door := _door(kit.site.id)
	if not has_room:
		kit.block(Vector3(x0, 0, z0), Vector3(x1, tall, z1), PLASTER)
	else:
		var a: Vector3 = ROOMS[kit.site.id][0]
		var b: Vector3 = ROOMS[kit.site.id][1]
		kit.block(Vector3(x0, 0, z0), Vector3(a.x, RISE, z1), PLASTER)
		kit.block(Vector3(b.x, 0, z0), Vector3(x1, RISE, z1), PLASTER)
		if z1 - b.z > 0.05:
			kit.block(Vector3(a.x, 0, b.z), Vector3(b.x, RISE, z1), PLASTER)
		kit.wall_run(Vector3(a.x, 0, z0), Vector3(b.x, 0, z0), a.z - z0, RISE, [[door - 0.8 - a.x, door + 0.8 - a.x, 0.0, 2.4]], PLASTER)
		kit.block(Vector3(x0, b.y, z0), Vector3(x1, tall, z1), PLASTER)
	kit.box(Vector3(x0 - 0.08, RISE - 0.12, z0 - 0.08), Vector3(x1 + 0.08, RISE + 0.1, z1 + 0.08), Color(0.62, 0.62, 0.54))
	var bays := roundi((x1 - x0) / 3.4)
	for level in floors:
		for i in bays:
			var x := x0 + (i + 0.5) * (x1 - x0) / bays
			var y := level * RISE + 1.0
			if level > 0 or absf(x - door) > 2.0:
				kit.window_on(Vector3(x, y, z0), Vector3.FORWARD, 1.5, 1.6)
			kit.window_on(Vector3(x, y, z1), Vector3.BACK, 1.5, 1.6)
	kit.hip(x0, x1, z0, z1, tall, 0.4, 0.6, OLIVE * 1.25, 8)
	kit.wall(Vector3(x0, tall, z0), Vector3(x1, tall + 0.4, z1))
	kit.box(Vector3(door - 1.5, 2.65, z0 - 1.3), Vector3(door + 1.5, 2.8, z0), OLIVE)
	kit.light(Vector3(door - 0.4, 2.56, z0 - 0.7), Vector3(door + 0.4, 2.65, z0 - 0.5), LAMP, 0.2, 4.0)


# --- Gate ---------------------------------------------------------------------------------------------------------

## A hut with glass on three sides beside the road, where it comes down from the bridge.
static func _gatehouse(kit: CivicKit) -> void:
	kit.paving(-9.0, 0.0, 9.0, 11.0, Color(0.56, 0.56, 0.53), 11, 0.05)
	kit.wall_run(Vector3(-3, 0, 2), Vector3(3, 0, 2), 0.2, 3.0, [[1.2, 5.6, 1.0, 2.5]], PLASTER)
	kit.wall_run(Vector3(-3, 0, 7), Vector3(3, 0, 7), 0.2, 3.0, [], PLASTER)
	kit.wall_run(Vector3(-3, 0, 2), Vector3(-3, 0, 7.2), 0.2, 3.0, [[1.0, 3.4, 1.0, 2.5]], PLASTER)
	kit.wall_run(Vector3(2.8, 0, 2), Vector3(2.8, 0, 7.2), 0.2, 3.0, [[0.8, 2.2, 0.0, 2.3], [2.8, 4.4, 1.0, 2.5]], PLASTER)
	kit.block(Vector3(-3.6, 3.0, 0.6), Vector3(3.6, 3.3, 7.8), OLIVE)
	kit.block(Vector3(-2.6, 0.05, 2.5), Vector3(2.0, 0.95, 3.1), SiteKit.WOOD, 11, &"wood")
	kit.box(Vector3(-1.4, 0.95, 2.6), Vector3(-0.7, 1.3, 3.0), SiteKit.DARK)
	kit.light(Vector3(-0.6, 2.9, 4.4), Vector3(0.6, 2.98, 4.7), LAMP, 0.8, 4.0)
	kit.light(Vector3(-2.0, 2.92, 0.9), Vector3(2.0, 2.99, 1.05), LAMP, 0.2, 5.0)
	kit.words("STOP", Vector3(0, 2.72, 1.97), 0.34, Color(0.62, 0.16, 0.11))
	for x: float in [-7.4, 6.4]:  # sandbags
		for row in 3:
			for k in 4 - row:
				kit.box(Vector3(x + row * 0.2 + k * 0.42, 0.05 + row * 0.26, 0.6), Vector3(x + 0.4 + row * 0.2 + k * 0.42, 0.29 + row * 0.26, 1.2), Color(0.55, 0.50, 0.37))
		kit.wall(Vector3(x, 0, 0.6), Vector3(x + 1.7, 0.85, 1.2), &"stone")
	kit.flag(Vector3(6.6, 0.05, 6.0), 8.0, [OLIVE, SiteKit.PALE, OLIVE])
	LandfallSites.sign_board(kit, Vector3(-6.6, 0, 4.0), "SOLLEN FIELD", "SHOW YOUR PASS")
	kit.lamp(Vector3(-4.6, 0.05, 1.0), 0.0)
	kit.lamp(Vector3(5.0, 0.05, 1.0), 0.0)


# --- Office -------------------------------------------------------------------------------------------------------

static func _office(kit: CivicKit) -> void:
	kit.paving(-24.0, 0.0, 24.0, 23.0, Color(0.58, 0.57, 0.52), 13, 0.05)
	_house(kit, -22.0, 22.0, 5.7, 18.0, 2)
	kit.words("FIELD OFFICE", Vector3(0, 4.0, 5.55), 0.5, SiteKit.DARK)
	kit.flag(Vector3(8.0, 0.05, 2.6), 11.0, [OLIVE, SiteKit.PALE, OLIVE])
	for x: float in [-16.0, 16.0]:
		kit.block(Vector3(x - 4.0, 0.05, 2.0), Vector3(x + 4.0, 0.5, 3.4), SiteKit.CONCRETE)
		kit.hedge(Vector3(x - 3.7, 0.45, 2.7), Vector3(x + 3.7, 0.45, 2.7), 0.7, 0.9)
	kit.lamp(Vector3(-6.0, 0.05, 2.0), 0.0)
	var lamps := _room(kit, CREAM, Color(0.34, 0.27, 0.20), [-8.0, -4.4, 4.0])
	# The registry: shelves of files, and one drawer that is not on the list.
	for i in 5:
		var x := -9.7 + i * 1.55
		if i == 3:
			continue
		kit.box(Vector3(x, 0.05, 16.4), Vector3(x + 1.5, 2.5, 16.95), Color(0.36, 0.40, 0.36))
		for k in 5:
			for n in 5:
				kit.box(Vector3(x + 0.08 + n * 0.28, 0.2 + k * 0.46, 16.34), Vector3(x + 0.32 + n * 0.28, 0.54 + k * 0.46, 16.4), [Color(0.66, 0.58, 0.40), Color(0.45, 0.24, 0.18), Color(0.30, 0.36, 0.42)][(i + k * 2 + n * 3) % 3])
	kit.wall(Vector3(-9.8, 0, 16.4), Vector3(-1.9, 2.5, 17.0), &"metal")
	kit.box(Vector3(-5.55, 0.05, 15.6), Vector3(-4.45, 1.35, 16.6), Color(0.20, 0.24, 0.22))  # the drawer cabinet in the gap
	for k in 4:
		kit.box(Vector3(-5.48, 0.12 + k * 0.31, 15.57), Vector3(-4.52, 0.40 + k * 0.31, 15.6), Color(0.27, 0.32, 0.29) if k != 2 else Color(0.46, 0.18, 0.13))
		kit.box(Vector3(-5.12, 0.25 + k * 0.31, 15.54), Vector3(-4.88, 0.28 + k * 0.31, 15.57), SiteKit.PALE)
	kit.wall(Vector3(-5.6, 0, 15.6), Vector3(-4.4, 1.35, 16.6), &"metal")
	for desk: Array in [[3.4, 9.4], [3.4, 13.2], [-6.6, 9.6]]:
		var x: float = desk[0]
		var z: float = desk[1]
		kit.block(Vector3(x - 0.9, 0.72, z - 0.45), Vector3(x + 0.9, 0.78, z + 0.45), SiteKit.WOOD, 11, &"wood")
		kit.block(Vector3(x + 0.4, 0.05, z - 0.4), Vector3(x + 0.86, 0.72, z + 0.4), SiteKit.WOOD, 11, &"wood")
		kit.box(Vector3(x - 0.84, 0.05, z - 0.4), Vector3(x - 0.76, 0.72, z + 0.4), SiteKit.WOOD)
		kit.box(Vector3(x - 0.5, 0.78, z - 0.2), Vector3(x + 0.05, 1.0, z + 0.2), Color(0.17, 0.20, 0.19))
		kit.box(Vector3(x + 0.25, 0.78, z - 0.25), Vector3(x + 0.6, 0.83, z + 0.2), Color(0.88, 0.86, 0.76))
		kit.box(Vector3(x - 0.25, 0.44, z + 0.75), Vector3(x + 0.25, 0.5, z + 1.2), Color(0.24, 0.26, 0.22))
		kit.box(Vector3(x - 0.25, 0.5, z + 1.15), Vector3(x + 0.25, 1.0, z + 1.2), Color(0.24, 0.26, 0.22))
		for side: float in [-0.22, 0.18]:
			kit.box(Vector3(x + side, 0.05, z + 0.8), Vector3(x + side + 0.04, 0.44, z + 1.18), SiteKit.DARK)
	kit.box(Vector3(5.92, 1.5, 9.0), Vector3(5.97, 2.7, 12.6), Color(0.70, 0.78, 0.76))  # a chart with a hole in it
	kit.box(Vector3(5.90, 1.9, 11.6), Vector3(5.93, 2.4, 12.1), Color(0.95, 0.94, 0.88))
	_close(kit, lamps)
	kit.words("REGISTRY", Vector3(-6.0, 2.85, 16.93), 0.24, SiteKit.DARK)
	kit.words("STRUCK OUT", Vector3(-5.0, 0.87, 15.55), 0.07, SiteKit.PALE)


# --- Armoury ------------------------------------------------------------------------------------------------------

## Thick walls under a bank of earth, a steel door that stands open by day and night: nobody steals here, says the sign.
static func _armoury(kit: CivicKit) -> void:
	kit.paving(-12.0, 0.0, 12.0, 21.0, Color(0.56, 0.56, 0.53), 11, 0.05)
	var a: Vector3 = ROOMS[&"armoury"][0]
	var b: Vector3 = ROOMS[&"armoury"][1]
	kit.wall_run(Vector3(-9, 0, a.z - 0.8), Vector3(9, 0, a.z - 0.8), 0.8, 4.0, [[8.2, 9.8, 0.0, 2.4]], SiteKit.CONCRETE)
	kit.block(Vector3(-9, 0, a.z), Vector3(a.x, 4.0, 17), SiteKit.CONCRETE)
	kit.block(Vector3(b.x, 0, a.z), Vector3(9, 4.0, 17), SiteKit.CONCRETE)
	kit.block(Vector3(a.x, 0, b.z), Vector3(b.x, 4.0, 17), SiteKit.CONCRETE)
	kit.block(Vector3(-9.3, b.y, a.z - 1.2), Vector3(9.3, 4.1, 17.3), SiteKit.CONCRETE)
	for side: float in [-1.0, 1.0]:  # blast walls
		kit.block(Vector3(side * 10.4 - 0.4, 0, 1.0), Vector3(side * 10.4 + 0.4, 2.6, 18.0), SiteKit.CONCRETE)
	kit.words("ARMOURY", Vector3(0, 3.1, a.z - 0.83), 0.5, FieldSites.RED)
	kit.words("SIGN FOR EVERY ROUND", Vector3(0, 2.66, a.z - 0.83), 0.17, SiteKit.DARK)
	kit.light(Vector3(-0.5, 3.6, a.z - 1.25), Vector3(0.5, 3.72, a.z - 1.05), Color(1.0, 0.55, 0.3), 0.3, 4.0)
	var lamps := _room(kit, Color(0.70, 0.70, 0.64), Color(0.36, 0.38, 0.35))
	for side: float in [-1.0, 1.0]:  # racks of rifles along both walls
		var wall_x := side * 6.9
		kit.box(Vector3(minf(wall_x, wall_x - side * 0.5), 0.05, 6.4), Vector3(maxf(wall_x, wall_x - side * 0.5), 0.35, 12.8), OLIVE)
		kit.box(Vector3(minf(wall_x, wall_x - side * 0.3), 1.1, 6.4), Vector3(maxf(wall_x, wall_x - side * 0.3), 1.2, 12.8), OLIVE)
		kit.wall(Vector3(minf(wall_x, wall_x - side * 0.5), 0, 6.4), Vector3(maxf(wall_x, wall_x - side * 0.5), 1.5, 12.8), &"metal")
		for i in 15:
			var z := 6.7 + i * 0.41
			if i in [4, 5, 11]:
				continue
			kit.rod(Vector3(wall_x - side * 0.4, 0.35, z), Vector3(wall_x - side * 0.2, 1.36, z), 0.022, SiteKit.DARK, 5)
			kit.box(Vector3(wall_x - side * 0.4 - 0.05, 0.35, z - 0.025), Vector3(wall_x - side * 0.4 + 0.05, 0.75, z + 0.025), Color(0.30, 0.20, 0.13))
	kit.block(Vector3(-3.0, 0.05, 14.0), Vector3(3.0, 0.98, 14.6), SiteKit.WOOD, 11, &"wood")
	kit.box(Vector3(-3.1, 0.98, 13.9), Vector3(3.1, 1.03, 14.7), Color(0.30, 0.32, 0.28))
	for i in 4:
		kit.box(Vector3(-2.6 + i * 1.3, 1.03, 14.1), Vector3(-1.8 + i * 1.3, 1.3, 14.5), [OLIVE, Color(0.45, 0.40, 0.26)][i % 2])
	for row in 2:
		for i in 5 - row:
			kit.block(Vector3(-2.9 + i * 1.2 + row * 0.5, 0.05 + row * 0.5, 8.4), Vector3(-1.8 + i * 1.2 + row * 0.5, 0.53 + row * 0.5, 9.2), Color(0.38, 0.38, 0.25) if (i + row) % 3 else Color(0.48, 0.40, 0.26), 11, &"wood")
	_close(kit, lamps)


# --- Barracks -----------------------------------------------------------------------------------------------------

static func _barracks(kit: CivicKit) -> void:
	kit.paving(-22.0, 0.0, 22.0, 17.6, Color(0.56, 0.56, 0.53), 11, 0.05)
	_house(kit, -20.0, 20.0, 2.7, 15.0, 2)
	var number: int = {&"barracks_one": 1, &"barracks_two": 2, &"barracks_three": 3}[kit.site.id]
	kit.words("%d" % number, Vector3(12.0, 3.0, 2.55), 0.7, SiteKit.DARK)
	for x: float in [-19.0, 19.0]:
		kit.rod(Vector3(x, 0, 2.62), Vector3(x, RISE * 2.0, 2.62), 0.06, SiteKit.DARK, 6)
	kit.lamp(Vector3(9.0, 0.05, 1.2), 0.0)
	if number != 1:
		kit.box(Vector3(-0.8, 0.03, 2.66), Vector3(0.8, 2.4, 2.71), OLIVE)
		for i in 2:
			kit.bench(Vector3(-8.0 + i * 16.0, 0.05, 1.6), 0.0, Vector2(0, 0), 0.0)
		return
	kit.words("CLOTHING STORE", Vector3(-4.0, 3.02, 2.55), 0.32, SiteKit.DARK)
	var lamps := _room(kit, CREAM, GREEN, [-7.6, 1.6, 5.2])
	kit.block(Vector3(2.2, 0.05, 9.6), Vector3(3.0, 1.0, 13.0), SiteKit.WOOD, 11, &"wood")
	for i in 4:  # shelves with folded cloth
		var y := 0.4 + i * 0.62
		kit.box(Vector3(-8.9, y, 13.2), Vector3(2.0, y + 0.05, 13.95), SiteKit.STEEL)
		for k in 14:
			if (k * 7 + i * 3) % 5:
				kit.box(Vector3(-8.7 + k * 0.76, y + 0.05, 13.3), Vector3(-8.1 + k * 0.76, y + 0.18 + 0.09 * ((k + i) % 3), 13.9), [OLIVE, OLIVE * 0.8, Color(0.42, 0.40, 0.30)][(k + i) % 3])
	for x: float in [-8.9, -3.5, 1.95]:
		kit.box(Vector3(x, 0.05, 13.2), Vector3(x + 0.05, 2.6, 13.95), SiteKit.DARK)
	kit.wall(Vector3(-8.9, 0, 13.2), Vector3(2.0, 2.6, 14.0), &"metal")
	kit.rod(Vector3(4.2, 1.85, 13.5), Vector3(8.6, 1.85, 13.5), 0.025, SiteKit.STEEL, 5)
	for i in 10:  # uniforms on the rail
		var x := 4.5 + i * 0.42
		kit.box(Vector3(x - 0.05, 0.75, 13.2), Vector3(x + 0.05, 1.75, 13.8), OLIVE if i % 3 else OLIVE * 0.8)
	kit.wall(Vector3(4.2, 0, 13.2), Vector3(8.8, 1.9, 13.8), &"wood")
	for i in 6:  # beds along the left
		var z := 4.4 + i * 1.5
		if z > 11.6:
			break
		kit.box(Vector3(-8.8, 0.42, z), Vector3(-6.9, 0.6, z + 0.9), Color(0.78, 0.76, 0.66))
		kit.box(Vector3(-8.8, 0.6, z), Vector3(-7.2, 0.66, z + 0.9), Color(0.36, 0.40, 0.34))
		kit.box(Vector3(-8.8, 0.05, z), Vector3(-8.74, 1.0, z + 0.9), SiteKit.DARK)
		kit.box(Vector3(-6.94, 0.05, z), Vector3(-6.88, 0.75, z + 0.9), SiteKit.DARK)
		kit.wall(Vector3(-8.8, 0, z), Vector3(-6.9, 0.66, z + 0.9), &"wood")
	_close(kit, lamps)


# --- Lookouts -----------------------------------------------------------------------------------------------------

## A box on legs with a ladder and a lamp that looks along the fence.
static func _lookout(kit: CivicKit) -> void:
	for x: float in [-1.5, 1.5]:
		for z: float in [2.5, 5.5]:
			kit.rod(Vector3(x * 1.35, -0.6, 4.0 + (z - 4.0) * 1.35), Vector3(x, 6.0, z), 0.1, OLIVE, 6)
			kit.wall(Vector3(x * 1.2 - 0.12, 0, 4.0 + (z - 4.0) * 1.2 - 0.12), Vector3(x * 1.2 + 0.12, 6.0, 4.0 + (z - 4.0) * 1.2 + 0.12), &"metal")
	for y: float in [1.8, 4.0]:
		for run: Array in [[Vector3(-1.75, y, 2.25), Vector3(1.75, y + 1.4, 2.35)], [Vector3(-1.75, y, 5.75), Vector3(1.75, y + 1.4, 5.65)], [Vector3(-1.75, y, 2.25), Vector3(-1.7, y + 1.4, 5.7)], [Vector3(1.75, y, 5.75), Vector3(1.7, y + 1.4, 2.3)]]:
			kit.rod(run[0], run[1], 0.04, OLIVE, 4)
	kit.block(Vector3(-1.9, 6.0, 2.1), Vector3(1.9, 6.15, 5.9), SiteKit.WOOD, 11, &"wood")
	for run: Array in [[Vector3(-1.9, 6.15, 2.1), Vector3(1.9, 6.15, 2.1)], [Vector3(-1.9, 6.15, 5.8), Vector3(1.9, 6.15, 5.8)], [Vector3(-1.9, 6.15, 2.1), Vector3(-1.9, 6.15, 5.9)], [Vector3(1.8, 6.15, 2.1), Vector3(1.8, 6.15, 5.9)]]:
		kit.wall_run(run[0], run[1], 0.1, 1.05, [], OLIVE, 8)
	for x: float in [-1.8, 1.8]:
		for z: float in [2.2, 5.8]:
			kit.rod(Vector3(x, 6.15, z), Vector3(x, 8.8, z), 0.05, OLIVE, 4)
	kit.block(Vector3(-2.3, 8.8, 1.7), Vector3(2.3, 8.95, 6.3), OLIVE, 8, &"metal")
	for k in 15:
		kit.rod(Vector3(-0.25, 0.3 + k * 0.4, 1.95), Vector3(0.25, 0.3 + k * 0.4, 1.95), 0.016, SiteKit.STEEL, 4)
	for x: float in [-0.27, 0.27]:
		kit.rod(Vector3(x, 0, 1.95), Vector3(x, 7.0, 1.95), 0.022, SiteKit.STEEL, 4)
	kit.box(Vector3(-0.3, 7.25, 5.95), Vector3(0.3, 7.75, 6.4), SiteKit.DARK)
	kit.light(Vector3(-0.24, 7.3, 6.4), Vector3(0.24, 7.7, 6.43), LAMP, 0.2, 8.0)
