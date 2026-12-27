class_name Wardrobe
extends Shop
## Mira Voss Clothing: outfits for Ines. The profile keeps which she owns and which she wears; the pieces are listed here.

const OUTFITS := {
	&"yard": {"title": "Yard jacket", "detail": "Her own. Oil on one cuff, tool roll across the back.", "price": 0},
	&"deck": {"title": "Deck day", "detail": "Navy sweater, faded jeans, tall boots.", "price": 180, "pattern": 0.0,
		"pieces": {"sweater": [Color("24374a")], "jeans": [Color("566a80")], "boots_tall": [Color("3a271c")]}},
	&"slipway": {"title": "Slipway", "detail": "Dungarees over a mustard tee, canvas trainers.", "price": 240, "pattern": 0.0,
		"pieces": {"dungarees": [Color("2f4a52"), Color("c0912f"), Color("9a9ea1")], "trainers": [Color("d6d3cc"), Color("c9c7c2")]}},
	&"terrace": {"title": "Terrace shirt", "detail": "Striped shirt and dark jeans, for days with no engine in them.", "price": 320, "pattern": 1.0,
		"pieces": {"shirt": [Color("a34f3d"), Color("e2ddd3"), Color("37536b")], "jeans": [Color("222c3b")], "trainers": [Color("6c3a34"), Color("c9c7c2")]}},
	&"night": {"title": "Night shift", "detail": "Hi-vis, hard hat and a bored face. The face is not included.", "price": 260, "pattern": 1.0,
		"pieces": {"workshirt": [Color("3f4248")], "worktrousers_tucked": [Color("2c2e33")], "boots_tall": [Color("1c1917")],
			"hivis": [Color("e8621c"), Color.BLACK, Color("d5d9db")], "hat_hardhat": [Color("e4ddc9")]}},
	&"lamp": {"title": "Lamp Room", "detail": "Black tee, black jeans. Suits a jazz bar, or a dark quay.", "price": 210, "pattern": 0.0,
		"pieces": {"tee": [Color("191b1f")], "jeans": [Color("17181b")], "trainers": [Color("33363c"), Color("c9c7c2")]}},
	&"swell": {"title": "Ground swell", "detail": "The yard jacket's cut in rust and cream, over jeans.", "price": 480, "pattern": 1.0,
		"pieces": {"ines_jacket": [Color("a14b2c"), Color("e2d6bd"), Color("2b3a40")], "jeans": [Color("2b2d31")], "boots_tall": [Color("1c1917")]}},
	&"cold": {"title": "Cold snap", "detail": "Oatmeal sweater, moss trousers, and a knitted hat.", "price": 290, "pattern": 0.0,
		"pieces": {"sweater": [Color("c9bfa8")], "worktrousers_tucked": [Color("3b4438")], "boots_tall": [Color("5a3b26")], "hat_beanie": [Color("3f8583")]}},
	&"round": {"title": "The round", "detail": "Hesna Dray's walking coat. Twenty-four boxes, every day, whatever the tide.", "price": 0, "pattern": 0.0, "gift": true,
		"pieces": {"ines_jacket": [Color("22344a"), Color("c2a05a"), Color("d9d2bd")], "worktrousers_tucked": [Color("3a3f45")], "boots_tall": [Color("3a271c")], "hat_cap": [Color("22344a")]}},
	&"sundry": {"title": "The Sundry jacket", "detail": "From the arcade's first year, in plum and teal. Four hundred tickets, and worth every evening.", "price": 0, "pattern": 1.0, "gift": true,
		"pieces": {"ines_jacket": [Color("4a2350"), Color("2f9a94"), Color("e0b24a")], "jeans": [Color("17181b")], "trainers": [Color("d6d3cc"), Color("c4452f")]}},
	&"oilskin": {"title": "Pilot's oilskin", "detail": "Ticket 88. Waxed every spring by somebody who never wore it.", "price": 0, "pattern": 0.0, "gift": true,
		"pieces": {"ines_jacket": [Color("b8851f"), Color("2b2f31"), Color("8c6416")], "worktrousers_tucked": [Color("2a2f33")], "boots_tall": [Color("1d1b19")], "hat_beanie": [Color("22344a")]}},
	&"field": {"title": "Field uniform", "detail": "From a rail on an island that is on no chart. It fits, which is a worry.", "price": 0, "pattern": 0.0, "gift": true,
		"pieces": {"workshirt": [Color("4c5238"), Color("3c422c"), Color("8a8460")], "worktrousers_tucked": [Color("42472f")], "boots_tall": [Color("1f1a15")], "hat_cap": [Color("454a31"), Color("2c301f")]}},
	&"rigger": {"title": "The rigger's things", "detail": "Isa Moss climbed twelve masts in these. Red, so that they could see from below where she was.", "price": 0, "pattern": 0.0, "gift": true,
		"pieces": {"ines_jacket": [Color("9c2f1e"), Color("d8cfb8"), Color("2a2c2e")], "worktrousers_tucked": [Color("34373a")], "boots_tall": [Color("2a1d14")], "hat_beanie": [Color("d8cfb8")]}},
}


## Her hair as Ostler Barbers left it: {style, colour}, or empty for her own. Set from the profile.
static var hair := {}


## Ines in an outfit. Anything unknown gives her working clothes.
static func look(id: StringName) -> Dictionary:
	var out := CharacterModel.ines()
	var outfit: Dictionary = OUTFITS.get(id, {})
	if outfit.has("pieces"):
		out.outfit = outfit.pieces
		out.pattern = outfit.pattern
	if not hair.is_empty():
		out.hair = hair.style
		out.hair_colour = hair.colour
	return out


static func worn(profile: Profile) -> StringName:
	var id := StringName(profile.outfit.get("id", &"yard"))
	return id if OUTFITS.has(id) else &"yard"


func title() -> String:
	return Places.title(&"clothes_shop")


func items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: StringName in OUTFITS:
		if OUTFITS[id].get("gift", false) and not profile.wardrobe.has(id):
			continue  # not for sale
		var state := &"buy"
		var why := ""
		if worn(profile) == id:
			state = &"using"
			why = "Wearing"
		elif id == &"yard" or profile.wardrobe.has(id):
			state = &"owned"
			why = "Put on"
		out.append(_row(id, OUTFITS[id].title, OUTFITS[id].detail, OUTFITS[id].price, state, why))
	return out


func _hand_over(id: StringName, _entry: Dictionary) -> void:
	if id != &"yard" and not profile.wardrobe.has(id):
		profile.wardrobe.append(id)
	profile.outfit = {"id": id}
	player.dress(look(id))
