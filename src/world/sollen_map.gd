class_name SollenMap
extends WorldMap
## The third island, east of Skelmar: flat, long, and all of it an air base. Its plan is written in metres from MIDDLE, x to the east
## and z to the south, as Skelmar's is. What is paved for wheels that are no cars' lies in PAVED and is drawn by Airfield.

const MIDDLE := Vector2(6800, -100)
const HALF_SIZE := Vector2(480, 1230)
const CORNER := 210.0  # radius of the island's corners
const LEVEL := 4.6  # of all level ground, metres above the sea
const GATE := Vector2(-400, -20)  # where the way from Skelmar comes ashore
const RUNWAY := Rect2(167.5, -1000, 45, 2000)
const TAXIWAY := Rect2(50, -940, 20, 1880)
const LINKS: Array[float] = [-930.0, -310.0, 290.0, 920.0]  # north edge of the ways between the two, each 20 wide
const APRON := Rect2(-80, -380, 130, 660)
const PADS := Rect2(-80, 330, 130, 150)  # for helicopters
const KNOLL := Vector2(-320, 900)  # the only hill, and the radar on it
const KNOLL_HIGH := 17.0
const WOODS := Vector2(-280, -960)
const HARBOUR := Vector2(-480, 640)  # a notch in the west shore

var fence: Array[Array] = []  # see FieldFence.plan

static var PAVED: Array[Rect2] = _paved()


static func at(p: Vector2) -> Vector2:
	return p + MIDDLE


static func local(x: float, z: float) -> Vector2:
	return Vector2(x, z) - MIDDLE


static func _paved() -> Array[Rect2]:
	var out: Array[Rect2] = [RUNWAY, TAXIWAY, APRON, PADS]
	for z in LINKS:
		out.append(Rect2(TAXIWAY.end.x, z, RUNWAY.position.x - TAXIWAY.end.x, 20))
	out.append(Rect2(-183.5, -30, APRON.position.x + 183.5, 20))  # from the garrison's road to the apron
	return out


## `beside`: Skelmar, whose road out to sea ends at this island's gate.
static func plan(with_seed: int, beside: WorldMap) -> SollenMap:
	var map := SollenMap.new()
	map.seed = with_seed
	map.low = Vector2(6144, -1508)
	map.samples = 705
	map._set_noise(map._coast_noise, with_seed + 301, 0.0042, 3)
	map._set_noise(map._hill_noise, with_seed + 311, 0.006, 3)
	map._set_noise(map._detail_noise, with_seed + 323, 0.03, 3)
	SollenStreets.new(map).build()
	map.shape()
	map._bare_paving()
	SollenSites.plan(map)
	map.settle(SollenLots.new(map))
	SollenWay.join_east(map, beside)
	map.fence = FieldFence.plan(map)
	return map


## Metres inland, negative at sea.
func _outer(p: Vector2) -> float:
	var off := p.abs() - HALF_SIZE + Vector2.ONE * CORNER
	var out := Vector2(maxf(off.x, 0.0), maxf(off.y, 0.0)).length() + minf(maxf(off.x, off.y), 0.0) - CORNER
	var calm := smoothstep(60.0, 260.0, p.distance_to(GATE - Vector2(80, 0))) * smoothstep(60.0, 220.0, p.distance_to(HARBOUR))
	var shore := -out + _coast_noise.get_noise_2d(p.x, p.y) * 75.0 * calm
	# The harbour: a basin with straight sides.
	var basin := (p - HARBOUR).abs() - Vector2(62, 74)
	return minf(shore, maxf(basin.x, basin.y))


func coast_distance(p: Vector2) -> Vector2:
	return Vector2(_outer(p - MIDDLE), 999.0)


## Metres from a place to the shore, 0 on land. For whoever wants to know how close somebody has come.
static func off_shore(at_place: Vector3) -> float:
	var off := (local(at_place.x, at_place.z)).abs() - HALF_SIZE
	return Vector2(maxf(off.x, 0.0), maxf(off.y, 0.0)).length()


func natural_height(x: float, z: float) -> float:
	var p := local(x, z)
	var inland := _outer(p)
	if inland < 0.0:
		var sea := inland * 0.12 + minf(inland + 30.0, 0.0) * 0.1
		var basin := smoothstep(110.0, 66.0, absf(p.x - HARBOUR.x)) * smoothstep(110.0, 78.0, absf(p.y - HARBOUR.y))
		return maxf(-34.0, lerpf(sea, maxf(inland * 1.8, -7.5), basin)) - 0.15  # deep right up to the harbour's walls
	var hills := _hill_noise.get_noise_2d(x, z)
	var rocks := smoothstep(-0.1, 0.25, _coast_noise.get_noise_2d(x * 0.7 + 400.0, z * 0.7))
	var quay := smoothstep(120.0, 90.0, p.distance_to(HARBOUR + Vector2(30, 0)))
	var land := minf(lerpf(inland * 0.085, inland * 1.1, maxf(rocks, quay)), LEVEL)
	var free := smoothstep(26.0, 80.0, _off_paving(p))  # near the runway not a hand's breadth out of level
	land += (hills * 0.8 + _detail_noise.get_noise_2d(x, z) * 0.35) * free * smoothstep(20.0, 90.0, inland) * (1.0 - quay)
	land += KNOLL_HIGH * smoothstep(135.0, 26.0, p.distance_to(KNOLL))
	land += (7.0 + hills * 7.0) * smoothstep(170.0, 40.0, p.distance_to(WOODS)) * smoothstep(20.0, 90.0, inland)
	return maxf(land, minf(inland * 0.06, 1.2))


static func _off_paving(p: Vector2) -> float:
	var best := INF
	for area in PAVED:
		best = minf(best, Vector2(maxf(maxf(area.position.x - p.x, p.x - area.end.x), 0.0), maxf(maxf(area.position.y - p.y, p.y - area.end.y), 0.0)).length())
	return best


static func is_paved(p: Vector2, margin := 0.0) -> bool:
	return PAVED.any(func(area: Rect2) -> bool: return area.grow(margin).has_point(p))


## Paving counts as a road to grass, trees and steps, and its ground is tucked under it in the same way.
func _bare_paving() -> void:
	for area in PAVED:
		var from := (at(area.position) - low) / CELL
		var to := (at(area.end) - low) / CELL
		for gz in range(ceili(from.y), floori(to.y) + 1):
			for gx in range(ceili(from.x), floori(to.x) + 1):
				var i := gz * samples + gx
				_ground[i] = LEVEL
				_edge[i] = minf(_edge[i], -minf(minf(gx - from.x, to.x - gx), minf(gz - from.y, to.y - gz)) * CELL)


func district_at(position: Vector3) -> StringName:
	return &"sollen" if off_shore(position) < 40.0 else &"sound"


## What the ground is covered with, as City._ground_cover() asks: paving, black sand, lushness, ash.
func cover(x: float, z: float, h: float) -> Color:
	var p := local(x, z)
	var clear := road_clearance(x, z)
	var yard := smoothstep(26.0, 0.0, Vector2(maxf(absf(p.x + 245.0) - 145.0, 0.0), maxf(absf(p.y + 30.0) - 330.0, 0.0)).length())
	var paved := maxf(smoothstep(1.0, -1.0, clear), yard * 0.55 * smoothstep(0.1, -0.2, _hill_noise.get_noise_2d(x * 3.0, z * 3.0)))
	var sand := smoothstep(3.6, 2.0, h)
	if h < 0.2:
		return Color(0, 1, 0.4, 0)
	return Color(paved, sand, 0.42 + 0.12 * _hill_noise.get_noise_2d(x, z), 0.18 * smoothstep(8.0, 1.0, clear))
