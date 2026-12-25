class_name MerceryGarage
extends MerceryKit
## The car park under the Mercery: one real level below the ground, with a ramp from the street behind the square and a stair and a
## tiled passage from the square itself. The ground is cut open by the rooms described here, see City._cut_floor().

const HALL := &"mercery_garage"
const PASSAGE := &"mercery_passage"
const FLOOR := -3.4
const CEILING := -0.5
const WIDE := 30.0
const DEEP := 40.0
const FRONT := 0.9  # inside of the wall towards the street
const RAMP := Rect2(-29.75, 1.6, 6.5, 22.4)  # x and z; it starts level and ends level
const RAMP_LINE: Array[Vector2] = [Vector2(1.6, 0.03), Vector2(5.0, -0.27), Vector2(20.6, -3.13), Vector2(24.0, -3.4)]  # z and height
const COVERED := 20.4  # from this z on there is a roof over the ramp
## In the space of the square: where its paving is open for the stair.
const STAIR := Rect2(7.4, 42.0, 3.4, 11.4)
const TO_SQUARE := 137.75  # the plot of the car park lies this much further along z than the square
const DOOR := Vector2(7.6, 10.6)  # the passage, x in both plots
const PASSAGE_TOP := -0.8
const STALL := 2.5
## Rows of bays: z from and to, x of the first and the last edge, and how a car stands in them.
const ROWS: Array[Array] = [[1.0, 6.0, -22.5, 5.0, 180.0], [1.0, 6.0, 12.5, 30.0, 180.0], [13.0, 18.0, -14.0, 21.0, 0.0], [18.0, 23.0, -14.0, 21.0, 180.0], [31.0, 36.0, -20.0, 30.0, 0.0]]
const PARKED: Array[Array] = [[0, 2, &"town"], [1, 4, &"town"], [2, 5, &"town"], [3, 9, &"town"], [4, 3, &"town"], [4, 14, &"town"]]


static func lay_out(map: SkelmarMap, site: WorldMap.Site) -> void:
	for spot in PARKED:
		var row := ROWS[spot[0]]
		map.parking.append(site.front * Transform3D(Basis(Vector3.UP, deg_to_rad(row[4])), Vector3(row[2] + (spot[1] + 0.5) * STALL, FLOOR + 0.05, (row[0] + row[1]) * 0.5)))


static func rooms(site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	return {HALL: SiteKit.describe(site, Vector3(-WIDE, FLOOR, FRONT), Vector3(WIDE, CEILING, DEEP), Vector3(9.1, FLOOR, FRONT), Vector3(-18, FLOOR, 38), 0.0, Vector3(-18, FLOOR, 38), 0.0)}


static func passage_rooms(square: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	var end := TO_SQUARE + FRONT - 0.2
	return {PASSAGE: SiteKit.describe(square, Vector3(DOOR.x, FLOOR, STAIR.position.y), Vector3(DOOR.y, PASSAGE_TOP, end), Vector3(9.1, FLOOR, STAIR.end.y), Vector3(9.1, FLOOR, 100), 0.0,
			Vector3(9.1, FLOOR, 100), 0.0)}


# --- From the square ---------------------------------------------------------------------------------------------

func draw_passage() -> void:
	var from := STAIR.position.y
	var foot := STAIR.end.y - 0.4
	var end := TO_SQUARE + FRONT - 0.2
	var tile := Color(0.62, 0.72, 0.66)
	# The stair, between walls that rise to a parapet round the opening.
	var count := 20
	for i in count:
		var y := lerpf(0.03, FLOOR, (i + 1.0) / count)
		var z := lerpf(from, foot, float(i) / count)
		kit.box(Vector3(DOOR.x, FLOOR - 0.2, z), Vector3(DOOR.y, y + 0.172, z + (foot - from) / count), Color(0.66, 0.65, 0.61), 11, 4 + 32 + 16)
		kit.box(Vector3(DOOR.x, y + 0.172, z + 0.01), Vector3(DOOR.y, y + 0.176, z + 0.07), Color(0.88, 0.70, 0.30), 11, 4)
	var slope := PackedVector3Array()
	for x: float in [DOOR.x - 0.1, DOOR.y + 0.1]:
		for at: Vector2 in [Vector2(from - 0.25, 0.03), Vector2(foot, FLOOR), Vector2(foot, FLOOR - 0.5), Vector2(from - 0.25, -0.6)]:
			slope.append(kit.xf * Vector3(x, at.y, at.x))
	_parts.hulls.append(slope)
	for x: Array in [[STAIR.position.x, DOOR.x], [DOOR.y, STAIR.end.x]]:
		kit.block(Vector3(x[0], FLOOR - 0.2, from), Vector3(x[1], 0.95, STAIR.end.y), BASALT, 16, &"stone")
		kit.box(Vector3(x[0] - 0.05, 0.95, from - 0.05), Vector3(x[1] + 0.05, 1.03, STAIR.end.y), BRONZE)
	kit.block(Vector3(STAIR.position.x, CEILING - 0.3, STAIR.end.y - 0.2), Vector3(STAIR.end.x, 0.95, STAIR.end.y), BASALT, 16, &"stone")
	for x: float in [DOOR.x + 0.07, DOOR.y - 0.07]:
		kit.rod(Vector3(x, 0.95, from), Vector3(x, FLOOR + 0.95, foot), 0.025, BRASS, 6)
	# A roof of glass on two frames, and the name.
	for z: float in [from - 0.1, STAIR.end.y - 0.1]:
		for x: float in [STAIR.position.x + 0.1, STAIR.end.x - 0.1]:
			kit.rod(Vector3(x, 0.0, z), Vector3(x, 2.9, z), 0.06, GREEN, 8)
		kit.rod(Vector3(STAIR.position.x + 0.1, 2.9, z), Vector3(9.1, 3.5, z), 0.05, GREEN, 6)
		kit.rod(Vector3(STAIR.end.x - 0.1, 2.9, z), Vector3(9.1, 3.5, z), 0.05, GREEN, 6)
	for x: float in [STAIR.position.x + 0.1, 9.1, STAIR.end.x - 0.1]:
		kit.rod(Vector3(x, 3.5 if x == 9.1 else 2.9, from - 0.4), Vector3(x, 3.5 if x == 9.1 else 2.9, STAIR.end.y), 0.05, GREEN, 6)
	for i in 5:
		var a := lerpf(from - 0.4, STAIR.end.y, i / 5.0)
		var b := lerpf(from - 0.4, STAIR.end.y, (i + 1) / 5.0)
		_pane(Vector3(STAIR.position.x + 0.1, 2.9, a), Vector3(STAIR.position.x + 0.1, 2.9, b), Vector3(1.6, 0.6, 0))
		_pane(Vector3(STAIR.end.x - 0.1, 2.9, a), Vector3(STAIR.end.x - 0.1, 2.9, b), Vector3(-1.6, 0.6, 0))
	kit.box(Vector3(STAIR.position.x + 0.1, 2.35, from - 0.16), Vector3(STAIR.end.x - 0.1, 2.85, from - 0.06), TEAL)
	kit.words("P   CAR PARK", Vector3(9.1, 2.6, from - 0.18), 0.3, Color(0.98, 0.96, 0.90), 1.6)
	kit.light(Vector3(8.0, 2.32, from + 0.2), Vector3(10.2, 2.35, from + 0.35), WARM, 0.8, 4.0)
	kit.rod(Vector3(8.0, 2.36, from - 0.1), Vector3(8.0, 2.36, from + 0.3), 0.02, GREEN, 4)
	kit.rod(Vector3(10.2, 2.36, from - 0.1), Vector3(10.2, 2.36, from + 0.3), 0.02, GREEN, 4)
	# Tiled walls, a floor with a line to follow, and lamps let into the ceiling.
	into_room()
	_box(Vector3(DOOR.x - 0.3, FLOOR - 0.3, foot), Vector3(DOOR.y + 0.3, FLOOR, end + 0.35), Color(0.44, 0.44, 0.42), 11, 4 + 32)
	_wall(Vector3(DOOR.x - 0.3, FLOOR - 0.5, foot - 0.1), Vector3(DOOR.y + 0.3, FLOOR, end + 0.35))
	_box(Vector3(9.02, FLOOR, foot), Vector3(9.18, FLOOR + 0.006, end + 0.3), Color(0.86, 0.64, 0.28), 11, 4)
	_box(Vector3(DOOR.x - 0.3, PASSAGE_TOP, STAIR.end.y - 0.2), Vector3(DOOR.y + 0.3, PASSAGE_TOP + 0.2, end + 0.35), Color(0.74, 0.74, 0.70), 11, 63)
	_wall(Vector3(DOOR.x - 0.3, PASSAGE_TOP, STAIR.end.y - 0.2), Vector3(DOOR.y + 0.3, PASSAGE_TOP + 0.2, end + 0.35))
	for side: float in [-1.0, 1.0]:
		var x := DOOR.x if side < 0.0 else DOOR.y
		var low := minf(x, x + side * 0.3)
		_block(Vector3(low, FLOOR, STAIR.end.y), Vector3(low + 0.3, PASSAGE_TOP, end + 0.35), tile)
		var face := x - side * 0.012
		_box(Vector3(minf(x, face), FLOOR + 0.9, STAIR.end.y), Vector3(maxf(x, face), FLOOR + 1.05, end), TEAL)
		_box(Vector3(minf(x, face), FLOOR, STAIR.end.y), Vector3(maxf(x, face), FLOOR + 0.16, end), IRON)
		for i in 28:  # joints between the slabs of tile
			var z := lerpf(STAIR.end.y + 1.5, end - 1.5, i / 27.0)
			_box(Vector3(minf(x, face), FLOOR + 1.05, z - 0.015), Vector3(maxf(x, face), PASSAGE_TOP, z + 0.015), tile.darkened(0.3))
	for i in 7:
		_poster_side(DOOR.x + 0.03, FLOOR + 1.2, 58.0 + i * 11.0, [1, 5, 8, 3, 11, 6, 10][i])
	for i in 9:
		var z := 58.0 + i * 9.6
		strip(Vector3(8.5, PASSAGE_TOP - 0.04, z - 0.9), Vector3(9.7, PASSAGE_TOP - 0.01, z + 0.9), 1.8, Color(0.96, 0.98, 1.0))
		if i % 2 == 0:
			_lamps.append(Vector3(9.1, PASSAGE_TOP - 0.08, z))
	leave_room(PASSAGE, Vector3(DOOR.x, FLOOR, STAIR.position.y), Vector3(DOOR.y, PASSAGE_TOP, end), true)
	kit.words("CAR PARK", Vector3(9.1, FLOOR + 2.32, STAIR.end.y + 0.32), 0.2, Color(0.2, 0.2, 0.2), 0.0)
	kit.spot(Vector3(8.1, FLOOR, 84.0), -90.0, &"Sitting_Idle", &"civilian", Vector2(8, 20), 0.5, 0, false)
	kit.box(Vector3(7.7, FLOOR, 83.6), Vector3(8.35, FLOOR + 0.44, 84.4), OAK)
	kit.spot(Vector3(10.0, FLOOR, 70.0), 20.0, &"Idle_TalkingPhone", &"office", Vector2(7.5, 18.5), 0.5, 1, false)


# --- From the street behind --------------------------------------------------------------------------------------

func draw() -> void:
	_top()
	_ramp()
	into_room()
	_hall()
	_bays()
	_fittings()
	leave_room(HALL, Vector3(-WIDE, FLOOR, FRONT), Vector3(WIDE, CEILING, DEEP), true)
	_words_below()
	kit.spot(Vector3(-17.0, FLOOR, 37.3), 0.0, &"Stand", &"dockworker", Vector2(6, 23), 1.0, 0, false)
	kit.spot(Vector3(3.0, FLOOR, 8.0), 60.0, &"Idle_TalkingPhone", &"office", Vector2(7.5, 18.5), 0.5, 1, false)
	kit.spot(Vector3(11.6, FLOOR, 2.4), 90.0, &"Idle", &"office", Vector2(16.5, 18.5), 0.7, 1, false)


## The ground over the hall: a pocket garden with the shafts that let the hall breathe.
func _top() -> void:
	var stone := Color(0.63, 0.61, 0.57)
	var x1 := RAMP.end.x + 0.25
	for part: Array in [[Vector3(x1, CEILING, 0.0), Vector3(WIDE, 0.03, DEEP)], [Vector3(-WIDE, CEILING, COVERED), Vector3(x1, 0.03, DEEP)]]:
		kit.block(part[0], part[1], stone, 11, &"stone")
	kit.block(Vector3(-WIDE, -1.2, 0.0), Vector3(x1, 0.03, RAMP.position.y), stone, 11, &"stone")
	kit.box(Vector3(x1, -1.2, 0.0), Vector3(WIDE, CEILING, 0.2), stone, 11, 32)
	for i in 6:  # paths of light slabs
		kit.stripe(-19.0 + i * 8.5, 0.3, -18.7 + i * 8.5, DEEP - 0.3, Color(0.44, 0.45, 0.46), 0.036)
	kit.stripe(-22.0, 18.4, 29.6, 21.6, Color(0.76, 0.73, 0.66), 0.04)
	for z: float in [3.0, 13.6, 24.0, 35.0]:
		for x: float in [-17.0, -3.0, 11.0, 22.5]:
			if x == 11.0 and z == 13.6 or x == -17.0 and z == 35.0:
				continue
			bed(x - 4.2, z, x + 4.2, z + 2.0, 0.03, 0.6, &"shrub", 1.5)
			kit.prop(&"fig", Vector3(x, 0.58, z + 1.0), x * 31.0 + z, 0.8)
	for x: float in [-10.0, 4.0, 17.0]:
		kit.prop(&"bench", Vector3(x, 0.03, 17.6), 0.0)
		kit.prop(&"bench", Vector3(x, 0.03, 22.4), 180.0)
		kit.prop(&"bin", Vector3(x + 1.7, 0.03, 17.6))
	for at: Vector3 in [Vector3(11.0, 0.03, 14.4), Vector3(-17.0, 0.03, 36.0)]:  # shafts with slats
		kit.block(at + Vector3(-1.6, 0, -1.6), at + Vector3(1.6, 2.6, 1.6), SLATE, 11, &"metal")
		for i in 9:
			kit.box(at + Vector3(-1.68, 0.4 + i * 0.22, -1.68), at + Vector3(1.68, 0.48 + i * 0.22, 1.68), BRONZE)
		kit.box(at + Vector3(-1.8, 2.6, -1.8), at + Vector3(1.8, 2.72, 1.8), BRONZE)
	kit.lamp(Vector3(-10.0, 0.03, 24.2), 0.0)
	kit.lamp(Vector3(17.0, 0.03, 16.0), 180.0)
	kit.spot(Vector3(-9.6, 0.03, 17.55), 0.0, &"Sitting_Idle", &"office", Vector2(11.75, 14), 0.8, 1)
	kit.spot(Vector3(4.4, 0.03, 22.45), 180.0, &"Sitting_Talking", &"office", Vector2(11.75, 14), 0.8, 1)
	kit.spot(Vector3(16.6, 0.03, 17.55), 0.0, &"Sitting_Idle", &"civilian", Vector2(9, 19), 0.5)


static func ramp_height(z: float) -> float:
	for i in range(1, RAMP_LINE.size()):
		if z <= RAMP_LINE[i].x:
			return remap(z, RAMP_LINE[i - 1].x, RAMP_LINE[i].x, RAMP_LINE[i - 1].y, RAMP_LINE[i].y)
	return RAMP_LINE[-1].y


func _ramp() -> void:
	var x0 := RAMP.position.x
	var x1 := RAMP.end.x
	var u := Vector2(4, 1)
	var tone := paint(Color(0.40, 0.40, 0.39))
	for i in range(1, RAMP_LINE.size()):
		var a := RAMP_LINE[i - 1]
		var b := RAMP_LINE[i]
		_parts.solid.quad(_xf * Vector3(x0, b.y, b.x), _xf * Vector3(x1, b.y, b.x), _xf * Vector3(x1, a.y, a.x), _xf * Vector3(x0, a.y, a.x), tone, u, u, u, u)
		var hull := PackedVector3Array()
		for x: float in [x0 - 0.1, x1 + 0.1]:
			for p: Vector3 in [Vector3(x, a.y, a.x), Vector3(x, b.y, b.x), Vector3(x, a.y - 1.0, a.x), Vector3(x, b.y - 1.0, b.x)]:
				hull.append(_xf * p)
		_parts.hulls.append(hull)
	for i in 26:  # ribs that give wheels a grip
		var z := 2.6 + i * 0.78
		var y := ramp_height(z)
		var next := ramp_height(z + 0.1)
		for lane: Array in [[x0 + 0.4, -26.7], [-26.3, x1 - 0.4]]:
			_parts.solid.quad(_xf * Vector3(lane[0], next + 0.012, z + 0.1), _xf * Vector3(lane[1], next + 0.012, z + 0.1), _xf * Vector3(lane[1], y + 0.012, z), _xf * Vector3(lane[0], y + 0.012, z), paint(Color(0.30, 0.30, 0.30)), u, u, u, u)
	for i in 14:  # and the line between down and up
		var z := 2.4 + i * 1.5
		_parts.solid.quad(_xf * Vector3(-26.57, ramp_height(z + 0.9) + 0.014, z + 0.9), _xf * Vector3(-26.43, ramp_height(z + 0.9) + 0.014, z + 0.9), _xf * Vector3(-26.43, ramp_height(z) + 0.014, z),
				_xf * Vector3(-26.57, ramp_height(z) + 0.014, z), paint(Color(0.92, 0.80, 0.36)), u, u, u, u)
	for x: Array in [[-WIDE, x0], [x1, x1 + 0.25]]:
		kit.block(Vector3(x[0], FLOOR - 0.3, RAMP.position.y), Vector3(x[1], 0.9, COVERED), SiteKit.CONCRETE, 11, &"stone")
		kit.block(Vector3(x[0], FLOOR - 0.3, COVERED), Vector3(x[1], CEILING, RAMP.end.y - (1.0 if x[0] > -WIDE else 0.0)), SiteKit.CONCRETE, 11, &"stone")
		kit.box(Vector3(x[0] - 0.05, 0.9, RAMP.position.y - 0.05), Vector3(x[1] + 0.05, 0.98, COVERED + 0.3), BRONZE)
	kit.block(Vector3(-WIDE, CEILING, COVERED), Vector3(x1 + 0.25, 0.9, COVERED + 0.25), SiteKit.CONCRETE, 11, &"stone")
	for i in 11:
		kit.box(Vector3(-29.6 + i * 0.6, CEILING, COVERED - 0.012), Vector3(-29.3 + i * 0.6, CEILING + 0.3, COVERED), Color(0.95, 0.76, 0.16) if i % 2 else SLATE)
	kit.words("2.4 m", Vector3(-26.5, 0.35, COVERED - 0.03), 0.42, Color(0.95, 0.93, 0.86), 1.0)
	for z: float in [6.0, 11.0, 16.0]:
		for x: float in [x0, x1]:
			kit.light(Vector3(x - 0.03, ramp_height(z) + 1.0, z - 0.4), Vector3(x + 0.03, ramp_height(z) + 1.12, z + 0.4), WARM, 0.5, 4.0)
	# The way in from the street: a dropped kerb, a frame with the name, an arm that stands up, and a tall sign.
	var kerb := kit.map.info[kit.site.road].pavement
	var drop := WorldMap.PAVEMENT_RISE
	var p := [Vector3(x0, 0.008, -kerb + 0.15), Vector3(x1, 0.008, -kerb + 0.15), Vector3(x1, -drop + 0.004, -kerb - 0.45), Vector3(x0, -drop + 0.004, -kerb - 0.45)]
	_parts.solid.quad(_xf * p[0], _xf * p[1], _xf * p[2], _xf * p[3], paint(Color(0.42, 0.43, 0.44)), u, u, u, u)
	_parts.hulls.append(PackedVector3Array([_xf * p[0], _xf * p[1], _xf * p[2], _xf * p[3], _xf * (p[0] + Vector3.DOWN * 0.4), _xf * (p[1] + Vector3.DOWN * 0.4)]))
	for x: float in [-WIDE + 0.12, x1 + 0.13]:
		kit.block(Vector3(x - 0.12, 0, 1.2), Vector3(x + 0.12, 3.6, 1.44), TEAL, 11, &"metal")
	kit.box(Vector3(-WIDE, 2.85, 1.16), Vector3(x1 + 0.25, 3.6, 1.48), TEAL)
	kit.words("MERCERY CAR PARK", Vector3(-26.5, 3.22, 1.14), 0.42, Color(0.98, 0.96, 0.90), 1.4)
	kit.words("EXIT", Vector3(-26.5, 3.22, 1.50), 0.36, Color(0.98, 0.96, 0.90), 1.2, 180.0)
	kit.block(Vector3(-26.65, 0.03, 2.0), Vector3(-26.35, 1.1, 2.3), Color(0.92, 0.72, 0.20), 11, &"metal")
	for i in 5:
		kit.box(Vector3(-26.54, 1.0 + i * 0.52, 1.92), Vector3(-26.46, 1.52 + i * 0.52, 2.0), Color(0.85, 0.24, 0.16) if i % 2 else Color(0.94, 0.94, 0.92))
	kit.block(Vector3(-22.2, 0.03, 0.5), Vector3(-21.9, 4.4, 0.8), SLATE, 11, &"metal")
	kit.box(Vector3(-22.85, 4.4, 0.45), Vector3(-21.25, 6.0, 0.85), TEAL)
	kit.words("P", Vector3(-22.05, 5.2, 0.43), 1.15, Color(0.98, 0.96, 0.90), 1.8)
	kit.words("P", Vector3(-22.05, 5.2, 0.87), 1.15, Color(0.98, 0.96, 0.90), 1.8, 180.0)


func _hall() -> void:
	var wall := Color(0.70, 0.70, 0.67)
	_box(Vector3(-WIDE, FLOOR - 0.3, FRONT), Vector3(WIDE, FLOOR, DEEP), Color(0.40, 0.40, 0.39), 11, 4)
	kit.wall(Vector3(-WIDE, FLOOR - 0.6, FRONT - 0.3), Vector3(WIDE, FLOOR, DEEP), &"stone")
	_box(Vector3(RAMP.end.x + 0.25, CEILING - 0.01, FRONT), Vector3(WIDE, CEILING, DEEP), Color(0.60, 0.60, 0.57), 11, 8)
	_box(Vector3(-WIDE, CEILING - 0.01, COVERED + 0.25), Vector3(RAMP.end.x + 0.25, CEILING, DEEP), Color(0.60, 0.60, 0.57), 11, 8)
	for part: Array in [[Vector3(RAMP.end.x + 0.25, FLOOR, FRONT - 0.3), Vector3(DOOR.x, CEILING, FRONT)], [Vector3(DOOR.y, FLOOR, FRONT - 0.3), Vector3(WIDE, CEILING, FRONT)],
			[Vector3(DOOR.x, FLOOR + 2.35, FRONT - 0.3), Vector3(DOOR.y, CEILING, FRONT)], [Vector3(-WIDE, FLOOR, DEEP - 0.3), Vector3(WIDE, CEILING, DEEP)],
			[Vector3(-WIDE, FLOOR, RAMP.end.y), Vector3(-WIDE + 0.25, CEILING, DEEP - 0.3)], [Vector3(WIDE - 0.25, FLOOR, FRONT), Vector3(WIDE, CEILING, DEEP - 0.3)]]:
		_block(part[0], part[1], wall)
	# A band of colour round the walls.
	_box(Vector3(RAMP.end.x + 0.25, FLOOR + 0.9, FRONT), Vector3(DOOR.x, FLOOR + 1.3, FRONT + 0.012), TEAL)
	_box(Vector3(DOOR.y, FLOOR + 0.9, FRONT), Vector3(WIDE, FLOOR + 1.3, FRONT + 0.012), TEAL)
	_box(Vector3(-WIDE + 0.25, FLOOR + 0.9, DEEP - 0.312), Vector3(WIDE, FLOOR + 1.3, DEEP - 0.3), TEAL)
	_box(Vector3(WIDE - 0.262, FLOOR + 0.9, FRONT), Vector3(WIDE - 0.25, FLOOR + 1.3, DEEP), TEAL)
	_box(Vector3(-WIDE + 0.25, FLOOR + 0.9, RAMP.end.y), Vector3(-WIDE + 0.262, FLOOR + 1.3, DEEP), TEAL)
	# Beams across, on columns with striped feet.
	for x: float in [-14.0, -4.0, 6.0, 13.5, 21.0]:
		_box(Vector3(x - 0.25, CEILING - 0.3, FRONT), Vector3(x + 0.25, CEILING, DEEP - 0.3), Color(0.64, 0.64, 0.61), 11, 63 - 4)
		for z: float in [5.6, 18.0, 31.4]:
			_block(Vector3(x - 0.22, FLOOR, z - 0.22), Vector3(x + 0.22, CEILING - 0.3, z + 0.22), wall)
			for k in 4:
				_box(Vector3(x - 0.232, FLOOR + 0.1 + k * 0.22, z - 0.232), Vector3(x + 0.232, FLOOR + 0.32 + k * 0.22, z + 0.232), SLATE if k % 2 else Color(0.92, 0.72, 0.18), 11, 63 - 12)


func _bays() -> void:
	var white := Color(0.88, 0.88, 0.84)
	for row in ROWS:
		var count := roundi((row[3] - row[2]) / STALL)
		for i in count + 1:
			var x: float = row[2] + i * STALL
			_box(Vector3(x - 0.05, FLOOR, row[0] + 0.1), Vector3(x + 0.05, FLOOR + 0.006, row[1]), white, 11, 4)
	for at: Vector3 in [Vector3(-16.0, 0, 9.5), Vector3(8.0, 0, 9.5), Vector3(-6.0, 0, 27.0), Vector3(14.0, 0, 27.0)]:  # arrows, one way round
		var way := 1.0 if at.z > 20.0 else -1.0
		_box(Vector3(at.x - 0.9, FLOOR, at.z - 0.07), Vector3(at.x + 0.9, FLOOR + 0.006, at.z + 0.07), white, 11, 4)
		for side: float in [-1.0, 1.0]:
			var tip := Vector3(at.x + way * 1.3, FLOOR + 0.007, at.z)
			var back := Vector3(at.x + way * 0.7, FLOOR + 0.007, at.z + side * 0.42)
			var wide := Vector3(way * 0.28, 0, 0)
			var u := Vector2(4, 1)
			if way * side > 0.0:
				_solid.quad(_xf * (back - wide), _xf * back, _xf * tip, _xf * (tip - wide), paint(white), u, u, u, u)
			else:
				_solid.quad(_xf * back, _xf * (back - wide), _xf * (tip - wide), _xf * tip, paint(white), u, u, u, u)
	for i in 7:  # a crossing to the passage
		_box(Vector3(DOOR.x + 0.1 + i * 0.42, FLOOR, 1.4), Vector3(DOOR.x + 0.34 + i * 0.42, FLOOR + 0.006, 6.4), Color(0.92, 0.80, 0.36), 11, 4)


func _fittings() -> void:
	# Lamps in long rows; six of them are real.
	for x: float in [-19.0, -9.0, 1.0, 9.8, 17.2, 25.5]:
		for z: float in [9.5, 27.0]:
			_box(Vector3(x - 1.2, CEILING - 0.16, z - 0.1), Vector3(x + 1.2, CEILING - 0.08, z + 0.1), CREAM)
			strip(Vector3(x - 1.15, CEILING - 0.18, z - 0.07), Vector3(x + 1.15, CEILING - 0.16, z + 0.07), 2.2, Color(0.94, 0.98, 1.0))
	for at: Vector2 in [Vector2(-14.0, 9.5), Vector2(1.0, 9.5), Vector2(17.2, 9.5), Vector2(-19.0, 27.0), Vector2(1.0, 27.0), Vector2(19.0, 27.0)]:
		_lamps.append(Vector3(at.x, CEILING - 0.2, at.y))
	# Pipes under the ceiling.
	for i in 3:
		_rod(Vector3(RAMP.end.x + 0.3, CEILING - 0.42 - 0.02 * i, 14.6 + i * 0.3), Vector3(WIDE - 0.3, CEILING - 0.42 - 0.02 * i, 14.6 + i * 0.3), 0.07 + 0.02 * i, [RUST, STEEL, STEEL][i], 8)
	# The attendant's booth, pay machine, doors that stay shut.
	_block(Vector3(-19.4, FLOOR, 36.2), Vector3(-14.6, FLOOR + 1.0, 36.35), TEAL)
	for x: float in [-19.4, -14.7]:
		_block(Vector3(x, FLOOR, 36.2), Vector3(x + 0.1, FLOOR + 2.5, 39.7), TEAL)
	_box(Vector3(-19.4, FLOOR + 2.4, 36.1), Vector3(-14.6, FLOOR + 2.55, 39.7), TEAL)
	_box(Vector3(-19.4, FLOOR + 1.0, 36.05), Vector3(-14.6, FLOOR + 1.05, 36.7), OAK)
	_screen(Vector3(-15.6, FLOOR + 1.05, 36.5), 0.0)
	strip(Vector3(-18.0, FLOOR + 2.37, 37.4), Vector3(-16.0, FLOOR + 2.4, 37.6), 2.0)
	_block(Vector3(5.6, FLOOR, FRONT), Vector3(6.5, FLOOR + 1.8, FRONT + 0.5), RUST)
	_parts.light(_xf, Vector3(5.8, FLOOR + 1.25, FRONT + 0.5), Vector3(6.3, FLOOR + 1.55, FRONT + 0.512), Color(0.6, 0.9, 0.8), 1.5, 1.6, 16)
	for x: float in [-8.0, 6.0, 20.0]:
		_box(Vector3(x - 0.75, FLOOR, DEEP - 0.36), Vector3(x + 0.75, FLOOR + 2.2, DEEP - 0.3), Color(0.44, 0.48, 0.50))
		_box(Vector3(x - 0.01, FLOOR, DEEP - 0.37), Vector3(x + 0.01, FLOOR + 2.2, DEEP - 0.36), IRON)
	for i in 3:
		_block(Vector3(24.0 + i * 1.6, FLOOR, 37.6), Vector3(25.3 + i * 1.6, FLOOR + 1.9, DEEP - 0.3), STEEL)


func _words_below() -> void:
	var pale := Color(0.96, 0.95, 0.90)
	_box(Vector3(DOOR.x - 0.2, FLOOR + 2.38, FRONT), Vector3(DOOR.y + 0.2, FLOOR + 2.8, FRONT + 0.06), TEAL)
	kit.words("MERCERY CROSS   LANTERN ROW", Vector3(9.1, FLOOR + 2.59, FRONT + 0.08), 0.16, pale, 0.8, 180.0)
	kit.box(Vector3(-23.0, FLOOR + 2.15, 23.4), Vector3(-22.86, FLOOR + 2.55, 25.4), TEAL)
	kit.words("WAY OUT", Vector3(-22.84, FLOOR + 2.35, 24.4), 0.24, pale, 1.0, 270.0)
	kit.words("PAY HERE", Vector3(6.05, FLOOR + 1.95, FRONT + 0.03), 0.13, Color(0.2, 0.2, 0.2), 0.0, 180.0)
	for i in 5:
		for k in 3:
			kit.words(["A", "B", "C"][k] + str(i + 1), Vector3([-14.0, -4.0, 6.0, 13.5, 21.0][i], FLOOR + 1.6, [5.6, 18.0, 31.4][k] + 0.24), 0.3, Color(0.15, 0.30, 0.31), 0.0, 180.0)

