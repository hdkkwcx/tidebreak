class_name Tarrow
extends RefCounted
## Tarrowmouth, the deep-water port on the south-west corner of Skelmar: where its piers, basins, quays and moles lie, in the island's own
## metres (see SkelmarMap.at). All edges are multiples of WorldMap.CELL, so that the ground is level right up to them.
## The port came after the island. No house, road number or plot of Skelmar moved for it: see SkelmarLots.build().

const LEVEL := 4.0  # of all its ground, metres above the sea
const BED := -13.0  # of the basins
const ROCKS := 0.85  # how steeply the outer sides run down
const FACE := 2.4  # from the edge of the ground out to the face of a quay wall
const BANK := 45.0  # metres over which the land behind comes down to it

const WEST := Rect2(-1840, 820, 600, 520)  # customs, tank farm, the yard behind the container quay
const MIDDLE := Rect2(-1240, 1100, 340, 240)
const COVE := Rect2(-1240, 1020, 120, 80)  # a small bay that the sea had left behind them
const EAST := Rect2(-900, 1120, 212, 220)
const PIER_ONE := Rect2(-1840, 1340, 400, 560)  # containers
const PIER_TWO := Rect2(-1200, 1340, 140, 440)  # sheds and silos
const PIER_THREE := Rect2(-860, 1340, 160, 360)  # passengers
const MOLE_WEST := Rect2(-1840, 1900, 24, 164)
const MOLE_SOUTH := Rect2(-1840, 2040, 680, 24)
const PADS: Array[Rect2] = [WEST, MIDDLE, COVE, EAST, PIER_ONE, PIER_TWO, PIER_THREE, MOLE_WEST, MOLE_SOUTH]
const DREDGED: Array[Rect2] = [Rect2(-1440, 1340, 580, 700), Rect2(-1816, 1900, 376, 140)]
const SHELTER := Rect2(-1816, 1340, 956, 700)  # the swell hardly gets in here. Repeated in sea_waves.gdshaderinc

## Walls with deep water before them, from corner to corner.
const QUAYS := {
	&"containers": [Vector2(-1440, 1340), Vector2(-1440, 1900)],
	&"fuel": [Vector2(-1440, 1900), Vector2(-1816, 1900)],
	&"mole_inside": [Vector2(-1816, 1900), Vector2(-1816, 2040)],
	&"tankers": [Vector2(-1816, 2040), Vector2(-1160, 2040)],
	&"mole_end": [Vector2(-1160, 2040), Vector2(-1160, 2064)],
	&"first_head": [Vector2(-1200, 1340), Vector2(-1440, 1340)],
	&"grain": [Vector2(-1200, 1780), Vector2(-1200, 1340)],
	&"sheds_end": [Vector2(-1060, 1780), Vector2(-1200, 1780)],
	&"repairs": [Vector2(-1060, 1340), Vector2(-1060, 1780)],
	&"fish": [Vector2(-860, 1340), Vector2(-1060, 1340)],
	&"liners": [Vector2(-860, 1700), Vector2(-860, 1340)],
	&"prospect": [Vector2(-700, 1700), Vector2(-860, 1700)],
}
## Where boulders lie against the sea.
const SEAWALLS: Array[Array] = [[Vector2(-1600, 820), Vector2(-1840, 820)], [Vector2(-1840, 820), Vector2(-1840, 2064)], [Vector2(-1840, 2064), Vector2(-1160, 2064)],
	[Vector2(-700, 1440), Vector2(-700, 1700)]]

const SPOTS := {
	"TA": Vector2(-1800, 1180), "TB": Vector2(-1500, 1180), "TC": Vector2(-1172, 1180), "TD": Vector2(-1088, 1180), "TE": Vector2(-820, 1180), "TF": Vector2(-740, 1180),
	"TG": Vector2(-1800, 1860), "TH": Vector2(-1500, 1860), "TI": Vector2(-1172, 1740), "TJ": Vector2(-1088, 1740), "TK": Vector2(-820, 1400), "TL": Vector2(-740, 1400),
	"TM": Vector2(-1190, 2052),
}
## The roads inside the fence of the container pier and the one on the mole: nobody has any business there but the port itself.
const CLOSED: Array[Array] = [["TB", "TA"], ["TA", "TG"], ["TG", "TH"], ["TH", "TB"], ["TG", "TM"]]


## Metres outside the port's own ground, negative on it.
static func off(p: Vector2) -> float:
	var best := INF
	for pad in PADS:
		var d := (p - pad.get_center()).abs() - pad.size * 0.5
		best = minf(best, Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() + minf(maxf(d.x, d.y), 0.0))
	return best


## A quick no for most of the island.
static func is_near(p: Vector2) -> bool:
	return p.x < -560.0 and p.y > 740.0


static func holds(p: Vector2) -> bool:
	return is_near(p) and off(p) < 12.0


## The height of the ground, given what it was before the port.
static func ground(p: Vector2, land: float) -> float:
	if not is_near(p):
		return land
	var away := off(p)
	if away <= 0.0:
		return LEVEL
	for area in DREDGED:
		if area.has_point(p) or area.grow(0.01).has_point(p):
			return minf(land, BED)
	if land < LEVEL:
		return maxf(land, LEVEL - away * ROCKS)
	return lerpf(LEVEL, land, smoothstep(0.0, BANK, away))


## Lays its roads after all others of the island, and notes what SkelmarMap.swap_ends() needs to plan the rest as if they were not there.
static func lay_roads(streets: SkelmarStreets, map: SkelmarMap) -> void:
	for name: String in ["S6", "Z1", "Z2", "Z3", "Z4"]:
		map.measure_junction(map.names[name])
	for name: String in ["Z1", "Z2", "Z3"]:
		for r in map.graph.links[map.names[name]]:
			map.trims_before[r] = map.info[r].trims.duplicate()
	map.port_road = map.graph.roads.size()
	streets._spots(SPOTS)
	streets._way(&"haul", ["Z1", Vector2(-1400, 750), Vector2(-1480, 880), Vector2(-1500, 1030), "TB"])
	streets._way(&"avenue", ["Z2", Vector2(-1072, 1040), "TD"])
	streets._way(&"avenue", ["Z3", "TE"])
	streets._way(&"avenue", ["TB", "TC", "TD", "TE", "TF"])
	streets._way(&"dock_road", ["TB", "TA"])
	streets._way(&"dock_road", ["TA", "TG"])
	streets._way(&"dock_road", ["TG", "TH"])
	streets._way(&"dock_road", ["TH", "TB"])
	streets._way(&"haul", ["TC", "TI"])
	streets._way(&"haul", ["TI", "TJ"])
	streets._way(&"haul", ["TJ", "TD"])
	streets._way(&"avenue", ["TE", "TK"])
	streets._way(&"avenue", ["TK", "TL"])
	streets._way(&"avenue", ["TL", "TF"])
	streets._way(&"lane", ["TG", Vector2(-1826, 1912), Vector2(-1828, 1990), Vector2(-1812, 2038), Vector2(-1770, 2052), "TM"])
	for name: String in ["TB", "TD", "TE"]:
		map.graph.signalled[map.names[name]] = true


## The roads only the port uses, as numbers in the island's own map.
static func closed_roads(map: WorldMap) -> Array[int]:
	var out: Array[int] = []
	for pair in CLOSED:
		out.append(map.road_between(pair[0], pair[1]))
	return out


## Its plots, and footpaths along its streets. Called once every house of the island stands.
static func settle(map: SkelmarMap, lots: SkelmarLots) -> void:
	TarrowSites.plan(map, lots)
	for r in range(map.port_road, map.graph.roads.size()):
		var facts := map.info[r]
		var road := map.graph.roads[r]
		if facts.pavement <= 0.0:
			continue
		var from := facts.trims[0]
		var to := road.length - facts.trims[1]
		var count := maxi(roundi((to - from) / 8.0), 1)
		for side: float in [1.0, -1.0]:
			var line := PackedVector3Array()
			for i in count + 1:
				var edge := map.frontage(r, side, lerpf(from, to, float(i) / count))
				line.append(edge.origin - edge.basis.z * facts.pavement * 0.5)
			map.footpaths.append(line)


## What the ground is covered with: see SkelmarMap.cover().
static func cover(p: Vector2, h: float) -> Color:
	if off(p) <= 0.0:
		return Color(1.0, 0.0, 0.3, 0.0)
	return Color(0.0, 0.0, 0.35, 0.9 * smoothstep(14.0, 2.0, off(p)))


## A place on a quay, looking out over the water, `along` metres from its first corner and `back` metres from the edge.
static func quay(name: StringName, along: float, back := 0.0) -> Transform3D:
	var from: Vector2 = QUAYS[name][0]
	var to: Vector2 = QUAYS[name][1]
	var run := (to - from).normalized()
	var out := Vector2(-run.y, run.x)
	if off((from + to) * 0.5 + out * 2.0) < 0.0:
		out = -out
	var p := SkelmarMap.at(from + run * along - out * back)
	return Transform3D(Basis.looking_at(Vector3(out.x, 0, out.y), Vector3.UP), Vector3(p.x, LEVEL, p.y))


static func quay_length(name: StringName) -> float:
	return (QUAYS[name][0] as Vector2).distance_to(QUAYS[name][1])
