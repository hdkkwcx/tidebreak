class_name CourtSites
extends RefCounted
## The public buildings of the capital. This only sends each plot to its builder: OldCitySites for the stone buildings on Court
## Hill, PublicServiceSites for the hospital and the two stations, GreenSites for parks, sports ground and cemetery.

const STATION := [&"hospital", &"fire_station", &"police"]
const GREEN := [&"park", &"sports_ground", &"cemetery"]


static func builder_of(kind: StringName) -> GDScript:
	return PublicServiceSites if kind in STATION else GreenSites if kind in GREEN else OldCitySites


## Before any house is placed: car parks, footpaths, trees, the outline from afar. The plot is level and reserved.
static func plan(map: SkelmarMap, site: WorldMap.Site, _lots: SkelmarLots) -> void:
	builder_of(site.kind).plan(map, site)


## The rooms Ines can walk into: place -> what Interiors.plan() describes. The builder draws them with SiteKit.room().
static func rooms(_map: WorldMap, site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	return builder_of(site.kind).rooms(site)


## Runs on a worker thread.
static func draw(kit: SiteKit) -> void:
	builder_of(kit.site.kind).draw(CivicKit.new(kit))


# --- For the builders ----------------------------------------------------------------------------------------------

## Keeps grass off a rectangle of the plot, given in x and z.
static func clear(site: WorldMap.Site, x0: float, z0: float, x1: float, z1: float) -> void:
	site.bare.append([Vector2(x0 + x1, z0 + z1) * 0.5, Vector2.RIGHT, Vector2(x1 - x0, z1 - z0) * 0.5])


## Keeps grass off a path.
static func clear_path(site: WorldMap.Site, points: PackedVector2Array, wide: float) -> void:
	for i in range(1, points.size()):
		var run := points[i] - points[i - 1]
		site.bare.append([(points[i] + points[i - 1]) * 0.5, run.normalized(), Vector2(run.length() * 0.5 + 0.3, wide * 0.5 + 0.35)])


## Lets passers-by stroll along a line of the plot.
static func walk(map: WorldMap, site: WorldMap.Site, points: PackedVector2Array) -> void:
	map.footpaths.append(in_world(map, site, points))


static func in_world(map: WorldMap, site: WorldMap.Site, points: PackedVector2Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in points:
		var at := site.front * Vector3(p.x, 0, p.y)
		at.y = map.height(at.x, at.z) + 0.15
		out.append(at)
	return out


static func tree(map: WorldMap, site: WorldMap.Site, prop: StringName, x: float, z: float, size: float) -> void:
	var at := site.front * Vector3(x, 0, z)
	at.y = map.height(at.x, at.z) - 0.05
	site.trees.append([prop, Transform3D(Basis(Vector3.UP, x * 7.3 + z * 3.1).scaled(Vector3.ONE * size), at)])


static func park_car(map: WorldMap, site: WorldMap.Site, x: float, z: float, degrees: float, mix := &"") -> void:
	var at := site.front * Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), Vector3(x, 0.0, z))
	at.origin.y = map.height(at.origin.x, at.origin.z) + 0.2
	map.parking.append(at)
	if mix != &"":
		map.parking_mix[map.parking.size() - 1] = mix


## Someone who goes round places given in x and z at a pace, from a first hour to a last.
static func beat(kit: CivicKit, points: Array[Vector2], pace: float, rest: float, role: StringName, hours: Vector2, share: float, days := 0) -> void:
	kit.spot(Vector3(points[0].x, 0.04, points[0].y), 0.0, &"Stand", role, hours, share, days)
	var last: DailyLife.Spot = kit.parts.spots[-1]
	for p in points:
		last.way.append(kit.site.front * Vector3(p.x, kit.ground(p.x, p.y) + 0.18, p.y))
	last.at.origin = last.way[0]
	last.goes = &"lap"
	last.pace = pace
	last.rest = rest
