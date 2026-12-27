class_name SollenRaces
extends RefCounted
## The race on Sollen Field, for Races: see SkelmarRaces for what the entries mean. after: the job that has to be done first.
## closed: what is said outside its hours. pace: metres per second the rivals go at most, where a street would not let them.

const RACES: Dictionary[StringName, Dictionary] = {
	&"open_day": {"title": "Open Day", "fee": 1000, "prizes": [7500, 3000, 1200], "skill": 1.0, "laps": 2, "pace": 60.0, "half": 10.0, "after": &"last_load",
		"hours": Vector2(10.0, 17.0), "closed": "Open day is from ten to five", "rivals": [&"sports", &"tourer", &"sports", &"tourer", &"coupe"],
		"route": [Vector3(6990, 0, 560), Vector3(6990, 0, -1020), Vector3(6860, 0, -1020), Vector3(6860, 0, 830), Vector3(6990, 0, 830), Vector3(6990, 0, 560)],
		"starter": &"brack", "aside": -13.0,
		"hello": "Two kilometres without a stop. In thirty years I never had that.",
		"about": "Two laps of Sollen Field: up the runway, back down the taxiway. The soldiers hold the stopwatch. From ten to five."},
}
