class_name Story
extends RefCounted
## The eight story missions, written against named places so they work with any city layout.
## "place" and "offset" (along the pavement, local to the place) become "at" when a mission is built.

const ORDER: Array[StringName] = [
	&"slack_water", &"dead_reckoning", &"shift_change", &"high_line",
	&"pressure_drop", &"ground_swell", &"lee_shore", &"tidebreak",
]

## Missions whose steps have changed since saves were first kept, with the number of steps they had. A job saved in the
## middle of an older version starts again from its beginning. 0 where the number stayed the same but the steps did not.
const OLD_STEPS: Dictionary[StringName, int] = {&"high_line": 4, &"shift_change": 0, &"lee_shore": 5}

## All chapters: every job by name, and the order they come in. The bridge opens after the last of ORDER, the first chapter.
static var jobs: Dictionary[StringName, Dictionary] = _all()
static var whole: Array[StringName] = ORDER + StoryTwo.ORDER + StoryThree.ORDER

## Places are marked at a building's front door, facing the road. People stand on the pavement in front of it.
const STAND := Vector3(0, 0, -1.3)

const MISSIONS: Dictionary[StringName, Dictionary] = {
	&"slack_water": {
		"title": "Slack Water", "reward": 600, "start": &"boatyard",
		"steps": [
			{"goal": "Talk to Teodor at the boatyard", "kind": "use", "place": &"boatyard", "radius": 4.0, "seconds": 0.4,
				"after": [["Teodor", "The Trust sent another letter. I used it to light the stove."]]},
			{"goal": "Drive to the ferry terminal", "kind": "reach", "place": &"ferry_terminal", "radius": 14.0, "by_car": true, "checkpoint": true,
				"lines": [["Ines", "One bill, one job. Then I'm back under a diesel where I belong."]]},
			{"goal": "Load Sloane's crates", "kind": "use", "place": &"ferry_terminal", "offset": Vector3(6, 0, 0), "radius": 4.0, "seconds": 3.0,
				"lines": [["Sloane", "Marine parts, Miss Varga. Heavy, dull and slightly late."]]},
			{"goal": "Get the crates to the garage before the tide turns", "kind": "reach", "place": &"garage", "radius": 12.0, "by_car": true,
				"checkpoint": true, "limit": 210.0, "lines": [["Sloane", "The water turns soon. So does my buyer."]]},
		],
	},
	&"dead_reckoning": {
		"title": "Dead Reckoning", "reward": 900, "start": &"garage",
		"steps": [
			{"goal": "Open the last crate at the garage", "kind": "use", "place": &"garage", "radius": 4.0, "seconds": 2.0,
				"after": [["Ines", "Marine parts don't rattle like that."]]},
			{"goal": "Lose the constables", "kind": "escape", "heat": 2, "checkpoint": true,
				"lines": [["Ines", "Survey charges. Trust stamps on every one. And there's the siren."]]},
			{"goal": "Drive to the clothes shop and lie low", "kind": "reach", "place": &"clothes_shop", "radius": 12.0, "by_car": true},
			{"goal": "Ring Oduya from the safehouse", "kind": "use", "place": &"safehouse", "radius": 4.0, "seconds": 1.0, "call": &"oduya",
				"away": "Not out in the street. Get to the safehouse, then ring me.",
				"after": [["Oduya", "Survey charges? Ines, who surveys a harbour that's already built?"]]},
		],
	},
	&"shift_change": {
		"title": "Shift Change", "reward": 1200, "start": &"safehouse",
		"steps": [
			{"goal": "Pick up work clothes", "kind": "use", "place": &"clothes_shop", "radius": 4.0, "seconds": 1.0,
				"lines": [["Oduya", "Hi-vis and a bored face. Nobody has ever questioned a bored face."]], "gives": &"wrench",
				"after": [["Oduya", "There's a deck wrench down the trouser leg. If anyone asks, that's how you walk."]]},
			{"goal": "Reach the terminal office before the shift ends", "kind": "reach", "place": &"ferry_terminal", "radius": 8.0, "limit": 240.0, "checkpoint": true},
			{"goal": "Photograph the ledger in the shift office", "kind": "use", "place": &"ferry_terminal", "offset": FerryHall.DESK + Vector3(0, 0, FerryHall.START - STAND.z),
				"radius": 1.6, "seconds": 4.0, "sentries": FerryHall.ROUNDS, "armed": &"wrench", "checkpoint": true,
				"lines": [["Oduya", "Three men inside, walking in circles. Keep low, keep slow, and keep a bench between you."],
					["Oduya", "The office is in the far corner on the right. It has two doors."]],
				"after": [["Ines", "Eleven yards bought. Every one of them on the same line across the map."]]},
			{"goal": "Slip out of the terminal unseen", "seen_goal": "Fight off the Trust's dock guards", "kind": "slip", "place": &"ferry_terminal", "offset": Vector3(0, 0, 20), "radius": 36.0,
				"bonus": 400, "unseen": [["Oduya", "In and out, and they're still arguing about football. That's worth four hundred to me."]]},
			{"goal": "Get back to the boatyard", "kind": "reach", "place": &"boatyard", "radius": 10.0},
		],
	},
	&"high_line": {
		"title": "High Line", "reward": 1500, "start": &"boatyard",
		"steps": [
			{"goal": "Go to the lower cable car station", "kind": "reach", "place": &"cable_car_base", "radius": 8.0,
				"lines": [["Lind", "Come alone, bring the photographs, and stand where the cable is loud."]]},
			{"goal": "Wait at the station with Sergeant Lind", "kind": "wait", "seconds": 16.0, "checkpoint": true, "meets": &"lind",
				"lines": [["Lind", "Half my station eats at Wren's table. I bring sandwiches."], ["Ines", "Then why trust me?"], ["Lind", "You're the only one who hasn't offered me anything."]]},
			{"goal": "Stop the photographer's car", "kind": "flag", "flag": &"quarry_stopped", "count": 1, "quarry": &"coupe", "checkpoint": true,
				"lines": [["Lind", "Grey coat, long lens, across the road. He has both our faces."], ["Lind", "Take mine, with the lights blinking. Run him off the road if you must."]]},
			{"goal": "Take the film from his car", "kind": "use", "where": &"quarry", "radius": 3.6, "seconds": 1.5,
				"after": [["Ines", "Thirty-six pictures of a sergeant eating sandwiches."], ["Lind", "Then nobody saw us. They did hear you, though."]]},
			{"goal": "Lose the constables", "kind": "escape", "heat": 2, "checkpoint": true},
			{"goal": "Meet Oduya at the safehouse", "kind": "reach", "place": &"safehouse", "radius": 8.0},
		],
	},
	&"pressure_drop": {
		"title": "Pressure Drop", "reward": 2000, "start": &"safehouse",
		"steps": [
			{"goal": "Drive to the power station", "kind": "reach", "place": &"power_station", "radius": 18.0, "by_car": true},
			{"goal": "Vent the first line", "kind": "use", "place": &"power_station", "offset": Vector3(-16, 0, 6.3), "radius": 3.0, "seconds": 3.0, "checkpoint": true,
				"lines": [["Oduya", "Two valves. Do them in the wrong order and we'll be scenery."]]},
			{"goal": "Vent the second line before the pressure climbs", "kind": "use", "place": &"power_station", "offset": Vector3(8, 0, 0), "radius": 3.0, "seconds": 3.0, "limit": 40.0},
			{"goal": "Take the conduit plans", "kind": "use", "place": &"power_station", "offset": Vector3.ZERO, "radius": 3.0, "seconds": 2.0,
				"after": [["Ines", "The old conduit runs right under our slip. He doesn't want the yard. He wants what's below it."]]},
			{"goal": "Hold off the station guards", "kind": "flag", "flag": &"guard_down", "count": 5, "guards": 5, "checkpoint": true},
		],
	},
	&"ground_swell": {
		"title": "Ground Swell", "reward": 2400, "start": &"boatyard",
		"steps": [
			{"goal": "Meet Sloane at the garage", "kind": "reach", "place": &"garage", "radius": 8.0,
				"lines": [["Sloane", "I'm fond of you, Miss Varga. I'm just fonder of being paid."]]},
			{"goal": "Survive the ambush", "kind": "flag", "flag": &"guard_down", "count": 6, "guards": 6, "checkpoint": true},
			{"goal": "Get to the boatyard before the fire spreads", "kind": "reach", "place": &"boatyard", "radius": 12.0, "limit": 170.0, "checkpoint": true,
				"lines": [["Oduya", "Ines, there's smoke over the slip. Drive."]]},
			{"goal": "Get Teodor out", "kind": "use", "place": &"boatyard", "offset": Vector3(5, 0, 0), "radius": 3.5, "seconds": 3.0},
			{"goal": "Take Teodor to the hospital", "kind": "reach", "place": &"hospital", "radius": 12.0, "by_car": true, "limit": 200.0, "checkpoint": true,
				"lines": [["Teodor", "I signed things I shouldn't have. I thought I could row us out of it."]]},
		],
	},
	&"lee_shore": {
		"title": "Lee Shore", "reward": 3000, "start": &"hospital",
		"steps": [
			{"goal": "Drive out to the lighthouse", "kind": "reach", "place": &"lighthouse", "radius": 16.0, "by_car": true,
				"lines": [["Lind", "Wren keeps his real ledger where the signal's bad and the view's good."]]},
			{"goal": "Clear the lighthouse", "kind": "flag", "flag": &"guard_down", "count": 6, "guards": 6, "checkpoint": true},
			{"goal": "Break open the keeper's safe", "kind": "use", "place": &"lighthouse", "offset": Vector3(4, 0, 0), "radius": 3.0, "seconds": 5.0,
				"after": [["Ines", "Every bribe, every yard, in his own neat handwriting."]]},
			{"goal": "Take the keeper's boat from the jetty", "kind": "board", "where": &"berth", "berth": &"lighthouse", "boat": &"tern", "heat": 3, "checkpoint": true,
				"lines": [["Lind", "They have closed the coast road at both ends. Can you see a boat?"], ["Ines", "Down at the jetty. The keeper won't be needing it."]]},
			{"goal": "Shake off the police launches", "kind": "escape", "heat": 3, "checkpoint": true,
				"lines": [["Lind", "Launches, coming round the head. They draw more water than you do, and they hate rocks."]]},
			{"goal": "Bring the boat home to the boatyard jetty", "kind": "reach", "where": &"berth", "berth": &"boatyard", "radius": 16.0, "checkpoint": true,
				"after": [["Teodor", "You went out in a car and came back in a boat. I won't ask."]]},
			{"goal": "Hide the ledger at the safehouse", "kind": "use", "place": &"safehouse", "radius": 4.0, "seconds": 1.0},
		],
	},
	&"tidebreak": {
		"title": "Tidebreak", "reward": 8000, "start": &"safehouse",
		"steps": [
			{"goal": "Collect the ledger", "kind": "use", "place": &"safehouse", "radius": 4.0, "seconds": 1.0,
				"lines": [["Lind", "The magistrate sails on the last ferry. After that, Wren owns the morning."]]},
			{"goal": "Break through to the ferry terminal", "kind": "reach", "place": &"ferry_terminal", "radius": 14.0, "heat": 4, "limit": 300.0, "checkpoint": true,
				"lines": [["Oduya", "Every blue light in the city just turned toward you."]]},
			{"goal": "Deal with Wren's guards", "kind": "flag", "flag": &"guard_down", "count": 8, "guards": 8, "checkpoint": true},
			{"goal": "Hand over the ledger", "kind": "use", "place": &"ferry_terminal", "offset": Vector3(3, 0, 0), "radius": 3.5, "seconds": 2.0,
				"lines": [["Wren", "You could have been comfortable, Miss Varga."], ["Ines", "I've got an engine to finish."]]},
			{"goal": "Go home", "kind": "reach", "place": &"boatyard", "radius": 10.0, "clears_heat": true, "checkpoint": true},
		],
	},
}


## The next story mission, or an empty name when the story is over.
static func next(finished: Array[StringName]) -> StringName:
	for id in whole:
		if not finished.has(id):
			return id
	return &""


static func _all() -> Dictionary[StringName, Dictionary]:
	var out: Dictionary[StringName, Dictionary] = {}
	out.merge(MISSIONS)
	out.merge(StoryTwo.MISSIONS)
	out.merge(StoryThree.MISSIONS)
	return out


## Whether every place a job needs is there. Those on Skelmar come a few seconds after the game has begun.
static func is_reachable(id: StringName, places: Dictionary[StringName, Transform3D]) -> bool:
	return places.has(jobs[id].start) and jobs[id].steps.all(func(step: Dictionary) -> bool: return not step.has("place") or places.has(step.place))


static func build(id: StringName, places: Dictionary[StringName, Transform3D]) -> Mission:
	var source := jobs[id]
	var mission := Mission.new()
	mission.id = id
	mission.title = source.title
	mission.reward = source.reward
	for entry: Dictionary in source.steps:
		var step := entry.duplicate()
		if step.has("place"):
			if not places.has(step.place):
				push_error("Mission %s needs a place called %s" % [id, step.place])
				return null
			step.at = places[step.place] * (STAND + (step.get("offset", Vector3.ZERO) as Vector3))
		elif step.has("where"):  # found while the mission runs
			step.at = places[source.start] * STAND
		mission.steps.append(step)
	return mission
