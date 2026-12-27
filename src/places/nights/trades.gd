class_name Trades
extends RefCounted
## The four businesses that can be hers: what they cost, who can be taken on there, and what there is to decide.
## Trade has the rules. Every share is one of the price, by the day.

const ALL := {
	&"laundry": {"price": 14000, "who": &"wenna", "goods": "soap, starch and coal", "spoils": 0.0,
		"offer": "You? With the drums and the mangle and everything? I would stay, mind. I would only stop lying awake over the bills. You could do that part.",
		"sold": "Shake on it. Not that hand, that one is wet. There. Now it is your steam.",
		"staff": {
			&"lunn": {"name": "Gretha Lunn", "wage": 0.0125, "draw": 1.13, "good": "Irons faster than the iron likes.", "quirk": &"watched", "but": "Works hard for a day and a half after you were here. Then she finds her novel."},
			&"askew": {"name": "Bo Askew", "wage": 0.0070, "draw": 0.94, "uses": 0.84, "good": "Measures the soap with a spoon.", "quirk": &"off", "day": 0, "but": "Never comes on a Monday. He does not say why."},
			&"crail": {"name": "Sunniva Crail", "wage": 0.0100, "draw": 1.0, "good": "Fetches and brings, up every stair in the Terraces.", "quirk": &"rain", "but": "Rain sends her twice the washing. On dry days people use the line."},
		},
		"asks": [
			{"title": "Forty tablecloths", "text": "The Trust gives a dinner and wants forty tablecloths by Friday. White ones. They were white once.", "answers": [
				{"say": "Take them, and work late", "cost": 0.15, "draw": 1.20, "uses": 1.2, "days": 3, "then": "Forty. I found a speech in one of them. It was very long, so I washed it."},
				{"say": "Only at the full price", "draw": 1.08, "days": 3, "then": "They swallowed, and paid. You should have seen the man count."},
				{"say": "Not for the Trust", "draw": 0.97, "days": 2, "sway": 1, "warm": 1, "then": "I told them we had no room. He looked past me at all the room."}]},
			{"title": "Drum two walks", "text": "Drum two has begun to walk. Last night it got as far as the mangle. I think it wants to go home.", "answers": [
				{"say": "Have it bolted down properly", "cost": 0.35, "draw": 1.12, "days": 4, "then": "It hums now. I had forgotten that it could."},
				{"say": "Put a brick under it", "draw": 0.95, "days": 3, "then": "The brick walks too."},
				{"say": "Let it walk, and chalk a finishing line", "draw": 1.06, "days": 2, "warm": -1, "then": "People come to bet on it. I said I would not enjoy it, and I do not. Much."}]},
			{"title": "The guitar", "text": "The neighbour has written to you, as the owner. It is about my playing. Four pages. He draws well.", "answers": [
				{"say": "Play on, with the door open", "draw": 1.10, "days": 3, "sway": -1, "then": "Eleven people stood in the street. One of them was him."},
				{"say": "Play while the drums run", "draw": 1.04, "days": 4, "warm": 1, "then": "In time with drum one. It is a good drummer. It never asks for a solo."},
				{"say": "Put it away for a while", "draw": 0.94, "days": 3, "warm": -2, "then": "All right. It is very quiet in here. I can hear people's shirts."}]},
			{"title": "The cheap soap", "text": "A traveller left a sample. Half the price, and it smells of pears. No pear I ever met.", "answers": [
				{"say": "Buy a cartload", "cost": 0.50, "stock": 1.5, "draw": 0.94, "days": 3, "then": "The whole west side smells of pears. Some of them have asked when it will stop."},
				{"say": "Stay with the good stuff, and chalk it on the door", "cost": 0.05, "draw": 1.08, "days": 3, "then": "'Soap that smells of soap.' Three people came in to shake my hand."},
				{"say": "Half and half", "cost": 0.20, "stock": 0.5, "then": "Half a pear. Nobody has noticed, or they are being polite."}]},
			{"title": "The constables' collars", "text": "The constabulary wants its shirts done here from now on. On account, they say. I know that word.", "answers": [
				{"say": "On account, then", "cost": 0.30, "draw": 1.15, "days": 2, "sway": 1, "then": "Sixty-one shirts and a signature. The signature is very clean."},
				{"say": "Cash, like everybody", "draw": 1.08, "days": 3, "then": "Tamm paid out of a tin. He asked for a receipt for the tin."},
				{"say": "Tell them the drums are full", "draw": 0.96, "days": 2, "warm": 1, "then": "They looked at the drums. The drums were good enough to go round."}]},
		]},
	&"noodles": {"price": 18000, "who": &"suvi", "goods": "flour, bones and red oil", "spoils": 0.06,
		"offer": "The bar, yes. The bells, no. The bells come with me, and I stay, so they stay also. You see? It is simple. Bring the money before I think about it.",
		"sold": "Good. Now it is your kitchen, and I am still the one who shouts in it.",
		"staff": {
			&"tamsett": {"name": "Jory Tamsett", "wage": 0.0120, "draw": 1.15, "uses": 1.2, "good": "Calls the soup across the whole quay, and they come.", "quirk": &"none", "but": "Fills every bowl to the rim. The stock runs down a fifth faster."},
			&"nye": {"name": "Halvard Nye", "wage": 0.0100, "draw": 1.0, "good": "Makes three soups out of one, and all three are soup.", "quirk": &"copes", "but": "With short stock you lose only half as much. With full stock he is no better than anyone."},
			&"ebb": {"name": "Dunstan Ebb", "wage": 0.0065, "draw": 0.95, "good": "Cheap, clean and cheerful.", "quirk": &"off", "day": 4, "but": "Plays the horn with the Capstan Brass on Fridays. All of Friday."},
		},
		"asks": [
			{"title": "The night shift", "text": "The crane men want soup at one in the morning. They came in a row, with their hats off. It was moving.", "answers": [
				{"say": "Stay open for them", "cost": 0.20, "draw": 1.18, "days": 3, "then": "They eat like a tide. In, and then everything is gone."},
				{"say": "Leave a pot out, and an honest box", "cost": 0.10, "draw": 1.07, "days": 3, "warm": 1, "then": "The box had more in it than the pot was worth. And a button. I keep the button."},
				{"say": "Half past eleven is late enough", "draw": 0.97, "days": 3, "then": "They put the hats back on. That was worse."}]},
			{"title": "Too much mackerel", "text": "A boat has come in with more mackerel than sense. He gives it away nearly. By tomorrow he will pay us.", "answers": [
				{"say": "Take all of it", "cost": 0.80, "stock": 2.0, "then": "I have salted, smoked and spoken to it. Now we must cook quickly."},
				{"say": "A crate or two", "cost": 0.40, "stock": 1.0, "then": "Two crates. They look at me. I look back."},
				{"say": "We have fish", "then": "So does he. Still."}]},
			{"title": "A man with a notebook", "text": "The one by the window writes for The Maren Crossing. He thinks that I do not know. He has ordered twice.", "answers": [
				{"say": "Cook as always", "draw": 1.10, "days": 3, "then": "'The soup does not try to be liked.' I have cut it out. I am not sure what it means."},
				{"say": "Feed him until he cannot hold the pen", "cost": 0.25, "draw": 1.16, "days": 4, "then": "He wrote it the next day, lying down. It is a very warm article."},
				{"say": "Tell him we are full", "draw": 0.95, "days": 3, "warm": 1, "then": "He wrote about the door. It is a good door."}]},
			{"title": "A fourth bell", "text": "A widow in Northshore sells a ship's bell. The ship sank. I have never had one from a ship that sank.", "answers": [
				{"say": "Buy it and hang it apart", "cost": 0.40, "draw": 1.08, "days": 4, "warm": 2, "then": "It hangs by the door. Nobody rings it. Everybody asks, and then they sit down and eat."},
				{"say": "Three are the whole kitchen", "draw": 1.02, "days": 3, "then": "Yes. I wanted to hear somebody else say it."},
				{"say": "Ring it at whoever owes us", "draw": 1.07, "days": 2, "sway": -1, "then": "Nine people have paid. Two of them owed nothing. They were frightened."}]},
			{"title": "The stools", "text": "The stools are loose. A dockworker sat down on Tuesday and arrived on Wednesday.", "answers": [
				{"say": "Have them all glued and turned", "cost": 0.30, "draw": 1.10, "days": 4, "then": "Now they sit so well that they forget to go home."},
				{"say": "Mend them yourself, tonight", "cost": 0.05, "draw": 1.06, "days": 3, "warm": 1, "then": "You put ship's bolts in them. If the house sinks, the stools will float."},
				{"say": "Let people stand", "draw": 1.05, "days": 2, "warm": -1, "then": "They eat faster, it is true. They do not look at the bells, though."}]},
		]},
	&"arcade": {"price": 26000, "who": &"pim", "goods": "prizes, bulbs and relays", "spoils": 0.0,
		"offer": "I said I would only sell it to somebody who would never change the carpet. I did not think you were listening. Were you listening?",
		"sold": "Then it is yours. The carpet too. I shall just stand here, where I always stand, and mend the wrong half.",
		"staff": {
			&"overby": {"name": "Nils Overby", "wage": 0.0110, "draw": 1.0, "uses": 0.78, "good": "Makes one relay out of two dead ones, and never orders new.", "quirk": &"off", "day": 6, "but": "Sundays he repairs the church organ. It has been eleven years."},
			&"lomax": {"name": "Petra Lomax", "wage": 0.0135, "draw": 1.16, "good": "Everybody wants to beat her. Nobody does. They go on paying.", "quirk": &"filled", "but": "Gives prizes away like sweets. When the shelf runs short, so does her charm."},
			&"cobley": {"name": "Old Mr Cobley", "wage": 0.0070, "draw": 0.95, "good": "Has sat by the door since before there was one.", "quirk": &"copes", "but": "Sells an empty shelf as an antique. Short stock costs you half as much."},
		},
		"asks": [
			{"title": "A whole school", "text": "The school wants the place for an afternoon. A hundred and ten of them. I have only ever been afraid of ninety.", "answers": [
				{"say": "Let them, at half price", "draw": 1.14, "uses": 1.15, "days": 3, "then": "They were very polite to the machines. One of them has fixed Deadweight. I have offered her a job in nine years."},
				{"say": "Full price, and forty at a time", "draw": 1.06, "days": 2, "then": "They formed a queue. The queue had a committee."},
				{"say": "Not the school", "draw": 0.95, "days": 2, "then": "Their teacher looked so relieved that I nearly changed my mind."}]},
			{"title": "The carpet", "text": "A man says the carpet frightens customers. He sells carpets. I said I would ask the owner, and I did not breathe.", "answers": [
				{"say": "Nobody touches the carpet", "warm": 2, "then": "Thank you. I have told it. It is a carpet, I know. I have told it all the same."},
				{"say": "A new one, in sea green", "cost": 0.50, "draw": 1.15, "days": 4, "warm": -2, "then": "It is very green. People like it. I have kept a square of the old one, in my shoe."},
				{"say": "Have it cleaned", "cost": 0.20, "draw": 1.08, "days": 4, "then": "It has a pattern! There are little anchors! Did you know there were anchors?"}]},
			{"title": "The man with the crate", "text": "A traveller hires out a machine called Barnacle. You are a barnacle. That is all that happens. I played it for three hours.", "answers": [
				{"say": "Hire it for the week", "cost": 0.50, "draw": 1.18, "days": 4, "then": "They stand four deep. Nobody moves. It is the best barnacle on the island."},
				{"say": "Build one yourself, Pim", "cost": 0.15, "draw": 1.07, "days": 4, "warm": 1, "then": "Mine is called Limpet. It is entirely different. It is on the other side of the rock."},
				{"say": "We have enough machines", "then": "Yes. I waved to it, when he took it away."}]},
			{"title": "Washers in the slots", "text": "Somebody pays with washers. Good ones, too. I have a drawer full. I could mend a bridge.", "answers": [
				{"say": "Change all the slots", "cost": 0.30, "draw": 1.09, "days": 4, "then": "They spit now. One of them has spat at me. I respect it."},
				{"say": "Let washers count, for a few days", "draw": 1.12, "uses": 1.25, "days": 3, "sway": 1, "then": "It is all over the harbour. The chandler is out of washers. He plays here now."},
				{"say": "Put up a stern notice", "draw": 0.95, "days": 2, "then": "I wrote 'We know who you are.' Eleven people have apologised. For other things."}]},
			{"title": "A night of records", "text": "People ask for a night with a cup. My old score would hang on the wall, to beat. I am telling you this without any feeling.", "answers": [
				{"say": "Skerry, all night, with a cup", "cost": 0.25, "draw": 1.20, "days": 3, "then": "It was so full that the walls sweated. Somebody came within ten of mine. I had to go outside for a moment."},
				{"say": "Deadweight, quietly", "draw": 1.07, "days": 3, "then": "Forty people, holding their breath. I could hear the relays think."},
				{"say": "No crowds", "draw": 0.97, "days": 2, "warm": 1, "then": "Good. I mean, a pity. I mean, good."}]},
		]},
	&"cinema": {"price": 40000, "who": &"nadia", "goods": "film hire, lamps and chickpeas", "spoils": 0.0,
		"offer": "The bank has been asking me since my mother died. I kept saying that I was waiting for the right person to come in and sit in row four. You sit in row four.",
		"sold": "It is done. You own nine letters, seventy-two seats and one opinion. I still tear the tickets.",
		"staff": {
			&"thorne": {"name": "Ilse Thorne", "wage": 0.0100, "draw": 1.0, "good": "Finds anybody a seat in the dark, without the torch.", "quirk": &"rain", "but": "On wet days she stands outside with the big umbrella, and they follow her in. On dry ones they stroll past."},
			&"tey": {"name": "Magnus Tey", "wage": 0.0135, "draw": 1.16, "good": "Says a few words before the film. People come for the words.", "quirk": &"filled", "but": "Promises everyone a paper cone. If the stock is short, so are the words."},
			&"sandry": {"name": "Lio Sandry", "wage": 0.0070, "draw": 0.95, "good": "Paints the bills, and pastes them where they stay.", "quirk": &"lasts", "but": "Whatever you decide lasts half as long again. Mistakes, too."},
		},
		"asks": [
			{"title": "The weekend's film", "text": "For the weekend I can have the old one that breaks, or the new one at twice the hire. Both have a boat in them.", "answers": [
				{"say": "The old one that breaks", "draw": 1.08, "days": 3, "warm": 1, "then": "It broke. They cheered. I bowed, up there, where nobody sees."},
				{"say": "The new one, at twice the hire", "cost": 0.40, "draw": 1.20, "days": 3, "then": "Full, to the last seat in row one, and that is a seat for owls."},
				{"say": "Both, one after the other", "draw": 1.12, "uses": 1.2, "days": 3, "then": "By the end nobody knew which boat was which. They were very happy about it."}]},
			{"title": "A film about the Trust", "text": "The Trust would pay us to show its film about itself. It is forty minutes long. There is a ribbon in it. It is cut twice.", "answers": [
				{"say": "Take the money", "cost": -0.50, "draw": 0.92, "days": 3, "sway": -1, "then": "They clapped when the lamp went out. The gentleman wrote down 'applause'."},
				{"say": "Tuesday at one, as before", "cost": -0.20, "then": "Two people came. One was looking for the other."},
				{"say": "Send it back", "warm": 1, "sway": 1, "then": "I sent it back wound the wrong way. The ribbon grows together. It is much better."}]},
			{"title": "The third from the left", "text": "The seat in the second row has thrown somebody again. He was not hurt. He was in the first row.", "answers": [
				{"say": "New springs for the whole row", "cost": 0.35, "draw": 1.10, "days": 4, "then": "They sink so gently now. I tested all of them. I missed the end of the film."},
				{"say": "Sell it cheaper, with a warning", "draw": 1.06, "days": 3, "then": "There is a waiting list. People bring their friends and say nothing."},
				{"say": "Rope it off", "draw": 0.97, "days": 3, "then": "It sits there alone and looks at the film. I feel watched."}]},
			{"title": "A piano under the screen", "text": "For the silent ones we could have a pianist again. My mother's stool is still down there. Nobody has been brave enough.", "answers": [
				{"say": "Hire a proper pianist", "cost": 0.45, "draw": 1.20, "days": 3, "then": "He plays with his eyes shut. I told him there is a film. He says he can hear it."},
				{"say": "Your mother's notes, and whoever dares", "cost": 0.10, "draw": 1.08, "days": 3, "warm": 2, "then": "A dockworker, with hands like shovels. He played it as she did. I had to do something with the lamp for a while."},
				{"say": "Leave them silent", "then": "All right. One hears the projector. It has its own ideas of time."}]},
			{"title": "The price of chickpeas", "text": "Chickpeas have gone up again. We lose on every cone. I have been putting in fewer, and I cannot look at people.", "answers": [
				{"say": "A mark more for a cone", "draw": 0.98, "uses": 0.80, "days": 4, "then": "They grumbled, and bought two. I do not understand people. I only seat them."},
				{"say": "Smaller cones, and say nothing", "draw": 0.95, "uses": 0.70, "days": 3, "sway": -1, "then": "A boy held his up to the light like a telescope. He did not say a word. It was terrible."},
				{"say": "As they are, and full", "warm": 1, "then": "Good. My mother always said, a cone is a promise."}]},
		]},
}


## The business somebody could sell, or nothing.
static func of_host(who: StringName) -> StringName:
	for place: StringName in ALL:
		if ALL[place].who == who:
			return place
	return &""
