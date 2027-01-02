class_name CanalQuay
extends RefCounted
## The banks of The Cut through the city: quay walls, a cobbled walk beside the water, moored barges, café tables, a market.

const FACE := 10.7  # metres from the middle of the canal to the wall
const INNER := 30.5  # to the inner edge of the walk
const FROM := -640.0
const UNTIL := 800.0
const PIECE := 8.0
const TOP := WorldMap.QUAY_HEIGHT + 0.05


## The bank at a z: a place on the edge, looking over the water. side -1 is the west bank.
static func edge(z: float, side: float, out := 0.0) -> Transform3D:
	var here := Vector2(SkelmarMap.canal_x(z), z)
	var along := (Vector2(SkelmarMap.canal_x(z + 6.0), z + 6.0) - Vector2(SkelmarMap.canal_x(z - 6.0), z - 6.0)).normalized()
	var away := Vector2(along.y, -along.x)
	away = away if away.x * side > 0.0 else -away
	var p := SkelmarMap.at(here + away * (FACE + out))
	return Transform3D(Basis.looking_at(Vector3(-away.x, 0, -away.y), Vector3.UP), Vector3(p.x, TOP, p.y))


## Whether a boat here lies below a quay wall with rungs in it, so that people can get from one to the other.
static func has_rungs(at: Vector3) -> bool:
	if at.x < PortMaren.FAR_SIDE:
		return false
	if TarrowQuays.is_climbable(at):
		return true
	var p := SkelmarMap.local(at.x, at.z)
	return p.y > FROM and p.y < UNTIL and absf(p.x - SkelmarMap.canal_x(p.y)) < FACE + 3.0


## Whether a bridge passes over the walk here.
static func under_bridge(z: float, margin := 13.0) -> bool:
	return SkelmarStreets.CROSSINGS.any(func(at: float) -> bool: return absf(at - z) < margin)


## Where people stroll: two lines along each bank, from bridge to bridge.
static func walks() -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for i in range(1, SkelmarStreets.CROSSINGS.size()):
		for side: float in [-1.0, 1.0]:
			for off: float in [3.4, 11.0]:
				var line := PackedVector3Array()
				var z := SkelmarStreets.CROSSINGS[i - 1] + 15.0
				while z < SkelmarStreets.CROSSINGS[i] - 14.0:
					line.append(edge(z, side, off).origin)
					z += 8.0
				out.append(line)
	return out


static func draw(parts: CityParts, map: SkelmarMap, chunk: City.Chunk) -> void:
	var low := SkelmarMap.local(chunk.origin.x, chunk.origin.z)
	if low.x > -480.0 or low.x + City.CHUNK < -1100.0 or low.y > UNTIL or low.y + City.CHUNK < FROM:
		return
	var here := func(at: Vector3) -> bool: return map.chunk_of(at) == chunk.key
	var stone := SiteKit.paint(Color(0.62, 0.60, 0.56), 16)
	var coping := SiteKit.paint(Color(0.74, 0.73, 0.69))
	var cobble := SiteKit.paint(Color(0.92, 0.88, 0.82), 14)
	var steps := int((UNTIL - FROM) / PIECE)
	for i in steps:
		var z0 := FROM + i * PIECE
		var z1 := z0 + PIECE
		for side: float in [-1.0, 1.0]:
			var a := edge(z0, side)
			var b := edge(z1, side)
			if not here.call((a.origin + b.origin) * 0.5):
				continue
			var a_in := edge(z0, side, INNER - FACE).origin - parts.origin
			var b_in := edge(z1, side, INNER - FACE).origin - parts.origin
			var p := a.origin - parts.origin
			var q := b.origin - parts.origin
			var down := Vector3.DOWN * (TOP - SkelmarMap.CANAL_BED)
			var u := func(y: float) -> Vector2: return Vector2(y, 1.0)
			var wall := [q + down, p + down, p, q] if side < 0.0 else [p + down, q + down, q, p]
			parts.solid.quad(wall[0], wall[1], wall[2], wall[3], stone, u.call(0.2), u.call(0.2), u.call(8.0), u.call(8.0))
			var deck := [a_in, b_in, q, p] if side < 0.0 else [p, q, b_in, a_in]
			parts.solid.quad(deck[0], deck[1], deck[2], deck[3], cobble, u.call(3.0), u.call(3.0), u.call(3.0), u.call(3.0))
			var turn := Basis.looking_at((q - p).normalized(), Vector3.UP)
			var length := p.distance_to(q) + 0.05
			var middle := (p + q) * 0.5
			var out := (a_in - p).normalized()
			parts.solid.box(Transform3D(turn, middle + out * 0.22), Vector3(-0.26, -0.3, -length * 0.5), Vector3(0.26, 0.14, length * 0.5), coping)
			var wide := INNER - FACE
			parts.boxes.append([Transform3D(turn, middle + out * wide * 0.5 + down * 0.5), Vector3(wide, -down.y, length), &"stone"])
			parts.boxes.append([Transform3D(turn, middle + out * 0.22 + Vector3.UP * 0.02), Vector3(0.5, 0.26, length), &"stone"])
	_furnish(parts, here)


static func _furnish(parts: CityParts, here: Callable) -> void:
	var random := RandomNumberGenerator.new()
	var iron := SiteKit.paint(SiteKit.DARK)
	for i in range(1, int((UNTIL - FROM) / 16.0)):  # rungs in the wall, between the barges
		for side: float in [-1.0, 1.0]:
			var at := edge(FROM + i * 16.0, side)
			if not here.call(at.origin):
				continue
			at.origin -= parts.origin
			for x: float in [-0.24, 0.24]:
				parts.solid.rod(at * Vector3(x, -TOP - 0.4, -0.16), at * Vector3(x, 0.02, -0.16), 0.025, iron, 4)
			for k in 11:
				parts.solid.rod(at * Vector3(-0.24, -0.1 - k * 0.32, -0.16), at * Vector3(0.24, -0.1 - k * 0.32, -0.16), 0.018, iron, 3)
	for i in int((UNTIL - FROM) / 16.0):
		var z := FROM + 8.0 + i * 16.0
		for side: float in [-1.0, 1.0]:
			random.seed = hash([i, side, "quay"])
			var at := edge(z, side)
			if not here.call(at.origin):
				continue
			var free := not under_bridge(z)
			parts.place(&"bollard", at.translated_local(Vector3(0, 0, 0.75)))
			if not free:
				continue
			var roll := random.randf()
			if i % 2 == 0:
				var lamp := at.translated_local(Vector3(0, 0, 1.5))
				parts.lamps.append(lamp)
				parts.place(&"lamp", lamp)
			if i % 3 == 1:
				_bench(parts, at.translated_local(Vector3(5.0, 0, 2.6)), random)
				parts.place(&"bin", at.translated_local(Vector3(7.0, 0, 2.6)))
			if roll < 0.24 and absf(z - 60.0) < 420.0:
				_terrace(parts, at, random)
			elif roll < 0.42:
				parts.place(&"fig", at.translated_local(Vector3(-2.0, -0.1, 6.0)).scaled_local(Vector3.ONE * random.randf_range(0.6, 0.85)))
			elif roll < 0.6:
				parts.spots.append(DailyLife.spot(at.translated_local(Vector3(3.0, 0, 1.0)), [&"Idle_FoldArms", &"Idle_TalkingPhone", &"Stand"][random.randi() % 3], &"civilian", Vector2(8.0, 23.5), 0.5))
			elif roll < 0.72:
				for k: float in [-0.5, 0.5]:  # two who stopped to talk
					parts.spots.append(DailyLife.spot(at.translated_local(Vector3(k * 1.3 - 3.0, 0, 3.4)) * Transform3D(Basis(Vector3.UP, PI * 0.5 * (1.0 if k > 0.0 else -1.0)), Vector3.ZERO), &"Idle_Talking", &"civilian", Vector2(9.0, 24.0), 0.5))
			if i % 3 == 0 and random.randf() < 0.75 and (side < 0.0 or absf(z - StoryTwo.QUAY_END) > 30.0):  # one berth is kept for the court
				_barge(parts, edge(z, side, -2.9 - random.randf() * 0.3), side, random)
	_market(parts, here)


static func _bench(parts: CityParts, at: Transform3D, random: RandomNumberGenerator) -> void:
	parts.place(&"bench", at)
	for x: float in [-0.45, 0.45]:
		parts.spots.append(DailyLife.spot(at.translated_local(Vector3(x, 0, 0.05)), &"Sitting_Idle" if random.randf() < 0.6 else &"Sitting_Talking", &"civilian", Vector2(8.0, 23.0), 0.4))


## Tables of the bar across the street, under a string of lamps.
static func _terrace(parts: CityParts, at: Transform3D, random: RandomNumberGenerator) -> void:
	var site := WorldMap.Site.new()
	site.id = StringName("terrace%d" % random.randi())
	site.front = at.translated_local(Vector3(0, 0, 1.6))
	var kit := SiteKit.new(parts, site)
	for x: float in [-3.6, 0.0, 3.6]:
		for z: float in [1.0, 4.0]:
			kit.table(Vector3(x, 0, z), random.randf_range(-35.0, 35.0), Vector2(11.0, 1.5), 0.62, random.randf() < 0.3)
	var posts: Array[Vector3] = [Vector3(-5.6, 0, -0.4), Vector3(5.6, 0, -0.4), Vector3(5.6, 0, 5.8), Vector3(-5.6, 0, 5.8)]
	for i in 4:
		var a := posts[i]
		var b := posts[(i + 1) % 4]
		kit.rod(a, a + Vector3.UP * 3.0, 0.04, SiteKit.DARK)
		var last := a + Vector3.UP * 3.0
		for k in range(1, 9):
			var t := k / 8.0
			var next := a.lerp(b, t) + Vector3.UP * (3.0 - 0.55 * 4.0 * t * (1.0 - t))
			kit.rod(last, next, 0.008, SiteKit.DARK, 3)
			kit.light(next - Vector3(0.045, 0.12, 0.045), next + Vector3(0.045, -0.02, 0.045), Color(1.0, 0.72, 0.36), 0.3, 6.0)
			last = next
	kit.prop(&"pots", Vector3(-5.2, 0, 2.6), 90.0)
	kit.prop(&"board", Vector3(4.9, 0, 6.2), 180.0)
	kit.spot(Vector3(1.9, 0, 2.6), 200.0, &"Stand", &"shopkeeper", Vector2(11.0, 1.5), 0.7)


## A working barge or somebody's home, moored alongside. Its space: x along the canal, z to the quay.
static func _barge(parts: CityParts, berth: Transform3D, side: float, random: RandomNumberGenerator) -> void:
	var xf := Transform3D(berth.basis, berth.origin - parts.origin)
	xf.origin.y = 0.0
	var solid := parts.solid
	var long := random.randf_range(7.5, 10.5)
	var home := random.randf() < 0.55
	var hull := SiteKit.paint([Color(0.12, 0.20, 0.24), Color(0.36, 0.14, 0.10), Color(0.16, 0.26, 0.18), Color(0.10, 0.11, 0.13)][random.randi() % 4])
	var trim := SiteKit.paint([Color(0.80, 0.60, 0.26), Color(0.84, 0.82, 0.74), Color(0.66, 0.24, 0.16)][random.randi() % 3])
	solid.box(xf, Vector3(-long, -0.8, -1.9), Vector3(long, 0.95, 1.9), hull, 63 - 8)
	for end: float in [-1.0, 1.0]:
		solid.box(xf * Transform3D(Basis.IDENTITY, Vector3(end * (long + 0.55), 0, 0)), Vector3(-0.6, -0.8, -1.3), Vector3(0.6, 1.1, 1.3), hull, 63 - 8)
	solid.box(xf, Vector3(-long - 0.05, 0.86, -1.97), Vector3(long + 0.05, 1.02, 1.97), trim, 63 - 8)
	parts.boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)), Vector3(long * 2.0 + 2.0, 1.9, 3.9), &"wood"])
	if home:
		var cabin := SiteKit.paint([Color(0.72, 0.30, 0.22), Color(0.24, 0.42, 0.40), Color(0.80, 0.74, 0.60)][random.randi() % 3])
		solid.box(xf, Vector3(-long + 2.2, 1.0, -1.4), Vector3(long - 3.4, 2.5, 1.4), cabin, 63 - 8)
		solid.box(xf, Vector3(-long + 2.0, 2.5, -1.6), Vector3(long - 3.2, 2.62, 1.6), trim)
		parts.boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3(-0.6, 1.8, 0)), Vector3(long * 2.0 - 5.4, 1.6, 2.8), &"wood"])
		for i in int(long - 3.0):
			for face: float in [-1.42, 1.38]:
				parts.light(xf, Vector3(-long + 3.0 + i * 1.8, 1.5, face), Vector3(-long + 3.9 + i * 1.8, 2.15, face + 0.04), Color(1.0, 0.80, 0.52), 0.12, 1.6)
		solid.rod(xf * Vector3(long - 4.4, 2.6, 0.6), xf * Vector3(long - 4.4, 3.5, 0.6), 0.09, SiteKit.paint(SiteKit.DARK), 7)
		for i in 3:
			parts.place(&"pots", Transform3D(berth.basis, berth * Vector3(long - 2.6 + i * 0.9, 1.0 - CanalQuay.TOP, -1.2)))
	else:
		solid.box(xf, Vector3(-long + 1.5, 1.0, -1.5), Vector3(long - 5.0, 1.5, 1.5), SiteKit.paint(SiteKit.WOOD), 63 - 8)
		for i in 3:
			parts.place(&"crate" if random.randf() < 0.6 else &"barrels", Transform3D(berth.basis, berth * Vector3(-long + 3.0 + i * 2.2, 1.5 - CanalQuay.TOP, random.randf_range(-0.4, 0.4))))
		solid.box(xf, Vector3(long - 3.6, 1.0, -1.2), Vector3(long - 1.0, 3.1, 1.2), SiteKit.paint(Color(0.84, 0.82, 0.76)), 63 - 8)
		solid.box(xf, Vector3(long - 3.66, 2.0, -1.24), Vector3(long - 0.94, 2.7, 1.24), SiteKit.paint(SiteKit.DARK), 63 - 8)
		parts.boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3(long - 2.3, 2.0, 0)), Vector3(2.6, 2.1, 2.4), &"wood"])
	for x: float in [-long, long]:
		solid.rod(xf * Vector3(x * 0.96, 1.0, 1.6), xf * Vector3(x * 0.96 + side * 0.4, CanalQuay.TOP + 0.45, 3.6), 0.025, SiteKit.paint(Color(0.6, 0.54, 0.42)), 4)
	# A plank ashore.
	solid.rod(xf * Vector3(1.2, 1.0, 1.4), xf * Vector3(1.2, CanalQuay.TOP + 0.05, 3.7), 0.16, SiteKit.paint(SiteKit.WOOD), 4)


## Stalls along the east bank, south of the main road, on market days.
static func _market(parts: CityParts, here: Callable) -> void:
	for i in 14:
		var z := 96.0 + i * 9.0
		if under_bridge(z, 15.0):
			continue
		var at := edge(z, 1.0, 5.4)
		if not here.call(at.origin):
			continue
		var stall := at * Transform3D(Basis(Vector3.UP, 0.04 * (i % 3 - 1)), Vector3.ZERO)
		parts.place(&"stall", stall)
		if i % 2:
			parts.place(&"produce", stall.translated_local(Vector3(2.1, 0, -0.3)))
		parts.spots.append(DailyLife.spot(stall.translated_local(Vector3(0, 0, 0.9)), &"Idle_Talking" if i % 2 else &"Idle_FoldArms", &"shopkeeper", Vector2(6.5, 14.5), 0.95, 3, false))
		for k: float in [-0.6, 0.7]:
			parts.spots.append(DailyLife.spot(stall.translated_local(Vector3(k, 0, -1.7)) * Transform3D(Basis(Vector3.UP, PI + k * 0.4), Vector3.ZERO), &"Stand" if k < 0.0 else &"Idle_Talking", &"civilian", Vector2(7.5, 14.0), 0.65, 3))
