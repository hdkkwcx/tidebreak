class_name GreenSites
extends RefCounted
## Court Gardens, Ferryman's Green, the sports ground and the cemetery. Paths follow the ground, so the strip by the road may slope.
## In the space of the site: z away from the road, +x to the left of whoever looks at it.

const STONE := CivicKit.PALE_STONE
const TRIM := CivicKit.TRIM_STONE
const DAY := Vector2(7.5, 20.5)
const PLAY := Vector2(9.0, 19.0)
const LAWN := Color(0.62, 0.80, 0.44)  # on layer 23
const PITCH := Color(0.50, 0.70, 0.36)
const COURT := Color(0.52, 0.27, 0.20)
const RUBBER := Color(0.62, 0.36, 0.26)


static func plan(map: WorldMap, site: WorldMap.Site) -> void:
	for line in paths_of(site):
		CourtSites.clear_path(site, line[0], line[1])
	var plant := func(rows: Array) -> void:
		for row: Array in rows:
			CourtSites.tree(map, site, row[0], row[1], row[2], row[3])
	if site.id == &"court_gardens":
		CourtSites.clear(site, -39.5, 0.5, 39.5, 45.5)  # lawns like carpets
		for x: float in [-1.0, 1.0]:
			for i in 5:
				plant.call([[&"fig", x * 37.0, 6.0 + i * 8.6, 0.62]])
			plant.call([[&"yew", x * 4.2, 9.0, 0.75], [&"yew", x * 4.2, 36.0, 0.75], [&"yew", x * 27.5, 9.6, 0.9], [&"yew", x * 27.5, 36.4, 0.9]])
	elif site.id == &"ferrymans_green":
		CourtSites.clear(site, 10.0, 38.0, 54.0, 68.0)
		CourtSites.clear(site, -51.0, 12.0, -25.0, 32.0)
		CourtSites.clear(site, -36.5, 43.0, -13.5, 66.5)
		CourtSites.clear(site, -17.0, 3.0, 13.0, 34.0)  # mown by the entrance, long grass further in
		plant.call([[&"fig", 8.0, 14.0, 1.15], [&"fig", 24.0, 12.0, 1.0], [&"fig", 44.0, 15.0, 1.2], [&"fig", 54.0, 28.0, 0.95], [&"parasol", 6.0, 33.0, 0.9], [&"parasol", 52.0, 76.0, 1.0],
			[&"parasol", 45.0, 82.0, 0.85], [&"fig", 24.0, 82.0, 1.2], [&"fig", 5.0, 80.0, 1.05], [&"fig", -14.0, 82.0, 1.1], [&"parasol", -36.0, 81.0, 0.95], [&"fig", -52.0, 78.0, 1.2],
			[&"fig", -54.0, 58.0, 1.0], [&"fig", -40.0, 63.0, 0.9], [&"parasol", -55.0, 40.0, 0.9], [&"fig", -20.0, 38.0, 1.1], [&"fig", -10.0, 16.0, 0.9], [&"fig", -18.0, 24.0, 0.95],
			[&"fig", -55.0, 9.0, 0.9], [&"fig", -2.0, 60.0, 0.8], [&"fig", -30.0, 38.6, 0.8], [&"fig", 38.0, 31.0, 0.85], [&"shrub", 14.0, 36.0, 1.3], [&"shrub", 47.0, 37.0, 1.2],
			[&"shrub", -14.0, 66.0, 1.2], [&"shrub", -46.0, 68.0, 1.3], [&"shrub", 12.0, 71.0, 1.4], [&"shrub", -22.0, 14.0, 1.2], [&"shrub", 34.0, 74.0, 1.2]])
	elif site.kind == &"sports_ground":
		CourtSites.clear(site, -57.0, 21.5, 29.5, 82.0)
		CourtSites.clear(site, 33.0, 12.0, 57.0, 82.0)
		CourtSites.clear(site, -16.0, 8.0, 10.0, 24.0)
		site.mouths.append(Vector2(20.0, 27.0))
		for i in 7:
			plant.call([[&"fig", -52.0 + i * 5.6, 11.0 + (i % 2) * 3.0, 0.8 + 0.07 * (i % 3)]])
		plant.call([[&"fig", 16.0, 8.0, 0.8], [&"shrub", -20.0, 17.0, 1.2], [&"shrub", 13.0, 16.0, 1.2], [&"shrub", -30.0, 8.0, 1.1]])
	elif site.kind == &"cemetery":
		CourtSites.clear(site, -30.0, 2.0, 30.0, 76.0)  # mown where people come, long towards the walls
		for i in 5:
			for x: float in [-4.6, 4.6]:
				plant.call([[&"yew", x, 13.0 + i * 7.4, 0.95 + 0.08 * ((i * 3) % 4)]])
		plant.call([[&"parasol", -49.0, 70.0, 1.0], [&"parasol", 48.0, 73.0, 1.1], [&"fig", 50.0, 12.0, 0.9], [&"fig", -50.0, 14.0, 0.8], [&"yew", -12.0, 73.0, 1.2], [&"yew", 12.5, 73.0, 1.1],
			[&"yew", 28.0, 45.0, 1.1], [&"yew", -29.0, 45.0, 1.2], [&"yew", 50.0, 44.0, 1.0], [&"yew", -50.0, 43.0, 1.0], [&"shrub", 20.0, 74.0, 1.2], [&"shrub", -24.0, 73.0, 1.2]])
		CivicKit.far_mass(site, Vector3(-4.5, 0, 53), Vector3(4.5, 6.4, 70), Color(0.60, 0.57, 0.50), 6.4, 3.4, 0.2)
		CivicKit.far_hip(site, -4.8, 4.8, 52.6, 70.4, 6.4, 1.1, Color(0.27, 0.29, 0.31))
	for line in paths_of(site):
		if line[2]:
			CourtSites.walk(map, site, line[0])


static func rooms(_site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	return {}


## Paths of a park: [points, width, whether passers-by stroll there, texture layer, colour]
static func paths_of(site: WorldMap.Site) -> Array[Array]:
	var flat := func(points: Array) -> PackedVector2Array: return PackedVector2Array(points)
	if site.id == &"court_gardens":
		var ring := PackedVector2Array()
		for i in 25:
			ring.append(Vector2(cos(TAU * i / 24.0), sin(TAU * i / 24.0)) * 7.0 + Vector2(0, 22))
		return [[flat.call([Vector2(0, -0.2), Vector2(0, 15.4)]), 4.0, true, 13, CivicKit.FLAGS], [flat.call([Vector2(0, 28.6), Vector2(0, 38.6)]), 4.0, true, 13, CivicKit.FLAGS],
			[flat.call([Vector2(-32, 23), Vector2(-6.4, 23)]), 3.0, true, 12, CivicKit.GRAVEL], [flat.call([Vector2(6.4, 23), Vector2(32, 23)]), 3.0, true, 12, CivicKit.GRAVEL],
			[flat.call([Vector2(-31, 8.0), Vector2(-31, 38.6)]), 2.6, true, 12, CivicKit.GRAVEL], [flat.call([Vector2(31, 8.0), Vector2(31, 38.6)]), 2.6, true, 12, CivicKit.GRAVEL],
			[flat.call([Vector2(-32.3, 8.0), Vector2(32.3, 8.0)]), 2.6, true, 12, CivicKit.GRAVEL], [flat.call([Vector2(-32.3, 38.6), Vector2(32.3, 38.6)]), 2.8, true, 12, CivicKit.GRAVEL], [ring, 3.4, false, 13, CivicKit.FLAGS]]
	if site.id == &"ferrymans_green":
		var loop: PackedVector2Array = CivicKit.curve(flat.call([Vector2(0, 7), Vector2(26, 19), Vector2(50, 34), Vector2(55, 54), Vector2(44, 72), Vector2(20, 75), Vector2(-4, 71), Vector2(-26, 73), Vector2(-46, 64), Vector2(-47, 46), Vector2(-36, 35), Vector2(-22, 31), Vector2(-14, 10)]), true)
		return [[loop, 2.8, true, 12, CivicKit.GRAVEL], [flat.call([Vector2(0, -0.2), Vector2(0, 8.0)]), 5.0, true, 13, CivicKit.FLAGS],
			[CivicKit.curve(flat.call([Vector2(0, 8), Vector2(2, 24), Vector2(6, 42), Vector2(7, 58), Vector2(12, 75)])), 2.2, true, 12, CivicKit.GRAVEL],
			[CivicKit.curve(flat.call([Vector2(5, 40), Vector2(-6, 47), Vector2(-18, 53)])), 2.2, false, 12, CivicKit.GRAVEL], [CivicKit.curve(flat.call([Vector2(-47, 50), Vector2(-40, 54), Vector2(-32, 55)])), 2.0, false, 12, CivicKit.GRAVEL],
			[flat.call([Vector2(-36, 35), Vector2(-37, 31)]), 2.6, false, 12, CivicKit.GRAVEL]]
	if site.kind == &"sports_ground":
		return [[flat.call([Vector2(-2, -0.2), Vector2(-2, 8.6)]), 4.0, true, PublicServiceSites.ASPHALT, PublicServiceSites.TARMAC], [flat.call([Vector2(10, 11), Vector2(24, 12), Vector2(31.2, 14), Vector2(31.2, 81)]), 2.4, true, PublicServiceSites.ASPHALT, PublicServiceSites.TARMAC],
			[flat.call([Vector2(23.5, -0.2), Vector2(23.5, 12)]), 5.0, false, PublicServiceSites.ASPHALT, PublicServiceSites.TARMAC]]
	if site.kind == &"cemetery":
		return [[flat.call([Vector2(0, -0.2), Vector2(0, 52.0)]), 3.4, true, 12, CivicKit.GRAVEL], [flat.call([Vector2(-50, 28), Vector2(50, 28)]), 2.0, true, 12, CivicKit.GRAVEL],
			[flat.call([Vector2(-52, 48), Vector2(52, 48)]), 2.0, true, 12, CivicKit.GRAVEL], [flat.call([Vector2(-40, 12), Vector2(-40, 66)]), 1.6, false, 12, CivicKit.GRAVEL], [flat.call([Vector2(40, 12), Vector2(40, 66)]), 1.6, false, 12, CivicKit.GRAVEL]]
	return []


static func draw(kit: CivicKit) -> void:
	for line in paths_of(kit.site):
		# Where paths cross, the next one lies a hair higher, so that the two never flicker.
		kit.path(line[0], line[1], line[4], line[3], 0.08 + 0.004 * paths_of(kit.site).find(line))
	if kit.site.id == &"court_gardens":
		court_gardens(kit)
	elif kit.site.id == &"ferrymans_green":
		ferrymans_green(kit)
	elif kit.site.kind == &"sports_ground":
		sports_ground(kit)
	elif kit.site.kind == &"cemetery":
		cemetery(kit)


## A place on the ground.
static func _on(kit: CivicKit, x: float, z: float, over := 0.0) -> Vector3:
	return Vector3(x, kit.ground(x, z) + over, z)


# --- Court Gardens: clipped, symmetrical, a fountain in the middle ----------------------------------------------------

static func court_gardens(kit: CivicKit) -> void:
	# Railings on a low wall along the street, and a gate between tall piers.
	for side: float in [-1.0, 1.0]:
		kit.garden_wall(Vector2(side * 3.6, 0.5), Vector2(side * 39.6, 0.5), 0.6)
		kit.along(Vector2(side * 3.6, 0.5), Vector2(side * 39.6, 0.5), 3.0, 0.7, func(a: Vector3, b: Vector3) -> void:
			var y := maxf(a.y, b.y)
			kit.railing(Vector3(a.x, y, a.z), Vector3(b.x, y, b.z), 1.15, SiteKit.DARK))
		var foot := _on(kit, side * 3.0, 0.6)
		kit.block(foot + Vector3(-0.5, -0.6, -0.5), foot + Vector3(0.5, 2.9, 0.5), STONE, 11, &"stone")
		kit.box(foot + Vector3(-0.62, 2.9, -0.62), foot + Vector3(0.62, 3.1, 0.62), TRIM)
		kit.ball(foot + Vector3(0, 3.42, 0), 0.34, TRIM, 12)
		# The leaves of the gate stand open.
		kit.railing(foot + Vector3(-side * 0.4, 0.1, 0.5), foot + Vector3(-side * 0.75, 0.1, 2.0), 2.2, SiteKit.DARK)
		kit.hedge(Vector3(side * 38.9, -0.14, 10.0), Vector3(side * 38.9, -0.14, 45.0), 2.0, 1.0)
	for i in 2:
		kit.words(["COURT", "GARDENS"][i], _on(kit, 3.0, 0.6) + Vector3(0, 2.35 - i * 0.24, -0.52), 0.17, Color(0.22, 0.24, 0.22), 0.0, 0.0, &"title")
	for x: float in [-39.2, 1.95]:  # gravel to both sides of the way in, level with the paths
		kit.drape(x, 0.9, x + 37.25, 6.75, CivicKit.GRAVEL, 12, 0.095)
	kit.hedge(Vector3(-38.4, -0.14, 45.2), Vector3(38.4, -0.14, 45.2), 2.0, 1.0)
	_fountain(kit, Vector3(0, -0.06, 22.0))
	# Four parterres: hedge round beds, with a clipped ball at each corner.
	for side: float in [-1.0, 1.0]:
		for z0: float in [11.6, 25.6]:
			var x0 := minf(side * 11.0, side * 27.0)
			var x1 := x0 + 16.0
			var z1 := z0 + 8.8
			var middle := (x0 + x1) * 0.5
			var depth := (z0 + z1) * 0.5
			var g := -0.14
			kit.box(Vector3(x0, g - 0.1, z0), Vector3(x1, g + 0.05, z1), CivicKit.GRAVEL, 12, 4)
			for run: Array in [[x0, z0, middle - 1.0, z0], [middle + 1.0, z0, x1, z0], [x0, z1, middle - 1.0, z1], [middle + 1.0, z1, x1, z1], [x0, z0, x0, z1], [x1, z0, x1, z1]]:
				kit.hedge(Vector3(run[0], g, run[1]), Vector3(run[2], g, run[3]), 0.62, 0.5)
			for k: float in [-1.0, 1.0]:
				kit.hedge(Vector3(middle + k * 1.6, g, z0 + 1.6), Vector3(middle + k * 6.4, g, depth - 0.4), 0.45, 0.4)
				kit.hedge(Vector3(middle + k * 1.6, g, z1 - 1.6), Vector3(middle + k * 6.4, g, depth + 0.4), 0.45, 0.4)
				kit.flowers(Vector3(middle + k * 3.4, g + 0.02, z0 + 1.2), Vector3(middle + k * 7.2, g + 0.02, z0 + 1.2))
				kit.flowers(Vector3(middle + k * 3.4, g + 0.02, z1 - 1.2), Vector3(middle + k * 7.2, g + 0.02, z1 - 1.2))
				for z: float in [z0, z1]:
					kit.ball(Vector3(middle + k * 1.0, g + 0.72, z), 0.42, Color(0.17, 0.27, 0.11), 10)
			kit.column(Vector3(middle, g, depth), 0.42, 0.3, 0.7, TRIM, 12)
			kit.column(Vector3(middle, g + 0.7, depth), 0.3, 0.75, 0.45, TRIM, 14, 11, false)
			kit.dome(Vector3(middle, g + 1.12, depth), 0.62, 0.4, 10, 3, Color(0.52, 0.16, 0.24))
	# At the far end of the axis she who had the marsh drained, before a half circle of hedge.
	kit.statue(Vector3(0, 0.0, 41.2), 0.0, "ISALDE TROWE", "ENGINEER OF THE LOW ROADS")
	for i in 6:
		var a := PI * (0.08 + 0.84 * i / 6.0)
		var b := PI * (0.08 + 0.84 * (i + 1) / 6.0)
		kit.hedge(Vector3(cos(a) * 5.2, -0.14, 40.4 + sin(a) * 3.4), Vector3(cos(b) * 5.2, -0.14, 40.4 + sin(b) * 3.4), 1.8, 0.8)
	# A walk under roses along both sides.
	for side: float in [-1.0, 1.0]:
		for i in 8:
			var z := 11.5 + i * 3.4
			if absf(z - 23.0) < 1.7:
				continue
			for x: float in [side * 31.0 - 1.5, side * 31.0 + 1.5]:
				kit.rod(Vector3(x, -0.2, z), Vector3(x, 2.4, z), 0.05, SiteKit.DARK, 6)
				kit.prop(&"shrub", Vector3(x, -0.2, z + 0.4), i * 70.0, 0.55)
			for k in 6:
				var a := PI * k / 6.0
				var b := PI * (k + 1) / 6.0
				kit.rod(Vector3(side * 31.0 + cos(a) * 1.5, 2.4 + sin(a) * 0.9, z), Vector3(side * 31.0 + cos(b) * 1.5, 2.4 + sin(b) * 0.9, z), 0.045, SiteKit.DARK, 4)
		for x: float in [side * 31.0 - 1.5, side * 31.0 + 1.5]:
			kit.rod(Vector3(x, 2.4, 11.5), Vector3(x, 2.4, 35.3), 0.035, SiteKit.DARK, 4)
		kit.rod(Vector3(side * 31.0, 3.3, 11.5), Vector3(side * 31.0, 3.3, 35.3), 0.035, SiteKit.DARK, 4)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		if absf(cos(a)) > 0.2 and i % 2 == 0 or i in [1, 5]:
			var at := Vector3(sin(a) * 9.0, -0.04, 22.0 + cos(a) * 9.0)
			kit.bench(at, rad_to_deg(a), DAY, 0.5)
	for at: Array in [[-20.0, 6.4, 180.0], [20.0, 6.4, 180.0], [-14.0, 40.4, 0.0], [14.0, 40.4, 0.0], [-24.0, 40.4, 0.0], [24.0, 40.4, 0.0]]:
		kit.bench(_on(kit, at[0], at[1]), at[2], DAY, 0.4)
	for x: float in [-2.8, 2.8]:
		kit.lamp(_on(kit, x, 10.4), 90.0 if x < 0.0 else 270.0)
	for x: float in [-29.0, 29.0]:
		kit.lamp(_on(kit, x, 25.6), 90.0 if x < 0.0 else 270.0)
	for x: float in [-9.0, -16.0, 9.0, 16.0]:
		for z: float in [21.2, 24.8]:
			kit.bollard_light(_on(kit, x, z))
	kit.prop(&"bin", _on(kit, -3.0, 7.0))
	kit.prop(&"bin", _on(kit, 12.0, 40.6))
	kit.notice(_on(kit, -4.6, 6.2), 0.0, "COURT GARDENS", ["Open from dawn to eleven", "Please keep to the paths", "Dogs on a lead, bows on fiddles", "Band concerts at Ferryman's Green"])
	for at: Array in [[-13.0, 21.6, 120.0], [18.6, 26.4, 40.0]]:
		kit.spot(_on(kit, at[0], at[1], 0.02), at[2], &"Farm_Harvest", &"gardener", Vector2(7.0, 15.0), 0.7, 1)
	kit.spot(_on(kit, 9.6, 25.0, 0.02), 200.0, &"Farm_Watering", &"gardener", Vector2(7.0, 11.0), 0.8)
	kit.spot(_on(kit, -1.2, 36.6, 0.1), 180.0, &"Stand", &"civilian", DAY, 0.5)
	kit.spot(_on(kit, 0.0, 36.9, 0.1), 170.0, &"Idle_Talking", &"civilian", DAY, 0.5)


static func _fountain(kit: CivicKit, at: Vector3) -> void:
	# An octagonal basin, a stem, two bowls and thin threads of water.
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var b := TAU * (i + 1.5) / 8.0
		var p := at + Vector3(cos(a), 0, sin(a)) * 4.6
		var q := at + Vector3(cos(b), 0, sin(b)) * 4.6
		var middle := (p + q) * 0.5
		var out := Vector3(middle.x - at.x, 0, middle.z - at.z).normalized()
		var here := CivicKit.on_wall(middle, out)
		var half := p.distance_to(q) * 0.5
		kit.tilted(here, Vector3(-half, 0, -0.32), Vector3(half, 0.55, 0), TRIM)
		kit.tilted(here, Vector3(-half - 0.06, 0.55, -0.42), Vector3(half + 0.06, 0.66, 0.1), STONE)
		kit.barrier(p, q, 0.66, 0.4)
	kit.pool(at + Vector3.UP * 0.42, 4.5, 4.5, Color(0.10, 0.22, 0.22))
	kit.column(at, 0.7, 0.42, 1.3, TRIM, 14)
	kit.column(at + Vector3.UP * 1.3, 0.5, 1.75, 0.45, STONE, 20, 11, false)
	kit.column(at + Vector3.UP * 1.75, 1.75, 1.75, 0.06, Color(0.40, 0.55, 0.56), 20, 11, false)
	kit.column(at + Vector3.UP * 1.75, 0.3, 0.2, 1.0, TRIM, 12, 11, false)
	kit.column(at + Vector3.UP * 2.75, 0.24, 0.85, 0.28, STONE, 16, 11, false)
	kit.ball(at + Vector3.UP * 3.25, 0.24, CivicKit.BRONZE, 10)
	var water := Color(1.25, 1.35, 1.4)
	for i in 14:
		var a := TAU * i / 14.0
		var out := Vector3(cos(a), 0, sin(a))
		kit.rod(at + out * 1.72 + Vector3.UP * 1.8, at + out * 1.95 + Vector3.UP * 1.4, 0.014, water, 3)
		kit.rod(at + out * 1.95 + Vector3.UP * 1.4, at + out * 2.06 + Vector3.UP * 0.45, 0.018, water, 3)
		if i % 2 == 0:
			kit.rod(at + out * 0.84 + Vector3.UP * 3.0, at + out * 1.02 + Vector3.UP * 1.82, 0.012, water, 3)
	for i in 8:  # jets that rise from the rim and fall inwards
		var a := TAU * i / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		var last := at + out * 3.9 + Vector3.UP * 0.45
		for k in range(1, 7):
			var t := k / 6.0
			var next := at + out * lerpf(3.9, 2.5, t) + Vector3.UP * (0.45 + 4.0 * t * (1.0 - t) * 1.1)
			kit.rod(last, next, 0.014, water, 3)
			last = next
	kit.light(at + Vector3(-0.2, 0.44, -1.6), at + Vector3(0.2, 0.47, -1.2), Color(0.6, 0.95, 0.9), 0.2, 3.0)
	kit.light(at + Vector3(-0.2, 0.44, 1.2), at + Vector3(0.2, 0.47, 1.6), Color(0.6, 0.95, 0.9), 0.2, 3.0)


# --- Ferryman's Green: lawns, a pond, music and swings -----------------------------------------------------------------

static func ferrymans_green(kit: CivicKit) -> void:
	kit.along(Vector2(4.0, 0.7), Vector2(59.0, 0.7), 5.0, 0.0, func(a: Vector3, b: Vector3) -> void: kit.hedge(a, b, 1.1, 0.8))
	kit.along(Vector2(-59.0, 0.7), Vector2(-4.0, 0.7), 5.0, 0.0, func(a: Vector3, b: Vector3) -> void: kit.hedge(a, b, 1.1, 0.8))
	# Two timber posts and a beam bid welcome.
	for x: float in [-3.4, 3.4]:
		kit.block(_on(kit, x, 0.8, -0.4) - Vector3(0.18, 0, 0.18), _on(kit, x, 0.8, 3.1) + Vector3(0.18, 0, 0.18), SiteKit.WOOD, 11, &"wood")
	var beam := _on(kit, 0, 0.8, 3.1)
	kit.box(beam + Vector3(-4.0, 0, -0.14), beam + Vector3(4.0, 0.3, 0.14), SiteKit.WOOD)
	kit.box(beam + Vector3(-2.2, -0.62, -0.05), beam + Vector3(2.2, -0.06, 0.05), Color(0.12, 0.28, 0.27))
	kit.words("FERRYMAN'S GREEN", beam + Vector3(0, -0.34, -0.07), 0.34, Color(0.94, 0.90, 0.76), 0.0, 0.0, &"title")
	_pond(kit, Vector3(32, 0, 53))
	_bandstand(kit, Vector3(-25, -0.14, 55))
	_playground(kit)
	# The bell that called the ferry over, before there was a bridge.
	var bell := _on(kit, 10.0, 28.0)
	for x: float in [-0.9, 0.9]:
		kit.block(bell + Vector3(x - 0.12, -0.3, -0.12), bell + Vector3(x + 0.12, 2.6, 0.12), SiteKit.WOOD, 11, &"wood")
	kit.box(bell + Vector3(-1.2, 2.6, -0.16), bell + Vector3(1.2, 2.8, 0.16), SiteKit.WOOD)
	kit.column(bell + Vector3(0, 1.75, 0), 0.38, 0.2, 0.55, CivicKit.GOLD, 14, 11, false)
	kit.dome(bell + Vector3(0, 2.3, 0), 0.2, 0.14, 12, 3, CivicKit.GOLD)
	kit.rod(bell + Vector3(0, 2.4, 0), bell + Vector3(0, 2.6, 0), 0.03, SiteKit.DARK)
	kit.block(bell + Vector3(-0.7, -0.2, -0.9), bell + Vector3(0.7, 0.55, -0.6), STONE, 11, &"stone")
	kit.words("RING ONCE FOR THE FERRY", bell + Vector3(0, 0.38, -0.91), 0.05, Color(0.2, 0.2, 0.19))
	kit.words("TWICE IF YOU MEAN IT", bell + Vector3(0, 0.24, -0.91), 0.05, Color(0.2, 0.2, 0.19))
	# A kiosk with tables by the entrance.
	kit.box(Vector3(-15.0, -0.4, 4.6), Vector3(-6.0, -0.03, 8.8), CivicKit.FLAGS, 13)
	kit.prop(&"kiosk", _on(kit, -12.6, 7.4, 0.1))
	for x: float in [-9.4, -7.0]:
		kit.table(Vector3(x, -0.02, 6.4), 20.0 * x, PLAY, 0.6, true)
	kit.prop(&"board", _on(kit, -10.8, 5.2, 0.1), 15.0)
	# Along the loop: benches, bins, lamps, and small lights between them.
	for at: Array in [[14.0, 16.6, 200.0], [40.0, 24.6, 210.0], [52.4, 45.0, 90.0], [36.0, 71.4, 0.0], [8.0, 71.4, 340.0], [-16.0, 74.8, 180.0], [-49.6, 55.0, 270.0], [-6.0, 24.0, 90.0], [9.6, 50.0, 270.0]]:
		kit.bench(_on(kit, at[0], at[1]), at[2], DAY, 0.42)
	for at: Array in [[17.0, 17.4], [52.6, 48.0], [-19.0, 75.2], [-24.0, 33.6], [-5.0, 9.4]]:
		kit.prop(&"bin", _on(kit, at[0], at[1]))
	for at: Array in [[3.4, 9.6, 0.0], [47.0, 28.6, 0.0], [24.0, 77.0, 0.0], [-49.0, 60.6, 90.0], [-23.0, 33.6, 0.0], [-3.0, 69.0, 0.0]]:
		kit.lamp(_on(kit, at[0], at[1]), at[2])
	for i in 10:
		var line: PackedVector2Array = paths_of(kit.site)[0][0]
		var p := line[i * 7 + 3]
		var q := line[i * 7 + 4]
		var across := Vector2(-(q - p).y, (q - p).x).normalized() * 1.8
		kit.bollard_light(_on(kit, p.x + across.x, p.y + across.y))
	kit.fence(Vector3(-59.6, -0.14, 89.6), Vector3(59.6, -0.14, 89.6), 1.2, SiteKit.DARK)
	kit.bikes(_on(kit, 7.6, 4.2), 0.0, 5)
	kit.notice(_on(kit, 5.0, 2.6), 0.0, "FERRYMAN'S GREEN", ["Bandstand: Saturday from four", "The ducks have already eaten", "No bathing, it is not deep", "Found a glove? Hang it here"])
	var a := func(x: float, z: float) -> Vector3: return _on(kit, x, z, 0.02)
	# Runners morning and evening, someone at gymnastics, picnics, people feeding the ducks, park keepers.
	var loop: PackedVector2Array = paths_of(kit.site)[0][0]
	for i in 4:
		var round_trip: Array[Vector2] = []
		for k in loop.size() - 1:
			if k % 2 == 0:
				round_trip.append(loop[(k + i * 19) % (loop.size() - 1)])
		if i % 2:
			round_trip.reverse()
		CourtSites.beat(kit, round_trip, 3.1 + 0.2 * i, 0.0, &"athlete", [Vector2(6.0, 9.5), Vector2(16.5, 21.0)][i / 2], 0.85)
	for at: Array in [[-3.0, 34.0, 40.0], [-4.6, 35.4, 150.0], [-2.6, 36.0, 300.0]]:
		kit.spot(a.call(at[0], at[1]), at[2], &"Idle_Talking", &"civilian", Vector2(10.0, 19.0), 0.6, 2)
	for at: Array in [[-8.0, 52.0], [-10.4, 50.6], [-9.0, 48.6]]:
		kit.spot(a.call(at[0], at[1]), 200.0, &"Dance", &"athlete", Vector2(7.0, 9.0), 0.8)
	kit.spot(a.call(-20.0, 44.0), 60.0, &"Farm_Harvest", &"gardener", Vector2(7.0, 15.0), 0.8, 1)
	kit.spot(a.call(18.0, 28.0), 200.0, &"Farm_Watering", &"gardener", Vector2(7.0, 12.0), 0.7)


static func _pond(kit: CivicKit, middle: Vector3) -> void:
	# The water lies in a rim of flat stones, for the ground itself is level here.
	var at := Vector3(middle.x, -0.1, middle.z)
	var rx := 18.0
	var rz := 11.5
	kit.pool(at + Vector3.UP * 0.02, rx, rz, Color(0.07, 0.14, 0.11))
	var r := kit.random
	for i in 74:
		var a := TAU * i / 74.0
		var p := at + Vector3(cos(a) * rx, 0, sin(a) * rz)
		var turn := CivicKit.turned(p, r.randf_range(0.0, 360.0))
		var s := r.randf_range(0.45, 0.8)
		kit.tilted(turn, Vector3(-s, -0.3, -s * 0.7), Vector3(s, r.randf_range(0.1, 0.24), s * 0.7), Color(0.95, 0.92, 0.86) * r.randf_range(0.75, 1.15), 13 if i % 3 else 15, 63 - 8)
		if i % 3 == 0 and (cos(a) < -0.1 or i % 6 == 0) and absf(i - 56) > 6:
			kit.prop(&"reeds", at + Vector3(cos(a) * (rx - 1.0), 0.0, sin(a) * (rz - 1.0)), r.randf_range(0.0, 360.0), r.randf_range(0.8, 1.2))
	for i in 16:  # a wall nobody sees, so that nobody walks on the water
		var a := TAU * i / 16.0
		var b := TAU * (i + 1) / 16.0
		kit.barrier(at + Vector3(cos(a) * rx, 0, sin(a) * rz), at + Vector3(cos(b) * rx, 0, sin(b) * rz), 0.8, 0.5)
	for i in 26:  # lily pads
		var a := r.randf_range(0.0, TAU)
		var d := r.randf_range(0.45, 0.8)
		kit.column(at + Vector3(cos(a) * rx * d, 0.05, sin(a) * rz * d), 0.24, 0.24, 0.015, Color(0.18, 0.34, 0.14), 7, 11, false)
	for i in 7:  # ducks
		var a := r.randf_range(0.0, TAU)
		var duck := CivicKit.turned(at + Vector3(cos(a) * rx * 0.5, 0.1, sin(a) * rz * 0.5), r.randf_range(0.0, 360.0))
		var body := Color(0.42, 0.34, 0.26) if i % 2 else Color(0.80, 0.79, 0.74)
		kit.tilted(duck, Vector3(-0.09, -0.05, -0.17), Vector3(0.09, 0.08, 0.15), body)
		kit.tilted(duck, Vector3(-0.05, 0.03, 0.15), Vector3(0.05, 0.12, 0.23), body)
		kit.tilted(duck, Vector3(-0.04, 0.06, -0.24), Vector3(0.04, 0.24, -0.14), Color(0.10, 0.26, 0.18) if i % 2 else body)
		kit.tilted(duck, Vector3(-0.025, 0.15, -0.31), Vector3(0.025, 0.18, -0.24), Color(0.82, 0.56, 0.14))
	# A small deck to stand on, over the near bank.
	var deck := at + Vector3(0, 0, -rz)
	for i in 10:
		kit.box(deck + Vector3(-1.6, 0.24, -1.6 + i * 0.4), deck + Vector3(1.6, 0.32, -1.24 + i * 0.4), SiteKit.WOOD * kit.random.randf_range(0.85, 1.1))
	kit.wall(deck + Vector3(-1.6, 0.0, -1.6), deck + Vector3(1.6, 0.32, 2.4), &"wood")
	kit.slope(deck.x - 1.6, deck.x + 1.6, deck.z - 2.4, deck.z - 1.6, deck.y - 0.02, deck.y + 0.32)
	kit.box(deck + Vector3(-1.6, 0.0, -1.6), deck + Vector3(1.6, 0.24, -1.55), SiteKit.WOOD)
	for run: Array in [[Vector3(-1.55, 0.32, -1.2), Vector3(-1.55, 0.32, 2.35)], [Vector3(-1.55, 0.32, 2.35), Vector3(1.55, 0.32, 2.35)], [Vector3(1.55, 0.32, 2.35), Vector3(1.55, 0.32, -1.2)]]:
		kit.fence(deck + run[0], deck + run[1], 1.0, SiteKit.WOOD)
	kit.spot(deck + Vector3(-0.6, 0.33, 1.7), 170.0, &"Stand", &"civilian", PLAY, 0.8)
	kit.spot(deck + Vector3(0.7, 0.33, 1.6), 200.0, &"Idle_Talking", &"civilian", PLAY, 0.8)


static func _bandstand(kit: CivicKit, at: Vector3) -> void:
	kit.column(at, 6.4, 6.4, 0.2, CivicKit.FLAGS, 16, 13, false)
	kit.column(at, 4.3, 4.3, 1.0, STONE, 8, 11, false)
	kit.column(at + Vector3.UP * 1.0, 4.5, 4.5, 0.12, TRIM, 8, 11, false)
	var hull := PackedVector3Array()
	for i in 8:
		var a := TAU * i / 8.0
		hull.append(kit.xf * (at + Vector3(cos(a) * 4.5, 0, sin(a) * 4.5)))
		hull.append(kit.xf * (at + Vector3(cos(a) * 4.5, 1.12, sin(a) * 4.5)))
	kit.parts.hulls.append(hull)
	var top := at + Vector3.UP * 1.12
	var green := Color(0.11, 0.27, 0.25)
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		var p := top + Vector3(cos(a), 0, sin(a)) * 4.1
		var q := top + Vector3(cos(b), 0, sin(b)) * 4.1
		kit.column(p, 0.09, 0.07, 3.1, green, 8)
		var out := (p + q) * 0.5 - top
		if out.normalized().dot(Vector3(0.9239, 0, -0.3827)) < 0.95:  # the steps come up there
			kit.railing(p, q, 0.95, green)
		for end: Vector3 in [p, q]:
			kit.rod(end + Vector3.UP * 2.5, end.lerp(q if end == p else p, 0.22) + Vector3.UP * 3.05, 0.03, green, 4)
		kit.rod(p + Vector3.UP * 3.05, q + Vector3.UP * 3.05, 0.07, green, 5)
		# The roof: flat panels to a small crown.
		var eave_p := top + Vector3(cos(a) * 4.9, 2.95, sin(a) * 4.9)
		var eave_q := top + Vector3(cos(b) * 4.9, 2.95, sin(b) * 4.9)
		var neck_p := top + Vector3(cos(a) * 0.7, 4.9, sin(a) * 0.7)
		var neck_q := top + Vector3(cos(b) * 0.7, 4.9, sin(b) * 0.7)
		kit.face(eave_q, eave_p, neck_p, neck_q, CivicKit.LEAD if i % 2 else CivicKit.LEAD.lightened(0.06))
		kit.face(eave_p, eave_q, neck_q, neck_p, Color(0.80, 0.76, 0.66))
		kit.rod(eave_p, neck_p, 0.05, green, 4)
		kit.rod(eave_p, eave_q, 0.05, TRIM, 4)
		kit.light(eave_p + Vector3(-0.05, -0.16, -0.05), eave_p + Vector3(0.05, -0.05, 0.05), Color(1.0, 0.76, 0.42), 0.4, 6.0)
	kit.dome(top + Vector3.UP * 4.88, 0.72, 0.6, 8, 4, CivicKit.LEAD)
	kit.ball(top + Vector3.UP * 5.65, 0.16, CivicKit.GOLD)
	# Steps on the side of the path, turned to the open bay.
	var turn := CivicKit.turned(at, 0.0) * Transform3D(Basis(Vector3.UP, deg_to_rad(-67.5)), Vector3.ZERO)
	for i in 6:
		var y := 1.12 - (i + 1) * 0.16
		kit.tilted(turn, Vector3(-1.4, 0, -4.4 - i * 0.32 - 0.32), Vector3(1.4, y, -4.0 - i * 0.32), TRIM)
	var ramp := PackedVector3Array()
	for x: float in [-1.4, 1.4]:
		for p: Vector3 in [Vector3(x, 1.12, -4.1), Vector3(x, 0.15, -6.4), Vector3(x, -0.3, -4.1), Vector3(x, -0.3, -6.4)]:
			ramp.append(kit.xf * turn * p)
	kit.parts.hulls.append(ramp)
	# Chairs and stands for the band; they play on Saturdays and Sundays from four.
	for i in 6:
		var a := TAU * (0.08 + i * 0.14)
		var seat := top + Vector3(cos(a), 0, sin(a)) * 2.5
		var look := CivicKit.turned(seat, rad_to_deg(atan2(cos(a), sin(a))))
		kit.tilted(look, Vector3(-0.2, 0.43, -0.2), Vector3(0.2, 0.47, 0.2), SiteKit.DARK)
		kit.tilted(look, Vector3(-0.2, 0.47, 0.18), Vector3(0.2, 0.92, 0.21), SiteKit.DARK)
		for leg: Vector2 in [Vector2(-0.18, -0.18), Vector2(0.18, -0.18), Vector2(-0.18, 0.18), Vector2(0.18, 0.18)]:
			kit.rod(look * Vector3(leg.x, 0, leg.y), look * Vector3(leg.x, 0.44, leg.y), 0.014, SiteKit.DARK, 3)
		kit.rod(look * Vector3(0, 0, -0.75), look * Vector3(0, 1.0, -0.75), 0.014, SiteKit.DARK, 4)
		kit.tilted(look * Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 1.1, -0.75)), Vector3(-0.24, -0.15, -0.01), Vector3(0.24, 0.15, 0.01), Color(0.88, 0.86, 0.78))
		kit.spot(seat, rad_to_deg(atan2(cos(a), sin(a))), &"Sitting_Talking", &"office", Vector2(16.0, 19.0), 0.95, 2)
	for i in 8:
		var a := TAU * (0.62 + i * 0.05) - 0.35
		var p := at + Vector3(cos(a) * (8.0 + i % 2 * 1.2), 0.02, sin(a) * (8.0 + i % 2 * 1.2))
		kit.spot(p, rad_to_deg(atan2(cos(a), sin(a))), [&"Stand", &"Idle_FoldArms", &"Dance"][i % 3], &"civilian", Vector2(16.0, 19.0), 0.7, 2)


static func _playground(kit: CivicKit) -> void:
	var g := -0.02
	kit.box(Vector3(-50.0, -0.5, 13.0), Vector3(-26.0, g, 31.0), RUBBER)
	kit.wall(Vector3(-50.0, -0.5, 13.0), Vector3(-26.0, g, 31.0), &"dirt")
	for i in 5:  # soft islands of another colour
		kit.column(Vector3(-46.0 + i * 4.4, g, 16.0 + (i * 5) % 12), 1.6, 1.6, 0.012, [Color(0.22, 0.42, 0.42), Color(0.80, 0.62, 0.28)][i % 2], 16, 11, false)
	for run: Array in [[Vector3(-50, g, 13), Vector3(-26, g, 13)], [Vector3(-50, g, 13), Vector3(-50, g, 31)], [Vector3(-26, g, 13), Vector3(-26, g, 31)], [Vector3(-50, g, 31), Vector3(-39, g, 31)], [Vector3(-35, g, 31), Vector3(-26, g, 31)]]:
		kit.fence(run[0], run[1], 0.9, Color(0.18, 0.38, 0.38))
	var red := Color(0.70, 0.22, 0.14)
	var yellow := Color(0.84, 0.62, 0.16)
	# Swings.
	for x: float in [-48.0, -41.4]:
		for z: float in [-0.9, 0.9]:
			kit.rod(Vector3(x, g, 17.0 + z), Vector3(x, 2.5, 17.0), 0.05, red, 6)
		kit.barrier(Vector3(x, g, 16.1), Vector3(x, g, 17.9), 2.0)
	kit.rod(Vector3(-48.0, 2.5, 17.0), Vector3(-41.4, 2.5, 17.0), 0.05, red, 6)
	for i in 3:
		var x := -46.6 + i * 1.95
		var swing: float = [0.0, 0.25, -0.1][i]
		for side: float in [-0.22, 0.22]:
			kit.rod(Vector3(x + side, 2.5, 17.0), Vector3(x + side, 0.52, 17.0 + swing), 0.01, SiteKit.STEEL, 3)
		kit.box(Vector3(x - 0.25, 0.48, 16.9 + swing), Vector3(x + 0.25, 0.53, 17.1 + swing), SiteKit.DARK)
	# A wooden ship to climb on, with a slide from its stern.
	var ship := Vector3(-34.5, g, 20.0)
	for i in 5:
		var half: float = [0.5, 1.1, 1.35, 1.35, 1.15][i]
		kit.block(ship + Vector3(-half, 0, -3.4 + i * 1.3), ship + Vector3(half, 1.2, -2.1 + i * 1.3), SiteKit.WOOD * (0.92 + 0.04 * (i % 3)), 11, &"wood")
	for side: float in [-1.0, 1.0]:
		kit.fence(ship + Vector3(side * 1.3, 1.2, -0.8), ship + Vector3(side * 1.1, 1.2, 1.6), 0.7, SiteKit.WOOD)
	kit.rod(ship + Vector3(0, 1.2, 0.0), ship + Vector3(0, 5.0, 0.0), 0.09, SiteKit.WOOD, 8)
	kit.rod(ship + Vector3(-1.4, 3.9, 0.0), ship + Vector3(1.4, 3.9, 0.0), 0.05, SiteKit.WOOD, 6)
	for side: float in [-1.0, 1.0]:
		for i in 5:
			kit.rod(ship + Vector3(side * 1.3, 1.2, -0.6 + i * 0.3), ship + Vector3(side * 0.05, 4.4, 0.0), 0.012, Color(0.72, 0.64, 0.46), 3)
	var flag := ship + Vector3(0, 4.9, 0)
	kit.face(flag, flag + Vector3(-0.9, -0.1, 0.06), flag + Vector3(-0.9, -0.55, 0.06), flag + Vector3(0, -0.6, 0), yellow)
	kit.face(flag + Vector3(-0.9, -0.1, 0.06), flag, flag + Vector3(0, -0.6, 0), flag + Vector3(-0.9, -0.55, 0.06), yellow)
	var top := ship + Vector3(0, 1.2, 3.1)
	var end := ship + Vector3(0, 0.25, 5.8)
	for side: float in [-1.0, 1.0]:
		kit.face(top + Vector3(-0.32, 0, 0), end + Vector3(-0.32, 0, 0), end + Vector3(0.32, 0, 0), top + Vector3(0.32, 0, 0), SiteKit.STEEL) if side > 0.0 else kit.face(top + Vector3(0.32, 0, 0), end + Vector3(0.32, 0, 0), end + Vector3(-0.32, 0, 0), top + Vector3(-0.32, 0, 0), SiteKit.STEEL)
		kit.rod(top + Vector3(side * 0.34, 0.1, 0), end + Vector3(side * 0.34, 0.1, 0), 0.05, yellow, 5)
	kit.slope(ship.x - 0.4, ship.x + 0.4, end.z, top.z, end.y, top.y)
	kit.steps(ship.x - 0.6, ship.x + 0.6, ship.z - 4.6, ship.z - 3.4, g, ship.y + 1.2, SiteKit.WOOD)
	# A seesaw, a roundabout, springs, a box of sand.
	var beam := Vector3(-45.0, g, 26.0)
	kit.column(beam, 0.16, 0.1, 0.55, SiteKit.DARK, 8)
	kit.rod(beam + Vector3(-1.9, 0.3, 0), beam + Vector3(1.9, 0.85, 0), 0.07, yellow, 6)
	for side: float in [-1.0, 1.0]:
		kit.box(beam + Vector3(side * 1.65 - 0.2, 0.62 + side * 0.24, -0.14), beam + Vector3(side * 1.65 + 0.2, 0.67 + side * 0.24, 0.14), red)
	var wheel := Vector3(-39.6, g, 25.6)
	kit.column(wheel + Vector3.UP * 0.12, 1.25, 1.25, 0.09, Color(0.20, 0.42, 0.44), 18, 11, false)
	kit.wall(wheel - Vector3(0.9, 0, 0.9), wheel + Vector3(0.9, 0.25, 0.9), &"metal")
	for i in 5:
		var a := TAU * i / 5.0
		var out := wheel + Vector3(cos(a), 0, sin(a)) * 1.1
		kit.rod(out + Vector3.UP * 0.2, out + Vector3.UP * 0.95, 0.025, yellow, 5)
		kit.rod(out + Vector3.UP * 0.95, wheel + Vector3.UP * 0.95, 0.025, yellow, 5)
	kit.box(Vector3(-32.0, g, 25.8), Vector3(-27.4, 0.05, 30.0), Color(1.1, 0.95, 0.70), 19, 4)
	for run: Array in [[-32.2, 25.6, -27.2, 25.8], [-32.2, 30.0, -27.2, 30.2], [-32.2, 25.8, -32.0, 30.0], [-27.4, 25.8, -27.2, 30.0]]:
		kit.block(Vector3(run[0], g, run[1]), Vector3(run[2], 0.3, run[3]), SiteKit.WOOD, 11, &"wood")
	kit.column(Vector3(-29.4, 0.05, 27.8), 0.24, 0.12, 0.26, Color(1.0, 0.86, 0.62), 10, 19, false)
	kit.column(Vector3(-30.4, 0.05, 28.4), 0.1, 0.13, 0.2, red, 10, 11, false)
	_children(kit, g)
	# The grown-ups, who stand about and call "not so high".
	for at: Array in [[-49.0, 21.0, 270.0], [-49.0, 28.0, 270.0], [-30.0, 13.8, 180.0]]:
		kit.bench(Vector3(at[0], g, at[1]), at[2], PLAY, 0.6)
	kit.spot(Vector3(-44.6, g + 0.02, 14.6), 180.0, &"Idle_FoldArms", &"civilian", PLAY, 0.7)
	kit.spot(Vector3(-41.8, g + 0.02, 14.2), 150.0, &"Idle_TalkingPhone", &"civilian", PLAY, 0.5)
	kit.spot(Vector3(-31.6, g + 0.02, 21.4), 60.0, &"Idle_Talking", &"civilian", PLAY, 0.7)
	kit.spot(Vector3(-32.8, g + 0.02, 22.0), 250.0, &"Stand", &"civilian", PLAY, 0.7)
	kit.spot(Vector3(-29.0, g + 0.02, 25.0), 180.0, &"Fixing_Kneeling", &"civilian", PLAY, 0.6)
	kit.prop(&"bin", Vector3(-38.6, -0.1, 32.2))


## Children at play: after school on working days, longer at the weekend. SchoolRule protects them as it does pupils.
static func _children(kit: CivicKit, g: float) -> void:
	for days in [1, 2]:
		var hours := Vector2(15.6, 18.5) if days == 1 else Vector2(9.5, 18.5)
		var first := kit.parts.spots.size()
		kit.spot(Vector3(-46.6, 0.20, 17.0), 0.0, &"Sitting_Idle", CharacterLooks.CHILD, hours, 0.9, days)  # on the swings
		kit.spot(Vector3(-42.7, 0.20, 16.9), 0.0, &"Sitting_Talking", CharacterLooks.CHILD, hours, 0.8, days)
		kit.spot(Vector3(-46.65, 0.10, 26.0), 270.0, &"Sitting_Idle", CharacterLooks.CHILD, hours, 0.85, days)  # on the seesaw
		kit.spot(Vector3(-43.35, 0.58, 26.0), 90.0, &"Sitting_Talking", CharacterLooks.CHILD, hours, 0.85, days)
		kit.spot(Vector3(-34.5, g + 1.2, 19.3), 0.0, &"Idle_Talking", CharacterLooks.CHILD, hours, 0.9, days)  # aboard the ship
		kit.spot(Vector3(-30.6, 0.05, 27.6), 300.0, &"Fixing_Kneeling", CharacterLooks.CHILD, hours, 0.9, days)  # in the sand
		kit.spot(Vector3(-28.6, 0.05, 28.7), 60.0, &"Fixing_Kneeling", CharacterLooks.CHILD, hours, 0.8, days)
		for i in 3:  # catch, round the roundabout
			var way: Array[Vector3] = [Vector3(-46.8, 0, 20.2), Vector3(-40.0, 0, 20.0), Vector3(-37.4, 0, 22.4), Vector3(-37.3, 0, 28.6), Vector3(-41.8, 0, 28.9),
				Vector3(-46.4, 0, 28.7), Vector3(-47.9, 0, 26.0), Vector3(-47.8, 0, 22.0)]
			for k in i * 2:
				way.append(way.pop_front())
			kit.spot(way[0] + Vector3.UP * g, 0.0, &"", CharacterLooks.CHILD, hours, 0.9, days)
			var spot := kit.parts.spots[-1]
			spot.pace = 2.5 + 0.12 * i
			spot.goes = &"lap"
			for p in way:
				spot.way.append(kit.site.front * (p + Vector3.UP * g))
		for spot: DailyLife.Spot in kit.parts.spots.slice(first):
			spot.ticket += days  # the same places on other days are other tickets


# --- The sports ground -----------------------------------------------------------------------------------------------

const FIELD := Rect2(-55.0, 24.0, 82.0, 54.0)


static func sports_ground(kit: CivicKit) -> void:
	kit.along(Vector2(-57.0, 0.8), Vector2(-5.0, 0.8), 5.0, 0.0, func(a: Vector3, b: Vector3) -> void: kit.fence(a, b, 1.1, SiteKit.DARK))
	kit.along(Vector2(1.0, 0.8), Vector2(20.0, 0.8), 5.0, 0.0, func(a: Vector3, b: Vector3) -> void: kit.fence(a, b, 1.1, SiteKit.DARK))
	kit.along(Vector2(27.0, 0.8), Vector2(57.0, 0.8), 5.0, 0.0, func(a: Vector3, b: Vector3) -> void: kit.fence(a, b, 1.1, SiteKit.DARK))
	kit.paving(-16.0, 8.4, 11.0, 23.4, CivicKit.FLAGS, 13)
	_field(kit)
	_pavilion(kit)
	for z0: float in [14.0, 48.0]:
		_tennis(kit, Vector3(45.0, -0.02, z0 + 16.0))
	# Four masts with banks of lamps.
	for x: float in [-57.0, 29.6]:
		for z: float in [25.0, 77.0]:
			_mast(kit, Vector3(x, -0.14, z), Vector3(-14.0, 0, 51.0))
	kit.lamp(_on(kit, 1.6, 7.0))
	kit.lamp(_on(kit, 33.0, 12.8), 90.0)
	kit.bikes(Vector3(8.0, 0.04, 9.6), 0.0, 6)
	kit.prop(&"bin", Vector3(-14.6, 0.04, 9.4))
	kit.prop(&"bin", _on(kit, 32.6, 47.0))
	kit.notice(Vector3(4.6, 0.04, 9.2), 0.0, "THIS WEEK", ["Southside v. The Cut, Sunday 3", "Tennis: book at the pavilion", "Boots off indoors. Yes, you", "Lost: one linesman's flag"])
	kit.dropped_kerb(20.0, 27.0)


static func _field(kit: CivicKit) -> void:
	var f := FIELD
	var y := -0.06
	# Mown in stripes.
	for i in 12:
		var x0 := f.position.x - 1.5 + i * (f.size.x + 3.0) / 12.0
		kit.box(Vector3(x0, -0.6, f.position.y - 1.5), Vector3(x0 + (f.size.x + 3.0) / 12.0, y, f.end.y + 1.5), PITCH * (1.14 if i % 2 else 0.94), 23, 4)
	kit.wall(Vector3(f.position.x - 1.5, -0.6, f.position.y - 1.5), Vector3(f.end.x + 1.5, y, f.end.y + 1.5), &"dirt")
	var line := func(x0: float, z0: float, x1: float, z1: float) -> void: kit.stripe(minf(x0, x1) - 0.06, minf(z0, z1) - 0.06, maxf(x0, x1) + 0.06, maxf(z0, z1) + 0.06, Color(0.95, 0.95, 0.92), y + 0.014)
	var middle := f.get_center()
	line.call(f.position.x, f.position.y, f.end.x, f.position.y)
	line.call(f.position.x, f.end.y, f.end.x, f.end.y)
	line.call(f.position.x, f.position.y, f.position.x, f.end.y)
	line.call(f.end.x, f.position.y, f.end.x, f.end.y)
	line.call(middle.x, f.position.y, middle.x, f.end.y)
	for i in 28:
		var a := TAU * i / 28.0
		var b := TAU * (i + 1) / 28.0
		_line(kit, middle + Vector2(cos(a), sin(a)) * 8.0, middle + Vector2(cos(b), sin(b)) * 8.0, y + 0.012)
	for side: float in [-1.0, 1.0]:
		var goal := middle.x + side * f.size.x * 0.5
		for size: Array in [[13.0, 17.0], [4.8, 8.0]]:
			line.call(goal, middle.y - size[1], goal - side * size[0], middle.y - size[1])
			line.call(goal, middle.y + size[1], goal - side * size[0], middle.y + size[1])
			line.call(goal - side * size[0], middle.y - size[1], goal - side * size[0], middle.y + size[1])
		# The goal with its net.
		var white := Color(0.95, 0.95, 0.93)
		for z: float in [-3.66, 3.66]:
			kit.rod(Vector3(goal, y, middle.y + z), Vector3(goal, y + 2.44, middle.y + z), 0.06, white, 8)
			kit.rod(Vector3(goal, y + 2.44, middle.y + z), Vector3(goal + side * 0.8, y + 2.3, middle.y + z), 0.03, white, 5)
			kit.rod(Vector3(goal + side * 0.8, y + 2.3, middle.y + z), Vector3(goal + side * 1.4, y, middle.y + z), 0.03, white, 5)
			kit.barrier(Vector3(goal, y, middle.y + z), Vector3(goal + side * 1.4, y, middle.y + z), 2.4, 0.06)
		kit.rod(Vector3(goal, y + 2.44, middle.y - 3.66), Vector3(goal, y + 2.44, middle.y + 3.66), 0.06, white, 8)
		for i in 15:
			var z := middle.y - 3.66 + i * 7.32 / 14.0
			kit.rod(Vector3(goal + side * 0.8, y + 2.3, z), Vector3(goal + side * 1.4, y, z), 0.007, white, 3)
			kit.rod(Vector3(goal, y + 2.44, z), Vector3(goal + side * 0.8, y + 2.3, z), 0.007, white, 3)
		for i in 6:
			var t := i / 6.0
			var p := Vector3(goal + side * lerpf(1.4, 0.8, t), y + 2.3 * t, middle.y)
			kit.rod(p - Vector3(0, 0, 3.66), p + Vector3(0, 0, 3.66), 0.007, white, 3)
		kit.barrier(Vector3(goal + side * 1.3, y, middle.y - 3.66), Vector3(goal + side * 1.3, y, middle.y + 3.66), 2.2, 0.06)
		for z: float in [f.position.y, f.end.y]:
			kit.rod(Vector3(goal, y, z), Vector3(goal, y + 1.5, z), 0.02, white, 5)
			kit.face(Vector3(goal, y + 1.5, z), Vector3(goal, y + 1.15, z), Vector3(goal - side * 0.45, y + 1.3, z), Vector3(goal - side * 0.45, y + 1.35, z), Color(0.82, 0.34, 0.12))
			kit.face(Vector3(goal, y + 1.15, z), Vector3(goal, y + 1.5, z), Vector3(goal - side * 0.45, y + 1.35, z), Vector3(goal - side * 0.45, y + 1.3, z), Color(0.82, 0.34, 0.12))
	kit.ball(Vector3(middle.x + 3.0, y + 0.12, middle.y + 2.0), 0.11, Color(0.95, 0.95, 0.92), 10)
	for run: Array in [[Vector3(-56.3, -0.1, 79.4), Vector3(28.6, -0.1, 79.4)]]:
		kit.fence(run[0], run[1], 1.0, Color(0.90, 0.90, 0.87))
	kit.fence(Vector3(-57.6, -0.14, 83.6), Vector3(57.6, -0.14, 83.6), 2.4, SiteKit.STEEL, true)
	# Two sides of six. They train on working evenings and play from morning to dusk at the weekend.
	for i in 10:
		var home := Vector2(middle.x + (i % 5 - 2) * 11.0 + (4.0 if i < 5 else -4.0), middle.y + ((i * 7) % 5 - 2) * 8.0)
		for turn: Array in [[Vector2(17.0, 21.0), 1], [Vector2(10.0, 19.0), 2]]:
			var run: Array[Vector2] = []
			for k in 7:
				run.append((home + Vector2(kit.random.randf_range(-13.0, 13.0), kit.random.randf_range(-9.0, 9.0))).clamp(f.position + Vector2.ONE, f.end - Vector2.ONE))
			CourtSites.beat(kit, run, 3.4 + 0.12 * i, 0.45, &"athlete", turn[0], 0.92, turn[1])
	for turn: Array in [[Vector2(17.0, 21.0), 1], [Vector2(10.0, 19.0), 2]]:
		for side: float in [-1.0, 1.0]:
			kit.spot(Vector3(middle.x + side * 39.6, y + 0.02, middle.y), 90.0 * side, &"Idle_FoldArms" if side > 0.0 else &"Stand", &"athlete", turn[0], 0.95, turn[1])
	kit.spot(Vector3(-24.0, 0.0, 22.8), 180.0, &"Idle_FoldArms", &"athlete", Vector2(17.0, 21.0), 0.9)


static func _line(kit: CivicKit, a: Vector2, b: Vector2, y: float) -> void:
	var across := Vector2(-(b - a).y, (b - a).x).normalized() * 0.06
	kit.face(Vector3(a.x - across.x, y, a.y - across.y), Vector3(a.x + across.x, y, a.y + across.y), Vector3(b.x + across.x, y, b.y + across.y), Vector3(b.x - across.x, y, b.y - across.y), Color(0.95, 0.95, 0.92))


## Changing rooms with a small stand on their back, under one roof.
static func _pavilion(kit: CivicKit) -> void:
	var brick := Color(0.95, 0.86, 0.80)
	kit.wall_paint(brick, 4, PublicServiceSites.RENDER, Color(0.12, 0.28, 0.27))
	kit.mass(Vector3(-14.0, 0.04, 11.0), Vector3(8.0, 3.24, 16.4), 1, 3.1, [&"window_small", &"door", &"window_small", &"window_wide", &"window_small", &"door", &"window_small"], [&"blank"], [])
	kit.box(Vector3(-14.4, 3.24, 10.2), Vector3(8.4, 3.44, 16.4), PublicServiceSites.RENDER)
	kit.box(Vector3(-14.4, 3.44, 10.18), Vector3(8.4, 4.4, 10.3), Color(0.12, 0.28, 0.27))
	kit.words("SOUTHSIDE SPORTS GROUND", Vector3(-3.0, 3.92, 10.15), 0.6, Color(0.94, 0.92, 0.82), 1.0)
	# Rows of seats that rise from the pitch towards the building.
	for i in 6:
		var z := 21.6 - i * 0.85
		kit.block(Vector3(-13.0, 0.04, z - 0.85), Vector3(7.0, 0.45 + i * 0.45, z), SiteKit.CONCRETE, 11, &"stone")
		for k in 30:
			var x := -12.6 + k * 0.65 + (0.8 if k >= 15 else 0.0)
			if x > 6.7:
				continue
			var y := 0.45 + i * 0.45
			var tone := Color(0.16, 0.38, 0.38) if (k + i) % 7 else Color(0.82, 0.62, 0.20)
			kit.box(Vector3(x - 0.21, y + 0.38, z - 0.6), Vector3(x + 0.21, y + 0.44, z - 0.2), tone)
			kit.box(Vector3(x - 0.21, y + 0.44, z - 0.66), Vector3(x + 0.21, y + 0.8, z - 0.6), tone)
			kit.box(Vector3(x - 0.04, y, z - 0.5), Vector3(x + 0.04, y + 0.38, z - 0.42), SiteKit.DARK, 11, 63 - 12)
			if (k * 5 + i * 3) % 11 == 0:
				kit.spot(Vector3(x, 0.45 + i * 0.45, z - 0.42), 180.0, &"Sitting_Idle" if k % 2 else &"Sitting_Talking", &"civilian", Vector2(12.0, 19.0), 0.75, 2)
				if k % 3 == 0:
					kit.spot(Vector3(x, 0.45 + i * 0.45, z - 0.42), 180.0, &"Sitting_Idle", &"civilian", Vector2(17.5, 21.0), 0.4, 1)
	kit.box(Vector3(-13.05, 0.04, 16.4), Vector3(7.05, 5.9, 16.5), brick, 4)
	kit.wall(Vector3(-13.05, 0.04, 16.4), Vector3(7.05, 5.9, 16.5))
	for x: float in [-13.0, -3.0, 7.0]:
		kit.rod(Vector3(x, 0.04, 16.6), Vector3(x, 6.6, 16.6), 0.09, SiteKit.DARK, 6)
		kit.rod(Vector3(x, 6.1, 16.6), Vector3(x, 6.75, 22.0), 0.07, SiteKit.DARK, 6)
		kit.rod(Vector3(x, 4.2, 16.6), Vector3(x, 6.4, 19.4), 0.05, SiteKit.DARK, 5)
	var a := Vector3(-13.6, 6.15, 15.6)
	var b := Vector3(7.6, 6.15, 15.6)
	var c := Vector3(7.6, 6.95, 22.4)
	var d := Vector3(-13.6, 6.95, 22.4)
	kit.face(d, c, b, a, SiteKit.STEEL, 8)
	kit.face(a - Vector3.UP * 0.1, b - Vector3.UP * 0.1, c - Vector3.UP * 0.1, d - Vector3.UP * 0.1, PublicServiceSites.RENDER)
	kit.box(Vector3(-13.6, 6.75, 22.38), Vector3(7.6, 7.05, 22.46), Color(0.12, 0.28, 0.27))
	for x: float in [-9.0, 3.0]:
		kit.light(Vector3(x - 1.0, 6.5, 19.0), Vector3(x + 1.0, 6.55, 19.2), Color(1.0, 0.94, 0.82), 0.4, 3.0)
	for x: float in [-10.0, 4.0]:
		kit.spot(Vector3(x, 0.05, 9.4), 200.0 if x < 0.0 else 30.0, &"Idle_Talking" if x < 0.0 else &"Stand", &"athlete", Vector2(16.0, 21.5), 0.7)
	kit.spot(Vector3(-11.1, 0.05, 9.3), 100.0, &"Idle_FoldArms", &"athlete", Vector2(16.0, 21.5), 0.7)
	kit.block(Vector3(12.0, -0.2, 18.0), Vector3(14.6, 2.1, 20.0), Color(0.12, 0.28, 0.27), 8, &"metal")


static func _tennis(kit: CivicKit, at: Vector3) -> void:
	# The court lies along z: 23.8 by 11 metres, inside a cage of wire three metres high.
	var hw := 8.4
	var hd := 15.6
	kit.box(at + Vector3(-hw, -0.5, -hd), at + Vector3(hw, 0, hd), Color(0.20, 0.38, 0.32))
	kit.wall(at + Vector3(-hw, -0.5, -hd), at + Vector3(hw, 0, hd), &"stone")
	kit.box(at + Vector3(-5.5, 0, -11.9), at + Vector3(5.5, 0.008, 11.9), COURT, 11, 4)
	var line := func(x0: float, z0: float, x1: float, z1: float) -> void:
		kit.box(at + Vector3(x0 - 0.03, 0, z0 - 0.03), at + Vector3(x1 + 0.03, 0.016, z1 + 0.03), Color(0.95, 0.95, 0.92), 11, 4)
	for x: float in [-5.5, -4.1, 4.1, 5.5]:
		line.call(x, -11.9, x, 11.9)
	for z: float in [-11.9, 11.9]:
		line.call(-5.5, z, 5.5, z)
	for z: float in [-6.4, 6.4]:
		line.call(-4.1, z, 4.1, z)
	line.call(0.0, -6.4, 0.0, 6.4)
	for x: float in [-6.0, 6.0]:
		kit.rod(at + Vector3(x, 0, 0), at + Vector3(x, 1.1, 0), 0.05, SiteKit.DARK, 6)
	kit.box(at + Vector3(-6.0, 0.95, -0.03), at + Vector3(6.0, 1.05, 0.03), Color(0.95, 0.95, 0.92))
	for i in 40:
		kit.rod(at + Vector3(-6.0 + i * 0.3, 0.05, 0), at + Vector3(-6.0 + i * 0.3, 0.95, 0), 0.006, SiteKit.DARK, 3)
	for i in 5:
		kit.rod(at + Vector3(-6.0, 0.1 + i * 0.19, 0), at + Vector3(6.0, 0.1 + i * 0.19, 0), 0.006, SiteKit.DARK, 3)
	kit.barrier(at + Vector3(-6.0, 0, 0), at + Vector3(6.0, 0, 0), 1.0, 0.06)
	var green := Color(0.10, 0.22, 0.18)
	for run: Array in [[Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd)], [Vector3(-hw, 0, hd), Vector3(hw, 0, hd)], [Vector3(hw, 0, -hd), Vector3(hw, 0, hd)], [Vector3(-hw, 0, -hd), Vector3(-hw, 0, -1.2)], [Vector3(-hw, 0, 1.2), Vector3(-hw, 0, hd)]]:
		kit.fence(at + run[0], at + run[1], 3.0, green, true)
	kit.prop(&"bench", at + Vector3(7.4, 0, 0), 90.0)
	for turn: Array in [[Vector2(9.0, 12.0), 0], [Vector2(16.0, 20.5), 0]]:
		for side: float in [-1.0, 1.0]:
			var run: Array[Vector2] = [Vector2(at.x - 2.6, at.z + side * 11.0), Vector2(at.x + 3.0, at.z + side * 10.0), Vector2(at.x - 0.6, at.z + side * 7.6), Vector2(at.x + 1.6, at.z + side * 12.4)]
			CourtSites.beat(kit, run, 2.8, 0.7, &"athlete", turn[0], 0.75, turn[1])


static func _mast(kit: CivicKit, at: Vector3, to: Vector3) -> void:
	kit.block(at + Vector3(-0.5, -0.4, -0.5), at + Vector3(0.5, 0.35, 0.5), SiteKit.CONCRETE, 11, &"stone")
	kit.column(at + Vector3.UP * 0.35, 0.22, 0.12, 15.5, SiteKit.STEEL, 10)
	var way := Vector3(to.x - at.x, 0, to.z - at.z).normalized()
	var head := Transform3D(Basis.looking_at(way, Vector3.UP), at + Vector3.UP * 15.6)
	kit.tilted(head, Vector3(-1.7, -0.1, -0.12), Vector3(1.7, 1.7, 0.0), SiteKit.DARK)
	for row in 2:
		for i in 4:
			kit.parts.light(kit.xf * head * Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(-1.2 + i * 0.8, 0.35 + row * 0.85, -0.2)), Vector3(-0.3, -0.28, -0.1), Vector3(0.3, 0.28, 0.0), Color(0.96, 0.98, 1.0), 0.15, 7.0)
	# A real light lower down, turned to the pitch: the lamps' own light stands six metres up.
	var foot := at + way * 8.0
	kit.parts.lamps.append(kit.site.front * Transform3D(Basis.IDENTITY, foot))


# --- Northgate cemetery ----------------------------------------------------------------------------------------------

const NAMES := [["Aldous Fenn", "Pilot of the Sound"], ["Marit Quayle", "She kept the light"], ["Joren Pask", "Gone out with the tide"], ["Ottilie Crane", "Teacher"], ["Bram Tolley", "He meant to fix it"],
	["Nell Harrow", "Beloved of many"], ["Corvin Leith", "Mason of this hill"], ["Tamsin Ode", "Sleep, storm, sleep"], ["Edric Vane", "Tram driver, never late"], ["Hesper Lowe", "Home at last"], ["Silas Mordey", "Paid in full"], ["Ruta Vell", "Weaver"],
	["Pell and Ada Stroud", "Together"], ["Ivo Carrack", "Shipwright"]]


static func cemetery(kit: CivicKit) -> void:
	for side: float in [-1.0, 1.0]:
		kit.garden_wall(Vector2(side * 3.2, 0.6), Vector2(side * 54.6, 0.6), 1.7, 0.45, Color(0.80, 0.78, 0.72), 16)
		kit.garden_wall(Vector2(side * 54.6, 0.6), Vector2(side * 54.6, 79.4), 1.7, 0.45, Color(0.80, 0.78, 0.72), 16)
	kit.garden_wall(Vector2(-54.6, 79.4), Vector2(54.6, 79.4), 1.7, 0.45, Color(0.80, 0.78, 0.72), 16)
	# The gate stands under a small roof of slate on oak posts.
	var level := kit.ground(0, 4.0)
	var gate := Vector3(0, level, 0)
	for x: float in [-2.4, 2.4]:
		for z: float in [1.4, 4.4]:
			kit.block(gate + Vector3(x - 0.14, -0.6, z - 0.14), gate + Vector3(x + 0.14, 2.8, z + 0.14), SiteKit.WOOD, 11, &"wood")
		kit.block(gate + Vector3(x - 0.24, -0.6, 1.2), gate + Vector3(x + 0.24, 0.7, 4.6), Color(0.80, 0.78, 0.72), 16, &"stone")
		kit.box(gate + Vector3(x - 0.1, 2.6, 1.0), gate + Vector3(x + 0.1, 2.8, 4.8), SiteKit.WOOD)
		kit.railing(gate + Vector3(x * 0.9, 0.1, 4.5), gate + Vector3(x * 0.86, 0.1, 6.2), 1.9, SiteKit.DARK)
	for z: float in [1.4, 4.4]:
		kit.box(gate + Vector3(-2.6, 2.8, z - 0.1), gate + Vector3(2.6, 3.0, z + 0.1), SiteKit.WOOD)
	kit.gable(-2.7, 2.7, 1.1, 4.7, level + 2.95, 1.7, 0.35, CivicKit.SLATE, 7, SiteKit.WOOD, 11)
	kit.words("NORTHGATE", gate + Vector3(0, 3.5, 1.07), 0.36, Color(0.92, 0.88, 0.76), 0.0, 0.0, &"title")
	_chapel(kit, Vector3(0, -0.14, 52.0))
	# Graves in rows of four families of shape, a few with names that can be read. Rows leave the paths free.
	var r := kit.random
	var named := 0
	for row: float in [16.0, 20.4, 24.4, 32.4, 36.8, 41.2, 53.6, 58.0, 62.4, 67.0]:
		for i in 34:
			var x := -51.0 + i * 3.1
			if absf(x) < (12.5 if row > 50.0 else 6.4) or absf(absf(x) - 40.0) < 1.5 or Vector2(x - 20.0, row - 22.4).length() < 4.0 or r.randf() < 0.14:
				continue
			var at := _on(kit, x + r.randf_range(-0.14, 0.14), row + r.randf_range(-0.12, 0.12))
			var words: Array = []
			if named < NAMES.size() and absf(x) < 14.0 and row < 45.0:
				words = NAMES[named]
				named += 1
			_grave(kit, at, r.randi() % 5 if words.is_empty() else [0, 1, 2][named % 3], words)
	# For those the sea kept.
	var stone := _on(kit, 20.0, 22.4)
	kit.block(stone + Vector3(-2.0, -0.4, -2.0), stone + Vector3(2.0, 0.25, 2.0), TRIM, 11, &"stone")
	kit.block(stone + Vector3(-1.3, 0.25, -1.3), stone + Vector3(1.3, 0.55, 1.3), TRIM, 11, &"stone")
	kit.block(stone + Vector3(-0.8, 0.55, -0.8), stone + Vector3(0.8, 1.9, 0.8), STONE, 11, &"stone")
	kit.column(stone + Vector3.UP * 1.9, 0.78, 0.42, 4.4, STONE, 4, 11, false)
	kit.column(stone + Vector3.UP * 6.3, 0.42, 0.02, 0.5, STONE, 4, 11, false)
	kit.words("TO THOSE THE SEA KEPT", stone + Vector3(0, 1.4, -0.82), 0.11, Color(0.2, 0.2, 0.19), 0.0, 0.0, &"title")
	kit.words("the Marrow, the Gannet, the Patience", stone + Vector3(0, 1.15, -0.82), 0.075, Color(0.2, 0.2, 0.19), 0.0, 0.0, &"title")
	kit.flowers(stone + Vector3(-1.0, 0.2, -1.65), stone + Vector3(1.0, 0.2, -1.65))
	# The keeper's hut with barrow and tap, benches, lamps, bins.
	var hut := _on(kit, -47.0, 71.0)
	kit.block(hut + Vector3(-2.0, -0.4, -1.6), hut + Vector3(2.0, 2.4, 1.6), Color(0.80, 0.78, 0.72), 16, &"stone")
	kit.gable(hut.x - 2.0, hut.x + 2.0, hut.z - 1.6, hut.z + 1.6, hut.y + 2.4, 1.3, 0.3)
	kit.box(hut + Vector3(-0.5, 0, -1.66), hut + Vector3(0.5, 2.05, -1.6), Color(0.12, 0.28, 0.27))
	kit.prop(&"barrels", hut + Vector3(3.0, 0, 0.4))
	for at: Array in [[-10.0, 29.8, 0.0], [12.0, 46.4, 180.0], [-24.0, 46.4, 180.0], [30.0, 29.8, 0.0], [7.0, 49.8, 0.0]]:
		kit.bench(_on(kit, at[0], at[1]), at[2], Vector2(9.0, 18.0), 0.35, 0, &"mourner")
	kit.prop(&"bin", _on(kit, -3.2, 8.4))
	kit.prop(&"bin", _on(kit, 4.0, 46.2))
	kit.lamp(_on(kit, 2.6, 9.4), 270.0)
	kit.lamp(_on(kit, -2.6, 46.0), 90.0)
	kit.notice(_on(kit, -4.4, 7.2), 0.0, "NORTHGATE CEMETERY", ["Open from sunrise to sunset", "Water at the keeper's hut", "Please shut the gate: goats", "Services at the chapel, ask within"])
	for i in 8:
		kit.bollard_light(_on(kit, 2.2 if i % 2 else -2.2, 12.0 + i * 5.0))
	var hours := Vector2(9.0, 18.0)
	for at: Array in [[-10.6, 18.6, 180.0, &"Stand"], [-9.4, 18.8, 190.0, &"Idle_FoldArms"], [17.0, 34.8, 180.0, &"Stand"], [-20.0, 30.7, 180.0, &"Fixing_Kneeling"], [26.6, 22.6, 180.0, &"Stand"], [20.4, 19.0, 180.0, &"Stand"]]:
		kit.spot(_on(kit, at[0], at[1], 0.02), at[2], at[3], &"mourner", hours, 0.55)
	kit.spot(_on(kit, -44.0, 69.0, 0.02), 220.0, &"Farm_Harvest", &"gardener", Vector2(7.0, 16.0), 0.8)
	kit.spot(_on(kit, 9.6, 40.0, 0.02), 90.0, &"Farm_Watering", &"gardener", Vector2(7.0, 11.0), 0.7)
	for i in 7:  # a funeral on some working days, by the chapel door
		kit.spot(Vector3(-2.7 + i * 0.9, 0.0, 50.2 - 0.5 * (i % 2)), 180.0 if i % 3 else 150.0, &"Stand" if i % 2 else &"Idle_FoldArms", &"mourner", Vector2(13.0, 15.0), 0.7, 1)


static func _grave(kit: CivicKit, at: Vector3, kind: int, words: Array) -> void:
	var r := kit.random
	var stone: Color = [Color(0.74, 0.72, 0.66), Color(0.52, 0.54, 0.54), Color(0.86, 0.82, 0.72), Color(0.34, 0.36, 0.37)][r.randi() % 4] * r.randf_range(0.88, 1.06)
	var lean := Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.05, 0.03), r.randf_range(-0.04, 0.04), r.randf_range(-0.03, 0.03))), at) if words.is_empty() else Transform3D(Basis.IDENTITY, at)
	var high := r.randf_range(0.75, 1.1)
	match kind:
		0:  # square shoulders
			kit.tilted(lean, Vector3(-0.36, -0.3, -0.07), Vector3(0.36, high, 0.07), stone)
		1:  # a round head
			kit.tilted(lean, Vector3(-0.36, -0.3, -0.07), Vector3(0.36, high - 0.25, 0.07), stone)
			for i in 5:
				var half := 0.36 * cos(asin((i + 0.5) / 5.0))
				kit.tilted(lean, Vector3(-half, high - 0.25 + i * 0.07, -0.07), Vector3(half, high - 0.18 + i * 0.07, 0.07), stone, 11, 63 - 8)
		2:  # a slab on a plinth, with a curb before it
			kit.tilted(lean, Vector3(-0.5, -0.3, -0.18), Vector3(0.5, 0.2, 0.18), stone)
			kit.tilted(lean, Vector3(-0.42, 0.2, -0.08), Vector3(0.42, high + 0.15, 0.08), stone.lightened(0.08))
			kit.tilted(Transform3D(Basis.IDENTITY, at), Vector3(-0.5, -0.3, -2.0), Vector3(0.5, 0.1, -0.2), stone.darkened(0.1))
			kit.tilted(Transform3D(Basis.IDENTITY, at), Vector3(-0.38, 0.1, -1.88), Vector3(0.38, 0.115, -0.3), Color(0.50, 0.60, 0.36), 23, 4)
		3:  # a ship's post: a tall stake with a small roof, as fishermen had
			kit.tilted(lean, Vector3(-0.09, -0.3, -0.06), Vector3(0.09, high + 0.55, 0.06), SiteKit.WOOD)
			kit.tilted(lean * Transform3D(Basis(Vector3.BACK, 0.7), Vector3(-0.15, high + 0.6, 0)), Vector3(-0.28, -0.03, -0.12), Vector3(0.2, 0.02, 0.12), SiteKit.DARK)
			kit.tilted(lean * Transform3D(Basis(Vector3.BACK, -0.7), Vector3(0.15, high + 0.6, 0)), Vector3(-0.2, -0.03, -0.12), Vector3(0.28, 0.02, 0.12), SiteKit.DARK)
			kit.tilted(lean, Vector3(-0.24, high * 0.6, -0.08), Vector3(0.24, high * 0.6 + 0.3, -0.06), Color(0.86, 0.82, 0.72))
		_:  # an urn on a pillar
			kit.tilted(lean, Vector3(-0.3, -0.3, -0.3), Vector3(0.3, 0.16, 0.3), stone)
			kit.tilted(lean, Vector3(-0.2, 0.16, -0.2), Vector3(0.2, high, 0.2), stone)
			kit.column(lean * Vector3(0, high, 0), 0.08, 0.2, 0.26, stone, 8, 11, false)
			kit.column(lean * Vector3(0, high + 0.26, 0), 0.2, 0.04, 0.12, stone, 8, 11, false)
	kit.barrier(at + Vector3(-0.35, 0, 0), at + Vector3(0.35, 0, 0), high, 0.2)
	if not words.is_empty():
		var front: float = -0.095 if kind == 2 else -0.085
		kit.words(words[0], at + Vector3(0, high - 0.28, front), 0.075, Color(0.13, 0.13, 0.13) if stone.v > 0.45 else Color(0.85, 0.82, 0.72), 0.0, 0.0, &"title")
		kit.words(words[1], at + Vector3(0, high - 0.42, front), 0.048, Color(0.13, 0.13, 0.13) if stone.v > 0.45 else Color(0.85, 0.82, 0.72), 0.0, 0.0, &"title")
	if r.randf() < 0.2:
		kit.column(at + Vector3(0.2, 0, -0.35), 0.07, 0.09, 0.16, Color(0.60, 0.36, 0.26), 7, 11, false)
		for k in 4:
			var tip := at + Vector3(0.2 + 0.06 * cos(k * 1.6), 0.24 + 0.03 * (k % 2), -0.35 + 0.06 * sin(k * 1.6))
			kit.box(tip - Vector3.ONE * 0.035, tip + Vector3.ONE * 0.035, [Color(0.86, 0.22, 0.24), Color(0.94, 0.90, 0.90), Color(0.92, 0.72, 0.2)][k % 3])


static func _chapel(kit: CivicKit, at: Vector3) -> void:
	var stone := Color(0.80, 0.78, 0.72)
	var x0 := -4.5
	var x1 := 4.5
	var z0 := at.z + 1.0
	var z1 := at.z + 18.0
	kit.paving(-7.0, at.z - 3.6, 7.0, at.z + 19.0, CivicKit.FLAGS, 13, 0.0)
	kit.block(Vector3(x0, 0, z0), Vector3(x1, 6.4, z1), stone, 16, &"stone")
	kit.gable(x0, x1, z0, z1, 6.4, 5.0, 0.4, CivicKit.SLATE, 7, stone, 16)
	for side: float in [-1.0, 1.0]:
		for i in 5:
			var z := z0 + 0.5 + i * 3.9
			var x := side * 4.5
			kit.block(Vector3(minf(x, x + side * 0.9), 0, z), Vector3(maxf(x, x + side * 0.9), 3.0, z + 0.7), stone, 16, &"stone")
			kit.box(Vector3(minf(x, x + side * 0.5), 3.0, z), Vector3(maxf(x, x + side * 0.5), 5.0, z + 0.7), stone, 16)
			if i < 4:  # tall lights of coloured glass between the buttresses
				_lancet(kit, Vector3(x, 1.9, z + 2.3), Vector3(side, 0, 0), 0.45, 2.6)
	_lancet(kit, Vector3(0, 6.0, z0), Vector3.FORWARD, 0.8, 1.9)
	_lancet(kit, Vector3(0, 2.4, z1), Vector3.BACK, 1.1, 3.4)
	# The porch, its door, and the bell in its own little gable.
	for x: float in [-1.9, 1.5]:
		kit.block(Vector3(x, 0, z0 - 2.0), Vector3(x + 0.4, 2.7, z0), stone, 16, &"stone")
	kit.gable(-1.9, 1.9, z0 - 2.0, z0, 2.7, 1.9, 0.25, CivicKit.SLATE, 7, stone, 16)
	kit.box(Vector3(-1.5, 2.6, z0 - 2.0), Vector3(1.5, 2.8, z0 - 1.7), stone, 16)
	kit.box(Vector3(-0.95, 0, z0 - 0.08), Vector3(0.95, 2.6, z0), Color(0.25, 0.16, 0.10))
	for y: float in [0.5, 1.9]:
		for x: float in [-0.9, 0.08]:
			kit.box(Vector3(x, y, z0 - 0.11), Vector3(x + 0.8, y + 0.07, z0 - 0.08), SiteKit.DARK)
	for x: float in [-0.75, 0.45]:
		kit.box(Vector3(x, 11.0, z0 + 0.1), Vector3(x + 0.3, 13.2, z0 + 0.7), stone, 16)
	kit.gable(-0.85, 0.85, z0, z0 + 0.8, 13.2, 0.9, 0.12, CivicKit.SLATE, 7, stone, 16)
	kit.box(Vector3(-0.8, 10.6, z0 + 0.05), Vector3(0.8, 11.3, z0 + 0.75), stone, 16)
	kit.column(Vector3(0, 12.1, z0 + 0.4), 0.32, 0.16, 0.5, CivicKit.GOLD, 12, 11, false)
	kit.rod(Vector3(0, 12.6, z0 + 0.4), Vector3(0, 13.2, z0 + 0.4), 0.03, SiteKit.DARK)
	kit.rod(Vector3(0, 14.0, z0 + 0.4), Vector3(0, 15.2, z0 + 0.4), 0.03, CivicKit.GOLD)
	kit.ball(Vector3(0, 14.9, z0 + 0.4), 0.13, CivicKit.GOLD)
	kit.wall_lantern(Vector3(2.4, 2.3, z0), Vector3.FORWARD)
	kit.wall_lantern(Vector3(-2.4, 2.3, z0), Vector3.FORWARD)


## A narrow window with a pointed head, its glass dimly lit from within at night.
static func _lancet(kit: CivicKit, at: Vector3, out: Vector3, half: float, tall: float) -> void:
	var here := CivicKit.on_wall(at, out)
	var tones := [Color(0.16, 0.32, 0.40), Color(0.46, 0.18, 0.14), Color(0.52, 0.42, 0.16)]
	for i in 3:
		var y0 := tall * i / 3.0
		kit.parts.light(kit.xf * here, Vector3(-half, y0, 0.0), Vector3(half, y0 + tall / 3.0 - 0.04, 0.03), tones[i], 0.12, 1.3)
	kit.face(here * Vector3(-half, tall, 0.03), here * Vector3(half, tall, 0.03), here * Vector3(0, tall + half * 1.5, 0.03), here * Vector3(0, tall + half * 1.5, 0.03), tones[0])
	for side: float in [-1.0, 1.0]:
		kit.rod(here * Vector3(side * (half + 0.06), 0, 0.04), here * Vector3(side * (half + 0.06), tall, 0.04), 0.08, TRIM, 4)
		kit.rod(here * Vector3(side * (half + 0.06), tall, 0.04), here * Vector3(0, tall + half * 1.6, 0.04), 0.08, TRIM, 4)
	kit.tilted(here, Vector3(-half - 0.2, -0.16, 0), Vector3(half + 0.2, 0, 0.16), TRIM)
	kit.rod(here * Vector3(0, 0, 0.05), here * Vector3(0, tall + half, 0.05), 0.025, SiteKit.DARK, 4)
