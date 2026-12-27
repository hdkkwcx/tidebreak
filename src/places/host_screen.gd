class_name HostScreen
extends SheetScreen
## Talking to someone behind a counter: what they say, what they have, and how well they know her.
## Town gives the rows: {title, detail, right, live, act}. act returns what is said next, or "" to leave.

var who: StringName
var book: TownBook
var rows := func() -> Array: return []
var where := &""  # only if they are met somewhere else than at their counter

var _line := ""


func _init() -> void:
	super()
	set_width(760)
	hides_hud = false
	_shade.color = Color(UiStyle.DEEP, 0.2)
	hints = [[&"ui_accept", "Choose"], [&"ui_cancel", "Leave"]]


func show_host(id: StringName, words_: String) -> void:
	who = id
	_line = words_
	open()
	_fill()


func _fill(focus := 0) -> void:
	page(Townsfolk.ALL[who].name, Places.title(where if where != &"" else Townsfolk.ALL[who].place))
	var said := words(_line, 26, UiStyle.INK)
	said.custom_minimum_size.y = 118
	column.add_child(Friendship.new(book.warmth(who)))
	gap(6)
	var first: Button
	var number := 0
	for entry: Dictionary in rows.call():
		var row := ShopRow.new()
		row.entry = {"id": &"", "title": entry.title, "detail": entry.detail, "price": 0, "state": &"owned" if entry.live else &"none", "why": entry.right}
		row.pressed.connect(_choose.bind(entry, number))
		column.add_child(row)
		if first == null or number == focus:
			first = row
		number += 1
	gap(6)
	var leaving := button("Leave", leave, 25)
	(first if first else leaving).grab_focus()


func _choose(entry: Dictionary, number: int) -> void:
	if not entry.live:
		AudioDirector.play_ui(&"ui_error")
		return
	AudioDirector.play_ui(&"ui_confirm")
	var next: String = entry.act.call()
	if next == "":
		if visible:
			leave()
		return
	_line = next
	_fill(number)


## How far a friendship has come, as marks on a rope.
class Friendship extends Control:
	var _warmth := 0

	func _init(warmth: int) -> void:
		_warmth = warmth
		custom_minimum_size.y = 58

	func _draw() -> void:
		var most: int = TownBook.RANKS[-1][0]
		var long := size.x - 24.0
		draw_line(Vector2(8, 40), Vector2(8 + long, 40), Color(UiStyle.INK, 0.25), 3.0, true)
		draw_line(Vector2(8, 40), Vector2(8 + long * clampf(float(_warmth) / most, 0.0, 1.0), 40), UiStyle.TEAL, 5.0, true)
		var name := ""
		for step: Array in TownBook.RANKS:
			var at := Vector2(8 + long * step[0] / most, 40)
			var there: bool = _warmth >= step[0]
			draw_circle(at, 7.0, UiStyle.TEAL if there else UiStyle.DEEP, true, -1.0, true)
			draw_circle(at, 7.0, UiStyle.TEAL if there else Color(UiStyle.INK, 0.4), false, 2.0, true)
			if there:
				name = step[1]
		UiStyle.write(self, UiStyle.label(), Vector2(6, 20), name, 20, UiStyle.TEAL)
