class_name HomeScreen
extends SheetScreen
## Two lists for a home: Dovecote's catalogue, where every piece shows itself in the room before it is paid for, and the
## trunk, into which things go from the bag and back.

const WIDTH := 760.0

var life: HomeLife

var _home := &""
var _slot := &""
var _eye := Camera3D.new()
var _said := ""


func _init() -> void:
	super()
	set_width(WIDTH)
	_shade.color = Color(UiStyle.DEEP, 0.0)
	_eye.fov = 62.0
	_eye.h_offset = -0.85  # the sheet covers the left of the picture
	add_child(_eye)


func close() -> void:
	if _home != &"":
		life.try_out(_home, &"", &"")
		life.game.player.visible = true
		life.game.player.rig.camera.make_current()
		_home = &""
	super()


# ---- the catalogue ---------------------------------------------------------------------------------------------------

func furnish(home: StringName) -> void:
	_home = home
	_said = ""
	open()
	set_hints([[&"ui_accept", "Choose"], [&"ui_cancel", "Back"]])
	life.game.player.visible = false
	_show_kinds()


func _show_kinds(from := &"") -> void:
	life.try_out(_home, &"", &"")
	page(Places.title(_home), "Dovecote's catalogue")
	var rules := life.homes
	var first: Button
	for kind: StringName in HomePieces.SPOTS[_home]:
		var there := StringName(rules.standing(_home).get(kind, &""))
		var row := _row(HomePieces.KINDS[kind], HomePieces.ALL[there].title if there != &"" else "Nothing yet", 0, &"owned", "Look")
		row.focus_entered.connect(_look_at.bind(kind))
		row.pressed.connect(func() -> void:
			AudioDirector.play_ui(&"ui_confirm")
			_said = ""
			_show_pieces(kind))
		if first == null or kind == from:
			first = row
	gap(6)
	var rest := rules.rest(_home)
	words("A night here does you good for %d hours." % roundi(rest) if rest > 0.0 else "A night here does you no good yet.", 22, UiStyle.TEAL)
	button("Leave", leave, 25)
	first.grab_focus()


func _show_pieces(kind: StringName, from := &"") -> void:
	_slot = kind
	page(HomePieces.KINDS[kind], Places.title(_home), _show_kinds.bind(kind))
	var rules := life.homes
	var there := StringName(rules.standing(_home).get(kind, &""))
	var first: Button
	for piece in HomePieces.of_kind(kind):
		var entry: Dictionary = HomePieces.ALL[piece]
		var hers := rules.has(_home, piece)
		if entry.get("gift", false) and not hers:
			continue
		var row := _row(entry.title, entry.detail, entry.price, &"using" if piece == there else &"owned" if hers else &"buy", "Stands there" if piece == there else "Put it there")
		if entry.has("paint") or entry.has("cloth"):
			row.swatch = entry.get("paint", entry.get("cloth"))
		elif HomePieces.LIGHTS.has(piece):
			row.swatch = HomePieces.LIGHTS[piece]
		row.focus_entered.connect(_try.bind(piece))
		row.pressed.connect(_order.bind(piece))
		if first == null or piece == from or from == &"" and piece == there:
			first = row
	gap(6)
	words("%s marks%s" % [UiStyle.grouped(life.game.profile.money), ". " + _said if _said != "" else ""], 23, UiStyle.TEAL)
	button("Back", go_back, 25)
	first.grab_focus()


func _row(title: String, detail: String, price: int, state: StringName, why: String) -> ShopRow:
	var row := ShopRow.new()
	row.entry = {"id": &"", "title": title, "detail": detail, "price": price, "state": state, "why": why}
	row.affordable = price <= life.game.profile.money
	column.add_child(row)
	return row


func _try(piece: StringName) -> void:
	life.try_out(_home, _slot, piece)
	_look_at(_slot)


func _order(piece: StringName) -> void:
	var rules := life.homes
	var price: int = HomePieces.ALL[piece].price
	if not rules.has(_home, piece):
		if not life.game.profile.spend(price):
			AudioDirector.play_ui(&"ui_error")
			_said = "You cannot afford that"
			_show_pieces(_slot, piece)
			return
		rules.give(_home, piece)
		AudioDirector.play_ui(&"ui_spend")
		_said = "Paid %s" % UiStyle.grouped(price)
	else:
		AudioDirector.play_ui(&"ui_confirm")
		_said = ""
	rules.put(_home, _slot, piece)
	_show_pieces(_slot, piece)


## Stands in the room so that a spot is well in view, never behind a wall.
func _look_at(kind: StringName) -> void:
	var room: Dictionary = life.game.map.interiors[_home]
	var half: float = room.size.x * 0.5
	var deep: float = HomeRooms.CELLAR_Z if _home == &"cottage" else float(Interiors.spec_of(_home).depth)
	var from := Vector3(0.0, 1.75, 1.0)
	var to := Vector3(0.0, 1.35, deep)
	match kind:
		&"window":
			from = Vector3(-0.4, 1.6, 5.4)
			to = Vector3(-0.4, 1.5, 0.0)
		&"wall", &"lamp":
			from = Vector3(-half + 1.9, 1.75, 2.6)
			to = Vector3(half - 1.0, 1.5, deep - 2.0)
		_:
			var spot := HomePieces.spot_of(_home, kind, half)
			to = spot * Vector3(0, 1.4 if kind == &"picture" else 0.65, -0.6)
			var far := -3.9 if not kind in [&"picture", &"rug"] else -4.4
			from = spot * Vector3(1.0, 1.75, far)
			if from.z > deep - 2.6:  # not into the cupboard at the back
				from = spot * Vector3(-1.0, 1.75, far)
				if from.z > deep - 2.6:
					from.z = deep - 2.6
			from.x = clampf(from.x, -half + 0.4, half - 0.4)
			from.z = clampf(from.z, 0.8, deep - 0.5)
	var door: Transform3D = room.door
	_eye.global_transform = Transform3D(Basis.IDENTITY, door * from).looking_at(door * to, Vector3.UP)
	_eye.make_current()


# ---- the trunk -------------------------------------------------------------------------------------------------------

func open_trunk() -> void:
	_home = &""
	AudioDirector.play_ui(&"trunk_lid")
	open()
	set_hints([[&"ui_accept", "Move"], [&"ui_cancel", "Back"]])
	_show_trunk()


func _show_trunk(from := 0) -> void:
	page("The trunk", "What is in here, nobody can take away")
	var book := life.town.book
	var rows: Array[Button] = []
	for side: Array in [["In the bag", book.bag(), "Put away", true], ["In the trunk", book.trunk(), "Take out", false]]:
		section(side[0])
		var any := false
		for item: StringName in side[1]:
			if not Goods.ALL.has(item) or Goods.is_kept(item):
				continue
			any = true
			var many: int = side[1][item]
			var row := _row("%s%s" % [Goods.title(item), " x%d" % many if many > 1 else ""], Goods.ALL[item].detail, 0, &"owned", side[2])
			row.pressed.connect(_move.bind(item, side[3], rows.size()))
			rows.append(row)
		if not any:
			words("Nothing.", 23)
	gap(6)
	var leaving := button("Close the lid", leave, 25)
	(rows[clampi(from, 0, rows.size() - 1)] if not rows.is_empty() else leaving).grab_focus()


func _move(item: StringName, away: bool, number: int) -> void:
	life.town.book.stow(item, away)
	AudioDirector.play_ui(&"cloth")
	_show_trunk(number)
