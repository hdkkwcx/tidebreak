class_name Messages
extends RefCounted
## What people send Ines, and what they say when she rings. A message arrives once the job named in `after` is done.

const CONTACTS := {
	&"teodor": {"name": "Teodor", "about": "Uncle. Answers on the ninth ring.", "from": &""},
	&"oduya": {"name": "Oduya", "about": "Night crane. Sees the whole harbour.", "from": &""},
	&"sloane": {"name": "Sloane", "about": "Marine parts, he says.", "from": &"", "until": &"ground_swell", "again": &"room_service"},
	&"lind": {"name": "Sergeant Lind", "about": "Constabulary. Brings sandwiches.", "from": &"shift_change"},
	&"tove": {"name": "Tove Dray", "about": "Motors, on Skelmar. Never lost a letter.", "from": &"first_crossing"},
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
	{"id": &"teodor_post", "with": &"teodor", "after": &"tidebreak", "lines": [
		["Teodor", "The bridge brought post. For your mother. I have not opened it. I have looked at it a good deal."]]},
	{"id": &"tove_key", "with": &"tove", "after": &"first_crossing", "lines": [
		["Tove", "Keep the key. Nobody has rented those rooms since my aunt described the plumbing."],
		["Ines", "I'm a mechanic."],
		["Tove", "Then you'll be happy there. There's an engine in the bath."]]},
	{"id": &"lind_nobody", "with": &"lind", "after": &"first_crossing", "lines": [
		["Lind", "I wrote to the Skelmar Constabulary about a Tomas Reil. They answered by return. They have never heard of me."]]},
	{"id": &"tove_scissors", "with": &"tove", "after": &"missing_page", "lines": [
		["Tove", "Osmund rang. He wants to know whether you will be needing him to be brave again, as he would like to lie down first."]]},
	{"id": &"sloane_return", "with": &"sloane", "after": &"missing_page", "lines": [
		["Sloane", "Miss Varga. A new number, a new island, the same coat. I have something for you, and this time I am not being paid for it."]]},
	{"id": &"oduya_sloane", "with": &"oduya", "after": &"room_service", "lines": [
		["Oduya", "You met WHO in a hotel?"],
		["Ines", "He was helpful."],
		["Oduya", "Count your fingers. Count them again on the way home."]]},
	{"id": &"tove_marsh", "with": &"tove", "after": &"room_service", "lines": [
		["Tove", "Saltmarsh, to count. I've driven past that marsh all my life and never asked who writes the boards."]]},
	{"id": &"teodor_letters", "with": &"teodor", "after": &"low_water", "lines": [
		["Teodor", "He counted the turns of the lamp. From there. All those years."],
		["Teodor", "She used to say that the light was for the boats. I never knew which boat."]]},
	{"id": &"lind_photograph", "with": &"lind", "after": &"closed_session", "lines": [
		["Lind", "Four hundred and twelve. I have read your photographs twice. I know one of the names. We were told that he had emigrated."]]},
	{"id": &"tove_dam", "with": &"tove", "after": &"closed_session", "lines": [
		["Tove", "The gauge house has smoke coming out of it all winter. We always said, nice that somebody lives up there."]]},
	{"id": &"tove_cousin", "with": &"tove", "after": &"head_of_water", "lines": [
		["Tove", "By water! He told you himself, on a window. My cousin will lend you his boat. He doesn't know it yet."]]},
	{"id": &"oduya_barge", "with": &"oduya", "after": &"head_of_water", "lines": [
		["Oduya", "Green barge going up The Cut at noon, empty and low in the water. You can't be both. I only see harbours, but I see them well."]]},
	{"id": &"teodor_brother", "with": &"teodor", "after": &"under_way", "lines": [
		["Teodor", "Is he eating?"],
		["Ines", "He ate four eggs and told me how long each one had been boiled."],
		["Teodor", "That is him. That is him!"]]},
	{"id": &"lind_rule", "with": &"lind", "after": &"under_way", "lines": [
		["Lind", "I have found something in their own rules. It is four hundred years old and one line long. Bring him, and bring him washed."]]},
	{"id": &"tove_after", "with": &"tove", "after": &"open_court", "lines": [
		["Tove", "Forty people outside the courts this morning, saying their names. Osmund has brought them a bench."]]},
	{"id": &"sloane_after", "with": &"sloane", "after": &"open_court", "lines": [
		["Sloane", "I find that I am in that register too, Miss Varga. Page nine. I had wondered why the tax people were so polite."]]},
	{"id": &"teodor_kettle", "with": &"teodor", "after": &"open_court", "lines": [
		["Teodor", "He has corrected the tide table in my kitchen. In ink. Come to dinner before he finds the clock."]]},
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
		&"first_crossing": "Bring the good spanners back when you visit. Yes, I noticed. And look at this letter.",
		&"missing_page": "No such person? I taught him to row. He was terrible. He existed a great deal.",
		&"low_water": "Marshes. He could never abide mud. Wear boots.",
		&"closed_session": "I read his letters again. I had to put the soup down.",
		&"head_of_water": "A dam. Of course they gave him a dam. He would have mended it for nothing.",
		&"under_way": "Bring him home, Ines. I will say nothing clever. Bring him home.",
		&"open_court": "I have aired the blue room. Twice.",
		&"": "Two of them at my table now, both right about everything. I have never been so happy. Hang up."},
	&"oduya": {
		&"slack_water": "All quiet from up here. One ferry, two gulls and a man arguing with a rope.",
		&"dead_reckoning": "Two patrol cars by the garage this morning. Gone now. Mostly.",
		&"shift_change": "Meet me at the safehouse. Wear something nobody would remember.",
		&"high_line": "Meet her at the cable car. Nobody hears a thing over that winding gear.",
		&"pressure_drop": "I looked up what geothermal steam does to people. Come to the safehouse, and wear gloves.",
		&"ground_swell": "Sloane is being charming. Count your fingers afterwards.",
		&"tidebreak": "The water turns tonight. So do we.",
		&"first_crossing": "I can see your light from up here. And the bridge. It's a very long way to go to be told no.",
		&"room_service": "Skelmar has forty cranes and not one of them waves. I don't trust it.",
		&"closed_session": "A court. At night. With a camera. You used to repair ferries.",
		&"under_way": "Barges can't turn and they can't stop. Neither can you, so that's fair.",
		&"open_court": "I've taken the day off. First one in six years. Make it a good one.",
		&"": "Two lights at the lighthouse tonight. Good night, all of you."},
	&"sloane": {
		&"slack_water": "Miss Varga. Speak to your uncle first. I never come between family.",
		&"dead_reckoning": "I would so much rather you had not opened anything. You have not opened anything?",
		&"ground_swell": "The garage. I shall be the one in the good coat.",
		&"low_water": "I do not go to marshes, Miss Varga. I once lost a shoe and a partner in one.",
		&"closed_session": "Vail dines at eight and sleeps at ten. A man of habit is such a gift to others.",
		&"head_of_water": "Heights, now? You do vary it.",
		&"under_way": "I believe the green barge used to be mine. Do mind the paint.",
		&"open_court": "I shall be in the public seats. For once I should like to see how it ends.",
		&"": "Marine parts, Miss Varga. Only marine parts. You may look inside every one."},
	&"lind": {
		&"high_line": "Not on the phone. At the cable car.",
		&"pressure_drop": "I did not suggest the power station. Remember that I did not suggest it.",
		&"lee_shore": "The lighthouse. Go before the weather does.",
		&"tidebreak": "I can keep two cars looking the wrong way. There are nine.",
		&"first_crossing": "Inspector Lind. No, I am still getting used to it as well.",
		&"missing_page": "I have no powers on Skelmar. I do have a telephone and a very dull voice. Use me.",
		&"room_service": "Sloane? I have a file on Sloane as thick as a brick. Do enjoy your coffee.",
		&"closed_session": "After dark, Court 1. I never said it, and I will not be saying it again.",
		&"head_of_water": "I cannot send anyone. I can tell you that six of theirs signed out mountain boots.",
		&"under_way": "Water is nobody's district. I looked it up. Go.",
		&"open_court": "Court sits at half past nine. Be loud, be early and be through the door.",
		&"": "Four hundred and twelve cases to open. I have bought a second chair."},
	&"tove": {
		&"missing_page": "Dray and Daughter. I'm the daughter. The library's on Court Hill, up from the tram.",
		&"room_service": "The Sound Hotel? Their coffee costs what I charge for brakes.",
		&"low_water": "Watch the boards. I've pulled nine cars out of that marsh and two of them were the same man.",
		&"closed_session": "I'll leave the lamp on over the garage. If anyone asks, I'm doing accounts.",
		&"head_of_water": "Second gear going up, first coming down. Brakes are for decoration on that road.",
		&"under_way": "The boat's under the quay, rungs in the wall. If my cousin shouts, wave.",
		&"open_court": "I've put a clean blanket in the back for him and a jack under the seat for you.",
		&"": "Business is good. Everybody wants their old name painted back on their van."},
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
	if CONTACTS[id].has("until") and finished.has(CONTACTS[id].until) and not finished.has(CONTACTS[id].get("again", &"")):
		return "Ines: Number not in use. Of course it isn't."
	var lines: Dictionary = CALLS[id]
	return "%s: %s" % [CONTACTS[id].name, lines.get(Story.next(finished), lines.values()[0])]
