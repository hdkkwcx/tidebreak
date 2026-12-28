class_name CharacterLooks
extends RefCounted
## Who walks around Port Maren: outfits per role and the lead's own look.
##
## A look is a plain Dictionary, so it can be saved or edited:
## body, head, age, tone (0 light to 1 deep), warmth (-1 to 1), hair, hair_colour, beard, brow, eyes, freckles, scale,
## face (slider name -> amount, see "sliders" in the body set's manifest),
## outfit (piece name -> Array of up to three colours), pattern (0 to 1).

const ROLES: Array[StringName] = [&"civilian", &"dockworker", &"office", &"constable", &"gang", &"shopkeeper", &"teacher"]
const PUPIL_ROLES: Array[StringName] = [&"pupil", &"pupil_sport"]  # apart from the rest, who are all adults
const CHILD_BODY := "m_slim"
const CHILD := &"child"  # only at the playground of Skelmar, and under the same protection as pupils
## Those met only where they work or play, drawn from the same wardrobe.
const TRADES: Array[StringName] = [&"nurse", &"medic", &"firefighter", &"lawyer", &"athlete", &"mourner", &"gardener", &"courier", &"loader"]

const HAIR_COLOURS: Array[Color] = [Color("17120f"), Color("231811"), Color("3a271a"), Color("553823"), Color("7a5432"), Color("a37c4a"), Color("6e2f1a")]
const GREY_HAIR: Array[Color] = [Color("8d8a86"), Color("b9b6b1"), Color("5f5c59")]
const EYES: Array[StringName] = [&"brown", &"brown", &"brown", &"brownlight", &"green", &"grey", &"blue"]

## The lead's face. Several sliders go past what passers-by can have, and random faces keep their distance from it.
const INES_FACE := {
	"length": 1.25, "jaw": 0.55, "chin": 0.55, "chin_width": 0.75, "cheekbones": 1.5, "cheeks": -1.35, "nose": 1.35, "bridge": 1.9, "nostrils": 0.35,
	"nose_tip": 0.45, "ridge": 0.7, "lips": 0.75, "mouth": 1.3, "width": -0.7, "spacing": 0.95, "lids": 0.75, "tilt": -0.75, "brow_height": 0.15,
	"brow_angle": -0.35, "brow_thickness": 0.6, "corners": 1.0, "crook": 0.7, "age": 0.22,
}
## Least distance between a random face and hers, in slider units over all sliders.
const INES_DISTANCE := 3.6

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
## Hollin Road High School: pine green and saffron.
const SCHOOL := Color("234a3e")
const SCHOOL_TRIM := Color("d39a34")
## What children wear out of school: brighter than any grown-up's.
const BRIGHT: Array[Color] = [Color("c4452f"), Color("d99a2b"), Color("3f8a5a"), Color("3a78a8"), Color("8a5a9a"), Color("d8d2c0"), Color("2f9a94")]
const KHAKI := Color("4c5238")
const UNIFORM := Color("2a3a44")
const SCRUBS: Array[Color] = [Color("3f7f86"), Color("5b86a8"), Color("dfe4e2"), Color("4a6f8f")]
const FIRE := Color("4a4238")
## Those who ride on the ambulance: its green, with a vest of lime.
const MEDIC := Color("1f4a3a")
## Two teams, and those who play for neither.
const KITS: Array[Color] = [Color("a8322a"), Color("a8322a"), Color("e8d9a0"), Color("e8d9a0"), Color("3f6f86"), Color("55585c")]
const UNIFORM_TRIM := Color("c9b98a")


static func ines() -> Dictionary:
	return {
		"body": "ines", "head": 0, "tone": 0.42, "hair": "knot", "hair_colour": Color("2a1c14"), "beard": 0.0, "brow": 1,
		"eyes": &"green", "scale": 1.0, "pattern": 1.0, "age": 35, "warmth": 0.35, "freckles": 0.8, "face": INES_FACE,
		"outfit": {
			"ines_jacket": [Color("3f8583"), Color("b9ad98"), Color("d8c79a")],
			"worktrousers_tucked": [Color("554c40")],
			"boots_tall": [Color("4a2f1f")],
			"toolroll": [Color("5b3d27"), Color("a8763a"), Color("9a9ea1")],
		},
	}


static func random(rng: RandomNumberGenerator, role: StringName, manifest: Dictionary) -> Dictionary:
	if role in PUPIL_ROLES:
		return _pupil(rng, role, manifest)
	if role == CHILD:
		return _child(rng, manifest)
	# Age, body, face and tone are drawn before the role is looked at, so no role favours any of them.
	var age := 20 + int(56.0 * pow(rng.randf(), 1.6))
	var man := rng.randf() < 0.5
	var names: Array = []
	for id: String in manifest.bodies:
		var candidate: Dictionary = manifest.bodies[id]
		if id == manifest.lead or (candidate.sex == "m") != man:
			continue
		# Bodies made for old age go to the old, who may have any other build but the most athletic.
		if candidate.age >= 60:
			if age >= 58:
				names.append_array([id, id])
		elif age < 58 or candidate.age >= 36:
			names.append(id)
	names.sort()
	var body: String = names[rng.randi() % names.size()]
	var info: Dictionary = manifest.bodies[body]
	var head := rng.randi() % int(info.heads.size())
	var look := {"body": body, "head": head, "age": age, "tone": _tone(rng, info.heads[head]), "warmth": rng.randf_range(-1.0, 1.0),
		"scale": rng.randf_range(0.945, 1.055), "pattern": 0.0, "face": _face(rng, manifest.get("sliders", {}), age)}
	look.freckles = clampf(rng.randfn(-0.35, 0.6), 0.0, 1.0) * (1.0 - look.tone)
	look.brow = rng.randi_range(1, 3) if man else rng.randi_range(0, 1)
	look.eyes = _pick(rng, EYES) if look.tone < 0.45 else _pick(rng, [&"brown", &"brown", &"brown", &"brownlight"])
	look.hair_colour = _pick(rng, GREY_HAIR) if rng.randf() < inverse_lerp(38.0, 70.0, age) else _pick(rng, HAIR_COLOURS.slice(0, 7 if look.tone < 0.35 else 3))
	look.hair = _pick(rng, info.hair)
	if look.hair in manifest.get("rare_hair", {}).get(info.sex, []) and rng.randf() < 0.65:
		look.hair = _pick(rng, info.hair)
	if man and rng.randf() < 0.18:
		look.hair = ""  # shaved
	look.beard = clampf(rng.randfn(0.25, 0.4), 0.0, 1.0) if man else 0.0
	var outfit := _outfit(rng, role, man)
	look.pattern = outfit.get("pattern", 0.0)
	outfit.erase("pattern")
	look.outfit = outfit
	# Loose hair would stick out under a hat, so it is worn up.
	var under: Array = manifest.get("hat_hair", info.hair)
	if look.hair != "" and not look.hair in under and outfit.keys().any(func(piece: String) -> bool: return piece.begins_with("hat_")):
		look.hair = _pick(rng, under.filter(func(style: String) -> bool: return style in info.hair))
	return look


## Someone of 14 to 18 in plain school clothes: a shirt or a jumper in the school's colours and long trousers for everybody.
## Marked as a pupil, which puts them under the protection of SchoolRule.
static func _pupil(rng: RandomNumberGenerator, role: StringName, manifest: Dictionary) -> Dictionary:
	var look := random(rng, &"civilian", manifest)
	var sex: String = manifest.bodies[look.body].sex
	var slight: Array = manifest.bodies.keys().filter(func(id: String) -> bool:
		return id in ["m_slim", "m_average", "f_slim"] and manifest.bodies[id].sex == sex)
	slight.sort()
	if not slight.is_empty():
		look.body = _pick(rng, slight)
		look.head = rng.randi() % int(manifest.bodies[look.body].heads.size())
	var rare: Array = manifest.get("rare_hair", {}).get(sex, [])
	var styles: Array = manifest.bodies[look.body].hair.filter(func(style: String) -> bool: return not style in rare)
	look.hair = _pick(rng, styles if not styles.is_empty() else manifest.bodies[look.body].hair)
	look.pupil = true
	look.age = rng.randi_range(14, 18)
	look.scale = lerpf(0.88, 0.96, (look.age - 14) / 4.0) * rng.randf_range(0.98, 1.02) * (1.03 if sex == "f" else 1.0)
	look.beard = 0.0
	if look.face.has("age"):
		look.face.age = 0.0
	if look.hair_colour in GREY_HAIR:
		look.hair_colour = _pick(rng, HAIR_COLOURS.slice(0, 7 if look.tone < 0.35 else 3))
	look.pattern = 0.0
	var outfit := {}
	if role == &"pupil_sport":
		outfit.sweater = [_pick(rng, [SCHOOL.lightened(0.1), SCHOOL_TRIM]), SCHOOL_TRIM, SCHOOL]  # a loose training top
	elif rng.randf() < 0.62:
		outfit.sweater = [SCHOOL.lightened(rng.randf_range(0.0, 0.06)), SCHOOL_TRIM, SCHOOL]
	else:
		outfit.shirt = [Color("dfe3e0"), Color.WHITE, SCHOOL]
	outfit.trousers = [Color("2b2e33").lightened(rng.randf_range(0.0, 0.07))]
	outfit[_pick(rng, ["shoes", "trainers"]) if role == &"pupil" else "trainers"] = [_pick(rng, LEATHER) if role == &"pupil" else _pick(rng, TRAINERS), Color("33343a")]
	look.outfit = outfit
	return look


## A child of 5 to 10, all of them on the slim straight body, in a loose jumper and long trousers. "child" (1 the youngest, 0 the
## oldest) has CharacterModel give the skeleton a child's proportions.
static func _child(rng: RandomNumberGenerator, manifest: Dictionary) -> Dictionary:
	var look := _pupil(rng, &"pupil", manifest)
	look.body = CHILD_BODY
	look.head = 0
	look.age = rng.randi_range(5, 10)
	look.child = 1.0 - (look.age - 5) / 5.0
	var tall := lerpf(1.36, 1.10, look.child) * rng.randf_range(0.97, 1.03)  # metres
	look.scale = tall / lerpf(1.78, 1.80, look.child)  # of the figure with its large head and short legs
	look.hair = _pick(rng, ["buzzed", "parted", "long", "long", "knot"])
	look.brow = 0
	var sliders: Dictionary = manifest.get("sliders", {})
	for part: Array in [["length", -1.2], ["jaw", -1.2], ["chin", -1.1], ["chin_width", -0.6], ["cheeks", 1.2], ["cheekbones", -1.0], ["nose", -1.2], ["bridge", -1.0],
			["ridge", -1.0], ["brow_thickness", -0.9], ["lids", 0.2], ["width", 0.5]]:
		if look.face.has(part[0]):
			look.face[part[0]] = clampf(part[1] + rng.randf_range(-0.2, 0.2), -sliders[part[0]][2], sliders[part[0]][2])
	var top: Color = _pick(rng, BRIGHT)
	look.outfit = {
		"sweater": [top, top.darkened(0.25), top.lightened(0.3)],
		"trousers": [_pick(rng, DENIM)],
		"trainers": [_pick(rng, TRAINERS), Color("33343a")],
	}
	return look


static func _face(rng: RandomNumberGenerator, sliders: Dictionary, age: int) -> Dictionary:
	var face := {}
	if sliders.is_empty():
		return face
	for attempt in 20:
		for slider: String in sliders:
			var spread: Array = sliders[slider]
			face[slider] = clampf(rng.randfn(spread[0], spread[1]), -spread[2], spread[2])
		if face_distance(face, INES_FACE) >= INES_DISTANCE:
			break
	face.age = smoothstep(34.0, 72.0, age) * 1.15
	return face


## How different two faces are: the length of the difference over all sliders except age.
static func face_distance(a: Dictionary, b: Dictionary) -> float:
	var total := 0.0
	for slider: String in b:
		if slider != "age":
			total += pow(float(a.get(slider, 0.0)) - float(b[slider]), 2.0)
	return sqrt(total)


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
		&"teacher":
			out[_pick(rng, ["shirt", "sweater", "suit"])] = [_pick(rng, NEUTRAL + SUITS), Color("dcdad2"), _pick(rng, SHIRTS)]
			out.trousers = [_pick(rng, SUITS)]
			out.shoes = [_pick(rng, LEATHER), Color("26272b")]
		&"constable":
			out.uniform = [Color("b8c1c2"), UNIFORM.darkened(0.45), Color("b8c1c2")]
			out.duty = [UNIFORM.darkened(0.25), Color("15181b"), UNIFORM_TRIM]
			out.pattern = 1.0
			out.trousers = [UNIFORM]
			out.dutybelt = [Color("17181a"), Color.BLACK, Color("8d9194")]
			out.boots = [Color("161514")]
			out.hat_constable_cap = [UNIFORM, UNIFORM.darkened(0.45), UNIFORM_TRIM]
		&"soldier":
			out.workshirt = [KHAKI, KHAKI.darkened(0.2), Color("8a8460")]
			out.worktrousers = [KHAKI.darkened(0.12)]
			out.boots = [Color("1f1a15")]
			out.dutybelt = [Color("2b2a20"), Color.BLACK, Color("6d6a55")]
			out[_pick(rng, ["hat_cap", "hat_cap", "hat_beanie"])] = [KHAKI.darkened(0.08), KHAKI.darkened(0.4)]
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
		&"nurse":
			var scrubs: Color = _pick(rng, SCRUBS)
			out.tee = [scrubs]
			out.trousers = [scrubs.darkened(0.08)]
			out.trainers = [Color("e4e2dc"), Color("c9c7c2")]
		&"medic":
			out.workshirt = [Color("dfe5e2"), Color("c9d0cc"), TAPE]
			out.hivis = [Color("a9c832"), Color.BLACK, TAPE]
			out.pattern = 1.0
			out.worktrousers = [MEDIC]
			out.boots = [Color("161514")]
		&"firefighter":
			out[_pick(rng, ["jacket", "workshirt", "workshirt"])] = [FIRE, FIRE.darkened(0.3), TAPE]
			out.worktrousers = [FIRE.darkened(0.1)]
			out.boots = [Color("161514")]
			if rng.randf() < 0.45:
				out.hat_hardhat = [Color("c9a227")]
		&"lawyer":
			var cloth: Color = _pick(rng, [Color("17181c"), Color("1e222b"), Color("2a2928")])
			out.suit = [cloth, Color("eceae4"), _pick(rng, [Color("d9d5ca"), Color("6d2730"), Color("26384f")])]
			out["trousers" if man or rng.randf() < 0.6 else "skirt"] = [cloth]
			out.shoes = [Color("16130f"), Color("1b1b1d")]
		&"athlete":
			out.tee = [_pick(rng, KITS)]
			out.trousers = [_pick(rng, [Color("1c1e24"), Color("23304a"), Color("3a3d42")])]
			out.trainers = [_pick(rng, TRAINERS), Color("e2e0da")]
			if rng.randf() < 0.12:
				out.hat_cap = [_pick(rng, NEUTRAL), Color("1f1d1d")]
		&"mourner":
			out[_pick(rng, ["suit", "jacket", "sweater"])] = [_pick(rng, [Color("17171a"), Color("232328"), Color("2c2a2a")]), Color("d5d3cd"), Color("1a1a1c")]
			out[_pick(rng, ["trousers", "skirt_long"]) if not man else "trousers"] = [Color("1b1b1e")]
			out.shoes = [Color("16130f"), Color("1b1b1d")]
		&"courier":
			out[_pick(rng, ["workshirt", "sweater"])] = [Color("5a2f4a"), Color("d8d2c2"), Color("d9a520")]
			out.worktrousers = [Color("2e2c30")]
			out.boots = [_pick(rng, LEATHER)]
			if rng.randf() < 0.5:
				out.hat_cap = [Color("5a2f4a"), Color("33202c")]
		&"loader":
			out.workshirt = [Color("3b4a42"), Color("2c3832"), TAPE]
			out.hivis = [Color("e07a1c"), Color.BLACK, TAPE]
			out.pattern = 1.0
			out.worktrousers = [Color("35423b")]
			out.boots = [Color("1f1a15")]
			if rng.randf() < 0.5:
				out[_pick(rng, ["hat_beanie", "hat_cap"])] = [Color("35423b"), Color("25302a")]
		&"gardener":
			out.dungarees = [Color("3f5237"), _pick(rng, SHIRTS), Color("9a9ea1")]
			out.boots = [_pick(rng, LEATHER)]
			if rng.randf() < 0.6:
				out.hat_cap = [Color("3f5237"), Color("2b3726")]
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
