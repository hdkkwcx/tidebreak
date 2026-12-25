class_name PowerLine
extends RefCounted
## The line from the dam to the substation, over the fields and round to the water works. Always drawn, since pylons are seen from afar.

const ROUTE: Array[Vector2] = [Vector2(800, -770), Vector2(930, -600), Vector2(1080, -430), Vector2(1190, -300), Vector2(1230, -90), Vector2(1255, 200), Vector2(1255, 560), Vector2(1100, 745),
	Vector2(760, 765), Vector2(300, 775), Vector2(-150, 770), Vector2(-420, 740)]
const APART := 105.0
const TALL := 25.0
const ARMS: Array[Vector2] = [Vector2(15.5, 4.6), Vector2(19.0, 3.8), Vector2(22.4, 3.0)]  # height, half width


## Where the pylons stand: basis x across the line. Their ground is reserved.
static func plan(map: SkelmarMap, lots: SkelmarLots) -> void:
	var path := Curve2D.new()
	path.bake_interval = 4.0
	for p in ROUTE:
		path.add_point(SkelmarMap.at(p))
	var count := roundi(path.get_baked_length() / APART)
	for i in count + 1:
		for nudge: float in [0.0, 12.0, -12.0, 24.0, -24.0, 36.0, -36.0]:
			var along := path.get_baked_length() * i / count + nudge
			var at := path.sample_baked(along)
			if map.road_clearance(at.x, at.y) < 7.0 or lots.is_taken(at, 5.0) or map.height(at.x, at.y) < 0.4:
				continue
			var run := (path.sample_baked(along + 30.0) - path.sample_baked(along - 30.0)).normalized()
			map.pylons.append(Transform3D(Basis.looking_at(Vector3(run.x, 0, run.y)), Vector3(at.x, map.height(at.x, at.y), at.y)))
			lots._reserve(at, run, Vector2(3.4, 3.4))
			break


## In the world, for one mesh.
static func draw(map: SkelmarMap, into: MeshBatch) -> void:
	var steel := SiteKit.paint(Color(0.50, 0.53, 0.54))
	var wire := SiteKit.paint(Color(0.12, 0.13, 0.14))
	var glass := SiteKit.paint(Color(0.35, 0.22, 0.16))
	for xf in map.pylons:
		var waist := 13.5
		for turn in 4:
			var spin := xf * Transform3D(Basis(Vector3.UP, turn * PI * 0.5))
			var foot := func(y: float, side: float) -> Vector3:
				var half := lerpf(2.6, 0.75, minf(y / waist, 1.0)) if y < waist else lerpf(0.75, 0.3, (y - waist) / (TALL - waist))
				return spin * Vector3(half * side, y, half)
			into.rod(foot.call(-0.5, 1.0), foot.call(waist, 1.0), 0.11, steel, 4)
			into.rod(foot.call(waist, 1.0), foot.call(TALL, 1.0), 0.08, steel, 4)
			var y := 0.0
			for step: float in [4.6, 3.8, 3.0, 2.1, 3.6, 3.6, 3.4]:
				into.rod(foot.call(y, -1.0), foot.call(y + step, 1.0), 0.045, steel, 3)
				into.rod(foot.call(y, 1.0), foot.call(y + step, -1.0), 0.045, steel, 3)
				y += step
		for arm in ARMS:
			for side: float in [-1.0, 1.0]:
				var tip := xf * Vector3(arm.y * side, arm.x, 0)
				for z: float in [-0.5, 0.5]:
					into.rod(xf * Vector3(0.4 * side, arm.x, z), tip, 0.06, steel, 3)
				into.rod(xf * Vector3(0.3 * side, arm.x + 1.3, 0), tip, 0.05, steel, 3)
				into.rod(tip, tip - Vector3.UP * 1.3, 0.09, glass, 5)
	for i in range(1, map.pylons.size()):
		var a := map.pylons[i - 1]
		var b := map.pylons[i]
		if a.origin.distance_to(b.origin) > APART * 1.9:
			continue
		for arm in ARMS:
			for side: float in [-1.0, 1.0]:
				var p := a * Vector3(arm.y * side, arm.x - 1.3, 0)
				var q := b * Vector3(arm.y * side, arm.x - 1.3, 0)
				var last := p
				for step in 8:
					var t := (step + 1.0) / 8.0
					var next := p.lerp(q, t) - Vector3.UP * 3.4 * 4.0 * t * (1.0 - t)
					into.rod(last, next, 0.035, wire, 3)
					last = next


## The feet of those in this chunk, for collision.
static func obstacles(map: SkelmarMap, parts: CityParts, chunk: City.Chunk) -> void:
	for xf in map.pylons:
		if map.chunk_of(xf.origin) == chunk.key:
			var at := Transform3D(xf.basis, xf.origin - parts.origin)
			for x: float in [-2.4, 2.4]:
				for z: float in [-2.4, 2.4]:
					parts.boxes.append([at * Transform3D(Basis.IDENTITY, Vector3(x, 1.5, z)), Vector3(0.4, 4.0, 0.4), &"metal"])
