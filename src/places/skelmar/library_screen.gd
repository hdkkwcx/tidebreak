class_name LibraryScreen
extends SheetScreen
## The drawers of The Skelmar Reckoner: every old number Osmund lets out of the cellar, oldest first.

var library: Library


func _init() -> void:
	super()
	set_width(820)
	hides_hud = false
	_shade.color = Color(UiStyle.DEEP, 0.2)


func show_list(at := &"") -> void:
	if not visible:
		open()
	var order := LibraryPapers.in_order()
	page("Old papers", "%s. %d of %d read" % [LibraryPapers.TITLE, order.filter(library.has_read).size(), order.size()])
	var focus: Button
	for id in order:
		var one: Dictionary = LibraryPapers.ALL[id]
		var known := library.has_read(id)
		var row := ShopRow.new()
		row.entry = {"id": id, "title": one.head, "detail": "No. %s. %s" % [UiStyle.grouped(one.number), one.date], "price": 0, "state": &"owned", "why": "Read before" if known else ""}
		row.pressed.connect(func() -> void:
			AudioDirector.play_ui(&"ui_confirm")
			library.read(id, show_list.bind(id)))
		column.add_child(row)
		if id == at or focus == null and not known:
			focus = row
	gap(6)
	var leaving := button("Leave", leave, 25)
	(focus if focus else leaving).grab_focus()
