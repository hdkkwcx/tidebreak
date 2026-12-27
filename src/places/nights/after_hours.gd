class_name AfterHours
extends RefCounted
## Where friends of Ines spend an evening once their own shop is shut, and what they say there and nowhere else.

const NAMES := {&"bar": "the Pilot's Rest", &"cinema": "Lamplight Cinema", &"basalt": "the Basalt Room"}
## In room space. sits: [x, height, z, turn (0 looks out at the street), clip]. stand: where Ines talks to them [x, z].
## hers: her seat for an hour [x, height, z, turn].
const SEATS := {
	&"bar": {
		&"booth": {"sits": [-5.6, 0.0, 5.24, 0.0, &"Sitting_Talking"], "stand": [-4.2, 4.5], "hers": [-5.35, 0.0, 3.76, 180.0]},
		&"window": {"sits": [2.24, 0.0, 1.87, 192.0, &"Sitting_Idle"], "stand": [3.1, 1.55], "hers": [3.09, 0.0, 2.89, 67.0]}},
	&"cinema": {
		&"back_row": {"sits": [-1.3, 0.0, 13.38, 180.0, &"Sitting_Idle"], "stand": [0.0, 13.2], "hers": [-2.0, 0.0, 13.38, 180.0]},
		&"bench": {"sits": [10.6, 0.0, 3.4, 90.0, &"Sitting_Idle"], "stand": [9.5, 3.4], "hers": [10.6, 0.0, 2.3, 90.0]}},
	&"basalt": {
		&"corner": {"sits": [5.6, 0.0, 4.3, 90.0, &"Sitting_Talking"], "stand": [5.35, 3.35], "hers": [4.5, 0.0, 5.2, 0.0]}},
}
const ROUND := {&"bar": ["A round for two", 16], &"cinema": ["Two paper cones, and whatever is on", 18], &"basalt": ["Two glasses of something dark", 30]}
## who -> [weekday from Monday, place, seat, from, to]. Hours past 24 belong to the night of that day.
const PLAN := {
	&"wenna": [[0, &"bar", &"booth", 22.5, 25.0], [3, &"bar", &"booth", 22.5, 25.0]],
	&"ansel": [[1, &"bar", &"booth", 19.0, 22.0], [4, &"cinema", &"bench", 19.0, 21.5]],
	&"lotte": [[2, &"bar", &"booth", 20.0, 23.0], [5, &"cinema", &"back_row", 20.0, 23.0]],
	&"maud": [[1, &"cinema", &"back_row", 19.5, 22.0], [6, &"bar", &"booth", 19.5, 22.5]],
	&"joss": [[0, &"cinema", &"back_row", 20.5, 23.0], [4, &"bar", &"booth", 20.5, 24.0]],
	&"cass": [[2, &"basalt", &"corner", 21.5, 25.0], [5, &"bar", &"booth", 21.5, 25.0]],
	&"vesper": [[3, &"basalt", &"corner", 21.5, 25.0], [6, &"cinema", &"bench", 19.5, 22.0]],
	&"penrose": [[1, &"bar", &"window", 22.0, 24.5], [4, &"basalt", &"corner", 22.0, 26.0]],
	&"suvi": [[2, &"bar", &"window", 23.75, 26.0], [5, &"bar", &"window", 23.75, 26.0]],
}
## tells: said at the counter when Ines asks. hails: when she comes near. after: once an hour has gone by.
const WORDS := {
	&"wenna": {"tells": "Where nobody asks me about stains.", "hails": "Over here. I have kept you the dry half of the bench.",
		"lines": ["I do not talk about washing after ten. Ask me anything else. Not the neighbour.",
			"The song about washing day is not about washing day. Nine years on the wireless, and nobody has noticed. You may have a guess.",
			"There is a record behind my mangle. When I sweep, I put it back. I should like to see who looks.",
			"Do you know what happy people leave in their pockets? Nothing at all. I have never told anybody that."],
		"after": "Wenna hums for most of an hour, and denies it twice."},
	&"ansel": {"tells": "One ought to know what it is like to come in by a door that is not one's own.", "hails": "Ah. Sit. This chair is not let.",
		"lines": ["All day I let other people in. Here somebody lets me in. That is the whole secret of a public house, or of any.",
			"I counted my steps home once, and then I measured them on the model. I was four short. I have walked differently since.",
			"There is a brass plate by the door of Quayle Cottage. People polish it. In all these years nobody has asked me what the figures are.",
			"I know eleven people who say they would pay for silence. None of them has ever tried it. I have. I keep the window open now, for the trams."],
		"after": "Ansel tells you about a house with two front doors and no back. It takes him an hour, and it is worth it."},
	&"lotte": {"tells": "Somewhere without wheels.", "hails": "Sit down before somebody tries to sell you that chair.",
		"lines": ["No cars tonight. All right, one. There is a coupe on the quay with a squint in its left lamp. I have wanted to tell the owner for a week.",
			"People think that I know engines. I know faces. The engine is only what the face is worried about.",
			"There is a ladder in Nadia's projection room that goes all the way to the roof. The best view in the town. I tell everybody, and nobody climbs.",
			"My first customer bought a van without a reverse gear. I told him. He said, I never go back. I was married to him for a year."],
		"after": "Lotte prices everybody in the room, and is kind about it. You are not for sale, she says, and that puts you up."},
	&"maud": {"tells": "I look at people who are not reading. It is most instructive.", "hails": "Good, a person. I had begun to read the label on the bottle.",
		"lines": ["I read the last page first. With people too, when they let me.",
			"My father shelved by the colour of the sea on the day a book came in. It took me two years to find the cookery.",
			"Half the island's letters still lie in the old boxes, you know. Halina can tell you where the next one stands. Buy a drink first. She remembers better over a glass.",
			"I was engaged to an inspector of lighthouses. He inspected. On weekdays I do not regret it."],
		"after": "Maud recites the end of eleven novels. You will never have to read any of them."},
	&"joss": {"tells": "Where the music is bad enough to rest by.", "hails": "Come round this side. The sound is worse there, but it is more honest.",
		"lines": ["Halina's wireless is a quarter of a tone flat. So is the town. Together it is called harmony.",
			"I heard a waltz through a wall when I was six. I have a whole shop by now, and I am still looking for the wall.",
			"The Sundry had music before it had machines. Whoever goes there should look in the far right corner, where it is dark. I say no more.",
			"I can tell what people are like from the record they bring back. You never bring one back. I lie awake over it."],
		"after": "For an hour Joss names every song by its first two notes. One of them was the door."},
	&"cass": {"tells": "Somewhere with no mirrors.", "hails": "Sit where I can see you the right way round.",
		"lines": ["My hands are off duty. Do you know what they do? They take the label off the bottle in one piece. Look at that.",
			"People see me in the mirror all day, the wrong way round, and think that is what I look like. My ears are on the other sides.",
			"Constables never remember a face in my chair. They remember a coat. Wenna gets that out, with hot water and no questions.",
			"When I have gone home, my father sits in the third chair and does the puzzle. In ink. I leave him the lamp on."],
		"after": "Cass guesses what everybody in the room will ask for next time. Two of them come over and make an appointment."},
	&"vesper": {"tells": "One goes where one may lean on things.", "hails": "Do lean on something. I own none of it.",
		"lines": ["You have no idea how restful it is, to sit among things I should not have to replace.",
			"These are glass, you know. What I wear. Everybody looks, and in twenty years nobody has dared to say so.",
			"My night man walks the same round every night, and he holds his head very high. He has never once seen what goes on below his own lamp. I mention it because of the dust.",
			"My mother lost the best stone we ever had at cards. She said the evening had been worth it. I have done the sum many times. It was not. I like her for it."],
		"after": "Odile laughs, once, at something the wall said. You would not have missed it for a warehouse."},
	&"penrose": {"tells": "Among the living, for a change. I take notes.", "hails": "Sit, sit. That one is only forty years old, it can bear it.",
		"lines": ["In the shop I say that I buy things. Here I may say it. I cannot bear to see them stand in the rain.",
			"I have one honest price. I asked it once, years ago, and they laughed so much that I had to come down.",
			"A clock is a patient animal. It will stand for a lifetime beside the picture that tells it what to say. People look at the ship.",
			"I play cards badly, and on purpose. One hears so much more when one is losing."],
		"after": "Penrose dates everything on the table, then the table, then, with great care, the two of you."},
	&"suvi": {"tells": "Where somebody else carries the bowl.", "hails": "Sit. Somebody else is cooking. I am being very good about it.",
		"lines": ["Now they carry the glass to me, and I count the steps she makes too many. I cannot help it. Four.",
			"On the Low Marrick I cooked for nineteen. I still dream of nineteen bowls, and one of them is always full when I come back.",
			"Round the back of my kitchen, on the left, there was always music. Too loud for soup. Not too loud for you, I think.",
			"The third bell is for whoever is late. It was for my brother, in the beginning. He is very late."],
		"after": "Suvi tells you what is wrong with the soup here. Then she finishes yours."},
}


## Where somebody is at this hour, as {place, seat, from, to}, or nothing for somebody at home, at work or under way.
static func out(who: StringName, day: int, hour: float) -> Dictionary:
	for one: Array in PLAN.get(who, []):
		for late: int in [0, 1]:  # after midnight it is still last night
			if posmod(day - late, 7) == one[0] and hour + late * 24.0 >= one[3] and hour + late * 24.0 < one[4]:
				return {"place": one[1], "seat": one[2], "from": one[3], "to": one[4]}
	return {}


## Who is supposed to sit there at this hour, or nobody.
static func who_is(place: StringName, seat: StringName, day: int, hour: float) -> StringName:
	for who: StringName in PLAN:
		var there := out(who, day, hour)
		if not there.is_empty() and there.place == place and there.seat == seat:
			return who
	return &""
