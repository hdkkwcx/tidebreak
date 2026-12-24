class_name Messages
extends RefCounted
## What people send Ines, and what they say when she rings. A message arrives once the job named in `after` is done.

const CONTACTS := {
	&"teodor": {"name": "Teodor", "about": "Uncle. Answers on the ninth ring.", "from": &""},
	&"oduya": {"name": "Oduya", "about": "Night crane. Sees the whole harbour.", "from": &""},
	&"sloane": {"name": "Sloane", "about": "Marine parts, he says.", "from": &"", "until": &"ground_swell"},
	&"lind": {"name": "Sergeant Lind", "about": "Constabulary. Brings sandwiches.", "from": &"shift_change"},
}

## with: contact, after: finished job ("" for the start), lines: [who, words].
const LIST: Array[Dictionary] = [
	{"id": &"teodor_letter", "with": &"teodor", "after": &"", "lines": [
		["Teodor", "Another letter from the Trust. Come by the yard when you can. No hurry. Some hurry."]]},
	{"id": &"sloane_offer", "with": &"sloane", "after": &"", "lines": [
		["Sloane", "Miss Varga. One van, one evening, six hundred marks. I hear you have a bill."],
		["Ines", "You hear a lot."],
		["Sloane", "It is most of my trade."]]},
	{"id": &"oduya_night", "with": &"oduya", "after": &"", "lines": [
		["Oduya", "From up here your yard is the only light on the west quay. Go to bed."],
		["Ines", "From down here your crane is the only one moving. You go to bed."]]},
	{"id": &"sloane_thanks", "with": &"sloane", "after": &"slack_water", "lines": [
		["Sloane", "Punctual to the minute. One crate stayed at the garage, by oversight. Do leave it shut."]]},
	{"id": &"oduya_charges", "with": &"oduya", "after": &"dead_reckoning", "lines": [
		["Oduya", "Asked around about survey charges. Everyone went quiet in the same way."],
		["Oduya", "The terminal office has a ledger. The shift changes at six. I can get you a vest."]]},
	{"id": &"teodor_vest", "with": &"teodor", "after": &"shift_change", "lines": [
		["Teodor", "A crane driver tells me you hit three men with a wrench."],
		["Ines", "It was a busy shift."],
		["Teodor", "Eat something."]]},
	{"id": &"lind_first", "with": &"lind", "after": &"shift_change", "lines": [
		["Lind", "You do not know this number. I know about the ledger. Meet me at the lower cable car station."]]},
	{"id": &"lind_eleven", "with": &"lind", "after": &"high_line", "lines": [
		["Lind", "Eleven yards on one line across the map. Lines like that have something under them."],
		["Lind", "The old plans are at the power station. I cannot ask for them. You could."]]},
	{"id": &"oduya_scenery", "with": &"oduya", "after": &"pressure_drop", "lines": [
		["Oduya", "We are not scenery! I had honestly made peace with being scenery."]]},
	{"id": &"sloane_garage", "with": &"sloane", "after": &"pressure_drop", "lines": [
		["Sloane", "I have something for you regarding Mr Wren. The garage, at your convenience. Come alone, if you would."]]},
	{"id": &"teodor_ward", "with": &"teodor", "after": &"ground_swell", "lines": [
		["Teodor", "They have given me a bed by the window. I can see the slip from here. What is left of it."],
		["Ines", "The slip is stone. We build the rest again."],
		["Teodor", "We. Good."]]},
	{"id": &"lind_light", "with": &"lind", "after": &"ground_swell", "lines": [
		["Lind", "Photographs are not enough for a magistrate. His own hand would be. Start at the hospital, I will meet you there."]]},
	{"id": &"oduya_ferry", "with": &"oduya", "after": &"lee_shore", "lines": [
		["Oduya", "Last ferry tomorrow. Every constable in the city has the terminal on their list."],
		["Oduya", "I have the big crane. Just saying."]]},
	{"id": &"lind_after", "with": &"lind", "after": &"tidebreak", "lines": [
		["Lind", "The magistrate read it twice, then asked for a chair. I am told I am an inspector now."]]},
	{"id": &"teodor_after", "with": &"teodor", "after": &"tidebreak", "lines": [
		["Teodor", "The Trust sent a letter. An apology. I have not lit the stove with it yet."],
		["Ines", "Frame it."]]},
]

## What each says on the phone, by the next job to do. "" is for when the story is over; a missing entry falls back to the first line.
const CALLS := {
	&"teodor": {
		&"slack_water": "The kettle is on and the bill is on the table. Come to the yard.",
		&"dead_reckoning": "Whatever that man left at the garage, I do not want it in my yard.",
		&"high_line": "A policewoman asked for you by name. She was polite. I did not like it.",
		&"ground_swell": "You sound tired. Come home by way of dinner.",
		&"lee_shore": "I am fine. The soup is not fine. I am fine.",
		&"tidebreak": "Whatever happens at the terminal, the yard was only ever wood.",
		&"": "Bring the good spanners back when you visit. Yes, I noticed."},
	&"oduya": {
		&"slack_water": "All quiet from up here. One ferry, two gulls and a man arguing with a rope.",
		&"dead_reckoning": "Two patrol cars by the garage this morning. Gone now. Mostly.",
		&"shift_change": "Meet me at the safehouse. Wear something nobody would remember.",
		&"high_line": "Meet her at the cable car. Nobody hears a thing over that winding gear.",
		&"pressure_drop": "I looked up what geothermal steam does to people. Come to the safehouse, and wear gloves.",
		&"ground_swell": "Sloane is being charming. Count your fingers afterwards.",
		&"tidebreak": "The water turns tonight. So do we.",
		&"": "I can see your light from up here. Good night, Ines."},
	&"sloane": {
		&"slack_water": "Miss Varga. Speak to your uncle first. I never come between family.",
		&"dead_reckoning": "I would so much rather you had not opened anything. You have not opened anything?",
		&"ground_swell": "The garage. I shall be the one in the good coat."},
	&"lind": {
		&"high_line": "Not on the phone. At the cable car.",
		&"pressure_drop": "I did not suggest the power station. Remember that I did not suggest it.",
		&"lee_shore": "The lighthouse. Go before the weather does.",
		&"tidebreak": "I can keep two cars looking the wrong way. There are nine.",
		&"": "Inspector Lind. No, I am still getting used to it as well."},
}


## Messages that have arrived, oldest first.
static func received(finished: Array[StringName]) -> Array[Dictionary]:
	return LIST.filter(func(entry: Dictionary) -> bool: return entry.after == &"" or finished.has(entry.after))


static func unread(profile: Profile) -> Array[Dictionary]:
	return received(profile.finished).filter(func(entry: Dictionary) -> bool: return not profile.read.has(entry.id))


## People whose number Ines has now.
static func contacts(finished: Array[StringName]) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in CONTACTS:
		if CONTACTS[id].from == &"" or finished.has(CONTACTS[id].from):
			out.append(id)
	return out


## What is heard when she rings someone.
static func call_line(id: StringName, finished: Array[StringName]) -> String:
	if CONTACTS[id].has("until") and finished.has(CONTACTS[id].until):
		return "Ines: Number not in use. Of course it isn't."
	var lines: Dictionary = CALLS[id]
	return "%s: %s" % [CONTACTS[id].name, lines.get(Story.next(finished), lines.values()[0])]
