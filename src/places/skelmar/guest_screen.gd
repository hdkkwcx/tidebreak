class_name GuestScreen
extends SheetScreen
## A talk with one of the guests: what is said, and what Ines may answer. A visit counts once it has been heard to the end.

var guests: Guests

var _who := &""
var _moment := 0
var _answer := ""


func _init() -> void:
	super()
	set_width(760)
	hides_hud = false
	_shade.color = Color(UiStyle.DEEP, 0.15)


func meet(who: StringName) -> void:
	_who = who
	_moment = 0
	_answer = ""
	open()
	_show()


func _show() -> void:
	var person: Dictionary = GuestWords.ALL[_who]
	page(person.name, person.over)
	var stage := guests.stage(_who)
	match guests.mood(_who):
		&"waiting": _one_line(person.waiting)
		&"tomorrow": _one_line(person.tomorrow[stage])
		_:
			var visit: Array = person.visits[stage]
			if _answer != "":
				words(_answer, 26, UiStyle.TEAL)
				gap(8)
			if _moment < visit.size():
				words(visit[_moment][0], 27, UiStyle.INK)
				gap(14)
				var first: Button
				for reply: Array in visit[_moment].slice(1):
					var made := button(reply[0], _say.bind(reply[1]), 27)
					first = first if first else made
				first.grab_focus()
			else:
				guests.finish_visit(_who)
				gap(14)
				button("Leave", leave, 25).grab_focus()


func _one_line(text: String) -> void:
	words(text, 27, UiStyle.INK)
	gap(14)
	button("Leave", leave, 25).grab_focus()


func _say(answer: String) -> void:
	_answer = answer
	_moment += 1
	_show()
