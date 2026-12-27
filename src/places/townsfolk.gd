class_name Townsfolk
extends RefCounted
## People who can become friends: where they stand, what they like to be given, and what they say as they come to know her.

## lines: [step of friendship needed, words]. They are told in order, one a visit, and the last few go round.
## perk: what being a friend, and a close one, brings.
const ALL := {
	&"suvi": {"name": "Suvi", "place": &"noodles", "about": "Cooked on ships for thirty years. Rings three bells for every bowl.", "likes": [&"tin_ferry", &"music_box"],
		"thanks": "It goes in circles! Just like my last captain. This stands by the till from now on.",
		"perk": ["Everything a fifth cheaper", "A bowl a day on the house"],
		"lines": [
			[0, "First bell, the water boils. Second bell, the bowl is full. Third bell, you eat. That is the whole kitchen."],
			[0, "I cooked on the Low Marrick for eleven years. In a swell you learn to fill a bowl only halfway."],
			[1, "You are the one who mends ferries. Good. Then you know that a thing which works is never finished."],
			[1, "The crane men eat red oil in the morning and broth at night. The Trust's men eat standing up and leave the noodles."],
			[2, "The bells are from three different ships. None of them sank. I asked before I bought."],
			[2, "Sit at the end by the pots. I keep that stool dry for people I like."],
			[3, "When I stop, somebody has to know when the third bell comes. You hear it before I ring it. I have watched you."],
		]},
	&"pim": {"name": "Pim", "place": &"arcade", "about": "Runs the Sundry Arcade and repairs half of it, usually the wrong half.", "likes": [&"token", &"postcard", &"music_box"],
		"thanks": "Where did you find this? No, do not tell me. I want to look for the others myself.",
		"perk": ["Machines take no coins from her", "Twice the tickets"],
		"lines": [
			[0, "Two marks a go. The machine by the door eats coins. It is not broken, it is hungry."],
			[0, "Every game in here was made on this island. My aunt wired the first ones in a boat shed."],
			[1, "In Skerry, watch the gauge and not the rocks. The rocks are the same all night. The water is not."],
			[1, "In Deadweight people drop everything in the middle. Then the middle is full."],
			[2, "The best score on Skerry was mine for nine years. I am telling you this without any feeling at all."],
			[2, "You hear a bad relay the way other people hear a wrong note. It is a bit frightening."],
			[3, "If I ever sell this place, I shall sell it to somebody who would never change the carpet."],
		]},
	&"cass": {"name": "Cass Ostler", "place": &"barber", "about": "Third Ostler to hold these scissors. Hears everything, repeats almost nothing.", "likes": [&"postcard", &"glass_float", &"comb"],
		"thanks": "Look at that. It goes in the window, where the light can get at it.",
		"perk": ["Half price in the chair", "A new look throws people off for twice as long"],
		"lines": [
			[0, "Sit. Chin down. Everybody tells me what they want, and then I look and see what they need."],
			[0, "My grandfather shaved pilots before the fog. He said they talked more when they could not see."],
			[1, "People describe you by your hair. Nobody ever told a constable about somebody's ears."],
			[1, "Salt and wind. I can cut it, but I cannot argue with it."],
			[2, "Two constables sat here yesterday describing a woman. I thought, that is last week's hair."],
			[2, "The third chair is my father's. No, he is well. He is only particular."],
			[3, "If you ever need to look like nobody at all, come in by the side of the shop and do not say a word."],
		]},
	&"halina": {"name": "Halina", "place": &"bar", "about": "Keeps the Pilot's Rest, and keeps count of who has eaten.", "likes": [&"glass_float", &"tin_ferry", &"barometer", &"pin"],
		"thanks": "One for the net on the wall. Now it has company. So do you, if you sit down.",
		"perk": ["Better tips behind her bar", "A drink an evening on the house"],
		"lines": [
			[0, "You look like somebody who has not sat down since Tuesday."],
			[1, "Pilots used to wait here for the tide. Now the tide waits for the Trust to open an office."],
			[1, "The piano was my mother's. She played it badly and often. I miss both."],
			[2, "People tell a bar what they would not tell a priest. I give worse advice, but I am open later."],
			[2, "Do not play darts against Wick for more than you can lose. He has thrown at that board since before it was round."],
			[3, "There is always a chair here that nobody asks you about. I want you to know which one it is."],
		]},
	&"vesper": {"name": "Odile Vesper", "place": &"vesper", "about": "Fourth of the name behind this glass. Can price a person from the door.", "likes": [&"sextant", &"tin_ferry"],
		"thanks": "Oh, this was made by a hand. You would be surprised how rarely I get to say that.",
		"perk": ["A tenth off everything", "First sight of what comes in, at a fifth less"],
		"lines": [
			[0, "Do not lean on the glass, please. It remembers fingers."],
			[0, "The island had gold once, for a summer. Everything since has come by sea."],
			[1, "Mechanic's hands. You could set stones, you know. It is the same patience."],
			[1, "The Trust's gentlemen buy large and ask for no receipt. I write one anyway, and keep it."],
			[2, "A lock is only a question. What matters is who has the time to answer it."],
			[3, "If I ever have to leave in a hurry, the key is with you. I decided that some while ago."],
		]},
	&"penrose": {"name": "Aurel Penrose", "place": &"penrose", "about": "Buys what others throw out, and does not ask why they are throwing it.", "likes": [&"token", &"postcard", &"umbrella"],
		"thanks": "Do you know what this is? No. Good. Then I may tell you.",
		"perk": ["Pays more for what has no papers", "Pays best of all, and sees nobody come in"],
		"lines": [
			[0, "Everything in here has belonged to somebody who was sure of keeping it."],
			[0, "My clocks are all wrong but one. The one that is right has never run."],
			[1, "I hang my pictures where they are useful. People look at ships. They never read the brass."],
			[1, "This was a chandler's until 1931. A very good chandler, for the size of his stock. Very well off."],
			[2, "The revenue men searched this house four times. They measured the inside, and the outside. They were not good at sums."],
			[3, "I have no family. I have a will, though, and you should learn to like dust."],
		]},
	&"tamm": {"name": "Sergeant Tamm", "place": &"police_station", "about": "Has had the desk for nineteen years, and the same pencil for two.", "likes": [&"umbrella", &"tin_ferry", &"barometer"],
		"thanks": "I must write that down as handed in. There. And now I write that nobody came for it.",
		"perk": ["A quarter off what she owes", "Looks away once a week, when she is brought in"],
		"lines": [
			[0, "If it is lost, it is on the left. If it is stolen, it is a form. If it is you, take a seat."],
			[0, "Mind the bench. The left leg has been reported eleven times."],
			[1, "Upstairs they get new chairs from the Trust. Down here we have the old ones, and sleep better."],
			[1, "I write it all in pencil. You would be amazed what turns out not to have happened."],
			[2, "Lind used to do nights here. Drew little boats in the margins of the arrest book. I leave them in."],
			[3, "Nineteen years, and you are the first who ever asked how I am before asking what I know."],
		]},
	&"ansel": {"name": "Ansel Dovecote", "place": &"dovecote", "about": "Lets half the town and lives in one room above the shop. Knows which steps creak.", "likes": [&"postcard", &"barometer", &"umbrella"],
		"thanks": "For the shelf in the window, where people look before they see the prices. Thank you.",
		"perk": ["A tenth off the rent", "Two weeks' grace when the rent is late"],
		"lines": [
			[0, "People say they want a view. What they want is a door that shuts."],
			[0, "I never ask why somebody is moving. I look at how many boxes there are, and then I know."],
			[1, "My grandfather numbered the holes. Forty-one has no key. Nobody has ever asked for forty-one."],
			[1, "The Trust wanted to buy the whole wall. I told them it was load-bearing. It is, in a way."],
			[2, "Your uncle's yard was on this list once, for a week, in a bad winter. I mislaid the card. Do not tell him."],
			[3, "I could live in any house in this town. I have the keys. I like to hear the bell of the shop."],
		]},
	&"wenna": {"name": "Wenna Sorrel", "place": &"laundry", "about": "Washes for the whole west side. Plays the guitar on her balcony, against the neighbour.", "likes": [&"music_box", &"comb", &"glass_float"],
		"thanks": "And there is nothing the matter with it? People only ever bring me things with something the matter.",
		"perk": ["Half price at the drums", "One wash a day on the house"],
		"lines": [
			[0, "Salt comes out. Oil comes out. What people did in it, that is between them and the drum."],
			[0, "Everybody's shirts look the same when they are wet. I find that restful."],
			[1, "A constable was here with a description. 'Dark jacket.' I have forty dark jackets. I showed him all of them."],
			[1, "I wrote a song about washing day. They play it on the island wireless. The neighbour says it is his."],
			[2, "You can tell a mechanic by the cuffs, and a smuggler by how often the cuffs are new."],
			[3, "If you ever have to leave without a coat, take one off the line. I shall say the wind had it."],
		]},
	&"rafe": {"name": "Rafe Tolliver", "place": &"cab_office", "about": "Has not driven for ten years and has not missed a call either.", "likes": [&"tin_ferry", &"token", &"umbrella"],
		"thanks": "On top of the radio with it. Everything I like stands on top of the radio.",
		"perk": ["Better fares come to her first", "A bonus for every clean shift"],
		"lines": [
			[0, "Eleven cabs, nine drivers, one radio. The radio is the only one that never asks for Sunday off."],
			[0, "Passengers forget the price. They remember the corners."],
			[1, "My brother has the board and I have the voice. He says I talk too much. I say, over."],
			[1, "Twenty-two minutes to the lighthouse on a dry night. Nobody has ever needed to be there that soon."],
			[2, "The Trust rang for a car every morning at eight for six years. Never once a good morning. I sent the one with the spring."],
			[2, "You hear who is leaving whom, on this thing. I have never told anybody. I have told you that I have never told anybody."],
			[3, "When the fog was in, in '19, I talked four of them home by street lamps. You would have been the fifth, and I would not have worried."],
		]},
	&"coyle": {"name": "Idris Coyle", "place": &"fire_house", "about": "Captain of a crew of five and an engine older than two of them.", "likes": [&"barometer", &"tin_ferry", &"music_box"],
		"thanks": "It will go in the watch room, away from the water. Most things do not get that.",
		"perk": ["A steadier hose, and more in the tank", "A dressing at the fire house, on the house"],
		"lines": [
			[0, "Aim low. People always aim at the flames. The flames are only the news."],
			[0, "Ashworks burns twice a week. Steam, oil, and somebody's cousin with a lamp."],
			[1, "The ladder is new. The pump is older than I am, and I would trust it with my mother."],
			[1, "The pole is for the photographs. We use the stairs. Nobody ever turned an ankle on a photograph."],
			[2, "The Trust wanted us closed. Then their own store caught, and we were four minutes away. Nobody has mentioned it since."],
			[2, "You do not run in. You walk in, and you know where the door is."],
			[3, "I have a list of who I would want on the hose behind me. It is short. You have been on it for some time."],
		]},
	&"lotte": {"name": "Lotte Amsel", "place": &"car_dealer", "about": "Sells cars by saying what is wrong with them.", "likes": [&"signet", &"postcard", &"glass_float"],
		"thanks": "Nobody brings a car dealer anything but complaints. I shall put it where the customers can see it.",
		"perk": ["A twentieth off every price", "First sight of next week's cars"],
		"lines": [
			[0, "I tell people what is wrong with a car before they ask. Then they trust me about what is right with it."],
			[0, "Papers first, then keys. I have been burnt by keys."],
			[1, "The red one has been here three weeks. It is not the car, it is the red."],
			[1, "People sit in them and hold the wheel and look at the ferry. I let them. It is how it starts."],
			[2, "A gentleman from the Trust wanted one by Friday, no names. I sold him the one with the gearbox."],
			[3, "My first car was a Crofter with a hole in the floor. I could see the island go by. I have never sold anything as good."],
		]},
	&"lowe": {"name": "Ottoline Lowe", "place": &"bank", "about": "The last Lowe at Harrier & Lowe, bankers on Skelmar. Counts notes without looking at them.", "likes": [&"signet", &"barometer", &"token"],
		"thanks": "A bank is given calendars, Miss Varga. Never this. I shall enter it under 'other'.",
		"perk": ["A smaller fee for a loan", "The smallest fee there is"],
		"lines": [
			[0, "We keep money the way other people keep geese. One counts them in the evening, and one shuts the door."],
			[0, "The round door was made for a bigger bank. It came by barge, and they built the house round it."],
			[1, "People whisper in here. The money does not mind. I think they do it for the ceiling."],
			[1, "A constable may open a great many things. Not a box in this house. My grandmother saw to that, with an umbrella."],
			[2, "The registrar used to bring us envelopes to keep and never say what was in them. I weighed one. It weighed a name."],
			[2, "The night man thinks I do not know about the tea. I buy the tea."],
			[3, "I have signed for ferries, streets and one hospital. I should have liked to be asked, once, whether I wanted to come along."],
		]},
}


## The next thing somebody has to say to her, by how well they know her.
static func line(who: StringName, book: TownBook) -> String:
	var known: Array = ALL[who].lines.filter(func(entry: Array) -> bool: return entry[0] <= book.rank(who))
	var told := book.count(StringName(who + "_told"))
	book.add(StringName(who + "_told"))
	if told < known.size():
		return known[told][1]
	return known[maxi(known.size() - 3, 0) + told % mini(known.size(), 3)][1]


static func likes(who: StringName, item: StringName) -> bool:
	return ALL[who].likes.has(item)
