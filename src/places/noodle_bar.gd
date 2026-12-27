class_name NoodleBar
extends RefCounted
## What Third Bell Noodles serves and what it does for her. The same list is chalked on the wall.

const DISHES := {
	&"broth": {"title": "Dockside broth", "detail": "Mends 30. What the crane men have at night.", "price": 14, "heals": 30.0},
	&"red": {"title": "Red oil noodles", "detail": "Mends 45. For eight hours small wounds close further by themselves.", "price": 24, "heals": 45.0, "feels": &"warm"},
	&"special": {"title": "Third Bell special", "detail": "Mends everything, keeps her warm, and light on her feet for eight hours.", "price": 38, "heals": 100.0, "feels": &"light"},
	&"tea": {"title": "Ginger tea", "detail": "Mends 10 and clears the head after a drink.", "price": 8, "heals": 10.0},
	&"bun": {"title": "Harbour bun, to take along", "detail": "Goes into the bag. Mends 35 whenever she eats it.", "price": 16},
}
const LASTS := 8.0  # hours


static func price(id: StringName, book: TownBook) -> int:
	if book.rank(&"suvi") >= TownBook.CLOSE and id != &"bun" and not book.done_today(&"free_bowl"):
		return 0
	return roundi(DISHES[id].price * (0.8 if book.rank(&"suvi") >= TownBook.FRIEND else 1.0))


## Why a dish cannot be had now, or nothing.
static func refusal(id: StringName, book: TownBook) -> String:
	return "Bag is full" if id == &"bun" and book.has(&"bun") >= Goods.MOST_BUNS else ""


## What a dish does once it is eaten.
static func eat(id: StringName, book: TownBook, health: Health) -> void:
	var dish: Dictionary = DISHES[id]
	health.heal(dish.heals)
	if id == &"tea":
		book.forget(&"tipsy")
	elif dish.has("feels"):
		book.feel(&"warm", LASTS)
		if dish.feels == &"light":
			book.feel(&"light", LASTS)
