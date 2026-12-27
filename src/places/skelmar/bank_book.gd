class_name BankBook
extends RefCounted
## The rules of Harrier & Lowe: an account nobody else can touch, one loan at a time, and a deposit box.
## TownBook keeps it on a page of its own: balance, crumbs (interest below a mark), box, has_box, and loan with left, part, due, late, missed.
## Money cannot be made by going round between them: whoever owes the bank gets no interest, and interest counts waking hours only.

const RATE := 0.01  # for 24 waking hours
const COUNTS_TO := 10000  # marks that bring interest; more is only kept safe
const LOANS: Array[int] = [1000, 2500, 5000, 10000]
const FEES := [0.10, 0.10, 0.08, 0.06]  # by friendship with Ottoline Lowe
const WEEKS := 5
const WEEK := 7
const LATE := 100  # for each week missed, five times at most
const MOST_LATE := 5
const PATIENCE := 2  # weeks missed until the bank helps itself
const LEAVES := 200  # what it leaves her then
const BOX := 200

var book: TownBook
var profile: Profile


static func of(profile_: Profile) -> BankBook:
	var made := BankBook.new()
	made.profile = profile_
	made.book = TownBook.of(profile_)
	return made


func _kept() -> Dictionary:
	return book.bank()


# ---- the account ----------------------------------------------------------------------------------------------------

func balance() -> int:
	return _kept().get("balance", 0)


func pay_in(sum: int) -> bool:
	if sum <= 0 or not profile.spend(sum):
		return false
	_kept().balance = balance() + sum
	return true


func draw(sum: int) -> bool:
	if sum <= 0 or sum > balance() or is_frozen():
		return false
	_kept().balance = balance() - sum
	profile.earn(sum)
	return true


## Hours she has been up and about. Hours slept through do not count, so that nobody grows rich in bed.
func wake(hours: float) -> void:
	if balance() == 0 or owed() > 0:
		return
	var crumbs: float = _kept().get("crumbs", 0.0) + minf(balance(), COUNTS_TO) * RATE * hours / 24.0
	_kept().balance = balance() + int(crumbs)
	_kept().grown = grown() + int(crumbs)
	_kept().crumbs = crumbs - int(crumbs)


## All the interest there has been.
func grown() -> int:
	return _kept().get("grown", 0)


# ---- the loan -------------------------------------------------------------------------------------------------------

func loan() -> Dictionary:
	return _kept().get("loan", {})


func owed() -> int:
	return loan().get("left", 0)


## What has fallen due and is not paid.
func late() -> int:
	return loan().get("late", 0)


func missed() -> int:
	return loan().get("missed", 0)


func due_in() -> int:
	return int(loan().get("due", 0)) - profile.day


func fee() -> float:
	return FEES[book.rank(&"lowe")]


func to_repay(sum: int) -> int:
	return sum + roundi(sum * fee())


func borrow(sum: int) -> bool:
	if not sum in LOANS or owed() > 0:
		return false
	var left := to_repay(sum)
	_kept().loan = {"left": left, "part": ceili(float(left) / WEEKS), "due": profile.day + WEEK, "late": 0, "missed": 0}
	profile.earn(sum)
	return true


## At the counter, from her purse: a part of it or everything.
func repay(sum: int) -> bool:
	sum = mini(sum, owed())
	if sum <= 0 or not profile.spend(sum):
		return false
	_settle(sum)
	return true


func _settle(sum: int) -> void:
	var note := loan()
	# What is paid beforehand counts for the next week.
	note.ahead = int(note.get("ahead", 0)) + maxi(sum - late(), 0)
	note.late = maxi(late() - sum, 0)
	note.left = owed() - sum
	if note.late == 0:
		note.missed = 0
	if note.left <= 0:
		_kept().loan = {}


## After two missed weeks nothing can be drawn and the box stays shut until what is late has been paid. That, and what the bank
## takes from her purse, is all that happens: nothing she owns is touched.
func is_frozen() -> bool:
	return missed() >= PATIENCE


## Asked again and again as days go by. Returns what there is to say, [what, sum] for each: &"paid", &"short", &"frozen", &"taken" or &"clear".
func collect() -> Array[Array]:
	var out: Array[Array] = []
	while owed() > 0 and due_in() <= 0:
		var note := loan()
		var part: int = mini(note.part, owed() - late())
		var ahead := mini(note.get("ahead", 0), part)
		note.ahead = int(note.get("ahead", 0)) - ahead
		note.late = late() + part - ahead
		note.due = int(note.due) + WEEK
		var sum := late()
		if sum == 0:
			continue
		if _cover():
			out.append([&"clear" if owed() == 0 else &"paid", sum])
			continue
		note.missed = missed() + 1
		note.fined = int(note.get("fined", 0)) + 1
		if note.fined <= MOST_LATE:
			note.late = late() + LATE
			note.left = owed() + LATE
		out.append([&"frozen" if is_frozen() else &"short", late()])
	if late() > 0:  # money may have come since, or the bank no longer waits for all of it
		var sum := late()
		if _cover():
			out.append([&"clear" if owed() == 0 else &"paid", sum])
		elif is_frozen() and profile.money > LEAVES:
			repay(profile.money - LEAVES)
			out.append([&"taken", sum - late()])
	return out


## Pays all that is late, if the account and her purse hold as much.
func _cover() -> bool:
	return _from_the_account() == 0 or profile.money >= late() and repay(late())


## Takes what is late from the account first. Returns what is late still.
func _from_the_account() -> int:
	var sum := mini(balance(), late())
	if sum > 0:
		_kept().balance = balance() - sum
		_settle(sum)
	return late()


# ---- the box --------------------------------------------------------------------------------------------------------

func has_box() -> bool:
	return _kept().get("has_box", false)


func rent_box() -> bool:
	if has_box() or not profile.spend(BOX):
		return false
	_kept().has_box = true
	return true


func box() -> Dictionary:
	return _kept().get_or_add("box", {})


## Moves one thing from the bag to the box, or back.
func stow(item: StringName, away: bool) -> bool:
	if not has_box() or is_frozen():
		return false
	var from := book.bag() if away else box()
	var to := box() if away else book.bag()
	if from.get(item, 0) < 1:
		return false
	from[item] -= 1
	if from[item] == 0:
		from.erase(item)
	to[item] = to.get(item, 0) + 1
	return true
