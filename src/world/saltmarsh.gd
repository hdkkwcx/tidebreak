class_name Saltmarsh
extends RefCounted
## The flat land south of the capital, where the tide comes in: its water level, its creeks, its causeways and its houses on stilts.
## The sea rises and falls here only. Port Maren's quays and everything else stay at y = 0.

const LOW_ROAD := 0.62  # surface of a causeway; the tide reaches Tide.RANGE
const HIGH_ROAD := 2.3  # the shore road and the islands the causeways join
const CAUSEWAYS: Array[Array] = [["X6", "X1"], ["X6", "X2"], ["X5", "X2"], ["X5", "X3"]]
const ENDS := {"X1": Vector2(-250, 1080), "X2": Vector2(130, 1120), "X3": Vector2(520, 1090), "X5": Vector2(330, 910), "X6": Vector2(-60, 890)}
const DECK := 2.7  # of the houses, over the road beside them


## How much of the tide reaches a place in the world. shaders/sea_waves.gdshaderinc repeats this: change both together.
static func reach(x: float, z: float) -> float:
	if x < 3000.0:
		return 0.0
	var p := SkelmarMap.local(x, z)
	return smoothstep(-480.0, -300.0, p.x) * smoothstep(1300.0, 1060.0, p.x) * smoothstep(760.0, 860.0, p.y) * smoothstep(2100.0, 1500.0, p.y)


## Height of the marsh over the sea's mean level: mud banks and meadows with creeks between them.
static func ground(hills: float, detail: float, creek: float, inland: float) -> float:
	var land := 0.8 + hills * 1.0 + detail * 0.45 - 2.5 * smoothstep(0.085, 0.0, absf(creek))
	return lerpf(-0.7, land, smoothstep(0.0, 130.0, inland))


## The lowest a road may lie at p, in Skelmar's metres, or -1 outside the marsh.
static func road_level(p: Vector2) -> float:
	if p.y < 860.0 or p.x < -330.0 or p.x > 700.0:
		return -1.0
	for way in CAUSEWAYS:
		var a: Vector2 = ENDS[way[0]]
		var b: Vector2 = ENDS[way[1]]
		var t := (p - a).dot(b - a) / a.distance_squared_to(b)
		if t > 0.0 and t < 1.0 and p.distance_to(a.lerp(b, t)) < 42.0:
			var from_end := minf(t, 1.0 - t) * a.distance_to(b)
			return lerpf(HIGH_ROAD, LOW_ROAD, smoothstep(26.0, 70.0, from_end))
	return HIGH_ROAD


static func draw(parts: CityParts, map: SkelmarMap, chunk: City.Chunk) -> void:
	var middle := chunk.origin + Vector3(City.CHUNK, 0, City.CHUNK) * 0.5
	if reach(middle.x, middle.z) <= 0.0:
		return
	_reeds(parts, map, chunk)
	var dark := SiteKit.paint(Color(0.24, 0.20, 0.16))
	var white := SiteKit.paint(Color(0.88, 0.87, 0.82))
	for way in CAUSEWAYS:  # stakes that show the road when it lies under water
		var r := map.road_between(way[0], way[1])
		var road := map.graph.roads[r]
		var at := 30.0
		while at < road.length - 25.0:
			for side: float in [1.0, -1.0]:
				var edge := map.frontage(r, side, at)
				var foot := edge.origin + edge.basis.z * 0.3
				if map.chunk_of(foot) == chunk.key:
					foot -= parts.origin
					parts.solid.rod(foot - Vector3.UP * 1.5, foot + Vector3.UP * 1.7, 0.06, dark, 5)
					parts.solid.rod(foot + Vector3.UP * 1.7, foot + Vector3.UP * 2.0, 0.075, white, 5)
			at += 22.0


static func _reeds(parts: CityParts, map: SkelmarMap, chunk: City.Chunk) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = hash([map.seed, chunk.key, "reeds"])
	for i in 1500:
		var x := chunk.origin.x + random.randf() * City.CHUNK
		var z := chunk.origin.z + random.randf() * City.CHUNK
		var h := map.height(x, z)
		if h < 0.25 or h > 1.9 or reach(x, z) < 0.5 or map._detail_noise.get_noise_2d(x * 0.9, z * 0.9) < -0.02 or map.road_clearance(x, z) < 1.0 or map.is_built(x, z, 0.3):
			continue
		for k in 2:
			var gx := x + random.randfn(0.0, 0.8)
			var gz := z + random.randfn(0.0, 0.8)
			if map.road_clearance(gx, gz) > 0.8:
				parts.place(&"reed", Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.7, 1.25)), Vector3(gx, map.height(gx, gz) - 0.05, gz)))


# --- Houses on stilts ----------------------------------------------------------------------------------------------

## A row of houses on one long deck beside a causeway, high enough for any tide.
static func stilts(kit: SiteKit) -> void:
	var r := kit.random
	var w := kit.site.width * 0.5
	var y := DECK
	var boards := Color(0.50, 0.43, 0.34)
	_deck(kit, -w + 2.0, 9.0, w - 2.0, 12.0, y, boards)
	# From the road up to the deck: a ramp one can push a barrow on.
	var ramp := Vector3(-w * 0.35, 0, 0)
	for i in 8:
		var z := 0.4 + i * 1.08
		var step := y * (i + 1.0) / 8.0
		kit.block(Vector3(ramp.x - 1.1, step - 0.16, z), Vector3(ramp.x + 1.1, step, z + 1.12), boards, 11, &"wood")
	for side: float in [-1.1, 1.1]:
		kit.rod(Vector3(ramp.x + side, 0.9, 0.4), Vector3(ramp.x + side, y + 0.95, 9.0), 0.035, SiteKit.WOOD, 4)
		for i in 4:
			kit.rod(Vector3(ramp.x + side, -3.0, 0.6 + i * 2.6), Vector3(ramp.x + side, y * (0.6 + i * 2.6) / 9.0 + 0.95, 0.6 + i * 2.6), 0.07, SiteKit.WOOD, 5)
	kit.prop(&"postbox", Vector3(ramp.x + 2.2, y, 9.5), 180.0, 0.9)
	var walls: Array[Color] = [Color(0.62, 0.30, 0.24), Color(0.30, 0.42, 0.44), Color(0.78, 0.72, 0.58), Color(0.44, 0.50, 0.40), Color(0.34, 0.33, 0.32), Color(0.72, 0.54, 0.32)]
	var count := int((kit.site.width - 8.0) / 13.5)
	for i in count:
		var x := -w + 4.0 + (i + 0.5) * (kit.site.width - 8.0) / count
		_house(kit, Vector3(x, y, 12.0), r.randf_range(6.4, 8.4), r.randf_range(7.0, 9.5), walls[(i + r.randi_range(0, 1)) % walls.size()])
		match r.randi() % 6:
			0: kit.prop(&"lobster", Vector3(x + 2.6, y, 9.6), r.randf() * 360.0)
			1: kit.prop(&"nets", Vector3(x - 2.8, y, 9.7), 0.0)
			2: kit.table(Vector3(x + 2.0, y, 10.4), 0.0, Vector2(8.0, 21.0), 0.4)
			3: kit.prop(&"pots", Vector3(x + 1.7, y, 11.5))
			4: kit.prop(&"drum", Vector3(x - 2.4, y, 9.6))
		if r.randf() < 0.7:
			kit.spot(Vector3(x - 1.2, y, 9.7), 0.0, [&"Idle_Rail", &"Idle_FoldArms", &"Fixing_Kneeling", &"Idle_Talking"][r.randi() % 4], &"dockworker" if r.randf() < 0.5 else &"civilian", Vector2(6.0, 21.5), 0.45)
	# A jetty for the boats that lie dry at low water.
	var jetty := w * 0.55
	_deck(kit, jetty, 1.2, jetty + 1.6, 9.0, y, boards, false)
	kit.prop(&"rowboat", Vector3(jetty + 4.0, -0.15, 5.6), 70.0)
	kit.prop(&"rowboat", Vector3(jetty - 4.2, -0.2, 6.4), 100.0)
	for x: float in [-w * 0.7, w * 0.15, w * 0.8]:
		kit.lamp(Vector3(x, y, 9.3), 180.0)


## Boards on piles, with a rail towards the road.
static func _deck(kit: SiteKit, x0: float, z0: float, x1: float, z1: float, y: float, colour: Color, rail := true) -> void:
	kit.block(Vector3(x0, y - 0.22, z0), Vector3(x1, y, z1), colour, 11, &"wood")
	var across := maxi(roundi((x1 - x0) / 0.5), 1)
	for i in range(1, across):  # the gaps between the boards
		if across < 200:
			kit.stripe(x0 + i * (x1 - x0) / across - 0.012, z0, x0 + i * (x1 - x0) / across + 0.012, z1, Color(0.16, 0.13, 0.10), y + 0.006)
	var x := x0 + 0.3
	while x < x1:
		for z: float in [z0 + 0.2, z1 - 0.2]:
			kit.rod(Vector3(x, -4.0, z), Vector3(x, y - 0.1, z), 0.13, Color(0.28, 0.23, 0.18), 6)
			if rail and z < z0 + 0.5 and absf(x + kit.site.width * 0.175) > 1.9:
				kit.rod(Vector3(x, y, z), Vector3(x, y + 1.0, z), 0.05, SiteKit.WOOD, 4)
		x += 2.7
	if rail:
		var gap := -kit.site.width * 0.175
		for run: Vector2 in [Vector2(x0, gap - 1.1), Vector2(gap + 1.1, x1)]:
			for high: float in [0.5, 1.0]:
				kit.rod(Vector3(run.x, y + high, z0 + 0.2), Vector3(run.y, y + high, z0 + 0.2), 0.035, SiteKit.WOOD, 4)
			kit.wall(Vector3(run.x, y, z0 + 0.14), Vector3(run.y, y + 1.0, z0 + 0.26), &"wood")


## Tarred or painted boards under a steep roof, the gable to the deck.
static func _house(kit: SiteKit, at: Vector3, wide: float, deep: float, colour: Color) -> void:
	var r := kit.random
	var half := wide * 0.5
	var tall := r.randf_range(2.9, 3.3)
	for x: float in [-half + 0.4, 0.0, half - 0.4]:
		for z: float in [0.5, deep * 0.5, deep - 0.4]:
			kit.rod(at + Vector3(x, -DECK - 4.0, z), at + Vector3(x, -0.2, z), 0.17, Color(0.28, 0.23, 0.18), 6)
	kit.box(at + Vector3(-half - 0.15, -0.28, 0.0), at + Vector3(half + 0.15, 0.0, deep + 0.2), Color(0.34, 0.29, 0.23))
	kit.block(at + Vector3(-half, 0, 0), at + Vector3(half, tall, deep), colour, 8, &"wood")
	var top := tall + half * r.randf_range(0.85, 1.15)
	_roof(kit, at, half, deep, tall, top, colour)
	var door := -half * 0.45
	kit.box(at + Vector3(door - 0.62, 0, -0.07), at + Vector3(door + 0.62, 2.3, -0.02), SiteKit.PALE)
	kit.box(at + Vector3(door - 0.5, 0, -0.1), at + Vector3(door + 0.5, 2.15, -0.05), [Color(0.20, 0.36, 0.40), Color(0.60, 0.22, 0.17), Color(0.25, 0.25, 0.22)][r.randi() % 3])
	for pane: Array in [[Vector3(half * 0.42, 1.5, -0.05), 1.5, Vector3.FORWARD], [Vector3(0, tall + 0.9, -0.05), 0.9, Vector3.FORWARD], [Vector3(-half - 0.05, 1.5, deep * 0.5), 1.4, Vector3.LEFT], [Vector3(half + 0.05, 1.5, deep * 0.35), 1.4, Vector3.RIGHT],
			[Vector3(0, 1.5, deep + 0.05), 2.0, Vector3.BACK]]:
		var out: Vector3 = pane[2]
		var side := Vector3.UP.cross(out) * (float(pane[1]) * 0.5 + 0.1)
		var mid: Vector3 = at + pane[0]
		kit.box((mid - side.abs() - Vector3(0, 0.68, 0)) - out.abs() * 0.02 - out * 0.02, (mid + side.abs() + Vector3(0, 0.68, 0)) + out.abs() * 0.02 - out * 0.02, SiteKit.PALE)
		kit.pane(mid + out * 0.02, pane[1], 1.15, out, 0.0)
	kit.column(at + Vector3(half * 0.4, tall, deep * 0.7), 0.16, 0.16, top - tall + 0.5, SiteKit.DARK, 7, 11, false)


static func _roof(kit: SiteKit, at: Vector3, half: float, deep: float, tall: float, top: float, wall: Color) -> void:
	var solid := kit.parts.solid
	var tile := SiteKit.paint(Color(0.55, 0.56, 0.56), 7) if kit.random.randf() < 0.5 else SiteKit.paint(Color(0.55, 0.34, 0.26), 9)
	var board := SiteKit.paint(wall, 8)
	var lit := Vector2(3, 1)
	var dim := Vector2(3, 0.55)
	var out := 0.45
	var slope := (top - tall) / half
	for side: float in [-1.0, 1.0]:
		var eave := at + Vector3(side * (half + out), tall - out * slope, -out)
		var ridge := at + Vector3(0, top, -out)
		var back := Vector3(0, 0, deep + out * 2.0)
		var c := [eave, eave + back, ridge + back, ridge] if side < 0.0 else [ridge, ridge + back, eave + back, eave]
		solid.quad(kit.xf * c[0], kit.xf * c[1], kit.xf * c[2], kit.xf * c[3], tile, lit, lit, lit, lit)
		var under := Vector3.DOWN * 0.14
		solid.quad(kit.xf * (c[3] + under), kit.xf * (c[2] + under), kit.xf * (c[1] + under), kit.xf * (c[0] + under), tile, dim, dim, dim, dim)
		for z: float in [0.0, 1.0]:
			solid.rod(kit.xf * (eave + back * z + under * 0.5), kit.xf * (ridge + back * z + under * 0.5), 0.08, SiteKit.paint(SiteKit.PALE), 4)
		var run := ridge - eave
		kit.parts.boxes.append([kit.xf * Transform3D(Basis(Vector3.BACK, atan2(run.y, run.x)), (eave + ridge) * 0.5 + back * 0.5), Vector3(run.length(), 0.14, back.z), &"wood"])
	for z: float in [0.0, deep]:  # the gables; a quad with two corners in one point
		var a := at + Vector3(-half, tall, z)
		var b := at + Vector3(half, tall, z)
		var peak := at + Vector3(0, top, z)
		if z > 0.0:
			solid.quad(kit.xf * a, kit.xf * b, kit.xf * peak, kit.xf * a.lerp(peak, 0.5), board, lit, lit, lit, lit)
		else:
			solid.quad(kit.xf * b, kit.xf * a, kit.xf * peak, kit.xf * b.lerp(peak, 0.5), board, lit, lit, lit, lit)
