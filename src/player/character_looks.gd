class_name CharacterLooks
extends RefCounted
## Who walks around Port Maren: outfits per role and the lead's own look.
##
## A look is a plain Dictionary, so it can be saved or edited:
## body, head, tone (0 light to 1 deep), hair, hair_colour, beard, brow, eyes, scale,
## outfit (piece name -> Array of up to three colours), pattern (0 to 1).

const ROLES: Array[StringName] = [&"civilian", &"dockworker", &"office", &"constable", &"gang", &"shopkeeper"]

const HAIR_COLOURS: Array[Color] = [Color("17120f"), Color("231811"), Color("3a271a"), Color("553823"), Color("7a5432"), Color("a37c4a"), Color("6e2f1a")]
const GREY_HAIR: Array[Color] = [Color("8d8a86"), Color("b9b6b1"), Color("5f5c59")]
const EYES: Array[StringName] = [&"brown", &"brown", &"brown", &"brownlight", &"green", &"grey", &"blue"]

const DENIM: Array[Color] = [Color("33475f"), Color("222c3b"), Color("566a80"), Color("2b2d31")]
const NEUTRAL: Array[Color] = [Color("2c2e33"), Color("4a4640"), Color("6d6457"), Color("8a7f6c"), Color("3b4438"), Color("4b3a30"), Color("585d63")]
const SHIRTS: Array[Color] = [Color("d9d5ca"), Color("aebbc6"), Color("7e93a1"), Color("c9a58b"), Color("8c5a4c"), Color("4f6b63"), Color("c2b46f"), Color("6a4a5c"), Color("37536b"), Color("a34f3d"), Color("e2ddd3"), Color("3f4248")]
const SUITS: Array[Color] = [Color("23262d"), Color("2f3440"), Color("45433f"), Color("5a5148"), Color("35302f")]
const LEATHER: Array[Color] = [Color("1c1917"), Color("3a271c"), Color("5a3b26")]
const TRAINERS: Array[Color] = [Color("d6d3cc"), Color("33363c"), Color("6c3a34"), Color("40566b")]
const HIVIS: Array[Color] = [Color("e8621c"), Color("d3e02f")]
const TAPE := Color("d5d9db")
## The Ashworks crew mark themselves with rust and black, never with a symbol or a real colour set.
const CREW: Array[Color] = [Color("8a3b22"), Color("1f1d1d"), Color("5e2c1f")]
const UNIFORM := Color("2a3a44")
const UNIFORM_TRIM := Color("c9b98a")


static func ines() -> Dictionary:
	return {
		"body": "ines", "head": 0, "tone": 0.42, "hair": "knot", "hair_colour": Color("2a1c14"), "beard": 0.0, "brow": 1,
		"eyes": &"brownlight", "scale": 1.0, "pattern": 1.0,
		"outfit": {
			"ines_jacket": [Color("3f8583"), Color("b9ad98"), Color("d8c79a")],
			"worktrousers_tucked": [Color("554c40")],
			"boots_tall": [Color("4a2f1f")],
			"toolroll": [Color("5b3d27"), Color("a8763a"), Color("9a9ea1")],
		},
	}


static func random(rng: RandomNumberGenerator, role: StringName, bodies: Dictionary, lead: String) -> Dictionary:
	var names: Array = []
	for id: String in bodies:
		if id != lead:
			names.append(id)
	names.sort()
	# Body, origin and tone are drawn before the role is looked at, so no role favours any of them.
	var body: String = names[rng.randi() % names.size()]
	var info: Dictionary = bodies[body]
	var man: bool = info.sex == "m"
	var age: int = info.age
	var head := rng.randi() % int(info.heads.size())
	var look := {"body": body, "head": head, "tone": _tone(rng, info.heads[head]), "scale": rng.randf_range(0.97, 1.03), "pattern": 0.0}
	look.brow = rng.randi_range(1, 3) if man else rng.randi_range(0, 1)
	look.eyes = _pick(rng, EYES) if look.tone < 0.5 else &"brown"
	look.hair_colour = _pick(rng, GREY_HAIR) if rng.randf() < inverse_lerp(38.0, 74.0, age) else _pick(rng, HAIR_COLOURS.slice(0, 7 if look.tone < 0.35 else 3))
	look.hair = _pick(rng, info.hair)
	if man and rng.randf() < 0.18:
		look.hair = ""  # shaved
	look.beard = clampf(rng.randfn(0.25, 0.4), 0.0, 1.0) if man else 0.0
	var outfit := _outfit(rng, role, man)
	look.pattern = outfit.get("pattern", 0.0)
	outfit.erase("pattern")
	look.outfit = outfit
	return look


static func _outfit(rng: RandomNumberGenerator, role: StringName, man: bool) -> Dictionary:
	var out := {}
	match role:
		&"dockworker":
			if rng.randf() < 0.35:
				out.dungarees = [_pick(rng, DENIM), _pick(rng, SHIRTS), Color("9a9ea1")]
			else:
				out[_pick(rng, ["workshirt", "sweater", "tee"])] = [_pick(rng, SHIRTS + NEUTRAL)]
				out.worktrousers = [_pick(rng, NEUTRAL)]
			if rng.randf() < 0.7:
				out.hivis = [_pick(rng, HIVIS), Color.BLACK, TAPE]
				out.pattern = 1.0
			out.boots = [_pick(rng, LEATHER)]
			if rng.randf() < 0.6:
				out.hat_hardhat = [_pick(rng, [Color("e4ddc9"), Color("d9a520"), Color("2f6c8a")])]
			elif rng.randf() < 0.5:
				out.hat_beanie = [_pick(rng, NEUTRAL)]
		&"office":
			if rng.randf() < 0.6:
				var cloth: Color = _pick(rng, SUITS)
				out.suit = [cloth, _pick(rng, [Color("e8e6e0"), Color("c8d3dc")]), _pick(rng, SHIRTS)]
				out.trousers = [cloth]
			else:
				out.shirt = [_pick(rng, SHIRTS.slice(0, 4)), Color.WHITE, _pick(rng, SHIRTS)]
				out.pattern = float(rng.randf() < 0.4)
				out.trousers = [_pick(rng, SUITS)]
			if not man and rng.randf() < 0.5:
				out.skirt = out.trousers
				out.erase("trousers")
			out.shoes = [_pick(rng, LEATHER), Color("26272b")]
		&"constable":
			out.shirt = [Color("b8c1c2"), Color.WHITE, Color("b8c1c2")]
			out.duty = [UNIFORM.darkened(0.25), Color("15181b"), UNIFORM_TRIM]
			out.pattern = 1.0
			out.trousers = [UNIFORM]
			out.dutybelt = [Color("17181a"), Color.BLACK, Color("8d9194")]
			out.boots = [Color("161514")]
			out.hat_constable_cap = [UNIFORM, UNIFORM.darkened(0.45), UNIFORM_TRIM]
		&"gang":
			var mark: Color = _pick(rng, CREW)
			if rng.randf() < 0.6:
				out.jacket = [_pick(rng, [Color("24211f"), Color("3d342c"), mark]), mark, Color("cfc6b4")]
			else:
				out[_pick(rng, ["sweater", "tee", "workshirt"])] = [mark]
			out[_pick(rng, ["jeans", "worktrousers"])] = [_pick(rng, [Color("23252a"), Color("35312c"), Color("2f3b4a")])]
			out[_pick(rng, ["boots", "trainers"])] = [Color("1c1917"), Color("2a2a2c")]
			if rng.randf() < 0.45:
				out[_pick(rng, ["hat_beanie", "hat_cap"])] = [_pick(rng, CREW), Color("1f1d1d")]
		&"shopkeeper":
			if rng.randf() < 0.3:
				out.dungarees = [_pick(rng, NEUTRAL + DENIM), _pick(rng, SHIRTS), Color("9a9ea1")]
			else:
				out[_pick(rng, ["shirt", "sweater"])] = [_pick(rng, SHIRTS), Color.WHITE, _pick(rng, SHIRTS)]
				out.pattern = float(rng.randf() < 0.5)
				out[_pick(rng, ["trousers", "jeans"])] = [_pick(rng, NEUTRAL)]
			out[_pick(rng, ["shoes", "trainers"])] = [_pick(rng, LEATHER), Color("33343a")]
		_:
			out[_pick(rng, ["tee", "shirt", "sweater", "jacket", "workshirt"])] = [_pick(rng, SHIRTS + NEUTRAL), _pick(rng, SHIRTS), _pick(rng, SHIRTS)]
			out.pattern = float(rng.randf() < 0.45)
			if not man and rng.randf() < 0.35:
				out[_pick(rng, ["skirt", "skirt_long"])] = [_pick(rng, NEUTRAL + SHIRTS), Color.WHITE, _pick(rng, SHIRTS)]
			elif rng.randf() < 0.6:
				out.jeans = [_pick(rng, DENIM)]
			else:
				out[_pick(rng, ["trousers", "worktrousers"])] = [_pick(rng, NEUTRAL)]
			if rng.randf() < 0.55:
				out.trainers = [_pick(rng, TRAINERS), Color("c9c7c2")]
			else:
				out.shoes = [_pick(rng, LEATHER), Color("33343a")]
			if rng.randf() < 0.18:
				out[_pick(rng, ["hat_beanie", "hat_cap"])] = [_pick(rng, NEUTRAL + SHIRTS), _pick(rng, NEUTRAL)]
	return out


static func _tone(rng: RandomNumberGenerator, origin: String) -> float:
	match origin:
		"african":
			return rng.randf_range(0.62, 1.0)
		"asian":
			return rng.randf_range(0.12, 0.5)
		"caucasian":
			return rng.randf_range(0.0, 0.42)
		"any":  # one face shape carries every tone
			return rng.randf()
	return rng.randf_range(0.35, 0.75)


static func _pick(rng: RandomNumberGenerator, from: Array) -> Variant:
	return from[rng.randi() % from.size()]
