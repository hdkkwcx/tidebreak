class_name Market
extends RefCounted
## What things cost on either side of the sound. Everything follows from the number of the day, so nothing has to be kept and the
## same day always has the same prices. No room in it: stand-ins trade by these rules as well.

const SKELMAR := &"skelmar"
const MAREN := &"maren"
const SIDES: Array[StringName] = [SKELMAR, MAREN]
const PLACES := {SKELMAR: &"market_hall", MAREN: &"ferry_terminal"}

## home: where it is made and sold. near, far: what a crate costs there and over the water in an ordinary week.
const GOODS := {
	&"eels": {"title": "Smoked eels", "home": SKELMAR, "near": 155, "far": 290, "detail": "Saltmarsh, over alder. They look at you until noon."},
	&"honey": {"title": "Heather honey", "home": SKELMAR, "near": 190, "far": 345, "detail": "From under the Glassback. Sets hard enough to stand on."},
	&"oilcloth": {"title": "Oilcloth", "home": SKELMAR, "near": 175, "far": 320, "detail": "Green or black, by the bolt. The black is also green."},
	&"oranges": {"title": "Steam oranges", "home": MAREN, "near": 140, "far": 275, "detail": "Grown over the pipes at Ashworks. Small, cross and very good."},
	&"brass": {"title": "Ship's brass", "home": MAREN, "near": 210, "far": 380, "detail": "Hinges, cleats and hooks, polished by somebody with time."},
	&"lamp_oil": {"title": "Lamp oil, so labelled", "home": MAREN, "near": 210, "far": 420, "detail": "Has never been near a lamp. No duty stamp either.", "unstamped": true},
}
const SHARE := 0.9  # of the list price that a buyer pays her
const PRESS := 0.13  # by how much each crate sold lowers the next, until midnight
const GLUT := 0.5  # but somebody always takes it for this share
const FADES := 0.12  # of the worth, for every day a crate has been on the road
const LEAST := 0.4
const SWING := Vector2(0.16, 9.0)  # share of the price, and days
const DRIFT := Vector2(0.10, 23.0)
const PLAIN := 0.09  # a swing smaller than this is no news

## Why something is dear or cheap: [dear at home, cheap at home, dear over the water, cheap over the water].
const NEWS := {
	&"eels": ["The fog kept the boats in. Eels are dear at Saltmarsh, and smug.", "The eels are running at Saltmarsh. People are paying to have some taken away.",
		"A wedding in Port Maren, on both sides eel. The price has noticed.", "The Pilot's Rest over-ordered. Port Maren has eaten eel since Sunday."],
	&"honey": ["Rain on the heather. The bees stayed in, and so did the honey.", "A long dry week under the Glassback. Honey by the bucket.",
		"Half of Port Maren has a cough. Honey is what they have instead of a doctor.", "The cough in Port Maren is over. So are the honey prices."],
	&"oilcloth": ["The dye works lost a boiler. Oilcloth comes in one colour, and late.", "The weavers found a second warehouse of it. Nobody had written it down.",
		"The bureau promises Port Maren a wet week. Oilcloth went up before the clouds did.", "Four dry days in Port Maren. Nobody remembers what oilcloth was for."],
	&"oranges": ["A steam pipe is shut for repairs at Ashworks. The oranges are cold and sulking.", "Too much steam at Ashworks. The oranges ripened overnight, all of them.",
		"The school on Hollin Road has discovered vitamins. Oranges are dear on Skelmar.", "A lorry of oranges was found behind the tram depot. Skelmar is orange for now."],
	&"brass": ["Three ships are fitting out at once. Port Maren is out of hinges.", "A chandler has retired in Port Maren, and his cellar with him. Brass is cheap.",
		"The trams of Skelmar are getting new handles, all in one month.", "The Law Courts have put off their new doors again. Brass waits on Court Hill."],
	&"lamp_oil": ["The still, which does not exist, is being cleaned. Lamp oil is short in Port Maren.", "A good year for lamps in Port Maren. Nobody has seen one lit.",
		"A long week at the Law Courts. The clerks of Skelmar are asking for lamp oil.", "Skelmar has sworn off lamps, until the weekend at least."],
}
const QUIET := "Nothing is dear and nothing is cheap. The clerk at the scales has done the crossword."

## Crates that go into each kind of car. A small one earns nearly as much with the best of the day, as the first crates of a good bring the most.
const BOOTS := {
	&"hatch": 8, &"saloon": 9, &"coupe": 7, &"sports": 6, &"pickup": 12, &"van": 14, &"taxi": 9, &"patrol": 8, &"lorry": 16, &"farm_truck": 11,
	&"tourer": 7, &"ambulance": 8, &"fire_engine": 7, &"school_bus": 13, &"estate": 10, &"supercar": 6, &"rocket_truck": 6, &"field_car": 8, &"troop_lorry": 16, &"armoured_car": 7,
	&"box_van": 15, &"trail_car": 7, &"refuse_lorry": 6, &"delivery_cart": 8, &"city_bus": 13, &"tractor": 2,
	&"straddle_carrier": 1, &"forklift": 2,
}
const SOME_BOOT := 7

const CHECKED_FROM: Array[float] = [9.0, 8.0, 10.0]
const CHECKED_FOR := 3.0  # hours


static func across(side: StringName) -> StringName:
	return MAREN if side == SKELMAR else SKELMAR


static func boot(type: StringName) -> int:
	return BOOTS.get(type, SOME_BOOT)


static func sold_at(side: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(GOODS.keys().filter(func(good: StringName) -> bool: return GOODS[good].home == side))
	return out


## How far the price is from an ordinary one, as a share of it. Two slow waves, each good and side at a point of its own.
static func swing(good: StringName, side: StringName, day: int) -> float:
	var place := GOODS.keys().find(good) * 2 + SIDES.find(side)
	return SWING.x * sin(TAU * (day / SWING.y + fposmod(place * 0.618034, 1.0))) + DRIFT.x * sin(TAU * (day / DRIFT.y + fposmod(place * 0.381966 + 0.25, 1.0)))


## What a crate costs to buy.
static func price(good: StringName, side: StringName, day: int) -> int:
	var usual: int = GOODS[good].near if GOODS[good].home == side else GOODS[good].far
	return roundi(usual * (1.0 + swing(good, side, day)))


## What she is paid for one: less than the list says, less for every one she has sold there today, less for every day on the road.
static func pays(good: StringName, side: StringName, day: int, packed: int, sold_today: int) -> int:
	return floori(price(good, side, day) * SHARE * maxf(1.0 - FADES * maxi(day - packed, 0), LEAST) * maxf(pow(1.0 - PRESS, sold_today), GLUT))


## What people talk about: the widest swing of the day, or more than one of them. [good, side, whether it is dear, words]
static func news(day: int, most := 2) -> Array[Array]:
	var found: Array[Array] = []
	for good: StringName in GOODS:
		for side in SIDES:
			var away := swing(good, side, day)
			if absf(away) >= PLAIN:
				found.append([absf(away), [good, side, away > 0.0, NEWS[good][(0 if GOODS[good].home == side else 2) + (0 if away > 0.0 else 1)]]])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var out: Array[Array] = []
	out.assign(found.slice(0, most).map(func(one: Array) -> Array: return one[1]))
	return out


## The good whose price over the water rises most by tomorrow, for whoever asks the right person.
static func tip(side: StringName, day: int) -> StringName:
	var goods := sold_at(side)
	goods.sort_custom(func(a: StringName, b: StringName) -> bool:
		return swing(a, across(side), day + 1) - swing(a, across(side), day) > swing(b, across(side), day + 1) - swing(b, across(side), day))
	return goods[0]


## Hours at which the constables look into boots at the toll gate. Zero on most days.
static func checks(day: int) -> Vector2:
	if posmod(day, 3) != 1:
		return Vector2.ZERO
	var from := CHECKED_FROM[posmod(day / 3, CHECKED_FROM.size())]
	return Vector2(from, from + CHECKED_FOR)


static func is_checked(day: int, hour: float) -> bool:
	var hours := checks(day)
	return hour >= hours.x and hour < hours.y


static func check_words(day: int) -> String:
	var hours := checks(day)
	return "The constables look into boots at the toll gate from %s to %s today." % [Doors.clock(hours.x), Doors.clock(hours.y)] if hours != Vector2.ZERO else "No one looks into boots at the toll gate today."
