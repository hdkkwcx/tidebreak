class_name ShopScreen
extends SheetScreen
## The price list of whichever shop Ines is in, with the thing itself turning beside it.

const WIDTH := 800.0

var shop: Shop

var _show := Showcase.new()
var _foot := Control.new()
var _group := &""  # the garage page being shown: "", paint, tyres, tuning or kept
var _first := &""  # the page it opened on: from there one leaves
var _shown_weapon: Weapon
var _notice := ""
var _notice_left := 0.0


func _init() -> void:
	super()
	_show.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_show.offset_left = WIDTH
	root.add_child(_show)
	root.move_child(_show, 1)
	_foot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_foot.offset_left = WIDTH
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foot.draw.connect(_draw_foot)
	root.add_child(_foot)
	hints = [[&"ui_accept", "Buy or choose"], [&"ui_cancel", "Leave"]]


func show_shop(which: Shop, on := &"") -> void:
	shop = which
	_first = on
	_group = on
	_notice_left = 0.0
	set_width(WIDTH)
	open()
	_list()


func close() -> void:
	super()
	_show.clear()


func _process(delta: float) -> void:
	if visible:
		_notice_left -= delta
		_foot.queue_redraw()


func _rows() -> Array[Dictionary]:
	var all := shop.items()
	if shop is BoatShop:
		return all.filter(func(entry: Dictionary) -> bool: return BoatShop.group_of(entry.id) == _group)
	if shop is AircraftShop:
		return all.filter(func(entry: Dictionary) -> bool: return AircraftShop.group_of(entry.id) == _group)
	if not shop is CarShop:
		return all
	return all.filter(func(entry: Dictionary) -> bool: return _group_of(entry.id) == _group)


static func _group_of(id: StringName) -> StringName:
	if CarShop.PAINTS.has(id):
		return &"paint"
	if CarShop.TYRES.has(id):
		return &"tyres"
	if Tuning.has(id):
		return &"tuning"
	return &"kept" if id.begins_with("take_") else &""


func _list(focus := &"") -> void:
	var garage := shop as CarShop
	var yard := shop as BoatShop
	var craft := shop as AircraftShop
	var over := {&"": "Boatyard" if yard else "Garage", &"paint": "Respray", &"tyres": "Tyres", &"tuning": "Engine, brakes, lamps", &"kept": "Your boats" if yard else garage.kept_title() if garage else "", &"new": "Boats for sale", &"sell": "Sell this boat?"}
	if craft:
		over = AircraftShop.PAGES
	page(shop.title(), over[_group] if garage or yard or craft else ("Arms and ammunition" if shop is ArmsShop else shop.over()), _to_group.bind(&"") if _group != _first else Callable())
	var first: Button
	if yard and _group == &"" and not yard.has_boat():
		words("Tie a boat up at the jetty for repairs or paint, or choose one here.", 23)
	if garage and _group == &"" and garage.car == null:
		words("Bring a car or a bike to the door for repairs, paint or tyres.", 23)
	if craft and craft.kept.is_empty():
		words("Room for three. Whatever flies and comes to rest on the old runway with nobody after you is yours, and is kept here.", 23)
	for entry in _rows():
		var row := ShopRow.new()
		row.entry = entry
		row.affordable = entry.price <= shop.profile.money
		if CarShop.PAINTS.has(entry.id):
			row.swatch = CarShop.PAINTS[entry.id][1]
		elif Tuning.has(entry.id):
			row.swatch = Tuning.swatch(entry.id)
		elif craft and Livery.SCHEMES.has(entry.id):
			row.swatch = Livery.paint(entry.id, craft.spec())
			row.second = Livery.band(entry.id)
		elif shop is BarberShop:
			row.swatch = BarberShop.swatch(entry.id)
		row.focus_entered.connect(_preview.bind(entry.id))
		row.pressed.connect(_buy.bind(entry.id))
		column.add_child(row)
		if first == null or entry.id == focus:
			first = row
	if garage and _group == &"":
		if garage.car and not CarShop.is_anothers(garage.car):
			if not CarSpec.ON_CALL.has(garage.car.spec.id):
				var done := Tuning.words(Tuning.of(garage.car))
				_door(&"tuning", "Engine, brakes and lamps", "As the works made it." if done == "" else done.left(1).to_upper() + done.substr(1) + ".")
			_door(&"tyres", "Tyres", CarShop.TYRES[CarShop.tyres_of(garage.car)][0] + (" worn smooth" if Tuning.is_worn(Tuning.of(garage.car), &"tyres") else " fitted"))
			_door(&"paint", "Respray", "Eight colours, any car or bike.")
		if not garage.profile.garage.is_empty():
			_door(&"kept", garage.kept_title(), "%d in the bays." % garage.profile.garage.filter(func(kept: Dictionary) -> bool: return not kept.get("out", false)).size())
	if yard and _group == &"":
		if not yard.kept.is_empty():
			_door(&"paint", "Respray", "Eight colours, any boat.")
		if not yard.kept.is_empty():
			_door(&"sell", "Sell it", "Teodor knows someone who pays %s marks." % UiStyle.grouped(yard.worth()))
		if yard.profile.boats.size() > 1 or yard.visitor and not yard.profile.boats.is_empty():
			_door(&"kept", "Your boats", "%d of %d places taken." % [yard.profile.boats.size(), BoatShop.ROOM])
		_door(&"new", "Boats for sale", "Four kinds, ready for the water.")
	if craft and _group == &"" and not craft.kept.is_empty():
		if craft.kept.health > 0.0:
			_door(&"paint", "Respray", "Eight schemes, any aircraft.")
			if CraftArms.fits(craft.spec()):
				_door(&"arms", "Gun and rockets", "Fitted here and nowhere else.")
		_door(&"kept", "Your aircraft", "%d of %d places taken. Choose which one stands outside." % [craft.pads.hangar.entries().size(), AcreHangar.ROOM])
		_door(&"scrap", "Give it up", "To make room.")
	gap(8)
	var leaving := button("Leave" if _group == _first else "Back", go_back, 25)
	(first if first else (column.get_child(1) as Control if column.get_child(1) is Button else leaving)).grab_focus()
	if garage:
		_show_car()
	elif yard and _group != &"new" and yard.has_boat():
		_show.show_car(yard.spec(), yard.paint())
	elif craft and not craft.kept.is_empty():
		_show_craft()


func _door(group: StringName, name: String, detail: String) -> void:
	var row := ShopRow.new()
	row.entry = {"id": group, "title": name, "detail": detail, "price": 0, "state": &"owned", "why": "Look"}
	row.pressed.connect(func() -> void:
		AudioDirector.play_ui(&"ui_confirm")
		_to_group(group))
	column.add_child(row)


func _to_group(group: StringName) -> void:
	_group = group
	_list()


func _buy(id: StringName) -> void:
	var entry := shop.item(id)
	if shop.buy(id):
		AudioDirector.play_ui(&"ui_spend" if entry.state == &"buy" else &"ui_confirm")
		_say({&"buy": "Paid %s marks" % UiStyle.grouped(entry.price), &"owned": "Done"}[entry.state])
		if id.begins_with("take_") or id.begins_with("pick_") or id.begins_with("new_") or id == &"store" or id == &"sell" or id == &"scrap" or id.begins_with("out_") or id.begins_with("arms_"):
			_group = &""
		_list(id)
	else:
		AudioDirector.play_ui(&"ui_error")
		_say("You cannot afford that" if entry.state == &"buy" else {&"using": "Already yours"}.get(entry.state, entry.why))


func _say(text: String) -> void:
	_notice = text
	_notice_left = 2.5


func _show_car() -> void:
	var garage := shop as CarShop
	if garage.car:
		_show.show_car(garage.car.spec, garage.car.paint)
	elif not garage.profile.garage.is_empty():
		_preview(&"take_0")
	else:
		_show.clear()


func _show_craft() -> void:
	var craft := shop as AircraftShop
	_show.show_craft(craft.spec(), craft.kept)
	var row := get_viewport().gui_get_focus_owner() as ShopRow
	if row:
		_preview(row.entry.id)


func _preview(id: StringName) -> void:
	if shop is AircraftShop:
		var craft := shop as AircraftShop
		if Livery.SCHEMES.has(id):
			_show.repaint(Livery.paint(id, craft.spec()), Livery.band(id))
		elif id.begins_with("out_"):
			var entry := craft.pads.hangar.entries()[int(id.trim_prefix("out_"))]
			_show.show_craft(CarSpec.named(entry.type), entry)
		return
	if shop is Wardrobe:
		_show.show_person(Wardrobe.look(id))
	elif shop is BarberShop:
		_show.show_person((shop as BarberShop).preview(id))
	elif shop is ArmsShop:
		var weapon := StringName(id.trim_prefix("ammo_"))
		_shown_weapon = null if id == &"vest" else Weapon.make(weapon)
		if _shown_weapon:
			_show.show_weapon(weapon)
		else:
			_show.show_vest()
	elif id.begins_with("new_"):
		var spec := CarSpec.named(StringName(id.trim_prefix("new_")))
		_show.show_car(spec, spec.paints[0])
	elif shop is BoatShop and id.begins_with("pick_"):
		var kept := shop.profile.boats[int(id.trim_prefix("pick_"))]
		_show.show_car(CarSpec.named(kept.type), kept.paint)
	elif CarShop.PAINTS.has(id):
		_show.repaint(CarShop.PAINTS[id][1])
	elif id.begins_with("take_"):
		var kept := shop.profile.garage[int(id.trim_prefix("take_"))]
		var spec := CarSpec.named(kept.type)
		_show.show_car(spec, kept.paint if kept.paint != Color.TRANSPARENT else spec.paints[0])


func _draw_foot() -> void:
	if shop == null:
		return
	var right := _foot.size.x - 64.0
	var x := right - UiStyle.write(_foot, UiStyle.body(), Vector2(right, 92), "marks", 24, UiStyle.DIM, 1.0) - 10.0
	UiStyle.write(_foot, UiStyle.figures(), Vector2(x, 92), UiStyle.grouped(shop.profile.money), 42, UiStyle.INK, 1.0)
	if _notice_left > 0.0:
		UiStyle.write(_foot, UiStyle.body(), Vector2(right, 130), _notice, 24, Color(UiStyle.TEAL, minf(_notice_left * 2.0, 1.0)), 1.0)
	if shop is ArmsShop and _shown_weapon:
		_draw_figures(_shown_weapon)
	var yard := shop as BoatShop
	if yard and yard.has_boat() and _group != &"new":
		UiStyle.write(_foot, UiStyle.name_face(), Vector2(56, _foot.size.y - 156), yard.spec().display_name, 46, UiStyle.INK)
		UiStyle.write(_foot, UiStyle.body(), Vector2(58, _foot.size.y - 116), "Not yours yet" if yard.visitor else yard.condition(yard.kept), 23, UiStyle.DIM)
	var craft := shop as AircraftShop
	if craft and not craft.kept.is_empty():
		UiStyle.write(_foot, UiStyle.name_face(), Vector2(56, _foot.size.y - 156), craft.spec().display_name, 46, UiStyle.INK)
		UiStyle.write(_foot, UiStyle.body(), Vector2(58, _foot.size.y - 116), craft.condition(), 23, UiStyle.DIM)
	var garage := shop as CarShop
	if garage and is_instance_valid(garage.car):
		UiStyle.write(_foot, UiStyle.name_face(), Vector2(56, _foot.size.y - 156), garage.car.spec.display_name, 46, UiStyle.INK)
		var sound := 1.0 - garage.damage_share()
		UiStyle.write(_foot, UiStyle.body(), Vector2(58, _foot.size.y - 116), "%d%% sound, %s" % [roundi(sound * 100.0), CarShop.TYRES[CarShop.tyres_of(garage.car)][0].to_lower()], 23, UiStyle.DIM)


## Harm, pace and reach on the same ten-block scale as everything else.
func _draw_figures(weapon: Weapon) -> void:
	var left := 56.0
	var y := _foot.size.y - 236.0
	UiStyle.write(_foot, UiStyle.name_face(), Vector2(left, y), weapon.title, 46, UiStyle.INK)
	var harm := weapon.damage * weapon.pellets
	var shares := [["Harm", harm / 112.0], ["Pace", 0.08 / weapon.interval], ["Reach", weapon.reach / 180.0]]
	for i in shares.size():
		var line := y + 42.0 + i * 34.0
		UiStyle.write(_foot, UiStyle.body(), Vector2(left, line), shares[i][0], 22, UiStyle.DIM)
		for block in 10:
			var filled: bool = clampf(sqrt(shares[i][1]), 0.0, 1.0) * 10.0 >= block + 0.5
			_foot.draw_rect(Rect2(left + 90 + block * 24, line - 16, 21, 16), Color(UiStyle.TEAL if filled else UiStyle.INK, 1.0 if filled else 0.14))
