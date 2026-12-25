class_name OldCitySites
extends RefCounted
## The stone buildings of the old capital on Court Hill: law courts, town hall, library and market hall. All of them share pale
## stone, arcades, slate, lead and dark iron. In the space of the site: z away from the road, +x to the left of whoever looks at it.

const STONE := CivicKit.PALE_STONE
const TRIM := CivicKit.TRIM_STONE
const OAK := Color(0.42, 0.28, 0.17)
const DARK_OAK := Color(0.25, 0.16, 0.10)
const GREEN_CLOTH := Color(0.12, 0.26, 0.20)
const PLASTER := Color(0.84, 0.80, 0.70)
const FAR_STONE := Color(0.72, 0.68, 0.59)
const FAR_SLATE := Color(0.27, 0.29, 0.31)
const LAW_FLOOR := 1.5  # height of the hall over the square
const BOOK_FLOOR := 0.6
## The hall and Court 1, from the front of the plot and the height of their floor.
const COURT_ROOMS := AABB(Vector3(-8.0, -1.0, 17.9), Vector3(16.0, 6.0, 17.7))


static func plan(map: WorldMap, site: WorldMap.Site) -> void:
	var w := site.width * 0.5
	CourtSites.clear(site, -w, -0.5, w, site.depth)
	match site.kind:
		&"law_courts":
			CivicKit.far_mass(site, Vector3(-21, 0, 17.5), Vector3(21, 11.4, 36), FAR_STONE, 4.8, 3.4)
			CivicKit.far_mass(site, Vector3(-10.4, 0, 13.6), Vector3(10.4, 11.4, 17.5), FAR_STONE, 11.4, 3.5, 0.6)
			CivicKit.far_mass(site, Vector3(-7, 11.4, 19.5), Vector3(7, 14.4, 33.5), FAR_STONE, 3.0, 3.4, 0.2)
			CivicKit.far_round(site, Vector3(0, 14.4, 26.5), 5.6, 5.6, 3.8, 14, FAR_STONE)
			for part: Array in [[18.2, 5.9, 5.0, 2.6], [20.8, 5.0, 2.8, 2.0], [22.8, 2.8, 1.0, 0.9], [23.7, 1.0, 0.9, 2.4], [26.1, 1.0, 0.05, 2.0]]:
				CivicKit.far_round(site, Vector3(0, part[0], 26.5), part[1], part[2], part[3], 14, Color(0.30, 0.36, 0.35))
			CourtSites.walk(map, site, PackedVector2Array([Vector2(-20, 3), Vector2(-12, 8), Vector2(0, 8.4), Vector2(12, 8), Vector2(20, 3)]))
			for x: float in [-22.6, 22.6]:
				CourtSites.tree(map, site, &"yew", x, 13.0, 0.9)
				CourtSites.tree(map, site, &"yew", x, 17.5, 0.8)
		&"town_hall":
			CivicKit.far_mass(site, Vector3(-19, 0, 7), Vector3(19, 13.4, 24), FAR_STONE, 4.4, 4.2, 0.5)
			CivicKit.far_hip(site, -19, 19, 7, 24, 13.4, 0.85, FAR_SLATE)
			CivicKit.far_mass(site, Vector3(-3.4, 0, 5.6), Vector3(3.4, 28.4, 12.4), FAR_STONE, 4.7, 3.4, 0.25)
			CivicKit.far_hip(site, -3.9, 3.9, 5.1, 12.9, 28.4, 2.6, FAR_SLATE)
			CourtSites.walk(map, site, PackedVector2Array([Vector2(-21, 2.5), Vector2(-14, 4.4), Vector2(14, 4.4), Vector2(21, 2.5)]))
			CourtSites.tree(map, site, &"fig", 21.0, 12.0, 0.7)
			CourtSites.tree(map, site, &"fig", -21.0, 14.0, 0.75)
		&"library":
			CivicKit.far_mass(site, Vector3(-17, 0, 10), Vector3(17, 9.6, 26.5), FAR_STONE, 9.6, 3.4, 0.6)
			CivicKit.far_hip(site, -17, 17, 10, 26.5, 9.6, 0.5, FAR_SLATE)
			CourtSites.tree(map, site, &"fig", 18.4, 8.0, 0.6)
			CourtSites.tree(map, site, &"fig", -18.4, 8.0, 0.65)
			for x: float in [-18.6, 18.6]:
				for i in 3:
					CourtSites.tree(map, site, &"shrub", x, 14.0 + i * 4.0, 1.1)
		&"market_hall":
			CivicKit.far_mass(site, Vector3(-21, 0, 5), Vector3(21, 6.6, 31), FAR_STONE, 6.6, 5.2, 0.5)
			CivicKit.far_mass(site, Vector3(-7.4, 6.6, 5), Vector3(7.4, 9.4, 31), Color(0.42, 0.50, 0.50), 2.8, 2.0, 0.95)
			CivicKit.far_hip(site, -7.6, 7.6, 5, 31, 9.4, 0.55, Color(0.44, 0.52, 0.53))
			for x: float in [-1.0, 1.0]:
				CivicKit.far_face(site, Vector3(x * 21.4, 6.4, 5 if x > 0 else 31), Vector3(x * 7.4, 8.0, 5 if x > 0 else 31), Vector3(x * 7.4, 8.0, 31 if x > 0 else 5), Vector3(x * 21.4, 6.4, 31 if x > 0 else 5), FAR_SLATE)
			CourtSites.walk(map, site, PackedVector2Array([Vector2(0, -1.5), Vector2(0, 8), Vector2(-3.5, 18), Vector2(0, 28), Vector2(3.5, 18), Vector2(0, 8)]))


static func rooms(site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	match site.kind:
		&"law_courts":
			return {site.id: SiteKit.describe(site, Vector3(-8, LAW_FLOOR, 17.9), Vector3(8, LAW_FLOOR + 5.6, 35.6), Vector3(0, LAW_FLOOR, 17.5),
				Vector3(4.6, LAW_FLOOR, 20.6), 180.0, Vector3(4.6, LAW_FLOOR, 22.7), 0.0)}
		&"library":
			return {site.id: SiteKit.describe(site, Vector3(-16.6, BOOK_FLOOR, 10.4), Vector3(16.6, BOOK_FLOOR + 7.2, 26.1), Vector3(0, BOOK_FLOOR, 10.0),
				Vector3(-4.6, BOOK_FLOOR, 13.2), 180.0, Vector3(-4.6, BOOK_FLOOR, 15.2), 0.0)}
		&"market_hall":
			return {site.id: SiteKit.describe(site, Vector3(-20.6, 0.04, 5.4), Vector3(20.6, 8.0, 30.6), Vector3(0, 0.04, 5.0),
				Vector3(0, 0.04, 15.1), 180.0, Vector3(0, 0.04, 17.4), 0.0)}
	return {}


static func draw(kit: CivicKit) -> void:
	match kit.site.kind:
		&"law_courts": law_courts(kit)
		&"town_hall": town_hall(kit)
		&"library": library(kit)
		&"market_hall": market_hall(kit)


# --- The Law Courts ------------------------------------------------------------------------------------------------

static func law_courts(kit: CivicKit) -> void:
	var f := LAW_FLOOR
	kit.drape(-25.0, 0.0, 25.0, 9.0, CivicKit.FLAGS, 14)
	kit.paving(-25.0, 9.0, 25.0, 38.0, CivicKit.FLAGS, 13)
	# The podium, the stair between its cheeks, and a ramp along the front for those who need one.
	kit.block(Vector3(-22, 0, 17.2), Vector3(22, f, 36.6), STONE, 11, &"stone")
	kit.block(Vector3(-10.6, 0, 13.4), Vector3(10.6, f, 17.4), STONE, 11, &"stone")
	kit.slab(-10.6, 10.6, 13.4, 17.4, f - 0.16, 0.16, 0.1)
	kit.slab(-22, 22, 17.4, 36.6, f - 0.16, 0.15, 0.1)
	kit.steps(-9.0, 9.0, 9.4, 13.4, 0.04, f)
	for x: float in [-9.8, 9.8]:
		kit.block(Vector3(x - 0.8, 0, 10.4), Vector3(x + 0.8, f, 13.4), STONE, 11, &"stone")
		kit.box(Vector3(x - 0.9, f, 10.3), Vector3(x + 0.9, f + 0.14, 13.4), TRIM)
		_standard(kit, Vector3(x, f + 0.14, 11.4))
	kit.block(Vector3(-20.4, 0, 14.6), Vector3(-10.6, 0.2, 16.0), TRIM, 11, &"stone")
	kit.ramp(-20.4, -10.6, 14.5, 16.1, 0.04, f)
	# Six columns carry the pediment.
	for i in 6:
		kit.pillar(Vector3(-8.75 + i * 3.5, f, 14.4), 0.52, 8.4)
	for x: float in [-8.75, 8.75]:
		kit.pillar(Vector3(x, f, 16.9), 0.46, 8.4)
	kit.box(Vector3(-10.0, f + 8.4, 13.7), Vector3(10.0, f + 9.4, 17.5), STONE)
	kit.box(Vector3(-10.3, f + 9.4, 13.4), Vector3(10.3, f + 9.75, 17.6), TRIM)
	for i in 34:  # teeth under the cornice
		kit.box(Vector3(-10.1 + i * 0.6, f + 9.22, 13.5), Vector3(-9.82 + i * 0.6, f + 9.4, 13.7), TRIM, 11, 63 - 16)
	kit.gable(-10.3, 10.3, 13.9, 19.5, f + 9.75, 2.9, 0.4)
	kit.words("THE LAW COURTS", Vector3(0, f + 8.88, 13.66), 0.62, Color(0.20, 0.20, 0.19), 0.0, 0.0, &"title")
	_scales(kit, Vector3(0, f + 10.7, 13.86))
	# Two floors of tall windows, on a cornice that runs all round.
	kit.wall_paint(STONE, 11, TRIM, Color(0.20, 0.17, 0.14))
	for side: float in [-1.0, 1.0]:
		var near := side * 10.2
		var far := side * 21.0
		kit.facade(Vector3(maxf(near, far), f, 17.5), Vector3(minf(near, far), f, 17.5), 1, 5.2, 3.6, [&"window_tall"])
		kit.facade(Vector3(maxf(near, far), f + 5.2, 17.5), Vector3(minf(near, far), f + 5.2, 17.5), 1, 4.2, 3.6, [&"window"])
		var a := Vector3(side * 21.0, f, 36.0 if side > 0.0 else 17.5)
		var b := Vector3(side * 21.0, f, 17.5 if side > 0.0 else 36.0)
		kit.facade(a, b, 1, 5.2, 3.7, [&"window_tall"])
		kit.facade(a + Vector3.UP * 5.2, b + Vector3.UP * 5.2, 1, 4.2, 3.7, [&"window"])
		kit.wall(Vector3(minf(side * 8.3, far), f, 17.5), Vector3(maxf(side * 8.3, far), f + 9.4, 36.0), &"stone")
	kit.facade(Vector3(-21, f, 36.0), Vector3(21, f, 36.0), 1, 5.2, 3.8, [&"window"])
	kit.facade(Vector3(-21, f + 5.2, 36.0), Vector3(21, f + 5.2, 36.0), 1, 4.2, 3.8, [&"window"])
	kit.wall(Vector3(-8.4, f, 35.7), Vector3(8.4, f + 9.4, 36.0), &"stone")
	kit.wall(Vector3(-8.4, f + 5.7, 17.5), Vector3(8.4, f + 9.4, 36.0), &"stone")
	kit.slab(-21, 21, 17.5, 36.0, f + 5.06, 0.2, 0.08)
	kit.slab(-21, 21, 17.5, 36.0, f + 9.4, 0.4, 0.35)
	# Behind the columns: the wall with the great door standing open and a window to each side of it.
	kit.wall_run(Vector3(-10.2, f, 17.5), Vector3(10.2, f, 17.5), 0.4, 5.75, [[9.0, 11.4, 0.0, 3.5]], STONE)
	kit.box(Vector3(-10.2, f + 5.75, 17.5), Vector3(10.2, f + 9.4, 17.9), STONE)
	for x: float in [-1.2, 1.2]:
		kit.box(Vector3(x - 0.2, f, 17.36), Vector3(x + 0.2, f + 3.5, 17.5), TRIM)
	kit.box(Vector3(-1.7, f + 3.5, 17.2), Vector3(1.7, f + 3.9, 17.5), TRIM)
	kit.words("JUSTICE KEEPS NO CURTAIN", Vector3(0, f + 4.35, 17.46), 0.2, Color(0.25, 0.24, 0.22), 0.0, 0.0, &"title")
	for x: float in [-6.4, -3.6, 3.6, 6.4]:
		kit.window_on(Vector3(x, f + 0.9, 17.5), Vector3.FORWARD, 1.5, 3.4)
	for x: float in [-2.1, 2.1]:
		kit.wall_lantern(Vector3(x, f + 2.6, 17.44), Vector3.FORWARD)
	# The attic, the drum with its windows, the dome and the lantern over it.
	var top := f + 9.8
	kit.balustrade(Vector3(-20.8, top, 17.6), Vector3(-10.8, top, 17.6), 0.9)
	kit.balustrade(Vector3(10.8, top, 17.6), Vector3(20.8, top, 17.6), 0.9)
	for x: float in [-20.8, 20.8]:
		kit.balustrade(Vector3(x, top, 17.6), Vector3(x, top, 35.9), 0.9)
	kit.face(Vector3(-21, top + 0.02, 36), Vector3(21, top + 0.02, 36), Vector3(21, top + 0.02, 17.5), Vector3(-21, top + 0.02, 17.5), CivicKit.LEAD)
	kit.block(Vector3(-7, top, 19.5), Vector3(7, top + 3.1, 33.5), STONE)
	kit.slab(-7, 7, 19.5, 33.5, top + 3.1, 0.3, 0.25)
	var hub := Vector3(0, top + 3.4, 26.5)
	kit.column(hub, 5.2, 5.2, 3.6, STONE, 24)
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		var out := Vector3(cos(a), 0, sin(a))
		var pane := hub + out * 5.2 + Vector3.UP * 1.8
		kit.parts.light(kit.xf * CivicKit.on_wall(pane, out), Vector3(-0.5, -1.2, -0.05), Vector3(0.5, 1.2, 0.03), Color(1.0, 0.80, 0.50), 0.06, 2.2)
		var b := TAU * i / 12.0
		kit.column(hub + Vector3(cos(b), 0, sin(b)) * 5.5, 0.26, 0.22, 3.5, TRIM, 8, 11, false)
	kit.column(hub + Vector3.UP * 3.5, 6.0, 6.0, 0.35, TRIM, 24, 11, false)
	kit.dome(hub + Vector3.UP * 3.85, 5.6, 4.9, 24, 8, CivicKit.LEAD)
	for i in 12:
		var a := TAU * i / 12.0
		var last := Vector3(cos(a) * 5.65, 0, sin(a) * 5.65)
		for k in range(1, 7):
			var u := k * PI * 0.5 / 7.0
			var next := Vector3(cos(a) * cos(u) * 5.65, sin(u) * 4.95, sin(a) * cos(u) * 5.65)
			kit.rod(hub + Vector3.UP * 3.85 + last, hub + Vector3.UP * 3.85 + next, 0.07, CivicKit.LEAD.lightened(0.12), 4)
			last = next
	var crown := hub + Vector3.UP * 8.6
	kit.column(crown, 1.25, 1.25, 0.3, TRIM, 12, 11, false)
	for i in 8:
		var a := TAU * i / 8.0
		kit.column(crown + Vector3(cos(a), 0.3, sin(a)) * Vector3(0.95, 1, 0.95), 0.11, 0.11, 1.9, TRIM, 6, 11, false)
	kit.light(crown + Vector3(-0.4, 0.5, -0.4), crown + Vector3(0.4, 1.9, 0.4), Color(1.0, 0.80, 0.48), 0.4, 6.0)
	kit.column(crown + Vector3.UP * 2.2, 1.2, 1.2, 0.2, TRIM, 12, 11, false)
	kit.dome(crown + Vector3.UP * 2.4, 1.05, 0.95, 12, 4, CivicKit.LEAD)
	kit.rod(crown + Vector3.UP * 3.3, crown + Vector3.UP * 5.2, 0.05, CivicKit.GOLD)
	kit.ball(crown + Vector3.UP * 4.2, 0.24, CivicKit.GOLD)
	_court_rooms(kit)
	# The square in front.
	for x: float in [-16.0, 16.0]:
		kit.flag(Vector3(x, 0.04, 12.2), 9.5)
		kit.bench(Vector3(x - 2.6, 0.04, 11.6), 0.0, Vector2(8.0, 20.0), 0.35, 0, &"office")
		kit.bench(Vector3(x + 2.6, 0.04, 11.6), 0.0, Vector2(8.0, 20.0), 0.3)
		kit.prop(&"bin", Vector3(x + 4.4, 0.04, 11.6))
	kit.lamp(Vector3(-13.0, 0.04, 9.6))
	kit.lamp(Vector3(13.0, 0.04, 9.6))
	kit.notice(Vector3(-11.4, 0.04, 10.0), 0.0, "SITTINGS TODAY", ["Court 1   9.30   Harbour Trust v. Tolley", "Court 2   10.00   A boundary at Long Acre", "Court 3   11.15   Unpaid tolls, nine cases", "Court 4   14.00   In chambers"])
	kit.bikes(Vector3(23.0, 0.04, 11.0), 0.0, 3)
	for x: float in [-24.0, 24.0]:
		kit.prop(&"planter", Vector3(x, 0.04, 21.0), 90.0)
	# Lawyers on the steps, and those who wait for them.
	var week := Vector2(8.0, 18.0)
	for pair: Array in [[-6.0, 9.0, 0.6], [5.4, 8.7, 0.6], [-3.0, 16.0, 0.55], [6.6, 16.2, 0.45]]:
		var y := 0.04 if pair[1] < 10.0 else f + 0.01
		kit.spot(Vector3(pair[0], y, pair[1]), 100.0, &"Idle_Talking", &"lawyer", week, pair[2], 1)
		kit.spot(Vector3(pair[0] - 1.15, y, pair[1] + 0.2), 280.0, &"Stand" if pair[2] < 0.5 else &"Idle_Talking", &"lawyer" if pair[2] > 0.5 else &"civilian", week, pair[2], 1)
	kit.spot(Vector3(9.0, f, 15.8), 30.0, &"Idle_TalkingPhone", &"lawyer", week, 0.6, 1)
	kit.spot(Vector3(-13.4, 0.04, 12.6), 340.0, &"Idle_TalkingPhone", &"office", week, 0.4, 1)
	CourtSites.beat(kit, [Vector2(-4, 8.4), Vector2(-15, 8.8), Vector2(-15, 10.6), Vector2(-4, 8.8), Vector2(12, 8.8)], 1.5, 0.5, &"lawyer", week, 0.7, 1)


## Three lanterns on an iron standard.
static func _standard(kit: CivicKit, at: Vector3) -> void:
	kit.column(at, 0.24, 0.16, 0.5, SiteKit.DARK, 10)
	kit.column(at + Vector3.UP * 0.5, 0.08, 0.06, 2.3, SiteKit.DARK, 8, 11, false)
	kit.rod(at + Vector3(-0.6, 2.5, 0), at + Vector3(0.6, 2.5, 0), 0.035, SiteKit.DARK)
	for lamp: Vector3 in [Vector3(-0.6, 2.55, 0), Vector3(0.6, 2.55, 0), Vector3(0, 2.8, 0)]:
		kit.light(at + lamp + Vector3(-0.13, 0.02, -0.13), at + lamp + Vector3(0.13, 0.4, 0.13), Color(1.0, 0.76, 0.46), 0.4, 4.5)
		kit.column(at + lamp + Vector3.UP * 0.4, 0.22, 0.04, 0.16, SiteKit.DARK, 8, 11, false)


## A pair of scales in relief, over the door of the courts.
static func _scales(kit: CivicKit, at: Vector3) -> void:
	kit.rod(at + Vector3(0, -0.7, 0), at + Vector3(0, 0.9, 0), 0.06, CivicKit.GOLD)
	kit.rod(at + Vector3(-1.2, 0.62, 0), at + Vector3(1.2, 0.62, 0), 0.045, CivicKit.GOLD)
	kit.box(at + Vector3(-0.4, -0.8, -0.08), at + Vector3(0.4, -0.68, 0.1), CivicKit.GOLD)
	for x: float in [-1.2, 1.2]:
		for d: float in [-0.35, 0.35]:
			kit.rod(at + Vector3(x, 0.62, 0), at + Vector3(x + d, -0.2, 0), 0.016, CivicKit.GOLD, 3)
		kit.column(at + Vector3(x, -0.32, 0), 0.12, 0.42, 0.13, CivicKit.GOLD, 10, 11, false)


## The hall behind the great door, and past it court number one.
static func _court_rooms(kit: CivicKit) -> void:
	var f := LAW_FLOOR
	var tall := 5.6
	var parting := 24.2
	kit.indoors()
	# Chequered stone in the hall, boards in the court.
	kit.box(Vector3(-8.0, f - 0.05, 17.5), Vector3(8.0, f + 0.012, 35.7), Color(0.34, 0.24, 0.16), 11, 4)
	for i in 16:
		for k in 7:
			var tone := Color(0.74, 0.71, 0.64) if (i + k) % 2 else Color(0.30, 0.32, 0.32)
			kit.box(Vector3(-8.0 + i, f, 17.5 + k * 0.957), Vector3(-7.0 + i, f + 0.018, 17.5 + (k + 1) * 0.957), tone * kit.random.randf_range(0.93, 1.05), 11, 4)
	for skin: Array in [[Vector3(-8.0, f, 17.9), Vector3(-8.0, f, 35.6), 0.05], [Vector3(7.95, f, 17.9), Vector3(7.95, f, 35.6), 0.05], [Vector3(-8.0, f, 35.55), Vector3(8.0, f, 35.55), 0.05]]:
		kit.wall_run(skin[0], skin[1], skin[2], tall, [], PLASTER, 11, false)
	kit.wall_run(Vector3(-8.0, f, 17.9), Vector3(8.0, f, 17.9), 0.05, tall, [[6.8, 9.2, 0.0, 3.5]], PLASTER, 11, false)
	kit.wall_run(Vector3(-8.0, f, parting), Vector3(8.0, f, parting), 0.3, tall, [[6.9, 9.1, 0.0, 2.9]], PLASTER)
	kit.face(Vector3(-8, f + tall, 17.9), Vector3(8, f + tall, 17.9), Vector3(8, f + tall, 35.6), Vector3(-8, f + tall, 35.6), Color(0.88, 0.86, 0.78))
	for z: float in [18.0, 21.0, 24.0, 27.0, 29.8, 32.6, 35.4]:
		kit.box(Vector3(-8, f + tall - 0.3, z - 0.14), Vector3(8, f + tall, z + 0.14), Color(0.78, 0.74, 0.62), 11, 63 - 4)
	# Doors, folded back.
	for side: float in [-1.0, 1.0]:
		var a := Vector3(side * 1.25, f + 0.03, 17.98)
		var b := Vector3(side * 2.4, f + 3.35, 18.06)
		kit.box(Vector3(minf(a.x, b.x), a.y, a.z), Vector3(maxf(a.x, b.x), b.y, b.z), DARK_OAK)
		kit.box(Vector3(minf(side * 1.1, side * 1.3), f, parting - 0.05), Vector3(maxf(side * 1.1, side * 1.3), f + 3.0, parting + 0.35), DARK_OAK)
		kit.box(Vector3(minf(side * 1.15, side * 2.1), f + 0.03, parting + 0.36), Vector3(maxf(side * 1.15, side * 2.1), f + 2.8, parting + 0.42), OAK)
	kit.box(Vector3(-1.4, f + 2.9, parting - 0.08), Vector3(1.4, f + 3.25, parting + 0.38), DARK_OAK)
	# Oak panels to shoulder height round both rooms.
	for x: float in [-7.95, 7.9]:
		kit.box(Vector3(x, f, 18.0), Vector3(x + 0.05, f + 1.5, 24.2), OAK)
		kit.box(Vector3(x, f, 24.5), Vector3(x + 0.05, f + 2.5, 35.5), OAK)
		for i in 18:
			var z := 18.15 + i * 0.98
			kit.box(Vector3(x - 0.02, f + 0.2, z), Vector3(x + 0.07, f + 1.35, z + 0.78), OAK.darkened(0.14))
	# The hall: four columns, the enquiry counter, benches and the day's list.
	for x: float in [-5.4, 5.4]:
		for z: float in [18.7, 23.4]:
			kit.column(Vector3(x, f, z), 0.3, 0.27, tall - 0.3, Color(0.70, 0.67, 0.60), 14)
			kit.box(Vector3(x - 0.42, f, z - 0.42), Vector3(x + 0.42, f + 0.3, z + 0.42), Color(0.30, 0.32, 0.32))
	kit.block(Vector3(3.2, f, 21.3), Vector3(6.0, f + 1.08, 21.9), OAK, 11, &"wood")
	kit.block(Vector3(3.1, f + 1.08, 21.2), Vector3(6.1, f + 1.2, 22.0), DARK_OAK, 11, &"wood")
	for i in 4:
		kit.box(Vector3(3.3 + i * 0.68, f + 0.15, 21.27), Vector3(3.9 + i * 0.68, f + 0.95, 21.3), OAK.darkened(0.16))
	kit.box(Vector3(5.2, f + 1.2, 21.5), Vector3(5.6, f + 1.46, 21.8), SiteKit.DARK)
	for i in 5:
		kit.box(Vector3(3.5, f + 1.2 + i * 0.04, 21.45), Vector3(3.8, f + 1.235 + i * 0.04, 21.85), [Color(0.80, 0.74, 0.58), Color(0.52, 0.18, 0.14), Color(0.20, 0.32, 0.36)][i % 3])
	kit.words("ENQUIRIES", Vector3(4.6, f + 0.62, 21.25), 0.2, CivicKit.GOLD, 0.0, 0.0, &"title")
	kit.block(Vector3(-7.5, f, 20.0), Vector3(-7.0, f + 0.45, 22.8), DARK_OAK, 11, &"wood")
	kit.box(Vector3(-7.85, f + 0.45, 20.0), Vector3(-7.7, f + 1.0, 22.8), DARK_OAK)
	kit.box(Vector3(-4.6, f + 1.1, parting - 0.04), Vector3(-2.2, f + 2.5, parting), DARK_OAK)
	kit.words("COURT 1 SITS AT 9.30", Vector3(-3.4, f + 2.2, parting - 0.06), 0.15, CivicKit.GOLD, 0.0, 0.0, &"title")
	for i in 4:
		kit.box(Vector3(-4.4, f + 1.25 + i * 0.19, parting - 0.055), Vector3(-2.4 - 0.5 * (i % 2), f + 1.33 + i * 0.19, parting - 0.04), Color(0.80, 0.76, 0.62))
	kit.words("COURT NO. 1", Vector3(0, f + 3.0, parting - 0.1), 0.2, CivicKit.GOLD, 0.0, 0.0, &"title")
	# The court: the bench on its dais under a canopy.
	kit.block(Vector3(-5.2, f, 32.9), Vector3(5.2, f + 0.6, 35.55), DARK_OAK, 11, &"wood")
	kit.block(Vector3(-4.0, f + 0.6, 33.0), Vector3(4.0, f + 1.75, 33.35), OAK, 11, &"wood")
	kit.box(Vector3(-4.15, f + 1.75, 32.9), Vector3(4.15, f + 1.83, 33.6), DARK_OAK)
	for i in 8:
		kit.box(Vector3(-3.85 + i, f + 0.75, 32.96), Vector3(-3.15 + i, f + 1.6, 33.0), OAK.darkened(0.16))
	for x: float in [-2.4, 0.0, 2.4]:
		var back := 2.05 if x == 0.0 else 1.95
		kit.box(Vector3(x - 0.36, f + 0.6, 34.0), Vector3(x + 0.36, f + 1.42, 34.6), Color(0.40, 0.12, 0.10))
		kit.box(Vector3(x - 0.38, f + 0.6, 34.6), Vector3(x + 0.38, f + 0.9 + back - 0.3, 34.72), DARK_OAK)
		kit.box(Vector3(x - 0.3, f + 1.42, 34.56), Vector3(x + 0.3, f + 0.9 + back - 0.45, 34.6), Color(0.40, 0.12, 0.10))
	kit.box(Vector3(-2.2, f + 0.6, 35.3), Vector3(2.2, f + 4.2, 35.5), DARK_OAK)
	kit.box(Vector3(-2.5, f + 4.2, 34.4), Vector3(2.5, f + 4.45, 35.55), DARK_OAK)
	_ring(kit, Vector3(0, f + 3.4, 35.28))
	# Clerk's table below it, counsel's table, dock and witness stand.
	_desk(kit, Vector3(0, f, 31.7), 2.6, 0.8)
	kit.box(Vector3(-0.9, f + 0.78, 31.5), Vector3(-0.3, f + 0.86, 31.9), Color(0.52, 0.18, 0.14))
	for x: float in [-2.3, 2.3]:
		_desk(kit, Vector3(x, f, 29.3), 2.9, 0.75)
		for i in 3:
			kit.box(Vector3(x - 1.1 + i * 0.8, f + 0.78, 29.1), Vector3(x - 0.8 + i * 0.8, f + 0.8 + 0.03 * i, 29.5), Color(0.85, 0.82, 0.72))
	_pen(kit, Rect2(5.4, 28.4, 2.4, 2.6), 0.3, 1.25)  # the dock
	_pen(kit, Rect2(-7.7, 30.6, 1.7, 1.7), 0.3, 1.05)  # the witness
	kit.block(Vector3(5.5, f, 31.8), Vector3(6.0, f + 1.35, 32.8), DARK_OAK, 11, &"wood")  # the usher's cupboard
	for i in 2:
		kit.box(Vector3(5.47, f + 0.12, 31.88 + i * 0.44), Vector3(5.5, f + 1.25, 32.28 + i * 0.44), OAK)
	# The public behind a rail, high enough to kneel behind, with a way through beside the dock.
	for x: float in [-4.4, 4.4]:
		kit.block(Vector3(x - 3.3, f, 28.0) if x < 0.0 else Vector3(1.1, f, 28.0), Vector3(-1.1, f + 1.12, 28.1) if x < 0.0 else Vector3(3.9, f + 1.12, 28.1), OAK, 11, &"wood")
		for row in 2:
			var z := 25.4 + row * 1.25
			var x0 := minf(signf(x) * 1.2, signf(x) * 7.4)
			kit.block(Vector3(x0, f + 0.38, z), Vector3(x0 + 6.2, f + 0.45, z + 0.42), OAK, 11, &"wood")
			kit.block(Vector3(x0, f, z - 0.08), Vector3(x0 + 6.2, f + 1.12, z), OAK, 11, &"wood")
	var lamps: Array[Vector3] = []
	for at: Vector3 in [Vector3(0, f + 3.9, 20.9), Vector3(-3.6, f + 3.7, 27.4), Vector3(3.6, f + 3.7, 27.4), Vector3(0, f + 3.7, 31.4)]:
		lamps.append(kit.pendant(at, f + tall, 0.42, Color(0.55, 0.43, 0.20)))
	kit.outdoors()
	kit.room(kit.site.id, kit.lining, Vector3(-8, f, 17.9), Vector3(8, f + tall, 35.6), lamps)
	# Those at work here, and the public.
	var sits := Vector2(9.5, 16.5)
	for x: float in [-2.4, 0.0, 2.4]:
		kit.spot(Vector3(x, f + 0.96, 34.3), 0.0, &"Sitting_Idle", &"lawyer", sits, 0.9, 1, false)
	kit.spot(Vector3(-2.6, f + 0.02, 28.75), 180.0, &"Idle_Talking", &"lawyer", sits, 0.85, 1, false)
	kit.spot(Vector3(2.4, f + 0.02, 28.75), 180.0, &"Stand", &"lawyer", sits, 0.85, 1, false)
	kit.spot(Vector3(6.6, f + 0.3, 29.8), 90.0, &"Idle_FoldArms", &"civilian", sits, 0.8, 1, false)
	kit.spot(Vector3(4.7, f + 0.02, 28.7), 100.0, &"Stand", &"constable", sits, 0.8, 1, false)
	for i in 6:
		kit.spot(Vector3([-6.6, -4.8, -2.2, 2.4, 4.4, 6.4][i], f, 25.62 + 1.25 * (i % 2)), 180.0, &"Sitting_Idle", &"civilian" if i % 3 else &"office", sits, 0.5, 1, false)
	kit.spot(Vector3(-7.25, f, 21.0), 270.0, &"Sitting_Talking", &"civilian", sits, 0.5, 1, false)
	kit.spot(Vector3(-2.6, f + 0.02, 23.2), 160.0, &"Stand", &"civilian", sits, 0.5, 1, false)


## Skelmar's mark: a ring with three waves in it.
static func _ring(kit: CivicKit, at: Vector3) -> void:
	for i in 16:
		var a := TAU * i / 16.0
		var b := TAU * (i + 1) / 16.0
		kit.rod(at + Vector3(cos(a), sin(a), 0) * 0.55, at + Vector3(cos(b), sin(b), 0) * 0.55, 0.05, CivicKit.GOLD, 4)
	for row in 3:
		for i in 4:
			var x := -0.36 + i * 0.18
			kit.rod(at + Vector3(x, 0.2 - row * 0.2 + 0.06 * (i % 2), 0), at + Vector3(x + 0.18, 0.2 - row * 0.2 + 0.06 * ((i + 1) % 2), 0), 0.03, CivicKit.GOLD, 4)


static func _desk(kit: CivicKit, at: Vector3, wide: float, deep: float) -> void:
	kit.box(at + Vector3(-wide * 0.5, 0.72, -deep * 0.5), at + Vector3(wide * 0.5, 0.78, deep * 0.5), DARK_OAK)
	kit.box(at + Vector3(-wide * 0.5 + 0.12, 0.78, -deep * 0.5 + 0.1), at + Vector3(wide * 0.5 - 0.12, 0.785, deep * 0.5 - 0.1), GREEN_CLOTH, 11, 4)
	for x: float in [-wide * 0.5 + 0.06, wide * 0.5 - 0.5]:
		kit.box(at + Vector3(x, 0, -deep * 0.5 + 0.06), at + Vector3(x + 0.44, 0.72, deep * 0.5 - 0.06), OAK)
	kit.wall(at + Vector3(-wide * 0.5, 0, -deep * 0.5), at + Vector3(wide * 0.5, 0.78, deep * 0.5), &"wood")


## A raised stand with a panelled front on every side but the back.
static func _pen(kit: CivicKit, area: Rect2, step: float, high: float) -> void:
	var f := LAW_FLOOR
	var low := Vector3(area.position.x, f, area.position.y)
	var top := Vector3(area.end.x, f + step, area.end.y)
	kit.block(low, top, OAK, 11, &"wood")
	kit.block(low + Vector3(0, step, 0), Vector3(top.x, f + step + high, low.z + 0.08), OAK, 11, &"wood")
	var inner := low.x if area.position.x > 0.0 else top.x - 0.08
	kit.block(Vector3(inner, f + step, low.z), Vector3(inner + 0.08, f + step + high, top.z - 0.9), OAK, 11, &"wood")
	kit.box(Vector3(low.x - 0.04, f + step + high, low.z - 0.04), Vector3(top.x + 0.04, f + step + high + 0.07, low.z + 0.14), DARK_OAK)
	kit.box(Vector3(inner - 0.05, f + step + high, low.z), Vector3(inner + 0.13, f + step + high + 0.07, top.z - 0.9), DARK_OAK)


# --- The Town Hall ---------------------------------------------------------------------------------------------------

static func town_hall(kit: CivicKit) -> void:
	kit.drape(-23.0, 0.0, 23.0, 7.0, CivicKit.FLAGS, 14)
	kit.paving(-23.0, 7.0, 23.0, 30.0, CivicKit.FLAGS, 13)
	kit.wall_paint(STONE, 11, TRIM, Color(0.14, 0.24, 0.24))
	# Eight round arches open into a walk along the front; the tower stands between them.
	for side: float in [-1.0, 1.0]:
		var a := 18.8 if side > 0.0 else -3.4
		var b := 3.4 if side > 0.0 else -18.8
		kit.arcade(Vector3(a, 0.04, 7.0), Vector3(b, 0.04, 7.0), 4, 0.8, 2.75, 4.9, 0.7)
		kit.facade(Vector3(a, 0.04, 10.4), Vector3(b, 0.04, 10.4), 1, 4.8, 3.85, [&"window_tall", &"door_double", &"window_tall", &"window_tall"])
		kit.box(Vector3(minf(a, b), 4.8, 7.6), Vector3(maxf(a, b), 5.0, 10.4), PLASTER, 11, 8)
		kit.wall(Vector3(minf(a, b), 4.8, 7.0), Vector3(maxf(a, b), 5.0, 10.4))
		for x: float in [6.0, 14.0]:
			kit.light(Vector3(side * x - 0.18, 4.35, 8.8), Vector3(side * x + 0.18, 4.7, 9.16), Color(1.0, 0.78, 0.50), 0.5, 3.6)
		# Ends of the walk, open for whoever walks through.
		var end := side * 18.8
		kit.wall_run(Vector3(minf(end, end + side * 0.4), 0.04, 7.0), Vector3(minf(end, end + side * 0.4), 0.04, 10.4), 0.4, 4.9, [[1.0, 2.9, 0.0, 3.2]], STONE)
	kit.wall(Vector3(-19.0, 0, 10.4), Vector3(19.0, 5.0, 24.0), &"stone")
	kit.mass(Vector3(-19.2, 4.94, 7.0), Vector3(19.2, 13.2, 24.0), 2, 3.84, [&"window_tall", &"balcony", &"window_tall"], [&"window_tall", &"window"], [&"window_tall", &"window"])
	for side: float in [-1.0, 1.0]:
		var x := side * 19.2
		kit.facade(Vector3(x, 0.04, 24.0 if side > 0.0 else 10.4), Vector3(x, 0.04, 10.4 if side > 0.0 else 24.0), 1, 4.9, 3.4, [&"window_tall"])
	kit.facade(Vector3(-19.2, 0.04, 24.0), Vector3(19.2, 0.04, 24.0), 1, 4.9, 3.84, [&"window", &"window", &"door", &"window"])
	kit.slab(-19.2, 19.2, 7.0, 24.0, 4.84, 0.24, 0.14)
	kit.slab(-19.2, 19.2, 7.0, 24.0, 13.2, 0.4, 0.4)
	kit.hip(-19.2, 19.2, 7.0, 24.0, 13.6, 0.82, 0.55)
	for x: float in [-13.0, -8.0, 8.0, 13.0]:  # dormers
		kit.box(Vector3(x - 0.85, 14.2, 8.2), Vector3(x + 0.85, 16.2, 11.4), STONE)
		kit.pane(Vector3(x, 15.2, 8.17), 1.1, 1.4, Vector3.FORWARD, 0.33)
		kit.gable(x - 0.95, x + 0.95, 8.3, 11.6, 16.2, 0.9, 0.18)
	for at: Vector2 in [Vector2(-16.5, 17.0), Vector2(16.5, 17.0), Vector2(6.0, 21.0)]:
		kit.box(Vector3(at.x - 0.5, 14.5, at.y - 0.4), Vector3(at.x + 0.5, 20.4, at.y + 0.4), STONE)
		kit.box(Vector3(at.x - 0.6, 20.4, at.y - 0.5), Vector3(at.x + 0.6, 20.6, at.y + 0.5), TRIM)
	_clock_tower(kit)
	kit.words("TOWN HALL", Vector3(0, 11.9, 5.52), 0.72, Color(0.18, 0.22, 0.22), 0.0, 0.0, &"title")
	# Flags over the balcony, and what stands on the square.
	kit.flag(Vector3(-9.4, 0.04, 5.8), 8.6)
	kit.flag(Vector3(9.4, 0.04, 5.8), 8.6, [Color(0.14, 0.32, 0.28), Color(0.80, 0.62, 0.26), Color(0.30, 0.14, 0.26)])
	kit.lamp(Vector3(-15.0, kit.ground(-15.0, 2.4) + 0.18, 2.4))
	kit.lamp(Vector3(15.0, kit.ground(15.0, 2.4) + 0.18, 2.4))
	for x: float in [-13.0, -6.6, 6.6, 13.0]:
		kit.bench(Vector3(x, 0.04, 8.9 + 0.8), 0.0, Vector2(8.0, 21.0), 0.4, 0, &"civilian" if x < 0.0 else &"office")
	kit.notice(Vector3(4.9, 0.04, 6.2), 0.0, "TOWN NOTICES", ["Council sits Tuesday at six", "Market dues fall on the first", "Lost: one accordion, brown", "Harbour lights: autumn order"])
	kit.prop(&"postbox", Vector3(-5.0, 0.04, 6.4))
	kit.bikes(Vector3(20.8, 0.04, 9.0), 90.0, 5)
	kit.prop(&"bin", Vector3(-11.4, 0.04, 6.4))
	kit.prop(&"bin", Vector3(20.8, 0.04, 6.0))
	for x: float in [-17.0, 17.0]:
		kit.prop(&"planter", Vector3(x, 0.04, 6.0))
	# The yard behind.
	kit.fence(Vector3(-23, 0, 29.8), Vector3(23, 0, 29.8), 2.0, SiteKit.DARK)
	kit.prop(&"skip", Vector3(-15.0, 0.04, 27.6), 90.0)
	for i in 3:
		kit.prop(&"bin", Vector3(-10.0 + i * 0.7, 0.04, 24.6))
	kit.prop(&"cabinet", Vector3(14.0, 0.04, 24.4), 180.0)
	var week := Vector2(8.0, 17.5)
	kit.spot(Vector3(-8.2, 0.04, 8.8), 80.0, &"Idle_Talking", &"office", week, 0.6, 1)
	kit.spot(Vector3(-9.4, 0.04, 8.9), 262.0, &"Idle_FoldArms", &"office", week, 0.6, 1)
	kit.spot(Vector3(11.6, 0.04, 7.0 + 2.2), 10.0, &"Idle_TalkingPhone", &"office", week, 0.5, 1)
	kit.spot(Vector3(4.9, 0.04, 4.9), 180.0, &"Stand", &"civilian", Vector2(8.0, 20.0), 0.45)
	for at: Array in [[-15.6, 9.0, 120.0, &"Stand"], [-16.6, 9.5, 300.0, &"Idle_Talking"], [7.4, 8.6, 95.0, &"Idle_Talking"], [8.6, 8.5, 275.0, &"Stand"], [16.0, 9.0, 180.0, &"Idle_FoldArms"], [2.4, 5.0, 320.0, &"Idle_TalkingPhone"]]:
		kit.spot(Vector3(at[0], 0.04 if at[1] > 7.0 else kit.ground(at[0], at[1]) + 0.18, at[1]), at[2], at[3], &"office" if at[0] > 0.0 else &"civilian", Vector2(8.5, 17.0), 0.75)
	CourtSites.beat(kit, [Vector2(-17, 8.6), Vector2(-5, 8.7), Vector2(-5, 9.6), Vector2(-17, 9.5)], 1.3, 0.4, &"office", week, 0.7, 1)
	# On Saturdays people marry here, and the guests stand about.
	for i in 9:
		var a := deg_to_rad(20.0 + i * 40.0)
		var out := Vector3(sin(a) * 2.6, 0, cos(a) * 1.5)
		kit.spot(Vector3(0, 0.0, 3.2) + out + Vector3.UP * (kit.ground(out.x, 3.2 + out.z) + 0.18), rad_to_deg(a), [&"Idle_Talking", &"Stand", &"Idle_FoldArms"][i % 3], &"lawyer" if i in [4, 5] else (&"office" if i % 2 else &"civilian"), Vector2(11.0, 15.0), 0.8, 2)


static func _clock_tower(kit: CivicKit) -> void:
	var z0 := 5.6
	var z1 := 12.4
	# The way in lies under the tower: a deep arch with the doors at the back of it.
	kit.arcade(Vector3(3.4, 0.04, z0), Vector3(-3.4, 0.04, z0), 1, 1.5, 2.6, 5.6, 2.2)
	kit.block(Vector3(-3.4, 0.04, z0 + 2.2), Vector3(3.4, 5.64, z1), STONE, 11, &"stone")
	kit.box(Vector3(-1.5, 0.05, z0 + 2.1), Vector3(1.5, 3.4, z0 + 2.2), Color(0.12, 0.24, 0.24))
	for x: float in [-1.4, 0.06]:
		for y: float in [0.25, 1.7]:
			kit.box(Vector3(x, y, z0 + 2.06), Vector3(x + 1.34, y + 1.3, z0 + 2.1), Color(0.15, 0.30, 0.30))
	kit.box(Vector3(-1.6, 0.04, z0 + 1.2), Vector3(1.6, 0.14, z0 + 2.2), TRIM)
	kit.box(Vector3(-1.7, 3.4, z0 + 2.0), Vector3(1.7, 3.6, z0 + 2.2), TRIM)
	kit.box(Vector3(-3.4, 5.64, z0), Vector3(3.4, 28.0, z1), STONE)
	kit.wall(Vector3(-3.4, 5.64, z0), Vector3(3.4, 28.0, z1))
	for x: float in [-3.4, 3.4]:  # quoins
		for z: float in [z0, z1]:
			for i in 22:
				var long := 0.55 if i % 2 else 0.36
				var y := 0.1 + i * 1.26
				kit.box(Vector3(minf(x - signf(x) * long, x + signf(x) * 0.06), y, minf(z, z) - (0.06 if z == z0 else 0.36)), Vector3(maxf(x - signf(x) * long, x + signf(x) * 0.06), y + 0.62, z + (0.36 if z == z0 else 0.06)), TRIM)
	for y: float in [13.4, 19.6, 27.6]:
		kit.slab(-3.4, 3.4, z0, z1, y, 0.36, 0.25)
	kit.box(Vector3(-1.7, 6.6, z0 - 1.1), Vector3(1.7, 6.8, z0), TRIM)
	kit.balustrade(Vector3(-1.65, 6.8, z0 - 1.0), Vector3(1.65, 6.8, z0 - 1.0), 0.9)
	var middle := (z0 + z1) * 0.5
	for side: Array in [[Vector3(0, 0, z0), Vector3.FORWARD], [Vector3(0, 0, z1), Vector3.BACK], [Vector3(3.4, 0, middle), Vector3.RIGHT], [Vector3(-3.4, 0, middle), Vector3.LEFT]]:
		var out: Vector3 = side[1]
		var foot: Vector3 = side[0]
		kit.clock(foot + Vector3.UP * 22.4 + out * 0.04, out, 1.55)
		for y: float in ([8.6, 16.4] if out == Vector3.FORWARD else [16.4]):
			kit.window_on(foot + Vector3.UP * (y - 1.4), out, 1.4, 2.8)
		var hole := CivicKit.on_wall(foot + Vector3.UP * 25.6, out)  # louvres of the bell room
		for x: float in [-1.2, 1.2]:
			kit.tilted(hole, Vector3(x - 0.75, -1.1, 0.0), Vector3(x + 0.75, 1.4, 0.05), SiteKit.DARK)
			for i in 7:
				kit.tilted(hole, Vector3(x - 0.75, -1.0 + i * 0.34, 0.05), Vector3(x + 0.75, -0.84 + i * 0.34, 0.14), CivicKit.LEAD)
	kit.spire(Vector3(0, 27.96, middle), 3.9, 10.0)
	kit.rod(Vector3(0, 37.8, middle), Vector3(0, 40.0, middle), 0.05, CivicKit.GOLD)
	kit.ball(Vector3(0, 38.2, middle), 0.26, CivicKit.GOLD)
	kit.box(Vector3(-0.7, 39.3, middle - 0.03), Vector3(0.5, 39.55, middle + 0.03), CivicKit.GOLD)


# --- The Library -----------------------------------------------------------------------------------------------------

static func library(kit: CivicKit) -> void:
	var f := BOOK_FLOOR
	var tall := 7.2
	kit.drape(-20.0, 0.0, 20.0, 8.0, CivicKit.FLAGS, 14)
	kit.paving(-20.0, 8.0, 20.0, 28.0, CivicKit.FLAGS, 13)
	kit.block(Vector3(-17.4, 0, 9.6), Vector3(17.4, f, 26.8), TRIM, 11, &"stone")
	kit.steps(-2.6, 2.6, 8.2, 9.6, 0.04, f)
	kit.ramp(-9.4, -2.6, 8.3, 9.6, 0.04, f)
	# Nine bays of 3.6 m between piers: the middle one is the door, the others are windows to the full height of the reading room.
	var gaps: Array = []
	for i in 9:
		var x := 0.6 + i * 3.7 + 0.5
		gaps.append([x, x + 2.7, 0.0 if i == 4 else 0.9, 2.9 if i == 4 else 5.4])
	kit.wall_run(Vector3(-17.0, f, 10.0), Vector3(17.0, f, 10.0), 0.4, 8.4, gaps, STONE)
	for i in 9:
		var x := -17.0 + 1.1 + i * 3.7 + 1.35
		# A round head over each, filled with carved stone or glass.
		kit.face(Vector3(x + 1.35, f + 5.4, 9.94), Vector3(x - 1.35, f + 5.4, 9.94), Vector3(x - 1.35, f + 5.5, 9.94), Vector3(x + 1.35, f + 5.5, 9.94), TRIM)
		for k in 10:
			var a := PI * k / 10.0
			var b := PI * (k + 1) / 10.0
			kit.rod(Vector3(x + cos(a) * 1.42, f + 5.45 + sin(a) * 1.42, 9.96), Vector3(x + cos(b) * 1.42, f + 5.45 + sin(b) * 1.42, 9.96), 0.11, TRIM, 5)
			if k % 2 == 0:
				var c := PI * (k + 2) / 10.0
				var lit := Vector2(0.05, 1.3)  # by day dark glass, at night the light of the room
				kit.parts.glow.quad(kit.xf * Vector3(x, f + 5.45, 9.97), kit.xf * Vector3(x + cos(c) * 1.36, f + 5.45 + sin(c) * 1.36, 9.97),
					kit.xf * Vector3(x + cos(b) * 1.36, f + 5.45 + sin(b) * 1.36, 9.97), kit.xf * Vector3(x + cos(a) * 1.36, f + 5.45 + sin(a) * 1.36, 9.97), Color(1.0, 0.80, 0.52), lit, lit, lit, lit)
		if i == 4:
			kit.glazing(Vector3(x + 1.35, f + 2.9, 10.2), Vector3(x - 1.35, f + 2.9, 10.2), 2.5, 3, 2)
		else:
			kit.glazing(Vector3(x + 1.35, f + 0.9, 10.2), Vector3(x - 1.35, f + 0.9, 10.2), 4.5, 3, 4)
			kit.box(Vector3(x - 1.5, f + 0.76, 9.86), Vector3(x + 1.5, f + 0.9, 10.0), TRIM)
	for i in 10:
		var x := -17.0 + 0.55 + i * 3.7 - 0.3
		kit.box(Vector3(x - 0.3, f, 9.82), Vector3(x + 0.3, f + 8.0, 10.0), TRIM)
	kit.box(Vector3(-1.5, f + 2.86, 9.8), Vector3(1.5, f + 3.0, 10.1), TRIM)
	kit.wall_paint(STONE, 11, TRIM, Color(0.14, 0.24, 0.24))
	kit.wall_run(Vector3(-17.0, f, 10.4), Vector3(-17.0, f, 26.5), 0.4, 8.4, [], STONE)
	kit.wall_run(Vector3(16.6, f, 10.4), Vector3(16.6, f, 26.5), 0.4, 8.4, [], STONE)
	kit.wall_run(Vector3(-16.6, f, 26.1), Vector3(16.6, f, 26.1), 0.4, 8.4, [], STONE)
	for i in 9:  # above the shelves on the other three sides
		kit.window_on(Vector3(-14.8 + i * 3.7, f + 3.9, 26.5), Vector3.BACK, 1.7, 3.2, 0.6)
		if i < 4:
			for side: float in [-1.0, 1.0]:
				kit.window_on(Vector3(side * 17.0, f + 3.9, 12.4 + i * 3.9), Vector3(side, 0, 0), 1.7, 3.2, 0.6)
	kit.slab(-17.0, 17.0, 10.0, 26.5, f + 8.4, 0.5, 0.4)
	kit.wall(Vector3(-17.0, f + 7.4, 10.0), Vector3(17.0, f + 8.9, 26.5))
	kit.hip(-17.0, 17.0, 10.0, 26.5, f + 8.9, 0.48, 0.6)
	kit.box(Vector3(-7.0, f + 11.6, 16.6), Vector3(7.0, f + 13.4, 19.9), STONE)  # a lantern along the ridge
	for x: float in [-1.0, 1.0]:
		kit.pane(Vector3(0, f + 12.5, 16.55 if x < 0.0 else 19.95), 13.0, 1.3, Vector3.FORWARD if x < 0.0 else Vector3.BACK, 0.33)
	kit.hip(-7.0, 7.0, 16.6, 19.9, f + 13.4, 0.5, 0.35)
	kit.words("COURT HILL LIBRARY", Vector3(0, f + 7.55, 9.78), 0.58, Color(0.20, 0.22, 0.21), 0.0, 0.0, &"title")
	_reading_room(kit, f, tall)
	# In front: a place to sit with what one borrowed.
	for x: float in [5.4, 10.4, 14.0]:
		kit.bench(Vector3(x, 0.04, 9.0), 0.0, Vector2(9.0, 20.0), 0.4)
	kit.bikes(Vector3(-14.4, 0.04, 8.9), 0.0, 5)
	kit.prop(&"bin", Vector3(3.6, 0.04, 9.1))
	kit.lamp(Vector3(-11.0, kit.ground(-11.0, 4.0) + 0.18, 4.0))
	kit.lamp(Vector3(11.0, kit.ground(11.0, 4.0) + 0.18, 4.0))
	kit.block(Vector3(3.0, f, 9.62), Vector3(3.7, f + 1.2, 9.98), Color(0.14, 0.26, 0.28), 11, &"metal")
	kit.box(Vector3(3.08, f + 0.86, 9.6), Vector3(3.62, f + 0.96, 9.62), SiteKit.DARK)
	kit.words("RETURNS", Vector3(3.35, f + 1.07, 9.6), 0.11, Color(0.92, 0.88, 0.76), 0.0)
	kit.notice(Vector3(7.8, 0.04, 9.3), 0.0, "AT THE LIBRARY", ["Open 9 to 20, Sundays 10 to 17", "Maps of the old tramways, room 2", "Reading aloud: Thursdays at four", "Please do not feed the cat"])
	for x: float in [-1.0, 1.0]:
		kit.prop(&"planter", Vector3(x * 3.4 if x > 0.0 else -10.4, 0.04, 6.6))
		kit.wall_lantern(Vector3(x * 1.85, f + 2.5, 9.82), Vector3.FORWARD)
	kit.spot(Vector3(4.4, 0.04, 7.2), 60.0, &"Idle_Talking", &"civilian", Vector2(9.0, 20.0), 0.5)
	kit.spot(Vector3(3.4, 0.04, 7.6), 250.0, &"Idle_Talking", &"office", Vector2(9.0, 20.0), 0.5)


static func _books(kit: CivicKit, at: Transform3D, wide: float, high: float) -> void:
	const SPINES := [Color(0.42, 0.14, 0.10), Color(0.16, 0.26, 0.24), Color(0.58, 0.46, 0.28), Color(0.18, 0.22, 0.34), Color(0.66, 0.60, 0.48), Color(0.30, 0.20, 0.14)]
	kit.tilted(at, Vector3(-wide * 0.5, 0, -0.04), Vector3(wide * 0.5, high, 0.0), DARK_OAK, 11, 32)
	for x: float in [-wide * 0.5, wide * 0.5 - 0.05]:
		kit.tilted(at, Vector3(x, 0, -0.34), Vector3(x + 0.05, high, 0.0), OAK)
	var levels := int(high / 0.4)
	for i in levels + 1:
		var y := i * (high - 0.04) / levels
		kit.tilted(at, Vector3(-wide * 0.5, y, -0.34), Vector3(wide * 0.5, y + 0.035, 0.0), OAK, 11, 4 + 8 + 32)
		if i == levels:
			break
		var x := -wide * 0.5 + 0.08
		while x < wide * 0.5 - 0.3:
			# A run of books that belong together: one box is enough for them.
			var run := kit.random.randf_range(0.16, 0.42)
			if kit.random.randf() < 0.9:
				kit.tilted(at, Vector3(x, y + 0.035, -0.31 + kit.random.randf() * 0.05), Vector3(minf(x + run, wide * 0.5 - 0.06), y + kit.random.randf_range(0.24, 0.34), -0.05),
					SPINES[kit.random.randi() % SPINES.size()] * kit.random.randf_range(0.8, 1.2), 11, 32 + 4)
			x += run + 0.012


static func _reading_room(kit: CivicKit, f: float, tall: float) -> void:
	kit.indoors()
	kit.box(Vector3(-16.6, f - 0.05, 10.0), Vector3(16.6, f + 0.012, 26.1), Color(0.46, 0.32, 0.20), 11, 4)
	for i in 40:
		var x := -16.6 + i * 0.83
		kit.box(Vector3(x, f, 10.4), Vector3(x + 0.815, f + 0.02, 26.1), OAK * kit.random.randf_range(0.88, 1.14), 11, 4)
	kit.box(Vector3(-1.4, f + 0.02, 10.5), Vector3(1.4, f + 0.032, 25.6), Color(0.36, 0.11, 0.10), 11, 4)
	var gaps: Array = []
	for i in 9:
		var x := 0.7 + i * 3.7
		gaps.append([x, x + 2.7, 0.0 if i == 4 else 0.9, 5.4])
	kit.wall_run(Vector3(-16.6, f, 10.4), Vector3(16.6, f, 10.4), 0.05, tall, gaps, PLASTER, 11, false)
	for skin: Array in [[Vector3(-16.6, f, 10.4), Vector3(-16.6, f, 26.1)], [Vector3(16.55, f, 10.4), Vector3(16.55, f, 26.1)], [Vector3(-16.6, f, 26.05), Vector3(16.6, f, 26.05)]]:
		kit.wall_run(skin[0], skin[1], 0.05, tall, [], PLASTER, 11, false)
	kit.face(Vector3(-16.6, f + tall, 10.4), Vector3(16.6, f + tall, 10.4), Vector3(16.6, f + tall, 26.1), Vector3(-16.6, f + tall, 26.1), Color(0.90, 0.88, 0.82))
	for i in 8:
		var x := -12.95 + i * 3.7
		kit.box(Vector3(x - 0.16, f + tall - 0.4, 10.4), Vector3(x + 0.16, f + tall, 26.1), Color(0.76, 0.72, 0.62), 11, 63 - 4)
	for z: float in [14.4, 18.4, 22.4]:
		kit.box(Vector3(-16.6, f + tall - 0.3, z - 0.12), Vector3(16.6, f + tall, z + 0.12), Color(0.76, 0.72, 0.62), 11, 63 - 4)
	# Books all round the back and the ends, with a gallery above them.
	for i in 8:
		var x := -14.0 + i * 4.0
		_books(kit, Transform3D(Basis.IDENTITY, Vector3(x, f, 26.0)), 3.8, 2.8)
		_books(kit, Transform3D(Basis.IDENTITY, Vector3(x, f + 3.2, 26.0)), 3.8, 2.4)
	kit.wall(Vector3(-16.0, f, 25.62), Vector3(16.0, f + 6.0, 26.1), &"wood")
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var turn := CivicKit.turned(Vector3(side * 16.5, f, 13.6 + i * 4.2), 90.0 * side)
			_books(kit, turn, 3.9, 2.8)
		kit.wall(Vector3(minf(side * 16.1, side * 16.6), f, 11.6), Vector3(maxf(side * 16.1, side * 16.6), f + 2.8, 24.0), &"wood")
	kit.block(Vector3(-16.6, f + 3.0, 24.7), Vector3(16.6, f + 3.14, 26.1), DARK_OAK, 11, &"wood")
	kit.railing(Vector3(-16.5, f + 3.14, 24.75), Vector3(16.5, f + 3.14, 24.75), 1.0, Color(0.16, 0.15, 0.12), false)
	for i in 5:
		kit.column(Vector3(-14.0 + i * 7.0, f, 24.8), 0.09, 0.09, 3.0, SiteKit.DARK, 8)
	# Cases that stand out into the room, and between them the long tables.
	for side: float in [-1.0, 1.0]:
		for z: float in [14.6, 18.6, 22.4]:
			for turn: float in [0.0, 180.0]:
				_books(kit, CivicKit.turned(Vector3(side * 13.2, f, z), turn), 3.0, 2.2)
			kit.wall(Vector3(side * 13.2 - 1.5, f, z - 0.36), Vector3(side * 13.2 + 1.5, f + 2.2, z + 0.36), &"wood")
			kit.box(Vector3(side * 13.2 - 1.55, f + 2.2, z - 0.38), Vector3(side * 13.2 + 1.55, f + 2.27, z + 0.38), DARK_OAK)
	var open := Vector2(9.0, 20.0)
	for side: float in [-1.0, 1.0]:
		for z: float in ([17.6, 21.6] if side < 0.0 else [13.4, 17.6, 21.6]):
			var at := Vector3(side * 6.4, f, z)
			_desk(kit, at, 5.0, 1.3)
			for i in 3:
				var x := at.x - 1.7 + i * 1.7
				kit.column(Vector3(x, f + 0.78, z), 0.07, 0.03, 0.05, CivicKit.GOLD, 8, 11, false)
				kit.rod(Vector3(x, f + 0.8, z), Vector3(x, f + 1.14, z), 0.012, CivicKit.GOLD, 4)
				kit.box(Vector3(x - 0.17, f + 1.14, z - 0.08), Vector3(x + 0.17, f + 1.22, z + 0.08), Color(0.10, 0.34, 0.22))
				kit.light(Vector3(x - 0.15, f + 1.125, z - 0.06), Vector3(x + 0.15, f + 1.14, z + 0.06), Color(1.0, 0.86, 0.6), 2.2, 2.4)
				for face: float in [-1.0, 1.0]:
					var seat := Vector3(x + 0.2, f, z + face * 0.98)
					kit.box(seat + Vector3(-0.21, 0.43, -0.2), seat + Vector3(0.21, 0.47, 0.2), OAK)
					kit.box(seat + Vector3(-0.2, 0.47, face * 0.2 - 0.02), seat + Vector3(0.2, 0.95, face * 0.2 + 0.02), OAK)
					for leg: Vector2 in [Vector2(-0.18, -0.17), Vector2(0.18, -0.17), Vector2(-0.18, 0.17), Vector2(0.18, 0.17)]:
						kit.rod(seat + Vector3(leg.x, 0, leg.y), seat + Vector3(leg.x, 0.44, leg.y), 0.018, DARK_OAK, 4)
					if (i + int(z) + int(face)) % 3 == 0:
						kit.box(Vector3(x - 0.1, f + 0.785, z + face * 0.3 - 0.14), Vector3(x + 0.32, f + 0.81, z + face * 0.3 + 0.14), Color(0.88, 0.85, 0.76))
					kit.spot(seat, 0.0 if face > 0.0 else 180.0, &"Sitting_Idle", [&"civilian", &"office", &"civilian"][i], open, 0.42, 0, false)
	# The desk where books go out and come back, by the door.
	kit.block(Vector3(-6.6, f, 13.9), Vector3(-2.6, f + 1.05, 14.5), OAK, 11, &"wood")
	kit.box(Vector3(-6.7, f + 1.05, 13.8), Vector3(-2.5, f + 1.1, 14.6), DARK_OAK)
	kit.block(Vector3(-6.6, f, 14.5), Vector3(-6.2, f + 1.05, 16.0), OAK, 11, &"wood")
	for i in 6:
		kit.box(Vector3(-6.5 + i * 0.66, f + 0.15, 13.87), Vector3(-5.92 + i * 0.66, f + 0.92, 13.9), OAK.darkened(0.16))
	for i in 7:
		kit.box(Vector3(-6.1 + (i / 4) * 0.5, f + 1.1 + (i % 4) * 0.045, 14.0), Vector3(-5.8 + (i / 4) * 0.5, f + 1.14 + (i % 4) * 0.045, 14.4), [Color(0.42, 0.14, 0.10), Color(0.16, 0.26, 0.24), Color(0.58, 0.46, 0.28)][i % 3])
	kit.box(Vector3(-3.4, f + 1.1, 14.1), Vector3(-2.9, f + 1.42, 14.18), SiteKit.DARK)
	kit.words("LENDING", Vector3(-4.6, f + 0.55, 13.85), 0.2, CivicKit.GOLD, 0.0, 0.0, &"title")
	# A globe in the middle of the carpet's end, and a round clock over the gallery.
	kit.column(Vector3(0, f, 23.4), 0.34, 0.1, 0.6, DARK_OAK, 10)
	kit.ball(Vector3(0, f + 1.06, 23.4), 0.46, Color(0.24, 0.38, 0.40), 14)
	kit.wall(Vector3(-0.45, f, 22.95), Vector3(0.45, f + 1.5, 23.85), &"wood")
	var lamps: Array[Vector3] = []
	for at: Vector3 in [Vector3(-6.4, f + 4.6, 15.6), Vector3(6.4, f + 4.6, 15.6), Vector3(-6.4, f + 4.6, 21.6), Vector3(6.4, f + 4.6, 21.6)]:
		lamps.append(kit.pendant(at, f + tall, 0.6, Color(0.60, 0.48, 0.24)))
	kit.outdoors()
	kit.room(kit.site.id, kit.lining, Vector3(-16.6, f, 10.4), Vector3(16.6, f + tall, 26.1), lamps)
	kit.spot(Vector3(11.0, f + 0.02, 16.4), 200.0, &"Stand", &"office", open, 0.5, 0, false)
	kit.spot(Vector3(-11.0, f + 0.02, 24.4), 180.0, &"Stand", &"civilian", open, 0.5, 0, false)
	kit.spot(Vector3(4.0, f + 0.02, 24.6), 175.0, &"Idle_FoldArms", &"civilian", open, 0.4, 0, false)


# --- The Market Hall ---------------------------------------------------------------------------------------------------

const IRON := Color(0.10, 0.20, 0.20)
const WARES := [["CALLOW & SON", "FRUIT"], ["THE COLD SLAB", "FISH"], ["RENNET", "CHEESE"], ["ORRIN'S OVEN", "BREAD"], ["BLOOM ROW", "FLOWERS"], ["HOOK & EYE", "CLOTH"],
	["SMOKE LANE", "HAMS"], ["THREE HENS", "EGGS"], ["PEPPER QUAY", "SPICE"], ["ODD POTS", "CROCKERY"], ["MOSS & BARK", "HONEY"], ["LAST CUP", "TEA"]]


static func market_hall(kit: CivicKit) -> void:
	var z0 := 5.0
	var z1 := 31.0
	kit.drape(-23.0, 0.0, 23.0, 5.0, CivicKit.FLAGS, 14)
	kit.paving(-23.0, 5.0, 23.0, 34.0, CivicKit.FLAGS, 14)
	# Stone ends with three open arches, brick sides with a row of windows.
	for z: float in [z0, z1 - 0.5]:
		for run: Array in [[21.0, 7.6, 2], [7.4, -7.4, 1 if z > 10.0 else 3], [-7.6, -21.0, 2]]:
			if run[2] == 2:
				kit.wall_run(Vector3(minf(run[0], run[1]), 0.04, z), Vector3(maxf(run[0], run[1]), 0.04, z), 0.5, 6.4, [[1.2, 5.4, 1.1, 4.4], [8.0, 12.2, 1.1, 4.4]], STONE)
				for x: float in [1.2, 8.0]:
					var a := minf(run[0], run[1]) + x
					kit.glazing(Vector3(a + 4.2, 1.14, z + 0.25), Vector3(a, 1.14, z + 0.25), 3.3, 4, 3, IRON)
					kit.box(Vector3(a - 0.15, 1.0, z - 0.1), Vector3(a + 4.35, 1.14, z + 0.6), TRIM)
			elif run[2] == 3:
				kit.arcade(Vector3(run[0], 0.04, z), Vector3(run[1], 0.04, z), 3, 0.9, 3.1, 7.4, 0.5)
			else:
				kit.wall_run(Vector3(run[1], 0.04, z), Vector3(run[0], 0.04, z), 0.5, 7.4, [[5.4, 9.4, 0.0, 3.6]], STONE)
				kit.box(Vector3(-2.2, 3.4, z + 0.05), Vector3(2.2, 3.64, z + 0.6), IRON)
	for x: float in [-21.0, 20.5]:
		var gaps: Array = []
		for i in 5:
			gaps.append([1.0 + i * 5.2, 4.2 + i * 5.2, 1.6, 4.6])
		kit.wall_run(Vector3(x, 0.04, z0), Vector3(x, 0.04, z1), 0.5, 6.4, gaps, Color(0.95, 0.88, 0.82), 4)
		for i in 5:
			var z := z0 + 1.0 + i * 5.2
			var middle := x + 0.25
			if x > 0.0:
				kit.glazing(Vector3(middle, 1.64, z + 3.2), Vector3(middle, 1.64, z), 3.0, 3, 3, IRON)
			else:
				kit.glazing(Vector3(middle, 1.64, z), Vector3(middle, 1.64, z + 3.2), 3.0, 3, 3, IRON)
			kit.box(Vector3(x - 0.08, 1.5, z - 0.1), Vector3(x + 0.58, 1.64, z + 3.3), TRIM)
	kit.slab(-21.0, -7.4, z0, z0 + 0.5, 5.9, 0.3, 0.14)
	kit.slab(7.4, 21.0, z0, z0 + 0.5, 5.9, 0.3, 0.14)
	kit.words("MARKET HALL", Vector3(0, 6.55, z0 - 0.06), 0.85, Color(0.18, 0.22, 0.22), 0.0, 0.0, &"title")
	_iron_roof(kit, z0, z1)
	kit.wall(Vector3(-21, 6.44, z0), Vector3(21, 6.9, z0 + 0.5))
	_stalls(kit)
	# Outside: barrows, crates, the clock over the arches and where the vans unload.
	kit.clock(Vector3(0, 9.75, z0 - 0.2), Vector3.FORWARD, 0.85)
	kit.lamp(Vector3(-12.0, kit.ground(-12, 1.6) + 0.18, 1.6))
	kit.lamp(Vector3(12.0, kit.ground(12, 1.6) + 0.18, 1.6))
	for x: float in [-18.0, -13.0]:
		kit.prop(&"stall", Vector3(x, 0.04, 3.9))
		kit.spot(Vector3(x, 0.04, 4.7), 0.0, &"Idle_Talking", &"shopkeeper", Vector2(6.5, 14.0), 0.95, 3, false)
		kit.spot(Vector3(x + 0.6, 0.16, 2.2), 190.0, &"Stand", &"civilian", Vector2(7.5, 14.0), 0.7, 3)
	kit.prop(&"produce", Vector3(-15.4, 0.04, 4.2))
	kit.prop(&"stall", Vector3(13.4, 0.04, 3.9))
	kit.spot(Vector3(13.4, 0.04, 4.7), 0.0, &"Idle_FoldArms", &"shopkeeper", Vector2(6.5, 14.0), 0.95, 3, false)
	kit.bench(Vector3(9.4, 0.04, 4.2), 0.0, Vector2(7.0, 20.0), 0.45)
	kit.bench(Vector3(-9.0, 0.04, 4.2), 0.0, Vector2(7.0, 20.0), 0.45)
	kit.bikes(Vector3(18.4, 0.04, 3.9), 0.0, 5)
	kit.prop(&"bin", Vector3(7.6, 0.04, 4.2))
	kit.prop(&"bin", Vector3(-7.4, 0.04, 4.2))
	kit.prop(&"board", Vector3(3.2, 0.16, 3.0), 10.0)
	for i in 4:
		kit.prop([&"crate", &"pallets", &"crate", &"barrels"][i], Vector3(8.0 + i * 2.2, 0.04, 32.6), i * 13.0)
	kit.prop(&"skip", Vector3(-12.0, 0.04, 32.6), 90.0)
	kit.spot(Vector3(4.4, 0.04, 32.4), 250.0, &"Idle_FoldArms", &"dockworker", Vector2(5.0, 12.0), 0.6)
	CourtSites.beat(kit, [Vector2(0, 32.4), Vector2(0, 24), Vector2(-3.6, 23), Vector2(0, 24)], 1.5, 0.6, &"dockworker", Vector2(5.0, 14.0), 0.8)


## Iron columns, a glazed nave with a round roof, and a lean-to of slate over each aisle.
static func _iron_roof(kit: CivicKit, z0: float, z1: float) -> void:
	const BAYS := 5
	for i in BAYS + 1:
		var z := lerpf(z0 + 0.25, z1 - 0.25, float(i) / BAYS)
		for x: float in [-7.4, 7.4]:
			if i > 0 and i < BAYS:
				kit.column(Vector3(x, 0.04, z), 0.24, 0.2, 0.7, IRON, 10)
				kit.column(Vector3(x, 0.74, z), 0.13, 0.12, 5.9, IRON, 10)
				for end: float in [-1.0, 1.0]:  # brackets
					kit.rod(Vector3(x, 5.0, z), Vector3(x + end * 1.3, 6.5, z), 0.05, IRON)
					kit.rod(Vector3(x, 5.0, z), Vector3(x, 6.5, z + end * 1.3), 0.05, IRON)
			kit.rod(Vector3(x, 6.6, z), Vector3(x, 9.2, z), 0.1, IRON, 6)
			kit.rod(Vector3(x, 7.8, z), Vector3(signf(x) * 20.9, 6.3, z), 0.09, IRON, 5)
			kit.rod(Vector3(x, 6.5, z), Vector3(signf(x) * 20.9, 6.2, z), 0.05, IRON, 4)
		# The rib of the nave, half round.
		var last := Vector3(7.4, 9.2, z)
		for k in range(1, 11):
			var a := PI * k / 10.0
			var next := Vector3(cos(a) * 7.4, 9.2 + sin(a) * 4.0, z)
			kit.rod(last, next, 0.1, IRON, 5)
			last = next
		kit.rod(Vector3(-7.4, 9.2, z), Vector3(7.4, 9.2, z), 0.03, IRON, 4)
		kit.rod(Vector3(0, 9.2, z), Vector3(0, 13.2, z), 0.025, IRON, 4)
	for x: float in [-7.4, 7.4]:
		for y: float in [6.6, 7.9, 9.2]:
			kit.box(Vector3(x - 0.1, y - 0.12, z0), Vector3(x + 0.1, y + 0.12, z1), IRON)
		for i in 13:
			var z := lerpf(z0, z1, i / 13.0)
			kit.box(Vector3(x - 0.04, 7.9, z), Vector3(x + 0.04, 9.2, z + 0.07), IRON)
		kit.parts.clear.quad(kit.xf * Vector3(x, 7.9, z0), kit.xf * Vector3(x, 7.9, z1), kit.xf * Vector3(x, 9.2, z1), kit.xf * Vector3(x, 9.2, z0), Color.WHITE)
		var s := signf(x)
		# Slate over the aisle, boards below it.
		var a := Vector3(s * 21.5, 6.45, z0 - 0.3)
		var b := Vector3(s * 7.4, 7.95, z0 - 0.3)
		var c := Vector3(s * 7.4, 7.95, z1 + 0.3)
		var d := Vector3(s * 21.5, 6.45, z1 + 0.3)
		var under := Vector3.DOWN * 0.14
		if s > 0.0:
			kit.face(d, a, b, c, CivicKit.SLATE, 7)
			kit.face(a + under, d + under, c + under, b + under, Color(0.62, 0.55, 0.42))
		else:
			kit.face(a, d, c, b, CivicKit.SLATE, 7)
			kit.face(d + under, a + under, b + under, c + under, Color(0.62, 0.55, 0.42))
		kit.rod(a, d, 0.09, SiteKit.DARK, 5)
		for z: float in [z0 - 0.3, z1 + 0.3]:
			kit.rod(Vector3(s * 21.5, 6.4, z), Vector3(s * 7.4, 7.9, z), 0.1, TRIM, 4)
		for z: float in [z0 + 0.02, z1 - 0.02]:  # the wall under the slope
			var p := Vector3(s * 21.0, 6.4, z)
			var q := Vector3(s * 7.4, 6.4, z)
			for turn in 2:
				if turn == 0:
					kit.face(p, q, q + Vector3.UP * 1.45, p, STONE)
				else:
					kit.face(q, p, p, q + Vector3.UP * 1.45, STONE)
	# Glass over the nave, sheet by sheet between the ribs, with slate at its foot on both sides.
	for k in 10:
		var a := PI * k / 10.0
		var b := PI * (k + 1) / 10.0
		var p := Vector3(cos(a) * 7.4, 9.2 + sin(a) * 4.0, 0)
		var q := Vector3(cos(b) * 7.4, 9.2 + sin(b) * 4.0, 0)
		if k in [0, 9]:
			kit.face(p + Vector3(0, 0, z1), p + Vector3(0, 0, z0), q + Vector3(0, 0, z0), q + Vector3(0, 0, z1), CivicKit.SLATE, 7)
			kit.face(p + Vector3(0, -0.05, z0), p + Vector3(0, -0.05, z1), q + Vector3(0, -0.05, z1), q + Vector3(0, -0.05, z0), Color(0.62, 0.55, 0.42))
		else:
			kit.parts.clear.quad(kit.xf * (p + Vector3(0, 0, z1)), kit.xf * (p + Vector3(0, 0, z0)), kit.xf * (q + Vector3(0, 0, z0)), kit.xf * (q + Vector3(0, 0, z1)), Color.WHITE)
			kit.rod(q + Vector3(0, 0, z0), q + Vector3(0, 0, z1), 0.03, IRON, 3)
	for i in 26:
		var z := lerpf(z0 + 0.5, z1 - 0.5, i / 25.0)
		for k in range(1, 9):
			var a := PI * k / 10.0
			var b := PI * (k + 1) / 10.0
			kit.rod(Vector3(cos(a) * 7.42, 9.2 + sin(a) * 4.02, z), Vector3(cos(b) * 7.42, 9.2 + sin(b) * 4.02, z), 0.018, IRON, 3)
	# The fans of glass in both gables.
	for z: float in [z0 + 0.2, z1 - 0.2]:
		for k in range(0, 10, 2):
			var pts: Array[Vector3] = []
			for j in 3:
				var a := PI * (k + j) / 10.0
				pts.append(Vector3(cos(a) * 7.3, 9.2 + sin(a) * 3.95, z))
			kit.parts.clear.quad(kit.xf * Vector3(0, 9.2, z), kit.xf * pts[0], kit.xf * pts[1], kit.xf * pts[2], Color.WHITE)
		for k in range(1, 10):
			var a := PI * k / 10.0
			kit.rod(Vector3(cos(a) * 1.4, 9.2 + sin(a) * 0.9, z), Vector3(cos(a) * 7.35, 9.2 + sin(a) * 3.98, z), 0.045, IRON, 4)
		kit.box(Vector3(-7.4, 7.4, z - 0.2), Vector3(7.4, 7.9, z + 0.2), IRON)
		for i in 10:
			kit.box(Vector3(-7.4 + i * 1.644, 7.9, z - 0.05), Vector3(-7.32 + i * 1.644, 9.2, z + 0.05), IRON)
		kit.box(Vector3(-7.4, 9.1, z - 0.08), Vector3(7.4, 9.3, z + 0.08), IRON)
		kit.parts.clear.quad(kit.xf * Vector3(7.4, 7.9, z), kit.xf * Vector3(-7.4, 7.9, z), kit.xf * Vector3(-7.4, 9.1, z), kit.xf * Vector3(7.4, 9.1, z), Color.WHITE)


static func _stalls(kit: CivicKit) -> void:
	kit.indoors()
	var day := Vector2(6.5, 14.0)
	var n := 0
	for x: float in [-16.9, -10.4, 10.4, 16.9]:  # the iron columns stand at 7.4, so the nave stays free
		for row in 3:
			var z := 9.2 + row * 7.8
			_stall(kit, Vector3(x, 0.05, z), n)
			var y := 0.06
			var side := -1.0 if row % 2 else 1.0
			kit.spot(Vector3(x, y, z), 0.0 if n % 3 else 180.0, [&"Idle_Talking", &"Idle_FoldArms", &"Stand"][n % 3], &"shopkeeper", day, 0.9, 0, false)
			kit.spot(Vector3(x + side * 0.8, y, z - 2.6), 180.0, &"Stand" if n % 2 else &"Idle_Talking", &"civilian", Vector2(7.5, 14.0), 0.4, 0, false)
			kit.spot(Vector3(x - side * 0.6, y, z + 2.6), 0.0, &"Idle_Talking" if n % 2 else &"Stand", [&"civilian", &"office"][n % 2], Vector2(7.0, 14.0), 0.35, 0, false)
			n += 1
	for x: float in [-4.4, 4.4]:
		for z: float in [10.2, 14.4, 22.0, 26.0]:
			kit.table(Vector3(x, 0.045, z), z * 23.0 + x * 9.0, Vector2(7.0, 14.5), 0.5)
	# In the middle a round bar where they pour coffee.
	kit.column(Vector3(0, 0.05, 17.4), 1.95, 1.95, 1.05, IRON, 16, 11, false)
	kit.column(Vector3(0, 1.1, 17.4), 2.15, 2.15, 0.07, OAK, 16, 11, false)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		kit.barrier(Vector3(cos(a - 0.39) * 2.0, 0.05, 17.4 + sin(a - 0.39) * 2.0), Vector3(cos(a + 0.39) * 2.0, 0.05, 17.4 + sin(a + 0.39) * 2.0), 1.1, 0.12)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		kit.rod(Vector3(cos(a) * 1.8, 1.1, 17.4 + sin(a) * 1.8), Vector3(cos(a) * 1.8, 2.9, 17.4 + sin(a) * 1.8), 0.04, IRON)
	kit.column(Vector3(0, 2.9, 17.4), 2.4, 1.9, 0.35, Color(0.46, 0.14, 0.10), 16, 11, false)
	for i in 8:  # its lining, seen from below
		var p := Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * 2.4 + Vector3(0, 2.9, 17.4)
		var m := Vector3(cos(TAU * (i + 0.5) / 8.0), 0, sin(TAU * (i + 0.5) / 8.0)) * 2.4 + Vector3(0, 2.9, 17.4)
		var q := Vector3(cos(TAU * (i + 1) / 8.0), 0, sin(TAU * (i + 1) / 8.0)) * 2.4 + Vector3(0, 2.9, 17.4)
		kit.face(p, m, q, Vector3(0, 2.9, 17.4), PLASTER)
	kit.box(Vector3(-0.5, 1.17, 18.6), Vector3(0.5, 1.7, 19.1), SiteKit.STEEL)
	for i in 6:
		kit.column(Vector3(-1.0 + i * 0.17, 1.17, 15.9 + 0.03 * i), 0.04, 0.05, 0.1, Color(0.85, 0.82, 0.74), 8, 11, false)
	kit.box(Vector3(-1.75, 2.86, 14.84), Vector3(1.75, 3.3, 14.92), IRON)
	kit.words("THE ROUND CUP", Vector3(0, 3.08, 14.83), 0.24, Color(0.95, 0.88, 0.70), 0.3, 0.0, &"title")
	for i in 5:
		var a := TAU * (0.09 + i * 0.205)
		var seat := Vector3(cos(a) * 2.75, 0.05, 17.4 + sin(a) * 2.75)
		if i != 3 and i != 4:
			kit.column(seat, 0.18, 0.05, 0.5, IRON, 8, 11, false)
			kit.column(seat + Vector3.UP * 0.5, 0.05, 0.05, 0.22, IRON, 6, 11, false)
			kit.column(seat + Vector3.UP * 0.7, 0.2, 0.2, 0.06, OAK, 10, 11, false)
	var lamps: Array[Vector3] = []
	for x: float in [-14.0, 0.0, 14.0]:
		for z: float in [11.6, 23.6]:
			lamps.append(kit.pendant(Vector3(x, 5.2, z), 9.2 if x == 0.0 else 7.0, 0.5, IRON))
	kit.outdoors()
	kit.room(kit.site.id, kit.lining, Vector3(-20.6, 0.04, 5.4), Vector3(20.6, 8.0, 30.6), lamps)


## A counter all round with a trader inside it, a striped roof over it, and goods by kind.
static func _stall(kit: CivicKit, at: Vector3, n: int) -> void:
	var w := 2.6
	var d := 1.7
	var paint_of: Color = [Color(0.22, 0.36, 0.34), Color(0.46, 0.16, 0.12), Color(0.70, 0.62, 0.44), Color(0.20, 0.28, 0.38)][n % 4]
	for z: float in [-d, d - 0.7]:
		kit.block(at + Vector3(-w, 0, z), at + Vector3(w, 0.82, z + 0.7), paint_of, 11, &"wood")
		kit.box(at + Vector3(-w - 0.06, 0.82, z - 0.06), at + Vector3(w + 0.06, 0.88, z + 0.76), OAK)
		_goods(kit, at + Vector3(0, 0.88, z + 0.02), w, n)
	for x: float in [-w, w]:
		for z: float in [-d, d]:
			kit.rod(at + Vector3(x, 0, z), at + Vector3(x, 2.55, z), 0.035, IRON, 5)
	kit.block(at + Vector3(w - 0.1, 0, -d + 0.7), at + Vector3(w, 0.82, d - 0.7), paint_of, 11, &"wood")
	for i in 9:
		var x0 := lerpf(-w - 0.2, w + 0.2, i / 9.0)
		var x1 := lerpf(-w - 0.2, w + 0.2, (i + 1) / 9.0)
		var cloth := Color(0.86, 0.82, 0.70) if i % 2 else paint_of.lightened(0.12)
		for side: float in [-1.0, 1.0]:
			var a := at + Vector3(x1 if side < 0.0 else x0, 2.5, side * (d + 0.45))
			var b := at + Vector3(x0 if side < 0.0 else x1, 2.5, side * (d + 0.45))
			var c := Vector3(b.x, at.y + 3.05, at.z)
			var e := Vector3(a.x, at.y + 3.05, at.z)
			kit.face(a, b, c, e, cloth)
			kit.face(b, a, e, c, cloth.darkened(0.2))
			kit.face(a + Vector3.DOWN * 0.24, b + Vector3.DOWN * 0.24, b, a, cloth)
			kit.face(b + Vector3.DOWN * 0.24, a + Vector3.DOWN * 0.24, a, b, cloth)
	var ware: Array = WARES[n % WARES.size()]
	kit.words(ware[0], at + Vector3(0, 0.44, -d - 0.02), 0.24, Color(0.95, 0.90, 0.74), 0.0, 0.0, &"title")
	kit.words(ware[1], at + Vector3(0, 0.44, d + 0.02), 0.26, Color(0.95, 0.90, 0.74), 0.0, 180.0, &"title")


static func _goods(kit: CivicKit, at: Vector3, w: float, n: int) -> void:
	var r := kit.random
	match n % 6:
		0:  # fruit in sloping trays
			for i in 7:
				var x := -w + 0.1 + i * 0.73
				kit.box(at + Vector3(x, 0, 0.02), at + Vector3(x + 0.68, 0.12, 0.62), Color(0.60, 0.46, 0.30))
				var tone: Color = [Color(0.80, 0.40, 0.10), Color(0.36, 0.50, 0.16), Color(0.70, 0.15, 0.11), Color(0.82, 0.70, 0.22), Color(0.36, 0.18, 0.34)][i % 5]
				for k in 12:
					kit.column(at + Vector3(x + 0.1 + (k % 4) * 0.16, 0.12, 0.12 + (k / 4) * 0.19), 0.075, 0.04, 0.09, tone * r.randf_range(0.8, 1.2), 6, 11, false)
		1:  # fish on ice
			kit.box(at + Vector3(-w + 0.05, 0, 0.03), at + Vector3(w - 0.05, 0.1, 0.62), Color(0.86, 0.92, 0.94))
			for i in 14:
				var p := CivicKit.turned(at + Vector3(-w + 0.35 + i * 0.35, 0.13, 0.32), r.randf_range(-16.0, 16.0))
				kit.tilted(p, Vector3(-0.055, -0.03, -0.22), Vector3(0.055, 0.03, 0.18), [Color(0.52, 0.60, 0.64), Color(0.70, 0.42, 0.34), Color(0.36, 0.42, 0.46)][i % 3])
				kit.tilted(p, Vector3(-0.08, -0.015, 0.18), Vector3(0.08, 0.015, 0.27), Color(0.36, 0.42, 0.46))
		2:  # wheels of cheese
			for i in 9:
				var tone: Color = [Color(0.86, 0.72, 0.36), Color(0.88, 0.84, 0.70), Color(0.62, 0.26, 0.14)][i % 3]
				for k in 1 + i % 3:
					kit.column(at + Vector3(-w + 0.35 + i * 0.56, k * 0.12, 0.33), 0.22, 0.22, 0.11, tone * r.randf_range(0.92, 1.06), 12, 11, false)
		3:  # loaves
			for i in 22:
				kit.tilted(CivicKit.turned(at + Vector3(-w + 0.25 + (i % 11) * 0.46, 0.0, 0.18 + 0.3 * (i / 11)), r.randf_range(-12.0, 12.0)), Vector3(-0.18, 0, -0.09), Vector3(0.18, 0.13, 0.09), Color(0.66, 0.42, 0.20) * r.randf_range(0.8, 1.2))
		4:  # buckets of flowers
			for i in 8:
				var p := at + Vector3(-w + 0.35 + i * 0.64, 0, 0.32)
				kit.column(p, 0.12, 0.16, 0.26, SiteKit.STEEL, 8, 11, false)
				var tone: Color = [Color(0.86, 0.22, 0.26), Color(0.94, 0.86, 0.90), Color(0.94, 0.70, 0.16), Color(0.46, 0.34, 0.72)][i % 4]
				for k in 9:
					var a := k * 2.399
					var tip := p + Vector3(cos(a) * 0.05 * sqrt(k), 0.42 + 0.02 * (k % 4), sin(a) * 0.05 * sqrt(k)) * Vector3(1.4, 1, 1.4)
					kit.rod(p + Vector3.UP * 0.24, tip, 0.008, Color(0.20, 0.38, 0.16), 3)
					kit.box(tip - Vector3.ONE * 0.04, tip + Vector3.ONE * 0.04, tone)
		_:  # bolts of cloth, jars, pots
			for i in 13:
				var x := -w + 0.25 + i * 0.4
				if n % 2:
					kit.tilted(CivicKit.turned(at + Vector3(x, 0, 0.33), 0.0), Vector3(-0.15, 0, -0.28), Vector3(0.15, 0.1 + 0.06 * (i % 3), 0.28), [Color(0.52, 0.18, 0.16), Color(0.18, 0.32, 0.38), Color(0.74, 0.64, 0.44), Color(0.34, 0.24, 0.36)][i % 4])
				else:
					kit.column(at + Vector3(x, 0, 0.2 + 0.24 * (i % 2)), 0.1, 0.07, 0.2 + 0.05 * (i % 3), [Color(0.80, 0.56, 0.18), Color(0.30, 0.44, 0.46), Color(0.72, 0.40, 0.26)][i % 3], 8, 11, false)
