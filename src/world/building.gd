class_name Building
extends RefCounted
## Decides what stands on a lot, then draws it near or far. Building space: x along the front, y up, -Z to the road,
## the front edge at z = 0 and the back at z = lot depth.

## One box-shaped part of a building.
class Mass:
	var x0: float
	var x1: float
	var z0: float
	var z1: float
	var y: float
	var floors: int
	var rise: float  # floor height
	var roof: StringName = &"flat"
	var pitch := 0.5
	var ground: StringName = &""  # bay used along the street at ground level
	var front: Array = [&"window"]  # bays across a street facade, repeated
	var back: Array = [&"window", &"blank"]
	var sides: Array = []  # empty means bare walls
	var bay := 3.0
	var band := 0.0  # string course at every floor
	var parapet := 0.9
	var room := false  # there is a real room behind the ground floor
	var ring := PackedVector2Array()  # corners in x and z where the plan is no rectangle, anticlockwise from above; x0 to z1 still bound it
	var far_only := false  # stands in, from afar, for what a site builds itself

	func top() -> float:
		return y + floors * rise

const SEA := [Color(0.60, 0.70, 0.64), Color(0.55, 0.66, 0.70), Color(0.80, 0.73, 0.60), Color(0.80, 0.65, 0.58), Color(0.86, 0.84, 0.78),
	Color(0.68, 0.48, 0.40), Color(0.56, 0.60, 0.48), Color(0.58, 0.58, 0.66), Color(0.84, 0.77, 0.68), Color(0.66, 0.76, 0.76)]
const STONE := [Color(0.80, 0.78, 0.72), Color(0.72, 0.72, 0.70), Color(0.62, 0.64, 0.66), Color(0.76, 0.70, 0.62), Color(0.58, 0.62, 0.60)]
const DOORS := [Color(0.13, 0.27, 0.28), Color(0.34, 0.13, 0.10), Color(0.12, 0.18, 0.28), Color(0.42, 0.33, 0.16), Color(0.20, 0.27, 0.18), Color(0.75, 0.73, 0.68)]
const SHEET := [Color(0.42, 0.52, 0.52), Color(0.60, 0.57, 0.50), Color(0.50, 0.30, 0.22), Color(0.36, 0.42, 0.46), Color(0.68, 0.68, 0.66)]
## Average look of each texture layer, for the far version.
const LAYER_COLOUR := [Color(0.72, 0.72, 0.72), Color(0.7, 0.7, 0.7), Color(0.72, 0.72, 0.72), Color(0.62, 0.55, 0.49), Color(0.40, 0.28, 0.23),
	Color(0.52, 0.25, 0.14), Color(0.36, 0.36, 0.33), Color(0.50, 0.48, 0.44), Color(0.70, 0.70, 0.70), Color(0.42, 0.24, 0.17),
	Color(0.24, 0.22, 0.15), Color(0.71, 0.71, 0.71), Color(0.60, 0.55, 0.46), Color(0.48, 0.44, 0.38), Color(0.40, 0.38, 0.35),
	Color(0.12, 0.10, 0.09), Color(0.19, 0.17, 0.15)]

static var kit: FacadeKit

var lot: WorldMap.Lot
var masses: Array[Mass] = []
var wall: Color
var trim: Color
var accent: Color
var metal: Color
var roof: Color
var plinth: Color
var plinth_height := 0.5
var use := 0.0  # glass type: 0 home, 0.33 office, 0.66 shop, 1 industry
var shops := false
var awnings := false
var signs: Array[Array] = []  # [transform in building space, width, height, index]
var fixed_signs := 0  # signs chosen with the design; shopfronts add more when drawn
var extras := PackedStringArray()

var _random := RandomNumberGenerator.new()
var _drawn: Array[Array] = []  # bays of the last draw, for Dressing
var _wall_raw: Color
var _roof_raw: Color
var _trim_raw: Color


func _init(on: WorldMap.Lot, city_seed: int) -> void:
	lot = on
	_random.seed = hash([city_seed, lot.id, "building"])
	_paint(_pick(SEA), _random.randi_range(0, 2), Color(0.80, 0.78, 0.73), 0, _pick(DOORS), Color(1, 1, 1), 5)
	# Rough stone, cobbles set on edge or plain render, all paler than the island's black rock.
	plinth = [MeshBatch.tint(Color(1.05, 0.98, 0.9), 14), MeshBatch.tint(Color(0.86, 0.9, 0.98), 14), MeshBatch.tint(Color(0.58, 0.58, 0.57), 11)][lot.id % 3]
	metal = MeshBatch.tint(Color(0.10, 0.11, 0.12), 11)
	match lot.style:
		&"terrace": _terrace()
		&"quay_house": _quay_house()
		&"warehouse": _warehouse()
		&"block": _block()
		&"tower": _tower()
		&"shed": _shed()
		&"villa": _villa()
		&"civic": _civic()
		&"canal_house": _canal_house()
		&"tenement": _tenement()
		&"arcade": _arcade()
		&"motel": _motel()
		&"house": _house()
		&"farmhouse": _farmhouse()
		&"office", &"meridian", &"bank", &"grand_hotel": Tower.new(self).design()
	if Interiors.has(lot.place):
		_open_up()
	fixed_signs = signs.size()


## Gives the ground floor its own storey with real openings, and one sign centred over the door.
func _open_up() -> void:
	var spec := Interiors.spec_of(lot.place)
	var body := masses[0]
	body.room = true
	awnings = false
	if body.floors > 1 and lot.place != &"boatyard":
		var upper := _mass(body.x0, body.x1, body.z0, body.z1, spec.rise, body.floors - 1, body.rise)
		for part: StringName in [&"roof", &"pitch", &"front", &"back", &"sides", &"bay", &"band", &"parapet"]:
			upper.set(part, body.get(part))
		body.floors = 1
		body.roof = &"none"
		# Anything standing on the old roof moves up with it.
		for mass in masses:
			if mass != upper and mass.y > 0.1:
				mass.y += spec.rise - body.rise
		masses.erase(upper)
		masses.insert(1, upper)
	body.rise = spec.rise
	body.bay = spec.bay
	body.band = 0.0
	body.back = [&"blank"]
	body.sides = [] if not Interiors.has_gate(lot.place) else [&"clerestory", &"blank"]
	if lot.style == &"civic":
		body.ground = &"window_tall"
		return  # its sign hangs from the portico
	signs.clear()
	if Interiors.HOMES.has(lot.place):
		body.ground = &"door"
		return
	if Interiors.SAME_AS.has(lot.place):
		return
	var gate := Interiors.has_gate(lot.place)
	if CityMaterials.NAMED.has(lot.place) and not gate:
		body.ground = &"shop"
	var shop := Interiors.kind(lot.place) in [&"gun_shop", &"clothes_shop", &"bar"] or CityMaterials.NAMED.has(lot.place) and not gate
	if lot.place == &"basalt":
		return  # whoever is wanted there knows the door
	if shop:
		signs.append([Transform3D(Basis(Vector3.UP, PI), Vector3(0, body.rise * 2.75 / FacadeKit.H + 0.36, -0.285)), 5.6, 0.52, _sign_index()])
	elif gate:
		signs.append([Transform3D(Basis(Vector3.UP, PI), Vector3(0, body.rise * 2.56 / FacadeKit.H + 0.62, -0.17)), 8.0, 0.85, _sign_index()])


func _pick(from: Array) -> Variant:
	return from[_random.randi_range(0, from.size() - 1)]


func _paint(wall_colour: Color, wall_layer: int, trim_colour: Color, trim_layer: int, accent_colour: Color, roof_colour: Color, roof_layer: int) -> void:
	wall = MeshBatch.tint(wall_colour, wall_layer)
	trim = MeshBatch.tint(trim_colour, trim_layer)
	accent = MeshBatch.tint(accent_colour, 11)
	roof = MeshBatch.tint(roof_colour, roof_layer)
	_wall_raw = wall_colour * LAYER_COLOUR[wall_layer]
	_trim_raw = trim_colour * LAYER_COLOUR[trim_layer]
	_roof_raw = roof_colour * LAYER_COLOUR[roof_layer]


func _mass(x0: float, x1: float, z0: float, z1: float, y: float, floors: int, rise: float) -> Mass:
	var mass := Mass.new()
	mass.x0 = x0
	mass.x1 = x1
	mass.z0 = z0
	mass.z1 = z1
	mass.y = y
	mass.floors = floors
	mass.rise = rise
	masses.append(mass)
	return mass


func _terrace() -> void:
	var w := lot.width * 0.5
	var layer := 3 if _random.randf() < 0.16 else _random.randi_range(0, 2)
	var colour: Color = _pick(SEA) if layer != 3 else Color(1, 1, 1)
	var roll := _random.randf()
	_paint(colour, layer, Color(0.80, 0.78, 0.73), 0, _pick(DOORS), Color(1, 1, 1) * _random.randf_range(0.8, 1.05), 5 if roll < 0.72 else 7)
	plinth_height = _random.randf_range(0.5, 0.95)
	var setback := lot.floors >= 3 and _random.randf() < 0.3
	var body := _mass(-w, w, 0.0, lot.depth, 0.0, lot.floors - (1 if setback else 0), 3.05)
	body.bay = _random.randf_range(2.5, 3.1)
	shops = _random.randf() < (0.3 if lot.road >= 0 and lot.width > 9.0 else 0.0) or Interiors.kind(lot.place) == &"gun_shop"
	body.ground = &"shop" if shops else &"door"
	body.front = _pick([[&"window_shutters"], [&"balcony_shutters", &"window_shutters"], [&"balcony"], [&"window_tall"], [&"window", &"balcony", &"window"], [&"window_shutters", &"window_small"]])
	body.back = [&"window", &"blank", &"window_small"]
	body.sides = [] if _random.randf() < 0.6 else [&"blank", &"window_small", &"blank"]
	body.band = 0.0 if _random.randf() < 0.5 else 0.12
	if setback:
		body.roof = &"terrace"
		body.parapet = 0.95
		var attic := _mass(-w + 0.6, w - _random.randf_range(0.6, 3.0), 2.6, lot.depth, body.top(), 1, 2.8)
		attic.bay = 3.0
		attic.front = [&"window_wide"]
		attic.roof = &"gable" if _random.randf() < 0.5 else &"flat"
		attic.parapet = 0.3
	else:
		body.roof = &"flat" if roll > 0.9 else (&"hip" if _random.randf() < 0.25 else &"gable")
		body.pitch = _random.randf_range(0.36, 0.52)
	extras.append("chimney")
	if _random.randf() < 0.4:
		extras.append("tank")
	if shops:
		awnings = _random.randf() < 0.7


func _quay_house() -> void:
	var w := lot.width * 0.5
	var roll := _random.randf()
	if roll < 0.3:
		_paint(Color(1, 1, 1), 4, Color(0.76, 0.75, 0.70), 11, _pick(DOORS), Color(1, 1, 1), 7)
	else:
		_paint(_pick(SEA), _random.randi_range(0, 3) % 3, Color(0.78, 0.76, 0.70), 0, _pick(DOORS), Color(1, 1, 1), 7 if roll < 0.7 else 5)
	var body := _mass(-w, w, 0.0, lot.depth, 0.0, lot.floors, 3.4)
	body.bay = _random.randf_range(2.8, 3.3)
	shops = _random.randf() < 0.75
	awnings = _random.randf() < 0.75
	body.ground = &"shop" if shops else &"window_wide"
	body.front = _pick([[&"window_tall"], [&"window"], [&"balcony", &"window_tall"], [&"window_tall", &"window_tall", &"balcony"]])
	body.sides = [&"window", &"blank"]
	body.band = 0.16
	body.roof = &"hip" if _random.randf() < 0.5 else &"front_gable"
	body.pitch = 0.5
	extras.append("chimney")


func _warehouse() -> void:
	var w := lot.width * 0.5
	var brick := _random.randf() < 0.55
	if brick:
		_paint(Color(1, 1, 1) * _random.randf_range(0.8, 1.0), 4, Color(0.60, 0.60, 0.58), 11, _pick(DOORS), _pick(SHEET), 8)
	else:
		_paint(_pick(SHEET), 8, Color(0.5, 0.5, 0.5), 11, _pick(DOORS), _pick(SHEET), 8)
	plinth_height = 0.9
	use = 1.0
	var body := _mass(-w, w, 0.0, lot.depth, 0.0, lot.floors, 5.4 if lot.floors == 1 else 4.4)
	body.bay = 4.4
	body.ground = &"roller"
	body.front = [&"window_wide"] if brick else [&"clerestory", &"clerestory", &"blank"]
	body.back = [&"clerestory"]
	body.sides = [&"clerestory", &"blank"]
	body.roof = &"sawtooth" if _random.randf() < 0.45 else &"gable"
	body.pitch = 0.3
	extras.append("vents")
	if lot.place == &"boatyard" or Interiors.kind(lot.place) == &"garage" or _random.randf() < 0.4:
		signs.append([Transform3D(Basis(Vector3.UP, PI), Vector3(0, body.rise - 1.15, -0.12)), minf(lot.width * 0.5, 9.0), 1.0, _sign_index()])


func _block() -> void:
	var w := lot.width * 0.5
	_paint(_pick(STONE), _pick([0, 1, 11, 11]), Color(0.70, 0.70, 0.68), 11, _pick([Color(0.12, 0.14, 0.15), Color(0.20, 0.16, 0.12), Color(0.60, 0.60, 0.58)]), Color(0.42, 0.42, 0.42), 11)
	plinth_height = 0.45
	use = 0.33 if _random.randf() < 0.5 else 0.0
	shops = true
	var cut := _random.randf() < 0.45
	var tall := lot.floors
	var base := _mass(-w, w, 0.0, lot.depth, 0.0, 1, 4.4)
	base.ground = &"shop"
	base.bay = 4.0
	base.sides = [&"shop", &"blank"]
	base.back = [&"roller", &"blank"]
	base.roof = &"none"
	base.band = 0.4
	awnings = _random.randf() < 0.35
	var upper: Array = _pick([[&"window_wide"], [&"loggia", &"window_wide"], [&"fins"], [&"window_tall", &"window_tall", &"balcony"], [&"loggia"], [&"window"]])
	var lower := maxi(tall - (3 if cut else 1), 1)
	var body := _mass(-w, w, 0.0, lot.depth, 4.4, lower, 3.3)
	body.front = upper
	body.back = [&"window", &"window_small"]
	body.sides = [&"window", &"blank", &"window"]
	body.band = 0.0 if upper[0] == &"fins" else 0.14
	body.bay = 3.3
	if cut and tall - 1 > lower:
		body.roof = &"terrace"
		var top := _mass(-w + 2.2, w - 2.2, 2.4, lot.depth - 2.0, body.top(), tall - 1 - lower, 3.2)
		top.front = [&"window_wide"]
		top.sides = [&"window_wide"]
		top.back = [&"window_wide"]
	extras.append("plant")


func _tower() -> void:
	var w := lot.width * 0.5
	var glassy := _random.randf() < 0.5
	_paint(_pick(STONE), 11, Color(0.22, 0.26, 0.28) if glassy else Color(0.60, 0.60, 0.58), 11, Color(0.16, 0.17, 0.18), Color(0.4, 0.4, 0.42), 11)
	use = 0.33
	shops = true
	plinth_height = 0.4
	var podium := _mass(-w, w, 0.0, lot.depth, 0.0, 1, 5.2)
	podium.ground = &"shop"
	podium.sides = [&"shop", &"blank"]
	podium.back = [&"roller", &"blank"]
	podium.bay = 4.4
	podium.roof = &"none"
	podium.band = 0.5
	var shelf := _mass(-w, w, 0.0, lot.depth, 5.2, 2, 3.6)
	shelf.front = [&"fins"]
	shelf.sides = [&"fins"]
	shelf.back = [&"window_wide"]
	shelf.bay = 3.4
	shelf.roof = &"terrace"
	# The shaft narrows in steps, each one turned toward the bay with a deeper terrace.
	var skin: Array = [&"curtain"] if glassy else _pick([[&"fins"], [&"window_wide"]])
	var left := lot.floors - 3
	var y := shelf.top()
	var inset := 1.6
	var tiers := 3 if left > 11 else 2
	for tier in tiers:
		var floors := ceili(left * (0.5 if tier == 0 else 0.6)) if tier < tiers - 1 else left
		left -= floors
		if floors <= 0:
			break
		var shaft := _mass(-w + inset, w - inset, inset + tier * 2.2, lot.depth - inset, y, floors, 3.5)
		shaft.front = skin
		shaft.sides = skin
		shaft.back = skin
		shaft.bay = 3.2
		shaft.roof = &"terrace" if tier < tiers - 1 else &"flat"
		shaft.parapet = 1.1
		shaft.band = 0.0 if glassy else 0.1
		y = shaft.top()
		inset += 1.7
	extras.append("plant")
	extras.append("mast")


func _shed() -> void:
	var w := lot.width * 0.5
	if lot.district == &"acre":
		_barn(w)
		return
	_paint(_pick(SHEET), 8, Color(0.42, 0.42, 0.42), 11, Color(0.35, 0.37, 0.36), Color(0.62, 0.62, 0.60) if _random.randf() < 0.6 else Color(0.8, 0.8, 0.8), 8 if _random.randf() < 0.6 else 9)
	plinth_height = 1.1
	use = 1.0
	var body := _mass(-w, w, 0.0, lot.depth, 0.0, 1, _random.randf_range(6.0, 8.5))
	body.bay = 5.0
	body.ground = &"roller"
	body.front = [&"clerestory"]
	body.back = [&"clerestory"]
	body.sides = [&"clerestory", &"blank"]
	body.roof = &"gable" if _random.randf() < 0.6 else &"sawtooth"
	body.pitch = 0.22
	extras.append("vents")
	if _random.randf() < 0.5:
		extras.append("tanks")
	if _random.randf() < 0.35:
		extras.append("stack")


func _barn(w: float) -> void:
	var stone := _random.randf() < 0.35
	_paint(_pick(SANDSTONE) if stone else _pick([Color(0.46, 0.20, 0.15), Color(0.34, 0.27, 0.21), Color(0.24, 0.25, 0.24), Color(0.62, 0.60, 0.54)]), 3 if stone else 8, Color(0.80, 0.78, 0.72), 11,
			Color(0.26, 0.20, 0.15), Color(0.7, 0.68, 0.66), 7 if stone else 9)
	plinth_height = 0.4
	use = 1.0
	var body := _mass(-w, w, 0.0, lot.depth, 0.0, 1, _random.randf_range(4.0, 5.2))
	body.bay = 5.0
	body.ground = &"roller"
	body.front = [&"blank"]
	body.back = [&"blank"]
	body.sides = [&"blank", &"window_small"]
	body.roof = &"gable"
	body.pitch = _random.randf_range(0.55, 0.8)
	if _random.randf() < 0.45:
		extras.append("tanks")


func _villa() -> void:
	var w := lot.width * 0.5
	var modern := _random.randf() < 0.5
	_paint(_pick([Color(0.88, 0.87, 0.83), Color(0.78, 0.79, 0.78), Color(0.84, 0.78, 0.68), Color(0.62, 0.70, 0.70)]), _random.randi_range(0, 1), Color(0.8, 0.92, 1.15) * 1.7 if modern else Color(0.80, 0.80, 0.76), 16 if modern else 0,
			_pick(DOORS), Color(0.55, 0.55, 0.57) if modern else Color(1, 1, 1), 11 if modern else 7)
	plinth_height = 0.35
	if Interiors.has(lot.place):
		_cottage(w)
		return
	var split := _random.randf_range(-0.15, 0.3) * w
	var tall := _mass(-w, split, 0.0, lot.depth, 0.0, lot.floors, 3.1)
	var low := _mass(split, w, _random.randf_range(0.8, 2.4), lot.depth - _random.randf_range(0.0, 2.0), 0.0, 1, 3.2)
	for mass: Mass in [tall, low]:
		mass.bay = 3.2
		mass.front = [&"window_wide", &"window_tall"] if modern else [&"window_shutters"]
		mass.sides = [&"window_wide", &"blank"]
		mass.back = [&"loggia", &"window_wide"]
		mass.roof = &"flat" if modern else &"hip"
		mass.parapet = 0.35
		mass.pitch = 0.45
	tall.ground = &"door"
	low.ground = &"roller" if low.x1 - low.x0 > 3.4 else &"window_wide"
	if not modern:
		extras.append("chimney")
	extras.append("garden")


## The villa Ines can buy: one white body with its door in the middle.
func _cottage(w: float) -> void:
	_paint(Color(0.88, 0.87, 0.83), 0, Color(0.80, 0.78, 0.73), 0, DOORS[2], Color(1, 1, 1), 7)
	var body := _mass(-w, w, 0.0, lot.depth, 0.0, 1, 3.2)
	body.front = [&"window_shutters"]
	body.roof = &"hip"
	body.pitch = 0.45
	extras.append("chimney")
	extras.append("garden")


func _civic() -> void:
	var w := lot.width * 0.5
	_paint(Color(0.82, 0.79, 0.71) if lot.place == &"hospital" else Color(0.66, 0.69, 0.70), 11, Color(0.86, 0.84, 0.78), 11, Color(0.12, 0.2, 0.22), Color(0.4, 0.46, 0.44), 11)
	use = 0.33
	plinth_height = 1.0
	var body := _mass(-w, w, 3.4, lot.depth, 0.0, lot.floors, 3.9)
	body.ground = &"door_double"
	body.front = [&"window_tall"]
	body.sides = [&"window_tall", &"window"]
	body.back = [&"window"]
	body.band = 0.2
	body.bay = 3.4
	body.parapet = 1.2
	extras.append("portico")
	extras.append("plant")
	signs.append([Transform3D(Basis(Vector3.UP, PI), Vector3(0, 7.75, -0.06)), 10.0, 0.95, -2 if lot.place == &"hospital" else -1])


# --- Skelmar -----------------------------------------------------------------------------------------------------

const BRICK := [Color(1, 1, 1), Color(0.82, 0.78, 0.76), Color(1.08, 0.92, 0.82), Color(0.7, 0.66, 0.66)]
const SANDSTONE := [Color(0.86, 0.78, 0.64), Color(0.80, 0.72, 0.62), Color(0.74, 0.72, 0.68), Color(0.88, 0.83, 0.74)]


## Tall and narrow, gable to the water, with a loading door over the street door.
func _canal_house() -> void:
	var w := lot.width * 0.5
	var brick := _random.randf() < 0.7
	_paint(_pick(BRICK) if brick else _pick(SEA), 4 if brick else _random.randi_range(0, 2), Color(0.82, 0.80, 0.74), 11, _pick(DOORS), Color(1, 1, 1) * _random.randf_range(0.75, 1.0), 7 if _random.randf() < 0.7 else 5)
	plinth_height = 0.7
	var body := _mass(-w, w, 0.0, lot.depth, 0.0, lot.floors, _random.randf_range(3.0, 3.3))
	body.bay = _random.randf_range(2.4, 2.9)
	shops = _random.randf() < 0.42
	body.ground = &"shop" if shops else (&"door" if _random.randf() < 0.7 else &"roller")
	body.front = _pick([[&"window_tall"], [&"window"], [&"window_tall", &"window_shutters", &"window_tall"], [&"window_tall", &"balcony", &"window_tall"]])
	body.back = [&"window", &"window_small"]
	body.band = 0.0 if _random.randf() < 0.6 else 0.12
	var roll := _random.randf()
	body.roof = &"front_gable" if roll < 0.72 else (&"hip" if roll < 0.86 else &"flat")
	body.pitch = _random.randf_range(0.7, 1.05) if body.roof == &"front_gable" else 0.5
	extras.append("chimney")
	awnings = shops and _random.randf() < 0.5


## Long brick or sandstone fronts, shops below and flats above.
func _tenement() -> void:
	var w := lot.width * 0.5
	var brick := _random.randf() < 0.6
	_paint(_pick(BRICK) if brick else _pick(SANDSTONE), 4 if brick else 11, Color(0.80, 0.76, 0.68), 11, _pick(DOORS), Color(0.5, 0.5, 0.52), 7)
	plinth_height = 0.6
	shops = _random.randf() < 0.4
	var body := _mass(-w, w, 0.0, lot.depth, 0.0, lot.floors, 3.15)
	body.bay = _random.randf_range(2.7, 3.2)
	body.ground = &"shop" if shops else &"door"
	body.front = _pick([[&"window_tall"], [&"window", &"window", &"balcony"], [&"window_tall", &"window"], [&"window"], [&"window_wide", &"window", &"window"]])
	body.back = [&"window", &"balcony", &"window_small"]
	body.sides = [&"blank", &"window_small", &"blank"]
	body.band = 0.14 if _random.randf() < 0.6 else 0.0
	body.roof = &"flat" if _random.randf() < 0.55 else &"hip"
	body.parapet = 1.0
	body.pitch = 0.4
	extras.append("chimney")
	extras.append("tank" if _random.randf() < 0.4 else "plant" if body.roof == &"flat" else "chimney")
	awnings = shops and _random.randf() < 0.6


## The old stone streets round the hill: a high shop floor, tall windows above it and a deep cornice.
func _arcade() -> void:
	var w := lot.width * 0.5
	_paint(_pick(SANDSTONE), 11 if _random.randf() < 0.7 else 0, Color(0.88, 0.85, 0.77), 11, _pick(DOORS), Color(0.46, 0.5, 0.5), 7)
	plinth_height = 0.5
	shops = _random.randf() < 0.72 or lot.design > 0
	var ground := _mass(-w, w, 0.0, lot.depth, 0.0, 1, 4.6)
	ground.bay = 4.0
	ground.ground = &"shop" if shops else &"door_double"
	ground.front = [&"window_tall"]
	ground.sides = [&"window_tall", &"blank"]
	ground.back = [&"door", &"blank"]
	ground.roof = &"none"
	ground.band = 0.42
	var upper := _mass(-w, w, 0.0, lot.depth, 4.6, lot.floors - 1, 3.6)
	upper.bay = _random.randf_range(2.9, 3.4)
	upper.front = _pick([[&"window_tall"], [&"balcony", &"window_tall", &"window_tall"], [&"window_tall", &"balcony"]])
	upper.sides = [&"window_tall", &"blank", &"window"]
	upper.back = [&"window"]
	upper.band = 0.22
	var roll := _random.randf()
	upper.roof = &"hip" if roll < 0.6 else &"flat"
	upper.pitch = 0.6
	upper.parapet = 1.2
	extras.append("chimney")
	awnings = shops and _random.randf() < 0.45


## Two floors of rooms behind galleries, set back behind their parking.
func _motel() -> void:
	var w := lot.width * 0.5
	_paint(_pick([Color(0.86, 0.80, 0.70), Color(0.70, 0.80, 0.78), Color(0.85, 0.72, 0.64), Color(0.80, 0.80, 0.76)]), 1, Color(0.35, 0.42, 0.42), 11, _pick(DOORS), Color(0.5, 0.5, 0.5), 11)
	plinth_height = 0.3
	var office := w - 7.5
	var rooms := _mass(-w, office, 1.0, lot.depth, 0.0, lot.floors, 3.0)
	rooms.bay = 3.7
	rooms.ground = &"window_wide"
	rooms.front = [&"balcony"]
	rooms.back = [&"window_small", &"blank"]
	rooms.band = 0.18
	rooms.parapet = 0.5
	var desk := _mass(office, w, 0.0, lot.depth - 1.0, 0.0, 1, 4.2)
	desk.ground = &"shop"
	desk.bay = 3.7
	desk.sides = [&"window_wide"]
	desk.parapet = 1.4
	shops = true
	extras.append("plant")
	signs.append([Transform3D(Basis(Vector3.UP, PI), Vector3((office + w) * 0.5, 4.7, -0.12)), 6.0, 0.8, _sign_index()])


## A family house with its garage, a hedge and a lawn.
func _house() -> void:
	var w := lot.width * 0.5
	var walls: Array = [Color(0.90, 0.88, 0.82), Color(0.78, 0.82, 0.80), Color(0.86, 0.80, 0.70), Color(0.72, 0.76, 0.80), Color(0.84, 0.76, 0.70)]
	var brick := _random.randf() < 0.35
	_paint(_pick(BRICK) if brick else _pick(walls), 4 if brick else 1, Color(0.90, 0.89, 0.85), 11, _pick(DOORS), Color(1, 1, 1) * _random.randf_range(0.8, 1.0), 7 if _random.randf() < 0.55 else 5)
	plinth_height = 0.35
	var flip := -1.0 if _random.randf() < 0.5 else 1.0
	var split := w - 3.9
	var main := _mass(minf(-w * flip, split * flip), maxf(-w * flip, split * flip), 0.0, lot.depth, 0.0, lot.floors, 2.9)
	main.bay = 2.8
	main.ground = &"door"
	main.front = _pick([[&"window_wide"], [&"window_shutters"], [&"window", &"window_wide"]])
	main.back = [&"window_wide", &"window"]
	main.sides = [&"window", &"blank"]
	main.roof = &"gable" if _random.randf() < 0.65 else &"hip"
	main.pitch = _random.randf_range(0.55, 0.8)
	var garage := _mass(minf(w * flip, split * flip), maxf(w * flip, split * flip), 1.4, lot.depth - 1.5, 0.0, 1, 2.9)
	garage.bay = 4.0
	garage.ground = &"roller"
	garage.front = [&"roller"]
	garage.back = [&"window_small"]
	garage.roof = &"front_gable" if _random.randf() < 0.5 else &"flat"
	garage.pitch = 0.5
	garage.parapet = 0.3
	extras.append("chimney")
	extras.append("garden")


func _farmhouse() -> void:
	var w := lot.width * 0.5
	var stone := _random.randf() < 0.5
	_paint(_pick(SANDSTONE) if stone else Color(0.88, 0.86, 0.80), 3 if stone else 1, Color(0.82, 0.80, 0.74), 11, _pick(DOORS), Color(0.8, 0.8, 0.82), 7)
	plinth_height = 0.5
	var main := _mass(-w, w * 0.35, 0.0, lot.depth, 0.0, 2, 2.9)
	main.bay = 3.0
	main.ground = &"door"
	main.front = [&"window_shutters"]
	main.back = [&"window", &"blank"]
	main.roof = &"gable"
	main.pitch = 0.72
	var barn := _mass(w * 0.35, w, 0.6, lot.depth, 0.0, 1, 3.4)
	barn.ground = &"roller"
	barn.bay = 4.0
	barn.front = [&"roller"]
	barn.back = [&"blank"]
	barn.roof = &"gable"
	barn.pitch = 0.6
	extras.append("chimney")
	extras.append("garden")


func _sign_index() -> int:
	match Interiors.kind(lot.place):
		&"boatyard": return -3
		&"garage": return -4
		&"gun_shop": return -5
		&"clothes_shop": return -6
		&"bar": return CityMaterials.SHOP_NAMES.find("Pilot's Rest")
	if CityMaterials.NAMED.has(lot.place):
		return CityMaterials.SHOP_NAMES.find(CityMaterials.NAMED[lot.place])
	var index := _random.randi_range(0, CityMaterials.SHOP_NAMES.size() - 1)
	if lot.transform.origin.x > PortMaren.FAR_SIDE and CityMaterials.SHOP_NAMES[index] in ["Pilot's Rest", "Maren Ferry Tickets"]:
		index = 8  # those two belong to Port Maren
	return free_name(index)


## The first name from here on that no real place in the town bears.
static func free_name(index: int) -> int:
	while CityMaterials.SHOP_NAMES[index] in CityMaterials.NAMED.values():
		index = (index + 1) % CityMaterials.SHOP_NAMES.size()
	return index


## The four walls of a mass: [middle of the wall at its foot, basis (right, up, out), length, is front, is back].
static func walls(mass: Mass) -> Array[Array]:
	if not mass.ring.is_empty():
		var out: Array[Array] = []
		for i in mass.ring.size():
			var from := mass.ring[i]
			var to := mass.ring[(i + 1) % mass.ring.size()]
			var along := Vector3(to.x - from.x, 0, to.y - from.y)
			var face := along.normalized().cross(Vector3.UP)
			out.append([Vector3((from.x + to.x) * 0.5, mass.y, (from.y + to.y) * 0.5), Basis(along.normalized(), Vector3.UP, face), along.length(),
				0 if face.z < -0.95 else (1 if face.z > 0.95 else 2)])
		return out
	var cx := (mass.x0 + mass.x1) * 0.5
	var cz := (mass.z0 + mass.z1) * 0.5
	return [
		[Vector3(cx, mass.y, mass.z0), Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), mass.x1 - mass.x0, 0],
		[Vector3(cx, mass.y, mass.z1), Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK), mass.x1 - mass.x0, 1],
		[Vector3(mass.x1, mass.y, cz), Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), mass.z1 - mass.z0, 2],
		[Vector3(mass.x0, mass.y, cz), Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), mass.z1 - mass.z0, 2],
	]


func draw(parts: CityParts) -> void:
	var solid := parts.solid
	var glass := parts.glass
	var xf := Transform3D(lot.transform.basis, lot.transform.origin - parts.origin)
	_random.seed = hash([lot.id, "bays"])
	if masses[0].room:
		parts.lining = MeshBatch.new()
	for mass in masses:
		if mass.far_only:
			continue
		for side in walls(mass):
			_facade(parts, xf, mass, side)
		_roof(solid, glass, xf, mass, true)
	Tower.new(self).draw(parts, xf)
	_ground_works(solid, glass, xf, parts.land)
	_extras(parts, xf)
	for mark: Array in signs:
		_sign(parts.signs, xf * (mark[0] as Transform3D), mark[1], mark[2], mark[3])
	Dressing.new(parts, hash([lot.id, "dressing"])).building(self, _drawn)
	_drawn = []
	if masses[0].room:
		_doorway(parts, xf)
		var fitter := Interiors.new()
		if Interiors.kind(lot.place) in PublicRooms.PLACES:
			fitter = PublicRooms.new()
		elif lot.place in LawRooms.LAW:
			fitter = LawRooms.new()
		elif lot.place in HomeRooms.PLACES_OF:
			fitter = HomeRooms.new()
		elif lot.place == &"cab_office":
			fitter = CabRoom.new()
		elif lot.place == &"fire_house":
			fitter = FireRoom.new()
		elif lot.place == &"car_dealer":
			fitter = DealerRoom.new()
		elif lot.place == &"cinema":
			fitter = CinemaRoom.new()
		elif lot.place == &"vinyl":
			fitter = VinylRoom.new()
		elif lot.place == &"books":
			fitter = BooksRoom.new()
		elif lot.place == &"basalt":
			fitter = ClubRoom.new()
		elif lot.place in EveningRooms.EVENING:
			fitter = EveningRooms.new()
		fitter.furnish(parts, lot)
	_solids(parts)


func _facade(parts: CityParts, xf: Transform3D, mass: Mass, side: Array) -> void:
	var solid := parts.solid
	var glass := parts.glass
	var foot: Vector3 = side[0]
	var turn: Basis = side[1]
	var length: float = side[2]
	var facing: int = side[3]
	var choices: Array = mass.front if facing == 0 else (mass.back if facing == 1 else mass.sides)
	var wall_xf := xf * Transform3D(turn, foot)
	if choices.is_empty():
		var half := length * 0.5
		var top := mass.floors * mass.rise
		solid.quad(wall_xf * Vector3(-half, 0, 0), wall_xf * Vector3(half, 0, 0), wall_xf * Vector3(half, top, 0), wall_xf * Vector3(-half, top, 0),
				wall, Vector2(mass.y, 1), Vector2(mass.y, 1), Vector2(mass.y + top, 1), Vector2(mass.y + top, 1))
		return
	var count := maxi(roundi(length / mass.bay), 1)
	var wide := length / count
	var turned := xf.basis * turn
	var scaled := Basis(turned.x * (wide / 3.0), turned.y * (mass.rise / FacadeKit.H), turned.z)
	var colours: Array[Color] = [wall, trim, accent, metal]
	var entrance := _random.randi_range(0, count - 1) if count < 5 and mass.ground != &"lobby" else count / 2
	for level in mass.floors:
		var y := level * mass.rise
		var ground := mass.y < 0.1 and level == 0
		for i in count:
			var name: StringName = choices[i % choices.size()]
			var room := use
			if ground and facing == 0 and not mass.ground.is_empty():
				name = mass.ground
				if mass.ground == &"door" and i != entrance:
					name = &"window" if choices[0] in [&"balcony", &"balcony_shutters", &"window_tall"] else choices[i % choices.size()]
				elif mass.ground == &"door_double" and absi(i * 2 - count + 1) > 2:
					name = &"window_tall"
				elif mass.ground == &"shop":
					room = 0.66
					if i == entrance:
						name = &"door_double" if count > 3 else &"door"
				elif mass.ground == &"roller":
					name = _roller_bay(i)
				elif mass.ground == &"lobby" and i == entrance:
					name = &"lobby_door"
			elif ground and mass.ground == &"lobby" and count == 1 and turn.z.z < -0.6 and turn.z.z > -0.8:
				name = &"lobby_door"  # a cut corner is a second way in
			if name in [&"lobby", &"lobby_door"]:
				room = 0.6
			var open := mass.room and ground and facing == 0 and absf((i + 0.5) * wide - length * 0.5) < _room_half()
			if open:
				name = _open_bay(i, count)
			if ground and name in [&"balcony", &"balcony_shutters", &"loggia"]:
				name = &"window"
			elif name in [&"balcony", &"balcony_shutters"] and not ground and mass.y + y < 6.0 and CityMaterials.NAMED.has(lot.place):
				name = &"window_tall"  # its floor would hide the sign
			elif name == &"balcony" and facing != 0:
				name = &"window_tall"
			var at := wall_xf * Vector3((i + 0.5) * wide - length * 0.5, y, 0)
			var place := Transform3D(scaled, at)
			var shift := Vector2(mass.y + y, 0)
			var bay: Array = kit.bays[name]
			_drawn.append([facing, level if mass.y < 0.1 else level + 1, name, lot.transform * Transform3D(turn * Basis(Vector3.UP, PI), foot + turn * Vector3((i + 0.5) * wide - length * 0.5, y, 0))])
			for slot in 4:
				solid.stamp(bay[slot], place, turned, colours[slot], shift)
			var pane: MeshBatch = bay[FacadeKit.Slot.GLASS]
			if open:
				parts.clear.stamp(pane, place, turned, Color.WHITE, Vector2.ZERO)
				_line_bay(parts.lining, wall_xf, (i + 0.5) * wide - length * 0.5, wide, _hole(mass, name, wide))
			elif not pane.is_empty():
				glass.stamp(pane, place, turned, Color(_random.randf(), _random.randf(), _random.randf(), room), Vector2.ZERO)
		if mass.band > 0.0 and (level > 0 or mass.floors == 1):
			var line := y if level > 0 else mass.rise - mass.band
			solid.box(wall_xf, Vector3(-length * 0.5 - 0.07, line, 0), Vector3(length * 0.5 + 0.07, line + mass.band, 0.09), trim, 63 - 32, mass.y)
	if mass.ground == &"shop" and facing == 0:
		_shopfronts(solid, wall_xf, mass, length, count, wide)


## What the bays of a shed's or a warehouse's ground floor are, counted from the left as one faces it.
static func _roller_bay(i: int) -> StringName:
	return &"roller" if i % 3 != 2 else &"door" if i == 2 else &"clerestory"


## The openings along the front of a shed or a warehouse as they are drawn: [name, transform in the world at the middle of the
## opening's sill with -Z out into the street, its width]. Empty for any other house.
func front_openings() -> Array[Array]:
	var out: Array[Array] = []
	var mass := masses[0]
	if mass.ground != &"roller" or mass.room:
		return out
	var count := maxi(roundi((mass.x1 - mass.x0) / mass.bay), 1)
	var wide := (mass.x1 - mass.x0) / count
	for i in count:
		var name := _roller_bay(i)
		var sill := 1.9 * mass.rise / FacadeKit.H if name == &"clerestory" else 0.0
		out.append([name, lot.transform * Transform3D(Basis.IDENTITY, Vector3(mass.x1 - (i + 0.5) * wide, mass.y + sill, mass.z0)), (1.1 if name == &"door" else 2.7) * wide / 3.0])
	return out


## Half the width of the room behind the front.
func _room_half() -> float:
	return Interiors.spec_of(lot.place).get("wide", lot.width) * 0.5


func _open_bay(i: int, count: int) -> StringName:
	if i == count / 2:
		return &"gate" if Interiors.has_gate(lot.place) else &"entry"
	match Interiors.kind(lot.place):
		&"safehouse", &"flat", &"cottage": return &"window_clear"
		&"garage", &"boatyard", &"fire_house": return &"clerestory" if i % 2 else &"roller"
		&"cab_office": return &"shop_clear" if i % 2 else &"clerestory"
	return &"shop_clear"


## The opening of a bay at its real size, x from the middle of the bay. Empty when the bay is closed.
func _hole(mass: Mass, name: StringName, wide: float) -> Rect2:
	if not kit.holes.has(name):
		return Rect2()
	var hole := kit.holes[name]
	var grow := Vector2(wide / 3.0, mass.rise / FacadeKit.H)
	return Rect2(hole.position * grow, hole.size * grow)


## The inside face of one bay of the front wall.
func _line_bay(solid: MeshBatch, wall_xf: Transform3D, x: float, wide: float, hole: Rect2) -> void:
	var top: float = Interiors.spec_of(lot.place).ceiling
	var z := -Interiors.WALL
	var u := Vector2(5, 1)
	var spec := Interiors.spec_of(lot.place)
	var face := func(x0: float, x1: float, y0: float, y1: float) -> void:
		for band: Array in [[0.0, spec.dado_high, spec.dado], [spec.dado_high, top, spec.wall]]:
			var a := maxf(y0, band[0])
			var b := minf(y1, band[1])
			if x1 - x0 > 0.005 and b - a > 0.005:
				solid.quad(wall_xf * Vector3(x1, a, z), wall_xf * Vector3(x0, a, z), wall_xf * Vector3(x0, b, z), wall_xf * Vector3(x1, b, z),
						MeshBatch.tint(band[2], 11), u, u, u, u)
	var left := x - wide * 0.5
	var right := x + wide * 0.5
	if hole.size.x < 0.01:
		face.call(left, right, 0.0, top)
		return
	var a := x + hole.position.x
	var b := x + hole.end.x
	face.call(left, a, 0.0, top)
	face.call(b, right, 0.0, top)
	face.call(a, b, 0.0, hole.position.y)
	face.call(a, b, minf(hole.end.y, top), top)


## Door leaves folded back, a lamp over the step, and a small ramp wherever the pavement slopes away from the sill.
func _doorway(parts: CityParts, front: Transform3D) -> void:
	var set_back: float = Interiors.spec_of(lot.place).get("set_back", 0.0)
	var xf := front * Transform3D(Basis.IDENTITY, Vector3(0, 0, set_back))
	var mass := masses[0]
	var solid := parts.solid
	var count := maxi(roundi((mass.x1 - mass.x0) / mass.bay), 1)
	var wide := (mass.x1 - mass.x0) / count
	var gate := Interiors.has_gate(lot.place)
	var hole := _hole(mass, &"gate" if gate else &"entry", wide)
	var half := hole.size.x * 0.5
	var u := Vector2(3, 0.95)
	if not gate and not Shopkeepers.HOURS.has(lot.place) and not Interiors.HOMES.has(lot.place) or lot.place == &"bar":  # places that close have doors that move, see Doors
		# Folded right back against the inside of the wall, out of everybody's way.
		var z0 := Interiors.WALL + 0.02
		var high := hole.size.y * 0.83
		solid.box(xf, Vector3(half + 0.02, 0.02, z0), Vector3(half * 2.9, high, z0 + 0.05), accent, 63, 3.0)
		for panel: Array in [[0.12, 0.42], [0.48, 0.94]]:
			solid.box(xf, Vector3(half + 0.14, high * float(panel[0]), z0 + 0.05), Vector3(half * 2.9 - 0.12, high * float(panel[1]), z0 + 0.065), accent, 63 - 32, 3.0, 0.8)
		solid.box(xf, Vector3(half * 2.9 - 0.09, 0.98, z0 + 0.05), Vector3(half * 2.9 - 0.05, 1.2, z0 + 0.1), MeshBatch.tint(Color(0.7, 0.54, 0.26), 11), 63, 3.0)
	# Pavement height across the opening, measured where the ramp starts.
	const RUN := 0.8
	const SMALL := 0.4  # metres between lot and pavement that nobody notices
	var stone := MeshBatch.tint(Color(0.62, 0.62, 0.6) if not gate else Color(0.5, 0.5, 0.5), 11)
	var steps := 8
	var reach := half + (0.35 if gate else 0.12)
	if set_back > 0.0:  # a flat porch, reached by the same ramp from the pavement
		reach = 2.0
		solid.box(front, Vector3(-reach, -1.0, 0.0), Vector3(reach, 0.012, set_back + 0.05), stone, 63 - 8, 3.0)
		parts.boxes.append([front * Transform3D(Basis.IDENTITY, Vector3(0, -0.494, set_back * 0.5)), Vector3(reach * 2.0, 1.012, set_back)])
	var level := func(x: float, z: float) -> float:
		return parts.land.pavement_level(lot.road, lot.transform * Vector3(x, 0, z)) - lot.transform.origin.y
	var kerb := _to_kerb(parts.land)
	var yard := maxf(kerb - parts.land.info[lot.road].pavement, 0.0) if gate else 0.0
	var out := yard + 0.5 if yard >= SMALL else RUN
	if yard > RUN:
		_drive_up(parts, front, reach, yard + 0.15, level, stone)
	for i in steps:
		var x0 := lerpf(-reach, reach, float(i) / steps)
		var x1 := lerpf(-reach, reach, (i + 1.0) / steps)
		var rows: Array[Array] = []
		for x: float in [x0, x1]:
			var y: float = level.call(x, -0.05)
			# Below the sill the ramp lies outside; above it, inside.
			if y <= 0.0:
				rows.append([Vector3(x, float(level.call(x, -out)) + 0.014, -out), Vector3(x, 0.012, 0.0), Vector3(x, 0.012, RUN)])
			else:
				rows.append([Vector3(x, float(level.call(x, -out)) + 0.014, -out), Vector3(x, y + 0.006, 0.0), Vector3(x, 0.012, RUN)])
		for k in range(1 if yard > RUN else 0, 2):
			var a: Vector3 = rows[1][k]
			var b: Vector3 = rows[0][k]
			var c: Vector3 = rows[0][k + 1]
			var d: Vector3 = rows[1][k + 1]
			solid.quad(front * a, front * b, front * c, front * d, stone, u, u, u, u)
			parts.faces.append_array([front * a, front * c, front * b, front * a, front * d, front * c])
	if gate:
		_dropped_kerb(parts, xf, reach + (FLARE if yard > RUN else 0.0), kerb if yard >= SMALL else parts.land.info[lot.road].pavement)
	var lamp := Vector3(half + 0.55, hole.size.y * 0.92, -0.02)
	solid.box(xf, lamp + Vector3(-0.05, -0.05, -0.12), lamp + Vector3(0.05, 0.05, 0.02), metal, 63, 3.0)
	parts.light(xf, lamp + Vector3(-0.08, -0.26, -0.24), lamp + Vector3(0.08, -0.04, -0.08), Color(1.0, 0.78, 0.5), 0.6, 4.0)


const FLARE := 1.6  # metres a drive is wider at the pavement than at the gate, on either side


## Metres from the middle of the front to the edge of the carriageway.
func _to_kerb(land: WorldMap) -> float:
	var at := Vector2(lot.transform.origin.x, lot.transform.origin.z)
	var points := land.graph.roads[lot.road].points
	var best := INF
	for i in range(1, points.size()):
		best = minf(best, Geometry2D.get_closest_point_to_segment(at, Vector2(points[i - 1].x, points[i - 1].z), Vector2(points[i].x, points[i].z)).distance_to(at))
	return best - land.info[lot.road].half_width


## A concrete drive for a gate that stands back from the pavement. The floor inside is level and the street runs downhill, so it
## leans over little by little on its way out, or a long vehicle would hang on two wheels.
func _drive_up(parts: CityParts, front: Transform3D, reach: float, long: float, level: Callable, stone: Color) -> void:
	const ACROSS := 8
	const ALONG := 8
	var u := Vector2(3, 0.95)
	var at := func(i: int, k: int) -> Vector3:
		var t := float(k) / ALONG
		var x := lerpf(-1.0, 1.0, float(i) / ACROSS) * (reach + FLARE * smoothstep(0.35, 1.0, t))
		var street := float(level.call(x, -long * t))
		return Vector3(x, lerpf(maxf(street + 0.006, 0.012), street + 0.014, smoothstep(0.0, 1.0, t)), -long * t)
	for k in ALONG:
		for i in ACROSS:
			var a: Vector3 = front * at.call(i + 1, k + 1)
			var b: Vector3 = front * at.call(i, k + 1)
			var c: Vector3 = front * at.call(i, k)
			var d: Vector3 = front * at.call(i + 1, k)
			parts.solid.quad(a, b, c, d, stone, u, u, u, u)
			parts.faces.append_array([a, c, b, a, d, c])
		for side: Array in [[0, 1], [ACROSS, 0]]:  # its edges, down into the yard
			var a: Vector3 = front * at.call(side[0], k + int(side[1]))
			var b: Vector3 = front * at.call(side[0], k + 1 - int(side[1]))
			var down := Vector3.DOWN * 0.6
			parts.solid.quad(a + down, b + down, b, a, stone, u, u, u, u)
			parts.faces.append_array([a + down, b, b + down, a + down, a, b])


## Steel wedges in the gutter so that cars roll up onto the pavement.
func _dropped_kerb(parts: CityParts, xf: Transform3D, reach: float, away: float) -> void:
	var kerb := -away
	var plate := MeshBatch.tint(Color(0.42, 0.43, 0.44), 11)
	var u := Vector2(3, 1)
	var steps := 6
	for i in steps:
		var p: Array[Vector3] = []
		for t: float in [float(i) / steps, (i + 1.0) / steps]:
			var x := lerpf(-reach - 0.3, reach + 0.3, t)
			var y := parts.land.pavement_level(lot.road, lot.transform * Vector3(x, 0, kerb)) - lot.transform.origin.y
			p.append(Vector3(x, y + 0.008, kerb + 0.12))
			p.append(Vector3(x, y - WorldMap.PAVEMENT_RISE + 0.004, kerb - 0.42))
		parts.solid.quad(xf * p[3], xf * p[1], xf * p[0], xf * p[2], plate, u, u, u, u)
		parts.faces.append_array([xf * p[3], xf * p[0], xf * p[1], xf * p[3], xf * p[2], xf * p[0]])


func _shopfronts(solid: MeshBatch, wall_xf: Transform3D, mass: Mass, length: float, count: int, wide: float) -> void:
	# Split the front into units of two or three bays, each with its own fascia, sign and perhaps an awning.
	var at := 0
	var high := mass.rise * 2.75 / FacadeKit.H + 0.05
	if mass.room:
		solid.box(wall_xf, Vector3(-length * 0.5 + 0.1, high, 0), Vector3(length * 0.5 - 0.1, high + 0.62, 0.26), accent, 63 - 32, mass.y)
		solid.box(wall_xf, Vector3(-length * 0.5 + 0.05, high + 0.62, 0), Vector3(length * 0.5 - 0.05, high + 0.7, 0.36), trim, 63 - 32, mass.y)
		return
	while at < count:
		var span := mini(_random.randi_range(2, 3), count - at)
		if count - at - span == 1:
			span += 1
		var x0 := at * wide - length * 0.5 + 0.1
		var x1 := (at + span) * wide - length * 0.5 - 0.1
		var paint: Color = _pick(DOORS)
		solid.box(wall_xf, Vector3(x0, high, 0), Vector3(x1, high + 0.62, 0.26), MeshBatch.tint(paint, 11), 63 - 32, mass.y)
		solid.box(wall_xf, Vector3(x0 - 0.05, high + 0.62, 0), Vector3(x1 + 0.05, high + 0.7, 0.36), trim, 63 - 32, mass.y)
		if signs.size() < 6:
			var name := free_name((_sign_index() + signs.size() * 23) % CityMaterials.SHOP_NAMES.size()) if lot.place == &"" else _sign_index()
			var width := minf(x1 - x0 - 0.3, 5.6)
			var local := Transform3D(Basis(Vector3.UP, PI), Vector3(-(x0 + x1) * 0.5, high + 0.31, mass.z0 - 0.275))
			local.origin.x += (mass.x0 + mass.x1) * 0.5
			signs.append([local, width, 0.52, name])
		if awnings and _random.randf() < 0.75:
			var cloth := MeshBatch.tint(_pick([Color(0.62, 0.30, 0.22), Color(0.25, 0.45, 0.45), Color(0.78, 0.70, 0.52), Color(0.32, 0.38, 0.30)]), 11)
			var a := Vector3(x0 + 0.05, high - 0.05, 0.2)
			var b := Vector3(x1 - 0.05, high - 0.05, 0.2)
			var out := Vector3(0, -0.62, 1.35)
			var u := Vector2(3, 1)
			solid.quad(wall_xf * (a + out), wall_xf * (b + out), wall_xf * b, wall_xf * a, cloth, u, u, u, u)
			solid.quad(wall_xf * (b + out), wall_xf * (a + out), wall_xf * a, wall_xf * b, cloth, u, u, u, u)
			var drop := out + Vector3(0, -0.24, 0)
			solid.quad(wall_xf * (a + drop), wall_xf * (b + drop), wall_xf * (b + out), wall_xf * (a + out), cloth, u, u, u, u)
			solid.quad(wall_xf * (b + drop), wall_xf * (a + drop), wall_xf * (a + out), wall_xf * (b + out), cloth, u, u, u, u)
		at += span


func _roof(solid: MeshBatch, glass: MeshBatch, xf: Transform3D, mass: Mass, detail: bool) -> void:
	var y := mass.top()
	var out := 0.45 if detail else 0.0
	var x0 := mass.x0 - out * 0.4
	var x1 := mass.x1 + out * 0.4
	var z0 := mass.z0 - out
	var z1 := mass.z1 + out
	var top := Vector2(20, 1)
	var face := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
		solid.quad(xf * a, xf * b, xf * c, xf * d, colour, top, top, top, top)
	match mass.roof:
		&"none":
			return
		&"flat", &"terrace":
			var p := mass.parapet
			var deck := roof if mass.roof == &"flat" else MeshBatch.tint(Color(0.7, 0.68, 0.64), 13)
			var ring := mass.ring
			for i in range(1, ring.size() - 1, 2):
				var spots: Array[Vector3] = []
				for k: int in [0, i, i + 1, mini(i + 2, ring.size() - 1)]:
					spots.append(Vector3(ring[k].x, y + 0.02, ring[k].y))
				face.call(spots[0], spots[1], spots[2], spots[3], deck)
			if ring.is_empty():
				face.call(Vector3(mass.x0, y + 0.02, mass.z1), Vector3(mass.x1, y + 0.02, mass.z1), Vector3(mass.x1, y + 0.02, mass.z0), Vector3(mass.x0, y + 0.02, mass.z0), deck)
			if not detail:
				return
			for side in walls(mass):
				var wall_xf := xf * Transform3D(side[1], side[0] + Vector3.UP * mass.floors * mass.rise)
				var half: float = side[2] * 0.5
				solid.box(wall_xf, Vector3(-half, 0, -0.24), Vector3(half, p, 0.0), wall, 16 + 32, y)
				solid.box(wall_xf, Vector3(-half - 0.06, p, -0.3), Vector3(half + 0.06, p + 0.09, 0.07), trim, 63, y)
				solid.box(wall_xf, Vector3(-half - 0.05, -0.14, 0), Vector3(half + 0.05, 0.1, 0.12), trim, 63 - 32, y)
		&"gable":
			var middle := (mass.z0 + mass.z1) * 0.5
			var ridge := y + (mass.z1 - mass.z0) * 0.5 * mass.pitch
			var drop := out * mass.pitch
			face.call(Vector3(x1, y - drop, z0), Vector3(x0, y - drop, z0), Vector3(x0, ridge, middle), Vector3(x1, ridge, middle), roof)
			face.call(Vector3(x0, y - drop, z1), Vector3(x1, y - drop, z1), Vector3(x1, ridge, middle), Vector3(x0, ridge, middle), roof)
			face.call(Vector3(mass.x1, y, mass.z1), Vector3(mass.x1, y, mass.z0), Vector3(mass.x1, ridge, middle), Vector3(mass.x1, ridge, middle), wall)
			face.call(Vector3(mass.x0, y, mass.z0), Vector3(mass.x0, y, mass.z1), Vector3(mass.x0, ridge, middle), Vector3(mass.x0, ridge, middle), wall)
			if detail:
				_eaves(solid, xf, x0, x1, z0, z1, y - drop, ridge, middle)
		&"front_gable":
			var middle := (mass.x0 + mass.x1) * 0.5
			var pitch := minf(mass.pitch, 7.0 / (mass.x1 - mass.x0))
			var ridge := y + (mass.x1 - mass.x0) * 0.5 * pitch
			var a0 := mass.x0 - out
			var a1 := mass.x1 + out
			var drop := out * pitch
			z0 = mass.z0 - out * 0.5
			z1 = mass.z1 + out * 0.5
			face.call(Vector3(a0, y - drop, z0), Vector3(a0, y - drop, z1), Vector3(middle, ridge, z1), Vector3(middle, ridge, z0), roof)
			face.call(Vector3(a1, y - drop, z1), Vector3(a1, y - drop, z0), Vector3(middle, ridge, z0), Vector3(middle, ridge, z1), roof)
			face.call(Vector3(mass.x1, y, mass.z0), Vector3(mass.x0, y, mass.z0), Vector3(middle, ridge, mass.z0), Vector3(middle, ridge, mass.z0), wall)
			face.call(Vector3(mass.x0, y, mass.z1), Vector3(mass.x1, y, mass.z1), Vector3(middle, ridge, mass.z1), Vector3(middle, ridge, mass.z1), wall)
			if detail:
				for z: float in [z0, z1]:
					solid.rod(xf * Vector3(a0, y - drop, z), xf * Vector3(middle, ridge, z), 0.09, trim, 4)
					solid.rod(xf * Vector3(a1, y - drop, z), xf * Vector3(middle, ridge, z), 0.09, trim, 4)
				face.call(Vector3(a0, y - drop - 0.02, z1), Vector3(a0, y - drop - 0.02, z0), Vector3(mass.x0, y - 0.02, z0), Vector3(mass.x0, y - 0.02, z1), trim)
				face.call(Vector3(a1, y - drop - 0.02, z0), Vector3(a1, y - drop - 0.02, z1), Vector3(mass.x1, y - 0.02, z1), Vector3(mass.x1, y - 0.02, z0), trim)
		&"hip":
			var wide := mass.x1 - mass.x0
			var deep := mass.z1 - mass.z0
			var run := minf(wide, deep) * 0.5
			var ridge := y + run * mass.pitch
			var drop := out * mass.pitch
			x0 = mass.x0 - out
			x1 = mass.x1 + out
			var ra := Vector3(mass.x0 + run, ridge, mass.z0 + run)
			var rb := Vector3(mass.x1 - run, ridge, mass.z1 - run)
			var a := Vector3(x0, y - drop, z0)
			var b := Vector3(x1, y - drop, z0)
			var c := Vector3(x1, y - drop, z1)
			var d := Vector3(x0, y - drop, z1)
			if wide >= deep:
				face.call(b, a, ra, rb, roof)
				face.call(d, c, rb, ra, roof)
				face.call(c, b, rb, rb, roof)
				face.call(a, d, ra, ra, roof)
			else:
				face.call(b, a, ra, ra, roof)
				face.call(d, c, rb, rb, roof)
				face.call(c, b, ra, rb, roof)
				face.call(a, d, rb, ra, roof)
			if detail:
				# Soffit and fascia.
				face.call(a - Vector3.UP * 0.02, b - Vector3.UP * 0.02, c - Vector3.UP * 0.02, d - Vector3.UP * 0.02, trim)
				for edge: Array in [[a, b], [b, c], [c, d], [d, a]]:
					solid.rod(xf * edge[0], xf * edge[1], 0.08, metal, 4)
		&"sawtooth":
			var teeth := maxi(roundi((mass.z1 - mass.z0) / 6.5), 2)
			var deep := (mass.z1 - mass.z0) / teeth
			for i in teeth:
				var za := mass.z0 + i * deep
				var zb := za + deep
				var high := y + 2.3
				face.call(Vector3(mass.x0, y, zb), Vector3(mass.x1, y, zb), Vector3(mass.x1, high, za), Vector3(mass.x0, high, za), roof)
				face.call(Vector3(mass.x1, y, za), Vector3(mass.x0, y, za), Vector3(mass.x0, y + 0.5, za), Vector3(mass.x1, y + 0.5, za), wall)
				face.call(Vector3(mass.x1, y, zb), Vector3(mass.x1, y, za), Vector3(mass.x1, high, za), Vector3(mass.x1, high, za), wall)
				face.call(Vector3(mass.x0, y, za), Vector3(mass.x0, y, zb), Vector3(mass.x0, high, za), Vector3(mass.x0, high, za), wall)
				if glass:
					glass.quad(xf * Vector3(mass.x1, y + 0.5, za), xf * Vector3(mass.x0, y + 0.5, za), xf * Vector3(mass.x0, high, za), xf * Vector3(mass.x1, high, za),
							Color(_random.randf(), _random.randf(), 0.5, 1.0), Vector2(0, 0), Vector2(mass.x1 - mass.x0, 0), Vector2(mass.x1 - mass.x0, 1.8), Vector2(0, 1.8))
					var bars := roundi((mass.x1 - mass.x0) / 1.5)
					for bar in bars + 1:
						var x := lerpf(mass.x0, mass.x1, float(bar) / bars)
						solid.box(xf, Vector3(x - 0.04, y + 0.5, za - 0.05), Vector3(x + 0.04, high, za), metal, 1 + 2 + 32, 5.0)


func _eaves(solid: MeshBatch, xf: Transform3D, x0: float, x1: float, z0: float, z1: float, low: float, ridge: float, middle: float) -> void:
	for z: float in [z0, z1]:
		solid.rod(xf * Vector3(x0, low, z), xf * Vector3(x1, low, z), 0.085, metal, 5)  # gutter
		for x: float in [x0, x1]:
			solid.rod(xf * Vector3(x, low, z), xf * Vector3(x, ridge, middle), 0.075, trim, 4)
	var u := Vector2(20, 0.6)
	for pair: Array in [[z0, z0 + 0.45, 1.0], [z1, z1 - 0.45, -1.0]]:
		var a := Vector3(x0, low - 0.02, pair[0])
		var b := Vector3(x1, low - 0.02, pair[0])
		var c := Vector3(x1, low + 0.16, pair[1])
		var d := Vector3(x0, low + 0.16, pair[1])
		if pair[2] > 0.0:
			solid.quad(xf * a, xf * b, xf * c, xf * d, trim, u, u, u, u)
		else:
			solid.quad(xf * b, xf * a, xf * d, xf * c, trim, u, u, u, u)
	solid.rod(xf * Vector3(x0, ridge, middle), xf * Vector3(x1, ridge, middle), 0.13, roof, 6)


## Where the ground falls away, the house keeps going down to meet it: painted wall with cellar windows and doors, on a
## stone plinth that steps with the slope.
func _ground_works(solid: MeshBatch, glass: MeshBatch, xf: Transform3D, land: WorldMap) -> void:
	var one := lot.transform
	for mass in masses:
		if mass.y > 0.1 or mass.far_only:
			continue
		for side in walls(mass):
			var wall_xf := xf * Transform3D(side[1], side[0])
			var world := one * Transform3D(side[1], side[0])
			var length: float = side[2]
			var half := length * 0.5
			var front: bool = side[3] == 0
			var count := maxi(roundi(length / mass.bay), 1)
			var wide := length / count
			var industrial := lot.style in [&"warehouse", &"shed"]
			for i in count:
				var x0 := i * wide - half
				var x1 := x0 + wide
				var ground := 0.0
				for t: float in [0.0, 0.5, 1.0]:
					var p := world * Vector3(lerpf(x0, x1, t), 0, 0.25)
					ground = minf(ground, land.height(p.x, p.z) - world.origin.y)
				var top := 0.02 if front else plinth_height
				var out := 0.05
				if ground + 0.7 < top:
					top = ground + (1.1 if industrial else 0.7)
				if top < 0.0:
					# Exposed: wall above, stone below, a moulding where the ground floor starts.
					solid.quad(wall_xf * Vector3(x0, top, 0), wall_xf * Vector3(x1, top, 0), wall_xf * Vector3(x1, 0, 0), wall_xf * Vector3(x0, 0, 0), wall,
							Vector2(top - ground, 1), Vector2(top - ground, 1), Vector2(-ground, 1), Vector2(-ground, 1))
					if top < -0.3:
						solid.box(wall_xf, Vector3(x0 - 0.04, -0.12, 0), Vector3(x1 + 0.04, 0.05, 0.1), trim, 63 - 32, 3.0)
					out = 0.09
					var middle := (x0 + x1) * 0.5
					if ground < -2.75 and (i + lot.id) % 3 == 0:
						_cellar_door(solid, wall_xf, middle, ground + 0.05, minf(wide * 0.36, 0.95 if not industrial else 1.7), -ground - 0.55)
						if front or not industrial:
							out = 0.0
					elif top < -1.05:
						_cellar_window(solid, glass, wall_xf, middle, clampf(top + 0.45, top + 0.2, -0.95), minf(wide * 0.3, 0.62))
				if out > 0.0:
					solid.box(wall_xf, Vector3(x0 - 0.03, ground - 0.9, 0), Vector3(x1 + 0.03, top, out), plinth, 1 + 2 + 4 + 16, -ground)
					if out > 0.08:
						solid.box(wall_xf, Vector3(x0 - 0.05, top, 0), Vector3(x1 + 0.05, top + 0.08, out + 0.04), trim, 63 - 32, 3.0)
				else:
					solid.box(wall_xf, Vector3(x0 - 0.03, ground - 0.9, 0), Vector3(x1 + 0.03, ground + 0.04, 0.14), plinth, 1 + 2 + 4 + 16, -ground)


func _cellar_window(solid: MeshBatch, glass: MeshBatch, wall_xf: Transform3D, x: float, y: float, half: float) -> void:
	var high := y + 0.62
	glass.quad(wall_xf * Vector3(x - half, y, 0.015), wall_xf * Vector3(x + half, y, 0.015), wall_xf * Vector3(x + half, high, 0.015), wall_xf * Vector3(x - half, high, 0.015),
			Color(_random.randf(), _random.randf(), _random.randf(), 1.0), Vector2(1.5 - half, 1.4), Vector2(1.5 + half, 1.4), Vector2(1.5 + half, 2.0), Vector2(1.5 - half, 2.0))
	solid.box(wall_xf, Vector3(x - half - 0.12, y - 0.1, 0), Vector3(x + half + 0.12, y, 0.1), trim, 63 - 32, 3.0)
	solid.box(wall_xf, Vector3(x - half - 0.12, high, 0), Vector3(x + half + 0.12, high + 0.12, 0.07), trim, 63 - 32, 3.0)
	for side: float in [-1.0, 1.0]:
		solid.box(wall_xf, Vector3(x + side * (half + 0.05) - 0.05, y, 0), Vector3(x + side * (half + 0.05) + 0.05, high, 0.06), trim, 1 + 2 + 16, 3.0)
	for i in 4:
		var bar := lerpf(x - half, x + half, (i + 0.5) / 4.0)
		solid.box(wall_xf, Vector3(bar - 0.012, y, 0.03), Vector3(bar + 0.012, high, 0.055), metal, 1 + 2 + 16, 3.0)


func _cellar_door(solid: MeshBatch, wall_xf: Transform3D, x: float, y: float, half: float, tall: float) -> void:
	var high := y + minf(tall, 2.25)
	solid.box(wall_xf, Vector3(x - half, y, 0), Vector3(x + half, high, 0.05), accent, 63 - 32, 3.0, 0.8)
	for i in 5:
		var at := lerpf(x - half, x + half, i / 5.0)
		solid.box(wall_xf, Vector3(at + 0.02, y + 0.06, 0.05), Vector3(at + half * 0.4 - 0.02, high - 0.06, 0.075), accent, 63 - 32, 3.0)
	for side: float in [-1.0, 1.0]:
		solid.box(wall_xf, Vector3(x + side * (half + 0.08) - 0.08, y, 0), Vector3(x + side * (half + 0.08) + 0.08, high, 0.13), trim, 1 + 2 + 16, 3.0)
	solid.box(wall_xf, Vector3(x - half - 0.22, high, 0), Vector3(x + half + 0.22, high + 0.2, 0.2), trim, 63 - 32, 3.0)


func _extras(parts: CityParts, xf: Transform3D) -> void:
	var solid := parts.solid
	var top := masses[masses.size() - 1]
	var body := masses[1] if lot.style == &"arcade" else masses[0]
	var stone := MeshBatch.tint(Color(0.55, 0.55, 0.55), 11)
	for extra in extras:
		match extra:
			"chimney":
				for i in _random.randi_range(1, 2):
					var x := lerpf(body.x0 + 0.8, body.x1 - 0.8, _random.randf())
					var z := lerpf(body.z0 + 2.0, body.z1 - 2.0, _random.randf())
					var y := body.top() - 0.3
					var high := y + 1.2 + (body.z1 - body.z0) * 0.5 * body.pitch
					solid.box(xf, Vector3(x - 0.35, y, z - 0.28), Vector3(x + 0.35, high, z + 0.28), wall, 63 - 8, 3.0)
					solid.box(xf, Vector3(x - 0.42, high, z - 0.35), Vector3(x + 0.42, high + 0.12, z + 0.35), trim, 63, 3.0)
					for pot: float in [-0.17, 0.17]:
						solid.column(Transform3D(xf.basis, xf * Vector3(x + pot, high + 0.12, z)), 0.1, 0.08, 0.0, 0.38, 6, MeshBatch.tint(Color(0.8, 0.5, 0.4), 11), true, 5.0)
			"tank":
				if top.roof == &"flat":
					solid.column(Transform3D(xf.basis, xf * Vector3(top.x0 + 1.6, top.top(), top.z1 - 1.8)), 0.75, 0.75, 0.3, 1.7, 10, MeshBatch.tint(Color(0.2, 0.22, 0.24), 11), true, 5.0)
			"plant":
				_plant(solid, xf, top, stone)
			"mast":
				var at := Vector3((top.x0 + top.x1) * 0.5, top.top(), (top.z0 + top.z1) * 0.5)
				solid.rod(xf * at, xf * (at + Vector3.UP * 9.0), 0.16, metal, 6)
				solid.rod(xf * (at + Vector3.UP * 9.0), xf * (at + Vector3.UP * 15.0), 0.07, metal, 5)
			"vents":
				if body.roof == &"gable":
					var ridge := body.top() + (body.z1 - body.z0) * 0.5 * body.pitch
					for i in maxi(int((body.x1 - body.x0) / 6.0), 1):
						var x := body.x0 + 3.0 + i * 6.0
						var hub := Transform3D(xf.basis, xf * Vector3(x, ridge - 0.1, (body.z0 + body.z1) * 0.5))
						solid.column(hub, 0.3, 0.3, 0.0, 0.7, 8, metal, false, 5.0)
						solid.column(hub, 0.55, 0.12, 0.7, 1.05, 8, metal, true, 5.0)
			"tanks":
				for i in 2:
					var hub := Transform3D(xf.basis, xf * Vector3(body.x1 - 2.4 - i * 4.4, 0, body.z1 + 2.6))
					solid.column(hub, 2.0, 2.0, -2.0, 5.2, 14, MeshBatch.tint(Color(0.66, 0.67, 0.65), 11), false)
					solid.column(hub, 2.0, 0.3, 5.2, 5.9, 14, MeshBatch.tint(Color(0.6, 0.61, 0.6), 11), true)
			"stack":
				var hub := Transform3D(xf.basis, xf * Vector3(body.x0 + 2.0, 0, body.z1 - 2.0))
				solid.column(hub, 0.75, 0.6, body.top() - 1.0, body.top() + 9.0, 12, MeshBatch.tint(Color(0.9, 0.9, 0.9), 9), true)
				for y: float in [3.0, 6.0]:
					solid.column(hub, 0.82, 0.82, body.top() + y, body.top() + y + 0.2, 12, metal, true)
			"portico":
				_portico(solid, xf, body)
			"garden":
				_garden(parts, xf)


func _plant(solid: MeshBatch, xf: Transform3D, top: Mass, stone: Color) -> void:
	var y := top.top()
	var wide := top.x1 - top.x0
	var deep := top.z1 - top.z0
	var cx := (top.x0 + top.x1) * 0.5
	var cz := (top.z0 + top.z1) * 0.5
	solid.box(xf, Vector3(cx - wide * 0.18, y, cz - deep * 0.05), Vector3(cx + wide * 0.18, y + 2.7, cz + deep * 0.3), wall, 63 - 8, y)
	solid.box(xf, Vector3(cx - wide * 0.18 - 0.15, y + 2.7, cz - deep * 0.05 - 0.15), Vector3(cx + wide * 0.18 + 0.15, y + 2.85, cz + deep * 0.3 + 0.15), trim, 63, y)
	for i in _random.randi_range(2, 5):
		var x := lerpf(top.x0 + 1.4, top.x1 - 2.4, _random.randf())
		var z := lerpf(top.z0 + 1.0, cz - deep * 0.1 - 1.4, _random.randf())
		solid.box(xf, Vector3(x, y + 0.15, z), Vector3(x + 1.3, y + 1.25, z + 0.9), stone, 63, y)
		solid.column(Transform3D(xf.basis, xf * Vector3(x + 0.65, y + 1.25, z + 0.45)), 0.36, 0.36, 0.0, 0.08, 10, metal, true, y)
	for i in 2:
		var z := cz + deep * 0.36 + i * 0.5
		solid.rod(xf * Vector3(top.x0 + 1.0, y + 0.35, z), xf * Vector3(top.x1 - 1.0, y + 0.35, z), 0.09, stone, 6)


## Piers of the portico: an even number leaves the middle free where people walk in.
func _piers() -> int:
	return 6 if masses[0].room else 7


func _portico(solid: MeshBatch, xf: Transform3D, body: Mass) -> void:
	# Tapered basalt piers under a deep slab, with broad steps the full width of the entrance.
	var half := minf((body.x1 - body.x0) * 0.36, 12.0)
	var dark := MeshBatch.tint(Color(0.8, 0.92, 1.15) * 1.9, 16)
	var count := _piers()
	for i in count:
		var x := lerpf(-half, half, float(i) / (count - 1))
		solid.box(xf, Vector3(x - 0.42, 0.0, 0.5), Vector3(x + 0.42, 7.2, 1.1), dark, 63 - 12)
	solid.box(xf, Vector3(-half - 0.9, 7.2, 0.0), Vector3(half + 0.9, 8.3, body.z0), trim, 63 - 16)
	solid.box(xf, Vector3(-half - 1.1, 8.3, -0.15), Vector3(half + 1.1, 8.5, body.z0), trim, 63 - 16)


func _garden(parts: CityParts, xf: Transform3D) -> void:
	# Low basalt wall between the garden and the pavement, open in front of the door and the garage.
	var stone := MeshBatch.tint(Color(0.8, 0.92, 1.15) * 1.7, 16)
	var edge := -5.2
	var w := lot.width * 0.5 + 2.4
	var mirrored := false
	var spans := [Vector2(-w, -1.0), Vector2(1.0, w)]  # the cottage: one body, the gate before its door
	if masses.size() > 1:
		mirrored = masses[1].x1 <= masses[0].x0
		var gate := (-masses[0].x1 if mirrored else masses[0].x0) * 0.35
		var garage := -masses[1].x1 if mirrored else masses[1].x0
		spans = [Vector2(-w, gate - 0.9), Vector2(gate + 0.9, garage - 0.2)]
	for span: Vector2 in spans:
		if span.y - span.x <= 0.8:
			continue
		if mirrored:
			span = Vector2(-span.y, -span.x)
		_garden_block(parts, xf, Vector3(span.x, -1.5, edge), Vector3(span.y, 0.75, edge + 0.35), stone, 63 - 8)
		_garden_block(parts, xf, Vector3(span.x - 0.05, 0.75, edge - 0.05), Vector3(span.y + 0.05, 0.83, edge + 0.4), trim, 63)


func _garden_block(parts: CityParts, xf: Transform3D, low: Vector3, high: Vector3, colour: Color, faces: int) -> void:
	parts.solid.box(xf, low, high, colour, faces, 1.0)
	parts.boxes.append([xf.translated_local((low + high) * 0.5), high - low, &"stone"])


func _sign(batch: MeshBatch, xf: Transform3D, width: float, height: float, index: int) -> void:
	var cell := CityMaterials.sign_cell(index)
	var h := height * 0.5
	var w := width * 0.5
	batch.quad(xf * Vector3(-w, -h, 0), xf * Vector3(w, -h, 0), xf * Vector3(w, h, 0), xf * Vector3(-w, h, 0), Color.WHITE,
			Vector2(cell.position.x, cell.end.y), cell.end, Vector2(cell.end.x, cell.position.y), cell.position)
	for i in 4:
		batch.uv2s.append(Vector2(width, height))


## Plain walls with painted-on windows, for distances where depth cannot be seen.
func draw_far(batch: MeshBatch, origin: Vector3) -> void:
	var xf := Transform3D(lot.transform.basis, lot.transform.origin - origin)
	var own_wall := wall
	var own_roof := roof
	var own_trim := trim
	var own_metal := metal
	wall = _wall_raw.srgb_to_linear()
	roof = _roof_raw.srgb_to_linear()
	trim = _trim_raw.srgb_to_linear()
	metal = Color(0.02, 0.02, 0.02)
	wall.a = float(lot.id % 200) / 255.0
	roof.a = wall.a
	var plain := Vector2(-1, 0)
	for mass in masses:
		for side in walls(mass):
			var wall_xf := xf * Transform3D(side[1], side[0])
			var length: float = side[2]
			var half := length * 0.5
			var facing: int = side[3]
			var choices: Array = mass.front if facing == 0 else (mass.back if facing == 1 else mass.sides)
			var count := maxi(roundi(length / mass.bay), 1)
			var high := mass.floors * mass.rise + (mass.parapet if mass.roof in [&"flat", &"terrace"] else 0.0)
			var low := minf(lot.footing - lot.transform.origin.y - 1.0, 0.0) if mass.y < 0.1 else 0.0
			var share := _far_window(choices)
			batch.quad(wall_xf * Vector3(-half, low, 0), wall_xf * Vector3(half, low, 0), wall_xf * Vector3(half, high, 0), wall_xf * Vector3(-half, high, 0), wall,
					Vector2(0, low / mass.rise), Vector2(count, low / mass.rise), Vector2(count, high / mass.rise), Vector2(0, high / mass.rise))
			var kind := Vector2(share, use + (2.0 if mass.y < 0.1 and (mass.ground == &"shop" and facing == 0 or mass.ground == &"lobby") else 0.0))
			batch.uv2s.append_array([kind, kind, kind, kind])
		_roof(batch, null, xf, mass, false)
		while batch.uv2s.size() < batch.points.size():
			batch.uv2s.append(plain)
	Tower.new(self).draw_far(batch, xf, wall.a)
	wall = own_wall
	roof = own_roof
	trim = own_trim
	metal = own_metal


func _far_window(choices: Array) -> float:
	if choices.is_empty():
		return -1.0
	match choices[0]:
		&"window_wide", &"loggia", &"shop", &"lobby", &"grid": return 0.82
		&"ribbon": return 0.8
		&"curtain", &"glazed": return 0.97
		&"fins": return 0.84
		&"clerestory", &"roller": return 0.3
		&"blank": return 0.12
	return 0.42


## Collision: boxes as [transform, size], plus roof hulls as point lists.
func _solids(parts: CityParts) -> void:
	var xf := Transform3D(lot.transform.basis, lot.transform.origin - parts.origin)
	for mass in masses:
		if mass.far_only:
			continue
		var low := lot.footing - lot.transform.origin.y - 1.0 if mass.y < 0.1 else mass.y
		var size := Vector3(mass.x1 - mass.x0, mass.top() - low, mass.z1 - mass.z0)
		if mass.room:
			_room_solids(parts, xf, mass, low)
		elif not mass.ring.is_empty():
			var hull := PackedVector3Array()
			for corner in mass.ring:
				hull.append_array([xf * Vector3(corner.x, low, corner.y), xf * Vector3(corner.x, mass.top(), corner.y)])
			parts.hulls.append(hull)
		else:
			parts.boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3((mass.x0 + mass.x1) * 0.5, low + size.y * 0.5, (mass.z0 + mass.z1) * 0.5)), size])
		var y := mass.top()
		if mass.roof in [&"flat", &"terrace"]:
			for side in walls(mass):
				var wall_xf := xf * Transform3D(side[1], (side[0] as Vector3) + Vector3.UP * (y - mass.y + mass.parapet * 0.5) - (side[1] as Basis).z * 0.12)
				parts.boxes.append([wall_xf, Vector3(side[2], mass.parapet, 0.26)])
		elif mass.roof in [&"gable", &"hip", &"front_gable"]:
			var run := minf(mass.x1 - mass.x0, mass.z1 - mass.z0) * 0.5 if mass.roof == &"hip" else 0.0
			var ridge := y + (run if run > 0.0 else (mass.z1 - mass.z0) * 0.5) * mass.pitch
			var a := Vector3(mass.x0 + run, ridge, (mass.z0 + mass.z1) * 0.5)
			var b := Vector3(mass.x1 - run, ridge, a.z)
			if mass.roof == &"front_gable":
				a = Vector3((mass.x0 + mass.x1) * 0.5, y + minf((mass.x1 - mass.x0) * 0.5 * mass.pitch, 3.5), mass.z0)
				b = Vector3(a.x, a.y, mass.z1)
			parts.hulls.append(PackedVector3Array([xf * Vector3(mass.x0, y, mass.z0), xf * Vector3(mass.x1, y, mass.z0), xf * Vector3(mass.x1, y, mass.z1),
					xf * Vector3(mass.x0, y, mass.z1), xf * a, xf * b]))
		elif mass.roof == &"sawtooth":
			parts.boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3((mass.x0 + mass.x1) * 0.5, y + 0.6, (mass.z0 + mass.z1) * 0.5)), Vector3(size.x, 1.2, size.z)])
	if "portico" in extras:
		var half := minf(lot.width * 0.36, 12.0)
		for i in _piers():
			parts.boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3(lerpf(-half, half, i / (_piers() - 1.0)), 3.6, 0.8)), Vector3(0.84, 7.2, 0.6)])


## Walls, floor and ceiling round the room, with the doorway left open.
func _room_solids(parts: CityParts, front: Transform3D, mass: Mass, low: float) -> void:
	var spec := Interiors.spec_of(lot.place)
	var deep: float = spec.depth
	var ceiling: float = spec.ceiling
	var t := Interiors.WALL
	var xf := front * Transform3D(Basis.IDENTITY, Vector3(0, 0, spec.get("set_back", 0.0)))
	var end: float = mass.z1 - spec.get("set_back", 0.0)
	var side := _room_half() - t  # the lot may be broader than the room
	var add := func(a: Vector3, b: Vector3) -> void:
		if b.x - a.x > 0.01 and b.y - a.y > 0.01 and b.z - a.z > 0.01:
			parts.boxes.append([xf * Transform3D(Basis.IDENTITY, (a + b) * 0.5), b - a])
	add.call(Vector3(mass.x0, low, 0.0), Vector3(mass.x1, 0.0, end))
	add.call(Vector3(mass.x0, ceiling, 0.0), Vector3(mass.x1, mass.top(), end))
	add.call(Vector3(mass.x0, 0.0, deep), Vector3(mass.x1, ceiling, end))
	add.call(Vector3(mass.x0, 0.0, 0.0), Vector3(-side, ceiling, deep))
	add.call(Vector3(side, 0.0, 0.0), Vector3(mass.x1, ceiling, deep))
	var count := maxi(roundi((mass.x1 - mass.x0) / mass.bay), 1)
	var hole := _hole(mass, &"gate" if Interiors.has_gate(lot.place) else &"entry", (mass.x1 - mass.x0) / count)
	add.call(Vector3(mass.x0, 0.0, 0.0), Vector3(hole.position.x, ceiling, t))
	add.call(Vector3(hole.end.x, 0.0, 0.0), Vector3(mass.x1, ceiling, t))
	add.call(Vector3(hole.position.x, hole.end.y if Interiors.has_gate(lot.place) else hole.end.y * 2.2 / 2.75, 0.0), Vector3(hole.end.x, ceiling, t))
