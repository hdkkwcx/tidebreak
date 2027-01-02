class_name TarrowCustoms
extends PortKit
## The customs house by the west gate: basalt and pale stone, built to be obeyed. A hall with a long counter, and behind it, through a door of bars,
## the store where everything lies that somebody hoped nobody would look for. The front of its plot faces south.

const PLACE := &"tarrow_customs"
const STORE := &"tarrow_store"
const F := 1.0
const HALL := Rect2(-11.0, 9.0, 22.0, 14.4)
const HALL_TALL := 9.4
const BACK := Rect2(-25.0, 24.2, 50.0, 13.6)  # the store
const BACK_TALL := 5.2
const HOUSE := Rect2(-27.0, 8.0, 54.0, 31.0)
const EAVES := 12.6
const GATE := Vector3(7.6, F, 23.8)  # the middle of the barred door
const GATE_WIDE := 1.5
const GATE_TALL := 2.5
const YARD_DOOR := Vector3(-18.0, F, 39.0)  # shutters to the yard at the back
const COUNTER_Z := 17.0
const RED := Color(0.46, 0.13, 0.11)


static func rooms(site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	return {
		PLACE: SiteKit.describe(site, Vector3(HALL.position.x, F, HALL.position.y), Vector3(HALL.end.x, F + HALL_TALL, HALL.end.y), Vector3(0, F, 8.0), Vector3(-1.5, F, COUNTER_Z - 0.85), 180.0, Vector3(-1.5, F, COUNTER_Z + 1.3), 0.0),
		STORE: SiteKit.describe(site, Vector3(BACK.position.x, F, BACK.position.y), Vector3(BACK.end.x, F + BACK_TALL, BACK.end.y), GATE, Vector3(0, F, 30.0), 180.0, Vector3(0, F, 32.0), 0.0),
	}


## Marked places for what may happen here later, in the world: where the barred door hangs and where to stand before it, the shutters at the back from
## outside, crates worth the trouble, the strong-box, and where a guard would stand.
static func spots(site: WorldMap.Site) -> Dictionary[StringName, Transform3D]:
	var out: Dictionary[StringName, Transform3D] = {}
	var put := func(name: StringName, at: Vector3, degrees: float) -> void:
		out[name] = site.front * Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), at)
	put.call(&"store_door", GATE, 180.0)
	put.call(&"before_the_door", GATE + Vector3(0, 0, -1.1), 180.0)
	put.call(&"yard", Vector3(YARD_DOOR.x, 0.06, YARD_DOOR.z + 5.0), 0.0)
	put.call(&"yard_inside", YARD_DOOR + Vector3(0, 0, -2.6), 180.0)
	put.call(&"crate_1", Vector3(-9.5, F, 31.0), 90.0)
	put.call(&"crate_2", Vector3(3.4, F, 31.0), 90.0)
	put.call(&"crate_3", Vector3(15.6, F, 31.0), 90.0)
	put.call(&"crate_4", Vector3(-21.0, F, 26.9), 0.0)
	put.call(&"strong_box", Vector3(23.0, F, 34.4), -90.0)
	put.call(&"guard_hall", Vector3(9.8, F, 20.4), 45.0)
	put.call(&"guard_store", Vector3(9.0, F, 28.4), 0.0)
	return out


static func outline(_map: WorldMap, site: WorldMap.Site) -> void:
	var stone := Color(0.60, 0.56, 0.50)
	CivicKit.far_mass(site, Vector3(HOUSE.position.x, 0, HOUSE.position.y), Vector3(HOUSE.end.x, EAVES, HOUSE.end.y), stone, 5.0, 4.4, 0.4)
	CivicKit.far_hip(site, HOUSE.position.x, HOUSE.end.x, HOUSE.position.y, HOUSE.end.y, EAVES, 0.5, Color(0.22, 0.25, 0.27))
	far_box(site, Vector3(-9.6, F, 3.4), Vector3(9.6, EAVES + 1.0, 8.0), Color(0.68, 0.64, 0.56))


func draw() -> void:
	_grounds()
	_walls()
	_portico()
	_roof()
	into_room()
	_hall()
	leave_room(PLACE, Vector3(HALL.position.x, F, HALL.position.y), Vector3(HALL.end.x, F + HALL_TALL, HALL.end.y))
	_parts.rooms[-1].merge({"dim": 0.7, "fill": 0.8})
	into_room()
	_store()
	leave_room(STORE, Vector3(BACK.position.x, F, BACK.position.y), Vector3(BACK.end.x, F + BACK_TALL, BACK.end.y))
	_parts.rooms[-1].merge({"dim": 0.6, "fill": 0.45})
	_people()


func _grounds() -> void:
	kit.paving(-32.0, 0.0, 32.0, 44.0, Color(1.32, 1.28, 1.2), 13, 0.06)
	for side: float in [-1.0, 1.0]:
		civic.flag(Vector3(side * 14.0, 0.06, 3.0), 13.0, [Color(0.13, 0.36, 0.33), Color(0.93, 0.90, 0.80), Color(0.13, 0.36, 0.33)] if side < 0.0 else [RED, Color(0.92, 0.88, 0.78), RED])
		standard(Vector3(side * 11.4, 0.06, 2.0), 4.2)
		standard(Vector3(side * 26.0, 0.06, 3.0), 4.2)
		bed(minf(side * 16.0, side * 25.0), 5.2, maxf(side * 16.0, side * 25.0), 6.8, 0.06)
		kit.prop(&"bench", Vector3(side * 20.5, 0.06, 4.3), 0.0)
		for x: float in [4.0, 8.0]:
			uplight(Vector3(side * x, F, 3.0), Vector3(side * x, 10.0, 5.6))
		uplight(Vector3(side * 21.0, 0.1, 4.6), Vector3(side * 20.0, 11.0, 8.4))
	civic.notice(Vector3(13.0, 0.06, 1.4), 0.0, "CUSTOMS", ["Anything to declare", "is best declared", "before we ask"])


func _walls() -> void:
	var x0 := HOUSE.position.x
	var x1 := HOUSE.end.x
	var z0 := HOUSE.position.y
	var z1 := HOUSE.end.y
	# The two solid ends, the wall between hall and store, the roof of the store with offices over it.
	for side: float in [-1.0, 1.0]:
		var a := minf(side * 11.0, side * 27.0)
		var b := maxf(side * 11.0, side * 27.0)
		kit.block(Vector3(a, 0, z0), Vector3(b, EAVES, 23.4), ASHLAR, 13, &"stone")
		for i in 3:
			for level: Array in [[2.4, 3.0], [7.6, 2.6]]:
				var x: float = side * (14.0 + i * 5.0)
				var sill := Vector3(x, level[0], z0 - 0.04)
				_window(sill, Vector3.FORWARD, 1.0, level[1], level[0] < 5.0)
		for level: Array in [[2.4, 2.2], [7.6, 2.6]]:
			for z: float in [12.0, 17.0, 29.0, 34.0]:
				_window(Vector3(side * 27.04, level[0], z), Vector3(side, 0, 0), 1.0, level[1], level[0] < 5.0)
	kit.block(Vector3(x0, F + BACK_TALL + 0.2, 23.4), Vector3(x1, EAVES, z1), ASHLAR, 13, &"stone")
	civic.wall_run(Vector3(x0, 0, z1 - 1.2), Vector3(x1, 0, z1 - 1.2), 1.2, F + BACK_TALL + 0.2, [[YARD_DOOR.x - 1.7 - x0, YARD_DOOR.x + 1.7 - x0, 0.0, F + 3.2]], ASHLAR, 13)
	for x: float in [x0, x1 - 2.0]:
		kit.block(Vector3(x, 0, 23.4), Vector3(x + 2.0, F + BACK_TALL + 0.2, z1 - 1.2), ASHLAR, 13, &"stone")
	civic.wall_run(Vector3(-25.0, 0, 23.4), Vector3(25.0, 0, 23.4), 0.8, F + BACK_TALL + 0.2, [[25.0 + GATE.x - GATE_WIDE * 0.5, 25.0 + GATE.x + GATE_WIDE * 0.5, 0.0, F + GATE_TALL]], PALE)
	kit.block(Vector3(-11.0, F + BACK_TALL, 23.38), Vector3(11.0, EAVES, 23.42), PALE)
	# The front of the hall: a great door between two tall windows.
	civic.wall_run(Vector3(-11.0, 0, z0), Vector3(11.0, 0, z0), 1.0, EAVES, [[2.4, 5.0, F + 1.0, 8.6], [9.4, 12.6, 0.0, F + 3.6], [17.0, 19.6, F + 1.0, 8.6]], ASHLAR, 13)
	for x: float in [-7.3, 7.3]:
		panes(Vector3(x + 1.3, F + 1.0, z0 + 0.4), Vector3(x - 1.3, F + 1.0, z0 + 0.4), 6.6, 3, 6)
	kit.box(Vector3(-2.1, F + 3.6, z0 - 0.2), Vector3(2.1, F + 4.2, z0 + 0.1), TRIM)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(minf(side * 1.6, side * 2.0), F, z0 - 0.14), Vector3(maxf(side * 1.6, side * 2.0), F + 3.6, z0 + 0.1), TRIM)
	# A basalt foot all round, rough and as high as a man, and a belt above the lower floor.
	for run: Array in [[x0 - 0.16, z0 - 0.16, -11.0, z0], [11.0, z0 - 0.16, x1 + 0.16, z0], [x0 - 0.16, z0, x0, z1], [x1, z0, x1 + 0.16, z1], [x0 - 0.16, z1, YARD_DOOR.x - 1.9, z1 + 0.16], [YARD_DOOR.x + 1.9, z1, x1 + 0.16, z1 + 0.16]]:
		kit.box(Vector3(run[0], -0.2, run[1]), Vector3(run[2], 1.8, run[3]), BASALT, 16, 63 - 8)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(minf(side * 11.0, side * 27.2), 1.8, z0 - 0.2), Vector3(maxf(side * 11.0, side * 27.2), 1.95, z0), TRIM)
		kit.box(Vector3(minf(side * 11.0, side * 27.2), 6.5, z0 - 0.2), Vector3(maxf(side * 11.0, side * 27.2), 6.8, z0), TRIM)
		for z: float in [z0, z1]:  # corner stones
			for k in 13:
				var long := 0.9 if k % 2 else 0.6
				var y := 1.95 + k * 0.8
				kit.box(Vector3(minf(side * 27.1, side * (27.1 - long)), y, z - 0.1 if z == z0 else z - long), Vector3(maxf(side * 27.1, side * (27.1 - long)), y + 0.74, z + long if z == z0 else z + 0.1), BASALT, 16)
	kit.box(Vector3(x0 - 0.5, EAVES - 0.5, z0 - 0.5), Vector3(x1 + 0.5, EAVES, z1 + 0.5), TRIM)
	# The shutters to the yard, and a ramp for barrows.
	var half := 1.7
	for i in 16:
		kit.box(Vector3(YARD_DOOR.x - half, F + i * 0.2, z1 - 0.75), Vector3(YARD_DOOR.x + half, F + 0.185 + i * 0.2, z1 - 0.65), Color(0.30, 0.34, 0.34))
	kit.wall(Vector3(YARD_DOOR.x - half, 0, z1 - 0.8), Vector3(YARD_DOOR.x + half, F + 3.2, z1 - 0.6), &"metal")
	civic.slope(YARD_DOOR.x - 2.2, YARD_DOOR.x + 2.2, z1, z1 + 4.4, F, 0.06)
	kit.box(Vector3(YARD_DOOR.x - 1.9, 0, z1 - 0.65), Vector3(YARD_DOOR.x + 1.9, F, z1), BASALT, 16)
	kit.light(Vector3(YARD_DOOR.x - 0.3, F + 3.5, z1 + 0.02), Vector3(YARD_DOOR.x + 0.3, F + 3.62, z1 + 0.14), LIGHT, 0.4, 4.0)
	_parts.lamps.append(kit.site.front * Transform3D(Basis.IDENTITY, Vector3(YARD_DOOR.x, F + 3.5 - 6.1, z1 + 2.0)))
	kit.words("NOTHING LEAVES WITHOUT A PAPER", Vector3(YARD_DOOR.x, F + 3.95, z1 + 0.03), 0.26, GOLD, 0.6, 180.0)


## A window in the front with a frame of pale stone, barred on the lower floor.
func _window(sill: Vector3, out: Vector3, half: float, high: float, barred: bool) -> void:
	var x := Vector3.UP.cross(out)
	panes(sill - x * half + out * 0.02, sill + x * half + out * 0.02, high, 2, 3, 1.2, IRONWORK, false)
	for s: float in [-1.0, 1.0]:
		var post := sill + x * s * (half + 0.16)
		kit.box(post - x.abs() * 0.16 - out.abs() * 0.16, post + x.abs() * 0.16 + out.abs() * 0.16 + Vector3.UP * high, TRIM)
	kit.box(sill - x.abs() * (half + 0.45) - out.abs() * 0.24 - Vector3.UP * 0.22, sill + x.abs() * (half + 0.45) + out.abs() * 0.24, TRIM)
	kit.box(sill - x.abs() * (half + 0.45) - out.abs() * 0.22 + Vector3.UP * high, sill + x.abs() * (half + 0.45) + out.abs() * 0.22 + Vector3.UP * (high + 0.36), TRIM)
	if barred:
		for i in 7:
			var at := sill + x * lerpf(-half, half, (i + 0.5) / 7.0) + out * 0.14
			_rod(at, at + Vector3.UP * high, 0.022, IRONWORK, 4)


func _portico() -> void:
	kit.block(Vector3(-10.0, -0.3, 3.2), Vector3(10.0, F, 9.0), BASALT, 16, &"stone")
	kit.box(Vector3(-10.0, F - 0.02, 3.2), Vector3(10.0, F + 0.008, 9.0), Color(1.28, 1.24, 1.16), 13, 4)
	flight(Vector3(0, 0.06, 0.6), Vector3(0, F, 3.2), 14.0)
	for side: float in [-1.0, 1.0]:
		kit.block(Vector3(side * 8.5 - 1.5, 0, 0.8), Vector3(side * 8.5 + 1.5, F + 0.3, 3.3), BASALT, 16, &"stone")
		_hound(Vector3(side * 8.5, F + 0.3, 2.0))
	for x: float in [-9.0, -5.8, -2.9, 2.9, 5.8, 9.0]:
		var at := Vector3(x, F, 4.4)
		kit.box(at + Vector3(-0.85, 0, -0.85), at + Vector3(0.85, 0.5, 0.85), TRIM)
		kit.column(at + Vector3.UP * 0.5, 0.66, 0.56, 8.6, BASALT, 16, 16)
		band(at, 0.56, 9.1, 0.86, 9.5, 16, TRIM)
		kit.box(at + Vector3(-0.9, 9.5, -0.9), at + Vector3(0.9, 9.8, 0.9), TRIM)
	kit.box(Vector3(-10.2, F + 9.8, 3.3), Vector3(10.2, EAVES + 0.3, 8.0), ASHLAR, 13)
	kit.wall(Vector3(-10.2, F + 9.8, 3.3), Vector3(10.2, EAVES + 0.3, 8.0), &"stone")
	kit.box(Vector3(-10.6, EAVES + 0.3, 2.9), Vector3(10.6, EAVES + 0.7, 8.4), TRIM)
	kit.box(Vector3(-9.8, F + 10.1, 3.22), Vector3(9.8, EAVES, 3.3), Color(0.10, 0.25, 0.24))
	kit.words("HOUSE OF CUSTOMS", Vector3(0, F + 10.85, 3.18), 1.1, GOLD, 1.3, 0.0, &"title")
	# The gable, with a pair of scales in it.
	var y := EAVES + 0.7
	_four(Vector3(10.6, y, 3.3), Vector3(-10.6, y, 3.3), Vector3(0, y + 3.6, 3.3), Vector3(0, y + 3.6, 3.3), ASHLAR, 13)
	for side: float in [-1.0, 1.0]:
		_rod(Vector3(side * 10.8, y + 0.05, 3.0), Vector3(0, y + 3.75, 3.0), 0.26, TRIM, 6)
		var outer := Vector3(side * 11.0, y + 0.1, 2.9)
		var top := Vector3(0, y + 3.85, 2.9)
		var back := Vector3(0, 0, 14.0)
		if side < 0.0:
			_four(outer, outer + back, top + back, top, Color(0.34, 0.38, 0.40), 7)
		else:
			_four(outer + back, outer, top, top + back, Color(0.34, 0.38, 0.40), 7)
		_rod(Vector3(0, y + 2.5, 3.1), Vector3(side * 1.7, y + 2.2, 3.1), 0.07, GOLD, 5)
		for k: float in [-0.5, 0.5]:
			_rod(Vector3(side * 1.7, y + 2.2, 3.1), Vector3(side * 1.7 + k, y + 1.1, 3.1), 0.025, GOLD, 3)
		kit.box(Vector3(side * 1.7 - 0.6, y + 1.0, 2.9), Vector3(side * 1.7 + 0.6, y + 1.12, 3.28), GOLD)
	_rod(Vector3(0, y + 0.3, 3.1), Vector3(0, y + 2.9, 3.1), 0.09, GOLD, 6)
	for x: float in [-4.4, 0.0, 4.4]:
		_rod(Vector3(x, F + 7.6, 6.0), Vector3(x, F + 9.8, 6.0), 0.03, GOLD, 4)
		_globe(Vector3(x, F + 7.3, 6.0), 0.3)
	_parts.lamps.append(kit.site.front * Transform3D(Basis.IDENTITY, Vector3(0, F + 1.4, 6.0)))


## A stone dog, lying with its head up. Every smuggler in the town knows both by name.
func _hound(at: Vector3) -> void:
	kit.box(at + Vector3(-0.6, 0, -0.95), at + Vector3(0.6, 0.16, 0.95), TRIM)
	kit.box(at + Vector3(-0.34, 0.16, -0.3), at + Vector3(0.34, 0.72, 0.85), PALE)
	kit.box(at + Vector3(-0.28, 0.5, -0.55), at + Vector3(0.28, 1.0, 0.0), PALE)
	_rod(at + Vector3(0, 0.85, -0.25), at + Vector3(0, 1.28, -0.5), 0.2, PALE, 8)
	kit.box(at + Vector3(-0.19, 1.16, -0.78), at + Vector3(0.19, 1.5, -0.32), PALE)
	kit.box(at + Vector3(-0.1, 1.18, -1.02), at + Vector3(0.1, 1.34, -0.74), PALE)
	for s: float in [-1.0, 1.0]:
		kit.box(at + Vector3(s * 0.2 - 0.05, 1.1, -0.5), at + Vector3(s * 0.2 + 0.05, 1.48, -0.34), TRIM)
		kit.box(at + Vector3(s * 0.25 - 0.1, 0.16, -0.92), at + Vector3(s * 0.25 + 0.1, 0.36, -0.2), PALE)


func _roof() -> void:
	civic.hip(HOUSE.position.x, HOUSE.end.x, HOUSE.position.y, HOUSE.end.y, EAVES, 0.5, 0.7)
	kit.wall(Vector3(-20.0, EAVES, 14.0), Vector3(20.0, EAVES + 5.0, 33.0), &"stone")
	for side: float in [-1.0, 1.0]:
		kit.block(Vector3(side * 17.0 - 0.9, EAVES + 2.0, 20.0), Vector3(side * 17.0 + 0.9, EAVES + 9.4, 21.2), BASALT, 16, &"stone")
		kit.box(Vector3(side * 17.0 - 1.1, EAVES + 9.4, 19.8), Vector3(side * 17.0 + 1.1, EAVES + 9.7, 21.4), TRIM)
	var top := Vector3(0, EAVES + 7.2, 23.5)
	kit.box(top + Vector3(-1.9, -2.0, -1.9), top + Vector3(1.9, 1.0, 1.9), PALE)
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		lantern(polar(top, a, 1.4, 1.0), polar(top, b, 1.4, 1.0), polar(top, b, 1.4, 2.8), polar(top, a, 1.4, 2.8), 1.8)
		_rod(polar(top, a, 1.5, 1.0), polar(top, a, 1.5, 2.8), 0.09, TRIM, 5)
	cupola(top + Vector3.UP * 2.8, 1.9, 2.0, 16, 2.4)


# --- The hall -----------------------------------------------------------------------------------------------------

func _hall() -> void:
	var oak := Color(0.25, 0.15, 0.09)
	_wall(Vector3(-11.0, -0.3, 8.9), Vector3(11.0, F, 23.5))
	tiles(-11.0, 8.0, 11.0, 23.4, F + 0.012, 1.4, Color(0.50, 0.46, 0.39), Color(0.13, 0.14, 0.15), 1)
	_box(Vector3(-11.0, F + HALL_TALL, 9.0), Vector3(11.0, F + HALL_TALL + 0.1, 23.4), Color(0.40, 0.30, 0.20))
	for i in 5:
		_box(Vector3(-10.2 + i * 5.0, F + HALL_TALL - 0.6, 9.0), Vector3(-9.8 + i * 5.0, F + HALL_TALL, 23.4), oak)
	# Panels round the walls, and a gallery of hard faces over them.
	for side: float in [-1.0, 1.0]:
		_box(Vector3(minf(side * 11.0, side * 10.9), F, 9.0), Vector3(maxf(side * 11.0, side * 10.9), F + 2.4, 23.4), oak)
		_box(Vector3(minf(side * 11.0, side * 10.84), F + 2.4, 9.0), Vector3(maxf(side * 11.0, side * 10.84), F + 2.5, 23.4), GOLD)
		for i in 4:
			var z := 11.0 + i * 3.1
			_box(Vector3(minf(side * 10.98, side * 10.9), F + 3.4, z - 0.8), Vector3(maxf(side * 10.98, side * 10.9), F + 5.6, z + 0.8), GOLD)
			_box(Vector3(minf(side * 10.98, side * 10.88), F + 3.5, z - 0.7), Vector3(maxf(side * 10.98, side * 10.88), F + 5.5, z + 0.7), Color(0.10, 0.13, 0.13))
			_box(Vector3(minf(side * 10.98, side * 10.87), F + 3.6, z - 0.4), Vector3(maxf(side * 10.98, side * 10.87), F + 4.5, z + 0.4), [Color(0.12, 0.2, 0.3), RED, Color(0.16, 0.28, 0.22), Color(0.2, 0.2, 0.22)][i])
			_box(Vector3(minf(side * 10.98, side * 10.865), F + 4.5, z - 0.17), Vector3(maxf(side * 10.98, side * 10.865), F + 4.95, z + 0.17), Color(0.66, 0.50, 0.38))
	# The counter from wall to wall, with a flap at its east end.
	_block(Vector3(-11.0, F, COUNTER_Z - 0.35), Vector3(6.6, F + 1.12, COUNTER_Z + 0.35), oak)
	_box(Vector3(-11.0, F + 1.12, COUNTER_Z - 0.48), Vector3(6.7, F + 1.18, COUNTER_Z + 0.45), Color(0.13, 0.14, 0.15), 1)
	_box(Vector3(-11.0, F, COUNTER_Z - 0.39), Vector3(6.6, F + 0.16, COUNTER_Z - 0.35), GOLD)
	for i in 16:
		_box(Vector3(-10.8 + i * 1.08, F + 0.28, COUNTER_Z - 0.38), Vector3(-9.95 + i * 1.08, F + 1.0, COUNTER_Z - 0.35), oak.lightened(0.08))
	_block(Vector3(9.2, F, COUNTER_Z - 0.35), Vector3(11.0, F + 1.12, COUNTER_Z + 0.35), oak)
	for i in 5:  # a screen of brass with openings to push papers through
		var x := -9.6 + i * 3.4
		for k in 11:
			if k not in [4, 5, 6]:
				_rod(Vector3(x - 1.2 + k * 0.24, F + 1.18, COUNTER_Z), Vector3(x - 1.2 + k * 0.24, F + 2.3, COUNTER_Z), 0.012, GOLD, 4)
		_box(Vector3(x - 1.3, F + 2.3, COUNTER_Z - 0.05), Vector3(x + 1.3, F + 2.38, COUNTER_Z + 0.05), GOLD)
		for s: float in [-1.0, 1.0]:
			_box(Vector3(x + s * 1.35 - 0.07, F + 1.18, COUNTER_Z - 0.09), Vector3(x + s * 1.35 + 0.07, F + 2.5, COUNTER_Z + 0.09), oak)
	for i in 5:
		kit.words(["ARRIVALS", "DUTIES", "REGRETS", "SEALS", "APPEALS"][i], Vector3(-9.6 + i * 3.4, F + 2.34, COUNTER_Z - 0.06), 0.07, Color(0.12, 0.09, 0.05), 0.0, 0.0)
	_lamp_stand(Vector3(-3.4, F + 1.18, COUNTER_Z + 0.2))
	_box(Vector3(-1.9, F + 1.18, COUNTER_Z + 0.02), Vector3(-1.5, F + 1.24, COUNTER_Z + 0.3), CREAM)
	# Files behind it to the height of a ladder.
	for bay in 5:
		var x := -10.6 + bay * 3.1
		_block(Vector3(x, F, 22.9), Vector3(x + 2.9, F + 4.6, 23.38), oak)
		for level in 8:
			for k in 9:
				if (bay * 5 + level * 3 + k) % 7:
					_box(Vector3(x + 0.12 + k * 0.3, F + 0.14 + level * 0.56, 22.86), Vector3(x + 0.37 + k * 0.3, F + 0.56 + level * 0.56, 22.9), [CREAM.darkened(0.15), Color(0.34, 0.24, 0.15), Color(0.16, 0.26, 0.25), RED][(bay + level + k * 3) % 4])
	_rod(Vector3(-2.0, F, 21.9), Vector3(-2.0, F + 4.7, 22.8), 0.035, OAK, 5)
	_rod(Vector3(-1.5, F, 21.9), Vector3(-1.5, F + 4.7, 22.8), 0.035, OAK, 5)
	for k in 10:
		_rod(Vector3(-2.0, F + 0.4 + k * 0.43, 21.97 + k * 0.083), Vector3(-1.5, F + 0.4 + k * 0.43, 21.97 + k * 0.083), 0.02, OAK, 4)
	# What one sees first: a chandelier of iron, and the rule of the house.
	chandelier(Vector3(0, F + 5.6, 13.0), 1.9, F + HALL_TALL)
	for x: float in [-6.5, 6.5]:
		_lamps.append(Vector3(x, F + 5.4, 12.5))
		_rod(Vector3(x, F + 5.6, 12.5), Vector3(x, F + HALL_TALL, 12.5), 0.02, GOLD, 4)
		_globe(Vector3(x, F + 5.5, 12.5), 0.24, 1.7, 2.6)
	_lamps.append(Vector3(1.0, F + 5.0, 20.0))
	kit.words("WHAT IS NOT DECLARED IS DONATED", Vector3(0, F + 6.6, 23.36), 0.62, GOLD, 0.9, 0.0, &"title")
	for side: float in [-1.0, 1.0]:
		_turned(Vector3(side * 9.9, F, 12.0), -90.0 * side, func() -> void:
			_block(Vector3(-1.6, 0, -0.25), Vector3(1.6, 0.46, 0.25), OAK)
			_box(Vector3(-1.6, 0.46, 0.2), Vector3(1.6, 1.0, 0.25), OAK))
	# A table to open bags on, with scales.
	_block(Vector3(-7.6, F, 12.0), Vector3(-5.4, F + 0.86, 13.2), oak.lightened(0.05))
	_box(Vector3(-7.65, F + 0.86, 11.95), Vector3(-5.35, F + 0.9, 13.25), STEEL)
	_case(Vector3(-6.9, F + 0.9, 12.6), 3, 12.0)
	_scales(Vector3(-5.9, F + 0.9, 12.6), 0.0)


# --- The store ----------------------------------------------------------------------------------------------------

func _store() -> void:
	_wall(Vector3(-25.2, -0.3, 23.4), Vector3(25.2, F, 38.4))
	_box(Vector3(-25.0, F - 0.1, 24.2), Vector3(25.0, F + 0.012, 37.8), Color(0.36, 0.36, 0.35), 0, 4)
	_box(Vector3(GATE.x - GATE_WIDE * 0.5, F - 0.1, 23.4), Vector3(GATE.x + GATE_WIDE * 0.5, F + 0.012, 24.2), Color(0.36, 0.36, 0.35), 0, 4)
	_box(Vector3(-25.0, F + BACK_TALL, 24.2), Vector3(25.0, F + BACK_TALL + 0.1, 37.8), Color(0.42, 0.41, 0.39), 0)
	for i in 8:
		_box(Vector3(-22.0 + i * 6.2, F + BACK_TALL - 0.35, 24.2), Vector3(-21.7 + i * 6.2, F + BACK_TALL, 37.8), Color(0.17, 0.18, 0.18))
	# Shelves across the room in rows with ways between them, and crates on and before them.
	for row: float in [-12.0, 0.8, 13.0]:
		for deep in 2:
			var z := 27.6 + deep * 4.6
			_block(Vector3(row - 1.0, F, z), Vector3(row + 1.0, F + 0.1, z + 4.0), IRON)
			_wall(Vector3(row - 1.0, F, z), Vector3(row + 1.0, F + 3.2, z + 4.0))
			for level in 3:
				_box(Vector3(row - 1.0, F + 0.1 + level * 1.1, z), Vector3(row + 1.0, F + 0.16 + level * 1.1, z + 4.0), Color(0.34, 0.25, 0.16))
				for k in 4:
					for side: float in [-1.0, 1.0]:
						var at := Vector3(row + side * 0.5, F + 0.16 + level * 1.1, z + 0.5 + k)
						match (int(row * 3.0) + level * 5 + k * 3 + int(side) + deep * 2) % 6:
							0, 3: _crate(at, 0.74, 0.0, (k + level) % 3)
							1: _case(at, k + level, 90.0 * side)
							2: _bale(at)
							4: _casks(at)
			for x: float in [-1.0, 0.96]:
				for zz: float in [z, z + 3.96]:
					_box(Vector3(row + x, F, zz), Vector3(row + x + 0.04, F + 3.2, zz + 0.04), IRON)
	for spot: Array in [[Vector3(-8.2, F, 32.4), 1.0, 8.0], [Vector3(4.8, F, 32.6), 1.0, -6.0], [Vector3(17.0, F, 32.4), 1.0, 11.0], [Vector3(-21.0, F, 25.4), 1.0, 4.0], [Vector3(-19.6, F, 25.3), 0.8, -9.0], [Vector3(-21.0, F + 1.0, 25.4), 0.7, 20.0],
			[Vector3(20.2, F, 26.0), 1.0, 0.0], [Vector3(21.4, F, 26.1), 0.9, 6.0], [Vector3(-6.0, F, 36.7), 1.0, 3.0], [Vector3(-4.6, F, 36.8), 0.9, 14.0], [Vector3(8.6, F, 36.8), 1.0, -5.0]]:
		_crate(spot[0], spot[1], spot[2], int((spot[0] as Vector3).x) % 3)
		var half: float = spot[1] * 0.5
		_wall((spot[0] as Vector3) - Vector3(half, 0, half), (spot[0] as Vector3) + Vector3(half, half * 2.0, half))
	# Things that were hard to hide: a stuffed bear, a figurehead, a motorcycle under a sheet.
	_figure_of_wood(Vector3(-24.0, F, 30.6))
	_drape(Vector3(22.6, F, 29.8))
	# The strong-box in its corner, behind bars of its own.
	_block(Vector3(23.9, F, 33.6), Vector3(24.95, F + 1.9, 35.2), Color(0.12, 0.20, 0.20))
	_box(Vector3(23.86, F + 0.12, 33.75), Vector3(23.9, F + 1.78, 35.05), Color(0.16, 0.27, 0.26))
	_turned(Vector3(23.84, F + 1.0, 34.4), 90.0, func() -> void: _drum_flat(Vector3.ZERO, 0.2, GOLD))
	for k in 6:
		_rod(Vector3(23.82, F + 1.0, 34.4), Vector3(23.82, F + 1.0 + 0.26 * sin(TAU * k / 6.0), 34.4 + 0.26 * cos(TAU * k / 6.0)), 0.016, GOLD, 4)
	# The clerk's cage by the door, and lamps in cages.
	_block(Vector3(10.0, F, 25.0), Vector3(11.8, F + 0.76, 25.8), Color(0.25, 0.15, 0.09))
	_lamp_stand(Vector3(10.3, F + 0.76, 25.4))
	_box(Vector3(10.8, F + 0.76, 25.15), Vector3(11.3, F + 0.84, 25.55), RED)
	for x: float in [-18.0, -6.0, 6.8, 18.0]:
		for z: float in [28.6, 34.6]:
			_rod(Vector3(x, F + BACK_TALL - 0.9, z), Vector3(x, F + BACK_TALL, z), 0.02, IRON, 4)
			_drum(Vector3(x, F + BACK_TALL - 1.0, z), 0.3, 0.14, IRON, 12, 0.1)
			strip(Vector3(x - 0.1, F + BACK_TALL - 1.06, z - 0.1), Vector3(x + 0.1, F + BACK_TALL - 1.0, z + 0.1), 3.0)
		_lamps.append(Vector3(x, F + BACK_TALL - 1.1, 31.0))


## A crate of boards, sealed in red.
func _crate(at: Vector3, size: float, degrees: float, kind: int) -> void:
	_turned(at, degrees, func() -> void:
		var h := size * 0.5
		var wood: Color = [Color(0.58, 0.42, 0.25), Color(0.48, 0.33, 0.19), Color(0.64, 0.50, 0.32)][absi(kind) % 3]
		_box(Vector3(-h, 0, -h), Vector3(h, size, h), wood)
		for s: float in [-1.0, 1.0]:
			for y: float in [0.0, size - 0.1]:
				_box(Vector3(-h - 0.015, y, s * (h + 0.01) - 0.02), Vector3(h + 0.015, y + 0.1, s * (h + 0.01) + 0.02), wood.darkened(0.25))
				_box(Vector3(s * (h + 0.01) - 0.02, y, -h), Vector3(s * (h + 0.01) + 0.02, y + 0.1, h), wood.darkened(0.25))
			_box(Vector3(s * h - 0.06, 0, -h - 0.022), Vector3(s * h + 0.03, size, h + 0.022), wood.darkened(0.2))
		_box(Vector3(-0.05, size - 0.16, -h - 0.03), Vector3(0.05, size - 0.04, h + 0.03), RED))


func _bale(at: Vector3) -> void:
	_box(at + Vector3(-0.38, 0, -0.34), at + Vector3(0.38, 0.5, 0.34), Color(0.55, 0.48, 0.34))
	for x: float in [-0.2, 0.2]:
		_box(at + Vector3(x - 0.02, -0.005, -0.35), at + Vector3(x + 0.02, 0.51, 0.35), Color(0.25, 0.20, 0.13))


func _casks(at: Vector3) -> void:
	for x: float in [-0.2, 0.2]:
		_drum(at + Vector3(x, 0, 0), 0.17, 0.27, Color(0.40, 0.24, 0.12), 12, 0.2)
		_drum(at + Vector3(x, 0.27, 0), 0.2, 0.27, Color(0.40, 0.24, 0.12), 12, 0.17)
		_drum(at + Vector3(x, 0.24, 0), 0.205, 0.05, IRON, 12)


## From the bow of a ship that was no longer allowed to sail.
func _figure_of_wood(at: Vector3) -> void:
	_drum(at, 0.4, 0.3, OAK, 12)
	_rod(at + Vector3(0, 0.3, 0), at + Vector3(0.15, 1.5, 0), 0.3, Color(0.20, 0.38, 0.40), 10)
	_rod(at + Vector3(0.12, 1.4, 0), at + Vector3(0.28, 2.0, 0), 0.22, Color(0.20, 0.38, 0.40), 10)
	_drum(at + Vector3(0.36, 2.02, 0), 0.15, 0.3, Color(0.78, 0.60, 0.44), 10, 0.12)
	_drum(at + Vector3(0.34, 2.26, 0), 0.19, 0.12, GOLD, 10, 0.1)
	_rod(at + Vector3(0.3, 1.85, 0.2), at + Vector3(0.85, 2.15, 0.1), 0.07, Color(0.78, 0.60, 0.44), 6)
	_wall(at - Vector3(0.4, 0, 0.4), at + Vector3(0.4, 2.3, 0.4))


func _drape(at: Vector3) -> void:
	var cloth := Color(0.58, 0.56, 0.48)
	_box(at + Vector3(-0.3, 0.05, -1.0), at + Vector3(0.3, 0.75, 1.0), cloth)
	_box(at + Vector3(-0.22, 0.7, -0.55), at + Vector3(0.22, 1.0, 0.1), cloth.lightened(0.06))
	_rod(at + Vector3(-0.4, 1.02, -0.62), at + Vector3(0.4, 1.02, -0.62), 0.09, cloth, 6)
	_wall(at - Vector3(0.35, 0, 1.0), at + Vector3(0.35, 1.0, 1.0))


func _people() -> void:
	var day := Vector2(7.2, 18.8)
	for i in 3:
		kit.spot(Vector3([-5.6, 1.7, 4.9][i], F, COUNTER_Z + 1.1), 0.0, [&"Idle", &"Stand", &"Idle_Talking"][i], &"office", day, 0.85, 1, false)
		kit.spot(Vector3([-5.4, 1.2, -9.2][i], F, COUNTER_Z - 1.0), 180.0, [&"Idle_Talking", &"Stand", &"Idle_FoldArms"][i], [&"dockworker", &"civilian", &"office"][i], day, 0.7, 1, false)
	for i in 3:
		kit.spot(Vector3(9.9, F, 11.0 + i), 90.0, [&"Sitting_Idle", &"Sitting_Talking", &"Sitting_Idle"][i], [&"civilian", &"dockworker", &"civilian"][i], day, 0.6, 1, false)
		kit.spot(Vector3(-9.9, F, 11.0 + i), -90.0, &"Sitting_Idle", &"dockworker", day, 0.35, 0, false)
	kit.spot(Vector3(-6.5, F, 13.9), 0.0, &"Idle", &"office", day, 0.9, 0, false)
	kit.spot(Vector3(9.9, F, 20.2), 45.0, &"Idle_FoldArms", &"office", day, 1.0, 0, false)
	kit.spot(Vector3(-3.9, F, 5.6), 0.0, &"Stand", &"office", Vector2(6, 21), 0.9)
