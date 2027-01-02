class_name TarrowFish
extends PortKit
## The fish hall: iron, glass and a wet floor, open towards the quay where the trawlers lie. At half past four the lamps are on, the boxes stand in rows
## and a man on a stand talks faster than anybody can think. By nine it is a place of hoses, cats and breakfast. Its front faces south.

const PLACE := &"tarrow_fish"
const F := 0.16
const HALL := Rect2(-44.0, 5.0, 88.0, 35.0)
const EAVES := 6.4
const SPANS := 4
const RISE := 3.6
const AUCTION := Vector2(4.5, 8.0)
const STAND := Vector3(-16.0, F, 24.0)  # of the auctioneer
const KITCHEN := Vector3(33.0, F, 29.0)  # the middle of the counter of the cookhouse
const ICE := Color(0.80, 0.90, 0.94)
const FISH: Array[Color] = [Color(0.56, 0.63, 0.68), Color(0.78, 0.45, 0.34), Color(0.36, 0.44, 0.50), Color(0.74, 0.72, 0.62), Color(0.45, 0.52, 0.38)]
const GREEN_IRON := Color(0.10, 0.24, 0.23)


static func rooms(site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	return {PLACE: SiteKit.describe(site, Vector3(HALL.position.x, F, HALL.position.y), Vector3(HALL.end.x, F + EAVES + RISE, HALL.end.y), Vector3(0, F, HALL.position.y), KITCHEN + Vector3(0, 0, -0.95), 180.0, KITCHEN + Vector3(0, 0, 1.15), 0.0)}


static func outline(_map: WorldMap, site: WorldMap.Site) -> void:
	var x0 := HALL.position.x
	var wide := HALL.size.x / SPANS
	CivicKit.far_mass(site, Vector3(x0, 0, 30.0), Vector3(HALL.end.x, EAVES, HALL.end.y + 0.6), Color(0.46, 0.32, 0.26), 6.4, 5.0, 0.7)
	for i in SPANS:
		for k in 8:
			var p := _vault_at(i, k / 8.0)
			var q := _vault_at(i, (k + 1) / 8.0)
			var z0 := HALL.position.y - 1.0
			var z1 := HALL.end.y + 0.6
			if k in [2, 3, 4, 5]:
				far_pane(site, Vector3(p.x, p.y, z1), Vector3(q.x, q.y, z1), Vector3(q.x, q.y, z0), Vector3(p.x, p.y, z0), 0.9)
			else:
				CivicKit.far_face(site, Vector3(p.x, p.y, z1), Vector3(q.x, q.y, z1), Vector3(q.x, q.y, z0), Vector3(p.x, p.y, z0), Color(0.30, 0.52, 0.45))
		far_pane(site, Vector3(x0 + (i + 1) * wide - 1.0, EAVES, HALL.position.y), Vector3(x0 + i * wide + 1.0, EAVES, HALL.position.y), Vector3(x0 + (i + 0.5) * wide + 1.0, EAVES + RISE - 0.4, HALL.position.y), Vector3(x0 + (i + 0.5) * wide - 1.0, EAVES + RISE - 0.4, HALL.position.y), 1.0)


## A point of the vault over span `i`, from its west edge at 0 to the east one at 1: [x, y].
static func _vault_at(i: int, t: float) -> Vector2:
	var wide := HALL.size.x / SPANS
	return Vector2(HALL.position.x + (i + 0.5) * wide - cos(PI * t) * wide * 0.5, F + EAVES + sin(PI * t) * RISE)


func draw() -> void:
	_floor_and_frame()
	_back()
	into_room()
	_fittings()
	_cookhouse()
	leave_room(PLACE, Vector3(HALL.position.x, F, HALL.position.y), Vector3(HALL.end.x, F + EAVES + RISE, HALL.end.y))
	_parts.rooms[-1].merge({"dim": 0.55, "fill": 0.55, "reach": 34.0, "tint": Color(1.0, 0.88, 0.70)})
	_people()


func _floor_and_frame() -> void:
	var x0 := HALL.position.x
	var x1 := HALL.end.x
	var z0 := HALL.position.y
	var z1 := HALL.end.y
	kit.paving(-48.0, 0.0, 48.0, 46.0, Color(0.95, 0.94, 0.92), 14, 0.06)
	kit.block(Vector3(x0 - 0.5, -0.3, z0 - 1.0), Vector3(x1 + 0.5, F, z1 + 0.6), Color(0.34, 0.36, 0.37), 0, &"stone")
	for i in 9:  # gutters
		kit.box(Vector3(x0, F, z0 + 2.0 + i * 3.9), Vector3(x1, F + 0.004, z0 + 2.12 + i * 3.9), Color(0.2, 0.22, 0.22))
	var wide := HALL.size.x / SPANS
	for i in SPANS + 1:
		var x := x0 + i * wide
		for z: float in [z0, 13.75, 22.5, 31.25]:
			_post(Vector3(x, F, z))
		_rod(Vector3(x, F + EAVES, z0 - 1.0), Vector3(x, F + EAVES, z1), 0.16, GREEN_IRON, 6)
		kit.box(Vector3(x - 0.3, F + EAVES + 0.05, z0 - 1.0), Vector3(x + 0.3, F + EAVES + 0.2, z1 + 0.6), COPPER_DARK)  # the gutter between two vaults
	for i in SPANS:
		const FACETS := 16
		for k in FACETS:
			var p := _vault_at(i, float(k) / FACETS)
			var q := _vault_at(i, (k + 1.0) / FACETS)
			if k < 4 or k >= 12:
				_four(Vector3(p.x, p.y, z1 + 0.6), Vector3(q.x, q.y, z1 + 0.6), Vector3(q.x, q.y, z0 - 1.0), Vector3(p.x, p.y, z0 - 1.0), COPPER, SHEET)
				_four(Vector3(q.x, q.y - 0.12, z1 + 0.6), Vector3(p.x, p.y - 0.12, z1 + 0.6), Vector3(p.x, p.y - 0.12, z0 - 1.0), Vector3(q.x, q.y - 0.12, z0 - 1.0), Color(0.62, 0.56, 0.42))
			else:
				for m in 5:
					var a := lerpf(z1 + 0.6, z0 - 1.0, m / 5.0)
					var b := lerpf(z1 + 0.6, z0 - 1.0, (m + 1) / 5.0)
					lantern(Vector3(p.x, p.y, a), Vector3(q.x, q.y, a), Vector3(q.x, q.y, b), Vector3(p.x, p.y, b), 0.9)
			if k >= 4 and k < 12:  # seen from below the panes only darken the sky a little
				_pane(Vector3(q.x, q.y - 0.02, z1 + 0.6), Vector3(q.x, q.y - 0.02, z0 - 1.0), Vector3(p.x - q.x, p.y - q.y, 0))
			if k > 4 and k < 12:  # bars between the panes
				_rod(Vector3(p.x, p.y, z0 - 1.0), Vector3(p.x, p.y, z1 + 0.6), 0.035, GREEN_IRON, 3)
			for m in 6:  # ribs, and the edge of the roof
				var z := lerpf(z0 - 1.0, z1 + 0.6, m / 5.0)
				_rod(Vector3(p.x, p.y - 0.1, z), Vector3(q.x, q.y - 0.1, z), 0.13 if m in [0, 5] else 0.08, GREEN_IRON, 4)
		var middle := x0 + (i + 0.5) * wide
		kit.wall(Vector3(middle - wide * 0.36, F + EAVES + RISE * 0.5, z0 - 1.0), Vector3(middle + wide * 0.36, F + EAVES + RISE * 0.96, z1 + 0.6), &"metal")
		kit.wall(Vector3(middle - wide * 0.5, F + EAVES, z0 - 1.0), Vector3(middle + wide * 0.5, F + EAVES + 0.3, z1 + 0.6), &"metal")
		# A fan of glass over the open front, and lace of iron below it.
		for k in 9:
			var p := _vault_at(i, (k + 1) / 10.0)
			_rod(Vector3(lerpf(middle, p.x, 0.25), F + EAVES + 0.05, z0), Vector3(p.x, p.y - 0.1, z0), 0.05, GREEN_IRON, 4)
		for k in 10:
			var p := _vault_at(i, k / 10.0)
			var q := _vault_at(i, (k + 1) / 10.0)
			_four(Vector3(q.x, F + EAVES + 0.05, z0), Vector3(p.x, F + EAVES + 0.05, z0), Vector3(p.x, F + EAVES + 0.2, z0), Vector3(q.x, F + EAVES + 0.2, z0), GREEN_IRON)
		_rod(Vector3(middle - wide * 0.5, F + EAVES - 0.5, z0), Vector3(middle + wide * 0.5, F + EAVES - 0.5, z0), 0.07, GREEN_IRON, 5)
		for k in 22:
			var x := middle - wide * 0.5 + (k + 0.5) * wide / 22.0
			_rod(Vector3(x - 0.45, F + EAVES, z0), Vector3(x + 0.45, F + EAVES - 0.5, z0), 0.03, GREEN_IRON, 3)
			_rod(Vector3(x + 0.45, F + EAVES, z0), Vector3(x - 0.45, F + EAVES - 0.5, z0), 0.03, GREEN_IRON, 3)
	kit.box(Vector3(-11.0, F + EAVES - 0.5, z0 - 1.25), Vector3(11.0, F + EAVES + 1.0, z0 - 1.1), Color(0.10, 0.25, 0.24))
	for y: float in [-0.5, 1.0]:
		_rod(Vector3(-11.0, F + EAVES + y, z0 - 1.25), Vector3(11.0, F + EAVES + y, z0 - 1.25), 0.07, GOLD, 4)
	kit.words("TARROW FISH HALL", Vector3(0, F + EAVES + 0.25, z0 - 1.28), 1.15, GOLD, 1.4, 0.0, &"title")
	for x: float in [-10.0, 10.0]:
		_rod(Vector3(x, F + EAVES, z0 - 1.15), Vector3(x, F + EAVES, z0), 0.05, GREEN_IRON, 4)


func _post(at: Vector3) -> void:
	kit.box(at + Vector3(-0.3, 0, -0.3), at + Vector3(0.3, 0.6, 0.3), BASALT, 16)
	kit.column(at + Vector3.UP * 0.6, 0.15, 0.12, EAVES - 0.6, GREEN_IRON, 10, 11, false)
	band(at, 0.13, EAVES - 1.0, 0.3, EAVES - 0.6, 10, GOLD)
	kit.wall(at - Vector3(0.25, 0, 0.25), at + Vector3(0.25, EAVES, 0.25), &"metal")
	for side: float in [-1.0, 1.0]:
		_rod(at + Vector3(0, EAVES - 1.6, 0), at + Vector3(side * 1.6, EAVES - 0.05, 0), 0.06, GREEN_IRON, 4)


## Brick to the city, with windows high up; the two ends are brick to the height of a man and glass above.
func _back() -> void:
	var z1 := HALL.end.y
	var brick := Color(0.94, 0.86, 0.80)
	var gaps := []
	for i in 12:
		gaps.append([2.4 + i * 7.3, 6.0 + i * 7.3, 2.6, 5.4] if i not in [3, 8] else [2.2 + i * 7.3, 6.2 + i * 7.3, 0.0, 4.2])
	civic.wall_run(Vector3(HALL.position.x, 0, z1), Vector3(HALL.end.x, 0, z1), 0.6, F + EAVES, gaps, brick, 4)
	for i in 12:
		var x := HALL.position.x + 4.2 + i * 7.3
		if i not in [3, 8]:
			panes(Vector3(x - 1.8, 2.6, z1 + 0.3), Vector3(x + 1.8, 2.6, z1 + 0.3), 2.8, 4, 2, 1.1)
		else:  # ways through to the lorries
			kit.box(Vector3(x - 2.3, 4.2, z1 - 0.05), Vector3(x + 2.3, 4.6, z1 + 0.7), TRIM)
			_globe(Vector3(x, 4.9, z1 + 0.9), 0.2)
			_parts.lamps.append(kit.site.front * Transform3D(Basis(Vector3.UP, PI), Vector3(x, 4.8 - 6.1, z1 - 0.4)))
			kit.paving(x - 2.0, z1, x + 2.0, z1 + 0.62, Color(0.62, 0.62, 0.60), 0, F)
	for side: float in [-1.0, 1.0]:
		var x := 44.0 * side
		for run: Array in [[5.3, 13.5], [14.0, 22.2], [22.8, 31.0], [31.5, 40.0]]:
			kit.block(Vector3(x - 0.2, 0, run[0]), Vector3(x + 0.2, 1.3, run[1]), brick, 4, &"stone")
			var a := Vector3(x, 1.3, run[0] if side < 0.0 else run[1])
			var b := Vector3(x, 1.3, run[1] if side < 0.0 else run[0])
			panes(a, b, 4.6, 6, 3, 1.1)


# --- Inside -------------------------------------------------------------------------------------------------------

## Where the boxes of the auction stand: rows with ways between them.
static func _pallets() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for row in 4:
		for i in 4:
			out.append(Vector3(-37.0 + i * 5.6 + (1.0 if row % 2 else 0.0), F, 9.0 + row * 3.6))
	return out


func _fittings() -> void:
	var n := 0
	for at in _pallets():
		n += 1
		for k in 2:
			for m in 2:
				_fish_box(at + Vector3(-0.85 + k * 1.15, 0, -0.45 + m * 0.75), (n * 3 + k + m * 2) % FISH.size(), 1 + (n + k * 2 + m) % 3)
		_wall(at + Vector3(-1.4, 0, -0.8), at + Vector3(0.85, 0.7, 0.65))
	# The stand with its desk, a bell, a lamp and a board where the last price stays until the next.
	_block(STAND + Vector3(-1.3, 0, -0.9), STAND + Vector3(1.3, 0.7, 0.9), Color(0.34, 0.22, 0.12))
	for k in 3:
		_block(STAND + Vector3(-0.6, 0, 0.9 + k * 0.3), STAND + Vector3(0.6, 0.7 - 0.175 * (k + 1), 1.2 + k * 0.3), Color(0.34, 0.22, 0.12))
	_box(STAND + Vector3(-0.7, 0.7, -0.85), STAND + Vector3(0.7, 1.7, -0.5), Color(0.26, 0.16, 0.09))
	_wall(STAND + Vector3(-0.7, 0.7, -0.85), STAND + Vector3(0.7, 1.7, -0.5))
	_rod(STAND + Vector3(-1.2, 0.7, -0.8), STAND + Vector3(-1.2, 2.9, -0.8), 0.04, GOLD, 6)
	_drum(STAND + Vector3(-1.2, 2.6, -0.8), 0.18, 0.2, GOLD, 12, 0.08)
	_box(STAND + Vector3(-1.7, 0.7, 0.85), STAND + Vector3(-1.62, 3.9, 0.95), IRON)
	_box(STAND + Vector3(1.62, 0.7, 0.85), STAND + Vector3(1.7, 3.9, 0.95), IRON)
	_box(STAND + Vector3(-1.9, 2.9, 0.85), STAND + Vector3(1.9, 4.2, 0.95), Color(0.06, 0.07, 0.07))
	for i in 3:
		kit.words(["LOT", "BOXES", "MARKS"][i], STAND + Vector3(1.2 - i * 1.2, 3.95, 0.84), 0.16, CREAM, 0.6)
	# Stalls on the east side, under striped cloth, which sell all day.
	for i in 5:
		_stall(Vector3(8.0 + (i % 3) * 7.0 if i < 3 else 11.5 + (i - 3) * 7.0, F, 12.0 if i < 3 else 20.0), i)
	# A big pair of scales on the floor, barrows, crates, a tank of lobsters, a hose.
	_floor_scales(Vector3(-4.0, F, 14.0))
	_floor_scales(Vector3(-4.0, F, 20.5))
	for at: Array in [[Vector3(-3.0, F, 30.0), 20.0], [Vector3(-26.0, F, 29.5), 100.0], [Vector3(3.2, F, 34.6), -30.0]]:
		_barrow(at[0], at[1])
	for i in 7:
		var x := -40.0 + i * 1.3
		for k in 1 + (i * 3) % 4:
			_fish_box(Vector3(x, F + k * 0.3, 36.8), -1, 1)
		_wall(Vector3(x - 0.5, F, 36.4), Vector3(x + 0.5, F + 0.9, 37.2))
	_block(Vector3(8.6, F, 34.4), Vector3(14.6, F + 0.7, 36.0), Color(0.50, 0.52, 0.52), 0)
	screen(Vector3(8.6, F + 0.7, 34.4), Vector3(14.6, F + 0.7, 34.4), 0.7, GREEN_IRON, 3, false)
	_box(Vector3(8.7, F + 0.7, 34.5), Vector3(14.5, F + 1.25, 35.9), Color(0.10, 0.34, 0.36))
	kit.words("THEY PINCH", Vector3(11.6, F + 0.42, 34.36), 0.2, CREAM, 0.3)
	# Lamps of green enamel in every bay.
	for i in 8:
		for z: float in [9.5, 18.0, 27.0, 35.0]:
			var at := Vector3(-38.5 + i * 11.0, F + 4.9, z)
			_rod(at + Vector3.UP * 0.2, Vector3(at.x, F + EAVES + 0.4, z), 0.02, IRON, 4)
			_drum(at, 0.42, 0.26, GREEN_IRON.lightened(0.1), 14, 0.12)
			strip(at + Vector3(-0.13, -0.06, -0.13), at + Vector3(0.13, 0.05, 0.13), 3.2)
			if (i + int(z)) % 4 == 1:
				_lamps.append(at - Vector3.UP * 0.1)


## An open box: fish on ice, or only ice with kind -1. Stacked as high as `high`; the lowest ones are seen from the side only.
func _fish_box(at: Vector3, kind: int, high: int) -> void:
	for k in high:
		var y := at.y + k * 0.24
		_box(Vector3(at.x - 0.5, y, at.z - 0.33), Vector3(at.x + 0.5, y + 0.22, at.z + 0.33), [Color(0.24, 0.42, 0.50), Color(0.62, 0.34, 0.20), Color(0.66, 0.64, 0.56)][absi(kind + k) % 3])
	var top := at.y + high * 0.24 - 0.02
	_box(Vector3(at.x - 0.45, top, at.z - 0.28), Vector3(at.x + 0.45, top + 0.03, at.z + 0.28), ICE, 11, 4)
	if kind < 0:
		return
	for k in 6:
		_one_fish(Vector3(at.x - 0.36 + k * 0.145, top + 0.045, at.z + 0.02 * ((k * 5) % 3 - 1)), 0.21, FISH[kind] * (0.88 + 0.08 * (k % 3)))


## It lies across, with its head to the front.
func _one_fish(at: Vector3, half: float, colour: Color) -> void:
	_rod(at + Vector3(0, 0, -half * 0.75), at + Vector3(0, 0, half * 0.5), 0.045, colour, 6)
	_box(at + Vector3(-0.012, -0.03, half * 0.5), at + Vector3(0.012, 0.045, half * 1.1), colour.darkened(0.2))
	_box(at + Vector3(-0.022, 0.02, -half * 0.7), at + Vector3(0.022, 0.05, -half * 0.55), Color(0.05, 0.05, 0.05))


func _stall(at: Vector3, number: int) -> void:
	_block(at + Vector3(-2.2, 0, -0.6), at + Vector3(2.2, 0.72, 0.5), [GREEN_IRON, Color(0.20, 0.26, 0.34), Color(0.40, 0.14, 0.11)][number % 3])
	# The ice lies on a slope towards whoever buys.
	_four(at + Vector3(2.2, 0.74, -0.66), at + Vector3(-2.2, 0.74, -0.66), at + Vector3(-2.2, 1.0, 0.45), at + Vector3(2.2, 1.0, 0.45), ICE)
	_box(at + Vector3(-2.25, 0.70, -0.7), at + Vector3(2.25, 0.78, -0.64), STEEL)
	for k in 20:
		for row in 2:
			if (k * 3 + row + number) % 8 != 5:
				_one_fish(at + Vector3(-2.02 + k * 0.212, 0.83 + row * 0.115, -0.38 + row * 0.5), 0.2, FISH[((k / 4) + row + number) % FISH.size()] * (0.9 + 0.05 * (k % 3)))
	for k in 4:
		_box(at + Vector3(-1.6 + k * 1.05, 0.95, -0.14), at + Vector3(-1.3 + k * 1.05, 1.13, -0.12), CREAM)
	_scales(at + Vector3(1.9, 1.0, 0.62), 0.0)
	_block(at + Vector3(1.6, 0, 0.5), at + Vector3(2.2, 1.0, 0.8), OAK)
	for x: float in [-2.2, 2.2]:
		for z: float in [-0.7, 1.7]:
			_rod(at + Vector3(x, 0, z), at + Vector3(x, 2.5, z), 0.035, GREEN_IRON, 5)
	var cloth: Color = [Color(0.13, 0.36, 0.33), Color(0.52, 0.15, 0.13), Color(0.16, 0.28, 0.42)][number % 3]
	for k in 10:
		var x := -2.3 + k * 0.46
		var tone := cloth if k % 2 else CREAM
		_four(at + Vector3(x + 0.46, 2.35, -1.1), at + Vector3(x, 2.35, -1.1), at + Vector3(x, 2.85, 1.8), at + Vector3(x + 0.46, 2.85, 1.8), tone)
		_four(at + Vector3(x, 2.34, -1.1), at + Vector3(x + 0.46, 2.34, -1.1), at + Vector3(x + 0.46, 2.84, 1.8), at + Vector3(x, 2.84, 1.8), tone.darkened(0.25))
		_box(at + Vector3(x, 2.12, -1.11), at + Vector3(x + 0.46, 2.36, -1.09), tone)
	kit.words(["SKERRY COD", "OLD MAB'S CRABS", "SMOKE & SALT", "THE RED NET", "EELS"][number], at + Vector3(0, 2.24, -1.13), 0.2, CREAM if number % 2 else GOLD, 0.5)


func _floor_scales(at: Vector3) -> void:
	_box(at + Vector3(-0.8, 0, -0.7), at + Vector3(0.8, 0.12, 0.7), STEEL)
	_box(at + Vector3(-0.75, 0.12, -0.65), at + Vector3(0.75, 0.13, 0.65), Color(0.35, 0.37, 0.37))
	_rod(at + Vector3(0, 0.1, 0.75), at + Vector3(0, 1.5, 0.75), 0.07, GREEN_IRON, 8)
	_turned(at + Vector3(0, 1.75, 0.72), 0.0, func() -> void:
		_drum_flat(Vector3(0, 0, -0.02), 0.34, CREAM)
		_drum_flat(Vector3.ZERO, 0.38, GOLD)
		_rod(Vector3(0, 0, -0.05), Vector3(0.12, 0.22, -0.05), 0.014, RUST, 4))
	_wall(at + Vector3(-0.1, 0, 0.65), at + Vector3(0.1, 1.9, 0.85))


func _barrow(at: Vector3, degrees: float) -> void:
	_turned(at, degrees, func() -> void:
		_box(Vector3(-0.45, 0.42, -0.8), Vector3(0.45, 0.48, 0.8), OAK)
		for side: float in [-1.0, 1.0]:
			_rod(Vector3(side * 0.4, 0.45, 0.8), Vector3(side * 0.34, 0.72, 1.5), 0.03, OAK, 5)
			_rod(Vector3(side * 0.5 - 0.03, 0.3, -0.3), Vector3(side * 0.5 + 0.03, 0.3, -0.3), 0.3, IRON, 14)
			_rod(Vector3(side * 0.4, 0, 0.6), Vector3(side * 0.4, 0.45, 0.6), 0.025, IRON, 4)
		_wall(Vector3(-0.5, 0, -0.8), Vector3(0.5, 0.9, 0.9))
		_fish_box(Vector3(0, 0.48, -0.35), 0, 1)
		_fish_box(Vector3(0, 0.48, 0.38), 3, 1))


## Breakfast for those who have been up since two: a counter, a copper hood, pans and steam.
func _cookhouse() -> void:
	var at := KITCHEN
	_block(at + Vector3(-5.0, 0, -0.35), at + Vector3(5.0, 1.04, 0.3), Color(0.40, 0.14, 0.11))
	_box(at + Vector3(-5.1, 1.04, -0.5), at + Vector3(5.1, 1.1, 0.4), OAK)
	for i in 10:
		_box(at + Vector3(-4.9 + i * 0.99, 0.18, -0.38), at + Vector3(-4.05 + i * 0.99, 0.92, -0.35), Color(0.48, 0.18, 0.13))
	_block(at + Vector3(-5.0, 0, 2.6), at + Vector3(5.0, 0.9, 3.4), STEEL)
	_wall(at + Vector3(-5.0, 0, 3.4), at + Vector3(5.0, 3.2, 3.6))
	_box(at + Vector3(-5.0, 0, 3.4), at + Vector3(5.0, 3.2, 3.6), Color(0.66, 0.64, 0.56))
	for x: float in [-5.1, 5.0]:
		_block(at + Vector3(x, 0, -0.35), at + Vector3(x + 0.1, 3.2, 3.6), GREEN_IRON)
	_box(at + Vector3(-5.1, 3.2, -0.6), at + Vector3(5.1, 3.32, 3.6), GREEN_IRON)
	_box(at + Vector3(-5.1, 2.7, -0.66), at + Vector3(5.1, 3.4, -0.58), Color(0.10, 0.22, 0.21))
	kit.words("HOT FROM THE PAN", at + Vector3(0, 3.05, -0.7), 0.42, GOLD, 1.0, 0.0, &"title")
	for i in 4:  # fires under pans, and a hood over all of them
		var x := -2.6 + i * 0.9
		_drum(at + Vector3(x, 0.9, 2.95), 0.3, 0.09, IRON, 14, 0.33)
		_drum(at + Vector3(x, 0.99, 2.95), 0.27, 0.01, Color(0.72, 0.46, 0.18), 14)
		strip(at + Vector3(x - 0.15, 0.84, 2.58), at + Vector3(x + 0.15, 0.88, 2.6), 3.0, Color(1.0, 0.45, 0.14))
	var hood := at + Vector3(-1.2, 1.9, 2.95)
	for k in 4:
		var turn := Transform3D(Basis(Vector3.UP, PI * 0.5 * k), hood)
		var wide := 2.1 if k % 2 == 0 else 0.55
		var deep := 0.55 if k % 2 == 0 else 2.1
		_four(turn * Vector3(wide, 0, -deep), turn * Vector3(-wide, 0, -deep), turn * Vector3(-0.3, 0.8, -0.3), turn * Vector3(0.3, 0.8, -0.3), Color(0.72, 0.40, 0.24))
	_rod(hood + Vector3.UP * 0.75, hood + Vector3.UP * 9.6, 0.26, Color(0.72, 0.40, 0.24), 10)
	_box(at + Vector3(1.4, 1.1, 2.9), at + Vector3(4.8, 2.5, 3.38), Color(0.08, 0.095, 0.095))
	kit.words("Fried skerry cod     18\nCrab on toast     24\nFish soup, big     16\nTea in a mug     4\n\nEyes shut, hands washed.", at + Vector3(3.1, 1.82, 2.88), 0.15, CREAM, 0.2)
	for x: float in [-4.0, -2.6, 2.6, 4.0]:
		_high_stool(at + Vector3(x, 0, -0.95))
	for k in 6:
		_drum(at + Vector3(-4.6 + k * 0.17, 1.1, 0.1), 0.05, 0.1, CREAM, 8)
	for i in 3:
		var table := at + Vector3(-4.0 + i * 4.0, 0, -4.4)
		_block(table + Vector3(-1.1, 0.70, -0.38), table + Vector3(1.1, 0.76, 0.38), OAK)
		for side: float in [-1.0, 1.0]:
			_box(table + Vector3(-1.1, 0.42, side * 0.72 - 0.14), table + Vector3(1.1, 0.46, side * 0.72 + 0.14), OAK)
			_wall(table + Vector3(-1.1, 0, side * 0.72 - 0.14), table + Vector3(1.1, 0.46, side * 0.72 + 0.14))
			for x: float in [-0.9, 0.9]:
				_box(table + Vector3(x - 0.04, 0, side * 0.72 - 0.1), table + Vector3(x + 0.04, 0.42, side * 0.72 + 0.1), IRON)
				_box(table + Vector3(x - 0.04, 0, side * 0.2 - 0.04), table + Vector3(x + 0.04, 0.70, side * 0.2 + 0.04), IRON)
	_lamps.append(at + Vector3(0, 2.6, 1.2))


func _people() -> void:
	var early := AUCTION
	# The auctioneer, those who bid, and those who carry.
	kit.spot(STAND + Vector3(0, 0.7, 0.1), 0.0, &"Idle_Rail_Call", &"office", early, 1.0, 0, false)
	for i in 18:
		var row := i / 6
		var at := STAND + Vector3(-3.6 + (i % 6) * 1.35 + 0.4 * (row % 2), 0, -2.4 - row * 1.05)
		if _pallets().any(func(p: Vector3) -> bool: return absf(p.x - 0.3 - at.x) < 1.7 and absf(p.z - at.z) < 1.15):
			continue
		kit.spot(at, 180.0 + 9.0 * ((i * 5) % 5 - 2), [&"Stand", &"Idle_FoldArms", &"Idle_Talking", &"Idle", &"Idle_TalkingPhone"][i % 5], [&"dockworker", &"civilian", &"shopkeeper", &"office"][i % 4], early, 0.95, 0, false)
	for i in 6:
		var at: Vector3 = _pallets()[i * 2 + 1]
		kit.spot(at + Vector3(0.2, 0, -1.5), 180.0, [&"Farm_Harvest", &"Idle_FoldArms"][i % 2], [&"dockworker", &"shopkeeper"][i % 2], early, 0.85, 0, false)
	_walker([Vector3(-29.0, F, 3.0), Vector3(-24.5, F, 15.0), Vector3(-10.0, F, 15.6), Vector3(-10.0, F, 30.0), Vector3(-17.9, F, 38.0), Vector3(-17.9, F, 43.0)], Vector2(4, 9), 0.95, 0, &"dockworker")
	_walker([Vector3(1.5, F, 2.5), Vector3(1.5, F, 24.0), Vector3(-8.0, F, 29.0), Vector3(-17.9, F, 38.5)], Vector2(4, 9), 0.95, 0, &"dockworker")
	_walker([Vector3(18.6, F, 43.0), Vector3(18.6, F, 30.0), Vector3(4.0, F, 24.0), Vector3(4.0, F, 3.0)], Vector2(5, 15), 0.7, 0, &"civilian")
	for i in 5:
		var at := Vector3(8.0 + (i % 3) * 7.0 if i < 3 else 11.5 + (i - 3) * 7.0, F, 12.0 if i < 3 else 20.0)
		kit.spot(at + Vector3(-0.4, 0, 1.15), 0.0, [&"Idle", &"Idle_Talking", &"Idle_FoldArms"][i % 3], &"shopkeeper", Vector2(5, 14.5), 0.95, 0, false)
		for k in 2:
			kit.spot(at + Vector3(-1.2 + k * 1.9, 0, -1.6), 180.0, [&"Stand", &"Idle_Talking", &"Idle_FoldArms"][(i + k) % 3], [&"civilian", &"office", &"civilian"][(i + k) % 3], Vector2(6, 13.5), 0.55, 0, false)
	for x: float in [-4.0, 2.6, 4.0]:
		kit.spot(KITCHEN + Vector3(x, 0.33, -0.95), 180.0, &"Sitting_Idle", &"dockworker", Vector2(4.5, 15), 0.7, 0, false)
	for i in 3:
		for side: float in [-1.0, 1.0]:
			for k in 2:
				kit.spot(KITCHEN + Vector3(-4.5 + i * 4.0 + k * 1.0, 0, -4.4 + side * 0.72), 0.0 if side > 0.0 else 180.0, [&"Sitting_Talking", &"Sitting_Idle"][(i + k) % 2], [&"dockworker", &"dockworker", &"civilian"][(i + k) % 3], Vector2(4.5, 14), 0.6, 0, false)
	# In the afternoon one man with a hose, and nobody in his way.
	kit.spot(Vector3(-22.0, F, 26.5), 130.0, &"Farm_Harvest", &"dockworker", Vector2(9, 18), 0.8, 0, false)
