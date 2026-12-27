class_name Filing
extends RefCounted
## An hour in the archive of the Law Courts: papers by year into three drawers, and one rule that comes before the year.

const PAPERS := 12
const SECONDS := 45.0
const PAY := 12  # marks off the fine for each in its drawer
const WRONG := 6
const GOES := 2  # a day
const YEARS := [1931, 1999]
const COLOURS := {&"red": ["red", Color(0.62, 0.17, 0.12)], &"green": ["green", Color(0.18, 0.42, 0.28)], &"blue": ["blue", Color(0.17, 0.30, 0.52)]}
const PARTIES := ["Harbour Board v. a goat", "The estate of A. Quill", "Marrick & Sons, bankrupts", "A wall in Tarn Street", "Lamplighters v. the Council", "One umbrella, disputed", "The widow Sorrel, water rights",
	"Ferry No. 3, collision with a jetty", "Re: a bell", "The Guild of Ropemakers", "A dog named Bailiff", "Two brothers, one boat", "The parish v. the tide", "Lost at sea, found at cards", "A chimney, leaning", "Eleven hens"]
const DRAWERS := ["Left", "Middle", "Right"]

## {title, year, stamp}
var papers: Array[Dictionary] = []
var first := 1950  # years from which the middle and the right drawer begin
var second := 1970
var odd := &"red"  # papers with this stamp go to odd_drawer, whatever their year
var odd_drawer := 0
var at := 0
var right := 0
var wrong := 0
var left := SECONDS


static func make(rng: RandomNumberGenerator) -> Filing:
	var made := Filing.new()
	made.first = 1945 + rng.randi_range(0, 2) * 5
	made.second = made.first + 15 + rng.randi_range(0, 2) * 5
	made.odd = COLOURS.keys()[rng.randi_range(0, 2)]
	made.odd_drawer = rng.randi_range(0, 2)
	var names := PARTIES.duplicate()
	for i in range(names.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var kept: String = names[i]
		names[i] = names[k]
		names[k] = kept
	var spans := [[YEARS[0], made.first - 1], [made.first, made.second - 1], [made.second, YEARS[1]]]
	var offset := rng.randi_range(0, 2)
	for i in PAPERS:  # some of every span, so that each drawer gets its share
		var stamp: StringName = made.odd if (i + offset) % 3 == 1 else COLOURS.keys()[rng.randi_range(0, 2)]
		var span: Array = spans[(i / 3 + i) % 3]
		made.papers.insert(rng.randi_range(0, i), {"title": names[i], "year": rng.randi_range(span[0], span[1]), "stamp": stamp})
	return made


func rule() -> Array[String]:
	return ["Before %d left, before %d middle, the rest right." % [first, second], "But a %s stamp goes %s, whatever the year." % [COLOURS[odd][0], ["left", "in the middle", "right"][odd_drawer]]]


func drawer_of(paper: Dictionary) -> int:
	return odd_drawer if paper.stamp == odd else 0 if paper.year < first else 1 if paper.year < second else 2


func is_over() -> bool:
	return left <= 0.0 or at >= papers.size()


func step(delta: float) -> void:
	if not is_over():
		left = maxf(left - delta, 0.0)


## Puts the paper on top into a drawer. Returns whether it belongs there.
func put(drawer: int) -> bool:
	if is_over():
		return false
	var good := drawer_of(papers[at]) == drawer
	if good:
		right += 1
	else:
		wrong += 1
	at += 1
	return good


func worked_off() -> int:
	return maxi(right * PAY - wrong * WRONG, 0)
