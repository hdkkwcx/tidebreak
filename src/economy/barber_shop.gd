class_name BarberShop
extends Shop
## Ostler Barbers: cuts and colours for Ines. A new look also spoils the description the constables have of her.

const CUTS := {
	"knot": ["Her own knot", "Out of the way of the propeller shaft.", 20],
	"swept": ["Swept back", "The knot, without the knot.", 40],
	"parted": ["Side parting", "Short, and holds in the wind.", 60],
	"bob": ["Harbour bob", "To the jaw, all one length.", 70],
	"long": ["Long and loose", "Pieces put in, one by one. It takes the afternoon.", 120],
	"buns": ["Two buns", "How Cass wore it at school. Say nothing.", 70],
	"buzzed": ["Clippers", "Nothing left for the salt.", 35],
}
const COLOURS := {
	&"own": ["Her own brown", Color("2a1c14"), 30],
	&"tar": ["Tar black", Color("0e0c0b"), 45],
	&"rope": ["Rope blond", Color("a37c4a"), 60],
	&"copper": ["Copper", Color("7c2f16"), 60],
	&"ash": ["Ash grey", Color("8d8a86"), 60],
	&"wine": ["Dark wine", Color("4a1320"), 75],
	&"kelp": ["Kelp green", Color("1f4a3c"), 75],
	&"deep": ["Deep water", Color("173a52"), 75],
}
const HIDES := 24.0  # hours for which a new look helps


func over() -> String:
	return "In the chair"


func title() -> String:
	return Places.title(&"barber")


## What she wears on her head now: {style, colour}.
static func now(profile: Profile) -> Dictionary:
	var kept := TownBook.of(profile).hair()
	return {"style": kept.get("style", "knot"), "colour": kept.get("colour", COLOURS[&"own"][1])}


func _price(full: int) -> int:
	return full / 2 if TownBook.of(profile).rank(&"cass") >= TownBook.FRIEND else full


func items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var worn := now(profile)
	for style: String in CUTS:
		var same: bool = worn.style == style
		out.append(_row(StringName("cut_" + style), CUTS[style][0], CUTS[style][1], _price(CUTS[style][2]), &"using" if same else &"buy", "As it is" if same else ""))
	for id: StringName in COLOURS:
		var same: bool = (worn.colour as Color).is_equal_approx(COLOURS[id][1])
		out.append(_row(StringName("dye_" + id), COLOURS[id][0], "Colour", _price(COLOURS[id][2]), &"using" if same else &"buy", "As it is" if same else ""))
	return out


static func swatch(id: StringName) -> Color:
	return COLOURS[StringName(id.trim_prefix("dye_"))][1] if id.begins_with("dye_") else Color.TRANSPARENT


## How she would look with one of the rows chosen.
func preview(id: StringName) -> Dictionary:
	var out := Wardrobe.look(Wardrobe.worn(profile))
	var worn := _after(id)
	out.hair = worn.style
	out.hair_colour = worn.colour
	return out


func _after(id: StringName) -> Dictionary:
	var worn := now(profile)
	if id.begins_with("cut_"):
		worn.style = id.trim_prefix("cut_")
	elif id.begins_with("dye_"):
		worn.colour = COLOURS[StringName(id.trim_prefix("dye_"))][1]
	return worn


func _hand_over(id: StringName, _entry: Dictionary) -> void:
	var book := TownBook.of(profile)
	var worn := _after(id)
	book.cut(worn.style, worn.colour)
	book.feel(&"new_face", HIDES * (2.0 if book.rank(&"cass") >= TownBook.CLOSE else 1.0))
	book.grow(&"cass", 1, &"cut")
	Wardrobe.hair = book.hair()
	if player:
		player.dress(Wardrobe.look(Wardrobe.worn(profile)))
