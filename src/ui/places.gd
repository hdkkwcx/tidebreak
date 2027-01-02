class_name Places
extends RefCounted
## What the map, phone and notices call each place and district, and which mark stands for it on the chart.

const DISTRICTS := {
	&"harbour": "Harbour", &"terraces": "The Terraces", &"exchange": "The Exchange", &"ashworks": "Ashworks", &"northshore": "Northshore",
	&"sound": "Skelmar Sound", &"landfall": "Landfall", &"cut": "The Cut", &"mercery": "The Mercery", &"court": "Court Hill", &"southside": "Southside",
	&"hollin": "Hollin Green", &"acre": "Long Acre", &"saltmarsh": "Saltmarsh", &"glassback": "The Glassback", &"sollen": "Sollen Field", &"tarrow": "Tarrowmouth",
}
## Middle of each district's lettering on the map, in x and z.
const LETTERING := {
	&"harbour": Vector2(330, 700), &"terraces": Vector2(-70, 70), &"exchange": Vector2(440, 330), &"ashworks": Vector2(-640, 250), &"northshore": Vector2(80, -640),
	&"landfall": Vector2(2780, 160), &"cut": Vector2(3310, 260), &"mercery": Vector2(3770, 20), &"court": Vector2(4250, -500), &"southside": Vector2(4080, 440),
	&"hollin": Vector2(5030, 280), &"acre": Vector2(5250, -520), &"saltmarsh": Vector2(4250, 870), &"glassback": Vector2(4150, -1230),
	&"sollen": Vector2(6560, 420), &"tarrow": Vector2(2420, 1030),
}
## Titles match the signs over the doors.
## id: [title, mark, kind for the legend]
const TITLES := {
	&"boatyard": ["Tidebreak Boatyard", &"anchor", "Boatyard"],
	&"safehouse": ["Safehouse", &"house", "Safehouse"],
	&"police_station": ["Constabulary", &"shield", "Constabulary"],
	&"hospital": ["St. Elmo Hospital", &"cross", "Hospital"],
	&"garage": ["Coldwell Motor Works", &"spanner", "Garage"],
	&"gun_shop": ["Keel Street Arms", &"round", "Gun shop"],
	&"clothes_shop": ["Mira Voss Clothing", &"hanger", "Clothes shop"],
	&"ferry_terminal": ["Ferry terminal", &"ferry", "Ferry terminal"],
	&"cable_car_base": ["Lower cable car station", &"cable", "Cable car"],
	&"cable_car_top": ["Upper cable car station", &"cable", "Cable car"],
	&"bar": ["Pilot's Rest", &"glass", "Bar"],
	&"noodles": ["Third Bell Noodles", &"bowl", "Noodle bar"],
	&"arcade": ["Sundry Arcade", &"stick", "Arcade"],
	&"barber": ["Ostler Barbers", &"scissors", "Barber"],
	&"vesper": ["Vesper Jewellers", &"ring", "Jeweller"],
	&"penrose": ["Penrose Antiques", &"clock", "Antiques"],
	&"dovecote": ["Dovecote Rentals", &"key", "Homes to let"],
	&"laundry": ["Greywater Laundry", &"drum", "Laundry"],
	&"cab_office": ["Kestrel Cabs", &"cab", "Cab office"],
	&"fire_house": ["Ashworks Fire House", &"flame", "Fire house"],
	&"car_dealer": ["Copperline Motors", &"car", "Car showroom"],
	&"cinema": ["Lamplight Cinema", &"reel", "Cinema"],
	&"vinyl": ["Cinder Street Vinyl", &"record", "Record shop"],
	&"books": ["Tidewrack Books", &"book", "Bookshop"],
	&"basalt": ["The Basalt Room", &"card", "Card club"],
	&"flat": ["Flat on the Terraces", &"house", "Home"],
	&"cottage": ["Quayle Cottage", &"house", "Home"],
	&"power_station": ["Power station", &"steam", "Power station"],
	&"yard_pad": ["Boatyard pad", &"pad", "Helipad"],
	&"acre_pad": ["Long Acre pad", &"pad", "Helipad"],
	&"acre_hangar": ["Long Acre hangar", &"pad", "Hangar"],
	&"northshore_jetty": ["Northshore jetty", &"bollard", "Jetty"],
	&"westshore_jetty": ["West shore jetty", &"bollard", "Jetty"],
	&"north_quay_jetty": ["Yacht jetties", &"bollard", "Jetty"],
	&"race_quay_dash": ["Quay Dash", &"flag", "Race"],
	&"race_exchange_blocks": ["Exchange Blocks", &"flag", "Race"],
	&"race_high_road": ["The High Road", &"flag", "Race"],
	&"race_ashworks_ring": ["Ashworks Ring", &"flag", "Race"],
	&"race_long_way": ["The Long Way Round", &"flag", "Race"],
	&"race_skerries": ["Round the Skerries", &"flag", "Race"],
	&"lighthouse": ["Lighthouse", &"light", "Lighthouse"],
	&"landfall_garage": ["Dray & Daughter Motors", &"spanner", "Garage"],
	&"landfall_home": ["Rooms at Landfall", &"house", "Safehouse"],
	&"lorry_park": ["Landfall lorry park", &"dot", "Lorry park"],
	&"landfall_fuel": ["Osprey Fuels, Landfall", &"dot", "Filling station"],
	&"south_fuel": ["Osprey Fuels, Southside", &"dot", "Filling station"],
	&"container_depot": ["Sound Freight", &"dot", "Freight yard"],
	&"high_school": ["Hollin Road High School", &"dot", "School"],
	&"law_courts": ["The Law Courts", &"dot", "Law courts"],
	&"town_hall": ["Town Hall", &"dot", "Town hall"],
	&"library": ["Court Hill Library", &"dot", "Library"],
	&"market_hall": ["Market Hall", &"dot", "Market"],
	&"court_gardens": ["Court Gardens", &"dot", "Park"],
	&"skelmar_hospital": ["Southside Infirmary", &"cross", "Hospital"],
	&"fire_station": ["Fire station", &"dot", "Fire station"],
	&"skelmar_police": ["Skelmar Constabulary", &"shield", "Constabulary"],
	&"ferrymans_green": ["Ferryman's Green", &"dot", "Park"],
	&"sports_ground": ["Southside sports ground", &"dot", "Sports ground"],
	&"cemetery": ["Northgate cemetery", &"dot", "Cemetery"],
	&"tram_depot": ["Tram depot", &"dot", "Tram depot"],
	&"meridian_house": ["Meridian House", &"dot", "Tower"],
	&"mercery_plaza": ["Mercery Cross", &"dot", "Square"],
	&"bank": ["Harrier & Lowe, bankers", &"dot", "Bank"],
	&"grand_hotel": ["The Sound Hotel", &"dot", "Hotel"],
	&"car_park": ["Mercery car park", &"dot", "Car park"],
	&"airstrip": ["Old airstrip", &"dot", "Airstrip"],
	&"acre_fuel": ["Osprey Fuels, Long Acre", &"dot", "Filling station"],
	&"hollin_lorry_rest": ["South lorry rest", &"dot", "Lorry park"],
	&"tarrow_terminal": ["Tarrowmouth Terminal", &"ferry", "Passenger terminal"],
	&"tarrow_gates": ["Liner quay", &"dot", "Liner quay"],
	&"tarrow_cafe": ["The Slack Water", &"bowl", "Cafe"],
	&"tarrow_control": ["Port Control", &"dot", "Control tower"],
	&"tarrow_customs": ["House of Customs", &"dot", "Customs house"],
	&"tarrow_bar": ["The Eighth Bell", &"glass", "Bar"],
	&"tarrow_fish": ["Tarrow Fish Hall", &"bowl", "Fish hall"],
	&"race_old_runway": ["The Old Runway", &"flag", "Race"],
	&"race_seven_bridges": ["Seven Bridges", &"flag", "Race"],
	&"race_low_water": ["Low Water", &"flag", "Race"],
	&"race_night_timetable": ["The Night Timetable", &"flag", "Race"],
	&"race_graveyard_shift": ["Graveyard Shift", &"flag", "Race"],
	&"race_both_shores": ["Both Shores", &"flag", "Race"],
	&"race_cold_side": ["The Cold Side", &"flag", "Race"],
	&"race_open_day": ["Open Day", &"flag", "Race"],
}


static func title(id: StringName) -> String:
	return TITLES[id][0] if TITLES.has(id) else String(id).capitalize()


static func mark(id: StringName) -> StringName:
	return TITLES[id][1] if TITLES.has(id) else &"dot"


static func district(id: StringName) -> String:
	return DISTRICTS.get(id, String(id).capitalize())
