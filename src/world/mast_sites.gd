class_name MastSites
extends RefCounted
## The twelve masts of Skelmar Long Wave: where they stand, how one climbs them and what they look like. They are planned last,
## so that nothing else on the island had to move for them. A mast is climbed by ladders that change sides at every deck, along a
## spine in its middle; the switch box hangs on the spine at the top deck, on the side where no ladder comes up.
## Heights count from the front edge of the plot, or from the foot given in `base`.

enum { GUYED, LATTICE, IRON, TIMBER, POLE, SIGNAL, ROOF, MERIDIAN, STILTS }

const KIND := &"mast"
const REACH := 0.42  # Ladder draws its rungs this far before her
const HATCH := 0.42  # half the width of the hole in a deck
const RAIL := 1.1
const PAD := 5.0  # half the plot
const STEEP := 0.68  # of the steps on the way up
const ROOF_HIGH := 6.6  # of the brick house in the Tallow Yard
const HOUSE := Rect2(-3.3, 2.6, 6.6, 6.0)  # its walls: x and z
const LIFT_LOW := 4.8  # roofs of Meridian's lift house, over the terrace
const LIFT_HIGH := 8.6
const GALVANISED := Color(0.50, 0.52, 0.52)
const RUST := Color(0.36, 0.20, 0.13)
const RED := Color(0.62, 0.17, 0.11)
const WHITE := Color(0.80, 0.78, 0.72)
const GREEN := Color(0.13, 0.27, 0.23)
const TARRED := Color(0.27, 0.20, 0.14)
const CABLE := Color(0.05, 0.05, 0.055)
const BRICK := Color(0.86, 0.72, 0.64)

## at: the middle of the plot in Skelmar's metres. way: from the road to the last corner before the gate. decks: heights one can
## stand on, the last with the box. flat: the ground is levelled, only where nothing else stands within 20 m.
const TABLE: Array[Dictionary] = [
	{"name": "Bridgehead", "design": GUYED, "at": Vector2(-1398, -264), "way": [Vector2(-1366, -244), Vector2(-1384, -256)], "decks": [10.5, 21.0, 30.0], "tip": 38.0},
	{"name": "Storm Point", "design": SIGNAL, "at": Vector2(-1140, 868), "way": [Vector2(-1120, 850), Vector2(-1130, 860)], "decks": [7.0, 14.0], "tip": 21.0},
	{"name": "Tallow Yard", "design": ROOF, "at": Vector2(-572, 356), "way": [Vector2(-606, 334.5), Vector2(-584, 335), Vector2(-572, 343)], "decks": [15.0], "tip": 23.0},
	{"name": "Meridian House", "design": MERIDIAN, "at": Vector2.ZERO, "way": [], "decks": [9.4], "tip": 18.0},
	{"name": "Beacon Field", "design": IRON, "at": Vector2(240, -392), "way": [Vector2(162, -424), Vector2(194, -392), Vector2(226, -392)], "decks": [10.0, 19.0], "tip": 27.0, "flat": true},
	{"name": "Laundry Court", "design": POLE, "at": Vector2(-146, 392), "way": [Vector2(-146, 344), Vector2(-146, 380)], "decks": [11.0, 22.0], "tip": 29.0},
	{"name": "Hollin Green", "design": TIMBER, "at": Vector2(938, 180), "way": [Vector2(944, 194), Vector2(941, 188)], "decks": [8.0, 16.0], "tip": 24.0},
	{"name": "Far Acre", "design": GUYED, "at": Vector2(1255, -580), "way": [Vector2(1285, -621), Vector2(1262, -598)], "decks": [12.0, 24.0, 36.0], "tip": 45.0, "flat": true},
	{"name": "Windsock", "design": LATTICE, "at": Vector2(1480, -210), "way": [Vector2(1506, -214), Vector2(1492, -210)], "decks": [7.0, 14.0], "tip": 18.0},
	{"name": "Eel Stage", "design": STILTS, "at": Vector2(168, 1172), "way": [Vector2(168, 1122), Vector2(168, 1160)], "decks": [8.0, 16.0], "tip": 23.0},
	{"name": "Spillway", "design": LATTICE, "at": Vector2(888, -858), "way": [Vector2(862, -890), Vector2(880, -868)], "decks": [10.0, 20.0], "tip": 28.0, "flat": true},
	{"name": "North Shoulder", "design": LATTICE, "at": Vector2(-64, -1318), "way": [Vector2(-39, -1297), Vector2(-50, -1308), Vector2(-56, -1316)], "decks": [11.0], "tip": 16.0, "flat": true},
]


## What the rest of the game needs to know of one mast, in the world.
class Mast:
	var index: int
	var front: Transform3D
	var ladders: Array[Ladder] = []  # from the ground up, not yet in Ladder.all
	var box: Transform3D  # on the floor of the top deck under the box; she stands on its -Z side
	var tip: Vector3
	var way: Array[Vector3] = []  # from the road to the plot


static func plan(map: SkelmarMap, lots: SkelmarLots) -> void:
	for i in TABLE.size():
		var row := TABLE[i]
		var site := WorldMap.Site.new()
		site.id = StringName("mast_%d" % (i + 1))
		site.kind = KIND
		site.width = PAD * 2.0
		site.depth = PAD * 2.0
		if row.design == MERIDIAN:
			for other in map.sites:
				if other.kind == &"meridian":
					site.front = other.front.translated_local(Vector3(0, Tower.DECK, 24.0))
			map.sites.append(site)
			MastBuilder.new(null, map, site).draw()
			continue
		var centre := SkelmarMap.at(row.at)
		var gate := SkelmarMap.at(row.way[-1])
		var into := Vector3(centre.x - gate.x, 0, centre.y - gate.y).normalized()
		var turn := Basis(Vector3.UP.cross(into), Vector3.UP, into)
		site.front = Transform3D(turn, Vector3(centre.x, 0, centre.y) - into * PAD)
		site.front.origin.y = _floor(map, site, row)
		if row.get("flat", false):
			map.level_area(site.front, site.width, site.depth)
		lots._reserve(centre, Vector2(turn.x.x, turn.x.z), Vector2.ONE * PAD)
		site.bare.append([Vector2(0, PAD), Vector2(1, 0), Vector2.ONE * (PAD + 0.3)])
		var way := points(map, site)
		var last := Vector3.INF
		for at in way:
			if last.is_finite():
				var run := Vector2(at.x - last.x, at.z - last.z)
				lots._reserve(Vector2(at.x + last.x, at.z + last.z) * 0.5, run.normalized(), Vector2(run.length() * 0.5, 0.9))
				var a := site.front.affine_inverse() * last
				var b := site.front.affine_inverse() * at
				var mid := (a + b) * 0.5
				var along := Vector2(b.x - a.x, b.z - a.z)
				site.bare.append([Vector2(mid.x, mid.z), along.normalized(), Vector2(along.length() * 0.5 + 0.1, 0.75)])
			last = at
		for anchor in anchors(row):
			var at := site.front * anchor
			lots._reserve(Vector2(at.x, at.z), Vector2.RIGHT, Vector2.ONE * 1.4)
			var from := site.front * Vector3(0, 0, PAD)
			var run := Vector2(at.x - from.x, at.z - from.z)
			lots._reserve(Vector2(at.x + from.x, at.z + from.z) * 0.5, run.normalized(), Vector2(run.length() * 0.5, 1.2))  # no tree in the wires
		map.sites.append(site)
		MastBuilder.new(null, map, site).draw()
	map.masts = all_of(map)


## Level of the plot: the highest ground at its corners, or the piles' own height over the mud.
static func _floor(map: SkelmarMap, site: WorldMap.Site, row: Dictionary) -> float:
	if row.design == STILTS:
		return 2.72
	var high := 0.0
	var sum := 0.0
	for x: float in [-1, 0, 1]:
		for z: float in [0, 1, 2]:
			var at := site.front * Vector3(x * PAD, 0, z * PAD)
			var h := map.height(at.x, at.z)
			high = maxf(high, h)
			sum += h / 9.0
	return (sum if row.get("flat", false) else high) + 0.04


## The corners of the way from the road to the plot, on the ground. It starts where the pavement ends.
static func points(map: SkelmarMap, site: WorldMap.Site) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var row := row_of(site)
	var line: Array[Vector2] = []
	for p: Vector2 in row.way:
		line.append(SkelmarMap.at(p))
	if line.is_empty():
		return out
	line.append(Vector2(site.front.origin.x, site.front.origin.z))
	var on := false
	for i in range(1, line.size()):
		var steps := ceili(line[i].distance_to(line[i - 1]))
		for k in range(0 if i == 1 else 1, steps + 1):
			var p := line[i - 1].lerp(line[i], float(k) / steps)
			on = on or map.road_clearance(p.x, p.y) > 0.3
			if on:
				out.append(Vector3(p.x, map.height(p.x, p.y), p.y))
	for turn in 2:  # where the hill is too steep to walk, steps are built up from below
		for i in range(1, out.size()):
			var k := i if turn == 0 else out.size() - 1 - i
			var beside := out[k - 1] if turn == 0 else out[k + 1]
			out[k].y = maxf(out[k].y, beside.y - STEEP * Vector2(out[k].x - beside.x, out[k].z - beside.z).length())
	return out


static func row_of(site: WorldMap.Site) -> Dictionary:
	return TABLE[index_of(site)]


static func index_of(site: WorldMap.Site) -> int:
	return int(String(site.id).trim_prefix("mast_")) - 1


## Half the thickness of the spine the ladders run along.
static func spine(row: Dictionary) -> float:
	match row.design:
		GUYED: return 0.45
		POLE, SIGNAL: return 0.36
		ROOF: return 0.32
		MERIDIAN: return 0.42
		TIMBER, STILTS: return 0.16
	return 0.12


## The foot of the mast in the plot.
static func base(row: Dictionary) -> Vector3:
	match row.design:
		MERIDIAN: return Vector3(0, 8.6, 5.0)
		ROOF: return Vector3(0, 0, 6.3)
	return Vector3(0, 0.04, PAD)


## Where the guys are held, in the plot. None ends in front, where the gate is.
static func anchors(row: Dictionary) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if row.design == GUYED:
		for degrees: float in [90.0, 210.0, 330.0]:
			out.append(Vector3(cos(deg_to_rad(degrees)), 0, sin(deg_to_rad(degrees))) * row.tip * 0.52 + Vector3(0, 0, PAD))
	return out


## Heights of the ladders along the spine: from where the first one starts to the top deck.
static func levels(row: Dictionary) -> Array[float]:
	var out: Array[float] = [ROOF_HIGH if row.design == ROOF else 0.0]
	for deck: float in row.decks:
		out.append(deck)
	return out


## -1 where a ladder runs on the front of the spine, 1 at its back.
static func side_of(flight: int) -> float:
	return -1.0 if flight % 2 == 0 else 1.0


## The ladders of a mast from the ground up, made anew at each call.
static func ladders(site: WorldMap.Site) -> Array[Ladder]:
	var row := row_of(site)
	var out: Array[Ladder] = []
	var add := func(at: Vector3, degrees: float, high: float, landing: Vector3) -> void:
		var ladder := Ladder.new()
		ladder.foot = site.front * Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), at)
		ladder.high = high
		ladder.top = site.front * landing
		out.append(ladder)
	if row.design == ROOF:
		add.call(Vector3(2.2, 0.04, HOUSE.position.y - 0.12 - REACH), 180.0, ROOF_HIGH - 0.04, Vector3(2.2, ROOF_HIGH + 0.02, HOUSE.position.y + 1.0))
	elif row.design == MERIDIAN:
		add.call(Vector3(-7.5 - REACH, 0.05, 5.5), -90.0, LIFT_LOW - 0.05, Vector3(-6.2, LIFT_LOW + 0.02, 5.5))
		add.call(Vector3(-4.6 - REACH, LIFT_LOW, 3.4), -90.0, LIFT_HIGH - LIFT_LOW, Vector3(-3.5, LIFT_HIGH + 0.02, 3.4))
	var foot := base(row)
	var s := spine(row)
	var heights := levels(row)
	for i in range(1, heights.size()):
		var side := side_of(i - 1)
		add.call(foot + Vector3(0, heights[i - 1], side * (s + 0.12 + REACH)), 180.0 if side < 0.0 else 0.0, heights[i] - heights[i - 1],
			foot + Vector3(1.12, heights[i] + 0.02, side * (s + 0.5)))
	return out


static func describe(map: SkelmarMap, site: WorldMap.Site) -> Mast:
	var row := row_of(site)
	var out := Mast.new()
	out.index = index_of(site)
	out.front = site.front
	out.ladders = ladders(site)
	var side := -side_of(row.decks.size() - 1)
	var thick := 0.24 if row.design == MERIDIAN else spine(row)
	out.box = site.front * Transform3D(Basis(Vector3.UP, PI if side > 0.0 else 0.0), base(row) + Vector3(0, row.decks[-1], side * thick))
	out.tip = site.front * (base(row) + Vector3(0, row.tip, 0))
	out.way = points(map, site)
	return out


static func all_of(map: SkelmarMap) -> Array[Mast]:
	var out: Array[Mast] = []
	for site in map.sites:
		if site.kind == KIND:
			out.append(describe(map, site))
	return out


static func draw(kit: SiteKit) -> void:
	MastBuilder.new(kit, kit.map, kit.site).draw()


static func rooms(_map: WorldMap, _site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	return {}
