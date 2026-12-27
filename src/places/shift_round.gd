class_name ShiftRound
extends RefCounted
## The rules of serving a room, without the room: guests call, say once what they want, and are pleased or not.
## Ines has to remember it. Shift puts this on the floor of the noodle bar or the Pilot's Rest.

enum State { IDLE, CALLING, WAITING }

const JOBS := {
	&"noodles": {"title": "Third Bell Noodles", "who": &"suvi", "items": [&"broth", &"red", &"buns"], "names": {&"broth": "broth", &"red": "red oil noodles", &"buns": "a plate of buns"},
		"most": 2, "brew": 5.0, "wage": 7, "patience": 42.0},
	&"bar": {"title": "The Pilot's Rest", "who": &"halina", "items": [&"bitter", &"stout", &"rum"], "names": {&"bitter": "a bitter", &"stout": "a stout", &"rum": "a rum"},
		"most": 3, "brew": 1.5, "wage": 5, "patience": 48.0},
}
const LENGTH := 150.0
const TRAY := 4
const CALL_PATIENCE := 24.0
const GRADES := [[0, "Extra pair of hands", 1.0], [3, "Regular", 1.2], [8, "Trusted with the till", 1.4], [15, "As good as the owner", 1.6]]

var job: Dictionary
var pay_rate := 1.0
var tip_rate := 1.0
var left := LENGTH
var tray: Array[StringName] = []
var guests: Array[Dictionary] = []  # state, wants, told, patience, of
var brewing: Dictionary[StringName, float] = {}  # seconds until the next helping of an item
var earned := 0
var served := 0
var lost := 0
var rng := RandomNumberGenerator.new()

var _next := 1.0


static func start(place: StringName, guest_count: int, shifts_worked: int) -> ShiftRound:
	var made := ShiftRound.new()
	made.job = JOBS[place]
	made.pay_rate = grade(shifts_worked)[2]
	made.rng.randomize()
	for i in guest_count:
		made.guests.append({"state": State.IDLE, "wants": [], "told": false, "patience": 0.0, "of": 1.0, "again": 0.0})
	for item: StringName in made.job.items:
		made.brewing[item] = 0.0
	return made


static func grade(shifts_worked: int) -> Array:
	var out: Array = GRADES[0]
	for step: Array in GRADES:
		if shifts_worked >= step[0]:
			out = step
	return out


func is_over() -> bool:
	return left <= 0.0


## Returns what happened meanwhile: ["calls", guest], ["leaves", guest] or ["ready", item].
func step(delta: float) -> Array[Array]:
	var news: Array[Array] = []
	left -= delta
	for item in brewing:
		if brewing[item] > 0.0:
			brewing[item] -= delta
			if brewing[item] <= 0.0:
				news.append(["ready", item])
	for i in guests.size():
		var guest := guests[i]
		if guest.state == State.IDLE:
			guest.again -= delta
			continue
		guest.patience -= delta
		if guest.patience <= 0.0:
			lost += 1
			_rest(guest, 14.0)
			news.append(["leaves", i])
	_next -= delta
	if _next <= 0.0 and left > 20.0:
		var free: Array = range(guests.size()).filter(func(i: int) -> bool: return guests[i].state == State.IDLE and guests[i].again <= 0.0)
		if not free.is_empty():
			var i: int = free[rng.randi() % free.size()]
			var guest := guests[i]
			guest.state = State.CALLING
			guest.told = false
			guest.patience = CALL_PATIENCE
			guest.of = CALL_PATIENCE
			guest.wants = []
			for k in rng.randi_range(1, job.most):
				guest.wants.append(job.items[rng.randi() % job.items.size()])
			_next = rng.randf_range(8.0, 13.0) * lerpf(0.75, 1.0, left / LENGTH)
			news.append(["calls", i])
	return news


## Whether there is anything to do with a guest now: "take", "serve", "again" or nothing.
func offer(i: int) -> String:
	var guest := guests[i]
	match guest.state:
		State.CALLING: return "take"
		State.WAITING: return "serve" if not tray.is_empty() else "again"
	return ""


## Takes the order. It is said once.
func take_order(i: int) -> String:
	var guest := guests[i]
	guest.state = State.WAITING
	guest.patience = job.patience
	guest.of = job.patience
	return order_text(guest.wants)


## Asking again costs a fifth of their patience.
func ask_again(i: int) -> String:
	guests[i].patience -= float(job.patience) * 0.2
	return order_text(guests[i].wants)


func order_text(wants: Array) -> String:
	var counts := {}
	for item: StringName in wants:
		counts[item] = counts.get(item, 0) + 1
	var words: Array[String] = []
	for item: StringName in counts:
		var name: String = job.names[item]
		words.append(name if counts[item] == 1 else "%s %s" % [["", "", "two", "three"][counts[item]], _plural(name)])
	return words[0] if words.size() == 1 else "%s and %s" % [", ".join(words.slice(0, -1)), words[-1]]


static func _plural(name: String) -> String:
	if name.begins_with("a plate of "):
		return "plates of " + name.trim_prefix("a plate of ")
	name = name.trim_prefix("a ")
	return name + ("s" if not name.ends_with("s") and name != "broth" else "")


func can_pick(item: StringName) -> bool:
	return tray.size() < TRAY and brewing[item] <= 0.0


func pick(item: StringName) -> bool:
	if not can_pick(item):
		return false
	tray.append(item)
	brewing[item] = job.brew
	return true


## Puts down whatever they ordered. Returns {right: how many, done, paid, tip}.
func serve(i: int) -> Dictionary:
	var guest := guests[i]
	var right := 0
	for item: StringName in tray.duplicate():
		if guest.wants.has(item):
			guest.wants.erase(item)
			tray.erase(item)
			right += 1
	var wage := roundi(right * job.wage * pay_rate)
	earned += wage
	var out := {"right": right, "done": false, "paid": wage, "tip": 0}
	if right == 0:
		guest.patience -= float(job.patience) * 0.25
	elif guest.wants.is_empty():
		var share: float = clampf(guest.patience / guest.of, 0.0, 1.0)
		out.tip = roundi((1.0 + 8.0 * share) * tip_rate)
		out.done = true
		earned += out.tip
		served += 1
		_rest(guest, rng.randf_range(10.0, 18.0))
	return out


## Tips the tray out, for when nobody wants what is on it.
func empty_tray() -> void:
	tray.clear()


func _rest(guest: Dictionary, seconds: float) -> void:
	guest.state = State.IDLE
	guest.wants = []
	guest.again = seconds
