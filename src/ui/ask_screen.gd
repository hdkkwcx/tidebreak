class_name AskScreen
extends SheetScreen
## Something happens and she can answer it in one of a few ways. An answer is {words, right, live, act}: act returns what
## comes of it, which is shown until she goes on.

signal settled


func put_to_her(title: String, over: String, text: String, answers: Array) -> void:
	set_hints([[&"ui_accept", "Choose"], [&"ui_cancel", "Leave it"]])
	if not visible:
		open()
	page(title, over)
	words(text, 25, UiStyle.INK)
	gap(10)
	var first: Button
	for one: Dictionary in answers:
		var row := ShopRow.new()
		row.entry = {"id": &"", "title": one.words, "detail": one.get("detail", ""), "price": 0, "state": &"owned" if one.get("live", true) else &"none", "why": one.get("right", "")}
		row.pressed.connect(_choose.bind(title, over, one))
		column.add_child(row)
		first = first if first else row
	gap(6)
	button("Leave it", leave, 25)
	first.grab_focus()


func _choose(title: String, over: String, one: Dictionary) -> void:
	if not one.get("live", true):
		AudioDirector.play_ui(&"ui_error")
		return
	AudioDirector.play_ui(&"ui_confirm")
	var next: String = one.act.call()
	if next == "":  # asked again by whoever asked
		return
	page(title, over)
	words(next, 25, UiStyle.INK)
	gap(10)
	button("Go on", _go_on, 25).grab_focus()


func _go_on() -> void:
	await leave()
	settled.emit()
