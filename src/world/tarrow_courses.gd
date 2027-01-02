class_name TarrowCourses
extends RefCounted
## Where each ship of Tarrowmouth and its two tugs are at a moment of their coming and going. By the clock alone, as TarrowTimes is.
## A ship comes in from the south-east, is swung round before the piers, goes astern to her quay and is pressed against it; the other way
## she is drawn off and leaves ahead. Everything here is in the island's own metres; pose() and tug() give the world.

const SEA := Vector2(100.0, 3500.0)  # where they come out of the haze
const HOME := Vector2(-1130.0, 1789.0)  # the tugs lie at the head of the middle pier
const WAY_DONE := 0.64  # share of TarrowTimes.WAY at which the way in ends
const CLEAR := 0.6  # metres between her side and the fenders, which stand out 0.62 from the face
const TUGS := {&"container_ship": 0, &"tanker": 0, &"liner": 2, &"grain_ship": 2}  # the first of the two that serve her
const LINE := 40.0  # of the towing hawser

## off: how far she is drawn off before she goes ahead or astern. size: length and beam. bow: where it points at the quay, in degrees as `turn`: 0 north, 90 west, 180 south, 270 east. swing: where she is turned round. via: what her tugs steer for on their way.
const FORMS := {
	&"container_ship": {"off": 15.0, "size": Vector2(200, 32), "bow": 180.0, "swing": Vector2(-1322, 1908), "in": 88.0, "out": Vector2(-1322, 1908), "via": Vector2(-1290, 1890)},
	&"liner": {"off": 15.0, "size": Vector2(210, 28), "bow": 180.0, "swing": Vector2(-985, 1908), "in": 40.0, "out": Vector2.INF, "via": Vector2(-960, 1900)},
	&"tanker": {"off": 32.0, "size": Vector2(160, 24), "bow": 270.0, "swing": Vector2(-1272, 1930), "in": 88.0, "out": Vector2.INF, "via": Vector2(-1330, 1900)},
	&"grain_ship": {"off": 15.0, "size": Vector2(150, 22), "bow": 180.0, "swing": Vector2(-1290, 1905), "in": 85.0, "out": Vector2(-1290, 1905), "via": Vector2(-1265, 1880)},
}

static var _ways: Dictionary[String, Fairway] = {}


## A curve from one place to another with the way each is passed, measured along its length.
class Fairway:
	var a: Vector2
	var b: Vector2
	var c: Vector2
	var d: Vector2
	var reach := PackedFloat64Array()  # length up to each step
	const STEPS := 96

	static func of(from: Vector2, one: Vector2, two: Vector2, to: Vector2) -> Fairway:
		var out := Fairway.new()
		out.a = from
		out.b = one
		out.c = two
		out.d = to
		out.reach.append(0.0)
		var last := from
		for i in range(1, STEPS + 1):
			var p := from.bezier_interpolate(one, two, to, float(i) / STEPS)
			out.reach.append(out.reach[-1] + p.distance_to(last))
			last = p
		return out

	func long() -> float:
		return reach[-1]

	## [place, direction] after this many metres.
	func at(metres: float) -> Array[Vector2]:
		var i := clampi(reach.bsearch(clampf(metres, 0.0, reach[-1])), 1, STEPS)
		var t := (i - 1 + inverse_lerp(reach[i - 1], reach[i], clampf(metres, 0.0, reach[-1]))) / STEPS
		return [a.bezier_interpolate(b, c, d, t), a.bezier_derivative(b, c, d, t).normalized()]


static func size_of(ship: StringName) -> Vector2:
	return FORMS[ship].size


## Where she lies, as [place, turn in radians].
static func berth(ship: StringName) -> Array:
	var entry: Dictionary = TarrowTimes.SHIPS[ship]
	var quay := Tarrow.quay(entry.quay, entry.along, -(Tarrow.FACE + CLEAR + FORMS[ship].size.y * 0.5))
	return [SkelmarMap.local(quay.origin.x, quay.origin.z), deg_to_rad(FORMS[ship].bow)]


static func _out_of(ship: StringName) -> Vector2:
	var quay := Tarrow.quay(TarrowTimes.SHIPS[ship].quay, 0.0)
	return Vector2(-quay.basis.z.x, -quay.basis.z.z)


static func _ahead(turn: float) -> Vector2:
	return Vector2(-sin(turn), -cos(turn))


static func _smooth(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


## Share of a way done when it is begun at full speed and ends at rest, `even` of the time without slowing down.
static func _slowing(t: float, even: float) -> float:
	t = clampf(t, 0.0, 1.0)
	var all := even + (1.0 - even) * 0.5
	if t <= even:
		return t / all
	var u := (t - even) / (1.0 - even)
	return (even + (1.0 - even) * (u - u * u * u + u * u * u * u * 0.5)) / all


static func _course(ship: StringName, out: bool) -> Fairway:
	var key := "%s %s" % [ship, out]
	if not _ways.has(key):
		var form: Dictionary = FORMS[ship]
		if not out:
			var end: Vector2 = form.swing
			var back := -_ahead(deg_to_rad(form.in))
			var last := end + back * 400.0
			_ways[key] = Fairway.of(SEA, SEA.lerp(last, 0.45), last, end)
		elif (form.out as Vector2).is_finite():  # from where she was swung to look east
			_ways[key] = Fairway.of(form.out, form.out + Vector2(430, 0), SEA.lerp(form.out + Vector2(430, 0), 0.5), SEA)
		else:
			var from: Vector2 = berth(ship)[0] + _out_of(ship) * float(form.off)
			var ahead := _ahead(deg_to_rad(form.bow))
			var first: Vector2 = from + ahead * (1050.0 if ship == &"tanker" else 480.0)  # the tanker has the whole mole to clear
			_ways[key] = Fairway.of(from, first, SEA.lerp(first, 0.80 if ship == &"tanker" else 0.55), SEA)
	return _ways[key]


## [place, turn in radians, how fast the screws work from -1 to 1, 1 in the haze and 0 in plain sight]. `t` from 0 to 1 over the whole manoeuvre.
static func at(ship: StringName, doing: StringName, t: float) -> Array:
	var form: Dictionary = FORMS[ship]
	var lies := berth(ship)
	var place: Vector2 = lies[0]
	var bow: float = lies[1]
	var out: Vector2 = _out_of(ship) * float(form.off)
	var off := place + out
	match doing:
		&"arriving":
			var way := _course(ship, false)
			var done := way.at(way.long() * _slowing(t / WAY_DONE, 0.30))
			var turn := atan2(-done[1].x, -done[1].y)
			# Before she has stopped the tugs begin to bring her round.
			turn = lerp_angle(turn, deg_to_rad(form.in), smoothstep(0.35, 0.5, t))
			var left := bow - deg_to_rad(form.in)
			turn += left * _smooth((t - 0.42) / 0.33)
			var p: Vector2 = done[0] + (off - form.swing) * _smooth((t - 0.66) / 0.25) - out * _smooth((t - 0.84) / 0.16)
			return [p, turn, 1.0 - smoothstep(0.2, 0.6, t), 1.0 - smoothstep(0.0, 0.07, t)]
		&"leaving":
			var way := _course(ship, true)
			if (form.out as Vector2).is_finite():
				var p: Vector2 = place + out * _smooth(t / 0.14) + (form.out - off) * _smooth((t - 0.07) / 0.28)
				var turn := bow + deg_to_rad(90.0) * _smooth((t - 0.22) / 0.26)
				var gone := (t - 0.36) / 0.64
				if gone > 0.0:
					var on := way.at(way.long() * (1.0 - _slowing(1.0 - gone, 0.35)))
					p += on[0] - way.a
					turn = lerp_angle(turn, atan2(-on[1].x, -on[1].y), smoothstep(0.0, 0.25, gone))
				return [p, turn, smoothstep(0.3, 0.6, t), smoothstep(0.93, 1.0, t)]
			var gone := (t - 0.10) / 0.90
			var on := way.at(way.long() * (1.0 - _slowing(1.0 - gone, 0.45)) if gone > 0.0 else 0.0)
			return [on[0] - out * (1.0 - _smooth(t / 0.16)), atan2(-on[1].x, -on[1].y), smoothstep(0.1, 0.5, t), smoothstep(0.93, 1.0, t)]
	return [place, bow, 0.0, 0.0]


static func world(place: Vector2, turn: float) -> Transform3D:
	var p := SkelmarMap.at(place)
	return Transform3D(Basis(Vector3.UP, turn), Vector3(p.x, 0.0, p.y))


# --- The tugs -------------------------------------------------------------------------------------------------------

## Where a tug of the pair, 0 at the bow and 1 at the stern, lies when nobody needs it.
static func tug_home(number: int) -> Array:
	return [Vector2([-1158.0, -1184.0, -1072.0, -1098.0][number], HOME.y), deg_to_rad(90.0)]  # who comes back first lies further in; the gap is for PortJobs.skiff_berth()


## Parts of the manoeuvre at which a tug [casts off from home, is with its ship, lets go, sets out for home, is there]. Below 0 and above 1 the ship lies
## at her berth. Whoever is on the far side of a ship that leaves waits until she is past.
static func tug_hours(ship: StringName, doing: StringName, aft: bool) -> Array:
	if doing == &"arriving":
		return [0.32, 0.52, 1.02, 1.02, 1.22] if aft else [0.27, 0.45, 1.0, 1.0, 1.19]
	if not (FORMS[ship].out as Vector2).is_finite():
		return [-0.27, -0.06, 0.17, 0.21, 0.44] if aft else [-0.22, -0.02, 0.17, 0.17, 0.40]
	if free_side(ship) > 0.0:
		return [-0.27, -0.06, 0.17, 0.52, 0.76] if aft else [-0.22, -0.02, 0.40, 0.58, 0.80]
	return [-0.27, -0.06, 0.17, 0.19, 0.42] if aft else [-0.22, -0.02, 0.40, 0.42, 0.66]


## Which side of her is away from the quay: 1 the right, -1 the left.
static func free_side(ship: StringName) -> float:
	var ahead := _ahead(deg_to_rad(FORMS[ship].bow))
	return signf(_out_of(ship).dot(Vector2(-ahead.y, ahead.x)))


## One of the two at its ship: [place, turn, whether the line to the ship is taut]. On the line it points away from her, and when it pushes, at her.
static func _with_ship(ship: StringName, doing: StringName, t: float, aft: bool) -> Array:
	var on := at(ship, doing, clampf(t, 0.0, 1.0))
	var size: Vector2 = FORMS[ship].size
	var free := free_side(ship)
	var ahead := _ahead(on[1]) * (-1.0 if aft else 1.0)  # towards the end it serves
	var side := Vector2(-_ahead(on[1]).y, _ahead(on[1]).x) * free
	var round := 1.0  # 0 before her bow or behind her stern, 1 beside her
	var push := 0.0
	if doing == &"arriving":
		# The one at the bow takes her round from the side away from the quay: she always turns left, so it pulls there or pushes.
		round = smoothstep(0.74, 0.86, t) if aft else smoothstep(0.42, 0.55, t)
		push = smoothstep(0.84, 0.94, t) if aft else smoothstep(0.55, 0.62, t) if free > 0.0 else smoothstep(0.76, 0.88, t)
	elif free > 0.0 and not aft and (FORMS[ship].out as Vector2).is_finite():
		push = smoothstep(0.15, 0.21, t)
	var way := ahead.rotated(ahead.angle_to(side) * round)
	var from: Vector2 = on[0] + ahead * size.x * 0.5 * lerpf(1.0, 0.62, round) + side * size.y * 0.5 * round
	var far := lerpf(LINE * (0.75 if aft else 1.0) + 12.0, 13.4, push)
	return [from + way * far, atan2(-way.x, -way.y) + PI * push, push < 0.02]


## [place, turn, taut] of a pair's tug at its work. `t` as for tug_hours().
static func tug_at(ship: StringName, doing: StringName, t: float, aft: bool) -> Array:
	var hours := tug_hours(ship, doing, aft)
	var home := tug_home(TUGS[ship] + (1 if aft else 0))
	if t <= hours[0] or t >= hours[4]:
		return home + [false]
	if t >= hours[1] and t <= hours[2]:
		return _with_ship(ship, doing, t, aft)
	var on := _with_ship(ship, doing, minf(t, hours[2]), aft)
	on[2] = false
	if hours[3] > hours[2] + 0.1:  # standing off while she goes by
		var off := _ahead(on[1]) * (1.0 if _ahead(on[1]).dot(on[0] - at(ship, doing, hours[2])[0]) > 0.0 else -1.0)
		on[0] += off * 30.0 * _smooth((t - hours[2]) / 0.1)
	if t > hours[2] and t <= hours[3]:
		return on
	var coming: bool = t < hours[1]
	var u: float = inverse_lerp(hours[0], hours[1], t) if coming else inverse_lerp(hours[4], hours[3], t)
	var over: Vector2 = FORMS[ship].via
	if ship == &"grain_ship" and aft and not coming and doing == &"arriving":
		over = Vector2(-1250, 1960)  # wide of the corner of the pier
	if coming and doing == &"arriving":
		over = Vector2(-850, 1770) if ship == &"liner" and aft else Vector2(-1120, 1880) if aft else Vector2(-1180, 1880) if ship != &"liner" else Vector2(-1060, 1870)
	if coming:  # it makes for where the ship will be, and only falls in with her at the end
		var then := _with_ship(ship, doing, hours[1], aft)
		on[0] = (then[0] as Vector2).lerp(on[0], smoothstep(0.55, 1.0, u))
	u = _even(home[0], over, on[0], u)
	var place := _between(home[0], over, on[0], u)
	var ahead := _between(home[0], over, on[0], minf(u + 0.02, 1.0)) - _between(home[0], over, on[0], maxf(u - 0.02, 0.0))
	if not coming:
		ahead = -ahead
	var turn := lerp_angle(home[1], atan2(-ahead.x, -ahead.y), smoothstep(0.02, 0.16, u))
	return [place, lerp_angle(turn, on[1], smoothstep(0.80, 1.0, u)), false]


## The part of that curve at which a tug is that goes off gently, runs at one speed and stops gently.
static func _even(home: Vector2, over: Vector2, there: Vector2, u: float) -> float:
	const SOFT := 0.15
	var share := (u * u / (2.0 * SOFT) if u < SOFT else 1.0 - SOFT - (1.0 - u) * (1.0 - u) / (2.0 * SOFT) if u > 1.0 - SOFT else u - SOFT * 0.5) / (1.0 - SOFT)
	var reach := PackedFloat64Array([0.0])
	var last := home
	for i in range(1, 17):
		var p := _between(home, over, there, i / 16.0)
		reach.append(reach[-1] + p.distance_to(last))
		last = p
	var i := clampi(reach.bsearch(share * reach[-1]), 1, 16)
	return (i - 1 + inverse_lerp(reach[i - 1], reach[i], share * reach[-1])) / 16.0


## Straight off the head of the pier first, so that it passes clear of the others that lie there.
static func _between(home: Vector2, over: Vector2, there: Vector2, u: float) -> Vector2:
	return home.bezier_interpolate(home + Vector2(0, 85), over, there, u)
