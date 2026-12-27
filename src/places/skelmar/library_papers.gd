class_name LibraryPapers
extends RefCounted
## Old numbers of The Skelmar Reckoner, as Osmund keeps them. Those with a `lead` open the way to a side quest: they say what was known
## at the time and where one might ask, and nothing of how it ended.
## text: two columns. small: [heading, text] for the third. ask: the last lines of a paper with a lead. plate: what is engraved on it.

const TITLE := "The Skelmar Reckoner"
const MOTTO := "What was said, and by whom, and what the weather did about it"

const ALL := {
	&"third_chair": {"lead": &"third_chair", "number": 8412, "date": "Tuesday, 4 March", "head": "Fifty Years Behind One Chair", "under": "Port Maren barber will not hear of a party", "plate": &"chair",
		"text": ["PORT MAREN. Mr Edo Ostler has cut hair behind the same chair for fifty years this week. The shop has three. The other two have been let, lent and once sold by mistake. The third has always been his.\n\nAsked how many heads that makes, Mr Ostler said that he counts customers, not heads, and that some of them would not thank him for the difference.",
			"Our correspondent was given a trim without having asked for one. During it he learnt that the chair no longer goes up, that it is not for sale, and that the reason why it has to be this one is 'nobody's business until it is'.\n\nMr Ostler then turned the chair to the wall and closed for lunch. It was ten in the morning."],
		"small": [["Weather", "Fog until noon, then the same fog with light in it."], ["For sale", "One moustache cup, used by one moustache. Apply at the tram depot, evenings."]],
		"ask": "The shop still has three chairs. Ostler Barbers in Port Maren, and whoever cuts there now, would know whose the third one is."},
	&"eleven_years": {"lead": &"eleven_years", "number": 9107, "date": "Friday, 19 September", "head": "Low Marrick Goes to the Breakers", "under": "Everything on the list but the bell", "plate": &"ship",
		"text": ["The steamer Low Marrick, launched 1902, has made her last crossing, on the end of a rope. The yard that bought her has published a list of what was taken off: two anchors, one of them hers. Forty-four portholes. A piano. Nineteen hundred spoons.\n\nReaders with an eye for lists will have seen what we saw. There is no bell.",
			"The yard says there was none when she came in. The company says there was one when she went out. The tug was under way for two hours, in good light, with a crew of five who all recall looking at something else.\n\nThe bell is cracked and rings flat. It is worth very little to anybody who had not sailed with it."],
		"small": [["Found", "On the south quay, a chef's hat. The owner may have it back by describing the soup."], ["The spoons", "They are at the Market Hall from Monday. Please count yours afterwards."]],
		"ask": "Some of her people went ashore in Port Maren for good. Her cook of eleven years is said to have opened a noodle house there, with a name to do with bells."},
	&"nine_years": {"lead": &"nine_years", "number": 12260, "date": "Saturday, 7 June", "head": "A Score That Will Not Fall", "under": "Nine years at the top of one machine", "plate": &"cabinet",
		"text": ["PORT MAREN. At the Sundry Arcade there is a machine called Skerry, in which one steers a small boat between large rocks. On its list of the best, the first line has not changed for nine years.\n\nWhole summers have been spent on it. A dentist from Northshore closed his practice for a week. He came second, and has reopened.",
			"The name beside the score is three letters long and has a P in it. The proprietor was asked whose it was. He polished the glass for some time and said that the machine is old and says all sorts of things.\n\nHe was then asked to play a round himself, and remembered something in the cellar. The arcade has no cellar."],
		"small": [["Letters", "Sir, my son has steered into the same rock since Easter. Is there a society? A Mother."], ["Tides", "High at 4 and again at 4, which the bureau will look into."]],
		"ask": "The Sundry Arcade in Port Maren opens at noon. Its owner knows more about that first line than he cares to polish."},
	&"forty_one": {"lead": &"forty_one", "number": 7033, "date": "Monday, 21 October", "head": "Two Hundred Holes and One Sulk", "under": "A wall for keys is finished, nearly", "plate": &"holes",
		"text": ["PORT MAREN. The letting office of Dovecote has a new wall. It has two hundred pigeonholes, each with a door, a number and a key, and was built by the head of the firm with his own hands over one winter.\n\nVisitors were invited to open any door they liked. They opened one hundred and ninety-nine.",
			"Number forty-one is locked. Mr Dovecote locked it himself on the last evening, before witnesses, and has not been seen with the key since. He was asked what is in it. 'Air,' he said, and was asked why one locks up air.\n\nHe thought about that for the length of a pipe. Then he said that there were a hundred and ninety-nine others, and that people always do this."],
		"small": [["Correction", "The wall has two hundred holes, not two hundred moles. We regret the letters this has caused."], ["To let", "Room with a view of another room. Quiet. Both."]],
		"ask": "The wall is still in use at Dovecote Rentals in Port Maren. The grandson has the desk before it, and has the other hundred and ninety-nine keys."},
	&"neighbours_song": {"lead": &"neighbours_song", "number": 10884, "date": "Sunday, 11 May", "head": "Wireless Prize Finds No Winner", "under": "'Washing Day' was everybody's idea", "plate": &"washing",
		"text": ["The Long Wave's prize for the best song of the year goes to 'Washing Day', and for the moment goes no further. The rules ask for the name of the composer. Four have been sent in, from one back yard.\n\nThe tune was taken down in Port Maren by an engineer who had come about a loose wire and stayed for the second verse.",
			"All four ladies agree that somebody hummed it first over a tub. Each is sure that it was one of the other three. A panel listened to them for an afternoon and has asked to be excused.\n\nThe prize, a silver cup and forty marks, is in a drawer at the station. The cup has begun to tarnish. So, says the panel, has the panel."],
		"small": [["Tonight", "8.00 Dance music. 8.40 Talk: 'Gravel'. 9.00 The same dance music, by request of the speaker on gravel."], ["Lost", "A voice, high, at the regatta. Reward."]],
		"ask": "They still wash and still hum at Greywater Laundry in Port Maren. Somebody at the counter there may remember whose tub it was."},
	&"margins": {"lead": &"margins", "number": 13518, "date": "Wednesday, 2 April", "head": "Boats in the Arrest Book", "under": "Inspector finds the paperwork in order, and afloat", "plate": &"margins",
		"text": ["PORT MAREN. An inspector who went through the arrest book of the harbour constabulary this week reports that the entries are complete, legible and correct. He then reports the margins.\n\nBeside a theft of coal there is a lugger. Beside a brawl there is a very fine cutter with all sails set. One charge of loitering runs over two pages, because of the schooner.",
			"The sergeant who keeps the book was asked about it and said that it is a long night at that desk. The inspector asked whether these were any particular boats. The sergeant shut the book.\n\nWe do not print the name, as nobody would tell us. The inspector recommends a second book. For the arrests."],
		"small": [["Shipping", "In: the noon ferry, at two. Out: the two o'clock, at noon."], ["Classes", "Drawing from nature, Thursdays. Nature is asked to be punctual."]],
		"ask": "The book lies on the desk of the constabulary in Port Maren. One may see it by asking politely, or by being written into it."},
	&"too_green": {"lead": &"too_green", "number": 6290, "date": "Thursday, 30 January", "head": "The Sea Stone of the Vespers", "under": "Blue, say the family. A lady disagrees", "plate": &"stone",
		"text": ["PORT MAREN. The Vesper family, jewellers, have shown their sea stone for one day, as they do every tenth year. It was found on this coast, it is the size of a plum, and it is described on its card as 'blue, as the sea is'.\n\nThe queue went round the corner. The stone was behind glass, the glass behind a rope, and the rope behind a Vesper.",
			"One visitor, a lady who had last seen it as a girl, said aloud that it used to be greener. There was a silence. The lamp was turned down and the public thanked for coming.\n\nThe family says that people remember colours badly. The lady says that she is a painter of doors, and has been paid for remembering colours for forty years."],
		"small": [["Fashion", "Hats will be worn on the head again."], ["Wanted", "Quiet person to wind clocks. Must not mind being told the time."]],
		"ask": "Vesper Jewellers in Port Maren still belongs to the family, and the card still says blue. One might ask to see the stone by daylight."},
	&"keeper": {"lead": &"keeper", "number": 11946, "date": "Monday, 12 January", "head": "Light Kept by Another Hand", "under": "Runa Agdasdottir has left, address unknown", "plate": &"light",
		"text": ["PORT MAREN. The light on the head has a new keeper. The old one, Runa Agdasdottir, put her keys on the table, trimmed the lamp, and went down the steps with one bag before the morning boat. That much was seen.\n\nNobody saw which boat. Three were in. All three masters say that they would have remembered, and look at their boots.",
			"The Harbour Trust thanks her for her service in one line, and has misspelt it. The woman who has the light now says only that Runa always finished what she wrote down, and began nothing without writing it down.\n\nThe lamp was lit at the usual minute that evening. It was noticed only because so many had come to look."],
		"small": [["Notices to mariners", "The bell buoy off the skerries is silent. Masters are asked to imagine it."], ["Thanks", "To whoever left coal at the lighthouse. You know who you are, and so do we."]],
		"ask": "There is a visitors' book at the lighthouse in Port Maren, in which everybody writes. That may mean everybody."},

	&"tram": {"number": 5118, "date": "Saturday, 1 August", "head": "Tram Arrives", "under": "Crowd had been told to expect it, and did", "plate": &"tram",
		"text": ["The first electric tram went up Court Hill at eleven this morning with the mayor on the front platform and eighty citizens on the rear one, which holds twenty.\n\nIt stopped twice: once for a goose and once for the mayor, who had left his speech at the bottom. The speech was fetched by the second tram, which thus became the first with a purpose.",
			"The company promises a car every ten minutes. An old gentleman in the Mercery promised to wait and see, sat down on the bench there, and was still seeing at dusk.\n\nHorses watched from the side streets. One of them, says its owner, has not looked so rested in years."],
		"small": [["Fares", "Up, one penny. Down, also one penny, though the hill does the work."], ["Lost property", "So far: eleven hats, a trombone, one of the mayor's shoes."]]},
	&"cat": {"number": 13902, "date": "Tuesday, 18 November", "head": "Library Cat Is Staff, Court Finds", "under": "Back pay to be settled in herring", "plate": &"cat",
		"text": ["COURT HILL. The city's auditor had objected to a line in the library's accounts: 'Mice, prevention of, one fish weekly'. He held that a cat cannot be employed, as it cannot sign.\n\nThe library produced the wage book. There was a paw in it, for every week of six years. In two places it had been initialled.",
			"The magistrate observed the cat for a quarter of an hour. She noted that it ignored questions, slept in office hours and could not be dismissed, and found that it was plainly a public servant.\n\nThe auditor has been given a reader's ticket. He is asked to stop feeding it. It has a contract."],
		"small": [["At the library", "Room 2 is closed while the cat is in it."], ["Mice", "No comment was received."]]},
	&"clock": {"number": 4406, "date": "Wednesday, 9 February", "head": "Town Clock Goes Backward", "under": "Council gains an hour, loses the minutes", "plate": &"clock",
		"text": ["For most of Tuesday the clock on Court Hill ran the wrong way. It was noticed at about two, and then at one.\n\nThe council was sitting beneath it. By its own dial the meeting ended before it had begun, and there is some doubt whether anything decided at it was. The new tax on chimneys is among the things in doubt.",
			"The clockmaker found a sandwich in the works, of a kind sold only in the council's own canteen. It had been there since the last tax on chimneys.\n\nTravellers are advised that the noon ferry left at noon. It was the noon that was somewhere else."],
		"small": [["Births", "To Mrs Aske, a boy, at half past four on Tuesday, or half past seven."], ["Sandwiches", "The canteen wishes to say that it was a good sandwich."]]},
	&"eels": {"number": 10117, "date": "Friday, 26 June", "head": "Eel Contest Ends in Law", "under": "The longest was two, says rival", "plate": &"eel",
		"text": ["SALTMARSH. The cup for the longest eel was won by Mr Brand with one metre and forty. It was handed back twenty minutes later, after his neighbour had walked round the table and counted the heads.\n\nMr Brand says that he had wondered why it was so quarrelsome.",
			"The judges asked for the rules. The rules had been used to wrap the runner-up. They were unwrapped and read aloud, and turn out to say only that the eel must be 'of good character'.\n\nThe cup stays in the smokehouse this year. So, by general consent, do all the eels."],
		"small": [["Recipe", "Take an eel. If it can be taken, it was not a Saltmarsh eel."], ["Prices", "Honey steady. Oilcloth firm. Eels indignant."]]},
	&"harrier": {"number": 8890, "date": "Monday, 3 April", "head": "Mr Harrier Retires from the Bank", "under": "Will be kept on the door", "plate": &"door",
		"text": ["Mr Harrier of Harrier & Lowe has retired after a career in which, his partner says, he lost nothing but an umbrella. He leaves to grow leeks.\n\nHis name will stay over the door. The letters are bronze, each weighs as much as a clerk, and the sum for new ones was read out at the farewell. Mr Harrier sat down. So did Mr Lowe.",
			"There were no speeches. Mr Lowe shook his hand and gave him a receipt for the key.\n\nThe firm wishes it to be known that nothing whatever will change. It wished the same in the year of the flood, when it paid out from a rowing boat, to the penny, and closed at half past four."],
		"small": [["Umbrella", "Still being looked for. Black."], ["Garden notes", "Leeks want patience, depth and a firm hand. Bankers do well with them."]]},
	&"bridge": {"number": 12704, "date": "Thursday, 14 October", "head": "A Bridge Is Considered", "under": "Committee sees the far side, on a clear day", "plate": &"bridge",
		"text": ["A committee has been formed to consider whether there might be a bridge over the sound. It met on the quay, looked across, and agreed that there was something there.\n\nThe ferrymen sent a delegation. They had no objection to a bridge, they said, as long as it left on the hour and one could be sick over the side.",
			"An engineer gave the length, the height and the cost. The committee wrote down the length and the height.\n\nAn old lady from Landfall asked what people would do once they were on the other side. She was told: the same as here. In that case, she said, she would like it to be a narrow one."],
		"small": [["Ferry", "The 5.15 is again the 5.40."], ["Bets", "On which year it will be finished. Apply at the Round Cup, with pencil."]]},
}


static func has(id: StringName) -> bool:
	return ALL.has(id)


static func lead_of(id: StringName) -> StringName:
	return ALL[id].get("lead", &"")


## The oldest first, as they lie in the drawers.
static func in_order() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(ALL.keys())
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return ALL[a].number < ALL[b].number)
	return out
