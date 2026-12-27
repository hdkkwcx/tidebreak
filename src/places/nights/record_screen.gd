class_name RecordScreen
extends SheetScreen
## Her records, on the shelf below the player.

var shop: RecordShop


func choose(home: StringName) -> void:
	open()
	set_hints([[&"ui_accept", "Put it on"], [&"ui_cancel", "Back"]])
	page("Her records", "%d of %d" % [Records.hers(shop.town.book).size(), Records.ALL.size()])
	var first: Button
	for id in Records.hers(shop.town.book):
		var one: Dictionary = Records.ALL[id]
		var row := button("%s  ·  %s" % [one.title, one.by], _put_on.bind(home, id), 25)
		first = first if first else row
	gap(6)
	button("Leave it", leave, 25)
	first.grab_focus()


func _put_on(home: StringName, id: StringName) -> void:
	leave()
	shop.put_on(home, id)
