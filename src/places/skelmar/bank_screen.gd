class_name BankScreen
extends SheetScreen
## What Miss Lowe sets down in writing: the account, a loan, and the box with its lid open.

const SUMS: Array[int] = [100, 500, 1000, 5000]

var bank: Bank

var _said := ""


func _init() -> void:
	super()
	set_width(760)
	hides_hud = false
	_shade.color = Color(UiStyle.DEEP, 0.2)


func show_page(which: StringName) -> void:
	_said = ""
	open()
	match which:
		&"account": _account()
		&"loan": _loan()
		&"box": _box()


func _over() -> String:
	return "Harrier & Lowe"


func _foot(focus: Array[Button], at: int) -> void:
	gap(6)
	if _said != "":
		words(_said, 23, UiStyle.TEAL)
	var leaving := button("Leave", leave, 25)
	(focus[clampi(at, 0, focus.size() - 1)] if not focus.is_empty() else leaving).grab_focus()


func _line(title: String, detail: String, right: String, act: Callable, live := true) -> ShopRow:
	var row := ShopRow.new()
	row.entry = {"id": &"", "title": title, "detail": detail, "price": 0, "state": &"owned" if live else &"none", "why": right}
	row.pressed.connect(func() -> void:
		if live:
			act.call()
		else:
			AudioDirector.play_ui(&"ui_error"))
	column.add_child(row)
	return row


# ---- the account ----------------------------------------------------------------------------------------------------

func _account(from := 0) -> void:
	var rules := bank.rules()
	var purse := bank.game.profile.money
	page("%s marks" % UiStyle.grouped(rules.balance()), _over())
	words("One mark in a hundred for every day you are awake, on the first %s.%s Interest so far: %s." % [UiStyle.grouped(BankBook.COUNTS_TO).replace(" ", "\u00a0"), " None while you owe us." if rules.owed() > 0 else "", UiStyle.grouped(rules.grown())], 22)
	var focus: Array[Button] = []
	for side: Array in [["Pay in, from %s in your purse" % UiStyle.grouped(purse), purse, true], ["Draw", rules.balance(), false]]:
		section(side[0])
		var most: int = side[1]
		if side[2] == false and rules.is_frozen():
			words("Not while two weeks of the loan are late.", 23)
			continue
		if most == 0:
			words("Nothing.", 23)
			continue
		for sum: int in SUMS.filter(func(one: int) -> bool: return one < most) + [most]:
			var made := button("All of it, %s" % UiStyle.grouped(sum) if sum == most else UiStyle.grouped(sum), _move.bind(sum, side[2], focus.size()), 25)
			focus.append(made)
	_foot(focus, from)


func _move(sum: int, into: bool, from: int) -> void:
	var done := bank.rules().pay_in(sum) if into else bank.rules().draw(sum)
	AudioDirector.play_ui(&"coin" if done else &"ui_error")
	_said = ("%s in. She writes it down twice." if into else "%s out. She counts it without looking.") % UiStyle.grouped(sum) if done else ""
	_account(from)


# ---- the loan -------------------------------------------------------------------------------------------------------

func _loan() -> void:
	var rules := bank.rules()
	var focus: Array[Button] = []
	if rules.owed() == 0:
		page("A loan", _over())
		words("Paid back in five parts, one a week, from the account first and then from your purse. A missed week costs %d. After two, account and box stay shut, and the bank takes all above %d marks from your purse until it is made good. It never takes anything else." % [BankBook.LATE, BankBook.LEAVES], 23)
		gap(6)
		for sum in BankBook.LOANS:
			focus.append(_line("%s marks" % UiStyle.grouped(sum), "%s a week for five weeks" % UiStyle.grouped(ceili(float(rules.to_repay(sum)) / BankBook.WEEKS)), "%s back" % UiStyle.grouped(rules.to_repay(sum)), _ask.bind(sum)))
	else:
		var loan := rules.loan()
		page("%s to pay" % UiStyle.grouped(rules.owed()), _over())
		words("%s are late." % UiStyle.grouped(rules.late()) if rules.late() > 0 else "The next %s fall due in %s." % [UiStyle.grouped(mini(loan.part, rules.owed())), Bank.days(rules.due_in())], 23, UiStyle.RUST if rules.late() > 0 else UiStyle.DIM)
		gap(6)
		var purse := bank.game.profile.money
		var week := rules.late() if rules.late() > 0 else mini(loan.part, rules.owed())
		if week < rules.owed():
			focus.append(_line("Pay what is late" if rules.late() > 0 else "Pay a week beforehand", "", UiStyle.grouped(week), _repay.bind(week), purse >= week))
		focus.append(_line("Pay all of it", "Then the account brings interest again.", UiStyle.grouped(rules.owed()), _repay.bind(rules.owed()), purse >= rules.owed()))
	_foot(focus, 0)


func _ask(sum: int) -> void:
	var rules := bank.rules()
	ask("Borrow %s?" % UiStyle.grouped(sum), "%s back in five weeks, the first part seven days from now. Hours you sleep through count for this one." % UiStyle.grouped(rules.to_repay(sum)), "Sign for it", "Think again", func() -> void:
		if bank.rules().borrow(sum):
			AudioDirector.play_ui(&"ui_money")
			_said = "She blots your name. 'There. Now we both worry about you.'"
		_loan(), _loan)


func _repay(sum: int) -> void:
	var done := bank.rules().repay(sum)
	AudioDirector.play_ui(&"ui_spend" if done else &"ui_error")
	if done:
		_said = "Received with thanks." if bank.rules().owed() > 0 else "'Paid off. I shall miss our little talks.'"
		if bank.rules().owed() == 0:
			bank.town.warm(&"lowe", 3)
	_loan()


# ---- the box --------------------------------------------------------------------------------------------------------

func _box(from := 0) -> void:
	page("Box 118", _over())
	var rules := bank.rules()
	var focus: Array[Button] = []
	for side: Array in [["In the bag", rules.book.bag(), "Put in", true], ["In the box", rules.box(), "Take out", false]]:
		section(side[0])
		var any := false
		for item: StringName in side[1]:
			if not Goods.ALL.has(item) or Goods.is_kept(item):
				continue
			any = true
			var many: int = side[1][item]
			focus.append(_line("%s%s" % [Goods.title(item), " x%d" % many if many > 1 else ""], Goods.ALL[item].detail, side[2], _stow.bind(item, side[3], focus.size())))
		if not any:
			words("Nothing.", 23)
	_foot(focus, from)


func _stow(item: StringName, away: bool, from: int) -> void:
	AudioDirector.play_ui(&"cloth" if bank.rules().stow(item, away) else &"ui_error")
	_box(from)
