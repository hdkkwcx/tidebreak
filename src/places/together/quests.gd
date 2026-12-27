class_name Quests
extends RefCounted
## Eight small stories that go through the houses of the town. Each is a row of steps, one after another, and TownBook keeps
## how far she has come. A step is either a talk (who, row, says) or something to look at (place, at, prompt, finds).
## More that a step can have: cost in marks, hold in seconds, hours [from, until], best [machine, points to have].

## rank: the step of friendship at which somebody speaks of it. A paper in the library of Skelmar opens it to a stranger too.
const ALL := {
	&"third_chair": {"title": "The Third Chair", "rank": 2, "marks": 210, "done": "Edo Ostler is shaved on Fridays again.", "steps": [
		{"who": &"cass", "row": "Why does nobody sit in the third chair?", "goal": "Ask Cass about the third chair",
			"says": "It is my father's. Edo Ostler, every Friday for fifty years, and now eleven Fridays without him. He is well. He is only particular. Look at it, if you like. I have not dared to dust it."},
		{"place": &"barber", "at": [2.75, 3.95, 3.6, 3.95], "prompt": "Look at the third chair", "goal": "Look at the third chair at the barber's",
			"finds": "Under the cushion lies a score card from the Pilot's Rest, kept in a very careful hand. The last game was eleven weeks ago. He lost."},
		{"who": &"halina", "row": "Edo Ostler's last game", "goal": "Ask Halina about Edo's last game",
			"says": "He threw a three. Edo, a three! His right hand has begun to shake. He asked me not to say so at the shop, and now I have said it to you. That same week he sold his razor to Penrose."},
		{"who": &"penrose", "row": "A razor with a bone handle", "cost": 60, "goal": "Buy Edo's razor back from Penrose",
			"says": "Sixty marks, which is what I gave him. He held it a long while before he put it down. I did not write a name on the ticket. One develops a feeling for what will be fetched."},
		{"place": &"bar", "at": [-4.3, 2.9, -5.6, 2.9], "prompt": "Leave the razor at Edo's table", "hold": 1.2, "hours": [17.0, 4.0], "goal": "Leave the razor at Edo's table in the bar, in the evening",
			"finds": "His cap lies there beside a glass, half full. You put the razor next to it, and a line on the back of the score card: 'Fridays are still free.'"},
		{"who": &"cass", "row": "About Friday", "goal": "Go and hear how Friday went",
			"says": "He came. He put the razor on the shelf, he sat down, and he said: 'Not too short.' My hands only shook once he was out of the door. This is yours. And the chair is still his, but you may ask."}]},
	&"eleven_years": {"title": "Eleven Years at Sea", "rank": 2, "marks": 200, "done": "There are four bells at the Third Bell.", "steps": [
		{"who": &"suvi", "row": "Which ships are the bells from?", "goal": "Ask Suvi about her bells",
			"says": "The Petrel, the Corrie and the Old Hanne. Not one from the Low Marrick. Eleven years I cooked on her, and when they broke her up nobody could say where her bell went. A ship's bell does not get lost. It gets taken."},
		{"place": &"boatyard", "at": [-3.6, 6.2, -3.6, 8.0], "prompt": "Read the breakers' list", "goal": "Look for the breakers' list at the boatyard",
			"finds": "'Low Marrick, broken up. Plates and shafts by weight. Bell: to the purser, against signature.' The signature is one long wave, and below it, in capitals: HOLM."},
		{"who": &"ansel", "row": "A purser by the name of Holm", "goal": "Ask Ansel about a purser called Holm",
			"says": "He had one of my boxes, and paid eleven years ahead. That is how long he meant to wait for somebody to ask. It ran out in spring. What was in it I took to Tamm, as one should."},
		{"who": &"tamm", "row": "Something heavy out of a box", "goal": "Ask Sergeant Tamm for what was in the box",
			"says": "On the left, second shelf. 'Bell, brass, eleven kilos, smells of soup.' I wrote that myself. Sign here. No, in pencil."},
		{"who": &"suvi", "row": "Put the bell on the counter", "goal": "Take the bell to Suvi",
			"says": "Ring it. Go on. ... That is her. She was always a little flat. First bell, the water boils; second bell, the bowl is full; third bell, you eat. The fourth bell means that somebody has come home."}]},
	&"nine_years": {"title": "The Nine-Year Score", "rank": 2, "marks": 200, "done": "Pim and Moth play on Saturdays.", "steps": [
		{"who": &"pim", "row": "Who beat the nine-year score?", "goal": "Ask Pim who beat the old score",
			"says": "Four letters. MOTH. 1,620 points on a wet Tuesday, while I was changing a fuse. Nine years nobody comes near me, and I am changing a fuse. No, I never saw a face. Look at the machine if you want. I have."},
		{"place": &"arcade", "at": [-4.5, 9.3, -3.7, 10.4], "prompt": "Look behind Skerry", "goal": "Look behind the Skerry machine at the arcade",
			"finds": "Beside the plug somebody has written MOTH, a date, and 'sorry'. In green chalk, the kind that marks a collar before it goes into the drum."},
		{"who": &"wenna", "row": "Who marks with green chalk?", "goal": "Ask Wenna about the green chalk",
			"says": "We all do. But only my niece makes an M like that, with wings. Quick hands, that one. She tears tickets at the pictures on Saturdays. She used to live at the arcade, and then from one day to the next she would not go in."},
		{"who": &"nadia", "row": "Somebody called Moth", "goal": "Ask Nadia about Moth",
			"says": "She says a man's face fell so far when he saw her score that she could not go back. She plays it in her head through all four films, I can tell by the thumbs. She would play him for it, if anybody showed him it is no shame to be beaten."},
		{"who": &"pim", "row": "It is no shame to be beaten", "best": [&"skerry", 1621], "goal": "Beat Moth's 1,620 on Skerry, then talk to Pim",
			"says": "You too? Then it is not witchcraft. It is only practice, and I have been changing fuses. I have written to her: Saturday, two players, my treat. I have not been this nervous in nine years."}]},
	&"forty_one": {"title": "Forty-One", "rank": 1, "marks": 180, "done": "Hole forty-one is empty, and has a card on it: 'Taken'.", "steps": [
		{"who": &"ansel", "row": "I am asking for forty-one", "goal": "Ask Ansel about hole forty-one",
			"says": "You are... asking. For forty-one. I have waited for that sentence since I was nine years old. My grandfather locked it himself and said the key was where it belonged. I have two hundred keys. None of them does."},
		{"place": &"dovecote", "at": [-4.3, 6.4, -5.4, 6.4], "prompt": "Look into hole forty-one", "goal": "Look into hole forty-one at Dovecote's",
			"finds": "Through the slot one sees a bundle of envelopes with a ribbon round it. On the brass, scratched very small: 'O. B.'"},
		{"who": &"halina", "row": "Who was O. B.?", "goal": "Ask Halina who O. B. was",
			"says": "O. Brandt. My grandmother. She kept this house and she kept quiet. There is a small key on the nail under the mirror. It has never opened anything here, and she never let anybody take it down. Take it down."},
		{"place": &"dovecote", "at": [-4.3, 6.4, -5.4, 6.4], "prompt": "Open hole forty-one", "hold": 1.6, "goal": "Open hole forty-one",
			"finds": "Twenty-six letters, one for each year. She wrote them, and he answered each of them in the margin and never sent one back. The last is in the old island hand. You cannot read it."},
		{"who": &"maud", "row": "Can you read the old hand?", "goal": "Take the last letter to Maud",
			"says": "My mother wrote her shopping in it. She says: 'I have asked you twenty-five times.' And he has written underneath: 'Yes.' Look at the date. That was the week they carried him to the hospital. Oh, Ansel must have this."},
		{"who": &"ansel", "row": "Give Ansel the letters", "goal": "Take the letters to Ansel",
			"says": "He built a wall of two hundred holes so that he could have one. ... Halina ought to read these. I shall take them over myself. I have not set foot in the Pilot's Rest for forty years. Neither had he, it seems. Somebody has to begin."}]},
	&"neighbours_song": {"title": "The Neighbour's Song", "rank": 1, "marks": 160, "done": "On Thursdays the song comes from both balconies.", "steps": [
		{"who": &"wenna", "row": "Whose song is it?", "goal": "Ask Wenna whose song it is",
			"says": "Mine. 'Washing Day', all four verses. Bram next door says he wrote it the same summer. He is not a liar, and that is the annoying part. Joss would know. Joss knows things that are printed very small."},
		{"who": &"joss", "row": "Who wrote 'Washing Day'?", "goal": "Ask Joss who wrote 'Washing Day'",
			"says": "I have the wireless pressing. Under 'composer' somebody typed two names and then struck out both of them. It was taken down at the Pilot's Rest, on that piano. People put everything into a piano stool and forget it."},
		{"place": &"bar", "at": [-2.7, 8.95, -3.6, 9.7], "prompt": "Look in the piano stool", "goal": "Look in the piano stool at the bar",
			"finds": "One sheet, two hands. The tune in green chalk, the bass in ink, and across both of them the ring of a single cup. Neither half is a song."},
		{"place": &"laundry", "at": [-4.6, 6.5, -5.9, 6.5], "prompt": "Listen at the neighbour's wall", "hold": 2.0, "goal": "Listen at the wall in the laundry",
			"finds": "Somebody plays the bass line, alone, and stops where the tune ought to come in. He waits four bars. Then he starts again from the beginning."},
		{"who": &"wenna", "row": "He is waiting for you to come in", "goal": "Tell Wenna what you heard",
			"says": "Waiting. All these years I thought he practised to annoy me, and I played louder. ... Four bars, you say. Thursday, then. Both balconies. Leave your window open, and take this, or I shall feel I got it for nothing."}]},
	&"margins": {"title": "Drawings in the Margin", "rank": 2, "marks": 180, "done": "The boats stay in the margins.", "steps": [
		{"who": &"tamm", "row": "The boats in the arrest book", "goal": "Ask Sergeant Tamm about the little boats",
			"says": "Three hundred and eleven. I had some quiet nights, so I counted. I thought Lind was bored. Then I saw that no two of them are the same boat. The old books are on the shelf at the back. Look, and tell me I am imagining things."},
		{"place": &"police_station", "at": [-11.0, 7.4, -12.0, 7.4], "prompt": "Leaf through the old arrest books", "goal": "Look at the old arrest books at the station",
			"finds": "A boat stands beside every name that was let go before morning. Under each of them, very small, are a sail number and an hour."},
		{"who": &"penrose", "row": "A drawing of a small boat", "goal": "Show Penrose one of the boats",
			"says": "That is no doodle. That is a skerry boat with a patched foresail, and whoever drew it had it in front of them. There is an old sailing board at the ferry terminal. They wrote up everything that moved, even what did not pay."},
		{"place": &"ferry_terminal", "at": [-17.9, 11.7, -19.0, 11.7], "prompt": "Compare the numbers with the old sailing board", "goal": "Compare the numbers at the ferry terminal",
			"finds": "They fit, all of them. Each boat left within the hour, with one passenger more than had paid. She was not bored. She was seeing people home."},
		{"who": &"tamm", "row": "Three hundred and eleven passengers", "goal": "Tell Sergeant Tamm what the boats are",
			"says": "I thought it might be that. I was rather afraid it might be nothing. Well. If anybody from upstairs asks: she could not draw. This was handed in years ago, and nobody came. I write that somebody came."}]},
	&"too_green": {"title": "A Shade Too Green", "rank": 2, "marks": 420, "done": "The right stone lies in the third case.", "steps": [
		{"who": &"vesper", "row": "Is something the matter?", "goal": "Ask Vesper what is the matter",
			"says": "Do not turn round. The sea stone in the third case was my grandmother's, and since Monday it has been a shade too green. Somebody changed it while I stood here talking. I should like you to look at it as if you were looking at something else."},
		{"place": &"vesper", "at": [3.4, 4.45, 4.7, 4.45], "prompt": "Look past the green stone", "goal": "Look at the green stone at Vesper's",
			"finds": "Bottle glass, and well cut. In the velvet beside it lies a thread: wool, rust red, from the lining of a good glove."},
		{"who": &"wenna", "row": "A rust red thread", "goal": "Ask Wenna about the thread",
			"says": "The Trust's dress gloves are lined with that. One pair came on Tuesday, one glove short of a thread. The gentleman paid in chips, if you please. I had to ask Halina what they were. She says they come from the Basalt Room."},
		{"who": &"isaura", "row": "A gentleman with one bad glove", "cost": 120, "goal": "Ask Isaura at the Basalt Room, after nine in the evening",
			"says": "He put a green stone on my table and I took it for what he owed, a hundred and twenty. I never liked the weight of it. Give me the hundred and twenty, and neither of us has ever seen it. He will not be asked back."},
		{"who": &"vesper", "row": "Give Vesper the stone", "goal": "Take the stone to Vesper",
			"says": "There. You see the difference? No. Nobody does. That is what one pays me for. What you laid out comes back to you, with something on top that is not in my books. And I shall never tell you how long I have looked at that glass."}]},
	&"keeper": {"title": "Where the Keeper Went", "rank": 0, "marks": 200, "done": "The lamp gets two drops.", "steps": [
		{"place": &"lighthouse", "at": [1.35, 4.6, 2.3, 4.6], "prompt": "Read the visitors' book", "goal": "Read the visitors' book at the lighthouse",
			"finds": "Every 20th of December the same hand: 'R. A., passenger.' The last time was three winters ago. The keeper before Agda was Runa Agdasdottir, and nobody ever heard where she went."},
		{"who": &"maud", "row": "R. A., passenger", "goal": "Ask Maud about Runa's logbooks",
			"says": "She sold me her logbooks, all but the one, and wanted the film people to have them. 'Let them get the sums right,' she said. She had taken a room by the tram line. She told me she had spent forty years beside a lamp and now she liked to sit in the dark."},
		{"who": &"nadia", "row": "An old woman who liked the dark", "goal": "Ask Nadia at the cinema",
			"says": "Second row, third from the left, every Thursday until three winters ago. When the lamp in the film turned the wrong way, she said so, out loud. I have never had the heart to sell that seat again. I tell people it has opinions."},
		{"place": &"cinema", "at": [7.95, 10.2, 6.9, 10.2], "prompt": "Look under the third seat", "goal": "Look under the third seat from the left, second row, in the cinema",
			"finds": "An oil can no bigger than a thumb, and a paper: 'For whoever has the light. It turns a little slow. Two drops, not three. I did not go away. I only sat down. R. A.'"},
		{"place": &"lighthouse", "at": [1.35, 4.6, 2.3, 4.6], "prompt": "Give the lamp two drops", "hold": 2.4, "goal": "Take Runa's oil can to the lighthouse",
			"finds": "Above you, something that has complained for years stops complaining. Agda reads the paper twice and pins it up by the stairs. 'Two,' she says. 'I have been giving it three.'"}]},
}


static func _key(id: StringName) -> StringName:
	return StringName("quest_%s" % id)


## How many steps are behind her.
static func step_of(book: TownBook, id: StringName) -> int:
	return book.count(_key(id))


static func is_done(book: TownBook, id: StringName) -> bool:
	return step_of(book, id) >= ALL[id].steps.size()


static func is_begun(book: TownBook, id: StringName) -> bool:
	return step_of(book, id) > 0 and not is_done(book, id)


## What comes next, or nothing once it is over.
static func next(book: TownBook, id: StringName) -> Dictionary:
	return {} if is_done(book, id) else ALL[id].steps[step_of(book, id)]


## Whether somebody would speak of it: begun already, close enough to them, or she has read about it.
static func is_open(book: TownBook, id: StringName) -> bool:
	if is_done(book, id):
		return false
	var first: Dictionary = ALL[id].steps[0]
	return is_begun(book, id) or not first.has("who") or book.rank(first.who) >= int(ALL[id].rank) or book.count(StringName("lead_%s" % id)) > 0


## An old paper that speaks of it: from now on the first person in it answers, friend or not.
static func lead(book: TownBook, id: StringName) -> void:
	if book.count(StringName("lead_%s" % id)) == 0:
		book.add(StringName("lead_%s" % id))


static func advance(book: TownBook, id: StringName) -> void:
	if not is_done(book, id):
		book.add(_key(id))


static func place_of(step: Dictionary) -> StringName:
	return step.place if step.has("place") else Townsfolk.ALL[step.who].place


## Whether an hour lies in a step's hours, which may go past midnight.
static func suits(step: Dictionary, hour: float) -> bool:
	if not step.has("hours"):
		return true
	var from: float = step.hours[0]
	var until: float = step.hours[1]
	return hour >= from and hour < until if from < until else hour >= from or hour < until
