class_name CountrySites
extends RefCounted
## Long Acre's airstrip and wind pumps, the works that keep the island going, and the houses on stilts.

const OLD_TARMAC := Color(0.36, 0.36, 0.37)


## Before any house is placed. The plot is level and reserved.
static func plan(map: SkelmarMap, site: WorldMap.Site, _lots: SkelmarLots) -> void:
	match site.kind:
		&"airstrip":
			map.parking.append(site.front * Transform3D(Basis(Vector3.UP, 0.4), Vector3(104, 0.08, 12)))
			map.parking_mix[map.parking.size() - 1] = &"farm"
		&"water_works", &"substation":
			for i in 3:
				map.parking.append(site.front * Transform3D(Basis(Vector3.UP, PI), Vector3(site.width * 0.5 - 4.0 - i * 3.0, 0.08, 6.0)))
				map.parking_mix[map.parking.size() - 1] = &"docks"


static func rooms(_map: WorldMap, _site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	return {}


static func draw(kit: SiteKit) -> void:
	match kit.site.kind:
		&"airstrip": _airstrip(kit)
		&"substation": _substation(kit)
		&"water_tower": _water_tower(kit)
		&"water_works": _water_works(kit)
		&"wind_pump": _wind_pump(kit)
		&"stilts": Saltmarsh.stilts(kit)


## Twenty years without a flight: grass in the joints, faded paint, a hangar somebody still uses and a machine nobody has finished.
static func _airstrip(kit: SiteKit) -> void:
	var r := kit.random
	for i in 10:  # slabs laid one after another, none quite like its neighbour
		var x := -146.0 + i * 29.2
		var tone := r.randf_range(0.86, 1.1)
		kit.paving(x + 0.06, 32.0, x + 29.14, 54.0, OLD_TARMAC * tone, 12, 0.06, 1.0)
	for i in 11:
		kit.stripe(-132.0 + i * 26.0, 42.7, -120.0 + i * 26.0, 43.3, Color(0.74, 0.73, 0.68), 0.075)
	for side: float in [-1.0, 1.0]:
		for k in 6:
			kit.stripe(side * 138.0 - 5.0, 34.4 + k * 3.2, side * 138.0 + 5.0, 35.9 + k * 3.2, Color(0.74, 0.73, 0.68), 0.075)
	kit.words("09", Vector3(-124.0, 0.09, 43.0), 1.0, Color(0.74, 0.73, 0.68))
	kit.paving(60.0, 26.5, 84.0, 32.0, OLD_TARMAC * 0.95, 12, 0.05, 1.0)
	kit.paving(84.0, 14.0, 140.0, 32.0, OLD_TARMAC * 0.95, 12, 0.05, 1.0)
	kit.paving(84.0, -0.5, 92.0, 14.0, OLD_TARMAC, 12, 0.05, 1.0)
	kit.paving(-16.0, 12.0, 26.0, 32.0, OLD_TARMAC * 0.9, 12, 0.05, 1.0)  # where the club's own machine stands, see AcreHangar.CLUB
	_hangar(kit)
	_plane(kit, Vector3(-5.0, 0.05, 20.0), 25.0)  # not at the east end: the race of the old runway turns off there
	# The tower: a hut on legs with glass all round.
	kit.block(Vector3(44, 0, 18), Vector3(50, 5.4, 24), Color(0.78, 0.74, 0.64))
	kit.box(Vector3(43.2, 5.4, 17.2), Vector3(50.8, 5.7, 24.8), SiteKit.DARK)
	for side: Array in [[Vector3(47, 6.7, 17.9), Vector3.FORWARD], [Vector3(47, 6.7, 24.1), Vector3.BACK], [Vector3(43.9, 6.7, 21), Vector3.LEFT], [Vector3(50.1, 6.7, 21), Vector3.RIGHT]]:
		kit.pane(side[0], 5.6, 1.9, side[1], 0.33)
	kit.wall(Vector3(44, 5.4, 18), Vector3(50, 8.2, 24))
	kit.box(Vector3(43.2, 7.7, 17.2), Vector3(50.8, 8.0, 24.8), Color(0.45, 0.24, 0.18), 9)
	kit.box(Vector3(46.4, 0, 17.94), Vector3(47.5, 2.1, 18.0), Color(0.22, 0.32, 0.33))
	kit.words("LONG ACRE FLYING CLUB", Vector3(47.0, 4.4, 17.9), 0.36, Color(0.26, 0.24, 0.20))
	kit.rod(Vector3(47, 8, 21), Vector3(47, 13, 21), 0.04, SiteKit.STEEL)
	# Windsock, faded.
	var pole := Vector3(30, 0, 28)
	kit.column(pole, 0.08, 0.05, 6.5, SiteKit.PALE, 6)
	for i in 4:
		var x := i * 0.62
		kit.parts.solid.column(kit.xf * Transform3D(Basis(Vector3.BACK, -PI * 0.5 - 0.14), pole + Vector3(x, 6.3 - i * 0.09, 0)), 0.34 - i * 0.05, 0.3 - i * 0.05, 0.0, 0.62, 8,
			SiteKit.paint(Color(0.80, 0.40, 0.22) if i % 2 == 0 else SiteKit.PALE), true)
	for i in 5:
		kit.prop(&"drum", Vector3(58.5 - (i % 3) * 0.8, 0.05, 12.0 + (i / 3) * 0.8), i * 40.0)
	kit.prop(&"pallets", Vector3(57.5, 0.05, 16.5), 12.0)
	kit.prop(&"skip", Vector3(-13.5, 0.05, 17.0), 80.0)
	for i in 26:  # weeds in the joints
		kit.prop(&"tuft", Vector3(-146.0 + r.randi_range(0, 10) * 29.2, 0.0, r.randf_range(32.5, 53.5)), r.randf() * 360.0, r.randf_range(0.7, 1.3))
	kit.fence(Vector3(-149, 0, 1.0), Vector3(82, 0, 1.0), 1.15, SiteKit.WOOD)
	kit.fence(Vector3(94, 0, 1.0), Vector3(149, 0, 1.0), 1.15, SiteKit.WOOD)
	LandfallSites.sign_board(kit, Vector3(98.0, 0, 3.0), "AIRSTRIP CLOSED", "NO LANDING")
	kit.lamp(Vector3(80.0, 0.0, 3.6), 0.0)
	kit.spot(Vector3(-8.0, 0.05, 17.5), 160.0, &"Fixing_Kneeling", &"dockworker", Vector2(10.0, 18.5), 0.8)
	kit.spot(Vector3(70.5, 0.05, 4.6), 0.0, &"Idle_FoldArms", &"dockworker", Vector2(9.0, 19.0), 0.6, 0, false)


## A round tin roof. The side to the road is boarded up but for a small door; AcreHangar hangs the big ones on the side to the runway.
static func _hangar(kit: SiteKit) -> void:
	var x0 := AcreHangar.HALL.position.x
	var z0 := AcreHangar.HALL.position.y
	var wide := AcreHangar.HALL.size.x
	var deep := AcreHangar.HALL.size.y
	var last := Vector3.ZERO
	var tin := SiteKit.paint(Color(0.68, 0.65, 0.55), 8)
	var solid := kit.parts.solid
	var sky := Vector2(3, 1)
	var dim := Vector2(3, 0.5)  # inside
	for i in 17:
		var a := PI * i / 16.0
		var p := Vector3(x0 + wide * 0.5 - cos(a) * wide * 0.5, 0.6 + sin(a) * (AcreHangar.HIGH - 0.6), 0)
		if i > 0:
			var from := last + Vector3(0, 0, z0)
			var to := p + Vector3(0, 0, z0)
			var back := Vector3(0, 0, deep)
			solid.quad(kit.xf * from, kit.xf * to, kit.xf * (to + back), kit.xf * (from + back), tin, sky, sky, sky, sky)
			solid.quad(kit.xf * (from + back), kit.xf * (to + back), kit.xf * to, kit.xf * from, tin, dim, dim, dim, dim)
			for face: Array in [[z0, sky], [z0 + 0.06, dim]]:  # the boarded side, seen from the road and from inside
				var low_a := Vector3(from.x, 0, face[0])
				var low_b := Vector3(to.x, 0, face[0])
				var high_a := Vector3(from.x, from.y, face[0])
				var high_b := Vector3(to.x, to.y, face[0])
				if AcreHangar.DOOR > from.x and AcreHangar.DOOR < to.x:  # the small door
					low_a.y = 2.2
					low_b.y = 2.2
				if face[1] == sky:
					solid.quad(kit.xf * low_b, kit.xf * low_a, kit.xf * high_a, kit.xf * high_b, tin, sky, sky, sky, sky)
				else:
					solid.quad(kit.xf * low_a, kit.xf * low_b, kit.xf * high_b, kit.xf * high_a, tin, dim, dim, dim, dim)
			var foot := 2.2 if AcreHangar.DOOR > from.x and AcreHangar.DOOR < to.x else 0.0
			kit.wall(Vector3(from.x, foot, z0), Vector3(to.x, maxf(from.y, to.y), z0 + 0.12), &"metal")
			var middle := (from + to) * 0.5 + back * 0.5
			var run := to - from
			kit.parts.boxes.append([kit.xf * Transform3D(Basis(Vector3.BACK, atan2(run.y, run.x)), middle), Vector3(run.length(), 0.15, deep), &"metal"])
		last = p
	kit.paving(x0, z0 - 0.5, x0 + wide, z0 + deep, SiteKit.CONCRETE, 11, 0.07)
	for side: float in [0.0, 1.0]:
		var x := x0 + side * wide
		kit.block(Vector3(x - 0.12, 0, z0), Vector3(x + 0.12, 0.7, z0 + deep), SiteKit.CONCRETE)
	kit.block(Vector3(x0 + 1.0, 0.07, z0 + 0.4), Vector3(x0 + 7.0, 1.0, z0 + 1.3), SiteKit.WOOD, 11, &"wood")
	kit.prop(&"drum", Vector3(x0 + wide - 1.4, 0.07, z0 + 1.2))
	kit.prop(&"crate", Vector3(x0 + wide - 2.8, 0.07, z0 + 1.3), 12.0)
	for z: float in [7.0, 14.0]:
		kit.light(Vector3(x0 + wide * 0.5 - 3.0, AcreHangar.HIGH - 0.5, z0 + z), Vector3(x0 + wide * 0.5 + 3.0, AcreHangar.HIGH - 0.4, z0 + z + 0.3), Color(1.0, 0.92, 0.75), 0.4, 3.0)


## A small high-winged machine of nobody's make, one wheel up on blocks.
static func _plane(kit: SiteKit, at: Vector3, degrees: float) -> void:
	var own := Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), at)
	var xf := kit.xf * own
	var solid := kit.parts.solid
	var white := SiteKit.paint(Color(0.84, 0.82, 0.74))
	var red := SiteKit.paint(Color(0.58, 0.20, 0.15))
	var dark := SiteKit.paint(SiteKit.DARK)
	var lying := Basis(Vector3.RIGHT, PI * 0.5)
	solid.column(xf * Transform3D(lying, Vector3(0, 1.45, -2.4)), 0.42, 0.62, 0.0, 1.2, 10, red, true)
	solid.column(xf * Transform3D(lying, Vector3(0, 1.45, -1.2)), 0.62, 0.60, 0.0, 2.2, 10, white, true)
	solid.column(xf * Transform3D(lying, Vector3(0, 1.45, 1.0)), 0.60, 0.14, 0.0, 4.2, 10, white, true)
	solid.box(xf, Vector3(-0.5, 1.8, -0.9), Vector3(0.5, 2.5, 0.8), dark)
	solid.box(xf, Vector3(-5.2, 2.5, -0.85), Vector3(5.2, 2.64, 0.65), white)
	for side: float in [-1.0, 1.0]:
		solid.box(xf, Vector3(side * 5.2 - 0.5, 2.49, -0.86), Vector3(side * 5.2 + 0.5, 2.65, 0.66), red)
		solid.rod(xf * Vector3(side * 0.5, 1.1, 0), xf * Vector3(side * 2.9, 2.5, 0), 0.04, white, 5)
		solid.rod(xf * Vector3(side * 0.4, 1.0, -0.7), xf * Vector3(side * 1.1, 0.35, -0.7), 0.05, dark, 5)
		solid.column(xf * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(side * 1.1 + 0.08, 0.3, -0.7)), 0.28, 0.28, 0.0, 0.16, 10, dark, true)
	solid.box(xf, Vector3(-1.5, 1.6, 4.3), Vector3(1.5, 1.68, 5.1), white)
	solid.box(xf, Vector3(-0.05, 1.6, 4.2), Vector3(0.05, 2.9, 5.2), red)
	solid.box(xf, Vector3(-0.09, 0.5, -2.48), Vector3(0.09, 2.4, -2.42), dark)
	solid.rod(xf * Vector3(0, 1.2, 4.7), xf * Vector3(0, 0.1, 4.9), 0.04, dark, 4)
	kit.parts.boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3(0, 1.2, 1.2)), Vector3(1.3, 2.4, 7.6), &"metal"])
	kit.parts.boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3(0, 2.57, -0.1)), Vector3(10.6, 0.2, 1.6), &"metal"])


static func _yard(kit: SiteKit, gate := 4.0) -> void:
	var w := kit.site.width * 0.5
	var d := kit.site.depth
	kit.fence(Vector3(-w, 0, d), Vector3(w, 0, d), 2.3, SiteKit.STEEL, true)
	kit.fence(Vector3(-w, 0, 0.4), Vector3(-w, 0, d), 2.3, SiteKit.STEEL, true)
	kit.fence(Vector3(w, 0, 0.4), Vector3(w, 0, d), 2.3, SiteKit.STEEL, true)
	kit.fence(Vector3(-w, 0, 0.3), Vector3(w - 9.0 - gate, 0, 0.3), 2.3, SiteKit.STEEL, true)
	kit.fence(Vector3(w - 9.0 + gate, 0, 0.3), Vector3(w, 0, 0.3), 2.3, SiteKit.STEEL, true)


static func _substation(kit: SiteKit) -> void:
	var w := kit.site.width * 0.5
	var d := kit.site.depth
	kit.paving(-w, 0, w, d, Color(0.52, 0.52, 0.50), 14)
	_yard(kit)
	var grey := Color(0.52, 0.57, 0.56)
	for i in 3:  # transformers between fire walls
		var x := -w + 7.0 + i * 9.0
		kit.block(Vector3(x - 2.0, 0.3, 12.0), Vector3(x + 2.0, 3.0, 15.4), grey, 11, &"metal")
		kit.block(Vector3(x - 2.4, 0, 11.5), Vector3(x + 2.4, 0.3, 15.9), SiteKit.CONCRETE)
		for k in 7:
			kit.box(Vector3(x - 1.7 + k * 0.52, 0.7, 15.4), Vector3(x - 1.5 + k * 0.52, 2.7, 16.3), grey * 0.85)
		for k in 3:
			var foot := Vector3(x - 1.2 + k * 1.2, 3.0, 13.4)
			for ring in 5:
				kit.column(foot + Vector3.UP * ring * 0.2, 0.16, 0.08, 0.18, Color(0.42, 0.24, 0.17), 8, 11, false)
			kit.rod(foot + Vector3.UP, Vector3(foot.x, 6.6, 20.0), 0.02, SiteKit.DARK, 3)
		kit.block(Vector3(x + 4.2, 0, 10.6), Vector3(x + 4.6, 4.2, 17.0), SiteKit.CONCRETE)
	for z: float in [20.0, 26.0]:  # bus bars on frames
		for x: float in [-w + 3.0, -w + 15.5, -w + 28.0]:
			kit.block(Vector3(x - 0.12, 0, z - 0.12), Vector3(x + 0.12, 7.0, z + 0.12), SiteKit.STEEL, 11, &"metal")
		kit.box(Vector3(-w + 2.6, 6.7, z - 0.18), Vector3(-w + 28.4, 7.05, z + 0.18), SiteKit.STEEL)
		for k in 9:
			var x := -w + 4.5 + k * 2.9
			kit.column(Vector3(x, 5.7, z), 0.12, 0.09, 1.0, Color(0.42, 0.24, 0.17), 7, 11, false)
	for k in 9:
		kit.rod(Vector3(-w + 4.5 + k * 2.9, 5.7, 20.0), Vector3(-w + 4.5 + k * 2.9, 5.7, 26.0), 0.03, SiteKit.DARK, 4)
	kit.block(Vector3(w - 12.0, 0, 18.0), Vector3(w - 3.0, 3.2, 27.0), Color(0.66, 0.60, 0.48), 4)
	kit.box(Vector3(w - 12.4, 3.2, 17.6), Vector3(w - 2.6, 3.45, 27.4), SiteKit.DARK)
	kit.box(Vector3(w - 8.4, 0.05, 17.94), Vector3(w - 7.2, 2.2, 18.0), Color(0.20, 0.32, 0.34))
	kit.words("DANGER  HIGH VOLTAGE", Vector3(-4.0, 1.5, 0.2), 0.3, Color(0.92, 0.72, 0.16), 0.0)
	kit.words("GLASSBACK POWER", Vector3(w - 7.5, 2.75, 17.9), 0.34, SiteKit.PALE)
	kit.lamp(Vector3(w - 12.5, 0.04, 9.0), 180.0)
	kit.spot(Vector3(w - 9.0, 0.05, 15.0), 200.0, &"Idle_FoldArms", &"dockworker", Vector2(7.0, 17.0), 0.7, 1, false)


static func _water_tower(kit: SiteKit) -> void:
	var middle := Vector3(0, 0, 11.0)
	kit.paving(-5.5, 5.5, 5.5, 16.5, SiteKit.CONCRETE)
	var stone := Color(0.78, 0.72, 0.60)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var foot := middle + Vector3(cos(a), 0, sin(a)) * 4.2
		kit.block(foot - Vector3(0.45, 0, 0.45), foot + Vector3(0.45, 15.0, 0.45), stone, 11)
	for y: float in [5.0, 10.0]:
		for i in 8:
			var a := TAU * (i + 0.5) / 8.0
			var b := TAU * (i + 1.5) / 8.0
			kit.rod(middle + Vector3(cos(a) * 4.2, y, sin(a) * 4.2), middle + Vector3(cos(b) * 4.2, y, sin(b) * 4.2), 0.22, stone, 6)
	kit.column(middle, 0.7, 0.7, 15.0, Color(0.70, 0.66, 0.56), 10)
	kit.column(middle + Vector3.UP * 14.6, 4.6, 6.2, 2.0, stone, 32)
	kit.column(middle + Vector3.UP * 16.6, 6.2, 6.2, 4.6, stone, 32)
	kit.column(middle + Vector3.UP * 21.2, 6.6, 0.5, 2.4, Color(0.40, 0.45, 0.46), 32, 7)
	for i in 10:  # small windows round the tank
		var a := TAU * i / 10.0
		var out := Vector3(cos(a), 0, sin(a))
		kit.rod(middle + out * 6.16 + Vector3.UP * 18.4, middle + out * 6.16 + Vector3.UP * 19.6, 0.22, SiteKit.DARK, 4)
	kit.words("LONG ACRE", middle + Vector3(0, 17.4, -6.5), 1.0, Color(0.30, 0.28, 0.24))
	kit.box(Vector3(-0.5, 0.04, 10.24), Vector3(0.5, 2.1, 10.32), SiteKit.DARK)
	kit.fence(Vector3(-10, 0, 1), Vector3(-2, 0, 1), 1.2)
	kit.fence(Vector3(2, 0, 1), Vector3(10, 0, 1), 1.2)


static func _water_works(kit: SiteKit) -> void:
	var w := kit.site.width * 0.5
	var d := kit.site.depth
	kit.paving(-w, 0, w, 12.0, Color(0.36, 0.36, 0.37), 12)
	_yard(kit)
	var water := Color(0.10, 0.22, 0.20)
	for i in 3:  # round settling tanks with a bridge that sweeps them
		var at := Vector3(-w + 11.0 + i * 19.0, 0, 25.0)
		for ring in 24:
			var a := TAU * ring / 24.0
			var turn := Transform3D(Basis(Vector3.UP, -a), at)
			kit.parts.solid.box(kit.xf * turn, Vector3(7.9, 0, -1.08), Vector3(8.3, 1.3, 1.08), SiteKit.paint(SiteKit.CONCRETE), 63 - 8, 2.0)
			if ring % 2 == 0:
				kit.parts.boxes.append([kit.xf * turn * Transform3D(Basis.IDENTITY, Vector3(8.1, 0.65, 0)), Vector3(0.45, 1.3, 4.4), &"stone"])
		kit.column(at, 7.95, 7.95, 0.85, water if i < 2 else Color(0.20, 0.20, 0.14), 24, 11, false)
		kit.wall(at + Vector3(-5.6, 0, -5.6), at + Vector3(5.6, 0.85, 5.6))
		kit.column(at, 0.5, 0.5, 1.7, SiteKit.STEEL, 8)
		var out := Vector3(cos(i * 1.9 + 0.4), 0, sin(i * 1.9 + 0.4))
		for side: float in [-0.35, 0.35]:
			var off := out.cross(Vector3.UP) * side
			kit.rod(at + off + Vector3.UP * 1.6, at + off + out * 8.2 + Vector3.UP * 1.6, 0.07, SiteKit.STEEL, 4)
			kit.rod(at + off + Vector3.UP * 2.5, at + off + out * 8.2 + Vector3.UP * 2.5, 0.025, SiteKit.PALE, 3)
	kit.block(Vector3(w - 17.0, 0, 20.0), Vector3(w - 4.0, 5.0, 34.0), Color(1, 1, 1), 4)
	kit.box(Vector3(w - 17.4, 5.0, 19.6), Vector3(w - 3.6, 5.4, 34.4), Color(0.86, 0.84, 0.78))
	for i in 3:
		kit.pane(Vector3(w - 14.6 + i * 4.1, 2.9, 19.96), 2.2, 2.6, Vector3.FORWARD, 1.0)
	kit.box(Vector3(w - 11.0, 0.05, 19.94), Vector3(w - 9.8, 2.2, 20.0), Color(0.20, 0.32, 0.34))
	kit.words("SKELMAR WATER", Vector3(w - 10.5, 4.55, 19.9), 0.5, Color(0.20, 0.28, 0.30))
	kit.prop(&"pipes", Vector3(-w + 5.0, 0.05, 6.5), 90.0)
	kit.prop(&"skip", Vector3(-w + 12.0, 0.05, 5.0), 0.0)
	kit.lamp(Vector3(w - 18.0, 0.04, 13.0), 180.0)
	kit.lamp(Vector3(-6.0, 0.04, 13.0), 180.0)
	kit.spot(Vector3(w - 13.0, 0.05, 17.0), 160.0, &"Idle_Talking", &"dockworker", Vector2(6.5, 17.5), 0.7, 1, false)
	kit.spot(Vector3(-w + 20.5, 0.05, 13.8), 20.0, &"Idle_FoldArms", &"dockworker", Vector2(7.0, 16.0), 0.6, 1, false)
	if d > 40.0:
		for i in 9:
			kit.prop(&"shrub", Vector3(-w + 4.0 + i * 7.5, 0.0, d - 1.6), i * 50.0, 1.1)


## Water for the cattle: a lattice mast, a wheel that turns and a trough.
static func _wind_pump(kit: SiteKit) -> void:
	var at := Vector3(0, 0, 8.0)
	var steel := Color(0.48, 0.50, 0.49)
	for turn in 4:
		var spin := Transform3D(Basis(Vector3.UP, turn * PI * 0.5), at)
		kit.rod(spin * Vector3(1.4, -0.3, 1.4), spin * Vector3(0.18, 9.6, 0.18), 0.055, steel, 4)
		for i in 4:
			var y0 := i * 2.3
			var y1 := y0 + 2.3
			var a := lerpf(1.4, 0.18, y0 / 9.6)
			var b := lerpf(1.4, 0.18, y1 / 9.6)
			kit.rod(spin * Vector3(-a, y0, a), spin * Vector3(b, y1, b), 0.022, steel, 3)
			kit.rod(spin * Vector3(a, y0, a), spin * Vector3(-b, y1, b), 0.022, steel, 3)
	kit.wall(at + Vector3(-1.2, 0, -1.2), at + Vector3(1.2, 3.0, 1.2), &"metal")
	var facing := Basis(Vector3.UP, kit.random.randf_range(-0.7, 0.7))
	var hub := at + Vector3(0, 9.9, 0)
	kit.rod(hub + facing * Vector3(0, 0, -0.7), hub + facing * Vector3(0, 0, 2.6), 0.06, steel, 5)
	var tail := kit.xf * Transform3D(facing, hub)
	kit.parts.solid.box(tail, Vector3(-0.02, -0.45, 1.9), Vector3(0.02, 0.45, 3.1), SiteKit.paint(Color(0.62, 0.26, 0.18), 8))
	kit.parts.movers.append([&"rotor", kit.xf * Transform3D(facing, hub + facing * Vector3(0, 0, -0.75))])
	kit.rod(at + Vector3(0, 0, 0), hub, 0.03, steel, 4)
	kit.column(at + Vector3(4.2, 0, 1.0), 1.7, 1.7, 1.7, Color(0.58, 0.60, 0.58), 14, 8)
	kit.block(at + Vector3(-5.6, 0, -0.5), at + Vector3(-2.6, 0.55, 0.5), SiteKit.CONCRETE)
	kit.box(at + Vector3(-5.45, 0.5, -0.36), at + Vector3(-2.75, 0.56, 0.36), Color(0.10, 0.18, 0.18))
