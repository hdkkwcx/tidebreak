class_name MastBuilder
extends RefCounted
## Draws one mast: near with all its bolts and railings, or without a kit only the bars one sees from afar.

const TOE := 0.12

var kit: SiteKit  # null for the outline
var map: SkelmarMap
var site: WorldMap.Site
var row: Dictionary
var index: int
var foot: Vector3  # of the mast, in the plot
var s: float  # half its spine
var top: float  # of the last deck, over the foot


func _init(into: SiteKit, on: SkelmarMap, of: WorldMap.Site) -> void:
	kit = into
	map = on
	site = of
	index = MastSites.index_of(of)
	row = MastSites.TABLE[index]
	foot = MastSites.base(row)
	s = MastSites.spine(row)
	top = row.decks[-1]


func draw() -> void:
	match row.design:
		MastSites.GUYED: _guyed()
		MastSites.LATTICE, MastSites.STILTS: _lattice()
		MastSites.IRON: _iron()
		MastSites.TIMBER: _timber()
		MastSites.POLE: _pole()
		MastSites.SIGNAL: _signal()
		MastSites.ROOF: _on_roof()
		MastSites.MERIDIAN: _on_meridian()
	for i in row.decks.size():
		_deck(row.decks[i], _half(row.decks[i]), MastSites.side_of(i), i == row.decks.size() - 1)
	if kit == null:
		return
	var from := 0
	for ladder in MastSites.ladders(site):
		ladder.draw(kit.parts.solid, SiteKit.paint(_ladder_colour()), kit.parts.origin, ladder.high > 5.0)
		if from > 0 or row.design != MastSites.MERIDIAN:
			_tie(ladder)
		from += 1
	match row.design:
		MastSites.MERIDIAN, MastSites.ROOF: pass
		MastSites.STILTS:
			_boardwalk()
		_:
			_plot()
			_way()


# --- Bars --------------------------------------------------------------------------------------------------------

func _rod(a: Vector3, b: Vector3, radius: float, colour: Color, sides := 4) -> void:
	if kit:
		kit.rod(a, b, radius, colour, sides)
	elif radius >= 0.035:
		site.far.rod(a, b, radius * 1.7, colour.srgb_to_linear(), 3)  # thicker, or it would flicker at that distance
		_fill()


func _box(low: Vector3, high: Vector3, colour: Color, layer := 11, far := false) -> void:
	if kit:
		kit.box(low, high, colour, layer)
	elif far:
		site.far.box(Transform3D.IDENTITY, low, high, colour.srgb_to_linear())
		_fill()


func _fill() -> void:
	while site.far.uv2s.size() < site.far.points.size():
		site.far.uv2s.append(Vector2(-1, 0))


func _tube(at: Vector3, low: float, high: float, tall: float, colour: Color, sides := 12, layer := 11) -> void:
	if kit:
		kit.column(at, low, high, tall, colour, sides, layer, false)
	else:
		CivicKit.far_round(site, at, low, high, tall, 6, colour)


## A square frame that tapers: four legs, crossed bars and a ring at every joint. `wide` gives half its width at a height,
## `tone` the colour there. The lowest panel stays open in front when `door` is set.
func _frame(joints: Array[float], wide: Callable, tone: Callable, leg: float, bar: float, door := false, crossed := true) -> void:
	for i in range(1, joints.size()):
		var y0 := joints[i - 1]
		var y1 := joints[i]
		var a: float = wide.call(y0)
		var b: float = wide.call(y1)
		var colour: Color = tone.call((y0 + y1) * 0.5)
		for turn in 4:
			var spin := Transform3D(Basis(Vector3.UP, turn * PI * 0.5), foot)
			_rod(spin * Vector3(a, y0, a), spin * Vector3(b, y1, b), leg, colour, 5)
			_rod(spin * Vector3(-b, y1, b), spin * Vector3(b, y1, b), bar, colour, 4)
			if door and i == 1 and turn == 2:  # knees only, so that one walks in upright
				for side: float in [-1.0, 1.0]:
					_rod(spin * Vector3(side * lerpf(a, b, 0.6), lerpf(y0, y1, 0.6), lerpf(a, b, 0.6)), spin * Vector3(side * b * 0.35, y1, b), bar, colour, 4)
				continue
			_rod(spin * Vector3(-a, y0, a), spin * Vector3(b, y1, b), bar, colour, 4)
			if crossed:
				_rod(spin * Vector3(a, y0, a), spin * Vector3(-b, y1, b), bar, colour, 4)
			if kit and leg > 0.06:  # plates where the bars meet
				kit.box(spin * Vector3(0, (y0 + y1) * 0.5, lerpf(a, b, 0.5)) - Vector3.ONE * 0.05, spin * Vector3(0, (y0 + y1) * 0.5, lerpf(a, b, 0.5)) + Vector3.ONE * 0.05, colour)


## Joints between the decks, with panels about `tall` high.
func _joints(tall: float, first := 3.0, until := 0.0) -> Array[float]:
	var out: Array[float] = [0.0]
	if first > 0.0:
		out.append(first)
	var stops: Array = row.decks.duplicate()
	if until > 0.0:
		stops.append(until)
	for deck: float in stops:
		var from := out[-1]
		var count := maxi(roundi((deck - from) / tall), 1)
		for i in count:
			out.append(lerpf(from, deck, (i + 1.0) / count))
	return out


func _bands(y: float) -> Color:
	var step := float(row.tip) / 9.0
	var colour := MastSites.RED if int(y / step) % 2 == 0 else MastSites.WHITE
	return colour.lerp(MastSites.RUST, 0.10 + 0.22 * absf(sin(y * 2.7)))


func _steel(y: float) -> Color:
	return MastSites.GALVANISED.lerp(MastSites.RUST, 0.08 + 0.25 * absf(sin(y * 1.9 + index)))


## Half the width of a deck.
func _half(y: float) -> float:
	match row.design:
		MastSites.LATTICE, MastSites.STILTS, MastSites.IRON, MastSites.TIMBER: return _wide(y) + 0.12
	return 1.75


func _wide(y: float) -> float:
	var t := clampf(y / top, 0.0, 1.0)
	match row.design:
		MastSites.GUYED: return s if y < row.tip - 1.5 else lerpf(s, 0.12, (y - row.tip + 1.5) / 1.5)
		MastSites.IRON: return 1.7 + 2.3 * exp(-y / 4.6)
		MastSites.TIMBER: return lerpf(2.7, 1.8, t)
		MastSites.STILTS: return lerpf(2.4, 1.75, t)
	return lerpf([2.4, 3.1, 2.7][[8, 10, 11].find(index)] if index in [8, 10, 11] else 2.4, 1.8, t)


func _ladder_colour() -> Color:
	return {MastSites.GUYED: Color(0.46, 0.44, 0.41), MastSites.IRON: Color(0.42, 0.42, 0.38), MastSites.TIMBER: Color(0.40, 0.39, 0.37)}.get(row.design, Color(0.55, 0.56, 0.55))


## Short bars that hold a ladder to what it runs along.
func _tie(ladder: Ladder) -> void:
	var into := site.front.affine_inverse() * ladder.foot
	var gap := 0.12 if row.design != MastSites.MERIDIAN or into.origin.x < -1.0 else 0.3
	for i in int(ladder.high / 1.8) + 1:
		for x: float in [-0.24, 0.24]:
			_rod(into * Vector3(x, 0.3 + i * 1.8, -MastSites.REACH), into * Vector3(x * 0.8, 0.3 + i * 1.8, -MastSites.REACH - gap - 0.03), 0.02, _ladder_colour(), 3)


# --- Decks -------------------------------------------------------------------------------------------------------

## A floor of grating (planks on timber) round the spine, with rails outside and round the hole the ladder comes up through.
func _deck(y: float, half: float, side: float, last: bool) -> void:
	var low := foot + Vector3(0, y - 0.06, 0)
	var wood: bool = row.design in [MastSites.TIMBER, MastSites.STILTS]
	var colour := Color(0.42, 0.34, 0.25) if wood else Color(0.30, 0.31, 0.31)
	var near := side * s
	var far := side * (s + 1.0)
	var pieces: Array[Rect2] = [Rect2(-half, -half, half - MastSites.HATCH, half * 2.0), Rect2(MastSites.HATCH, -half, half - MastSites.HATCH, half * 2.0)]
	var from := -half if side > 0.0 else near
	var to := near if side > 0.0 else half
	pieces.append(Rect2(-MastSites.HATCH, from, MastSites.HATCH * 2.0, to - from))
	var rest := half - s - 1.0
	pieces.append(Rect2(-MastSites.HATCH, far if side > 0.0 else -half, MastSites.HATCH * 2.0, rest))
	if kit == null:
		_box(low + Vector3(-half, -0.1, -half), low + Vector3(half, 0.06, half), colour, 11, true)
	else:
		for piece in pieces:
			var a := low + Vector3(piece.position.x, 0, piece.position.y)
			var b := low + Vector3(piece.end.x, 0.06, piece.end.y)
			if wood:
				var x := a.x
				while x < b.x - 0.02:
					var wide := minf(0.2, b.x - x)
					_box(Vector3(x, a.y, a.z), Vector3(x + wide - 0.015, b.y, b.z), colour * (0.85 + 0.25 * absf(sin(x * 7.3 + a.z))))
					x += 0.2
			else:
				_box(a + Vector3(0, 0.025, 0), b, colour, 8)
				var z := a.z + 0.1
				while z < b.z:  # the bearing bars under the grating
					_box(Vector3(a.x, a.y - 0.02, z), Vector3(b.x, a.y + 0.025, z + 0.03), colour * 0.7)
					z += 0.45
			kit.wall(a - Vector3(0, 0.1, 0), b, &"wood" if wood else &"metal")
	var frame := _tone(y)
	for turn in 4:  # beams under the edge, brackets to the spine where nothing else carries the deck
		var spin := Transform3D(Basis(Vector3.UP, turn * PI * 0.5), foot + Vector3(0, y, 0))
		_rod(spin * Vector3(-half + 0.05, -0.12, half - 0.05), spin * Vector3(half - 0.05, -0.12, half - 0.05), 0.05, frame)
		if row.design in [MastSites.GUYED, MastSites.POLE, MastSites.SIGNAL, MastSites.ROOF, MastSites.MERIDIAN]:
			for x: float in [-0.9, 0.9]:
				_rod(spin * Vector3(x * s, -1.25, s * 0.8), spin * Vector3(x * half, -0.12, half - 0.08), 0.035, frame)
		_railing(spin * Vector3(-half, 0, half - 0.04), spin * Vector3(half, 0, half - 0.04), frame)
	if kit:
		# The hole is railed on three sides; at the fourth she steps over from the ladder, behind a bar that falls shut.
		var hole := foot + Vector3(0, y, 0)
		_railing(hole + Vector3(-MastSites.HATCH, 0, near), hole + Vector3(-MastSites.HATCH, 0, far), frame, false)
		_railing(hole + Vector3(MastSites.HATCH, 0, far), hole + Vector3(-MastSites.HATCH, 0, far), frame, false)
		var post := hole + Vector3(MastSites.HATCH, 0, near + side * 0.12)
		_railing(post, hole + Vector3(MastSites.HATCH, 0, far), Color(0.80, 0.62, 0.16), false)
		if last:
			_plate(y, side)


func _tone(y: float) -> Color:
	match row.design:
		MastSites.GUYED: return _bands(y) if index == 0 else _steel(y)
		MastSites.IRON: return MastSites.GREEN
		MastSites.TIMBER: return MastSites.TARRED
		MastSites.STILTS: return MastSites.TARRED
		MastSites.MERIDIAN: return Color(0.30, 0.32, 0.33)
	return _steel(y)


## Handrail, knee rail and toe board, with a wall nobody sees.
func _railing(a: Vector3, b: Vector3, colour: Color, edge := true) -> void:
	if kit == null:
		if edge:
			_rod(a + Vector3.UP * MastSites.RAIL, b + Vector3.UP * MastSites.RAIL, 0.035, colour)
		return
	var run := b - a
	var count := maxi(roundi(run.length() / 1.2), 1)
	for i in count + 1:
		_rod(a + run * i / count, a + run * i / count + Vector3.UP * MastSites.RAIL, 0.025, colour)
	for y: float in [0.55, MastSites.RAIL]:
		_rod(a + Vector3.UP * y, b + Vector3.UP * y, 0.025 if y > 1.0 else 0.018, colour)
	var along := Vector3(absf(run.x), 0, absf(run.z)).normalized()
	var thin := Vector3(along.z, 0, along.x) * 0.025
	var low := Vector3(minf(a.x, b.x), a.y, minf(a.z, b.z))
	var high := Vector3(maxf(a.x, b.x), a.y, maxf(a.z, b.z))
	if edge:
		_box(low - thin * 0.4, high + thin * 0.4 + Vector3.UP * TOE, colour)
	kit.wall(low - thin, high + thin + Vector3.UP * 1.3, &"metal")


## The mast's number and name at the box, for whoever has forgotten which one this is.
func _plate(y: float, side: float) -> void:
	var out := -side  # the box hangs on this side of the spine
	var thick := 0.24 if row.design == MastSites.MERIDIAN else s
	var at := foot + Vector3(0, y + 2.05, out * (thick + 0.03))
	kit.box(at - Vector3(0.36, 0.16, 0.015), at + Vector3(0.36, 0.16, 0.015), Color(0.16, 0.24, 0.26))
	var degrees := 0.0 if out < 0.0 else 180.0
	kit.words("MAST %d" % (index + 1), at + Vector3(0, 0.05, out * 0.02), 0.13, Color(0.92, 0.88, 0.76), 0.0, degrees)
	kit.words(String(row.name).to_upper(), at + Vector3(0, -0.08, out * 0.02), minf(0.075, 0.75 / String(row.name).length()), Color(0.86, 0.70, 0.40), 0.0, degrees)


# --- The masts ---------------------------------------------------------------------------------------------------

func _guyed() -> void:
	var tone := _bands if index == 0 else func(y: float) -> Color: return MastSites.RED.lerp(MastSites.RUST, 0.3) if y > row.tip * 0.72 else _steel(y)
	var joints: Array[float] = [0.0]
	var count := roundi((row.tip - 1.5) / 0.95)
	for i in count:
		joints.append((row.tip - 1.5) * (i + 1.0) / count)
	joints.append(row.tip - 0.2)
	if kit:
		_frame(joints, _wide, tone, 0.05, 0.022, false, false)
	else:  # its bars are too thin to tell apart from there
		_frame(_joints(4.0, 0.0, row.tip), _wide, tone, 0.06, 0.036, false, false)
	_tube(foot + Vector3(0, -0.04, 0), 0.75, 0.62, 0.3, SiteKit.CONCRETE, 8)
	if kit:
		kit.wall(foot + Vector3(-s, 0, -s), foot + Vector3(s, top + 2.3, s), &"metal")  # or she would walk through it into the hatch
	_cables()
	var holds: Array[float] = [row.decks[0] - 1.4, row.decks[1] - 1.4, top - 0.9]  # the upper ones too under a deck, not through it
	for anchor in MastSites.anchors(row):
		var ground := map.height((site.front * anchor).x, (site.front * anchor).z) - site.front.origin.y
		var ring := Vector3(anchor.x, ground + 0.75, anchor.z)
		_box(Vector3(anchor.x - 0.8, ground - 0.8, anchor.z - 0.8), Vector3(anchor.x + 0.8, ground + 0.42, anchor.z + 0.8), SiteKit.CONCRETE)
		if kit:
			kit.wall(Vector3(anchor.x - 0.8, ground - 0.8, anchor.z - 0.8), Vector3(anchor.x + 0.8, ground + 0.7, anchor.z + 0.8), &"stone")
		var away := Vector3(anchor.x - foot.x, 0, anchor.z - foot.z).normalized()
		_rod(ring + away * 0.35 - Vector3.UP * 0.5, ring, 0.05, MastSites.RUST)
		for y in holds:
			var from := foot + Vector3(away.x * s if absf(away.x) > 0.1 else -s, y, away.z * s)  # at a leg, clear of the ladder
			_wire(from, ring)
			for t: float in [0.28, 0.62]:  # egg insulators, so that the wires do not swallow the signal
				if kit:
					var at := from.lerp(ring, t)
					_rod(at + (ring - from).normalized() * 0.13, at - (ring - from).normalized() * 0.13, 0.06, Color(0.36, 0.17, 0.11), 6)
			if kit:  # turnbuckle
				_rod(ring, ring.lerp(from, 0.9 / ring.distance_to(from)), 0.035, Color(0.42, 0.43, 0.42), 5)
		if kit:
			for side: float in [-1.0, 1.0]:  # a low rail, so that nobody walks into the wires
				var out := away.cross(Vector3.UP) * side
				var p := Vector3(anchor.x, ground, anchor.z) - away * 1.5 + out * 1.0
				_rod(p - Vector3.UP * 0.4, p + Vector3.UP * 1.0, 0.045, MastSites.WHITE.lerp(MastSites.RED, 0.5 + 0.5 * side))
	# The aerial: rings of rod on the topmost metres.
	for i in 3:
		var y: float = row.tip - 1.2 - i * 1.7
		for turn in 4:
			var a := Vector3.FORWARD.rotated(Vector3.UP, turn * PI * 0.5 + 0.4)
			var b := a.rotated(Vector3.UP, PI * 0.5)
			_rod(foot + Vector3(0, y, 0), foot + Vector3(0, y, 0) + a * 1.15, 0.035, Color(0.44, 0.45, 0.44))
			if kit:
				_rod(foot + Vector3(0, y, 0) + a * 1.15, foot + Vector3(0, y, 0) + b * 1.15, 0.018, Color(0.44, 0.45, 0.44))


## A guy that hangs a little.
func _wire(a: Vector3, b: Vector3) -> void:
	var last := a
	var steps := 8 if kit else 2
	for i in steps:
		var t := (i + 1.0) / steps
		var next := a.lerp(b, t) - Vector3.UP * a.distance_to(b) * 0.05 * t * (1.0 - t)
		_rod(last, next, 0.014 if kit else 0.035 * 0.7 + 0.011, Color(0.20, 0.21, 0.21), 3)
		last = next


## Three black cables from the hut up to the box and on to the aerial.
func _cables(until := 0.0) -> void:
	if kit == null:
		return
	for i in 3:
		var x := -0.30 + i * 0.05 if s > 0.2 else -0.05 + i * 0.05
		var out := s - 0.04 if row.design != MastSites.MERIDIAN else 0.4
		_rod(foot + Vector3(-out if s > 0.2 else x, 0, x if s > 0.2 else 0.0), foot + Vector3(-out if s > 0.2 else x, (until if until > 0.0 else row.tip - 2.0), x if s > 0.2 else 0.0), 0.016, MastSites.CABLE, 4)


## The core of a mast on four legs: a box of steel the ladders and the cables run along, and the aerial it carries.
func _core(tone: Color, aerial := 0.11) -> void:
	if kit:
		_box(foot + Vector3(-s, 0, -s), foot + Vector3(s, top + 2.3, s), tone)
		kit.wall(foot + Vector3(-s, 0, -s), foot + Vector3(s, top + 2.3, s), &"metal")
	else:
		_box(foot + Vector3(-s, 0, -s), foot + Vector3(s, top + 2.3, s), tone, 11, true)
	_tube(foot + Vector3(0, top + 2.3, 0), aerial, aerial * 0.55, row.tip - top - 2.3, tone, 8)


func _legs(half: float, wide := 0.45, over := 0.35) -> void:
	for x: float in [-half, half]:
		for z: float in [-half, half]:
			_box(foot + Vector3(x - wide, -1.4, z - wide), foot + Vector3(x + wide, over, z + wide), SiteKit.CONCRETE)
			if kit:
				kit.wall(foot + Vector3(x - wide * 0.8, 0, z - wide * 0.8), foot + Vector3(x + wide * 0.8, 2.4, z + wide * 0.8), &"stone")


func _lattice() -> void:
	var wood: bool = row.design == MastSites.STILTS
	var tone := func(y: float) -> Color: return MastSites.TARRED.lerp(Color(0.46, 0.43, 0.38), 0.35 + 0.3 * absf(sin(y * 3.1))) if wood else _steel(y)
	_frame(_joints(3.2 if not wood else 4.0, 3.0), _wide, tone, 0.10 if not wood else 0.12, 0.045 if not wood else 0.055, true)
	_core(_steel(0.0))
	match index:
		8: _beacon_lamp()
		10:
			_legs(_wide(0.0))
			_dish(Vector3(0, top + 3.1, 0), Vector3(-0.5, 0, -0.85), 1.05)
			_dish(Vector3(0, top + 5.0, 0), Vector3(0.75, 0, 0.65), 0.75)
			_whips(row.tip - 1.0, 1.0)
		11:
			_legs(_wide(0.0), 0.7, 0.7)
			for degrees: float in [25.0, 145.0, 265.0]:
				_dish(Vector3(0, top + 2.9, 0), Vector3(sin(deg_to_rad(degrees)), 0, cos(deg_to_rad(degrees))), 0.62)
			_whips(row.tip - 0.6, 0.7)
		9: _yagis()
	if index == 8:
		_legs(_wide(0.0))


## A drum aerial on a short arm, looking along `out`.
func _dish(at: Vector3, out: Vector3, radius: float) -> void:
	out = out.normalized()
	var turn := Basis(Vector3.UP.cross(out), out, Vector3.UP.cross(out).cross(out))
	var from := foot + at
	_rod(from, from + out * 0.55, 0.06, MastSites.GALVANISED)
	var place := Transform3D(turn, from + out * 0.5)
	if kit:
		kit.parts.solid.column(kit.xf * place, radius * 0.45, radius, 0.0, 0.3, 18, SiteKit.paint(Color(0.66, 0.66, 0.62)), true)
		kit.parts.solid.column(kit.xf * place, radius, radius, 0.3, 0.75, 18, SiteKit.paint(MastSites.WHITE), true)
		kit.parts.solid.column(kit.xf * place, radius * 0.96, radius * 0.5, 0.75, 0.80, 18, SiteKit.paint(Color(0.58, 0.60, 0.60)), true)
		_rod(from + Vector3.UP * 0.7, from + out * 0.75 + Vector3.UP * radius * 0.8, 0.025, MastSites.GALVANISED)
	else:
		site.far.column(place, radius * 0.6, radius, 0.0, 0.7, 8, MastSites.WHITE.srgb_to_linear(), true)
		_fill()


## Four rods in a cross with upright whips at their ends.
func _whips(y: float, reach: float) -> void:
	for turn in 4:
		var a := Vector3.FORWARD.rotated(Vector3.UP, turn * PI * 0.5 + 0.6) * reach
		_rod(foot + Vector3(0, y, 0), foot + Vector3(0, y, 0) + a, 0.022, MastSites.GALVANISED)
		_rod(foot + Vector3(0, y - 0.7, 0) + a, foot + Vector3(0, y + 0.8, 0) + a, 0.018, MastSites.GALVANISED)


## Two combs of rods over the marsh, one towards each shore.
func _yagis() -> void:
	for part: Array in [[top + 3.4, 0.3], [top + 5.0, 2.2]]:
		var along := Vector3.FORWARD.rotated(Vector3.UP, part[1])
		var across := along.cross(Vector3.UP)
		var at := foot + Vector3(0, part[0], 0)
		_rod(at - along * 0.9, at + along * 2.1, 0.036, MastSites.GALVANISED)
		if kit:
			for i in 9:
				var p := at + along * (-0.85 + i * 0.36)
				_rod(p - across * (0.62 - i * 0.035), p + across * (0.62 - i * 0.035), 0.012, MastSites.GALVANISED, 3)


## The old light of the airfield, which no longer turns: green one way, white the other.
func _beacon_lamp() -> void:
	var at := foot + Vector3(0, top + 2.3, 0)
	_tube(at, 0.32, 0.30, 0.2, Color(0.75, 0.56, 0.16), 12)
	if kit:
		for side: float in [-1.0, 1.0]:
			var place := Transform3D(Basis(Vector3.RIGHT, side * PI * 0.5 + 0.12), at + Vector3(0, 0.62, 0))
			kit.parts.solid.column(kit.xf * place, 0.24, 0.36, 0.0, 0.42, 16, SiteKit.paint(Color(0.75, 0.56, 0.16)), true)
			kit.parts.solid.column(kit.xf * place, 0.32, 0.30, 0.42, 0.45, 16, SiteKit.paint(Color(0.10, 0.36, 0.22) if side > 0.0 else Color(0.74, 0.76, 0.74)), true)
	else:
		_box(at + Vector3(-0.35, 0.2, -0.5), at + Vector3(0.35, 1.0, 0.5), Color(0.75, 0.56, 0.16), 11, true)


## Court Hill had it cast and riveted, with a flare at the foot and arches between the legs.
func _iron() -> void:
	var joints := _joints(2.4, 0.0)
	joints = [0.0, 3.2] as Array[float] + joints.filter(func(y: float) -> bool: return y > 4.4) as Array[float]
	_frame(joints, _wide, func(y: float) -> Color: return MastSites.GREEN.lerp(MastSites.RUST, 0.25 * absf(sin(y * 1.3))), 0.11, 0.04, true)
	_core(MastSites.GREEN, 0.13)
	_legs(_wide(0.0), 0.6, 0.55)
	for turn in 4:
		var spin := Transform3D(Basis(Vector3.UP, turn * PI * 0.5), foot)
		var w := _wide(2.4)
		var last := Vector3.INF
		for i in 11:
			var a := PI * i / 10.0
			var p := spin * Vector3(-cos(a) * w * 0.94, 1.7 + sin(a) * 1.35, w + 0.02)
			if last.is_finite():
				_rod(last, p, 0.05, MastSites.GREEN)
			last = p
	# A crown of rods with a ball on every point, and a ring that carries the wires.
	for turn in 8:
		var a := Vector3.FORWARD.rotated(Vector3.UP, turn * PI * 0.25)
		var b := Vector3.FORWARD.rotated(Vector3.UP, (turn + 1) * PI * 0.25)
		var y: float = row.tip - 1.8
		_rod(foot + Vector3(0, y - 0.5, 0), foot + Vector3(0, y, 0) + a * 1.0, 0.035, MastSites.GREEN)
		_rod(foot + Vector3(0, y, 0) + a, foot + Vector3(0, y, 0) + b, 0.035, MastSites.GREEN)
		if kit:
			_rod(foot + Vector3(0, y, 0) + a, foot + Vector3(0, y + 0.55, 0) + a * 1.12, 0.022, MastSites.GREEN)
			kit.column(foot + Vector3(0, y + 0.5, 0) + a * 1.12, 0.06, 0.03, 0.12, Color(0.72, 0.55, 0.24), 8, 11, false)


func _timber() -> void:
	_frame(_joints(4.0, 3.0), _wide, func(y: float) -> Color: return MastSites.TARRED.lerp(Color(0.40, 0.32, 0.24), 0.5 * absf(sin(y * 2.3))), 0.13, 0.06, true)
	_core(MastSites.TARRED.lightened(0.05), 0.09)
	_legs(_wide(0.0), 0.4, 0.3)
	# The village put a roof over the top deck, for the man who used to sit there.
	var half := _half(top)
	var eaves := foot.y + top + 2.75
	for x: float in [-half + 0.1, half - 0.1]:
		for z: float in [-half + 0.1, half - 0.1]:
			_rod(foot + Vector3(x, top, z), Vector3(foot.x + x, eaves, foot.z + z), 0.075, MastSites.TARRED)
	var peak := foot + Vector3(0, top + 4.3, 0)
	var out := half + 0.55
	for turn in 4:
		var spin := Transform3D(Basis(Vector3.UP, turn * PI * 0.5), Vector3(foot.x, eaves - 0.12, foot.z))
		var a := spin * Vector3(-out, 0, out)
		var b := spin * Vector3(out, 0, out)
		if kit:
			var u := Vector2(half, 0)
			kit.parts.solid.quad(kit.xf * a, kit.xf * b, kit.xf * peak, kit.xf * peak, SiteKit.paint(Color(0.46, 0.38, 0.32), 9), -u, u, Vector2(0, 2.6), Vector2(0, 2.6))
			kit.parts.solid.quad(kit.xf * (b - Vector3.UP * 0.05), kit.xf * (a - Vector3.UP * 0.05), kit.xf * (peak - Vector3.UP * 0.05), kit.xf * (peak - Vector3.UP * 0.05), SiteKit.paint(Color(0.50, 0.42, 0.34), 9), u, -u, Vector2(0, 2.6), Vector2(0, 2.6))
			_rod(a, b, 0.05, MastSites.TARRED)
		else:
			CivicKit.far_face(site, a, b, peak, peak, Color(0.40, 0.33, 0.28))
	_whips(row.tip - 1.0, 0.8)
	if kit:  # and a box for the swifts, on the pole over it
		var at := foot + Vector3(0, top + 5.0, 0)
		_box(at + Vector3(-0.16, 0, 0.08), at + Vector3(0.16, 0.42, 0.36), Color(0.50, 0.40, 0.28))
		_box(at + Vector3(-0.2, 0.42, 0.04), at + Vector3(0.2, 0.46, 0.42), MastSites.TARRED)
		_box(at + Vector3(-0.04, 0.2, 0.355), at + Vector3(0.04, 0.27, 0.365), Color(0.02, 0.02, 0.02))
		# The bench of that man.
		_box(foot + Vector3(-half + 0.1, top + 0.40, -0.9), foot + Vector3(-half + 0.45, top + 0.45, 0.9), Color(0.48, 0.38, 0.27))
		for z: float in [-0.8, 0.8]:
			_box(foot + Vector3(-half + 0.12, top, z - 0.03), foot + Vector3(-half + 0.42, top + 0.40, z + 0.03), MastSites.TARRED)


func _pole() -> void:
	var tall: float = row.tip
	_tube(foot, 0.36, 0.30, top, Color(0.56, 0.58, 0.58), 14)
	_tube(foot + Vector3(0, top, 0), 0.30, 0.10, tall - top, Color(0.56, 0.58, 0.58), 12)
	_flange()
	_cables(top + 1.6)
	for turn in 3:  # panels that once spoke to the taxis of Southside
		var spin := Transform3D(Basis(Vector3.UP, turn * TAU / 3.0 + 0.3), foot + Vector3(0, top + 3.6, 0))
		for y: float in [0.3, 1.7]:
			_rod(spin * Vector3(0, y, 0), spin * Vector3(0, y, 0.75), 0.036, MastSites.GALVANISED)
		if kit:
			kit.parts.solid.box(kit.xf * spin, Vector3(-0.16, 0.0, 0.72), Vector3(0.16, 2.0, 0.86), SiteKit.paint(MastSites.WHITE), 63, 3.0)
		else:
			site.far.box(spin, Vector3(-0.2, 0.0, 0.7), Vector3(0.2, 2.0, 0.9), MastSites.WHITE.srgb_to_linear())
			_fill()
	_dish(Vector3(0, top + 2.7, 0), Vector3(0.3, 0, -0.95), 0.45)


## Rings where the lengths of a pole are bolted together, and the plate at its foot.
func _flange() -> void:
	if kit == null:
		return
	kit.wall(foot + Vector3(-0.3, 0, -0.3), foot + Vector3(0.3, top + 2.3, 0.3), &"metal")
	_tube(foot + Vector3(0, -0.04, 0), 0.95, 0.9, 0.25, SiteKit.CONCRETE, 16)
	_tube(foot + Vector3(0, 0.2, 0), 0.58, 0.58, 0.05, MastSites.GALVANISED, 16)
	for i in 12:
		var a := TAU * i / 12.0
		_tube(foot + Vector3(cos(a) * 0.5, 0.25, sin(a) * 0.5), 0.03, 0.03, 0.07, MastSites.RUST, 6)
	for y: float in [5.2, 12.2, 17.8]:
		if y < top - 0.5:
			_tube(foot + Vector3(0, y, 0), 0.41, 0.41, 0.09, MastSites.GALVANISED, 14)


## The pole on Storm Point tells ships what is coming, by black shapes on a yard; gale warning from the north-west since the
## day the station closed.
func _signal() -> void:
	var white := MastSites.WHITE.lerp(MastSites.RUST, 0.08)
	for i in 7:
		var y: float = row.tip * i / 7.0
		var a := lerpf(0.36, 0.12, float(i) / 7.0)
		_tube(foot + Vector3(0, y, 0), a, lerpf(0.36, 0.12, (i + 1.0) / 7.0), row.tip / 7.0, white if i % 2 else MastSites.RED.lerp(MastSites.RUST, 0.2), 14)
	_flange()
	_cables(top + 1.6)
	var yard: float = top + 3.4
	var at := foot + Vector3(0, yard, 0)
	_rod(at - Vector3(3.2, 0, 0), at + Vector3(3.2, 0, 0), 0.07, white, 6)
	for side: float in [-1.0, 1.0]:
		_rod(at + Vector3(side * 3.1, 0, 0), foot + Vector3(0, yard + 2.0, 0), 0.02, Color(0.22, 0.22, 0.22), 3)
		_rod(at + Vector3(side * 2.4, 0, 0), foot + Vector3(side * 1.7, top + MastSites.RAIL, 0), 0.012, Color(0.62, 0.56, 0.44), 3)  # halyards
	var black := Color(0.05, 0.05, 0.055)
	_tube(at + Vector3(-2.4, -1.35, 0), 0.5, 0.02, 0.95, black, 12)  # a cone, point up
	_tube(at + Vector3(2.4, -1.35, 0), 0.12, 0.42, 0.28, black, 12)  # and a ball
	_tube(at + Vector3(2.4, -1.07, 0), 0.42, 0.42, 0.24, black, 12)
	_tube(at + Vector3(2.4, -0.83, 0), 0.42, 0.12, 0.28, black, 12)
	for x: float in [-2.4, 2.4]:
		_rod(at + Vector3(x, -0.55, 0), at + Vector3(x, 0, 0), 0.015, Color(0.62, 0.56, 0.44), 3)
	_whips(row.tip - 0.5, 0.6)


## A transformer house of brick with a flat roof, and a slim lattice on it.
func _on_roof() -> void:
	var a := MastSites.HOUSE.position
	var b := MastSites.HOUSE.end
	var high := MastSites.ROOF_HIGH
	var tone := func(y: float) -> Color: return _steel(y)
	foot.y = high
	_frame(_joints_over(high), func(y: float) -> float: return s if y < row.tip - 2.0 - high else lerpf(s, 0.1, (y - row.tip + 2.0 + high) / 2.0), tone, 0.045, 0.022 if kit else 0.036, false, false)
	foot.y = 0.0
	if kit == null:
		site.far.box(Transform3D.IDENTITY, Vector3(a.x, -0.5, a.y), Vector3(b.x, high + 0.9, b.y), Color(0.42, 0.25, 0.19).srgb_to_linear())
		_fill()
		return
	kit.box(Vector3(a.x, -1.2, a.y), Vector3(b.x, high, b.y), MastSites.BRICK, 4)
	kit.wall(Vector3(a.x, -1.2, a.y), Vector3(b.x, high, b.y), &"stone")
	kit.wall(foot + Vector3(-s, high, -s), foot + Vector3(s, top + 2.3, s), &"metal")
	kit.box(Vector3(a.x + 0.25, high, a.y + 0.25), Vector3(b.x - 0.25, high + 0.02, b.y - 0.25), Color(0.24, 0.24, 0.25), 12)
	var gap := Vector2(1.75, 2.65)  # in the parapet, where the ladder arrives
	for piece: Array in [[a.x, gap.x, a.y, a.y + 0.25], [gap.y, b.x, a.y, a.y + 0.25], [a.x, b.x, b.y - 0.25, b.y], [a.x, a.x + 0.25, a.y + 0.25, b.y - 0.25], [b.x - 0.25, b.x, a.y + 0.25, b.y - 0.25]]:
		kit.block(Vector3(piece[0], high, piece[2]), Vector3(piece[1], high + 0.8, piece[3]), MastSites.BRICK, 4)
		kit.box(Vector3(piece[0] - 0.05, high + 0.8, piece[2] - 0.05), Vector3(piece[1] + 0.05, high + 0.88, piece[3] + 0.05), SiteKit.CONCRETE)
		var rail_a := Vector3((piece[0] + 0.12) if piece[1] - piece[0] > 0.3 else (piece[0] + piece[1]) * 0.5, high + 0.88, (piece[2] + piece[3]) * 0.5 if piece[1] - piece[0] > 0.3 else piece[2])
		var rail_b := Vector3((piece[1] - 0.12) if piece[1] - piece[0] > 0.3 else rail_a.x, high + 0.88, rail_a.z if piece[1] - piece[0] > 0.3 else piece[3])
		kit.fence(rail_a, rail_b, 0.4, MastSites.GALVANISED)
	kit.wall(Vector3(gap.x, high, a.y - 0.05), Vector3(gap.y, high + 1.3, a.y + 0.05), &"metal")  # the bar across the gap
	for y: float in [0.55, 1.05]:
		_rod(Vector3(gap.x, high + y, a.y + 0.1), Vector3(gap.y, high + y, a.y + 0.1), 0.02, Color(0.80, 0.62, 0.16))
	# Bands of darker brick, doors of steel and louvres, a lamp that nobody pays for any more.
	for y: float in [2.9, high - 0.35]:
		kit.box(Vector3(a.x - 0.03, y, a.y - 0.03), Vector3(b.x + 0.03, y + 0.16, b.y + 0.03), Color(0.40, 0.26, 0.21), 11)
	kit.box(Vector3(-2.3, 0.0, a.y - 0.05), Vector3(-0.1, 2.5, a.y + 0.1), Color(0.18, 0.30, 0.30), 8)
	kit.box(Vector3(-1.215, 0.05, a.y - 0.06), Vector3(-1.185, 2.45, a.y), Color(0.06, 0.09, 0.09))
	for x: float in [-1.75, -0.65]:
		for i in 7:
			kit.box(Vector3(x - 0.32, 1.55 + i * 0.09, a.y - 0.08), Vector3(x + 0.32, 1.60 + i * 0.09, a.y - 0.03), Color(0.12, 0.20, 0.20))
	kit.box(Vector3(-2.5, 2.5, a.y - 0.12), Vector3(0.1, 2.68, a.y + 0.1), SiteKit.CONCRETE)
	kit.box(Vector3(-2.5, -0.1, a.y - 0.5), Vector3(0.1, 0.04, a.y), SiteKit.CONCRETE)
	for i in 3:
		for side: float in [-1.0, 1.0]:
			var x: float = b.x if side > 0.0 else a.x
			kit.box(Vector3(x - 0.04, 4.2, a.y + 1.1 + i * 1.5), Vector3(x + 0.04, 5.2, a.y + 1.9 + i * 1.5), Color(0.10, 0.14, 0.15), 8)
	kit.words("TALLOW YARD", Vector3(-1.2, 3.42, a.y - 0.04), 0.34, Color(0.88, 0.84, 0.72), 0.0, 0.0, &"title")
	kit.words("SUB-STATION  ·  MAST 3", Vector3(-1.2, 3.12, a.y - 0.04), 0.13, Color(0.88, 0.84, 0.72))
	_sign(Vector3(1.0, 1.75, a.y - 0.03))
	kit.paving(-PAD_HALF, 0.0, PAD_HALF, a.y, Color(0.50, 0.48, 0.45), 11, 0.0)
	kit.block(Vector3(-2.9, high, 6.6), Vector3(-1.6, high + 1.1, 7.8), Color(0.40, 0.43, 0.42), 8)  # the old valve cooler
	kit.block(Vector3(1.4, high, 6.9), Vector3(2.7, high + 0.7, 7.9), Color(0.45, 0.45, 0.42), 8)
	_rod(Vector3(-1.6, high + 0.2, 7.0), Vector3(-0.3, high + 0.2, 6.5), 0.04, MastSites.CABLE)
	kit.prop(&"drum", Vector3(-4.0, 0.0, 1.4), 20.0)
	kit.prop(&"pallets", Vector3(3.9, 0.0, 1.4), 80.0)
	_ramp(0.0)
	_way()


const PAD_HALF := 4.4


func _joints_over(low: float) -> Array[float]:
	var out: Array[float] = [0.0]
	var tall: float = row.tip - low
	for i in roundi(tall / (0.8 if kit else 2.4)):
		out.append(tall * (i + 1.0) / roundi(tall / (0.8 if kit else 2.4)))
	return out


## The mast of Meridian House is Tower's; here are the ways up to it over the roofs of the lift house.
func _on_meridian() -> void:
	var low := MastSites.LIFT_LOW
	var high := MastSites.LIFT_HIGH
	if kit == null:
		return
	var steel := Color(0.34, 0.36, 0.37)
	kit.wall(Vector3(-7.4, low - 0.4, -0.4), Vector3(7.4, low, 9.4), &"metal")
	kit.wall(Vector3(-4.5, low, 2.0), Vector3(4.5, high, 8.0), &"metal")
	kit.wall(foot + Vector3(-0.3, 0, -0.3), foot + Vector3(0.3, 12.0, 0.3), &"metal")
	for rail: Array in [[Vector3(-7.25, low, 9.25), Vector3(7.25, low, 9.25)], [Vector3(-7.25, low, -0.25), Vector3(7.25, low, -0.25)], [Vector3(7.25, low, -0.25), Vector3(7.25, low, 9.25)],
			[Vector3(-7.25, low, -0.25), Vector3(-7.25, low, 5.05)], [Vector3(-7.25, low, 5.95), Vector3(-7.25, low, 9.25)],
			[Vector3(-4.35, high, 7.85), Vector3(4.35, high, 7.85)], [Vector3(-4.35, high, 2.15), Vector3(4.35, high, 2.15)], [Vector3(4.35, high, 2.15), Vector3(4.35, high, 7.85)],
			[Vector3(-4.35, high, 2.15), Vector3(-4.35, high, 2.95)], [Vector3(-4.35, high, 3.85), Vector3(-4.35, high, 7.85)]]:
		_railing(rail[0], rail[1], steel, false)
	for gap: Array in [[Vector3(-7.25, low, 5.05), Vector3(-7.25, low, 5.95)], [Vector3(-4.35, high, 2.95), Vector3(-4.35, high, 3.85)]]:
		_railing(gap[0], gap[1], Color(0.80, 0.62, 0.16), false)
	for i in int(5.0):  # ties to the wall under the first ladder's overhanging roof
		for z: float in [5.26, 5.74]:
			_rod(Vector3(-7.5, 0.4 + i * 0.9, z), Vector3(-7.0, 0.4 + i * 0.9, z), 0.02, steel, 3)
	kit.box(Vector3(-7.02, 1.35, 6.35), Vector3(-6.98, 1.95, 7.15), Color(0.16, 0.24, 0.26))
	kit.words("MAST 4", Vector3(-7.03, 1.78, 6.75), 0.13, Color(0.92, 0.88, 0.76), 0.0, 90.0)
	kit.words("SKELMAR LONG WAVE", Vector3(-7.03, 1.6, 6.75), 0.055, Color(0.86, 0.70, 0.40), 0.0, 90.0)
	kit.words("Riggers only. The view is the same from below.", Vector3(-7.03, 1.46, 6.75), 0.03, Color(0.92, 0.88, 0.76), 0.0, 90.0)
	# Cabinets on the roofs.
	kit.block(Vector3(2.0, high, 5.8), Vector3(3.4, high + 1.5, 7.0), Color(0.46, 0.49, 0.48), 8)
	kit.block(Vector3(-3.4, high, 5.9), Vector3(-2.2, high + 1.0, 7.0), Color(0.46, 0.49, 0.48), 8)
	_rod(Vector3(2.0, high + 0.25, 6.2), Vector3(0.4, high + 0.25, 5.2), 0.05, MastSites.CABLE)
	_cables(10.6)


# --- The plot ----------------------------------------------------------------------------------------------------

func _sign(at: Vector3) -> void:
	kit.box(at - Vector3(0.42, 0.3, 0.015), at + Vector3(0.42, 0.3, 0.015), Color(0.16, 0.24, 0.26))
	kit.words("SKELMAR LONG WAVE", at + Vector3(0, 0.18, -0.02), 0.052, Color(0.92, 0.88, 0.76))
	kit.words("MAST %d" % (index + 1), at + Vector3(0, 0.02, -0.02), 0.16, Color(0.92, 0.88, 0.76))
	kit.words(String(row.name).to_upper(), at + Vector3(0, -0.12, -0.02), 0.07, Color(0.86, 0.70, 0.40))
	kit.words("Riggers only.  Mind the switch.", at + Vector3(0, -0.22, -0.02), 0.045, Color(0.92, 0.88, 0.76))


## Gravel inside a fence that has lost its lock, the hut for the transmitter, and what was left lying about.
func _plot() -> void:
	var w := MastSites.PAD
	var d := MastSites.PAD * 2.0
	kit.paving(-w, 0.0, w, d, Color(0.47, 0.44, 0.39), 11, 0.02, 2.2)
	kit.paving(-1.0, -0.02, 1.0, foot.z, Color(0.60, 0.59, 0.55), 11, 0.045)
	var steel := Color(0.40, 0.42, 0.41)
	var inside := 0.15
	for run: Array in [[Vector3(-w + inside, 0, inside), Vector3(-0.85, 0, inside)], [Vector3(0.85, 0, inside), Vector3(w - inside, 0, inside)], [Vector3(-w + inside, 0, d - inside), Vector3(w - inside, 0, d - inside)],
			[Vector3(-w + inside, 0, inside), Vector3(-w + inside, 0, d - inside)], [Vector3(w - inside, 0, inside), Vector3(w - inside, 0, d - inside)]]:
		kit.fence(run[0], run[1], 1.9, steel, true)
	kit.fence(Vector3(0.88, 0, 0.25), Vector3(1.1, 0, 1.75), 1.8, steel, true)  # the gate, open for years
	for x: float in [-0.85, 0.85]:
		_rod(Vector3(x, -0.4, inside), Vector3(x, 2.1, inside), 0.05, steel, 6)
	_sign(Vector3(-1.75, 1.35, inside - 0.05))
	_ramp(0.02)
	# The hut: boards or brick, a slate or tin roof, a door that is locked and a window that is not clean.
	var brick: bool = row.design in [MastSites.IRON, MastSites.POLE]
	var wall: Color = MastSites.BRICK if brick else [Color(0.42, 0.47, 0.45), Color(0.62, 0.58, 0.50), Color(0.50, 0.34, 0.27)][index % 3]
	var a := Vector3(-w + 0.6, 0.0, d - 2.9)
	var b := Vector3(-w + 3.0, 2.3, d - 0.7)
	if row.design in [MastSites.LATTICE, MastSites.IRON, MastSites.TIMBER]:
		b.x = minf(b.x, -_wide(0.0) + 0.35 if d - 2.9 < foot.z + _wide(0.0) + 0.5 else b.x)
		a.z = maxf(a.z, foot.z + 1.4)
		a.x = -w + 0.4
	kit.block(a, b, wall, 4 if brick else 8, &"stone" if brick else &"metal")
	kit.box(a - Vector3(0.15, -2.3, 0.2), Vector3(b.x + 0.15, 2.42, b.z + 0.2), Color(0.30, 0.31, 0.32), 8)
	kit.box(Vector3(a.x + 0.3, 0.0, a.z - 0.04), Vector3(a.x + 1.15, 2.0, a.z + 0.02), Color(0.20, 0.32, 0.31), 8)
	kit.box(Vector3(a.x + 1.02, 0.95, a.z - 0.09), Vector3(a.x + 1.07, 1.08, a.z - 0.03), Color(0.62, 0.56, 0.40))
	for i in 5:
		kit.box(Vector3(b.x - 0.01, 1.4 + i * 0.11, a.z + 0.5), Vector3(b.x + 0.04, 1.46 + i * 0.11, a.z + 1.2), Color(0.20, 0.22, 0.22))
	# Cables from the hut to the mast on low trestles.
	var from := Vector3(b.x, 0.45, b.z - 0.5)
	var to := foot + Vector3(-s if s > 0.2 else 0.0, 0.45, 0.05)
	for i in 3:
		_rod(from + Vector3(0, i * 0.04, 0), to + Vector3(0, i * 0.04, 0), 0.016, MastSites.CABLE)
	for t: float in [0.25, 0.7]:
		_rod(from.lerp(to, t) * Vector3(1, 0, 1), from.lerp(to, t), 0.03, steel)
	kit.prop([&"drum", &"pallets", &"pipes", &"pallets"][index % 4] if index % 4 != 2 else &"drum", Vector3(w - 1.0, 0.02, d - 1.1), 90.0 + index * 7.0)
	for i in 4:  # weeds along the fence
		kit.prop(&"tuft", Vector3(w - 0.45, 0.02, 1.4 + i * 1.9 + 0.3 * sin(i * 5.0 + index)), i * 70.0, 0.6 + 0.1 * (i % 3))


## A tongue of concrete from the ground up to the level of the plot.
func _ramp(level: float) -> void:
	var out := 2.0
	var low := level
	for x: float in [-0.7, 0.0, 0.7]:
		var at := site.front * Vector3(x, 0, -out)
		low = minf(low, map.height(at.x, at.z) - site.front.origin.y)
	var rise := level - low + 0.02
	var turn := Transform3D(Basis(Vector3.RIGHT, -atan2(rise, out)), Vector3(0, level, 0.02))
	var long := sqrt(out * out + rise * rise) + 0.15
	kit.parts.solid.box(kit.xf * turn, Vector3(-0.8, -0.3, -long), Vector3(0.8, 0.0, 0.0), SiteKit.paint(Color(0.58, 0.57, 0.53)), 63 - 8, 3.0)
	kit.parts.boxes.append([kit.xf * turn * Transform3D(Basis.IDENTITY, Vector3(0, -0.15, -long * 0.5)), Vector3(1.6, 0.3, long), &"stone"])


## Slabs over the ground from the road to the gate, each a little askew.
func _way() -> void:
	var into := site.front.affine_inverse()
	var walk := MastSites.points(map, site)
	var left := 0.0
	for i in range(1, walk.size()):
		var a := into * walk[i - 1]
		var b := into * walk[i]
		var run := b - a
		var flat := Vector3(run.x, 0, run.z)
		var built := walk[i].y - map.height(walk[i].x, walk[i].z) > 0.05 or absf(run.y) > flat.length() * 0.5
		if built and flat.length() > 0.05:
			var slope := Basis.looking_at(run.normalized(), Vector3.UP)
			kit.parts.boxes.append([kit.xf * Transform3D(slope, (a + b) * 0.5 - slope.y * 0.22), Vector3(1.1, 0.5, run.length() + 0.3), &"stone"])
		while left < flat.length():
			var at := a + run * (left / maxf(flat.length(), 0.01))
			if at.z < -2.1:
				var turn := Basis.looking_at(flat.normalized(), Vector3.UP).rotated(Vector3.UP, 0.05 * sin(at.x * 9.0 + at.z * 5.0))
				var high := at.y
				var under := site.front * at
				for side: float in [-0.42, 0.42] if not built else []:
					var corner := site.front * (at + turn * Vector3(side, 0, 0))
					high = maxf(high, map.height(corner.x, corner.z) - site.front.origin.y)
				kit.parts.solid.box(kit.xf * Transform3D(turn, Vector3(at.x, high, at.z)), Vector3(-0.5, -0.3 if not built else minf(-0.4, map.height(under.x, under.z) - site.front.origin.y - high - 0.4), -0.32), Vector3(0.5, 0.045, 0.32), SiteKit.paint(Color(0.56, 0.55, 0.51) * (0.88 + 0.14 * absf(sin(at.x * 3.0 + at.z * 7.0)))), 63 - 8, 3.0)
			left += 0.74
		left -= flat.length()


## Planks on piles from the shore road out to the stage, with a rail on both sides.
func _boardwalk() -> void:
	var walk := MastSites.points(map, site)
	var w := MastSites.PAD
	var into := site.front.affine_inverse()
	var start := into * walk[0]
	var tone := Color(0.46, 0.40, 0.32)
	var rail := Color(0.40, 0.33, 0.25)
	var plank := func(x0: float, x1: float, z0: float, z1: float) -> void:
		var z := z0
		while z < z1 - 0.02:
			var deep := minf(0.22, z1 - z)
			_box(Vector3(x0, -0.07, z), Vector3(x1, 0.0, z + deep - 0.018), tone * (0.82 + 0.3 * absf(sin(z * 11.0))))
			z += 0.22
		kit.wall(Vector3(x0, -0.3, z0), Vector3(x1, 0.0, z1), &"wood")
	# Two steps up from the road, since the tide comes higher than one would think.
	for i in 2:
		var y := start.y + 0.04 + (0.0 - start.y) * (i + 0.6) / 3.0
		kit.block(Vector3(start.x - 0.8, y - 0.5, start.z - 0.2 + i * 0.4), Vector3(start.x + 0.8, y, start.z + 0.2 + i * 0.4), tone * 0.9, 11, &"wood")
	var from := start.z + 0.6
	plank.call(-0.8, 0.8, from, 0.0)
	plank.call(-w, w, 0.0, w * 2.0)
	for side: float in [-1.0, 1.0]:
		_wood_rail(Vector3(side * 0.8, 0, from), Vector3(side * 0.8, 0, 0.0), rail)
		_wood_rail(Vector3(side * 0.8, 0, 0.0), Vector3(side * w, 0, 0.0), rail)
		_wood_rail(Vector3(side * w, 0, 0.0), Vector3(side * w, 0, w * 2.0), rail)
	_wood_rail(Vector3(-w, 0, w * 2.0), Vector3(w, 0, w * 2.0), rail)
	var z := from
	while z < -0.5:
		for x: float in [-0.7, 0.7]:
			_pile(Vector3(x, 0, z), 0.09)
		_rod(Vector3(-0.9, -0.16, z), Vector3(0.9, -0.16, z), 0.07, MastSites.TARRED)
		z += 3.0
	for x: float in [-w + 0.3, -2.2, 0.0, 2.2, w - 0.3]:
		for deep: float in [0.3, 2.6, 5.0, 7.4, w * 2.0 - 0.3]:
			_pile(Vector3(x, 0, deep), 0.14)
		_rod(Vector3(x, -0.18, 0.1), Vector3(x, -0.18, w * 2.0 - 0.1), 0.1, MastSites.TARRED)
	for x: float in [-w + 0.3, 2.2]:  # crossed braces under the stage
		for deep: float in [0.3, w * 2.0 - 0.3]:
			_rod(Vector3(x, -0.3, deep), Vector3(x + 2.5, -1.7, deep), 0.05, MastSites.TARRED)
			_rod(Vector3(x + 2.5, -0.3, deep), Vector3(x, -1.7, deep), 0.05, MastSites.TARRED)
	_sign(Vector3(-1.75, 1.35, -0.1))
	for x: float in [-2.1, -1.4]:
		_rod(Vector3(x, 0, -0.06), Vector3(x, 1.6, -0.06), 0.035, MastSites.TARRED)
	# The hut of the man who set eel traps, and his traps.
	kit.block(Vector3(-w + 0.4, 0, 7.4), Vector3(-w + 2.4, 2.2, 9.6), Color(0.30, 0.36, 0.36), 8, &"wood")
	kit.box(Vector3(-w + 0.2, 2.2, 7.1), Vector3(-w + 2.6, 2.32, 9.8), Color(0.34, 0.24, 0.19), 8)
	kit.box(Vector3(-w + 0.8, 0.0, 7.36), Vector3(-w + 1.6, 1.95, 7.42), Color(0.60, 0.45, 0.24))
	kit.prop(&"lobster", Vector3(w - 1.0, 0.0, 8.8), 80.0)
	kit.prop(&"nets", Vector3(w - 1.1, 0.0, 1.2), 10.0)
	# A tide board on the outermost pile.
	for i in 6:
		_box(Vector3(w + 0.02, -2.4 + i * 0.4, 9.5), Vector3(w + 0.06, -2.2 + i * 0.4, 9.7), MastSites.WHITE if i % 2 else MastSites.RED)
	kit.wall(Vector3(w, -2.4, 9.4), Vector3(w + 0.1, 0, 9.8), &"wood")


func _pile(at: Vector3, radius: float) -> void:
	var world := site.front * at
	var ground := map.height(world.x, world.z) - site.front.origin.y
	kit.column(Vector3(at.x, ground - 0.6, at.z), radius * 1.05, radius, 0.55 - ground, Color(0.24, 0.20, 0.16), 7, 11, false)


func _wood_rail(a: Vector3, b: Vector3, colour: Color) -> void:
	var run := b - a
	var count := maxi(roundi(run.length() / 2.0), 1)
	for i in count + 1:
		_rod(a + run * i / count - Vector3.UP * 0.1, a + run * i / count + Vector3.UP * 1.05, 0.045, colour)
	for y: float in [0.55, 1.05]:
		_rod(a + Vector3.UP * y, b + Vector3.UP * y, 0.035, colour)
	var low := Vector3(minf(a.x, b.x) - 0.03, 0, minf(a.z, b.z) - 0.03)
	kit.wall(low, Vector3(maxf(a.x, b.x) + 0.03, 1.2, maxf(a.z, b.z) + 0.03), &"wood")
