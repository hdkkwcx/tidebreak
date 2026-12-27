class_name FieldSites
extends RefCounted
## What the flying needs: hangars, the control tower, the fuel store, the motor pool, the radar and the quay.

const TIN := Color(0.56, 0.60, 0.44)  # on layer 8
const OLIVE := Color(0.30, 0.34, 0.24)
const PLASTER := Color(0.80, 0.78, 0.69)
const FLOOR := Color(0.50, 0.50, 0.48)
const YELLOW := Color(0.86, 0.66, 0.16)
const RED := Color(0.62, 0.16, 0.11)
const LAMP := Color(1.0, 0.94, 0.82)

# Hangar, in the space of its site
const HALF := 25.0
const DEEP := 40.0
const EAVES := 11.0
const RISE := 3.4  # of the roof above the eaves
const DOOR_HALF := 19.0
const DOOR_HIGH := 9.6
const SKIN := 0.3
# Tower
const SHAFT := Rect2(-4.0, 12.0, 8.0, 8.0)
const CAB := 20.4  # height of its floor
const CAB_HIGH := 3.3
const HOUSE := Rect2(-12.0, 4.0, 24.0, 8.0)


static func outline(site: WorldMap.Site) -> void:
	match site.kind:
		&"hangar":
			CivicKit.far_mass(site, Vector3(-HALF, 0, 2), Vector3(HALF, EAVES, 2 + DEEP), TIN * 0.62, 11.0, 12.0, 0.0)
			CivicKit.far_mass(site, Vector3(-HALF * 0.55, EAVES, 2), Vector3(HALF * 0.55, EAVES + RISE * 0.8, 2 + DEEP), TIN * 0.62, 11.0, 12.0, 0.0)
		&"tower":
			CivicKit.far_mass(site, Vector3(-12, 0, 4), Vector3(12, 4.2, 12), PLASTER * 0.9, 4.0, 3.0, 0.3)
			CivicKit.far_mass(site, Vector3(-4, 0, 12), Vector3(4, CAB, 20), PLASTER * 0.9, 4.0, 4.0, 0.0)
			CivicKit.far_mass(site, Vector3(-5.6, CAB, 10.4), Vector3(5.6, CAB + CAB_HIGH, 21.6), Color(0.3, 0.32, 0.32), 3.3, 1.9, 0.9)
		&"fuel_store":
			for i in 3:
				CivicKit.far_round(site, Vector3(-21 + i * 21, 0, 28), 7.0, 7.0, 9.0, 12, Color(0.72, 0.72, 0.68))
		&"radar":
			CivicKit.far_mass(site, Vector3(-4, 0, 9), Vector3(4, 7.0, 17), PLASTER * 0.85, 3.5, 4.0, 0.0)
		&"motor_pool":
			CivicKit.far_mass(site, Vector3(-36, 0, 40), Vector3(36, 5.0, 54), OLIVE, 5.0, 6.0, 0.0)


static func rooms(site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	match site.kind:
		&"hangar":
			return {site.id: SiteKit.describe(site, Vector3(-HALF + SKIN, 0.0, 2.0), Vector3(HALF - SKIN, EAVES, 2.0 + DEEP - SKIN), Vector3(0, 0.05, 1.0), Vector3(-21, 0.05, 36), 90.0, Vector3(-22.4, 0.05, 36), 270.0)}
		&"tower":
			var cab := SiteKit.describe(site, Vector3(-5.4, CAB, 10.6), Vector3(5.4, CAB + CAB_HIGH, 21.4), Vector3(5.4, CAB, 16.0), Vector3(0, CAB, 12.9), 0.0, Vector3(-2.6, CAB, 12.9), 0.0)
			cab["over_water"] = true  # high up: the ground below it stays whole
			return {&"tower_cab": cab}
	return {}


static func draw(kit: CivicKit) -> void:
	match kit.site.kind:
		&"hangar": _hangar(kit)
		&"tower": _tower(kit)
		&"fuel_store": _fuel_store(kit)
		&"motor_pool": _motor_pool(kit)
		&"radar": _radar(kit)
		&"quay": _quay(kit)


# --- Hangars ------------------------------------------------------------------------------------------------------

static func _hangar(kit: CivicKit) -> void:
	var number: int = {&"hangar_one": 1, &"hangar_two": 2, &"hangar_three": 3}[kit.site.id]
	var z0 := 2.0
	var z1 := z0 + DEEP
	var w := kit.site.width * 0.5
	kit.paving(-w, -3.9, w, 44.0, Color(0.55, 0.55, 0.53), 11, 0.035)
	for side: float in [-1.0, 1.0]:
		var a := side * HALF
		var b := side * (HALF - SKIN)
		kit.block(Vector3(minf(a, b), 0, z0), Vector3(maxf(a, b), EAVES, z1), TIN, 8, &"metal")
		kit.block(Vector3(minf(a, b) - 0.05, 0, z0 - 0.05), Vector3(maxf(a, b) + 0.05, 1.1, z1 + 0.05), SiteKit.CONCRETE, 11, &"stone")
		for i in 6:  # ribs
			var z := z0 + 0.2 + i * (DEEP - 0.4) / 5.0
			kit.box(Vector3(a - 0.25, 0, z - 0.2), Vector3(a + 0.25, EAVES, z + 0.2), OLIVE)
	kit.block(Vector3(-HALF, 0, z1 - SKIN), Vector3(HALF, EAVES, z1), TIN, 8, &"metal")
	kit.wall_run(Vector3(-HALF, 0, z0), Vector3(HALF, 0, z0), SKIN, EAVES, [[HALF - DOOR_HALF, HALF + DOOR_HALF, 0.0, DOOR_HIGH]], TIN, 8)
	kit.gable(-HALF, HALF, z0, z1, EAVES, RISE, 0.6, TIN * 0.9, 8, TIN, 8)
	kit.wall(Vector3(-HALF, EAVES, z0), Vector3(HALF, EAVES + 0.3, z1), &"metal")
	for side: float in [-1.0, 1.0]:  # what stands on the roof has the slope to stand on
		var turn := Basis(Vector3.BACK, -side * atan2(RISE, HALF))
		kit.parts.boxes.append([kit.xf * Transform3D(turn, Vector3(side * HALF * 0.5, EAVES + RISE * 0.5 - 0.1, (z0 + z1) * 0.5)), Vector3(HALF * 1.01, 0.2, DEEP), &"metal"])
		# The leaves of the door, run to the sides on their rail.
		for leaf in 3:
			var x := side * (DOOR_HALF - 1.6 - leaf * 0.5)
			var z := z0 - 0.3 - leaf * 0.16
			kit.box(Vector3(x - 3.0 + side * 3.4, 0.06, z - 0.06), Vector3(x + 3.0 + side * 3.4, DOOR_HIGH, z + 0.06), OLIVE, 8)
		kit.wall(Vector3(side * 20.6 - 3.4, 0, z0 - 0.75), Vector3(side * 20.6 + 3.4, DOOR_HIGH, z0 - 0.2), &"metal")
	kit.box(Vector3(-HALF, DOOR_HIGH, z0 - 0.8), Vector3(HALF, DOOR_HIGH + 0.3, z0), SiteKit.DARK)
	kit.words(str(number), Vector3(0, EAVES + 1.2, z0 - 0.03), 2.1, Color(0.88, 0.86, 0.76))
	kit.words(["", "ROTARY WING", "HEAVY LIFT", "WORKSHOPS"][number], Vector3(0, DOOR_HIGH + 0.75, z0 - 0.03), 0.62, Color(0.88, 0.86, 0.76))
	for x: float in [-12.0, 12.0]:
		kit.light(Vector3(x - 0.5, EAVES - 0.1, z0 - 1.1), Vector3(x + 0.5, EAVES + 0.12, z0 - 0.75), LAMP, 0.1, 5.0)
		kit.box(Vector3(x - 0.56, EAVES + 0.12, z0 - 1.2), Vector3(x + 0.56, EAVES + 0.2, z0), SiteKit.DARK)
	for i in 5:
		kit.prop(&"drum", Vector3(HALF + 0.9 + (i % 2) * 0.8, 0.04, 14.0 + (i / 2) * 0.8), i * 50.0)
	kit.prop(&"pallets", Vector3(-HALF - 1.4, 0.04, 22.0), 90.0)
	kit.prop(&"container", Vector3(-HALF + 6.0, 0.02, z1 + 3.0), 90.0 if number == 3 else 270.0)
	_hangar_inside(kit, number, z0, z1)


static func _hangar_inside(kit: CivicKit, number: int, z0: float, z1: float) -> void:
	kit.indoors()
	var x0 := -HALF + SKIN
	var x1 := HALF - SKIN
	var back := z1 - SKIN
	kit.box(Vector3(x0, 0.0, z0), Vector3(x1, 0.052, back), FLOOR, 11, 4)
	kit.wall(Vector3(x0, -0.3, z0), Vector3(x1, 0.047, back), &"stone")
	kit.box(Vector3(x0, EAVES - 0.04, z0), Vector3(x1, EAVES, back), Color(0.52, 0.54, 0.50), 8, 8)
	for band: Array in [[0.05, 1.6, Color(0.24, 0.32, 0.27)], [1.6, EAVES, Color(0.70, 0.70, 0.63)]]:
		kit.box(Vector3(x0, band[0], z0), Vector3(x0 + 0.02, band[1], back), band[2], 8, 1)
		kit.box(Vector3(x1 - 0.02, band[0], z0), Vector3(x1, band[1], back), band[2], 8, 2)
		kit.box(Vector3(x0, band[0], back - 0.02), Vector3(x1, band[1], back), band[2], 8, 32)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(minf(side * DOOR_HALF, side * x1), band[0], z0 + SKIN), Vector3(maxf(side * DOOR_HALF, side * x1), band[1], z0 + SKIN + 0.02), band[2], 8, 16)
	kit.box(Vector3(-DOOR_HALF, DOOR_HIGH, z0 + SKIN), Vector3(DOOR_HALF, EAVES, z0 + SKIN + 0.02), Color(0.70, 0.70, 0.63), 8, 16)
	for i in 6:  # trusses with lamps between
		var z := z0 + 3.0 + i * 6.8
		for y: float in [EAVES - 0.35, EAVES - 1.5]:
			kit.box(Vector3(x0, y - 0.09, z - 0.09), Vector3(x1, y + 0.09, z + 0.09), OLIVE)
		for k in 16:
			var x := lerpf(x0, x1, k / 16.0)
			var on := lerpf(x0, x1, (k + 1) / 16.0)
			kit.rod(Vector3(x, EAVES - (0.35 if k % 2 else 1.5), z), Vector3(on, EAVES - (1.5 if k % 2 else 0.35), z), 0.045, OLIVE, 4)
		for x: float in [-15.0, 0.0, 15.0]:
			kit.light(Vector3(x - 1.1, EAVES - 1.75, z - 0.14), Vector3(x + 1.1, EAVES - 1.66, z + 0.14), LAMP, 1.6, 3.2)
	# A yellow lane to walk in, and the square a machine stands on.
	for line: Array in [[x0 + 4.0, z0 + 0.5, x0 + 4.12, back - 4.0], [x1 - 4.12, z0 + 0.5, x1 - 4.0, back - 4.0], [x0 + 4.0, back - 4.12, x1 - 4.0, back - 4.0], [-0.08, z0 - 0.0, 0.08, back - 8.0]]:
		kit.box(Vector3(line[0], 0.05, line[1]), Vector3(line[2], 0.062, line[3]), YELLOW, 11, 4)
	_bench(kit, x0 + 0.1, 8.0, 5.0)
	_bench(kit, x0 + 0.1, 30.0, 6.0)
	for i in 7:  # lockers
		kit.box(Vector3(x1 - 0.62, 0.05, 9.0 + i * 0.7), Vector3(x1 - 0.04, 2.0, 9.66 + i * 0.7), Color(0.34, 0.42, 0.40) if i % 3 else Color(0.42, 0.36, 0.24))
	kit.wall(Vector3(x1 - 0.62, 0, 9.0), Vector3(x1, 2.0, 13.9), &"metal")
	for i in 3:
		kit.block(Vector3(x1 - 2.6, 0.05, 20.0 + i * 3.0), Vector3(x1 - 0.5, 1.3 + 0.35 * (i % 2), 22.2 + i * 3.0), Color(0.45, 0.42, 0.28), 11, &"wood")
	kit.box(Vector3(x1 - 0.1, 2.4, 20.0), Vector3(x1 - 0.03, 3.6, 24.0), Color(0.12, 0.2, 0.17))
	kit.box(Vector3(-3.0, 2.0, back - 0.06), Vector3(3.0, 4.4, back - 0.03), Color(0.88, 0.85, 0.74))
	match number:
		3:  # an engine on its stand under a gantry
			for x: float in [-6.0, 6.0]:
				for z: float in [16.0, 21.0]:
					kit.rod(Vector3(x, 0.05, z), Vector3(x, 6.6, 18.5), 0.12, YELLOW, 6)
			kit.box(Vector3(-6.3, 6.5, 18.3), Vector3(6.3, 6.9, 18.7), YELLOW)
			kit.rod(Vector3(0, 6.5, 18.5), Vector3(0, 3.0, 18.5), 0.02, SiteKit.DARK, 4)
			kit.lining.column(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 2.0, 16.7)), 0.62, 0.72, 0.0, 2.2, 14, SiteKit.paint(Color(0.55, 0.56, 0.54)), true)
			kit.lining.column(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 2.0, 18.9)), 0.72, 0.34, 0.0, 1.4, 14, SiteKit.paint(Color(0.32, 0.27, 0.22)), true)
			for z: float in [17.0, 19.0]:
				kit.box(Vector3(-0.8, 0.05, z), Vector3(0.8, 1.35, z + 0.14), YELLOW)
			kit.wall(Vector3(-0.9, 0, 16.6), Vector3(0.9, 2.8, 20.4), &"metal")
			for i in 4:
				kit.block(Vector3(-15.0 + i * 2.4, 0.05, 30.0), Vector3(-13.2 + i * 2.4, 1.0, 31.8), Color(0.40, 0.44, 0.40), 11, &"metal")
		_:
			for side: float in [-1.0, 1.0]:  # steps on wheels
				var x := side * 13.0
				for k in 5:
					kit.box(Vector3(x - 0.6, 0.3 + k * 0.3, 30.0 + k * 0.35), Vector3(x + 0.6, 0.36 + k * 0.3, 30.4 + k * 0.35), SiteKit.STEEL)
				kit.box(Vector3(x - 0.62, 0.12, 30.0), Vector3(x + 0.62, 0.24, 32.0), YELLOW)
				kit.wall(Vector3(x - 0.62, 0, 30.6), Vector3(x + 0.62, 1.7, 32.0), &"metal")
	kit.outdoors()
	kit.words("NO FLAME  NO SMOKING", Vector3(-14.0, 3.2, back - 0.05), 0.42, RED)
	kit.words("DAY'S ORDERS", Vector3(0.0, 4.05, back - 0.07), 0.22, SiteKit.DARK)
	kit.words("Nothing took off. Nothing landed.", Vector3(0.0, 3.5, back - 0.07), 0.17, SiteKit.DARK)
	kit.words("Whoever saw otherwise reports to the field office.", Vector3(0.0, 3.1, back - 0.07), 0.15, SiteKit.DARK)
	kit.room(kit.site.id, kit.lining, Vector3(x0, 0.0, z0), Vector3(x1, EAVES, back), [Vector3(-11, 8.4, 12), Vector3(11, 8.4, 12), Vector3(-11, 8.4, 30), Vector3(11, 8.4, 30)] as Array[Vector3])


static func _bench(kit: CivicKit, x: float, z: float, long: float) -> void:
	kit.box(Vector3(x, 0.86, z), Vector3(x + 0.8, 0.94, z + long), SiteKit.WOOD)
	for leg in 3:
		kit.box(Vector3(x + 0.05, 0.05, z + 0.1 + leg * (long - 0.3) * 0.5), Vector3(x + 0.7, 0.86, z + 0.22 + leg * (long - 0.3) * 0.5), SiteKit.DARK)
	kit.box(Vector3(x + 0.4, 0.94, z + 0.5), Vector3(x + 0.7, 1.16, z + 0.8), Color(0.20, 0.32, 0.45))
	kit.box(Vector3(x + 0.1, 0.94, z + 1.8), Vector3(x + 0.55, 1.2, z + 2.5), RED)
	kit.box(Vector3(x - 0.05, 1.3, z + 0.2), Vector3(x, 2.2, z + long - 0.2), Color(0.36, 0.40, 0.38))
	for i in int(long / 0.4) - 1:
		kit.box(Vector3(x, 1.5 + 0.1 * (i % 3), z + 0.4 + i * 0.4), Vector3(x + 0.03, 2.05, z + 0.46 + i * 0.4), Color(0.70, 0.71, 0.70))
	kit.wall(Vector3(x, 0, z), Vector3(x + 0.8, 1.0, z + long), &"wood")


# --- Tower --------------------------------------------------------------------------------------------------------

## A low house, a shaft, and a glass cab one can climb to by the stairs outside.
static func _tower(kit: CivicKit) -> void:
	var w := kit.site.width * 0.5
	kit.paving(-w, -3.9, w, 30.0, Color(0.58, 0.58, 0.55), 11, 0.035)
	kit.wall_paint(PLASTER, 11, Color(0.62, 0.62, 0.56), Color(0.16, 0.22, 0.22))
	kit.block(Vector3(HOUSE.position.x, 0, HOUSE.position.y), Vector3(HOUSE.end.x, 4.2, HOUSE.end.y), PLASTER)
	kit.box(Vector3(HOUSE.position.x - 0.3, 4.2, HOUSE.position.y - 0.3), Vector3(HOUSE.end.x + 0.3, 4.55, HOUSE.end.y + 0.3), OLIVE)
	for i in 6:
		if i != 2:
			kit.window_on(Vector3(HOUSE.position.x + 2.2 + i * 3.9, 1.1, HOUSE.position.y), Vector3.FORWARD, 2.2, 1.7)
	kit.box(Vector3(-3.0, 0.03, HOUSE.position.y - 0.05), Vector3(-1.4, 2.3, HOUSE.position.y), OLIVE)
	kit.words("FIELD CONTROL", Vector3(0, 3.35, HOUSE.position.y - 0.03), 0.5, SiteKit.DARK)
	var a := SHAFT.position
	var b := SHAFT.end
	kit.block(Vector3(a.x, 0, a.y), Vector3(b.x, CAB - 0.3, b.y), PLASTER)
	for y: float in [6.4, 12.8, CAB - 1.4]:
		kit.box(Vector3(a.x - 0.05, y, a.y - 0.05), Vector3(b.x + 0.05, y + 0.5, b.y + 0.05), OLIVE)
	for y: float in [7.6, 14.0]:
		kit.window_on(Vector3(0, y, a.y), Vector3.FORWARD, 1.6, 2.2)
	_tower_stairs(kit)
	# The cab: floor, a balcony round it, glass leaning on thin posts, a flat roof.
	kit.block(Vector3(-7.0, CAB - 0.3, 9.0), Vector3(7.0, CAB, 23.0), SiteKit.CONCRETE, 11, &"stone")
	for run: Array in [[Vector3(-6.9, CAB, 9.1), Vector3(6.9, CAB, 9.1)], [Vector3(-6.9, CAB, 9.1), Vector3(-6.9, CAB, 22.9)], [Vector3(-6.9, CAB, 22.9), Vector3(6.9, CAB, 22.9)], [Vector3(6.9, CAB, 9.1), Vector3(6.9, CAB, 14.0)], [Vector3(6.9, CAB, 16.2), Vector3(6.9, CAB, 22.9)]]:
		kit.fence(run[0], run[1], 1.1, SiteKit.STEEL)
	var c0 := Vector3(-5.4, CAB, 10.6)
	var c1 := Vector3(5.4, CAB, 21.4)
	kit.wall_run(c0, Vector3(c1.x, CAB, c0.z), 0.12, 0.8, [], PLASTER)
	kit.wall_run(Vector3(c0.x, CAB, c1.z - 0.12), Vector3(c1.x, CAB, c1.z - 0.12), 0.12, 0.8, [], PLASTER)
	kit.wall_run(c0, Vector3(c0.x, CAB, c1.z), 0.12, 0.8, [], PLASTER)
	kit.wall_run(Vector3(c1.x - 0.12, CAB, c0.z), Vector3(c1.x - 0.12, CAB, c1.z), 0.12, 0.8, [[4.8, 6.0, 0.0, 0.8]], PLASTER)
	var sill := Vector3.UP * 0.8
	kit.glazing(Vector3(c1.x, CAB, c0.z) + sill, c0 + sill, CAB_HIGH - 0.8, 6, 1)
	kit.glazing(Vector3(c0.x, CAB, c1.z) + sill, c1 + sill, CAB_HIGH - 0.8, 6, 1)
	kit.glazing(c0 + sill, Vector3(c0.x, CAB, c1.z) + sill, CAB_HIGH - 0.8, 6, 1)
	kit.glazing(c1 + sill, Vector3(c1.x, CAB, 16.6) + sill, CAB_HIGH - 0.8, 3, 1)
	kit.glazing(Vector3(c1.x, CAB, 15.4) + sill, Vector3(c1.x, CAB, c0.z) + sill, CAB_HIGH - 0.8, 3, 1)
	kit.block(Vector3(-6.4, CAB + CAB_HIGH, 9.6), Vector3(6.4, CAB + CAB_HIGH + 0.35, 22.4), OLIVE)
	for at: Array in [[Vector3(-3, 0, 19), 6.0], [Vector3(3, 0, 13), 4.0], [Vector3(3, 0, 19.5), 3.0]]:
		var foot: Vector3 = at[0] + Vector3.UP * (CAB + CAB_HIGH + 0.35)
		kit.rod(foot, foot + Vector3.UP * float(at[1]), 0.05, SiteKit.STEEL, 5)
	kit.light(Vector3(-3.12, CAB + 9.6, 18.88), Vector3(-2.88, CAB + 9.85, 19.12), Color(1.0, 0.14, 0.08), 0.6, 9.0)
	kit.indoors()
	kit.box(Vector3(-5.28, CAB, 10.72), Vector3(5.28, CAB + 0.02, 21.28), Color(0.28, 0.33, 0.31), 11, 4)
	kit.box(Vector3(-5.28, CAB + CAB_HIGH - 0.03, 10.72), Vector3(5.28, CAB + CAB_HIGH, 21.28), Color(0.72, 0.71, 0.65), 11, 8)
	# The desk looks out over the runway; its big switch is what matters.
	kit.box(Vector3(-4.6, CAB + 0.02, 11.0), Vector3(4.6, CAB + 0.78, 11.9), Color(0.30, 0.36, 0.33))
	kit.tilted(Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0, CAB + 0.80, 11.45)), Vector3(-4.6, 0, -0.45), Vector3(4.6, 0.05, 0.5), Color(0.20, 0.23, 0.22))
	kit.wall(Vector3(-4.6, CAB, 11.0), Vector3(4.6, CAB + 1.0, 11.9), &"metal")
	for i in 14:
		var x := -4.2 + i * 0.62
		if absf(x) > 0.5:
			kit.box(Vector3(x, CAB + 0.86, 11.3), Vector3(x + 0.36, CAB + 0.93, 11.6), [Color(0.12, 0.13, 0.13), Color(0.55, 0.52, 0.42), Color(0.16, 0.28, 0.26)][i % 3])
			kit.light(Vector3(x + 0.05, CAB + 0.94, 11.7), Vector3(x + 0.09, CAB + 0.96, 11.74), [Color(0.3, 1.0, 0.45), Color(1.0, 0.7, 0.2), Color(1.0, 0.2, 0.15)][(i * 5) % 3], 2.0, 3.0)
	kit.box(Vector3(-0.3, CAB + 0.84, 11.25), Vector3(0.3, CAB + 1.02, 11.7), YELLOW)
	kit.rod(Vector3(0, CAB + 1.0, 11.45), Vector3(0, CAB + 1.32, 11.6), 0.03, RED, 6)
	for x: float in [-2.6, 2.6]:
		kit.box(Vector3(x - 0.28, CAB + 0.46, 12.7), Vector3(x + 0.28, CAB + 0.54, 13.25), Color(0.18, 0.20, 0.19))
		kit.box(Vector3(x - 0.26, CAB + 0.6, 13.2), Vector3(x + 0.26, CAB + 1.05, 13.28), Color(0.18, 0.20, 0.19))
		kit.rod(Vector3(x, CAB + 0.02, 12.95), Vector3(x, CAB + 0.46, 12.95), 0.04, SiteKit.STEEL, 5)
	# A table with the plan of the field.
	kit.box(Vector3(-2.0, CAB + 0.78, 16.4), Vector3(2.0, CAB + 0.84, 18.8), SiteKit.WOOD)
	kit.box(Vector3(-1.7, CAB + 0.84, 16.7), Vector3(1.7, CAB + 0.85, 18.5), Color(0.80, 0.80, 0.70))
	kit.box(Vector3(-1.4, CAB + 0.85, 17.4), Vector3(1.4, CAB + 0.855, 17.52), Color(0.25, 0.27, 0.27))
	kit.box(Vector3(-0.7, CAB + 0.85, 17.9), Vector3(0.4, CAB + 0.855, 18.15), Color(0.45, 0.47, 0.44))
	for x: float in [-1.85, 1.75]:
		for z: float in [16.5, 18.6]:
			kit.box(Vector3(x, CAB + 0.02, z), Vector3(x + 0.1, CAB + 0.78, z + 0.1), SiteKit.WOOD)
	kit.wall(Vector3(-2.0, CAB, 16.4), Vector3(2.0, CAB + 0.86, 18.8), &"wood")
	kit.box(Vector3(-5.2, CAB + 0.02, 19.8), Vector3(-4.0, CAB + 1.9, 21.2), Color(0.34, 0.40, 0.38))
	kit.wall(Vector3(-5.2, CAB, 19.8), Vector3(-4.0, CAB + 1.9, 21.2), &"metal")
	kit.outdoors()
	kit.words("FIELD LIGHTS", Vector3(0, CAB + 0.74, 11.92), 0.13, SiteKit.PALE, 0.0, 180.0)
	kit.room(&"tower_cab", kit.lining, Vector3(-5.28, CAB, 10.72), Vector3(5.28, CAB + CAB_HIGH, 21.28), [Vector3(-2.4, CAB + 2.9, 16.0), Vector3(2.4, CAB + 2.9, 16.0)] as Array[Vector3])


## Flights of steel stairs up the shaft's left side, to the door of the cab.
static func _tower_stairs(kit: CivicKit) -> void:
	const FLIGHTS := 6
	const WIDE := 1.3
	const FROM := 11.2
	const TO := 20.8
	var rise := CAB / FLIGHTS
	for i in FLIGHTS:
		var inner := i % 2 == 0
		var x0 := 4.2 + (0.0 if inner else WIDE + 0.1)
		var x1 := x0 + WIDE
		var y0 := rise * i
		var z0 := FROM + WIDE if inner else TO - WIDE
		var z1 := TO - WIDE if inner else FROM + WIDE
		var count := 18
		for k in count:
			var z := lerpf(z0, z1, float(k) / count)
			var y := y0 + rise * (k + 1.0) / count
			var deep := absf(z1 - z0) / count
			kit.box(Vector3(x0, y - 0.05, minf(z, z + deep * signf(z1 - z0))), Vector3(x1, y, maxf(z, z + deep * signf(z1 - z0))), SiteKit.STEEL)
		kit.slope(x0, x1, z0, z1, y0 + 0.02, y0 + rise + 0.02)
		for x: float in [x0, x1]:
			kit.rod(Vector3(x, y0 + 0.02, z0), Vector3(x, y0 + rise, z1), 0.06, SiteKit.DARK, 4)
		for y: float in [0.55, 1.05]:
			kit.rod(Vector3(x1, y0 + y, z0), Vector3(x1, y0 + rise + y, z1), 0.025, SiteKit.STEEL, 4)
		if not inner:
			kit.barrier(Vector3(x1, y0, z0), Vector3(x1, y0 + rise, z1), 1.0, 0.06)
		# The landing at its end, across both flights.
		if i < FLIGHTS - 1:
			var low := TO - WIDE if inner else FROM
			kit.block(Vector3(4.2, y0 + rise - 0.08, low), Vector3(4.2 + WIDE * 2.0 + 0.1, y0 + rise, low + WIDE), SiteKit.STEEL, 11, &"metal")
			var out := TO if inner else FROM
			for rail: Array in [[Vector3(4.2, y0 + rise, out), Vector3(4.3 + WIDE * 2.0, y0 + rise, out)], [Vector3(4.3 + WIDE * 2.0, y0 + rise, low), Vector3(4.3 + WIDE * 2.0, y0 + rise, low + WIDE)]]:
				for y: float in [0.55, 1.05]:
					kit.rod(rail[0] + Vector3.UP * y, rail[1] + Vector3.UP * y, 0.025, SiteKit.STEEL, 4)
				kit.barrier(rail[0], rail[1], 1.05, 0.06)
	for x: float in [4.25, 5.6, 6.95]:
		for z: float in [FROM + 0.1, TO - 0.1]:
			kit.rod(Vector3(x, 0, z), Vector3(x, CAB - 0.4, z), 0.07, SiteKit.DARK, 5)


# --- Stores -------------------------------------------------------------------------------------------------------

static func _fuel_store(kit: CivicKit) -> void:
	var w := kit.site.width * 0.5
	var d := kit.site.depth
	kit.paving(-w, 0.0, w, d, Color(0.55, 0.55, 0.52), 11, 0.035)
	for run: Array in [[Vector3(-w, 0, d), Vector3(w, 0, d)], [Vector3(-w, 0, 0.3), Vector3(-w, 0, d)], [Vector3(w, 0, 0.3), Vector3(w, 0, d)], [Vector3(-w, 0, 0.3), Vector3(-6, 0, 0.3)], [Vector3(6, 0, 0.3), Vector3(w, 0, 0.3)]]:
		kit.fence(run[0], run[1], 2.4, SiteKit.STEEL, true)
	for i in 3:
		var at := Vector3(-21.0 + i * 21.0, 0.03, 28.0)
		kit.column(at, 7.0, 7.0, 9.0, Color(0.86, 0.86, 0.80), 28)
		kit.column(at + Vector3.UP * 9.0, 7.0, 0.6, 1.1, Color(0.80, 0.80, 0.75), 28, 11, false)
		for y: float in [3.0, 6.0]:
			kit.column(at + Vector3.UP * y, 7.05, 7.05, 0.12, OLIVE, 28, 11, false)
		kit.words("0%d" % (i + 1), at + Vector3(0, 5.6, -7.12), 1.6, OLIVE)
		for side: Array in [[Vector3(-9.4, 0, -9.4), Vector3(9.4, 0, -9.4)], [Vector3(-9.4, 0, 9.1), Vector3(9.4, 0, 9.1)], [Vector3(-9.4, 0, -9.4), Vector3(-9.4, 0, 9.4)], [Vector3(9.1, 0, -9.4), Vector3(9.1, 0, 9.4)]]:
			kit.wall_run(at + side[0], at + side[1], 0.3, 0.9, [], SiteKit.CONCRETE)
		kit.rod(at + Vector3(2.0, 0.5, -7.0), Vector3(at.x + 2.0, 0.5, 12.0), 0.12, RED, 7)
		for k in 22:  # a ladder
			kit.rod(at + Vector3(-7.15, 0.3 + k * 0.4, -0.25), at + Vector3(-7.15, 0.3 + k * 0.4, 0.25), 0.015, SiteKit.STEEL, 3)
	kit.rod(Vector3(-22.0, 0.5, 12.0), Vector3(24.0, 0.5, 12.0), 0.14, RED, 7)
	kit.block(Vector3(12.0, 0, 5.0), Vector3(20.0, 3.2, 10.0), PLASTER)
	kit.box(Vector3(11.6, 3.2, 4.6), Vector3(20.4, 3.45, 10.4), OLIVE)
	kit.box(Vector3(15.2, 0.03, 4.95), Vector3(16.3, 2.1, 5.0), OLIVE)
	kit.words("KEROSENE", Vector3(16.0, 2.6, 4.97), 0.4, RED)
	kit.lamp(Vector3(-9.0, 0.03, 5.0), 0.0)
	kit.lamp(Vector3(9.0, 0.03, 14.0), 180.0)


## A long open shed for lorries and jeeps, and the yard before it. z 0 is at the road.
static func _motor_pool(kit: CivicKit) -> void:
	var w := kit.site.width * 0.5
	kit.paving(-w, 0.0, w, 57.0, Color(0.50, 0.50, 0.50), 17, 0.035)
	kit.paving(-9.0, -6.4, 9.0, 0.0, Color(0.50, 0.50, 0.50), 17, 0.035)
	for i in 7:
		var x := -36.0 + i * 12.0
		kit.block(Vector3(x - 0.15, 0, 41.0), Vector3(x + 0.15, 4.4, 41.3), OLIVE, 11, &"metal")
		kit.box(Vector3(x - 0.12, 4.2, 41.0), Vector3(x + 0.12, 4.5, 54.0), OLIVE)
	kit.block(Vector3(-36.2, 0, 53.8), Vector3(36.2, 4.9, 54.1), TIN, 8, &"metal")
	for x: float in [-36.2, 35.9]:
		kit.block(Vector3(x, 0, 41.0), Vector3(x + 0.3, 4.6, 54.0), TIN, 8, &"metal")
	kit.tilted(Transform3D(Basis(Vector3.RIGHT, -0.05), Vector3(0, 4.45, 40.0)), Vector3(-37.0, 0, 0), Vector3(37.0, 0.12, 14.8), TIN, 8)
	kit.wall(Vector3(-37, 4.4, 40), Vector3(37, 5.0, 54.6), &"metal")
	for i in 6:
		var x := -30.0 + i * 12.0
		kit.words(str(i + 1), Vector3(x, 3.6, 53.76), 0.9, SiteKit.PALE)
		kit.stripe(x - 6.05, 41.0, x - 5.95, 52.0, YELLOW)
		kit.light(Vector3(x - 0.8, 4.25, 46.0), Vector3(x + 0.8, 4.32, 46.25), LAMP, 0.2, 3.0)
	kit.prop(&"drum", Vector3(34.0, 0.04, 50.0))
	kit.prop(&"pallets", Vector3(33.5, 0.04, 47.0), 90.0)
	for x: float in [-30.0, 0.0, 30.0]:
		kit.lamp(Vector3(x, 0.03, 6.0), 180.0)


## A turning aerial on a squat house, on the island's one hill.
static func _radar(kit: CivicKit) -> void:
	kit.paving(-12.0, 0.0, 12.0, 25.0, Color(0.56, 0.56, 0.53), 11, 0.05, 2.6)
	kit.block(Vector3(-4, 0, 9), Vector3(4, 3.6, 17), PLASTER)
	kit.box(Vector3(-4.3, 3.6, 8.7), Vector3(4.3, 3.95, 17.3), OLIVE)
	kit.box(Vector3(-0.6, 0.05, 8.95), Vector3(0.6, 2.2, 9.0), OLIVE)
	kit.words("KEEP CLEAR OF THE BEAM", Vector3(0, 2.75, 8.97), 0.26, RED)
	kit.column(Vector3(0, 3.95, 13), 1.3, 0.8, 2.6, SiteKit.STEEL, 10)
	kit.parts.movers.append([&"radar", kit.xf * Transform3D(Basis.IDENTITY, Vector3(0, 6.55, 13))])
	for corner: Array in [[Vector3(-12, 0.05, 0.2), Vector3(-2.5, 0.05, 0.2)], [Vector3(2.5, 0.05, 0.2), Vector3(12, 0.05, 0.2)], [Vector3(-12, 0.05, 0.2), Vector3(-12, 0.05, 25)], [Vector3(12, 0.05, 0.2), Vector3(12, 0.05, 25)], [Vector3(-12, 0.05, 25), Vector3(12, 0.05, 25)]]:
		kit.fence(corner[0], corner[1], 2.2, SiteKit.STEEL, true)
	kit.block(Vector3(6.5, 0.05, 15), Vector3(9.5, 1.9, 19), Color(0.34, 0.40, 0.36), 11, &"metal")  # the generator
	kit.lamp(Vector3(-7.0, 0.05, 6.0), 0.0)


## A quay with a floating stage below it, for whoever comes by boat.
static func _quay(kit: CivicKit) -> void:
	var w := kit.site.width * 0.5
	var edge := 19.0  # z of the water's side
	kit.box(Vector3(-w, -9.0, 0.0), Vector3(w, 0.05, edge), Color(0.60, 0.60, 0.57), 11, 63 - 8)
	kit.wall(Vector3(-w, -9.0, 0.0), Vector3(w, 0.05, edge), &"stone")
	kit.box(Vector3(-w, 0.05, edge - 0.6), Vector3(w, 0.28, edge), YELLOW)
	kit.wall(Vector3(-w, 0.05, edge - 0.6), Vector3(w, 0.28, edge), &"stone")
	for i in 11:
		var x := -w + 6.0 + i * 13.4
		kit.column(Vector3(x, 0.05, edge - 1.3), 0.22, 0.28, 0.6, SiteKit.DARK, 9)
		for y: float in [-1.4, -2.6, -3.8]:
			kit.box(Vector3(x - 0.5, y, edge), Vector3(x + 0.5, y + 0.8, edge + 0.3), Color(0.10, 0.10, 0.10))
	# The stage: a pontoon on piles, and stairs along the wall up to the quay.
	var deck := -SollenMap.LEVEL + 0.75
	kit.block(Vector3(-14.0, deck - 0.7, edge + 0.4), Vector3(22.0, deck, edge + 4.4), SiteKit.WOOD, 11, &"wood")
	for x: float in [-13.0, 4.0, 21.0]:
		kit.column(Vector3(x, -9.0, edge + 4.7), 0.18, 0.18, 7.2, Color(0.30, 0.26, 0.20), 7, 11)
	var top := 0.05
	for k in 26:
		var x := -14.0 - k * 0.34
		var y := lerpf(deck, top, (k + 1) / 26.0)
		kit.box(Vector3(x - 0.36, y - 0.08, edge + 0.4), Vector3(x, y, edge + 2.0), SiteKit.STEEL)
	var hull := PackedVector3Array()
	for z: float in [edge + 0.4, edge + 2.0]:
		for p: Vector3 in [Vector3(-13.9, deck, z), Vector3(-22.9, top, z), Vector3(-13.9, deck - 0.5, z), Vector3(-22.9, top - 0.5, z)]:
			hull.append(kit.xf * p)
	kit.parts.hulls.append(hull)
	kit.block(Vector3(-25.4, top - 0.12, edge), Vector3(-22.8, top, edge + 2.0), SiteKit.STEEL, 11, &"metal")
	for y: float in [0.55, 1.05]:
		kit.rod(Vector3(-14.0, deck + y, edge + 2.0), Vector3(-22.9, top + y, edge + 2.0), 0.03, SiteKit.STEEL, 5)
		kit.rod(Vector3(-22.9, top + y, edge + 2.0), Vector3(-25.4, top + y, edge + 2.0), 0.03, SiteKit.STEEL, 5)
	kit.wall(Vector3(-25.4, 0.05, edge - 0.6), Vector3(-23.0, 0.06, edge + 0.1), &"metal")
	# A crane, sheds and boxes.
	kit.column(Vector3(34, 0.05, 13), 1.0, 0.8, 6.0, OLIVE, 10)
	kit.block(Vector3(32.4, 6.0, 11.4), Vector3(35.6, 8.4, 14.6), OLIVE, 11, &"metal")
	kit.rod(Vector3(34, 7.6, 14.5), Vector3(34, 14.5, 25.0), 0.24, YELLOW, 6)
	kit.rod(Vector3(34, 14.4, 25.0), Vector3(34, 2.0, 25.0), 0.02, SiteKit.DARK, 3)
	kit.block(Vector3(48, 0.05, 2), Vector3(66, 4.6, 10), TIN, 8, &"metal")
	kit.box(Vector3(47.6, 4.6, 1.6), Vector3(66.4, 4.9, 10.4), OLIVE)
	kit.words("QUAY STORES", Vector3(57, 3.6, 10.03), 0.6, SiteKit.PALE, 0.0, 180.0)
	for i in 4:
		kit.prop(&"container", Vector3(-60.0 + i * 7.5, 0.05, 6.0), 90.0)
	kit.prop(&"pallets", Vector3(10.0, 0.05, 9.0), 20.0)
	kit.prop(&"drum", Vector3(12.0, 0.05, 9.5))
	kit.prop(&"nets", Vector3(-6.0, 0.05, 14.0), 70.0)
	for x: float in [-50.0, -18.0, 14.0, 46.0]:
		kit.lamp(Vector3(x, 0.05, 11.5), 180.0)
