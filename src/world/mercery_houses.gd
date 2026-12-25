class_name MerceryHouses
extends MerceryKit
## Two old houses of the business district with their halls: the bank of Harrier & Lowe and the Sound Hotel. The floors above are
## drawn by Tower; what is here is the street floor, inside and out.

const BANK := &"bank"
const HOTEL := &"grand_hotel"
const STEP := 0.47  # the bank's floor over the pavement
const BANK_LOW := Vector3(-16.6, STEP, 4.4)
const BANK_HIGH := Vector3(16.6, 8.5, 18.0)
const HOTEL_LOW := Vector3(-14.0, 0.05, 9.4)
const HOTEL_HIGH := Vector3(14.0, 5.2, 24.0)
const TAXIS: Array[float] = [-15.0, -8.8, 9.5]  # x of those that wait in the drive


static func lay_out(map: SkelmarMap, site: WorldMap.Site) -> void:
	if site.id != HOTEL:
		return
	for x in TAXIS:
		map.parking.append(site.front * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0.05, 3.9)))
		map.parking_mix[map.parking.size() - 1] = &"taxi"


static func rooms(site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	if site.id == BANK:
		return {BANK: SiteKit.describe(site, BANK_LOW, BANK_HIGH, Vector3(0, STEP, 4.2), Vector3(0, STEP, 12.6), 180.0, Vector3(0, STEP, 14.8), 0.0)}
	return {HOTEL: SiteKit.describe(site, HOTEL_LOW, HOTEL_HIGH, Vector3(0, 0.05, 9.2), Vector3(-6.0, 0.05, 18.4), 180.0, Vector3(-6.0, 0.05, 20.4), 0.0)}


func draw() -> void:
	if kit.site.id == BANK:
		_bank_outside()
		into_room()
		_bank_hall()
		leave_room(BANK, BANK_LOW, BANK_HIGH)
		_bank_people()
	else:
		_hotel_outside()
		into_room()
		_hotel_lobby()
		leave_room(HOTEL, HOTEL_LOW, HOTEL_HIGH)
		_hotel_people()


# --- Harrier & Lowe ----------------------------------------------------------------------------------------------

func _bank_outside() -> void:
	var stone := Color(0.90, 0.85, 0.74)
	var w := 17.0
	kit.paving(-w, 0.0, w, 0.6, Color(0.63, 0.61, 0.57))
	for i in 3:  # steps between the plinths of the columns
		kit.block(Vector3(-w, -0.6, 0.15 + i * 0.36), Vector3(w, 0.155 * (i + 1), 26.0 if i == 2 else 4.0), stone * (0.86 + 0.04 * i), 11, &"stone")
	pierced(Vector3(-w, STEP - 0.01, 4.0), w * 2.0, 9.0 - STEP, 0.4, stone, [[4.0, 1.1, 1.0, 6.4, true], [9.4, 1.1, 1.0, 6.4, true], [17.0, 1.35, 0.0, 3.4, false], [24.6, 1.1, 1.0, 6.4, true], [30.0, 1.1, 1.0, 6.4, true]])
	for side: float in [-1.0, 1.0]:
		pierced(Vector3(minf(side * w, side * (w - 0.4)), STEP - 0.01, 4.4), 13.6, 9.0 - STEP, 0.4, stone, [[3.4, 1.1, 1.0, 6.4, true], [10.2, 1.1, 1.0, 6.4, true]], true)
		_rod(Vector3(side * 4.2, STEP + 1.0, 0.95), Vector3(side * 4.2, 0.1 + 1.0, 0.1), 0.03, BRASS, 6)
		for z: float in [0.1, 0.95]:
			_rod(Vector3(side * 4.2, 0.04 if z < 0.5 else STEP, z), Vector3(side * 4.2, 1.1 if z < 0.5 else STEP + 1.0, z), 0.025, BRASS, 6)
		# Bronze leaves that stand open, and lanterns either side.
		_box(Vector3(minf(side * 1.35, side * 1.27), STEP, 4.42), Vector3(maxf(side * 1.35, side * 1.27), STEP + 3.3, 5.6), BRONZE.darkened(0.25))
		for k in 4:
			_box(Vector3(minf(side * 1.27, side * 1.24), STEP + 0.2 + k * 0.78, 4.55), Vector3(maxf(side * 1.27, side * 1.24), STEP + 0.82 + k * 0.78, 5.48), BRONZE)
		_box(Vector3(side * 2.1 - 0.16, 2.7, 3.7), Vector3(side * 2.1 + 0.16, 3.4, 4.0), SLATE)
		_parts.light(_xf, Vector3(side * 2.1 - 0.12, 2.78, 3.66), Vector3(side * 2.1 + 0.12, 3.3, 3.72), WARM, 0.6, 5.0)
	kit.block(Vector3(-w, 0.0, 18.0), Vector3(w, 9.0, 26.0), stone, 11, &"stone")
	kit.box(Vector3(-w, 8.95, 4.0), Vector3(w, 9.0, 18.0), stone)
	kit.box(Vector3(-1.75, STEP + 3.4, 3.8), Vector3(1.75, STEP + 3.75, 4.0), stone.lightened(0.1))
	# The ceiling of the porch, and the letters on the beam.
	kit.box(Vector3(-w, 8.72, 0.9), Vector3(w, 8.8, 4.0), stone, 11, 8)
	for x: float in [-9.3, 0.0, 9.3]:
		_parts.light(_xf, Vector3(x - 0.5, 8.66, 2.2), Vector3(x + 0.5, 8.72, 2.6), WARM, 0.4, 5.0)
	kit.words("HARRIER & LOWE", Vector3(0, 9.7, 0.66), 1.15, Color(0.72, 0.50, 0.18), 0.6, 0.0, &"title")
	kit.words("BANKERS   SINCE THE FIRST FERRY", Vector3(0, 10.86, 0.16), 0.26, Color(0.40, 0.33, 0.22), 0.0)
	_parts.lamps.append(kit.site.front * Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 4.2)))


func _bank_hall() -> void:
	var y := STEP + 0.012
	var tall := BANK_HIGH.y
	tiles(-16.6, 4.0, 16.6, 18.0, y, 1.15, Color(0.74, 0.70, 0.62), Color(0.24, 0.30, 0.28))
	_box(Vector3(-1.3, y, 4.6), Vector3(1.3, y + 0.012, 11.8), Color(0.46, 0.16, 0.12), 11, 63 - 8)
	# Coffers.
	_box(Vector3(-16.6, tall, 4.4), Vector3(16.6, tall + 0.06, 18.0), Color(0.86, 0.82, 0.70), 11, 8)
	for i in 8:
		var x := lerpf(-16.6, 16.6, i / 7.0)
		_box(Vector3(x - 0.22, tall - 0.4, 4.4), Vector3(x + 0.22, tall, 18.0), Color(0.80, 0.74, 0.60), 11, 63 - 4)
	for i in 4:
		var z := lerpf(4.6, 17.8, i / 3.0)
		_box(Vector3(-16.6, tall - 0.36, z - 0.2), Vector3(16.6, tall - 0.01, z + 0.2), Color(0.80, 0.74, 0.60), 11, 63 - 4)
	for x: float in [-9.5, 9.5]:
		for z: float in [8.2, 14.2]:
			pillar(Vector3(x, y, z), 0.42, tall - 0.4, Color(0.34, 0.44, 0.40))
			_box(Vector3(x - 0.6, tall - 0.75, z - 0.6), Vector3(x + 0.6, tall - 0.38, z + 0.6), BRASS)
	for x: float in [-10.5, 0.0, 10.5]:
		chandelier(Vector3(x, 5.6, 9.4), 1.15, tall)
	_box(Vector3(-16.6, y, 17.9), Vector3(16.6, tall, 18.0), Color(0.82, 0.78, 0.67), 11, 32)
	_box(Vector3(-16.6, y, 17.86), Vector3(16.6, 1.6, 17.9), Color(0.36, 0.22, 0.13), 11, 32 + 4)
	# The counter: walnut, a marble top, and a brass grille with five windows.
	var z := 13.2
	var walnut := Color(0.36, 0.21, 0.12)
	_wall(Vector3(-8.6, STEP, z), Vector3(8.6, 2.6, z + 0.7))
	_box(Vector3(-8.6, y, z + 0.04), Vector3(8.6, STEP + 1.06, z + 0.6), walnut)
	_box(Vector3(-8.7, STEP + 1.06, z - 0.08), Vector3(8.7, STEP + 1.12, z + 0.72), Color(0.82, 0.80, 0.74))
	for i in 10:
		_box(Vector3(-8.5 + i * 1.72, STEP + 0.16, z), Vector3(-7.02 + i * 1.72, STEP + 0.94, z + 0.04), walnut.lightened(0.12))
	for i in 6:
		var x := -8.6 + i * 3.44
		_block(Vector3(x - 0.12, STEP + 1.12, z + 0.2), Vector3(x + 0.12, STEP + 2.5, z + 0.44), walnut)
	_box(Vector3(-8.72, STEP + 2.5, z + 0.12), Vector3(8.72, STEP + 2.72, z + 0.52), walnut)
	for i in 5:
		var x := -6.88 + i * 3.44
		for k in 15:
			var bar := x - 1.5 + k * 0.215
			var foot := STEP + (1.55 if absf(bar - x) < 0.42 else 1.12)
			_rod(Vector3(bar, foot, z + 0.32), Vector3(bar, STEP + 2.5, z + 0.32), 0.011, BRASS, 4)
		_rod(Vector3(x - 1.6, STEP + 1.55, z + 0.32), Vector3(x + 1.6, STEP + 1.55, z + 0.32), 0.016, BRASS, 5)
		_words([ "PAYMENTS", "SAVINGS", "ENQUIRIES", "EXCHANGE", "CLOSED"][4 - i], Vector3(x, STEP + 2.61, z + 0.1), 0.15)
	for side: float in [-1.0, 1.0]:  # it runs back to the wall, with a gate
		_block(Vector3(minf(side * 8.6, side * 8.2), STEP, z + 0.7), Vector3(maxf(side * 8.6, side * 8.2), STEP + 1.1, 17.9), walnut)
	# The strongroom door, shut, where everybody can see how thick it must be.
	_turned(Vector3(0, STEP + 1.75, 17.84), 0.0, func() -> void:
		_drum_flat(Vector3(0, 0, 0), 1.62, SLATE)
		_drum_flat(Vector3(0, 0, -0.06), 1.45, STEEL)
		_drum_flat(Vector3(0, 0, -0.10), 1.0, STEEL.lightened(0.15))
		_drum_flat(Vector3(0, 0, -0.14), 0.24, BRASS)
		for i in 5:
			var a := TAU * i / 5.0
			_rod(Vector3(0, 0, -0.24), Vector3(cos(a) * 0.52, sin(a) * 0.52, -0.24), 0.028, BRASS, 6)
		for i in 16:
			var a := TAU * i / 16.0
			_drum_flat(Vector3(cos(a) * 1.24, sin(a) * 1.24, -0.10), 0.07, BRASS))
	_turned(Vector3(0, 5.9, 17.84), 0.0, func() -> void:
		_drum_flat(Vector3.ZERO, 0.8, walnut)
		_drum_flat(Vector3(0, 0, -0.03), 0.68, CREAM)
		for i in 12:
			var a := TAU * i / 12.0
			_box(Vector3(cos(a) * 0.58 - 0.02, sin(a) * 0.58 - 0.04, -0.06), Vector3(cos(a) * 0.58 + 0.02, sin(a) * 0.58 + 0.04, -0.05), IRON)
		_rod(Vector3(0, 0, -0.07), Vector3(0.0, 0.5, -0.07), 0.018, IRON, 4)
		_rod(Vector3(0, 0, -0.07), Vector3(-0.3, 0.12, -0.07), 0.024, IRON, 4))
	# Writing desks in the middle, clerks' desks at the sides, seats by the windows.
	for x: float in [-4.6, 4.6]:
		_block(Vector3(x - 1.1, STEP + 0.94, 8.2), Vector3(x + 1.1, STEP + 1.0, 9.2), walnut)
		_block(Vector3(x - 0.7, y, 8.5), Vector3(x + 0.7, STEP + 0.94, 8.9), walnut.darkened(0.2))
		_lamp_stand(Vector3(x, STEP + 1.0, 8.7))
		for k in 3:
			_box(Vector3(x - 0.9 + k * 0.7, STEP + 1.0, 8.3), Vector3(x - 0.6 + k * 0.7, STEP + 1.012, 8.52), CREAM)
	for z_desk: float in [7.4, 11.6]:
		var x := 13.4
		_block(Vector3(x - 0.9, y, z_desk - 0.4), Vector3(x + 0.9, STEP + 0.76, z_desk + 0.4), walnut)
		_screen(Vector3(x + 0.4, STEP + 0.76, z_desk), 180.0)
		_lamp_stand(Vector3(x - 0.6, STEP + 0.76, z_desk))
		sofa(Vector3(x, y, z_desk - 1.3), 180.0, 1, GREEN)
	sofa(Vector3(-13.6, y, 7.0), 180.0, 3, Color(0.42, 0.20, 0.13))
	sofa(Vector3(-13.6, y, 10.4), 0.0, 3, Color(0.42, 0.20, 0.13))
	low_table(Vector3(-13.6, y, 8.7), 0.5)
	for at: Vector3 in [Vector3(-15.8, y, 5.2), Vector3(15.8, y, 5.2), Vector3(-15.8, y, 17.0), Vector3(15.8, y, 17.0), Vector3(-2.6, y, 5.1), Vector3(2.6, y, 5.1)]:
		_plant(at)


func _words(text: String, at: Vector3, high: float, colour := Color(0.95, 0.80, 0.50), degrees := 0.0, face := &"strong") -> void:
	kit.words(text, at, high, colour, 0.3, degrees, face)


func _bank_people() -> void:
	const OPEN := Vector2(9, 16.5)
	for i in 4:
		kit.spot(Vector3(-3.44 + i * 3.44, STEP, 14.35), 0.0, &"Stand", &"office", OPEN, 0.95, 1, false)
	for who: Array in [[0.1, 12.4, 180.0, &"Idle"], [0.3, 11.3, 180.0, &"Idle_FoldArms"], [3.5, 12.4, 180.0, &"Idle"], [-13.0, 7.05, 180.0, &"Sitting_Idle"], [13.4, 6.15, 180.0, &"Sitting_Talking"], [4.6, 7.8, 180.0, &"Interact"]]:
		kit.spot(Vector3(who[0], STEP + 0.01, who[1]), who[2], who[3], &"civilian" if who[1] < 9.0 else &"office", OPEN, 0.55, 1, false)
	kit.spot(Vector3(13.4, STEP, 8.25), 0.0, &"Idle", &"office", OPEN, 0.9, 1, false)
	kit.spot(Vector3(-2.4, STEP, 5.0 + 1.0), -20.0, &"Idle_FoldArms", &"office", OPEN, 1.0, 1, false)
	kit.spot(Vector3(3.2, STEP, 2.9), 0.0, &"Idle_TalkingPhone", &"office", Vector2(11, 15), 0.6, 1)
	kit.spot(Vector3(-6.0, 0.05, -0.3), 90.0, &"Farm_Harvest", &"dockworker", Vector2(5, 7), 0.9)


# --- The Sound Hotel ---------------------------------------------------------------------------------------------

func _hotel_outside() -> void:
	var stone := Color(0.86, 0.74, 0.62)
	var pale := Color(0.93, 0.89, 0.80)
	var w := 23.0
	kit.paving(-w, 0.0, w, 1.6, Color(0.63, 0.61, 0.57))
	kit.paving(-w, 1.6, w, 6.2, Color(0.56, 0.55, 0.54), 14, 0.035)
	kit.paving(-w, 6.2, w, 9.0, Color(0.72, 0.68, 0.60))
	kit.paving(-w, 9.0, w, 32.0, Color(0.6, 0.58, 0.54), 11, 0.03)
	for x: float in [-7.0, -5.0, -3.0, -1.0, 1.0, 3.0, 5.0, 7.0]:
		kit.prop(&"bollard", Vector3(x, 0.04, 1.0))
	for side: float in [-1.0, 1.0]:
		bed(minf(side * 9.0, side * 19.0), 0.35, maxf(side * 9.0, side * 19.0), 1.35, 0.04, 0.5)
		kit.block(Vector3(minf(side * 14.0, side * w), 0.0, 9.0), Vector3(maxf(side * 14.0, side * w), 5.6, 32.0), stone, 11, &"stone")
		for i in 3:  # the dining room and the bar, only seen into
			var x := side * (15.6 + i * 2.9)
			kit.pane(Vector3(x, 2.4, 8.97), 2.2, 3.4, Vector3(0, 0, -1), 0.6)
			kit.box(Vector3(x - 1.25, 0.55, 8.85), Vector3(x + 1.25, 0.7, 9.0), pale)
			kit.box(Vector3(x - 1.3, 4.1, 8.75), Vector3(x + 1.3, 4.35, 9.0), pale)
			kit.box(Vector3(x - 1.3, 3.3, 7.9), Vector3(x + 1.3, 3.36, 8.95), Color(0.14, 0.28, 0.27))
			kit.box(Vector3(x - 1.3, 3.0, 7.9), Vector3(x + 1.3, 3.36, 7.94), Color(0.14, 0.28, 0.27))
		for i in 4:
			kit.pane(Vector3(side * (w + 0.02), 2.4, 12.0 + i * 5.4), 1.8, 2.6, Vector3(side, 0, 0), 0.6)
	kit.box(Vector3(-w - 0.15, 5.1, 8.7), Vector3(w + 0.15, 5.65, 9.05), pale)
	pierced(Vector3(-14.0, 0.0, 9.0), 28.0, 5.6, 0.35, stone, [[2.6, 1.35, 0.6, 4.2, true], [6.6, 1.35, 0.6, 4.2, true], [10.6, 1.0, 0.6, 4.2, true], [14.0, 1.6, 0.0, 3.0, false], [17.4, 1.0, 0.6, 4.2, true], [21.4, 1.35, 0.6, 4.2, true], [25.4, 1.35, 0.6, 4.2, true]])
	kit.block(Vector3(-14.0, 0.0, 24.0), Vector3(14.0, 5.6, 32.0), stone, 11, &"stone")
	kit.box(Vector3(-14.0, 5.55, 9.0), Vector3(14.0, 5.6, 24.0), pale)
	# The canopy: a deep roof over the drive on four posts, its edge and underside full of lamps.
	var green := Color(0.12, 0.26, 0.25)
	kit.block(Vector3(-7.0, 4.15, 1.4), Vector3(7.0, 4.75, 9.0), green, 11, &"metal")
	kit.box(Vector3(-7.15, 4.75, 1.25), Vector3(7.15, 4.87, 9.0), BRASS)
	kit.box(Vector3(-7.15, 4.05, 1.25), Vector3(7.15, 4.17, 9.0), BRASS)
	for x: float in [-6.6, 6.6]:
		for z: float in [1.75, 6.7]:
			kit.column(Vector3(x, 0.03, z), 0.14, 0.12, 4.05, BRASS, 12)
	for i in 21:
		var x := lerpf(-6.8, 6.8, i / 20.0)
		kit.light(Vector3(x - 0.07, 4.22, 1.27), Vector3(x + 0.07, 4.36, 1.4), WARM, 0.9, 7.0)
	for side: float in [-1.0, 1.0]:
		for i in 11:
			var z := lerpf(1.7, 8.7, i / 10.0)
			kit.light(Vector3(minf(side * 7.0, side * 7.13), 4.22, z - 0.07), Vector3(maxf(side * 7.0, side * 7.13), 4.36, z + 0.07), WARM, 0.9, 7.0)
	for i in 6:
		for k in 3:
			var at := Vector3(-5.0 + i * 2.0, 4.02, 2.7 + k * 2.4)
			kit.light(at - Vector3(0.12, 0, 0.12), at + Vector3(0.12, 0.03, 0.12), WARM, 0.8, 6.0)
	kit.words("THE SOUND HOTEL", Vector3(0, 4.56, 1.36), 0.36, Color(1.0, 0.84, 0.54), 1.6, 0.0, &"title")
	for x: float in [-3.4, 3.4]:
		kit.lamp(Vector3(x * 3.6, 0.04, 6.9), 0.0)
	_parts.lamps.append(kit.site.front * Transform3D(Basis.IDENTITY, Vector3(0, -2.6, 7.4)))
	# A runner to the kerb of the drive, brass posts with ropes, a stand for luggage.
	kit.box(Vector3(-1.3, 0.04, 6.3), Vector3(1.3, 0.055, 9.4), Color(0.46, 0.12, 0.13), 11, 63 - 8)
	for side: float in [-1.0, 1.0]:
		for z: float in [6.5, 8.4]:
			kit.column(Vector3(side * 1.6, 0.04, z), 0.14, 0.12, 0.04, BRASS, 12, 11, false)
			kit.column(Vector3(side * 1.6, 0.04, z), 0.025, 0.025, 0.95, BRASS, 8)
		for i in 6:
			var a := i / 6.0
			var b := (i + 1) / 6.0
			kit.rod(Vector3(side * 1.6, 0.92 - 0.25 * sin(PI * a), lerpf(6.5, 8.4, a)), Vector3(side * 1.6, 0.92 - 0.25 * sin(PI * b), lerpf(6.5, 8.4, b)), 0.025, Color(0.46, 0.12, 0.13), 6)
		kit.prop(&"pots", Vector3(side * 2.6, 0.04, 8.5))
		_box(Vector3(minf(side * 1.6, side * 1.54), 0.05, 9.36), Vector3(maxf(side * 1.6, side * 1.54), 2.95, 10.6), Color(0.40, 0.24, 0.14))
	_trolley(Vector3(3.9, 0.04, 7.6), 20.0)
	kit.block(Vector3(-8.3, 0.04, 6.5), Vector3(-7.9, 1.9, 6.9), SLATE, 11, &"metal")
	kit.words("TAXI", Vector3(-8.1, 1.62, 6.48), 0.2, Color(1.0, 0.80, 0.30), 1.4)


func _trolley(at: Vector3, degrees: float) -> void:
	_turned(at, degrees, func() -> void:
		_box(Vector3(-0.6, 0.18, -0.35), Vector3(0.6, 0.24, 0.35), BRASS)
		_box(Vector3(-0.56, 0.24, -0.31), Vector3(0.56, 0.26, 0.31), Color(0.46, 0.12, 0.13))
		for x: float in [-0.55, 0.55]:
			_rod(Vector3(x, 0.2, 0), Vector3(x, 1.75, 0), 0.025, BRASS, 6)
			for z: float in [-0.28, 0.28]:
				_drum(Vector3(x * 0.85, 0.02, z), 0.07, 0.14, IRON, 8)
		_rod(Vector3(-0.55, 1.75, 0), Vector3(0.55, 1.75, 0), 0.025, BRASS, 6)
		_box(Vector3(-0.48, 0.26, -0.26), Vector3(0.1, 0.72, 0.0), Color(0.34, 0.20, 0.12))
		_box(Vector3(-0.42, 0.72, -0.24), Vector3(0.06, 0.96, 0.0), Color(0.18, 0.30, 0.34))
		_box(Vector3(0.14, 0.26, -0.2), Vector3(0.46, 0.9, 0.06), Color(0.58, 0.44, 0.24))
		_wall(Vector3(-0.6, 0, -0.35), Vector3(0.6, 1.0, 0.35)))


func _hotel_lobby() -> void:
	var y := 0.05
	var tall := HOTEL_HIGH.y
	var back := HOTEL_HIGH.z
	var wood := Color(0.34, 0.20, 0.12)
	tiles(-14.0, 9.0, 14.0, back, y, 1.0, Color(0.78, 0.74, 0.65), Color(0.70, 0.65, 0.56))
	for part: Array in [[Vector3(-14.0, y, 9.35), Vector3(-13.94, tall, back), 1], [Vector3(13.94, y, 9.35), Vector3(14.0, tall, back), 2], [Vector3(-14.0, y, back - 0.06), Vector3(14.0, tall, back), 32]]:
		_box(part[0], part[1], Color(0.70, 0.62, 0.48), 11, part[2])
		var low: Vector3 = part[0]
		var high: Vector3 = part[1]
		var out := 0.03
		_box(low - Vector3(out, 0, out), Vector3(high.x + out, 1.25, high.z + out), wood, 11, part[2] + 4)
	_box(Vector3(-14.0, tall, 9.3), Vector3(14.0, tall + 0.06, back), Color(0.88, 0.84, 0.74), 11, 8)
	for x: float in [-14.0, -7.0, 0.0, 7.0, 14.0]:
		_box(Vector3(x - 0.2, tall - 0.3, 9.3), Vector3(x + 0.2, tall, back), Color(0.80, 0.74, 0.62), 11, 63 - 4)
	for x: float in [-7.0, 7.0]:
		for z: float in [12.6, 18.6]:
			pillar(Vector3(x, y, z), 0.32, tall - 0.3, Color(0.22, 0.38, 0.34))
			_box(Vector3(x - 0.48, tall - 0.55, z - 0.48), Vector3(x + 0.48, tall - 0.28, z + 0.48), BRASS)
	# A carpet of three colours from the door to the stairs, and chandeliers.
	_box(Vector3(-2.4, y, 9.6), Vector3(2.4, y + 0.012, 19.6), Color(0.16, 0.30, 0.29), 11, 63 - 8)
	_box(Vector3(-2.15, y + 0.012, 9.8), Vector3(2.15, y + 0.016, 19.4), Color(0.72, 0.56, 0.30), 11, 4)
	_box(Vector3(-2.05, y + 0.016, 9.9), Vector3(2.05, y + 0.02, 19.3), Color(0.46, 0.12, 0.13), 11, 4)
	for at: Vector3 in [Vector3(0, 3.7, 14.2), Vector3(-10.4, 3.9, 15.0), Vector3(10.4, 3.9, 15.0)]:
		chandelier(at, 1.0 if at.x == 0.0 else 0.7, tall)
	# The desk, and the pigeonholes with a key in most of them.
	_block(Vector3(-9.6, y, 19.0), Vector3(-2.8, 1.1, 19.5), wood)
	_box(Vector3(-9.7, 1.1, 18.9), Vector3(-2.7, 1.16, 19.62), Color(0.82, 0.80, 0.74))
	_block(Vector3(-9.6, y, 19.5), Vector3(-9.2, 1.1, 22.0), wood)
	_block(Vector3(-3.2, y, 19.5), Vector3(-2.8, 1.1, 22.0), wood)
	for i in 6:
		_box(Vector3(-9.45 + i * 1.1, 0.2, 18.97), Vector3(-8.5 + i * 1.1, 0.95, 19.0), wood.lightened(0.14))
	_drum(Vector3(-5.0, 1.16, 19.2), 0.05, 0.05, BRASS, 10, 0.02)
	_lamp_stand(Vector3(-8.9, 1.16, 19.3))
	_lamp_stand(Vector3(-3.4, 1.16, 19.3))
	_box(Vector3(-6.8, 1.16, 19.05), Vector3(-6.2, 1.19, 19.45), Color(0.40, 0.12, 0.12))
	_box(Vector3(-9.2, 1.3, back - 0.35), Vector3(-3.2, 3.3, back - 0.06), wood)
	for i in 14:
		for k in 5:
			var at := Vector3(-9.05 + i * 0.42, 1.42 + k * 0.36, back - 0.36)
			_box(at, at + Vector3(0.34, 0.28, 0.02), wood.darkened(0.55), 11, 32)
			if (i * 7 + k * 3) % 5 != 0:
				_box(at + Vector3(0.14, 0.05, -0.03), at + Vector3(0.20, 0.19, 0.0), BRASS)
	_words("RECEPTION", Vector3(-6.2, 3.55, back - 0.1), 0.24, Color(0.40, 0.27, 0.12), 0.0, &"title")
	# Stairs up to a landing with a rope across, for guests only.
	var steps := 12
	for i in steps:
		_box(Vector3(-1.9, y, 19.9 + i * 0.3), Vector3(1.9, y + 0.17 * (i + 1), 20.2 + i * 0.3), Color(0.80, 0.77, 0.69), 11, 4 + 32)
		_box(Vector3(-1.3, y + 0.17 * (i + 1), 19.89 + i * 0.3), Vector3(1.3, y + 0.17 * (i + 1) + 0.012, 20.2 + i * 0.3), Color(0.46, 0.12, 0.13), 11, 4 + 32)
	_wall(Vector3(-2.1, y, 19.8), Vector3(2.1, 2.4, back))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(minf(side * 1.9, side * 2.1), y, 19.8), Vector3(maxf(side * 1.9, side * 2.1), 0.5, back), wood)
		_rod(Vector3(side * 2.0, 1.1, 19.9), Vector3(side * 2.0, 3.0, 23.5), 0.045, BRASS, 6)
		for i in 9:
			var z := 19.95 + i * 0.42
			_rod(Vector3(side * 2.0, 0.4, z), Vector3(side * 2.0, 1.12 + (z - 19.9) * 0.528, z), 0.015, BRASS, 4)
		_drum(Vector3(side * 2.0, y, 19.75), 0.09, 1.25, BRASS, 10)
	_box(Vector3(-1.9, 2.1, back - 0.1), Vector3(1.9, 4.4, back - 0.06), Color(0.40, 0.11, 0.12))
	for i in 12:  # a curtain
		_box(Vector3(-1.9 + i * 0.32, 2.1, back - 0.16), Vector3(-1.74 + i * 0.32, 4.4, back - 0.1), Color(0.48, 0.14, 0.14))
	_rod(Vector3(-2.1, 4.45, back - 0.14), Vector3(2.1, 4.45, back - 0.14), 0.04, BRASS, 6)
	_rod(Vector3(-2.0, 0.95, 19.75), Vector3(2.0, 0.95, 19.75), 0.025, Color(0.46, 0.12, 0.13), 6)
	# Two lifts, then the corner to sit in, the piano, plants, pictures of the sound.
	for x: float in [4.2, 6.9]:
		_box(Vector3(x - 0.95, y, back - 0.14), Vector3(x + 0.95, 2.5, back - 0.06), BRASS)
		_box(Vector3(x - 0.8, y, back - 0.17), Vector3(x - 0.01, 2.3, back - 0.14), Color(0.62, 0.50, 0.32))
		_box(Vector3(x + 0.01, y, back - 0.17), Vector3(x + 0.8, 2.3, back - 0.14), Color(0.62, 0.50, 0.32))
	_box(Vector3(8.2, y, 11.0), Vector3(13.4, y + 0.012, 17.4), Color(0.22, 0.32, 0.38), 11, 63 - 8)
	sofa(Vector3(10.8, y, 11.8), 180.0, 3, Color(0.52, 0.38, 0.22))
	sofa(Vector3(10.8, y, 15.8), 0.0, 3, Color(0.52, 0.38, 0.22))
	sofa(Vector3(13.0, y, 13.8), 90.0, 2, Color(0.20, 0.34, 0.33))
	low_table(Vector3(10.8, y, 13.8), 0.6)
	sofa(Vector3(-10.6, y, 11.8), 180.0, 3, Color(0.20, 0.34, 0.33))
	sofa(Vector3(-13.0, y, 14.2), -90.0, 2, Color(0.52, 0.38, 0.22))
	low_table(Vector3(-10.8, y, 13.6), 0.5)
	_piano(Vector3(11.0, y, back - 0.2))
	for at: Vector3 in [Vector3(-13.3, y, 10.1), Vector3(13.3, y, 10.1), Vector3(-2.7, y, 10.0), Vector3(2.7, y, 10.0), Vector3(13.3, y, 22.6), Vector3(-13.2, y, 22.8)]:
		_plant(at)
	for i in 3:
		for side: float in [-1.0, 1.0]:
			var x := side * 13.9
			var z := 11.6 + i * 3.8
			_box(Vector3(minf(x, x - side * 0.05), 1.7, z - 0.8), Vector3(maxf(x, x - side * 0.05), 2.9, z + 0.8), BRASS)
			for band in 4:
				_box(Vector3(minf(x - side * 0.05, x - side * 0.055), 1.78 + band * 0.26, z - 0.72), Vector3(maxf(x - side * 0.05, x - side * 0.055), 2.04 + band * 0.26, z + 0.72),
						[Color(0.10, 0.24, 0.32), Color(0.18, 0.38, 0.44), Color(0.74, 0.60, 0.44), Color(0.56, 0.68, 0.76)][(band + i) % 4] if band > 1 else [Color(0.10, 0.24, 0.32), Color(0.16, 0.34, 0.40)][band])
	_trolley(Vector3(3.6, y, 21.4), 90.0)


func _hotel_people() -> void:
	var y := 0.05
	kit.spot(Vector3(2.1, y, 7.1), 0.0, &"Stand", &"office", Vector2(6, 24), 1.0, 0, false)  # the doorman
	kit.spot(Vector3(-6.4, y, 20.3), 0.0, &"Stand", &"office", Vector2(0, 24), 1.0, 0, false)
	kit.spot(Vector3(-4.6, y, 20.3), 10.0, &"Idle", &"office", Vector2(7, 22), 0.8, 0, false)
	kit.spot(Vector3(-4.7, y, 18.2), 180.0, &"Idle_Talking", &"civilian", Vector2(14, 22.5), 0.6, 0, false)
	const EVENING := Vector2(17.5, 23.5)
	for who: Array in [[10.1, 11.85, 180.0, &"Sitting_Talking"], [11.4, 11.85, 180.0, &"Sitting_Idle"], [10.8, 15.75, 0.0, &"Sitting_Talking"], [-10.6, 11.85, 180.0, &"Sitting_Idle"]]:
		kit.spot(Vector3(who[0], y, who[1]), who[2], who[3], &"civilian", EVENING, 0.75, 0, false)
	kit.spot(Vector3(5.6, y, 22.6), 170.0, &"Idle", &"civilian", Vector2(7, 23.5), 0.45, 0, false)
	kit.spot(Vector3(-3.0, y, 7.6), -30.0, &"Idle_Talking", &"civilian", EVENING, 0.7)
	kit.spot(Vector3(-3.5, y, 6.7), 150.0, &"Consume", &"civilian", EVENING, 0.7)
	kit.spot(Vector3(4.9, y, 7.2), 20.0, &"Idle_TalkingPhone", &"civilian", Vector2(16, 24), 0.5)
	for x in TAXIS.slice(0, 2):  # their drivers lean about
		kit.spot(Vector3(x + 0.6, y, 5.6), 0.0, &"Idle_FoldArms", &"civilian", Vector2(6, 2), 0.6)
