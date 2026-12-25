class_name StoryTwo
extends RefCounted
## Chapter two, on Skelmar: eight jobs about Tomas Reil, who was taken off the last ferry thirty-one years ago. The court of Skelmar
## does not lock people up. It strikes them out of its register, and from then on nobody may write their name down.
##
## Steps are those of Story and Mission. Nothing here needs the twenty-four letters to be read, but whoever has read them knows more.

const ORDER: Array[StringName] = [
	&"first_crossing", &"missing_page", &"room_service", &"low_water",
	&"closed_session", &"head_of_water", &"under_way", &"open_court",
]

const LAW := OldCitySites.LAW_FLOOR
const BOOKS := OldCitySites.BOOK_FLOOR
const ROOF := MeridianHouse.DECK + MeridianHouse.FLOOR
const IN := Vector3(0, 0, 1.3)  # undoes Story.STAND, for places measured from the front of a plot

## Where the register lies: behind the judges' bench. Then the rounds of the two on watch: x and z from the front of the plot.
const REGISTER := Vector3(1.2, LAW + 0.6, 33.85) + IN
const WATCH: Array[PackedVector2Array] = [
	[Vector2(4.6, 30.4), Vector2(-4.4, 30.4)],
	[Vector2(0, 27.4), Vector2(0, 22.8), Vector2(2.6, 19.9), Vector2(-3.4, 19.9), Vector2(-3.0, 22.6), Vector2(0, 22.8)],
]

const MISSIONS: Dictionary[StringName, Dictionary] = {
	&"first_crossing": {
		"title": "First Crossing", "reward": 3000, "start": &"boatyard",
		"steps": [
			{"goal": "Talk to Teodor at the boatyard", "kind": "use", "place": &"boatyard", "radius": 4.0, "seconds": 0.4,
				"after": [["Teodor", "They open the bridge, and the first thing over it is post. For your mother."],
					["Ines", "It's a tide table. For the marshes on Skelmar. All worked out by hand."],
					["Teodor", "Look at the twentieth of December."],
					["Ines", "Somebody has put an exclamation mark."],
					["Teodor", "I only ever knew one man who used them one at a time."]]},
			{"goal": "Cross the bridge to Dray & Daughter in Landfall", "kind": "reach", "place": &"landfall_garage", "radius": 14.0, "by_car": true, "checkpoint": true,
				"lines": [["Teodor", "Ask for Dray, over at Landfall. That family has never lost a letter."]]},
			{"goal": "Talk to Tove Dray", "kind": "use", "place": &"landfall_garage", "offset": Vector3(1.6, 0, 0), "radius": 4.0, "seconds": 0.6, "meets": &"tove", "stands": [Vector3(0.2, 0, -1.0), -60.0],
				"after": [["Tove", "Hesna Dray was my grandmother. She lost twenty-four keys in her life and not one letter."],
					["Ines", "I'm looking for the man who wrote this. Tomas Reil."],
					["Tove", "Then ask at the town hall, up on Court Hill. Watch the clerk's face, not her mouth."]]},
			{"goal": "Go to the town hall on Court Hill", "kind": "reach", "place": &"town_hall", "radius": 13.0, "checkpoint": true},
			{"goal": "Ask for Tomas Reil at the town hall", "kind": "use", "place": &"town_hall", "offset": Vector3(0, 0, 2.6), "radius": 3.6, "seconds": 2.0,
				"after": [["Clerk", "Reil. R, E, I, L. No such person."],
					["Ines", "He moved away? He died?"],
					["Clerk", "You misunderstand me, miss. No such person."]]},
			{"goal": "Leave the car and take tram 2 to Mercery Cross", "kind": "reach", "place": &"mercery_plaza", "offset": Vector3(0, 0, 8.0), "radius": 34.0, "on_foot": true, "checkpoint": true,
				"lines": [["Tove", "Two grey coats by your car, both reading the same page of one newspaper. Take the tram."]]},
			{"goal": "Deal with the grey coats", "kind": "flag", "flag": &"guard_down", "count": 3, "guards": 3, "armed": &"wrench", "checkpoint": true,
				"lines": [["Tove", "They have taken the tram as well. How modern of them."]]},
			{"goal": "Go to the rooms at Landfall", "kind": "reach", "place": &"landfall_home", "radius": 8.0, "checkpoint": true,
				"lines": [["Tove", "There are rooms over the lane here. The key is under the only brick that looks guilty."]]},
		],
	},
	&"missing_page": {
		"title": "The Missing Page", "reward": 3500, "start": &"landfall_home",
		"steps": [
			{"goal": "Go to the library on Court Hill", "kind": "reach", "place": &"library", "radius": 12.0, "until": &"day",
				"lines": [["Tove", "Osmund at the library keeps every newspaper there ever was. He also keeps quiet, so ask him nicely."]]},
			{"goal": "Ask Osmund for the paper of the 21st of December", "kind": "use", "place": &"library", "offset": Vector3(-4.6, BOOKS, 13.0), "radius": 3.0, "seconds": 3.0, "checkpoint": true,
				"after": [["Osmund", "The twenty-first. Somebody was here before you, with very good scissors."],
					["Osmund", "The court sends a man. He borrows a page and he returns a hole."],
					["Ines", "When was he here last?"],
					["Osmund", "He is just getting into his car."]]},
			{"goal": "Follow the court's man without being noticed", "kind": "flag", "flag": &"followed", "place": &"library", "shadow": &"saloon", "to": &"container_depot", "checkpoint": true,
				"lines": [["Osmund", "Not too close. For people who cut up newspapers they are very suspicious."]]},
			{"goal": "See what he brought to Sound Freight", "kind": "use", "place": &"container_depot", "radius": 4.5, "seconds": 2.5, "checkpoint": true,
				"after": [["Ines", "He gave it to a driver. There's a whole lorry of paper in there, going out as scrap."],
					["Tove", "Sound Freight doesn't carry paper. There's no weight in it."],
					["Ines", "There is in this."]]},
			{"goal": "Lose the constables", "kind": "escape", "heat": 2, "checkpoint": true, "lines": [["Tove", "Somebody has rung somebody. Drive."]]},
			{"goal": "Go back to Dray & Daughter", "kind": "reach", "place": &"landfall_garage", "radius": 12.0},
		],
	},
	&"room_service": {
		"title": "Room Service", "reward": 4000, "start": &"landfall_garage",
		"steps": [
			{"goal": "Go to the Sound Hotel", "kind": "reach", "place": &"grand_hotel", "radius": 12.0,
				"lines": [["Sloane", "Miss Varga. I hear you are asking after people who do not exist. I used to sell them their shoes."],
					["Sloane", "The Sound Hotel, if you would. Do bring the grudge, I should hate you to feel undressed."]]},
			{"goal": "Hear what Sloane has to say", "kind": "use", "place": &"grand_hotel", "offset": Vector3(4.2, 0.05, 13.4), "radius": 3.2, "seconds": 0.6, "meets": &"sloane", "stands": [Vector3(5.4, 0.05, 14.6), 45.0], "checkpoint": true,
				"after": [["Sloane", "Four times a year a lorry leaves Sound Freight with all the paper the court would rather not have. It is burnt at the water works."],
					["Ines", "Why tell me?"],
					["Sloane", "I sold you once, and I have felt overpaid ever since. It leaves tonight."]]},
			{"goal": "Go back to Sound Freight", "kind": "reach", "place": &"container_depot", "radius": 20.0, "checkpoint": true},
			{"goal": "Deal with the men in the yard", "kind": "flag", "flag": &"guard_down", "count": 5, "guards": 5, "checkpoint": true},
			{"goal": "Take the court's lorry", "kind": "flag", "flag": &"in_wheels", "place": &"container_depot", "wheels": &"lorry", "checkpoint": true,
				"lines": [["Tove", "It drives like a house. Think of the corners before they think of you."]]},
			{"goal": "Shake off the constables", "kind": "escape", "heat": 3, "needs_wheels": true},
			{"goal": "Hide the lorry at the Landfall lorry park", "kind": "reach", "place": &"lorry_park", "offset": Vector3(0, 0, 9.0), "radius": 24.0, "by_car": true, "slow": true, "needs_wheels": true,
				"lines": [["Tove", "Where does one hide a lorry? Among lorries."]]},
			{"goal": "Go through the papers", "kind": "use", "place": &"lorry_park", "offset": Vector3(0, 0, 4.0), "radius": 14.0, "seconds": 4.0, "checkpoint": true,
				"after": [["Ines", "Names. Hundreds of them, each with a line ruled through it, and a date."],
					["Ines", "Reil, T., engineer. Struck out on the 21st of December. Sent to Saltmarsh, to count."],
					["Tove", "To count what?"],
					["Ines", "Water."]]},
		],
	},
	&"low_water": {
		"title": "Low Water", "reward": 4500, "start": &"landfall_garage",
		"steps": [
			{"goal": "Drive to the marsh causeway", "kind": "reach", "place": &"marsh_gate", "radius": 16.0,
				"lines": [["Tove", "Ask for Mette, on the outer bank. She has buried two husbands and one doctor out there."],
					["Tove", "And read the boards. The sea shuts that road twice a day, and it doesn't ring first."]]},
			{"goal": "Wait until the water is off the road", "kind": "wait", "seconds": 1.0, "until": &"ebb", "checkpoint": true},
			{"goal": "Cross to the stilt houses", "kind": "reach", "place": &"stilts_shore", "radius": 12.0},
			{"goal": "Talk to Mette", "kind": "use", "place": &"stilts_shore", "offset": Vector3(0, 0, 0.6), "radius": 4.0, "seconds": 1.0, "meets": &"mette", "stands": [Vector3(1.4, 0, 0.2), 20.0], "checkpoint": true,
				"after": [["Mette", "The counting man. He came with one coat and asked me what time the water was. I said, wet."],
					["Mette", "Nineteen winters he did our tables. We paid him in eels. Nobody has drowned out here since."],
					["Ines", "Where is he?"],
					["Mette", "They came for him. The dam wanted a man who can count, and whom nobody would miss. He left you this tin."],
					["Ines", "He didn't know I existed."],
					["Mette", "He said there would be somebody. He had worked it out."]]},
			{"goal": "Get back over the causeway before the sea does", "kind": "reach", "place": &"marsh_gate", "radius": 14.0, "until": &"flood", "limit": 130.0, "checkpoint": true,
				"lines": [["Mette", "Now you have let me talk. Look at the board, girl. Run."]]},
			{"goal": "Read what is in the tin, at the rooms in Landfall", "kind": "use", "place": &"landfall_home", "radius": 4.0, "seconds": 3.0, "checkpoint": true,
				"after": [["Ines", "Letters. One a year, always the same night, all of them to a lighthouse."],
					["Ines", "\"They will not post these, since nobody has written them. I write them anyway.\""],
					["Ines", "\"On clear nights I can see the lamp from here. I count the turns. So I know that you are there.\""]]},
		],
	},
	&"closed_session": {
		"title": "Closed Session", "reward": 5000, "start": &"landfall_home",
		"steps": [
			{"goal": "Go to the law courts after dark", "kind": "reach", "place": &"law_courts", "offset": Vector3(0, 0, 5.0), "radius": 12.0, "until": &"night",
				"lines": [["Lind", "Inspector Lind, a long way off her beat. I asked their Registrar, Vail, for the file. He sent me an empty page with a stamp on it."],
					["Lind", "The register itself lies in Court 1, behind the bench. I did not say that, and I certainly did not say after dark."]]},
			{"goal": "Photograph the closed register in Court 1", "kind": "use", "place": &"law_courts", "offset": REGISTER, "radius": 1.2, "seconds": 4.0, "checkpoint": true,
				"sentries": WATCH, "armed": &"wrench", "room": &"law_courts", "floor": LAW,
				"lines": [["Lind", "Two men inside. One keeps to the bench, one walks in and out of the hall. The pews are high enough to kneel behind."]],
				"after": [["Ines", "Four hundred and twelve names, all struck out by the same hand. E. Vail."],
					["Ines", "And one line in pencil. \"Reil, T. Gauge house, Glassback dam. Until no longer needed.\""]]},
			{"goal": "Slip out of the law courts unseen", "seen_goal": "Fight off the court's men", "kind": "slip", "place": &"law_courts", "offset": Vector3(0, LAW, 24.0), "radius": 30.0,
				"bonus": 800, "unseen": [["Lind", "The night book of the court says: nothing to report. I should like to frame it. There is eight hundred in it for you."]]},
			{"goal": "Go back to the rooms at Landfall", "kind": "reach", "place": &"landfall_home", "radius": 8.0},
		],
	},
	&"head_of_water": {
		"title": "Head of Water", "reward": 6000, "start": &"landfall_garage",
		"steps": [
			{"goal": "Drive up to the Glassback dam", "kind": "reach", "place": &"dam_road", "radius": 16.0, "by_car": true,
				"lines": [["Tove", "Through the tunnel and up the bends until you reach the water. If the water reaches you, you've missed one."]]},
			{"goal": "Knock at the gauge house on the dam", "kind": "use", "place": &"dam_crest", "offset": Vector3(0, 0, 1.6), "radius": 3.0, "seconds": 2.0, "checkpoint": true,
				"after": [["Ines", "The stove is warm. One chair, one cup, and a wall of sums."],
					["Ines", "He has written on the window. \"Moved tonight, by water. They forget who makes the tide tables!\""]]},
			{"goal": "Hold the dam against the court's men", "kind": "flag", "flag": &"guard_down", "count": 6, "guards": 6, "checkpoint": true,
				"lines": [["Vail", "Miss Varga. You are looking for a clerical error, and you are standing on it."]]},
			{"goal": "Shake off the constables", "kind": "escape", "heat": 3, "checkpoint": true, "lines": [["Tove", "They're coming up the bends in a row, like ducks. Is there another way down?"]]},
			{"goal": "Go back to Dray & Daughter", "kind": "reach", "place": &"landfall_garage", "radius": 12.0, "checkpoint": true},
		],
	},
	&"under_way": {
		"title": "Under Way", "reward": 7000, "start": &"landfall_garage",
		"steps": [
			{"goal": "Go to the quay in The Cut", "kind": "reach", "place": &"canal_quay", "radius": 9.0, "until": &"high",
				"lines": [["Tove", "By water means the canal, and the canal means high tide. They'll be under the bridges within the hour."],
					["Tove", "My cousin keeps a boat below the quay. He'll be cross. He's always cross."]]},
			{"goal": "Take the boat below the quay", "kind": "board", "place": &"canal_quay", "lies": &"canal_boat", "boat": &"tern", "checkpoint": true},
			{"goal": "Follow the court's barge down the canal", "kind": "reach", "place": &"canal_end", "radius": 26.0, "afloat": true, "barge": true, "limit": 170.0,
				"lines": [["Tove", "Green barge, no name on it. Of course there's no name on it."]]},
			{"goal": "Deal with the men on the quay", "kind": "flag", "flag": &"guard_down", "count": 5, "guards": 5, "place": &"canal_end", "keeps_barge": true, "checkpoint": true,
				"lines": [["Ines", "They've tied up at the last quay. They're waiting for somebody."]]},
			{"goal": "Break the lock on the barge", "kind": "use", "place": &"canal_end", "radius": 5.0, "seconds": 3.0, "keeps_barge": true, "checkpoint": true},
			{"goal": "Talk to the man from the barge", "kind": "use", "place": &"canal_end", "radius": 6.0, "seconds": 0.6, "meets": &"tomas", "stands": [Vector3(1.2, 0, -0.6), -70.0], "keeps_barge": true,
				"after": [["Tomas", "You are eleven minutes later than I had worked out. Was it the third bridge?"],
					["Ines", "I'm Ines. I'm Judit's."],
					["Tomas", "July. Yes. I have checked the working many times."],
					["Tomas", "It is correct."]]},
			{"goal": "Drive Tomas to the rooms at Landfall", "kind": "reach", "place": &"landfall_home", "radius": 12.0, "by_car": true, "with": &"tomas", "leaves": &"tourer", "checkpoint": true,
				"lines": [["Tove", "There's a car on the quay with the key in it. Don't scratch it. It's not ours."],
					["Tomas", "One winter the lamp turned as it always had, but it was a different hand. I noticed on the first night."],
					["Ines", "Eleven years ago. She kept it in until then."],
					["Tomas", "Yes. I counted."]]},
		],
	},
	&"open_court": {
		"title": "Open Court", "reward": 14000, "start": &"landfall_home",
		"steps": [
			{"goal": "Drive Tomas to the law courts", "kind": "reach", "place": &"law_courts", "radius": 16.0, "by_car": true, "with": &"tomas", "leaves": &"tourer", "heat": 4, "limit": 420.0, "until": &"sitting",
				"lines": [["Lind", "Their own oldest rule: a man who stands up in open court and says his name must be written down. They never struck that one out."],
					["Lind", "Every car in the capital has been told to stop you before he can."]]},
			{"goal": "Clear the steps of the law courts", "kind": "flag", "flag": &"guard_down", "count": 8, "guards": 8, "clears_heat": true, "checkpoint": true},
			{"goal": "Stand with Tomas in Court 1", "kind": "use", "place": &"law_courts", "offset": Vector3(0, LAW, 30.4), "radius": 3.0, "seconds": 2.0, "meets": &"tomas", "stands": [Vector3(-1.2, LAW, 30.5), 180.0], "checkpoint": true,
				"after": [["Clerk", "Your name, for the record?"],
					["Tomas", "Tomas Reil. Engineer. Present."],
					["Clerk", "It is... yes. It is written."],
					["Osmund", "Would you say the others too? I have four hundred and eleven, and I know them by heart."]]},
			{"goal": "Go up to the roof terrace of Meridian House", "kind": "reach", "place": &"meridian_terrace", "radius": 13.0, "checkpoint": true,
				"lines": [["Lind", "Vail has the old register, and he has taken it up Meridian House. Paper burns well in a wind."],
					["Tove", "The lift is at the back of the lobby. Try to look as if you own shares."]]},
			{"goal": "Get past Vail's men", "kind": "flag", "flag": &"guard_down", "count": 6, "guards": 6, "checkpoint": true},
			{"goal": "Take the register from Vail", "kind": "use", "place": &"meridian_terrace", "offset": Vector3(-1.0, 0, -4.6), "radius": 3.6, "seconds": 1.5, "meets": &"vail", "stands": [Vector3(-1.0, 0, -7.0), 180.0],
				"after": [["Vail", "We never harmed a soul, Miss Varga. We only stopped writing them down."],
					["Ines", "How do you spell your name?"],
					["Vail", "V, A, I, L."],
					["Ines", "No such person."]]},
			{"goal": "Take Tomas over the bridge to the lighthouse", "kind": "reach", "place": &"lighthouse", "radius": 16.0, "by_car": true, "with": &"tomas", "leaves": &"tourer", "clears_heat": true, "checkpoint": true,
				"lines": [["Tomas", "I should like to see it from the other side."]]},
			{"goal": "Light the lamp", "kind": "use", "place": &"lighthouse", "radius": 4.0, "seconds": 2.0, "meets": &"tomas", "stands": [Vector3(1.5, 0, -1.2), 60.0], "until": &"dusk",
				"after": [["Ines", "High water in ten minutes."],
					["Tomas", "Eleven."],
					["Ines", "I'll check the working."]]},
		],
	},
}


## Spots the story needs that are no places of their own. Each looks away from what it belongs to, as the front of a plot does.
static func mark(places: Dictionary[StringName, Transform3D], map: SkelmarMap) -> void:
	var facing := func(at: Vector3, back: Vector3) -> Transform3D:  # +Z towards what stands behind
		return Transform3D(Basis.looking_at(Vector3(-back.x, 0, -back.z).normalized(), Vector3.UP), at)
	var middle := SkelmarMap.at(Glassback.arch(GAUGE))
	var lake := SkelmarMap.at(Glassback.arch(GAUGE, -10.0))
	places[&"dam_crest"] = facing.call(Vector3(middle.x, Glassback.CREST, middle.y), Vector3(lake.x - middle.x, 0, lake.y - middle.y))
	var shore := SkelmarMap.at(Glassback.B + Vector2(20.0, -2.0))
	places[&"dam_road"] = facing.call(Vector3(shore.x, map.height(shore.x, shore.y), shore.y), Vector3(-1, 0, 0))
	var gate := map.graph.junctions[map.names["X5"]]
	places[&"marsh_gate"] = facing.call(gate, Vector3(0, 0, -1))
	var side := 1.0
	for spot: Array in [[&"canal_quay", QUAY_AT], [&"canal_end", QUAY_END]]:
		var edge := CanalQuay.edge(spot[1], side, 2.4)
		places[spot[0]] = facing.call(edge.origin, edge.basis.z)
	places[&"canal_boat"] = _afloat(QUAY_AT, side)
	places[&"canal_barge"] = _afloat(QUAY_END, side)
	places[&"meridian_terrace"] = map.places[MeridianHouse.PLACE] * Transform3D(Basis.IDENTITY, Vector3(0, ROOF, 15.0) + IN)


const GAUGE := 27.5 / Glassback.STEPS  # the round house nearer to the road
# Between the barges that always lie there, in metres of Skelmar's own scale from north to south.
const QUAY_AT := -80.0
const QUAY_END := 688.0
const BARGE_FROM := QUAY_AT + 75.0


## Beside the quay wall, bow to the south.
static func _afloat(z: float, side: float) -> Transform3D:
	var edge := CanalQuay.edge(z, side, -2.6)
	var ahead := CanalQuay.edge(z + 5.0, side, -2.6)
	var way := ahead.origin - edge.origin
	return Transform3D(Basis.looking_at(Vector3(way.x, 0, way.z), Vector3.UP), Vector3(edge.origin.x, 0, edge.origin.z))
