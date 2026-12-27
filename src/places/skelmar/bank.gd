class_name Bank
extends TownPart
## Harrier & Lowe by day: the counter with Miss Lowe, and the clockwork behind an account and a loan. BankBook has the rules.

const FLOOR := Vector3(0, MerceryHouses.STEP, 4.2)  # the doorway, from the front of the plot
const JUMP := 0.3  # hours. More than that at once was slept or waited through
const SLIPS := ["Slip 1, 'Pay to the bearer': somebody has practised one signature eleven times. The last four are good.", "Slip 2 is a shopping list. Eggs, string, eleven hundred marks.",
	"On the blotter, backwards: '...and under no circumstances tell the Registrar.' It is dated 1996.", "The pen is on a chain. The chain is longer than it was; somebody has been patient."]

var screen := BankScreen.new()

var _last := -1.0
var _wait := 0.0


func _ready() -> void:
	screen.bank = self
	add_child(screen)
	screen.closed.connect(town._save)


func rules() -> BankBook:
	return BankBook.of(game.profile)


## A spot measured from the front of the plot, as MerceryHouses draws it.
static func at(x: float, z: float, to_x: float, to_z: float) -> Array:
	return [x, z - FLOOR.z, to_x, to_z - FLOOR.z]


func fit_later(rooms: Dictionary) -> void:
	if not rooms.has(&"bank"):
		return
	var door: Transform3D = rooms[&"bank"].door
	town.doors.hang(&"bank", door, 2.7, 3.38, MerceryKit.BRONZE.darkened(0.2), Shopkeepers.HOURS[&"bank"])
	Interiors.light_up(town.doors)
	town.fixtures.add(&"", door * Vector3(0, 0, -0.9), door * Vector3(0, 0, 1.0), town.burglary.door_words.bind(&"bank"), func() -> void: pass, 1.7)
	town._spot(&"bank", at(0.0, 12.55, 0.0, 14.8), town._served.bind(&"bank", "Speak to Miss Lowe"), town._talk.bind(&"lowe"), 1.2)
	town._spot(&"bank", at(-4.6, 7.75, -4.6, 8.7), town._served.bind(&"bank", "Read what others have written"), func() -> void:
		Events.message.emit(SLIPS[town.book.add(&"bank_slips") % SLIPS.size()], 5.0))


func rows(who: StringName) -> Array:
	if who != &"lowe":
		return []
	var bank := rules()
	var out: Array = [Town._row("Your account", "No fine, bill or constable can touch it. It grows a little while you are awake.",
		"%s marks" % UiStyle.grouped(bank.balance()), _open.bind(&"account"))]
	if bank.owed() > 0:
		out.append(Town._row("Your loan", "%s this week. After two missed weeks the bank helps itself." % UiStyle.grouped(bank.late()) if bank.late() > 0 else
			"The next %s in %s." % [UiStyle.grouped(mini(bank.loan().part, bank.owed())), days(bank.due_in())], "%s owed" % UiStyle.grouped(bank.owed()), _open.bind(&"loan")))
	else:
		var refused := book_says_no()
		out.append(Town._row("Ask for a loan", "Up to 10,000, paid back over five weeks, for a fee of %d in a hundred." % roundi(bank.fee() * 100.0), refused, _open.bind(&"loan"), refused == ""))
	if bank.has_box():
		out.append(Town._row("Your deposit box", "Number 118. She sets it before you and studies the ceiling.", "Shut for now" if bank.is_frozen() else "", _open.bind(&"box"), not bank.is_frozen()))
	else:
		out.append(Town._row("Take a deposit box", "For good. Nobody ever searches it, or mentions it.", str(BankBook.BOX), _rent_box, game.profile.money >= BankBook.BOX))
	return out


static func days(count: int) -> String:
	return "a day" if count == 1 else "%d days" % count


func book_says_no() -> String:
	return "Not to you, I think" if town.book.count(&"bank_seen") > 0 else ""


func _open(which: StringName) -> String:
	(func() -> void:
		await town.talk_over()
		screen.show_page(which)).call_deferred()
	return ""


func _rent_box() -> String:
	if not rules().rent_box():
		return "The box costs two hundred. What is in it costs nothing."
	AudioDirector.play_ui(&"ui_spend")
	town.warm(&"lowe", 1)
	return "One hundred and eighteen. Here is your key, and here is mine. It wants both. I have never once looked."


# ---- what goes on by itself -----------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	pass_hours(town.book.now())
	if game.director.mission == null and not town.is_busy():
		for said in rules().collect():
			_tell(said[0], said[1])


## The clock has come to this hour. Counts what went by, unless it went by in one jump.
func pass_hours(now: float) -> void:
	var went := now - _last
	_last = now
	if went > 0.0 and went < JUMP:
		rules().wake(went)


func _tell(what: StringName, sum: int) -> void:
	var words: String = {
		&"paid": "%s marks taken for the loan. Thank you." % UiStyle.grouped(sum),
		&"clear": "The loan is paid off. Miss Lowe has drawn a line under it, with a ruler.",
		&"short": "%s marks are due for the loan and were not there. The fee for that is in it." % UiStyle.grouped(sum),
		&"frozen": "Two weeks missed. Account and box stay shut, and all above %d marks in your purse goes to the loan until %s are paid." % [BankBook.LEAVES, UiStyle.grouped(sum)],
		&"taken": "%s marks taken from your purse for the loan." % UiStyle.grouped(sum),
	}[what]
	game.hud.note("Harrier & Lowe", words)
	AudioDirector.play_ui(&"ui_notify" if what == &"clear" else &"ui_spend")
