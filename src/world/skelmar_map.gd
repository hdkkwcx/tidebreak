class_name SkelmarMap
extends WorldMap
## The second island. Its plan is written in metres from MIDDLE, x to the east and z to the south; `at()` and `local()` turn
## that into places in the world and back.

const MIDDLE := Vector2(3980, -100)
const REACH := Vector2(1650, 1550)  # half the island's width and depth
const BRIDGEHEAD := Vector2(-1590, 60)
const HILL := Vector2(270, -400)  # Court Hill
const HILL_HIGH := 36.0
const SNOW := 205.0  # snow lies above this
## The Cut runs from the north-west shore to the south one.
const CANAL: Array[Vector2] = [Vector2(-1330, -1330), Vector2(-1090, -960), Vector2(-850, -700), Vector2(-715, -430), Vector2(-655, -140), Vector2(-650, 60),
	Vector2(-655, 250), Vector2(-650, 440), Vector2(-640, 640), Vector2(-610, 900), Vector2(-575, 1150), Vector2(-560, 1700)]
const CANAL_HALF := 12.0
const CANAL_BED := -4.6
## [middle, width, height] of the mountains.
const AIRSTRIP := Rect2(1325, -325, 90, 320)
const PEAKS: Array[Array] = [[Vector2(240, -1160), Vector2(230, 170), 205.0], [Vector2(-170, -1090), Vector2(170, 150), 120.0], [Vector2(640, -1190), Vector2(190, 150), 150.0],
	[Vector2(930, -960), Vector2(170, 160), 105.0], [Vector2(420, -980), Vector2(150, 90), 70.0]]
const RESERVOIR := Vector2(690, -960)
const RESERVOIR_LEVEL := 75.0
## Hollin Road High School and its road lie on a shelf: a hill here would put the campus metres above or below its own gate.
const SCHOOL := Rect2(755, -175, 245, 245)
const SCHOOL_LEVEL := 10.6
const DISTRICTS_HERE: Array[StringName] = [&"landfall", &"tarrow", &"cut", &"mercery", &"court", &"southside", &"hollin", &"acre", &"saltmarsh", &"glassback"]

var gardens: Dictionary[int, float] = {}  # number of a house -> depth of the garden behind it
var pylons: Array[Transform3D] = []
var tunnels: Array[int] = []  # roads
var trams: TramLines
var masts: Array[MastSites.Mast] = []
var port_road := 0  # the first of the roads of Tarrowmouth
var trims_before: Dictionary[int, Array] = {}  # road -> where it ended before the port's roads joined it


static func at(p: Vector2) -> Vector2:
	return p + MIDDLE


static func local(x: float, z: float) -> Vector2:
	return Vector2(x, z) - MIDDLE


static func plan(with_seed: int) -> SkelmarMap:
	var map := SkelmarMap.new()
	map.seed = with_seed
	map.low = Vector2(2048, -2048)
	map.samples = 1025
	map._set_noise(map._coast_noise, with_seed + 101, 0.0031, 3)
	map._set_noise(map._hill_noise, with_seed + 111, 0.0052, 4)
	map._set_noise(map._detail_noise, with_seed + 123, 0.03, 3)
	SkelmarStreets.new(map).build()
	map.shape()
	map.settle(SkelmarLots.new(map))
	Gardens.park(map)
	map.trams = TramLines.new(map)
	SollenWay.join_west(map)
	Crossing.join_east(map)
	return map


## First everything as it was before the port, then the port's roads down from it.
func shape() -> void:
	_measure_junctions()
	swap_ends()
	_grade_roads(0, port_road)
	swap_ends()
	_grade_roads(port_road)
	_shape_ground()


## Gives the roads beside the port the ends they had before its own roads joined them, or, the next time, the real ones back.
func swap_ends() -> void:
	for r in trims_before:
		var now := info[r].trims.duplicate()
		info[r].trims.assign(trims_before[r])
		trims_before[r] = now


## Metres from the middle of the canal.
static func canal_distance(p: Vector2) -> float:
	if p.x < -1500.0 or p.x > -400.0:
		return 999.0
	var best := INF
	for i in range(1, CANAL.size()):
		if p.y < minf(CANAL[i - 1].y, CANAL[i].y) - 400.0 or p.y > maxf(CANAL[i - 1].y, CANAL[i].y) + 400.0:
			continue
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, CANAL[i - 1], CANAL[i]).distance_to(p))
	return best


## The middle of the canal at a z.
static func canal_x(z: float) -> float:
	for i in range(1, CANAL.size()):
		if z <= CANAL[i].y:
			return lerpf(CANAL[i - 1].x, CANAL[i].x, clampf((z - CANAL[i - 1].y) / (CANAL[i].y - CANAL[i - 1].y), 0.0, 1.0))
	return CANAL[-1].x


func _outer(p: Vector2) -> float:
	var n := pow(pow(absf(p.x) / REACH.x, 2.4) + pow(absf(p.y) / REACH.y, 2.4), 1.0 / 2.4)
	var calm := smoothstep(120.0, 420.0, p.distance_to(BRIDGEHEAD))  # the bridge needs its shore where it is
	return (1.0 - n) * 1600.0 + _coast_noise.get_noise_2d(p.x, p.y) * 170.0 * calm - 28.0


## Metres inland from the sea (x) and from the canal (y).
func coast_distance(p: Vector2) -> Vector2:
	var here := p - MIDDLE
	var inland := _outer(here)
	return Vector2(maxf(inland, -Tarrow.off(here)) if Tarrow.is_near(here) else inland, canal_distance(here) - CANAL_HALF)


func natural_height(x: float, z: float) -> float:
	return Tarrow.ground(local(x, z), _own_height(x, z))


## The island without its port.
func _own_height(x: float, z: float) -> float:
	var p := local(x, z)
	var inland := _outer(p)
	var canal := canal_distance(p) - CANAL_HALF
	var bed := maxf(CANAL_BED, canal * 1.7)
	if inland < 0.0:
		var sea := maxf(-34.0, inland * 0.12 + minf(inland + 30.0, 0.0) * 0.1) - 0.15
		return minf(sea, bed) if canal < 0.0 else sea  # dredged, or a bar of sand would close both mouths to boats
	if canal < 0.0:
		return bed
	var hills := _hill_noise.get_noise_2d(x, z)
	var detail := _detail_noise.get_noise_2d(x, z)
	var cliff := smoothstep(-0.2, 0.3, _coast_noise.get_noise_2d(x * 0.6 + 900.0, z * 0.6)) * smoothstep(900.0, 600.0, p.y)
	var high := smoothstep(-600.0, -1050.0, p.y)  # 1 in the mountains
	var landing := 1.0 - smoothstep(130.0, 420.0, p.distance_to(BRIDGEHEAD))  # the bridge comes ashore on a bluff
	cliff = maxf(cliff, landing)
	var rise := lerpf(minf(inland * 0.07, 4.0), minf(inland * lerpf(1.1, 1.5, landing), 9.0 + hills * 6.0 * (1.0 - landing)), cliff)
	var land := rise + smoothstep(30.0, 420.0, inland) * 4.0
	# Landfall stands on a shelf over its shore, the farmland rolls, the marsh hardly rises out of the sea.
	land += 6.0 * smoothstep(-960.0, -1180.0, p.x) * smoothstep(lerpf(20.0, 45.0, landing), 120.0, inland)
	var acre := smoothstep(680.0, 960.0, p.x) * (1.0 - high)
	land += acre * (4.0 + hills * 9.0) * smoothstep(20.0, 220.0, inland)
	# Court Hill, flat on top.
	var away := p.distance_to(HILL)
	land += HILL_HIGH * (1.0 - smoothstep(70.0, 470.0, away))
	# The mountains, with ridges that run down from the tops.
	var mountain := 0.0
	for peak in PEAKS:
		var d: Vector2 = (p - peak[0]) / peak[1]
		mountain += float(peak[2]) * exp(-d.length_squared() * 0.62)
	var ridge := 1.0 - absf(hills) * 2.0
	mountain *= 0.82 + ridge * 0.3
	land += mountain * smoothstep(0.0, 170.0, inland) + high * (hills * 16.0 + detail * 3.0) * smoothstep(30.0, 200.0, inland)
	# The valley behind the dam.
	var lake := 1.0 - smoothstep(70.0, 210.0, ((p - RESERVOIR) * Vector2(0.75, 1.0)).length())
	land = Glassback.gorge(p, lerpf(land, RESERVOIR_LEVEL - 16.0, lake))
	var marsh := smoothstep(760.0, 900.0, p.y + hills * 60.0) * smoothstep(-520.0, -420.0, p.x) * smoothstep(1180.0, 980.0, p.x)
	if marsh > 0.0:
		land = lerpf(land, Saltmarsh.ground(hills, detail, _hill_noise.get_noise_2d(x * 1.5 + 700.0, z * 1.5), inland), marsh)
		var road := Saltmarsh.road_level(p)
		if road >= 0.0:
			land = minf(land, road)
	# Level quays along the canal, and level ground under the business district.
	var basin := smoothstep(140.0, 60.0, canal) * smoothstep(-720.0, -560.0, p.y) * (1.0 - marsh) * smoothstep(1000.0, 850.0, p.y)
	land = lerpf(land, QUAY_HEIGHT, basin)
	var flat := smoothstep(70.0, 0.0, _outside(p, Rect2(-560, -130, 590, 560)))
	land = lerpf(land, 5.0, flat * (1.0 - basin))
	land = lerpf(land, 11.0, smoothstep(150.0, 0.0, _outside(p, AIRSTRIP)))
	var shelf := smoothstep(80.0, 0.0, _outside(p, SCHOOL))
	land = lerpf(land, SCHOOL_LEVEL, shelf)
	flat = maxf(flat, shelf)
	land += detail * 0.4 * (1.0 - flat) * (1.0 - basin) * (1.0 - marsh)
	# High enough inland that no wave ever washes over a meadow.
	return maxf(land, lerpf(minf(inland * 0.05, 0.35) + 2.0 * smoothstep(25.0, 110.0, inland), -3.0, marsh))


func chart_bytes() -> PackedByteArray:
	var out := _ground.duplicate()
	var from := at(Glassback.LAKE.position)
	var to := at(Glassback.LAKE.end)
	for gz in range(ceili((from.y - low.y) / CELL), floori((to.y - low.y) / CELL) + 1):
		for gx in range(ceili((from.x - low.x) / CELL), floori((to.x - low.x) / CELL) + 1):
			var level := Glassback.water_at(gx * CELL + low.x, gz * CELL + low.y)
			if not is_nan(level) and out[gz * samples + gx] < level:
				out[gz * samples + gx] -= level
	return out.to_byte_array()


func lowest_road(x: float, z: float) -> float:
	var wet := Saltmarsh.road_level(local(x, z))
	if wet >= 0.0:
		return wet
	var high := Glassback.road_level(local(x, z))
	return high if high >= 0.0 else super(x, z)


static func _outside(p: Vector2, area: Rect2) -> float:
	return Vector2(maxf(maxf(area.position.x - p.x, p.x - area.end.x), 0.0), maxf(maxf(area.position.y - p.y, p.y - area.end.y), 0.0)).length()


func district_at(position: Vector3) -> StringName:
	return district_of(local(position.x, position.z))


static func district_of(p: Vector2) -> StringName:
	if Tarrow.holds(p):
		return &"tarrow"
	if p.y > 790.0 and p.x > -500.0 and p.x < 1080.0:
		return &"saltmarsh"
	if p.y < -830.0 or (p.y < -620.0 and (p.x < -150.0 or p.x > 640.0)):
		return &"glassback"
	if p.x < -910.0:
		return &"landfall"
	if p.x < -480.0:
		return &"cut"
	if p.x < 60.0 and p.y > -135.0 and p.y < 270.0:
		return &"mercery"
	if p.distance_to(HILL) < 500.0 and p.y < 40.0:
		return &"court"
	if p.x > 770.0:
		return &"hollin" if p.y > 95.0 and p.y < 690.0 and p.x < 1230.0 else &"acre"
	return &"court" if p.y < 40.0 else &"southside"


## What the ground is covered with, as City._ground_cover() asks: paving, black sand, lushness, ash.
func cover(x: float, z: float, h: float) -> Color:
	if SCHOOL.grow(20.0).has_point(local(x, z)):
		for site in sites:
			if site.kind == &"school":
				var campus := SchoolSite.cover(site, Vector3(x, 0.0, z))
				if campus.a >= 0.0:
					return campus
	var clear := road_clearance(x, z)
	var p := local(x, z)
	if h > 0.2 and Tarrow.holds(p):
		return Tarrow.cover(p, h)
	var paved := 0.0
	var ash := 0.0
	var lush := 0.6
	match district_of(p):
		&"landfall":
			paved = smoothstep(34.0, 14.0, clear)
			ash = 0.35
			lush = 0.4
		&"cut":
			paved = maxf(smoothstep(60.0, 30.0, clear), smoothstep(60.0, 40.0, canal_distance(p))) * smoothstep(720.0, 640.0, p.y)
			ash = 0.4
		&"mercery":
			paved = smoothstep(70.0, 50.0, clear)
			for site in sites:
				if site.kind in [&"plaza", &"car_park"]:  # no grass through the paving, nor in the stairs that lead below
					var at := site.front.affine_inverse() * Vector3(x, h, z)
					if absf(at.x) < site.width * 0.5 + 18.0 and at.z > -2.0 and at.z < site.depth + (62.0 if site.kind == &"plaza" else 2.0):
						paved = 1.0
			lush = 0.8
		&"court":
			paved = smoothstep(12.0, 3.0, clear)
			lush = 0.78
		&"southside":
			paved = smoothstep(9.0, 2.0, clear)
			lush = 0.72
		&"hollin":
			lush = 0.85
		&"acre":
			var field := Fields.cover(p)
			lush = field.x
			ash = field.y * smoothstep(5.0, 9.0, clear)
		&"saltmarsh":
			lush = 0.52
		&"glassback":
			lush = 0.5
			ash = 0.25
	if trams and trams.paves(x, z):
		paved = 1.0
	if h > 55.0:
		ash = maxf(ash, smoothstep(60.0, 120.0, h) * 0.8)
	var sand := smoothstep(4.0, 2.4, h) if district_of(p) not in [&"cut", &"saltmarsh"] else 0.0
	if Saltmarsh.reach(x, z) > 0.4:  # mud up to where the tide comes
		var mud := smoothstep(1.25, 0.35, h) * smoothstep(0.5, 2.0, clear)
		return Color(0.0, mud * 0.55, lush, mud * 0.8)
	if h < 0.2:
		sand = 1.0
		paved = 0.0
	return Color(clampf(paved, 0, 1), clampf(sand, 0, 1), lush, clampf(ash, 0, 1))
