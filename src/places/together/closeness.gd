class_name Closeness
extends TownPart
## With two of her friends it can become more than that. It is told in talk alone, one evening at a time, needs a yes from her
## each time, and nothing in the game ever asks for it.

const EVENING := 17.0
const TALKS := {
	&"cass": [
		["Stay until the lamp is out", "I sweep at the end, and nobody ever sees me do it. You may hold the pan. ... You hold it like an engine part. I like that."],
		["Ask what Cass hears and never repeats", "People tell me whom they are in love with. Always the back of their heads, never the face. I have been wondering what the back of my own head gives away."],
		["Cut Cass's hair, for once", "Nobody has done that since my father. A mechanic! ... You were very careful. It is a little crooked on the left, and I am not going to change it."],
		["Walk along the quay together", "I know everybody we have met, and every one of them has looked at my hair and then at you. By tomorrow the whole town will know. I should have been embarrassed. I am only a little cold. ... That is better."],
		["Say it", "I was about to. I have been about to since you held the pan. Yes. Of course yes. Chin up, I want to look at you, and for once it is not about the hair."]],
	&"nadia": [
		["Stay for the credits", "Everybody leaves when the names come. My mother's is among them, very small, under 'piano'. You are the first who has sat through to the end."],
		["Watch from the box", "This is where I stand. You can see all of their faces from here. Look, now, now it comes. ... You were watching me and not them. I noticed. I notice faces, it is the whole work."],
		["Hold the torch while Nadia splices", "Closer. The film only breaks where it has been mended before, did you know that? One has to go a little further back, where it is whole, and begin there. ... Your hands are quite steady. Mine are not, tonight."],
		["Have the whole hall to yourselves", "I have run it for eleven people, and once for one man who slept. I have never run it for nobody and sat down. Row four. ... I have missed the change of reels. Let it flicker."],
		["Say it", "I had it on a title card, you know. I painted it in the spring and was too shy to show it. It says: 'And then?' You were meant to answer. ... Yes. That is what I hoped it would say."]],
}
const TOGETHER := {
	&"cass": ["Sit by the window. I have the kettle on and twenty minutes, and I am going to spend them being looked at.", "Somebody asked me today who cuts my hair. I said: a mechanic. They thought it was a joke.", "Be careful out there. I know what they say about you. I know it in eleven versions."],
	&"nadia": ["I kept row four for you. I keep it every night. Sometimes I sell the rest.", "I have put a new card between the reels. Nobody understands it but you. They clapped.", "Come up when it is dark. I like to hear you on the ladder."],
}


static func _key(who: StringName) -> StringName:
	return StringName("closer_%s" % who)


static func step_of(book: TownBook, who: StringName) -> int:
	return book.count(_key(who))


static func are_together(book: TownBook, who: StringName) -> bool:
	return step_of(book, who) >= TALKS[who].size()


## Once it has gone further with one of them, the other stays a friend.
static func is_open(book: TownBook, who: StringName) -> bool:
	if not TALKS.has(who) or book.rank(who) < TownBook.CLOSE or book.count(StringName("only_friends_%s" % who)) > 0:
		return false
	return TALKS.keys().all(func(other: StringName) -> bool: return other == who or step_of(book, other) < 3)


func rows(who: StringName) -> Array:
	var book := town.book
	if not is_open(book, who) or game.profile.hour < EVENING and game.profile.hour > 5.0:
		return []
	var today := book.done_today(StringName("closer_%s" % who))
	var step := step_of(book, who)
	if are_together(book, who):
		return [Town._row("Stay a while", "%s puts the sign on the door." % Townsfolk.ALL[who].name.get_slice(" ", 0), "Tomorrow again" if today else "", _stay.bind(who), not today)]
	var out: Array = [Town._row(TALKS[who][step][0], "There is no hurry." if step < 4 else "Or do not. It is your sentence.", "Another evening" if today else "", _go_on.bind(who), not today)]
	if step > 0:
		out.append(Town._row("Only as friends", "Say it kindly. It will be taken so.", "", _only_friends.bind(who)))
	return out


func _go_on(who: StringName) -> String:
	var book := town.book
	if book.done_today(StringName("closer_%s" % who)) or are_together(book, who):
		return ""
	var says: String = TALKS[who][step_of(book, who)][1]
	book.once_today(StringName("closer_%s" % who))
	book.add(_key(who))
	town._save()
	return says


func _stay(who: StringName) -> String:
	var book := town.book
	book.once_today(StringName("closer_%s" % who))
	return TOGETHER[who][book.add(StringName("stays_%s" % who)) % TOGETHER[who].size()]


func _only_friends(who: StringName) -> String:
	town.book.add(StringName("only_friends_%s" % who))
	town.book.add(_key(who), -step_of(town.book, who))
	town._save()
	return "Good. No, truly. I had rather know, and I had much rather keep you. Sit down, the kettle does not care either way."
