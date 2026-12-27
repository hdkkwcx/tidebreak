class_name Cast
extends RefCounted
## What the people of the story look like when Ines meets them. Fixed seeds, so they are the same every time.

const PEOPLE := {
	&"lind": {"role": &"constable", "seed": 72},
	&"teodor": {"role": &"dockworker", "seed": 20},
	&"agda": {"role": &"shopkeeper", "seed": 88},  # keeps the light
	&"halina": {"role": &"shopkeeper", "seed": 33},  # keeps the harbour bar
	&"imre": {"role": &"shopkeeper", "seed": 16},  # at the hospital's desk
	&"suvi": {"role": &"shopkeeper", "seed": 61},  # Third Bell Noodles
	&"pim": {"role": &"civilian", "seed": 9},  # the Sundry Arcade
	&"cass": {"role": &"shopkeeper", "seed": 40},  # Ostler Barbers
	&"vesper": {"role": &"office", "seed": 27},  # Vesper Jewellers
	&"penrose": {"role": &"lawyer", "seed": 63},  # Penrose Antiques
	&"tamm": {"role": &"constable", "seed": 19},  # has the desk at the constabulary
	&"ansel": {"role": &"office", "seed": 45},  # Dovecote Rentals
	&"wenna": {"role": &"shopkeeper", "seed": 70},  # Greywater Laundry
	&"rafe": {"role": &"dockworker", "seed": 57},  # Kestrel Cabs
	&"coyle": {"role": &"firefighter", "seed": 12},  # Ashworks Fire House
	&"lotte": {"role": &"office", "seed": 112},  # Copperline Motors
	&"nadia": {"role": &"shopkeeper", "seed": 3},  # Lamplight Cinema
	&"joss": {"role": &"civilian", "seed": 66},  # Cinder Street Vinyl
	&"maud": {"role": &"office", "seed": 6},  # Tidewrack Books
	&"isaura": {"role": &"lawyer", "seed": 10},  # the Basalt Room
	&"quill": {"role": &"gang", "seed": 48},  # starts the races
	# On Skelmar.
	&"tove": {"role": &"dockworker", "seed": 34},  # Dray & Daughter, motors
	&"sloane": {"role": &"office", "seed": 51},
	&"mette": {"role": &"shopkeeper", "seed": 14},  # of the stilt houses
	&"tomas": {"role": &"civilian", "seed": 21},
	&"vail": {"role": &"lawyer", "seed": 11},  # keeps the register
	&"bettine": {"role": &"shopkeeper", "seed": 10},  # the Round Cup in the Market Hall
	&"lowe": {"role": &"office", "seed": 83},  # Harrier & Lowe, bankers
	&"brack": {"role": &"mourner", "seed": 5},  # starts the races there
}


static func create(who: StringName) -> CharacterModel:
	var person: Dictionary = PEOPLE[who]
	var rng := RandomNumberGenerator.new()
	rng.seed = person.seed
	return CharacterModel.create(CharacterModel.random_look(rng, person.role))
