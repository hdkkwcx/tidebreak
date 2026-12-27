class_name CourtScreen
extends SheetScreen
## The enquiry counter of the Law Courts and, past the hall, a hearing: the page, what is said to it, and how it ends.

var courts: Courts

var _case: Hearing
var _said := ""


func _init() -> void:
	super()
	set_width(800)
	hides_hud = false
	_shade.color = Color(UiStyle.DEEP, 0.2)


func _line(title: String, detail: String, right: String, act: Callable, live := true) -> ShopRow:
	var row := ShopRow.new()
	row.entry = {"id": &"", "title": title, "detail": detail, "price": 0, "state": &"owned" if live else &"none", "why": right}
	row.pressed.connect(func() -> void:
		if live:
			AudioDirector.play_ui(&"ui_confirm")
			act.call()
		else:
			AudioDirector.play_ui(&"ui_error"))
	column.add_child(row)
	return row


# ---- the counter ----------------------------------------------------------------------------------------------------

func show_counter(said := "") -> void:
	_said = said
	if not visible:
		open()
	set_hints([[&"ui_accept", "Choose"], [&"ui_cancel", "Leave"]])
	page("Enquiries", "The Law Courts")
	var rules := courts.hearing()
	var owed := Record.owed(rules.book)
	words(_said if _said != "" else courts.greeting(owed), 25, UiStyle.INK)
	var first: Button
	if owed > 0:
		section("What Port Maren sent over: %s marks" % UiStyle.grouped(owed))
		words("Contest an entry before the magistrate. One hearing a day, weekdays from %s to %s." % [Doors.clock(Courts.SITS.x), Doors.clock(Courts.SITS.y)], 22)
		for what in rules.matters():
			var times := rules.open_entries(what)
			var made := _line(Record.WORDS[what] + (", %d entries" % times if times > 1 else ""), "Struck out, halved, or it stands.", "Listed" if rules.listed() == what else UiStyle.grouped(rules.worth(what)), _enter.bind(what), rules.listed() != what)
			if first == null:
				first = made
	section("The archive")
	var left := courts.goes_left()
	var filing := _line("File papers", "Twelve papers, three drawers. Each in its place takes %d marks off." % Filing.PAY, "Nothing to work off" if owed == 0 else "Done for today" if left == 0 else "%d of %d today" % [Filing.GOES - left, Filing.GOES], courts.go_filing, owed > 0 and left > 0)
	gap(6)
	button("Leave", leave, 25)
	(first if first else filing).grab_focus()


func _enter(what: StringName) -> void:
	courts.hearing().enter_in_list(what)
	show_counter("'%s. Entered. Court 1, through the arch. Stand between the tables and answer when you are called.'%s" % [Record.WORDS[what], "" if courts.why_not() == "" else " He looks at the clock. '%s.'" % courts.why_not()])


# ---- the hearing ----------------------------------------------------------------------------------------------------

func hear(what: StringName) -> void:
	_case = courts.hearing()
	_case.begin(what)
	open()
	set_hints([[&"ui_accept", "Say it"]])
	_next()


## Once it has begun it is heard to the end.
func go_back() -> void:
	if _case == null:
		super()


func _next() -> void:
	page(["The page", "What do you show?", "A last word"][_case.round_], "Court 1. %s, %s marks" % [Record.WORDS[_case.kind], UiStyle.grouped(_case.worth(_case.kind))])
	if _case.round_ == 0:
		words(courts.who_sits(), 23)
		gap(4)
		section("As the constable wrote it")
		words(_case.page(), 26, UiStyle.INK)
		section("What do you say to it?")
	else:
		words(_case.said, 26, UiStyle.INK)
		gap(8)
	var first: Button
	for choice in _case.choices():
		var made := _line(choice[1], choice[2], "" if choice[3] else "Not today", _say.bind(choice[0]), choice[3])
		if first == null and choice[3]:
			first = made
	first.grab_focus()


func _say(what: StringName) -> void:
	_case.say(what)
	if _case.round_ < 3:
		_next()
		return
	var how := _case.outcome()
	var kind := _case.kind
	var said := _case.said
	var off := _case.close()
	_case = null
	set_hints([[&"ui_accept", "Leave"]])
	page(Hearing.OUT[how], "Court 1. %s" % Record.WORDS[kind])
	words(said, 26, UiStyle.INK)
	gap(6)
	words({&"struck": "The magistrate draws one line through it. 'The page is withdrawn. You may go, Miss Varga, and take your boots with you.'",
		&"halved": "'I believe half of it. The other half you may pay, or file, or both.'", &"upheld": "'It stands. It is not a bad page. It has only met a worse argument.'"}[how], 26, UiStyle.INK)
	gap(6)
	words("%s marks off the fine. %s are left." % [UiStyle.grouped(off), UiStyle.grouped(Record.owed(courts.town.book))] if off > 0 else "Nothing comes off. The archive is always short of hands.", 24, UiStyle.TEAL)
	AudioDirector.play_ui(&"ui_notify" if off > 0 else &"ui_error")
	gap(6)
	button("Step down", leave, 27).grab_focus()
