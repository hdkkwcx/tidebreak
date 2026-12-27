class_name Goods
extends RefCounted
## Things that fit in Ines's bag. `heals` makes something food; anything can be given away.

const ALL := {
	&"bun": {"title": "Harbour bun", "detail": "Steamed, with smoked fish. Good cold, better warm.", "heals": 35.0},
	&"tin_ferry": {"title": "Tin ferry", "detail": "Wind it up and it goes in circles. So does the real one."},
	&"glass_float": {"title": "Glass float", "detail": "Green, the size of a fist, with a bubble in it."},
	&"token": {"title": "Old brass token", "detail": "From the arcade's first year. No machine takes it any more."},
	&"postcard": {"title": "Hand-tinted postcard", "detail": "Keel Street in 1931. Somebody has coloured the sea far too blue."},
}
const MOST_BUNS := 3


static func title(id: StringName) -> String:
	return ALL[id].title if ALL.has(id) else String(id).capitalize()


static func is_food(id: StringName) -> bool:
	return ALL.has(id) and ALL[id].has("heals")
