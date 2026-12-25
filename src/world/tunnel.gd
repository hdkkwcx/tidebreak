class_name Tunnel
extends RefCounted
## The road through The Glassback. The ground is a height map, so the mountain stays whole over the road, and only the two
## mouths are cut out of it, the way the floor of a room is.

const HALF := 5.3  # inside, from the middle to the wall
const WALL := 3.4  # height at which the vault begins
const CROWN := 6.6
const PORTAL := 9.0  # from the junction to the portal
const FACE := Vector2(10.5, 11.0)  # half width and height of the front
const LAMPS := 13.0
const NAME := "GLASSBACK TUNNEL"

static var _wall := MeshBatch.tint(Color(0.80, 0.80, 0.74), 11)
static var _low := MeshBatch.tint(Color(0.34, 0.35, 0.34), 11)
static var _front := MeshBatch.tint(Color(0.8, 0.92, 1.15) * 1.7, 16)


## Finds both mouths. xf: on the road, +Z into the mountain; long: how far the ground lies lower than the vault.
static func plan(map: WorldMap, r: int) -> void:
	var road := map.graph.roads[r]
	for end in 2:
		var lane := map.graph.lane_transform(r, end == 0, 0, PORTAL)
		var middle := lane.origin - lane.basis.x * road.lane_width * 0.5
		var into := Vector3(-lane.basis.z.x, 0, -lane.basis.z.z).normalized()
		var side := Vector3.UP.cross(into)
		var long := 2.0
		while long < 60.0:
			var least := INF
			for across: float in [-HALF - 1.0, 0.0, HALF + 1.0]:
				for ahead: float in [0.0, 3.0, 6.0]:
					var p := middle + into * (long + ahead) + side * across
					least = minf(least, map.height(p.x, p.z))
			if least > middle.y + CROWN + 1.6:
				break
			long += 1.0
		var xf := Transform3D(Basis(side, Vector3.UP, into), middle)
		map.mouths.append({"xf": xf, "long": long, "road": r, "bounds": xf * Transform3D(Basis.IDENTITY, Vector3(0, 0, long * 0.5)), "size": Vector3(HALF * 2.0 + 0.9, 12.0, long)})
		map.reserve(Vector2(middle.x, middle.z) - Vector2(into.x, into.z) * 6.0, Vector2(middle.x, middle.z) + Vector2(into.x, into.z) * (long + 3.0), FACE.x + 1.0)


## Whether a place is inside the tube, at least so many metres in from the mouth.
static func holds(map: WorldMap, at: Vector3, deep := 0.0) -> bool:
	return not is_nan(_road_under(map, at, deep))


## What carries someone here: the road for those inside a tunnel, the ground for everyone else.
static func floor_at(map: WorldMap, at: Vector3) -> float:
	var road := _road_under(map, at, 0.0)
	return map.height(at.x, at.z) if is_nan(road) else road


static func _road_under(map: WorldMap, at: Vector3, deep: float) -> float:
	for i in range(0, map.mouths.size(), 2):
		var a: Transform3D = map.mouths[i].xf
		var b: Transform3D = map.mouths[i + 1].xf
		var run := b.origin - a.origin
		var t := (at - a.origin).dot(run) / run.length_squared()
		var least := deep / run.length()
		if t > least and t < 1.0 - least:
			var on := a.origin + run * t
			if Vector2(at.x - on.x, at.z - on.z).length() < HALF + 0.5 and at.y > on.y - 40.0 and at.y < on.y + CROWN + 1.5:
				return on.y
	return NAN


## Whether grass would grow through the road at a mouth.
static func at_mouth(map: WorldMap, x: float, z: float) -> bool:
	for mouth in map.mouths:
		var p := (mouth.xf as Transform3D).affine_inverse() * Vector3(x, (mouth.xf as Transform3D).origin.y, z)
		if absf(p.x) < HALF + 3.0 and p.z > -3.0 and p.z < mouth.long + 14.0:
			return true
	return false


static func _ring() -> Array[Vector2]:
	var out: Array[Vector2] = [Vector2(-HALF, 0.0), Vector2(-HALF, 1.2), Vector2(-HALF, WALL)]
	for i in range(1, 7):
		var a := PI * i / 7.0
		out.append(Vector2(-cos(a) * HALF, WALL + sin(a) * (CROWN - WALL)))
	out.append_array([Vector2(HALF, WALL), Vector2(HALF, 1.2), Vector2(HALF, 0.0)])
	return out


## One stretch of a strip: vault, footways, lamps, and what is dynamic about them.
static func draw(parts: CityParts, map: WorldMap, strip: RoadBuilder.Strip, first: int, end: int) -> void:
	var length: float = map.graph.roads[strip.road].length
	var made := MeshBatch.new()
	var ring := _ring()
	for i in range(first, end):
		var from := maxf(strip.at[i], PORTAL)
		var to := minf(strip.at[i + 1], length - PORTAL)
		if to <= from:
			continue
		var span := strip.at[i + 1] - strip.at[i]
		var ta := (from - strip.at[i]) / span
		var tb := (to - strip.at[i]) / span
		var a := strip.centre[i].lerp(strip.centre[i + 1], ta) - parts.origin
		var b := strip.centre[i].lerp(strip.centre[i + 1], tb) - parts.origin
		var ra := strip.right[i].lerp(strip.right[i + 1], ta).normalized()
		var rb := strip.right[i].lerp(strip.right[i + 1], tb).normalized()
		for k in range(1, ring.size()):
			var p := ring[k - 1]
			var q := ring[k]
			var look := Vector2(2.0, 0.8)
			var low := k == 1 or k == ring.size() - 1
			made.quad(a + ra * q.x + Vector3.UP * q.y, a + ra * p.x + Vector3.UP * p.y, b + rb * p.x + Vector3.UP * p.y, b + rb * q.x + Vector3.UP * q.y, _low if low else _wall, look, look, look, look)
		var kerb := strip.out + 0.1
		for side: float in [-1.0, 1.0]:  # footways
			var ia := a + ra * kerb * side
			var ib := b + rb * kerb * side
			var oa := a + ra * HALF * side
			var ob := b + rb * HALF * side
			var up := Vector3.UP * 0.22
			var top: Array[Vector3] = [ia + up, oa + up, ob + up, ib + up]
			var face: Array[Vector3] = [ia - up, ia + up, ib + up, ib - up]
			if side < 0.0:
				top.reverse()
				face.reverse()
			made.quad(top[0], top[1], top[2], top[3], _low, Vector2(1, 0.8), Vector2(1, 0.8), Vector2(1, 0.8), Vector2(1, 0.8))
			made.quad(face[0], face[1], face[2], face[3], _wall, Vector2(1, 0.8), Vector2(1, 0.8), Vector2(1, 0.8), Vector2(1, 0.8))
		if floorf(from / LAMPS) == floorf(to / LAMPS):
			continue
		var along := (b - a).normalized()
		var here := Transform3D(Basis(ra, ra.cross(along).abs(), -along).orthonormalized(), b)
		for side: float in [-1.0, 1.0]:
			parts.light(here, Vector3(side * 2.6 - 0.18, CROWN - 0.75, -1.1), Vector3(side * 2.6 + 0.18, CROWN - 0.62, 1.1), Color(1.0, 0.80, 0.52), 2.6, 2.6)
		var number := int(to / LAMPS)
		if number % 2 == 0:
			parts.movers.append([&"tunnel_lamp", here.translated_local(Vector3(0, CROWN - 1.3, 0))])
		if number % 4 == 1:
			parts.movers.append([&"tunnel_air", here.translated_local(Vector3(0, CROWN * 0.5, 0))])
		if number % 8 == 3:  # an emergency telephone in a niche
			made.box(here, Vector3(HALF - 0.32, 0.9, -0.35), Vector3(HALF + 0.05, 2.0, 0.35), MeshBatch.tint(Color(0.85, 0.42, 0.10), 11))
			parts.light(here, Vector3(HALF - 0.36, 2.1, -0.35), Vector3(HALF, 2.35, 0.35), Color(0.3, 1.0, 0.5), 1.6, 1.6)
	parts.solid.merge(made)
	parts.faces.append_array(made.faces())


## The fronts of the mouths in this chunk, in cut basalt like the lighthouse and the bridge.
static func fronts(parts: CityParts, map: WorldMap, chunk: City.Chunk) -> void:
	for mouth in map.mouths:
		var world: Transform3D = mouth.xf
		if map.chunk_of(world.origin) != chunk.key:
			continue
		var xf := Transform3D(world.basis, world.origin - parts.origin)
		var long: float = mouth.long
		var solid := parts.solid
		var put := func(low: Vector3, high: Vector3, colour: Color) -> void:
			solid.box(xf, low, high, colour, 63, 3.0)
			parts.boxes.append([xf * Transform3D(Basis.IDENTITY, (low + high) * 0.5), high - low, &"stone"])
		for side: float in [-1.0, 1.0]:
			var inner := side * (HALF - 0.02)
			var outer := side * FACE.x
			put.call(Vector3(minf(inner, outer), -4.0, -0.6), Vector3(maxf(inner, outer), FACE.y, 0.9), _front)
			put.call(Vector3(side * (HALF + 1.9) - 0.7, -4.0, -1.3), Vector3(side * (HALF + 1.9) + 0.7, FACE.y + 0.9, -0.6), _front)
			# The wall that holds the hillside back while the vault lies open.
			put.call(Vector3(minf(side * HALF + side * 0.02, side * (HALF + 0.9)), -4.0, 0.9), Vector3(maxf(side * HALF + side * 0.02, side * (HALF + 0.9)), CROWN + 1.0, long + 3.0), _front)
			# And one that runs out beside the road.
			put.call(Vector3(side * (HALF + 2.0) - 0.4, -4.0, -8.0), Vector3(side * (HALF + 2.0) + 0.4, 3.2, -1.3), _front)
		_backfill(parts, map, world, long)
		put.call(Vector3(-HALF, CROWN + 0.02, 0.9), Vector3(HALF, CROWN + 1.0, long + 3.0), _front)
		# The arch: the front above it, and its underside.
		var arch := MeshBatch.new()
		var ring := _ring()
		for k in range(3, ring.size() - 2):
			var p := ring[k - 1]
			var q := ring[k]
			arch.quad(xf * Vector3(q.x, q.y, -0.6), xf * Vector3(p.x, p.y, -0.6), xf * Vector3(p.x, FACE.y, -0.6), xf * Vector3(q.x, FACE.y, -0.6), _front, Vector2(q.y + 3, 1), Vector2(p.y + 3, 1), Vector2(FACE.y + 3, 1), Vector2(FACE.y + 3, 1))
			arch.quad(xf * Vector3(p.x, p.y, -0.6), xf * Vector3(q.x, q.y, -0.6), xf * Vector3(q.x, q.y, 0.9), xf * Vector3(p.x, p.y, 0.9), _front, Vector2(6, 0.8), Vector2(6, 0.8), Vector2(6, 0.8), Vector2(6, 0.8))
		solid.merge(arch)
		parts.faces.append_array(arch.faces())
		solid.box(xf, Vector3(-FACE.x - 0.4, FACE.y, -0.9), Vector3(FACE.x + 0.4, FACE.y + 0.6, 1.2), MeshBatch.tint(SiteKit.PALE, 11), 63, 3.0)
		solid.box(xf, Vector3(-4.6, 7.9, -0.72), Vector3(4.6, 9.7, -0.6), MeshBatch.tint(Color(0.10, 0.16, 0.18), 11), 63, 3.0)
		var facing := xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 9.05, -0.75))
		parts.words.append([NAME, facing, 0.72, SiteKit.PALE, 0.8, &"strong"])
		parts.words.append(["%d METRES   LIGHTS ON" % int(roundf(map.graph.roads[mouth.road].length - PORTAL * 2.0)), facing.translated_local(Vector3(0, -0.75, 0)), 0.36, Color(0.95, 0.76, 0.40), 0.8, &"strong"])


## Earth and rock laid over the open part of the vault, from the top of the front back to where the hillside is higher.
static func _backfill(parts: CityParts, map: WorldMap, world: Transform3D, long: float) -> void:
	var made := MeshBatch.new()
	var rock := MeshBatch.tint(Color(0.56, 0.54, 0.55), 16)
	var half := HALF + 0.8
	var wide := 8
	var deep := ceili(long)
	var spot := func(i: int, k: int, low: bool) -> Vector3:
		var p := world * Vector3(lerpf(-half, half, float(i) / wide), 0, 0.8 + k)
		var ground := map.height(p.x, p.z)
		p.y = ground - 1.0 if low else maxf(ground + 0.12, world.origin.y + FACE.y - 0.25)
		return p - parts.origin
	var lit := Vector2(3, 1)
	for k in deep:
		for i in wide:
			made.quad(spot.call(i, k, false), spot.call(i, k + 1, false), spot.call(i + 1, k + 1, false), spot.call(i + 1, k, false), rock, lit, lit, lit, lit)
		made.quad(spot.call(0, k + 1, true), spot.call(0, k, true), spot.call(0, k, false), spot.call(0, k + 1, false), rock, lit, lit, lit, lit)
		made.quad(spot.call(wide, k, true), spot.call(wide, k + 1, true), spot.call(wide, k + 1, false), spot.call(wide, k, false), rock, lit, lit, lit, lit)
	for i in wide:
		made.quad(spot.call(i, deep, true), spot.call(i + 1, deep, true), spot.call(i + 1, deep, false), spot.call(i, deep, false), rock, lit, lit, lit, lit)
	parts.solid.merge(made)
	parts.faces.append_array(made.faces())


static func lamp(at: Transform3D) -> Node3D:
	var light := OmniLight3D.new()
	light.transform = at
	light.light_color = Color(1.0, 0.78, 0.50)
	light.light_energy = 2.4
	light.omni_range = 19.0
	light.omni_attenuation = 0.9
	light.distance_fade_enabled = true
	light.distance_fade_begin = 90.0
	light.distance_fade_length = 40.0
	return light


## Takes the light of the sky out of the tube.
static func air(at: Transform3D) -> Node3D:
	var probe := ReflectionProbe.new()
	probe.size = Vector3(HALF * 2.0 + 0.6, CROWN + 2.4, LAMPS * 4.0 + 3.0)
	probe.interior = true
	probe.cull_mask = 0
	probe.blend_distance = 1.5
	probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	probe.ambient_color = Color(0.46, 0.38, 0.28)
	probe.ambient_color_energy = 0.55
	probe.intensity = 0.4
	probe.transform = at
	return probe
