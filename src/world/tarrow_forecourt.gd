class_name TarrowForecourt
extends PortKit
## The square before the terminal: a long basin with fountains between rows of palms, which leads the eye to the clock, and a rank for cabs.
## Site space: z runs south, towards the terminal. The water itself moves and hangs in PortWater.

const LONG := 194.0
const HALF := 28.0
const WATER := Vector2(26.0, 168.0)  # the basin, from and to
const WIDE := 6.0  # half of it
const ROUND := Vector3(0, 0.07, 97.0)  # where it widens
const RADIUS := 13.0
const KERB := 0.5
const LEVEL := 0.36  # of the water
const PALMS: Array[float] = [13.6, 19.4]
const LAWN := Vector2(11.6, 21.4)
const WARM_FLAGS := Color(1.32, 1.28, 1.2)


## Cabs wait along the east side, nose to tail, where the way to the doors is shortest. They join the atlas after the island: parking places in its plan
## would shift the numbers of all others.
static func open_rank(atlas: Atlas, site: WorldMap.Site) -> void:
	for i in 7:
		atlas.parking.append(site.front * Transform3D(Basis(Vector3.UP, PI), Vector3(HALF - 2.2, 0.1, 128.0 + i * 6.4)))
		if i in [1, 2, 4, 5]:
			atlas.parking_mix[atlas.parking.size() - 1] = &"taxi"


func draw() -> void:
	kit.paving(-HALF, 0.0, HALF, LONG, WARM_FLAGS, 13, 0.07)
	_basin()
	for side: float in [-1.0, 1.0]:
		_side(side)
	_gate()
	_rank()
	_people()


## Half the width of the water at some way along it.
static func half_at(z: float) -> float:
	var off := absf(z - ROUND.z)
	return maxf(WIDE, sqrt(maxf(RADIUS * RADIUS - off * off, 0.0)))


func _basin() -> void:
	# Its rim, piece by piece along both sides, then across the ends.
	var cut := sqrt(RADIUS * RADIUS - WIDE * WIDE)
	var high := 0.55
	for side: float in [-1.0, 1.0]:
		for run: Array in [[WATER.x, ROUND.z - cut], [ROUND.z + cut, WATER.y]]:
			var inner := side * WIDE
			var outer := side * (WIDE + KERB)
			kit.block(Vector3(minf(inner, outer), -0.3, run[0]), Vector3(maxf(inner, outer), high, run[1]), BASALT, 16, &"stone")
			kit.box(Vector3(minf(inner, outer) - 0.08, high, run[0] - 0.08), Vector3(maxf(inner, outer) + 0.08, high + 0.09, run[1] + 0.08), TRIM)
	for z: float in [WATER.x, WATER.y]:
		var out := z + KERB * signf(z - ROUND.z)
		kit.block(Vector3(-WIDE - KERB, -0.3, minf(z, out)), Vector3(WIDE + KERB, high, maxf(z, out)), BASALT, 16, &"stone")
		kit.box(Vector3(-WIDE - KERB - 0.08, high, minf(z, out) - 0.08), Vector3(WIDE + KERB + 0.08, high + 0.09, maxf(z, out) + 0.08), TRIM)
	var open := asin(WIDE / RADIUS)
	for side: float in [0.0, 1.0]:
		var from := -PI * 0.5 + open + side * PI
		var to := from + PI - open * 2.0
		const PIECES := 16
		for i in PIECES:
			var a := lerpf(from, to, float(i) / PIECES)
			var b := lerpf(from, to, (i + 1.0) / PIECES)
			var facet := on_ring(ROUND, (a + b) * 0.5, RADIUS + KERB)
			var half := (RADIUS + KERB) * tan((b - a) * 0.5)
			_tilted(facet, Vector3(-half, -0.3, -KERB), Vector3(half, high - 0.07, 0.0), BASALT, 16)
			_tilted(facet, Vector3(-half - 0.02, high - 0.07, -KERB - 0.08), Vector3(half + 0.02, high + 0.02, 0.08), TRIM)
			_stop(facet, Vector3(-half, -0.3, -KERB), Vector3(half, high, 0.0))
	# Four bowls in the corners where the round begins, and the great one in its middle.
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_bowl(Vector3(x * (WIDE + 2.6), 0.07, ROUND.z + z * (cut + 3.4)), 1.0, 1.0)
	var heart := Vector3(0, 0.0, ROUND.z)
	kit.column(heart, 3.4, 3.0, 0.8, BASALT, 16, 16)
	band(heart, 3.0, 0.8, 3.25, 0.95, 32, TRIM)
	kit.column(heart + Vector3.UP * 0.8, 0.9, 0.6, 1.9, BASALT, 12, 16)
	band(heart, 0.6, 2.3, 2.6, 3.1, 32, COPPER, SHEET)
	band(heart, 2.6, 3.1, 2.7, 3.25, 32, GOLD)
	kit.column(heart + Vector3.UP * 3.0, 0.4, 0.3, 1.3, BASALT, 12, 16, false)
	band(heart, 0.3, 4.0, 1.4, 4.5, 24, COPPER, SHEET)
	band(heart, 1.4, 4.5, 1.46, 4.6, 24, GOLD)
	for i in 4:
		uplight(polar(heart, TAU * (i + 0.5) / 4.0, 2.4, 0.95), polar(heart, TAU * (i + 0.5) / 4.0, 0.3, 9.0))


func _bowl(at: Vector3, size: float, _strength: float) -> void:
	kit.column(at, 0.75 * size, 0.6 * size, 0.5, BASALT, 12, 16)
	kit.column(at + Vector3.UP * 0.5, 0.25 * size, 0.2 * size, 0.55, TRIM, 10, 11, false)
	band(at, 0.2 * size, 1.0, 1.15 * size, 1.5, 24, TRIM)
	band(at, 1.15 * size, 1.5, 1.18 * size, 1.6, 24, GOLD)
	ring(at, 0.0, 1.12 * size, 1.5, 20, Color(0.10, 0.07, 0.05))
	for i in 7:
		kit.prop(&"shrub", at + Vector3(cos(i * 0.9) * 0.6, 1.45, sin(i * 0.9) * 0.6) * Vector3(size, 1.0, size), i * 51.0, 0.42)


func _side(side: float) -> void:
	# Lawns in a frame of stone with palms in two rows; paths between them.
	for run: Array in [[22.0, 52.0], [56.0, 80.0], [114.0, 138.0], [142.0, 172.0]]:
		var x0 := minf(side * LAWN.x, side * LAWN.y)
		var x1 := maxf(side * LAWN.x, side * LAWN.y)
		var z0: float = run[0]
		var z1: float = run[1]
		kit.box(Vector3(x0, -0.3, z0), Vector3(x1, 0.36, z1), TRIM, 11, 63 - 8 - 4)
		for edge: Array in [[x0, z0, x1, z0 + 0.3], [x0, z1 - 0.3, x1, z1], [x0, z0 + 0.3, x0 + 0.3, z1 - 0.3], [x1 - 0.3, z0 + 0.3, x1, z1 - 0.3]]:
			kit.box(Vector3(edge[0], 0.2, edge[1]), Vector3(edge[2], 0.36, edge[3]), TRIM, 11, 4)
		kit.box(Vector3(x0 + 0.3, 0.0, z0 + 0.3), Vector3(x1 - 0.3, 0.32, z1 - 0.3), Color(0.62, 1.25, 0.55), 21, 4)
		kit.wall(Vector3(x0, -0.3, z0), Vector3(x1, 0.34, z1), &"dirt")
		civic.hedge(Vector3(side * (LAWN.x + 0.75), 0.3, z0 + 0.8), Vector3(side * (LAWN.x + 0.75), 0.3, z1 - 0.8), 0.6, 0.6)
		var count := int((z1 - z0) / 9.0)
		for i in count:
			var z := lerpf(z0, z1, (i + 0.5) / count)
			for k in 2:
				kit.prop(&"palm", Vector3(side * PALMS[k], 0.28, z + (1.6 if k else -1.6)), i * 67.0 + k * 140.0 + z, 1.12 + 0.08 * ((i + k) % 3))
			if i == 1:
				uplight(Vector3(side * (PALMS[0] + 1.3), 0.3, z), Vector3(side * PALMS[0], 7.0, z - 1.2))
			for m in 3:
				kit.prop(&"shrub", Vector3(side * (15.4 + m * 1.1), 0.28, z + 2.6 - m * 1.7), z * 13.0 + m * 90.0, 0.6 + 0.1 * m)
		civic.flowers(Vector3(side * 16.8, 0.32, z0 + 1.2), Vector3(side * 16.8, 0.32, z1 - 1.2))
		for i in 2:
			var z := lerpf(z0, z1, 0.27 + i * 0.46)
			_seat_by_the_water(side, z)
	for z: float in [20.0, 54.0, 82.0, 112.0, 140.0, 174.0]:
		standard(Vector3(side * 10.2, 0.07, z))
	for z: float in [37.0, 68.0, 97.0, 126.0, 157.0]:
		standard(Vector3(side * 23.4, 0.07, z), 4.2)
		kit.prop(&"bin", Vector3(side * 22.6, 0.07, z + 1.6))


func _seat_by_the_water(side: float, z: float) -> void:
	# Benches with their backs to the lawn.
	civic.bench(Vector3(side * 10.9, 0.07, z), side * 90.0, Vector2(7, 23), 0.45)


## Poles with the colours of the lines that call here, where the city comes in.
func _gate() -> void:
	const CLOTHS := [[Color(0.13, 0.36, 0.33), Color(0.93, 0.90, 0.80), Color(0.13, 0.36, 0.33)], [Color(0.16, 0.28, 0.38), Color(0.90, 0.88, 0.80), Color(0.72, 0.52, 0.28)],
		[Color(0.52, 0.15, 0.13), Color(0.52, 0.15, 0.13), Color(0.92, 0.88, 0.78)], [Color(0.90, 0.72, 0.30), Color(0.14, 0.22, 0.30), Color(0.90, 0.72, 0.30)]]
	for side: float in [-1.0, 1.0]:
		for i in 4:
			civic.flag(Vector3(side * (9.0 + i * 5.2), 0.07, 9.0), 12.0, CLOTHS[i])
		# Two piers of basalt with a lantern of copper and glass, tall as a house.
		var foot := Vector3(side * 5.2, 0.07, 9.0)
		kit.block(foot - Vector3(1.0, 0.3, 1.0), foot + Vector3(1.0, 5.2, 1.0), BASALT, 16, &"stone")
		kit.box(foot + Vector3(-1.2, 0.0, -1.2), foot + Vector3(1.2, 0.7, 1.2), TRIM)
		kit.box(foot + Vector3(-1.2, 5.2, -1.2), foot + Vector3(1.2, 5.55, 1.2), TRIM)
		for i in 8:
			var a := TAU * i / 8.0
			var b := TAU * (i + 1) / 8.0
			lantern(polar(foot, a, 0.72, 5.55), polar(foot, b, 0.72, 5.55), polar(foot, b, 0.72, 7.1), polar(foot, a, 0.72, 7.1), 2.4)
			_rod(polar(foot, a, 0.76, 5.55), polar(foot, a, 0.76, 7.1), 0.04, GOLD, 4)
		cupola(foot + Vector3.UP * 7.1, 0.95, 1.0, 16, 1.0)
		kit.words("TARROW", foot + Vector3(0, 3.55, -1.03), 0.3, GOLD, 1.0, 0.0, &"title")
		kit.words("MOUTH", foot + Vector3(0, 3.1, -1.03), 0.3, GOLD, 1.0, 0.0, &"title")
		_parts.lamps.append(kit.site.front * Transform3D(Basis.IDENTITY, foot + Vector3(0, 0.6, -0.6)))


func _rank() -> void:
	var x := HALF - 3.6
	for i in 8:
		kit.stripe(HALF - 3.4, 124.7 + i * 6.4, HALF - 1.0, 124.85 + i * 6.4, Color(0.95, 0.78, 0.30), 0.085)
	kit.stripe(HALF - 3.5, 124.7, HALF - 3.35, 169.6, Color(0.95, 0.78, 0.30), 0.085)
	# A roof of copper and glass for those who wait.
	for z: float in [140.0, 146.0, 152.0]:
		_rod(Vector3(x - 1.2, 0.07, z), Vector3(x - 1.2, 2.9, z), 0.07, IRONWORK, 8)
		_rod(Vector3(x - 1.2, 2.7, z), Vector3(x + 0.5, 3.1, z), 0.04, IRONWORK, 5)
		_wall(Vector3(x - 1.28, 0.07, z - 0.08), Vector3(x - 1.12, 2.9, z + 0.08))
	kit.box(Vector3(x - 2.1, 2.95, 139.2), Vector3(x + 0.6, 3.05, 152.8), COPPER, SHEET)
	kit.box(Vector3(x - 2.15, 2.9, 139.15), Vector3(x + 0.65, 2.98, 152.85), GOLD)
	kit.light(Vector3(x - 0.9, 2.86, 140.0), Vector3(x - 0.7, 2.9, 152.0), LIGHT, 0.3, 3.0)
	_parts.lamps.append(kit.site.front * Transform3D(Basis.IDENTITY, Vector3(x - 0.8, -3.3, 147.6)))
	kit.words("CABS", Vector3(x - 0.7, 3.35, 139.14), 0.46, GOLD, 1.4, 0.0, &"title")
	kit.words("CABS", Vector3(x - 0.7, 3.35, 152.86), 0.46, GOLD, 1.4, 180.0, &"title")
	kit.prop(&"bench", Vector3(x - 1.75, 0.07, 143.0), -90.0)
	kit.prop(&"bench", Vector3(x - 1.75, 0.07, 149.0), -90.0)


func _people() -> void:
	var x := HALF - 3.6
	for i in 4:
		kit.spot(Vector3(x - 0.7, 0.07, 140.8 + i * 1.1), 0.0, [&"Stand", &"Idle_FoldArms", &"Idle_TalkingPhone", &"Idle"][i], &"civilian", Vector2(7.5, 21), 0.8, DailyLife.LINER)
	kit.spot(Vector3(x - 1.75, 0.07, 149.4), -90.0, &"Sitting_Idle", &"dockworker", Vector2(6, 23), 0.6)
	kit.spot(Vector3(x - 0.6, 0.07, 155.0), 40.0, &"Idle_Talking", &"dockworker", Vector2(6, 23), 0.7)
	kit.spot(Vector3(x - 1.4, 0.07, 154.2), 220.0, &"Idle_FoldArms", &"dockworker", Vector2(6, 23), 0.7)
	for walk: Array in [[[Vector3(-9, 0.07, 6), Vector3(-8.8, 0.07, 60), Vector3(-16, 0.07, 97), Vector3(-9, 0.07, 130), Vector3(-8.6, 0.07, 184)], Vector2(7, 21), 0], [[Vector3(8.8, 0.07, 184), Vector3(9, 0.07, 130), Vector3(16, 0.07, 97), Vector3(8.8, 0.07, 60), Vector3(8, 0.07, 6)], Vector2(7, 21), 0],
			[[Vector3(-25, 0.07, 10), Vector3(-25.5, 0.07, 100), Vector3(-25, 0.07, 186)], Vector2(6, 20), DailyLife.LINER], [[Vector3(20, 0.07, 140), Vector3(22.5, 0.07, 176), Vector3(10, 0.07, 184)], Vector2(8, 20), DailyLife.LINER]]:
		var points: Array[Vector3] = []
		points.assign(walk[0])
		_walker(points, walk[1], 0.8, walk[2], &"civilian", false)
	for look: Array in [[Vector3(-14.6, 0.07, 92.0), -70.0], [Vector3(14.6, 0.07, 101.0), 105.0], [Vector3(-14.3, 0.07, 102.0), -110.0]]:
		kit.spot(look[0], look[1], [&"Stand", &"Idle_Talking", &"Idle_FoldArms"][absi(int(look[1])) % 3], &"civilian", Vector2(9, 22), 0.7)
