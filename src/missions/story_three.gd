class_name StoryThree
extends RefCounted
## Chapter three, about Sollen Field: three jobs. The old register had one line in it that was no person but a parish, with sixty-four
## households. The court struck it out so that nobody would ask what was built there.
##
## Steps are those of Story and Mission. New here are flags that Stage raises: on_base, off_base (away, with nobody after her), in_craft and
## down_safe. craft: the step is about one of the garrison's helicopters, needs_craft: it has to stay whole. plane: what the cargo plane does,
## &"stands", &"leaves" or &"stopped"; while a step has one, the timetable leaves it alone.

const ORDER: Array[StringName] = [&"empty_water", &"borrowed_wings", &"last_load"]

const BOOKS := OldCitySites.BOOK_FLOOR
const DESK := Vector3(-4.6, BOOKS, 13.0)  # Osmund's, in the library
const IN := StoryTwo.IN
const LOOKOUT := 120.0  # metres along the road to Sollen
const HOLD := Vector3(0, 0, 9.6)  # behind the plane, at the foot of its ramp

const MISSIONS: Dictionary[StringName, Dictionary] = {
	&"empty_water": {
		"title": "Empty Water", "reward": 9000, "start": &"library",
		"steps": [
			{"goal": "Ask Osmund what he has found", "kind": "use", "place": &"library", "offset": DESK, "radius": 3.0, "seconds": 1.0,
				"after": [["Osmund", "Four hundred and twelve lines, and I have found them all a person. Except one."],
					["Osmund", "\"Sollen. Parish. Sixty-four households.\" Struck out in an afternoon."],
					["Ines", "You can't strike out a place."],
					["Osmund", "The chart shows water there. I thought so too, until I asked who draws the chart."]]},
			{"goal": "Look out to sea from the east end of Long Acre, by night", "kind": "reach", "place": &"acre_end", "radius": 14.0, "until": &"night", "checkpoint": true,
				"after": [["Ines", "There are lights. Two rows of them, dead straight, for two kilometres. On open water."],
					["Osmund", "Then somebody pays the bill for them. That is always a good place to start."]]},
			{"goal": "Follow the road that is on no chart", "kind": "flag", "flag": &"on_base", "place": &"field_gate",
				"lines": [["Ines", "The road goes on past the last sign. It just doesn't say where."]]},
			{"goal": "Find the parish roll in the field office", "kind": "use", "place": &"field_office", "offset": Vector3(-5.0, 0.05, 14.8) + IN, "radius": 1.9, "seconds": 3.0, "checkpoint": true,
				"lines": [["Osmund", "Soldiers? Then there will be an office, and in the office a drawer nobody may open. They label those."],
					["Osmund", "I am told nobody looks twice at a uniform. Or at a lorry."]],
				"after": [["Ines", "\"Sollen, moved to the marsh, 212 souls. Reason: none needed.\" With all their names."],
					["Ines", "Half of them are called Mette."]]},
			{"goal": "Get off the island and shake them off", "kind": "flag", "flag": &"off_base", "place": &"acre_end", "checkpoint": true},
			{"goal": "Take the roll to Osmund at the library", "kind": "use", "place": &"library", "offset": DESK, "radius": 3.0, "seconds": 1.0, "checkpoint": true,
				"after": [["Osmund", "Mette of the stilt houses told me she was born \"further out\". I took it for a manner of speaking."],
					["Osmund", "This is a copy. The deeds themselves will be out there still. I should be quick. They know the drawer is empty."]]},
		],
	},
	&"borrowed_wings": {
		"title": "Borrowed Wings", "reward": 12000, "start": &"landfall_garage",
		"steps": [
			{"goal": "Talk to Tove Dray", "kind": "use", "place": &"landfall_garage", "offset": Vector3(1.6, 0, 0), "radius": 4.0, "seconds": 0.6, "meets": &"tove", "stands": [Vector3(0.2, 0, -1.0), -60.0],
				"after": [["Tove", "They'll be watching the road now. And the water. That leaves up."],
					["Ines", "I mend ferries, Tove."],
					["Tove", "A helicopter is a ferry with its propeller on wrong. They have five. Would they miss one?"]]},
			{"goal": "Get onto Sollen Field", "kind": "flag", "flag": &"on_base", "place": &"field_gate", "checkpoint": true},
			{"goal": "Take one of the garrison's helicopters", "kind": "flag", "flag": &"in_craft", "place": &"field_pads", "craft": true, "checkpoint": true,
				"lines": [["Tove", "Three on the pads, two in the hangars. Take one that has a door."]]},
			{"goal": "Fly out to sea until they give up", "kind": "flag", "flag": &"off_base", "needs_craft": true,
				"lines": [["Tove", "They will send another one after you, with a man in the door. Stay low and don't fly straight."]]},
			{"goal": "Set it down on a pad of your own", "kind": "flag", "flag": &"down_safe", "place": &"yard_pad", "needs_craft": true,
				"lines": [["Teodor", "Ines, there's a noise over the bay, and I have a feeling it's you. The pad's clear. Mind the washing."]],
				"after": [["Teodor", "Your mother brought home a cat once. I thought that was a lot."]]},
		],
	},
	&"last_load": {
		"title": "Last Load", "reward": 20000, "start": &"landfall_home",
		"steps": [
			{"goal": "Get onto Sollen Field", "kind": "flag", "flag": &"on_base", "place": &"field_gate", "plane": &"stands",
				"lines": [["Lind", "They are clearing out the field office. Everything with the word Sollen on it goes into the cargo plane."],
					["Lind", "It takes off when the last box is in. After that there never was a parish, and this time it will stay that way."]]},
			{"goal": "Stop the cargo plane before it takes off", "kind": "flag", "flag": &"plane_stopped", "place": &"field_gate", "plane": &"leaves", "checkpoint": true,
				"lines": [["Lind", "Its engines are running. It has to roll all the way down to the south end before it can turn."],
					["Tove", "Nothing that size goes round a lorry. Put something in its way and keep it there."]]},
			{"goal": "Get the deeds out of the hold", "kind": "use", "place": &"field_gate", "radius": 4.0, "seconds": 4.0, "plane": &"stopped", "checkpoint": true,
				"after": [["Ines", "Sixty-four boxes. One for every house. Somebody has even kept the keys."],
					["Ines", "I can't carry sixty-four boxes. I can carry the deeds."]]},
			{"goal": "Get off the island with the deeds", "kind": "flag", "flag": &"off_base", "place": &"acre_end", "checkpoint": true},
			{"goal": "Bring the deeds to the library", "kind": "use", "place": &"library", "offset": DESK, "radius": 3.0, "seconds": 1.0, "meets": &"mette", "stands": [Vector3(-2.6, BOOKS, 11.4), 100.0], "checkpoint": true,
				"after": [["Mette", "That one is ours. The blue door. You could see it from the boat."],
					["Osmund", "It is written, then. Sollen, parish. The chart will have to be drawn again, and I have told them who pays."],
					["Mette", "And the soldiers?"],
					["Osmund", "They asked what one does on an island that exists. I suggested an open day."],
					["Brack", "Brack here. I hear there are two kilometres of straight road out there. Open day is from ten to five. Bring something quick."]]},
		],
	},
}


## The spots of these jobs. Each looks away from what it belongs to, as the front of a plot does.
static func mark(places: Dictionary[StringName, Transform3D], skelmar: WorldMap, map: SollenMap) -> void:
	var bend: Vector3 = skelmar.graph.junctions[skelmar.names["A3"]]
	var gate := SollenWay.gate()
	var out := (Vector3(gate.x, 0, gate.z) - Vector3(bend.x, 0, bend.z)).normalized()
	var facing := Basis.looking_at(out, Vector3.UP)  # +Z back towards the land
	var way := skelmar.graph.roads[skelmar.graph.road_joining(skelmar.names["A3"], _far_end(skelmar))]
	var line := Array(way.points)
	line.sort_custom(func(a: Vector3, b: Vector3) -> bool: return absf(a.distance_to(bend) - LOOKOUT) < absf(b.distance_to(bend) - LOOKOUT))
	places[&"acre_end"] = Transform3D(facing, (line[0] as Vector3) + facing.x * 3.4)  # by the parapet, past the last house
	places[&"field_gate"] = Transform3D(Basis(Vector3.UP, -PI * 0.5), gate + Vector3(24.0, 0, 0))
	places[&"field_office"] = SollenSites.find(map, &"field_office").front
	var pad := SollenMap.at(Airfield.pads()[0])
	places[&"field_pads"] = Transform3D(Basis.IDENTITY, Vector3(pad.x + 9.0, SollenMap.LEVEL + 0.1, pad.y))


## The junction at the gate, as Skelmar's own map has it.
static func _far_end(skelmar: WorldMap) -> int:
	var gate := SollenWay.gate()
	var best := 0
	for i in skelmar.graph.junctions.size():
		if skelmar.graph.junctions[i].distance_to(gate) < skelmar.graph.junctions[best].distance_to(gate):
			best = i
	return best
