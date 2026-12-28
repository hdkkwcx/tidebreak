class_name Livery
extends RefCounted
## The schemes an aircraft can be painted in: a body colour, a second colour, and which parts wear that one. The parts are marked in the
## models (see tools/blender/build_aircraft.py); the rings round the tail always have the second colour. A scheme is kept with the
## machine as a fitting, beside its paint.

const SLOT := &"livery"
const FLANKS := 1
const NOSE := 2
const TAIL := 4
const PLAIN := &"service"  # as the field had it. Whatever has no scheme written down wears this one
const RINGS := Color(0.851, 0.839, 0.784)
## Title, what it looks like, body colour (a = flake), second colour, parts.
const SCHEMES: Dictionary[StringName, Array] = {
	PLAIN: ["Service drab", "As it left the field. Nobody looks twice, or everybody does.", Color.TRANSPARENT, RINGS, 0],
	&"lifeboat": ["Lifeboat", "White, with a red nose and tail.", Color(0.84, 0.85, 0.82, 0.1), Color(0.66, 0.09, 0.05), NOSE | TAIL],
	&"ferry": ["Ferry line", "Shoal green and a cream stripe, like the boats.", Color(0.05, 0.20, 0.21, 0.35), Color(0.86, 0.80, 0.64), FLANKS],
	&"wasp": ["Wasp", "Mustard, and black at both ends.", Color(0.78, 0.48, 0.05, 0.15), Color(0.03, 0.03, 0.035), NOSE | TAIL],
	&"regatta": ["Regatta", "Deep blue with a white stripe and a white tail.", Color(0.03, 0.09, 0.27, 0.6), Color(0.88, 0.89, 0.87), FLANKS | TAIL],
	&"surveyor": ["Surveyor", "Slate, with orange where a rescuer would look first.", Color(0.24, 0.28, 0.31, 0.5), Color(0.86, 0.30, 0.04), NOSE | FLANKS],
	&"heron": ["Night heron", "Pitch black and a thin line of brass.", Color(0.018, 0.018, 0.022, 0.4), Color(0.55, 0.38, 0.12), FLANKS],
	&"gorse": ["Gorse", "Kelp green, yellow tail. For landing in fields.", Color(0.16, 0.20, 0.06, 0.3), Color(0.86, 0.66, 0.08), TAIL],
}
const SHARE := 0.0075  # of what the machine costs new


static func of(fittings: Dictionary) -> StringName:
	var id: StringName = fittings.get(SLOT, PLAIN)
	return id if SCHEMES.has(id) else PLAIN


static func price(spec: CarSpec) -> int:
	return int(snappedf(spec.price * SHARE, 50.0))


## The body colour of a scheme on a type.
static func paint(id: StringName, spec: CarSpec) -> Color:
	var body: Color = SCHEMES[id][2]
	return spec.paints[0] if body.a <= 0.0 else body


## What the shader takes: the second colour, and the parts in sixteenths.
static func band(id: StringName) -> Color:
	return Color(SCHEMES[id][3], int(SCHEMES[id][4]) / 16.0)


## Writes a scheme into what is kept about a machine.
static func note(kept: Dictionary, id: StringName) -> void:
	kept.paint = paint(id, CarSpec.named(kept.type))
	var fittings: Dictionary = kept.get("fittings", {})
	fittings[SLOT] = id
	kept.fittings = fittings
