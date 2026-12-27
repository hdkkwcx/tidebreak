class_name GuestWords
extends RefCounted
## Two guests of Skelmar, each with a story in three visits. A visit is a row of moments: what is said, and two things Ines may answer,
## each with what comes back. waiting: what they say while she has not done what they asked. tomorrow: when it is too soon.

const ALL := {
	&"casimir": {
		"name": "Casimir Dole", "place": &"grand_hotel", "over": "Sound Hotel, a guest", "unknown": "the man with the suitcase",
		"visits": [
			[
				["'Sit, if you like. I would get up and take your coat, but they have asked me not to.'",
					["You work here?", "'Forty years. I carried everybody's luggage up those stairs before there was a lift, and for two years after, because nobody told me.'"],
					["I have no coat.", "'No. I saw that from the door. Shoes first, then coats. Forty years at that door, and one cannot stop.'"]],
				["'They gave me a week here when I retired. As a guest. Somebody brings my breakfast, and I lie there and listen how he takes the corner with the tray. Badly.'",
					["What is in the suitcase?", "'Nothing. A guest without a suitcase makes the desk nervous. I make it look heavy. That is a skill.'"],
					["Sounds like a good week.", "'I have made the bed every morning before the girl came. She has complained about me.'"]],
				["'I will tell you what I should like. I took nine thousand breakfasts up to other people, and some of them had sent out for a harbour bun, from Third Bell Noodles over the water. I never had one. A porter does not ask what is under the cloth.'",
					["I could bring you one.", "'Could you? On a plate. No. In the paper. I want to do this properly.'"],
					["It is fish in a bun.", "'So I always suspected. In the paper, please, if you should pass.'"]],
			],
			[
				["He unfolds the paper like a chart and eats the whole of it without a word. Then he folds the paper in four and puts it into the suitcase. 'So that is what they had.'",
					["Good?", "'It is fish in a bun.' He thinks about it. 'It is very good fish in a very good bun.'"],
					["Nine thousand breakfasts.", "'And I told every one of them to be careful, it was hot. This was cold, and I burnt my tongue. How do you explain that?'"]],
				["'I always thought they paid for the view. Or for the quiet. It was that somebody came up the stairs with something warm. I had it the whole time. From the wrong side of the door.'",
					["Or from the right one.", "He looks at the stairs for a while. 'Say that again tomorrow, would you? When I have had time to argue with it.'"],
					["You miss the stairs.", "'Nobody misses stairs. One misses being expected at the top of them.'"]],
				["'I have to think now, and I have only ever thought while carrying something. Come by another day. I shall walk the case round the block.'",
					["It is empty.", "'It has a paper in it. That is how it starts.'"],
					["Mind the corner.", "'I always have.'"]],
			],
			[
				["'I have given the room back. The desk was very kind. I told them that the corner on the third floor wants a lamp, and they wrote it down. In forty years they never wrote it down.'",
					["Where will you go?", "'My sister has four rooms over the harbour in Port Maren, and a staircase that frightens people. She needs somebody who can take a corner.'"],
					["As a guest?", "'Heavens, no. My sister has four rooms over the harbour in Port Maren, and a staircase that frightens people. She needs somebody who can take a corner.'"]],
				["'There are no wages to speak of. There is breakfast. I take it up, and then I go down and have one.'",
					["That sounds fair.", "'It sounds like work. You would know. You have the hands for it.'"],
					["Fish in a bun?", "'Thursdays.'"]],
				["'My badge is at the desk. Number one. I told them that whoever turns up with oil on her sleeves is to have a room at what we porters paid. They looked at my shoes, and agreed.'",
					["Thank you, Mr Dole.", "He gets up, and lifts the case, and it is heavy. 'Do not thank me. Ring if you need anything.'"],
					["I will take that case.", "'You will not,' says Casimir Dole, and takes the corner to the door as if it had been built round him."]],
			],
		],
		"waiting": "'No hurry. This is a hotel. In forty years nobody here was in a hurry, they only rang as if they were.' He would like a harbour bun, in the paper. Suvi has them, at Third Bell Noodles.",
		"tomorrow": ["", "'You have it already? Then tomorrow, for breakfast. One does not begin a thing like that in the middle of a day.'", "'I am still arguing with it. Tomorrow.' The suitcase has been round the block. It has a leaf on it."],
	},
	&"philippa": {
		"name": "Philippa Renn", "place": &"meridian_house", "over": "Meridian House, the lobby", "unknown": "the woman with the ruler",
		"visits": [
			[
				["'You walked in along it. Quite straight, too, which is more than it can say.'",
					["Along what?", "'The meridian. That strip of brass. Every chart of these waters is counted from it, and it is crooked.'"],
					["Is that a complaint?", "'It is a measurement. That strip of brass is the meridian. Every chart of these waters is counted from it, and it is crooked.'"]],
				["'It starts correctly at the door and is a hand's breadth out by the time it gets to the lift. I drew charts from it for Northing Survey, nineteenth floor, for twenty-six years. A rock was always where I had put it. It was never where it was.'",
					["A hand's breadth is not much.", "'In here. Now carry it on for thirty miles, and it is a rock.'"],
					["Did nobody say so?", "'Masters wrote to us. We answered that they should steer better. I wrote some of those answers. They were very well written.'"]],
				["'My father laid it. He was never out by a hand in his life, and that is what bothers me. He told me once that he had left a mark beside it up on the roof, close to the rail. I do not go up there. I draw heights, I do not stand on them. Would you look what it says?'",
					["I will go up.", "'The lift knows the way. Look low down, and look for something small. He was not a man for large letters.'"],
					["What do I get?", "'The right answer. I am told there are people who also like money. We shall see.'"]],
			],
			[
				["'Tell me exactly. Not what you think it means.' You tell her: a small cross, a hand from the brass. 'It goes here. They want it to meet the lift. J. R.' She writes it down, and then she puts the pencil away.",
					["So he knew.", "'He knew, and he did as he was told, and then he went up at night with a nail. That is the most he ever said about anybody.'"],
					["They moved it for a lift?", "'For the look of the thing. There is a door, there is a lift, and between them there ought to be a line. I have sat here for a week and admired it.'"]],
				["'Twenty-six years I defended that strip. In writing. And all that time there was a cross up there in the rain, being right.'",
					["You could tell them.", "'Northing Survey? They have eleven thousand sheets in stock. They would sooner move the island.'"],
					["You drew what you were given.", "'So did he. It runs in the family. I believe I shall let it stop.'"]],
				["'I am going to draw one sheet. One. Only the land, and from his mark. Come back on another day, when the ink is dry. It takes a day. Ink is the only honest one in the business.'",
					["I will come.", "'Bring clean hands.' She looks at yours. 'Or come as you are.'"],
					["Only the land?", "'The sea can wait its turn. It has been wrong for longer.'"]],
			],
			[
				["She has a sheet rolled up under her arm, and ink on her chin. 'There. Everything on it is where it is. You would not believe how unusual that is.'",
					["It looks the same.", "'To you. Hold it against the old one, and the whole island takes one step to the side. As if it had been waiting for somebody to make room.'"],
					["Is that a thumbprint?", "'That is the lake. The thumbprint is further up. I left it in, it was in the right place.'"]],
				["'Northing Survey have offered to buy it, so that nobody sees it. I said that they may buy the second one. This one is spoken for.'",
					["By whom?", "'By the person who went up and looked. Nobody had, you know. It has been a public roof for years.'"],
					["What about the brass?", "'It stays. People like to walk along it. I have put a small cross beside it, with a nail. It runs in the family.'"]],
				["'You climb things, I hear. I have put in the wireless masts nearest to this door, as they stand and not as they were ordered. Do not thank me. Go and see whether they are there.'",
					["And you?", "'I am going down to the harbour to look at a rock. We have been writing to each other for years.'"],
					["I will check them all.", "'Do. And if one is out by a hand, write to me. I shall answer it myself this time.'"]],
			],
		],
		"waiting": "'The roof, close to the rail, beside the brass. The lift is at the end of the strip, I am sorry to say.'",
		"tomorrow": ["", "'You have seen it? No, not now. I want to be sitting at a table, with a sharp pencil and a night's sleep. Tomorrow.'", "'Do not breathe on it. Tomorrow.' There is ink on her cuffs, and on the arm of the sofa."],
	},
}
const SCRATCH := "A small cross, a hand from the brass, and under it, very small: 'It goes here. They want it to meet the lift. J. R.'"
const BADGE := "A porter's badge, number one, rubbed almost smooth. The desk has framed it. Underneath: 'Mind the corner.'"
const CROSS := "A small new cross beside the brass, made with a nail. It is a hand further to the side than the strip, and quite sure of itself."
