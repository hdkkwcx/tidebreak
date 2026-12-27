class_name Courts
extends TownPart
## The Law Courts of Skelmar for those who are written down in Sergeant Tamm's book: contest an entry, or work the fine off in the
## archive. The room is OldCitySites', and the story plays in it, see Town.is_story_room().

const DOOR_Z := 17.5  # the doorway, from the front of the plot
const SITS := Vector2(9.5, 16.5)

var screen := CourtScreen.new()
var table := FilingScreen.new()
var rng := RandomNumberGenerator.new()

var _wait := 0.0


func _ready() -> void:
	rng.randomize()
	screen.courts = self
	for one: Screen in [screen, table]:
		add_child(one)
		one.closed.connect(town._save)


func hearing() -> Hearing:
	return Hearing.of(game.profile)


func fit_later(rooms: Dictionary) -> void:
	if not rooms.has(&"law_courts"):
		return
	town._spot(&"law_courts", [4.6, 20.35 - DOOR_Z, 4.6, 22.0 - DOOR_Z], town._served.bind(&"law_courts", "Ask what is written about you"), screen.show_counter, 1.2)
	town._spot(&"law_courts", [0.0, 30.4 - DOOR_Z, 0.0, 33.0 - DOOR_Z], _court_words, func() -> void: screen.hear(hearing().listed()), 1.0)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 1.0
		hearing().close_paid()


func _court_words() -> Array:
	var rules := hearing()
	if town.is_busy() or rules.listed() == &"":
		return []
	var why := why_not()
	return [&"", why] if why != "" else [&"interact", "Answer the list: %s" % (Record.WORDS[rules.listed()] as String).to_lower()]


## Why there is no hearing now, or "".
func why_not() -> String:
	var hour := game.profile.hour
	if game.profile.day % 7 > 4:
		return "The court does not sit before Monday"
	if hour < SITS.x or hour >= SITS.y:
		return "The court sits from %s to %s" % [Doors.clock(SITS.x), Doors.clock(SITS.y)]
	return "One hearing a day" if town.book.done_today(&"hearing") else ""


func greeting(owed: int) -> String:
	if owed == 0:
		return "'Varga. Varga. Nothing is written about you here. People usually look happier.'"
	if game.profile.finished.has(&"open_court"):
		return "'You are the one with the register. We have a new clerk for every letter now. Yours is under V, between a vicar and a veterinary.'"
	if game.profile.finished.has(&"closed_session"):
		return "'Varga. The Registrar asked after that name this week. He did not say why. He never does.'"
	return "'Varga. Port Maren sent this over by the noon ferry. You may contest it, page by page. Registrar Vail likes things kept in order.'"


func who_sits() -> String:
	if game.profile.finished.has(&"open_court"):
		return "Magistrate Orrin sits in the middle. The Registrar's place at the table below the bench is empty, so the bench has to read for itself."
	if game.profile.finished.has(&"closed_session"):
		return "Magistrate Orrin sits in the middle. From the door behind the bench Registrar Vail reads the page out, and says your name as one says the name of a stain."
	return "Magistrate Orrin sits in the middle. From the door behind the bench Registrar Vail reads the page out in a dry voice, and does not come in."


# ---- the archive ----------------------------------------------------------------------------------------------------

func goes_left() -> int:
	return maxi(Filing.GOES - town.book.times_today(&"filing"), 0)


func go_filing() -> void:
	if goes_left() == 0 or Record.owed(town.book) == 0:
		return
	town.book.mark_today(&"filing")
	await screen.leave()
	table.begin(Filing.make(rng))
	await table.finished
	screen.show_counter(paid_off(table.filing))


## Takes an hour's filing off the fine. Returns what the clerk says to it.
func paid_off(done: Filing) -> String:
	var off := mini(done.worked_off(), Record.owed(town.book))
	town.book.add(&"owed", -off)
	town.book.add(&"filed", done.right)
	AudioDirector.play_ui(&"ui_spend" if off > 0 else &"ui_error")
	if off == 0:
		return "'We found the wall in Tarn Street under 'poultry'. I shall write down that you came.'"
	return "'%d in their places%s. That is %d marks off. %s'" % [done.right, "" if done.wrong == 0 else ", %d somewhere else" % done.wrong, off, "There is always more." if Record.owed(town.book) > 0 else "And that was the last of it. The page is clean."]
