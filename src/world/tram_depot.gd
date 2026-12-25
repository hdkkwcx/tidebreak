class_name TramDepot
extends RefCounted
## Where the trams sleep: a hall over four tracks with a workshop beside it, both open to whoever walks in, the offices, and the
## yard. The trams in the hall are those that TramService has no work for.

const HALL := &"tram_hall"
const TRACKS: Array[float] = [9.3, 3.1, -3.1, -9.3]  # x of each; the first two are for trams coming in
const FRONT := 26.0  # z of the hall's gates
const BACK := 58.0
const FRONT_BERTH := 33.2  # z of the middle of a tram that stands just inside the gates
const SIDE := 13.0  # half the hall
const SHOP := 27.5  # x of the workshop's far wall
const EAVES := 6.6
const GATE_WIDE := 4.3
const GATE_HIGH := 5.45
const SKIN := 0.3
const MOUTH := 17.0  # half the width of the crossing over the pavement
const BRICK := Color(1.0, 0.93, 0.88)
const FLOOR := Color(0.50, 0.50, 0.48)
const IRON := Color(0.16, 0.17, 0.18)
const YELLOW := Color(0.86, 0.66, 0.16)
const WHITE := Color(0.86, 0.86, 0.82)


static func plan(map: SkelmarMap, site: WorldMap.Site, _lots: SkelmarLots) -> void:
	for i in 5:  # the staff's cars
		map.parking.append(site.front * Transform3D(Basis(Vector3.UP, PI), Vector3(32.3 + i * 2.6, 0.05, 22.4)))


static func rooms(_map: WorldMap, site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	return {HALL: SiteKit.describe(site, Vector3(-SIDE + SKIN, 0.0, FRONT), Vector3(SHOP - SKIN, EAVES, BACK - SKIN), Vector3(0, 0.04, FRONT - 1.0),
		Vector3(16.0, 0.04, 30.0), 90.0, Vector3(14.6, 0.04, 30.0), 270.0)}


## Whether a place lies where the trams cross the pavement, so that nothing may stand or park there.
static func in_mouth(site: WorldMap.Site, at: Vector3) -> bool:
	var p := site.front.affine_inverse() * at
	return absf(p.x) < MOUTH and p.z > -5.0 and p.z < 0.6 and absf(p.y) < 3.0


## Height of the crossing over the pavement at a distance in front of the plot, from the pavement's level, or NAN on the road.
static func crossing_height(z: float, road: float) -> float:
	if z >= 0.0:
		return 0.04
	if z > -2.6:
		return 0.025
	return lerpf(road, 0.025, clampf((z + 3.8) / 1.2, 0.0, 1.0))


## The depot's own tracks, from where those of the street end to the buffers.
static func tracks(site: WorldMap.Site) -> Array[TramLines.Track]:
	var out: Array[TramLines.Track] = []
	for i in TRACKS.size():
		var track := TramLines.Track.new()
		track.closed = false
		var from := 7.0 if i < 2 else -7.0
		var z := TramLines.YARD_FROM
		while z < BACK - 2.0:
			var x := lerpf(from, TRACKS[i], smoothstep(TramLines.YARD_FROM, FRONT - 1.0, z))
			track.points.append(site.front * Vector3(x, 0.04, z))
			track.marks.append(0.0 if track.marks.is_empty() else track.marks[-1] + track.points[-1].distance_to(track.points[-2]))
			z += 1.0 if z < FRONT else 6.0
		track.length = track.marks[-1]
		track.hidden.resize(track.points.size())
		out.append(track)
	return out


## Where trams stand in the hall, their noses to the gates.
static func berths(site: WorldMap.Site) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	# The two that may set out come first, and the two where one may come home last.
	for at: Vector2 in [Vector2(TRACKS[2], FRONT_BERTH), Vector2(TRACKS[3], FRONT_BERTH), Vector2(TRACKS[2], 48.0), Vector2(TRACKS[3], 48.0),
			Vector2(TRACKS[1], 48.0), Vector2(TRACKS[0], 48.0), Vector2(TRACKS[1], FRONT_BERTH), Vector2(TRACKS[0], FRONT_BERTH)]:
		out.append(site.front * Transform3D(Basis.IDENTITY, Vector3(at.x, 0.045, at.y)))
	return out


static func draw(kit: SiteKit) -> void:
	var w := kit.site.width * 0.5
	var d := kit.site.depth
	kit.paving(-w, 0.0, w, d, Color(0.62, 0.62, 0.62), 17)
	_mouth(kit)
	_tracks(kit)
	_shell(kit)
	_inside(kit)
	_offices(kit)
	_yard(kit)


# --- Outside -----------------------------------------------------------------------------------------------------

## The pavement is lowered in front of the gate: a slab over it, and a ramp from the street.
static func _mouth(kit: SiteKit) -> void:
	var made := MeshBatch.new()
	var tar := SiteKit.paint(Color(0.5, 0.5, 0.5), 17)
	var u := Vector2(3, 1)
	var road := -WorldMap.PAVEMENT_RISE + 0.004
	for i in 8:
		var a := lerpf(-MOUTH, MOUTH, i / 8.0)
		var b := lerpf(-MOUTH, MOUTH, (i + 1) / 8.0)
		var rows: Array[Vector2] = [Vector2(-3.8, road), Vector2(-2.6, 0.025), Vector2(0.0, 0.04)]
		for k in 2:
			made.quad(kit.xf * Vector3(a, rows[k + 1].y, rows[k + 1].x), kit.xf * Vector3(b, rows[k + 1].y, rows[k + 1].x), kit.xf * Vector3(b, rows[k].y, rows[k].x),
				kit.xf * Vector3(a, rows[k].y, rows[k].x), tar, u, u, u, u)
	kit.parts.solid.merge(made)
	kit.parts.faces.append_array(made.faces())


static func _tracks(kit: SiteKit) -> void:
	for track in tracks(kit.site):
		TramWay._rails(kit.parts.rails, track, 0, track.points.size() - 1, kit.parts.origin)
		TramWay._wire(kit.parts, track, 0, track.points.size() - 1)
	# Two frames carry the wire across the yard.
	for z: float in [4.0, 15.5]:
		for x: float in [-SIDE + 0.4, SIDE - 0.4]:
			kit.column(Vector3(x, 0, z), 0.13, 0.10, 6.4, TramWay.TEAL, 8)
		kit.rod(Vector3(-SIDE + 0.4, 6.2, z), Vector3(SIDE - 0.4, 6.2, z), 0.045, TramWay.TEAL, 5)
		kit.rod(Vector3(-SIDE + 0.4, 5.55, z), Vector3(SIDE - 0.4, 5.55, z), 0.03, TramWay.TEAL, 5)
		for i in 9:
			var x := -SIDE + 0.4 + (i + 0.5) * (SIDE * 2.0 - 0.8) / 9.0
			kit.rod(Vector3(x, 5.55, z), Vector3(x, 6.2, z), 0.02, TramWay.TEAL, 3)
		var share := smoothstep(TramLines.YARD_FROM, FRONT - 1.0, z)
		for i in TRACKS.size():
			var x := lerpf(7.0 if i < 2 else -7.0, TRACKS[i], share)
			kit.rod(Vector3(x, 4.8, z), Vector3(x, 5.55, z), 0.014, IRON, 3)


## Brick walls and a roof with three glazed ridges. The room inside is lined separately, a hand's breadth further in.
static func _shell(kit: SiteKit) -> void:
	var out := func(low: Vector3, high: Vector3, colour := BRICK, layer := 4) -> void: kit.block(low, high, colour, layer, &"stone")
	out.call(Vector3(-SIDE, 0, FRONT), Vector3(-SIDE + SKIN, EAVES, BACK))
	out.call(Vector3(-SIDE, 0, BACK - SKIN), Vector3(SHOP, EAVES, BACK))
	out.call(Vector3(SHOP - SKIN, 0, FRONT), Vector3(SHOP, EAVES, BACK))
	# The front: piers between the gates, a beam over them, and the workshop with its own gate.
	var edges: Array[float] = [-SIDE]
	for i in range(TRACKS.size() - 1, -1, -1):
		edges.append(TRACKS[i] - GATE_WIDE * 0.5)
		edges.append(TRACKS[i] + GATE_WIDE * 0.5)
	edges.append_array([18.2, 22.4, SHOP] as Array[float])
	for i in range(0, edges.size(), 2):
		out.call(Vector3(edges[i], 0, FRONT), Vector3(edges[i + 1], EAVES, FRONT + SKIN))
		if i > 0:
			var high := GATE_HIGH if i < 9 else 3.6
			out.call(Vector3(edges[i - 1], high, FRONT), Vector3(edges[i], EAVES, FRONT + SKIN))
			kit.box(Vector3(edges[i - 1] - 0.12, high, FRONT - 0.05), Vector3(edges[i] + 0.12, high + 0.32, FRONT + 0.02), SiteKit.PALE)
			# Folded leaves on both sides of each gate.
			for side: float in [-1.0, 1.0]:
				var x := edges[i - 1] if side < 0.0 else edges[i]
				for k in 2:
					var fold := x - side * -0.03 + side * (0.05 + k * 0.09)
					kit.box(Vector3(fold - 0.035, 0.06, FRONT - 1.0), Vector3(fold + 0.035, high - 0.05, FRONT - 0.02), TramWay.TEAL)
				kit.wall(Vector3(x + minf(0.0, side * 0.2), 0, FRONT - 1.0), Vector3(x + maxf(0.0, side * 0.2), high, FRONT), &"metal")
	for i in TRACKS.size():
		kit.words(str(i + 1), Vector3(TRACKS[i], GATE_HIGH + 0.62, FRONT - 0.03), 0.55, Color(0.93, 0.88, 0.74), 0.6)
	kit.box(Vector3(-7.6, EAVES + 0.15, FRONT - 0.12), Vector3(7.6, EAVES + 1.35, FRONT + 0.05), TramWay.TEAL)
	kit.words("SKELMAR TRAMWAYS", Vector3(0, EAVES + 0.75, FRONT - 0.15), 0.72, Color(0.95, 0.89, 0.72), 1.0)
	kit.words("WORKSHOP", Vector3(20.3, 4.75, FRONT - 0.03), 0.42, Color(0.93, 0.88, 0.74), 0.5)
	kit.box(Vector3(-SIDE - 0.25, EAVES, FRONT - 0.25), Vector3(SHOP + 0.25, EAVES + 0.28, BACK + 0.25), Color(0.34, 0.36, 0.37), 11)
	kit.wall(Vector3(-SIDE, EAVES, FRONT), Vector3(SHOP, EAVES + 0.28, BACK))
	for x: float in [-6.4, 0.0, 6.4, 20.3]:
		var half := 2.0
		var z0 := FRONT + 2.0
		var z1 := BACK - 2.0
		var y := EAVES + 0.28
		for side: float in [-1.0, 1.0]:
			var a := kit.xf * Vector3(x + side * half, y, z0)
			var b := kit.xf * Vector3(x + side * half, y, z1)
			var c := kit.xf * Vector3(x, y + 1.3, z1)
			var e := kit.xf * Vector3(x, y + 1.3, z0)
			var pane := Color(0.4, 0.3, 0.2, 1.0)
			var corners := [a, b, c, e] if side < 0.0 else [b, a, e, c]
			kit.parts.glass.quad(corners[0], corners[1], corners[2], corners[3], pane, Vector2(0, 0), Vector2(3, 0), Vector2(3, 3), Vector2(0, 3))
		for z: float in [z0, z1]:
			var p := kit.xf * Vector3(x - half, y, z)
			var q := kit.xf * Vector3(x + half, y, z)
			var top := kit.xf * Vector3(x, y + 1.3, z)
			var grey := SiteKit.paint(Color(0.34, 0.36, 0.37))
			if z == z0:
				kit.parts.solid.quad(q, p, top, top, grey, Vector2(3, 1), Vector2(3, 1), Vector2(4, 1), Vector2(4, 1))
			else:
				kit.parts.solid.quad(p, q, top, top, grey, Vector2(3, 1), Vector2(3, 1), Vector2(4, 1), Vector2(4, 1))
	for z: float in [31.0, 37.0, 43.0, 49.0, 55.0]:
		kit.pane(Vector3(SHOP + 0.03, 3.4, z), 3.6, 1.7, Vector3.RIGHT, 1.0)
		kit.pane(Vector3(-SIDE - 0.03, 3.9, z), 3.6, 1.7, Vector3.LEFT, 1.0)


# --- The hall and the workshop -------------------------------------------------------------------------------------

static func _inside(kit: SiteKit) -> void:
	var lining := MeshBatch.new()
	var put := func(low: Vector3, high: Vector3, colour: Color, faces := 63) -> void: lining.box(Transform3D.IDENTITY, low, high, SiteKit.paint(colour), faces)
	var stand := func(low: Vector3, high: Vector3, colour: Color, made_of := &"metal") -> void:
		put.call(low, high, colour)
		kit.wall(low, high, made_of)
	var x0 := -SIDE + SKIN
	var x1 := SHOP - SKIN
	var z0 := FRONT + SKIN
	var z1 := BACK - SKIN
	put.call(Vector3(x0, 0.0, FRONT), Vector3(x1, 0.052, z1), FLOOR, 4)
	kit.wall(Vector3(x0, -0.3, FRONT), Vector3(x1, 0.045, z1), &"stone")
	put.call(Vector3(x0, EAVES - 0.02, z0), Vector3(x1, EAVES, z1), Color(0.60, 0.60, 0.57), 8)
	for band: Array in [[0.052, 1.5, Color(0.22, 0.36, 0.37)], [1.5, 1.56, IRON], [1.56, EAVES - 0.02, Color(0.80, 0.78, 0.71)]]:
		put.call(Vector3(x0, band[0], z0), Vector3(x0 + 0.02, band[1], z1), band[2], 1)
		put.call(Vector3(x1 - 0.02, band[0], z0), Vector3(x1, band[1], z1), band[2], 2)
		put.call(Vector3(x0, band[0], z1 - 0.02), Vector3(x1, band[1], z1), band[2], 32)
	# The front from inside: piers and the beam above the gates.
	var from := x0
	for i in range(TRACKS.size() - 1, -1, -1):
		put.call(Vector3(from, 0.052, z0), Vector3(TRACKS[i] - GATE_WIDE * 0.5, EAVES, z0 + 0.02), Color(0.80, 0.78, 0.71), 16)
		from = TRACKS[i] + GATE_WIDE * 0.5
	put.call(Vector3(from, 0.052, z0), Vector3(18.2, EAVES, z0 + 0.02), Color(0.80, 0.78, 0.71), 16)
	put.call(Vector3(22.4, 0.052, z0), Vector3(x1, EAVES, z0 + 0.02), Color(0.80, 0.78, 0.71), 16)
	put.call(Vector3(TRACKS[3] - 2.2, GATE_HIGH, z0), Vector3(TRACKS[0] + 2.2, EAVES, z0 + 0.021), Color(0.80, 0.78, 0.71), 16)
	put.call(Vector3(18.2, 3.6, z0), Vector3(22.4, EAVES, z0 + 0.021), Color(0.80, 0.78, 0.71), 16)
	# Trusses, and the pillars between hall and workshop.
	for i in 6:
		var z := z0 + 2.6 + i * 5.2
		put.call(Vector3(x0, EAVES - 0.42, z - 0.09), Vector3(x1, EAVES - 0.24, z + 0.09), TramWay.TEAL)
		for x: float in [-SIDE + 0.45, SIDE]:
			stand.call(Vector3(x - 0.13, 0.05, z - 0.13), Vector3(x + 0.13, EAVES - 0.3, z + 0.13), TramWay.TEAL)
		for x in TRACKS:
			lining.rod(Vector3(x, 4.8, z), Vector3(x, EAVES - 0.4, z), 0.012, SiteKit.paint(IRON), 3)
		for x: float in [-6.2, 0.0, 6.2, 20.3]:
			put.call(Vector3(x - 0.1, EAVES - 0.62, z - 1.3), Vector3(x + 0.1, EAVES - 0.5, z + 1.3), WHITE)
			kit.light(Vector3(x - 0.07, EAVES - 0.64, z - 1.25), Vector3(x + 0.07, EAVES - 0.62, z + 1.25), Color(1.0, 0.95, 0.84), 1.4, 3.0)
	# Buffers, and yellow edges to walk between.
	for i in TRACKS.size():
		var x := TRACKS[i]
		stand.call(Vector3(x - 0.95, 0.75, BACK - 2.0), Vector3(x + 0.95, 1.05, BACK - 1.75), Color(0.70, 0.20, 0.14))
		for side: float in [-0.75, 0.65]:
			put.call(Vector3(x + side, 0.05, BACK - 2.0), Vector3(x + side + 0.1, 0.8, BACK - 1.8), IRON)
		for side: float in [-1.62, 1.54]:
			put.call(Vector3(x + side, 0.05, z0 + 0.6), Vector3(x + side + 0.08, 0.058, BACK - 2.4), YELLOW, 4)
		put.call(Vector3(x - 0.5, 0.05, 28.5), Vector3(x + 0.5, 0.058, 39.0), Color(0.30, 0.31, 0.31), 4)  # the cover of the pit
	_benches(kit, put, stand, x0)
	_workshop(kit, lining, put, stand, x1)
	kit.room(HALL, lining, Vector3(x0, 0.0, FRONT), Vector3(x1, EAVES, z1), [Vector3(0, 5.9, 32.0), Vector3(-6.2, 5.9, 46.0), Vector3(6.2, 5.9, 46.0), Vector3(20.3, 5.9, 38.0)] as Array[Vector3])


## Along the outer wall of the hall: benches with vices, lockers, brooms and buckets.
static func _benches(kit: SiteKit, put: Callable, stand: Callable, x0: float) -> void:
	for z: float in [30.0, 40.5]:
		stand.call(Vector3(x0 + 0.05, 0.84, z), Vector3(x0 + 0.7, 0.92, z + 3.2), SiteKit.WOOD, &"wood")
		for leg: float in [0.1, 1.5, 2.95]:
			put.call(Vector3(x0 + 0.1, 0.05, z + leg), Vector3(x0 + 0.62, 0.84, z + leg + 0.1), IRON)
		put.call(Vector3(x0 + 0.42, 0.92, z + 0.4), Vector3(x0 + 0.62, 1.12, z + 0.62), Color(0.20, 0.32, 0.45))
		put.call(Vector3(x0 + 0.12, 0.92, z + 1.6), Vector3(x0 + 0.5, 1.10, z + 2.2), Color(0.62, 0.18, 0.12))
		put.call(Vector3(x0 + 0.02, 1.25, z + 0.2), Vector3(x0 + 0.06, 2.1, z + 3.0), Color(0.36, 0.42, 0.42))
		for i in 8:
			put.call(Vector3(x0 + 0.06, 1.45 + 0.1 * (i % 3), z + 0.35 + i * 0.32), Vector3(x0 + 0.09, 1.95, z + 0.40 + i * 0.32), Color(0.70, 0.71, 0.70))
	for i in 8:
		stand.call(Vector3(x0 + 0.03, 0.05, 45.4 + i * 0.46), Vector3(x0 + 0.52, 1.95, 45.84 + i * 0.46), Color(0.36, 0.48, 0.50) if i % 3 else Color(0.46, 0.55, 0.52))
		put.call(Vector3(x0 + 0.52, 1.0, 45.75 + i * 0.46), Vector3(x0 + 0.54, 1.1, 45.79 + i * 0.46), IRON)
	kit.spot(Vector3(x0 + 1.15, 0.05, 31.6), 270.0 - 180.0, &"Idle_FoldArms", &"dockworker", Vector2(6.0, 22.0), 0.6, 0, false)
	kit.spot(Vector3(-6.2, 0.05, 37.0), 80.0, &"Fixing_Kneeling", &"dockworker", Vector2(5.0, 23.0), 0.7, 0, false)
	kit.spot(Vector3(6.3, 0.05, 33.0), 250.0, &"Fixing_Kneeling", &"dockworker", Vector2(20.0, 5.0), 0.8, 0, false)
	kit.spot(Vector3(0.3, 0.05, 30.5), 10.0, &"Idle_Talking", &"dockworker", Vector2(4.5, 23.5), 0.6, 0, false)
	kit.spot(Vector3(0.2, 0.05, 29.2), 185.0, &"Idle_FoldArms", &"dockworker", Vector2(4.5, 23.5), 0.6, 0, false)


## A bogie on stands, wheelsets, a lathe, a hoist on its rail, racks of parts.
static func _workshop(kit: SiteKit, lining: MeshBatch, put: Callable, stand: Callable, x1: float) -> void:
	var steel := SiteKit.paint(Color(0.52, 0.53, 0.54))
	var wheel := func(at: Vector3, across := true) -> void:
		var turn := Basis(Vector3.FORWARD, PI * 0.5) if across else Basis(Vector3.RIGHT, PI * 0.5)
		var axis := Vector3.RIGHT if across else Vector3.BACK
		for side: float in [-0.76, 0.66]:
			lining.column(Transform3D(turn, at + axis * (side if side < 0.0 or not across else side)), 0.33, 0.33, 0.0 if not across else -0.1, 0.1 if not across else 0.0, 18, steel)
			lining.column(Transform3D(turn, at + axis * side), 0.33, 0.33, -0.1, 0.0, 18, steel)
		lining.rod(at - axis * 0.95, at + axis * 0.95, 0.065, steel, 8)
	# The bogie that is being overhauled.
	for z: float in [36.2, 38.0]:
		wheel.call(Vector3(18.0, 0.78, z))
	for x: float in [17.15, 18.85]:
		put.call(Vector3(x - 0.08, 0.7, 35.7), Vector3(x + 0.08, 0.98, 38.5), Color(0.36, 0.40, 0.42))
		for z: float in [35.9, 38.3]:
			put.call(Vector3(x - 0.14, 0.05, z - 0.14), Vector3(x + 0.14, 0.7, z + 0.14), YELLOW)
	put.call(Vector3(17.2, 0.76, 36.9), Vector3(18.8, 1.02, 37.3), Color(0.36, 0.40, 0.42))
	kit.wall(Vector3(16.95, 0, 35.6), Vector3(19.05, 1.1, 38.6), &"metal")
	for i in 4:  # wheelsets waiting on a pair of rails
		wheel.call(Vector3(24.6, 0.46, 45.0 + i * 0.95))
	for x: float in [23.88, 25.28]:
		put.call(Vector3(x - 0.04, 0.05, 44.4), Vector3(x + 0.04, 0.13, 48.6), IRON)
	kit.wall(Vector3(23.6, 0, 44.5), Vector3(25.6, 0.8, 48.3), &"metal")
	# The wheel lathe.
	stand.call(Vector3(23.4, 0.05, 32.2), Vector3(24.4, 0.75, 36.6), Color(0.30, 0.42, 0.38))
	stand.call(Vector3(23.3, 0.75, 32.2), Vector3(24.5, 1.65, 33.2), Color(0.30, 0.42, 0.38))
	stand.call(Vector3(23.5, 0.75, 35.9), Vector3(24.3, 1.35, 36.5), Color(0.30, 0.42, 0.38))
	lining.column(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(23.9, 1.2, 33.2)), 0.36, 0.36, 0.0, 0.18, 18, steel)
	lining.rod(Vector3(23.9, 1.2, 33.3), Vector3(23.9, 1.2, 35.9), 0.07, steel, 8)
	kit.light(Vector3(23.28, 1.25, 32.4), Vector3(23.3, 1.45, 32.7), Color(0.5, 1.0, 0.6), 1.0, 1.4)
	# Racks against the far wall, with boxes and drums on them.
	for z: float in [29.2, 38.6, 41.4]:
		for post: float in [0.0, 2.4]:
			for x: float in [x1 - 0.72, x1 - 0.08]:
				put.call(Vector3(x - 0.03, 0.05, z + post - 0.03), Vector3(x + 0.03, 2.3, z + post + 0.03), Color(0.24, 0.36, 0.46))
		for k in 4:
			var y := 0.35 + k * 0.6
			put.call(Vector3(x1 - 0.74, y - 0.03, z), Vector3(x1 - 0.06, y, z + 2.4), Color(0.50, 0.51, 0.50))
			for i in 5:
				if kit.random.randf() < 0.75:
					var tint: Color = [Color(0.62, 0.48, 0.30), Color(0.24, 0.40, 0.55), Color(0.62, 0.20, 0.14), Color(0.55, 0.56, 0.55)][kit.random.randi() % 4]
					var high := kit.random.randf_range(0.14, 0.42)
					put.call(Vector3(x1 - 0.66, y, z + 0.08 + i * 0.46), Vector3(x1 - 0.16, y + high, z + 0.44 + i * 0.46), tint)
		kit.wall(Vector3(x1 - 0.75, 0, z), Vector3(x1, 2.3, z + 2.4), &"metal")
	# The hoist, on a beam the length of the shop.
	put.call(Vector3(19.9, 5.35, 27.0), Vector3(20.1, 5.65, BACK - 1.0), YELLOW)
	put.call(Vector3(19.6, 4.85, 41.0), Vector3(20.4, 5.35, 41.9), YELLOW)
	for x: float in [19.95, 20.05]:
		lining.rod(Vector3(x, 4.9, 41.45), Vector3(x, 2.6, 41.45), 0.014, SiteKit.paint(IRON), 3)
	put.call(Vector3(19.9, 2.35, 41.38), Vector3(20.1, 2.62, 41.52), Color(0.72, 0.18, 0.12))
	# The foreman's desk, and the crew's table.
	stand.call(Vector3(14.9, 0.74, 29.3), Vector3(15.7, 0.8, 30.9), SiteKit.WOOD, &"wood")
	put.call(Vector3(14.95, 0.05, 29.35), Vector3(15.6, 0.74, 29.85), Color(0.36, 0.42, 0.42))
	put.call(Vector3(15.05, 0.8, 29.9), Vector3(15.35, 0.83, 30.35), WHITE)
	stand.call(Vector3(15.0, 0.72, 50.6), Vector3(17.6, 0.77, 51.6), SiteKit.WOOD, &"wood")
	for z: float in [49.95, 52.0]:
		stand.call(Vector3(15.0, 0.42, z), Vector3(17.6, 0.46, z + 0.3), SiteKit.WOOD, &"wood")
		for x: float in [15.2, 17.3]:
			put.call(Vector3(x, 0.05, z + 0.03), Vector3(x + 0.08, 0.42, z + 0.27), IRON)
	for x: float in [15.2, 17.3]:
		put.call(Vector3(x, 0.05, 50.7), Vector3(x + 0.08, 0.72, 51.5), IRON)
	for i in 3:
		put.call(Vector3(15.5 + i * 0.7, 0.77, 51.0), Vector3(15.58 + i * 0.7, 0.87, 51.08), [TramWay.TEAL, Color(0.72, 0.3, 0.2), WHITE][i])
	kit.spot(Vector3(15.8, 0.05, 50.1), 180.0, &"Sitting_Idle", &"dockworker", Vector2(11.5, 13.5), 0.8, 0, false)
	kit.spot(Vector3(16.8, 0.05, 50.1), 180.0, &"Sitting_Talking", &"dockworker", Vector2(11.5, 13.5), 0.8, 0, false)
	kit.spot(Vector3(16.3, 0.05, 52.15), 0.0, &"Sitting_Idle", &"dockworker", Vector2(20.0, 23.0), 0.6, 0, false)
	kit.spot(Vector3(16.4, 0.05, 37.2), 270.0, &"Fixing_Kneeling", &"dockworker", Vector2(6.5, 17.5), 0.8, 0, false)
	kit.spot(Vector3(22.8, 0.05, 34.4), 270.0, &"Stand", &"dockworker", Vector2(6.5, 17.5), 0.7, 1, false)
	kit.spot(Vector3(16.2, 0.05, 30.1), 90.0, &"Stand", &"dockworker", Vector2(6.0, 20.0), 0.7, 0, false)


# --- Offices and yard ----------------------------------------------------------------------------------------------

static func _offices(kit: SiteKit) -> void:
	const X0 := -41.0
	const X1 := -19.0
	const Z0 := 4.0
	const Z1 := 14.0
	const HIGH := 7.0
	kit.block(Vector3(X0, 0, Z0), Vector3(X1, HIGH, Z1), BRICK, 4, &"stone")
	kit.box(Vector3(X0 - 0.06, 0, Z0 - 0.06), Vector3(X1 + 0.06, 0.55, Z1 + 0.06), SiteKit.CONCRETE)
	kit.box(Vector3(X0 - 0.05, 3.5, Z0 - 0.05), Vector3(X1 + 0.05, 3.72, Z1 + 0.05), SiteKit.PALE)
	kit.box(Vector3(X0 - 0.3, HIGH, Z0 - 0.3), Vector3(X1 + 0.3, HIGH + 0.3, Z1 + 0.3), SiteKit.PALE)
	kit.box(Vector3(X0 + 0.2, HIGH + 0.3, Z0 + 0.2), Vector3(X1 - 0.2, HIGH + 0.34, Z1 - 0.2), Color(0.34, 0.36, 0.37))
	for floor in 2:
		for i in 6:
			var x := X0 + 2.2 + i * 3.52
			if floor == 0 and i == 3:
				continue
			for side: float in [-1.0, 1.0]:
				var z := Z0 - 0.03 if side < 0.0 else Z1 + 0.03
				kit.pane(Vector3(x, 2.05 + floor * 3.4, z), 2.1, 1.5, Vector3(0, 0, side), 0.33)
				kit.box(Vector3(x - 1.2, 1.2 + floor * 3.4, z - 0.09), Vector3(x + 1.2, 1.29 + floor * 3.4, z + 0.09), SiteKit.PALE)
	var door := X0 + 2.2 + 3 * 3.52
	kit.box(Vector3(door - 0.75, 0.1, Z0 - 0.05), Vector3(door + 0.75, 2.45, Z0), TramWay.TEAL)
	kit.pane(Vector3(door, 1.55, Z0 - 0.06), 1.1, 1.3, Vector3.FORWARD, 0.33)
	kit.box(Vector3(door - 1.3, 2.62, Z0 - 1.25), Vector3(door + 1.3, 2.74, Z0), TramWay.TEAL)
	kit.light(Vector3(door - 0.5, 2.58, Z0 - 0.8), Vector3(door + 0.5, 2.62, Z0 - 0.6), Color(1.0, 0.92, 0.78), 0.3, 3.2)
	kit.block(Vector3(door - 1.2, 0, Z0 - 1.1), Vector3(door + 1.2, 0.1, Z0), SiteKit.CONCRETE)
	kit.words("TRAM OFFICE", Vector3(door, 3.08, Z0 - 0.04), 0.36, Color(0.95, 0.89, 0.72), 0.7)
	kit.words("LOST PROPERTY", Vector3(door - 5.2, 3.08, Z0 - 0.04), 0.2, Color(0.95, 0.89, 0.72), 0.0)
	kit.prop(&"bench", Vector3(door + 3.4, 0.04, Z0 - 0.6), 0.0)
	kit.prop(&"bin", Vector3(door + 2.0, 0.04, Z0 - 0.5))
	for i in 4:
		kit.prop(&"bike", Vector3(X0 + 2.4 + i * 0.75, 0.04, Z0 - 1.3), 90.0)
	kit.spot(Vector3(door + 1.7, 0.04, Z0 - 1.6), 20.0, &"Idle_TalkingPhone", &"civilian", Vector2(7.5, 18.0), 0.5, 1, false)
	kit.spot(Vector3(door + 3.0, 0.04, Z0 - 0.65), 0.0, &"Sitting_Idle", &"dockworker", Vector2(6.0, 20.0), 0.45)
	kit.spot(Vector3(door - 1.9, 0.04, Z0 - 1.4), 330.0, &"Idle_FoldArms", &"dockworker", Vector2(5.0, 23.0), 0.4)
	# Path from the pavement, and grass on both sides of it.
	kit.box(Vector3(door - 1.0, 0.03, 0.0), Vector3(door + 1.0, 0.07, Z0 - 1.1), SiteKit.CONCRETE, 13, 4)


static func _yard(kit: SiteKit) -> void:
	var w := kit.site.width * 0.5
	var d := kit.site.depth
	var wall := BRICK
	for run: Array in [[-w, -31.5], [-29.0, -MOUTH], [MOUTH, w]]:
		kit.block(Vector3(run[0], 0, 0.15), Vector3(run[1], 0.9, 0.4), wall, 4, &"stone")
		kit.box(Vector3(run[0], 0.9, 0.1), Vector3(run[1], 0.98, 0.45), SiteKit.PALE)
		kit.fence(Vector3(run[0], 0.95, 0.28), Vector3(run[1], 0.95, 0.28), 0.9, SiteKit.DARK)
	kit.fence(Vector3(-w + 0.1, 0, 0.4), Vector3(-w + 0.1, 0, d - 0.1), 2.2, SiteKit.STEEL, true)
	kit.fence(Vector3(w - 0.1, 0, 0.4), Vector3(w - 0.1, 0, d - 0.1), 2.2, SiteKit.STEEL, true)
	kit.fence(Vector3(-w + 0.1, 0, d - 0.1), Vector3(w - 0.1, 0, d - 0.1), 2.2, SiteKit.STEEL, true)
	for x: float in [-MOUTH + 0.2, MOUTH - 0.2]:
		kit.block(Vector3(x - 0.3, 0, 0.0), Vector3(x + 0.3, 2.3, 0.6), wall, 4, &"stone")
		kit.box(Vector3(x - 0.38, 2.3, -0.08), Vector3(x + 0.38, 2.42, 0.68), SiteKit.PALE)
	kit.words("TRAMS CROSSING", Vector3(MOUTH - 0.2, 1.5, -0.03), 0.09, Color(0.2, 0.1, 0.05))
	# Rails in stacks, sleepers, drums of wire, and a silo of sand for wet days.
	for level in 3:
		for i in 7 - level:
			var x := -40.0 + i * 0.32 + level * 0.16
			var y := 0.18 + level * 0.18
			kit.box(Vector3(x - 0.07, y, 24.0), Vector3(x + 0.07, y + 0.03, 36.0), Color(0.36, 0.25, 0.19))
			kit.box(Vector3(x - 0.015, y + 0.03, 24.0), Vector3(x + 0.015, y + 0.12, 36.0), Color(0.36, 0.25, 0.19))
			kit.box(Vector3(x - 0.035, y + 0.12, 24.0), Vector3(x + 0.035, y + 0.16, 36.0), Color(0.45, 0.33, 0.26))
	for z: float in [25.5, 30.0, 34.5]:
		kit.box(Vector3(-40.3, 0.04, z - 0.1), Vector3(-37.8, 0.18, z + 0.1), SiteKit.WOOD)
	kit.wall(Vector3(-40.2, 0, 24.0), Vector3(-37.9, 0.7, 36.0), &"metal")
	for level in 4:
		for i in 5:
			kit.box(Vector3(-34.5 + i * 0.32, 0.04 + level * 0.18, 24.5), Vector3(-34.25 + i * 0.32, 0.20 + level * 0.18, 27.0), Color(0.34, 0.27, 0.20))
	kit.wall(Vector3(-34.5, 0, 24.5), Vector3(-32.9, 0.8, 27.0), &"wood")
	for x: float in [-34.0, -31.8]:
		kit.prop(&"drum", Vector3(x, 0.04, 31.0), 10.0 * x)
	var silo := Vector3(-19.0, 0, 50.0)
	for leg: Vector3 in [Vector3(-1.1, 0, -1.1), Vector3(1.1, 0, -1.1), Vector3(-1.1, 0, 1.1), Vector3(1.1, 0, 1.1)]:
		kit.rod(silo + leg, silo + leg + Vector3.UP * 3.2, 0.08, SiteKit.STEEL, 6)
		kit.wall(silo + leg - Vector3(0.1, 0, 0.1), silo + leg + Vector3(0.1, 3.0, 0.1), &"metal")
	kit.column(silo + Vector3.UP * 3.0, 1.6, 1.6, 4.6, SiteKit.PALE, 14, 11, false)
	kit.column(silo + Vector3.UP * 2.0, 0.25, 1.6, 1.0, SiteKit.PALE, 14, 11, false)
	kit.words("SAND", silo + Vector3(0, 5.6, -1.64), 0.6, TramWay.TEAL)
	kit.prop(&"skip", Vector3(-24.5, 0.04, 55.0), 0.0)
	kit.prop(&"container", Vector3(-38.0, 0.04, 50.0), 0.0)
	kit.prop(&"container", Vector3(-34.8, 0.04, 50.0), 0.0)
	for i in 2:
		kit.prop(&"pallets", Vector3(-28.5 + i * 1.6, 0.04, 56.0), 6.0 * i)
	# Staff cars beside the workshop.
	for i in 6:
		kit.stripe(31.0 + i * 2.6 - 0.05, 20.0, 31.0 + i * 2.6 + 0.05, 25.0)
	LandfallSites.mast(kit, Vector3(-27.5, 0, 21.0))
	LandfallSites.mast(kit, Vector3(36.0, 0, 30.0))
	kit.lamp(Vector3(16.0, 0.04, 12.0), 90.0)
	kit.spot(Vector3(-32.0, 0.04, 29.3), 130.0, &"Idle_Talking", &"dockworker", Vector2(6.0, 18.0), 0.6, 1, false)
	kit.spot(Vector3(-32.6, 0.04, 28.2), 320.0, &"Idle_FoldArms", &"dockworker", Vector2(6.0, 18.0), 0.6, 1, false)
	kit.spot(Vector3(12.2, 0.04, 19.0), 40.0, &"Stand", &"dockworker", Vector2(4.5, 1.5), 0.6, 0, false)
