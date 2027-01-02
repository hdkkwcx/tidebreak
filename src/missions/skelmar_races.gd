class_name SkelmarRaces
extends RefCounted
## The seven races of Skelmar, for Races. Brack starts them: thirty years an inspector on the trams, and still particular about time.

## Besides what Races.RACES knows. route: junctions are written "S.name" on Skelmar, plain ones lie in Port Maren; a Vector3 is a place
## off the roads, with y = 0 for the ground's own height. half: metres from the middle to the marks where there is no road.
## starter: who stands there, `aside` metres to the right of the line instead of at the kerb. hello: their word as she arrives.
## hours: from and to. spread: metres between boats abreast. open: the course ends elsewhere. loan: a boat for those who come without.
## dry: hours the causeways have to stay open. narrow: they line up one behind the other.
const RACES: Dictionary[StringName, Dictionary] = {
	&"old_runway": {"title": "The Old Runway", "fee": 250, "prizes": [900, 400, 250], "skill": 0.96, "laps": 2, "half": 9.5, "rivals": [&"tourer", &"saloon", &"coupe", &"saloon"],
		"route": [Vector3(5358, 0, -215), Vector3(5358, 0, -372), "S.F3", "S.F4", "S.K11", "S.K12", "S.A3", "S.A2", Vector3(5358, 0, -130), Vector3(5358, 0, -215)],
		"starter": &"brack", "aside": -11.5,
		"hello": "Nothing has left here on time for twenty years. Do your best.",
		"about": "Two laps of Long Acre's straight roads, with the airstrip in between. Foot down and mind the farm trucks."},
	&"seven_bridges": {"title": "Seven Bridges", "fee": 300, "prizes": [1600, 650, 300], "skill": 0.92, "laps": 1, "boat": true, "open": true, "half": 8.2, "spread": 2.6, "loan": &"tern", "rivals": [&"tern", &"tern", &"tern"],
		"buoys": [Vector2(3351, 636), Vector3(3340, 0, 540), Vector2(3337.6, 492), Vector3(3330, 0, 340), Vector2(3329, 300), Vector3(3325, 0, 150), Vector2(3326.2, 108), Vector3(3330, 0, -40),
			Vector2(3328.8, -84), Vector3(3325, 0, -240), Vector2(3317.6, -276), Vector2(3277.8, -468), Vector3(3265, 0, -530), Vector2(3199.6, -660), Vector3(3130, 0, -800), Vector2(3010, -930),
			Vector3(2890, 0, -1060), Vector2(2782, -1226.5), Vector2(2650, -1430)],
		"starter": &"brack", "aside": 12.6,
		"hello": "The barges were here before you. If you touch one, you wake a family.",
		"about": "Up The Cut from the southern quays, under seven bridges and out to sea. Brack lends a Tern to anyone without a boat."},
	&"low_water": {"title": "Low Water", "fee": 350, "prizes": [2200, 900, 350], "skill": 0.96, "laps": 2, "dry": 2.6, "rivals": [&"pickup", &"coupe", &"saloon", &"tourer"],
		"route": ["S.X2", "S.X5", "S.X3", "S.X2", "S.X6", "S.X1", "S.X2"],
		"starter": &"brack",
		"hello": "The sea is out. It has not said for how long.",
		"about": "A figure of eight over all four causeways of Saltmarsh, twice. Only when the tide leaves time for it."},
	&"night_timetable": {"title": "The Night Timetable", "fee": 450, "prizes": [3000, 1200, 500], "skill": 0.98, "laps": 1, "hours": Vector2(21.0, 5.0), "rivals": [&"sports", &"coupe", &"tourer", &"saloon"],
		"route": ["S.T3", "S.W2", "S.E2", "S.G01", "S.G11", "S.G21", "S.G31", "S.M1", "S.H2:180", "S.H2:220", "S.H2:280", "S.G00", "S.E1", "S.W1", "S.L3", "S.L2", "S.T2", "S.T3"],
		"starter": &"brack",
		"hello": "The trams wait for you tonight. Thirty years, and they never waited for me.",
		"about": "Landfall to the towers, round the foot of Court Hill and home. After nine at night, while the trams are held."},
	&"graveyard_shift": {"title": "Graveyard Shift", "fee": 500, "prizes": [3600, 1500, 600], "skill": 0.98, "laps": 3, "hours": Vector2(20.0, 6.0), "closed": "The yard is at work. Come back between 20:00 and 6:00", "rivals": [&"coupe", &"tourer", &"sports", &"coupe"],
		"route": ["S.TA", "S.TG", "S.TH", "S.TB", "S.TA"],
		"starter": &"brack",
		"hello": "The gates are shut and the foreman is asleep. Neither will last.",
		"about": "Three laps round the container yard of Tarrowmouth, sea on one side and steel on the other. After eight at night."},
	&"both_shores": {"title": "Both Shores", "fee": 600, "prizes": [4200, 1800, 700], "skill": 1.0, "laps": 1, "rivals": [&"tourer", &"sports", &"coupe", &"tourer", &"saloon"],
		"route": ["S.T1", "S.T0", "E4", "E5", "5:62", "5:42", "M1", "E3", "E4", "S.T0", "S.T1", "S.T2", "S.L2", "S.L1", "S.T1"],
		"starter": &"brack",
		"hello": "Quill says her side is faster. Go and look, then come back and tell me.",
		"about": "Over the great bridge, round the heights of Port Maren and back again. The toll is in the fee."},
	&"cold_side": {"title": "The Cold Side", "fee": 900, "prizes": [6000, 2500, 1000], "skill": 1.02, "laps": 1, "half": 2.6, "narrow": true, "needs": 3, "rivals": [&"sports", &"tourer", &"sports", &"saloon", &"tourer"],
		"route": [Vector3(4738.0, 72, -1025.3), Vector3(4754.6, 72, -1020.9), Vector3(4784.9, 72, -1011.3), Vector3(4815.0, 72, -999.6), "S.Q2", "S.Q1", "S.P3", "S.H2:40", "S.H2:0", "S.V1", "S.P1", "S.P2", "S.K7", "S.K8", "S.V3", "S.V2", "S.V1", "S.H2:0", "S.H2:320"],
		"starter": &"brack", "aside": 2.75,
		"hello": "Wall on one side, lake on the other. The timetable allows for neither.",
		"about": "From the crest of the dam up the hairpins of The Glassback, down the snow side and home through the tunnel. Brack wants to see three wins first."},
}
