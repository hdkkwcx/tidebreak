class_name SlackTide
extends RefCounted
## Slack Tide, the card game of the Basalt Room. The tide is a figure on the table; everybody holds three cards from 1 to
## 10 and may change one. Then one may raise, stay or leave. Closest to the tide without going over takes the pot, less
## a tenth for the house. If everybody goes over, the pot goes out with the tide.
##
## The odds, over many hands: careless play loses about a tenth of what it stakes, plain play about breaks even, and
## whoever watches the others comes out a little ahead. See tests/test_slack_tide.gd.

const LOW := 14
const HIGH := 22
const HOUSE := 0.1
const CALLS := 3  # how far below the tide the others still stay in when somebody raises
const MOST := 600  # what she may carry out in one night
const STAKES: Array[int] = [20, 60, 150]
## raises: how close to the tide they raise. bluffs: how often they raise without it. tell: what they do when they are over,
## most of the time. habit: what Isaura says about them.
const OTHERS := [
	{"name": "Orla Strand", "about": "Skipper, retired. Counts aloud, quietly.", "raises": 2, "bluffs": 0.05, "tell": "turns her ring", "calm": "looks at her cards", "habit": "Orla does not bluff. She turns her ring when she has gone under."},
	{"name": "Benno Quist", "about": "Sells insurance. Nobody has seen him buy any.", "raises": 5, "bluffs": 0.35, "tell": "hums", "calm": "straightens his cuffs", "habit": "Benno raises on nothing. When he hums, there is nothing."},
	{"name": "Sunniva Dahl", "about": "Owns three boats and says two.", "raises": 3, "bluffs": 0.12, "tell": "looks at the door", "calm": "looks at you", "habit": "Sunniva looks at the door when she would like to leave by it."},
]
const HONEST := 0.8  # how often what they do means what it means
const FALSE_TELL := 0.3
## How much a sum is worth by its distance below the tide, for whoever has to choose a card.
const WORTH := [1.0, 0.86, 0.73, 0.61, 0.50, 0.41, 0.33, 0.27, 0.22, 0.18, 0.15, 0.12, 0.10, 0.08, 0.07, 0.06, 0.05, 0.04, 0.03, 0.02]

enum Step { CHANGE, BET, SHOW }

var rng := RandomNumberGenerator.new()
var stake := 20
var tide := 0
var hands: Array[Array] = []  # hers is the first
var step := Step.CHANGE
var raised: Array[bool] = [false, false, false, false]
var left: Array[bool] = [false, false, false, false]
var paid: Array[int] = [0, 0, 0, 0]
var tells: Array[bool] = [false, false, false]
var changed: Array[int] = [-1, -1, -1, -1]  # which card each has changed
var winners: Array[int] = []
var won := 0  # what she takes from the table

var _pack: Array[int] = []


func deal(for_marks: int) -> void:
	stake = for_marks
	_pack.clear()
	for value in range(1, 11):
		for i in 4:
			_pack.append(value)
	for i in range(_pack.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var held := _pack[i]
		_pack[i] = _pack[k]
		_pack[k] = held
	tide = rng.randi_range(LOW, HIGH)
	hands.clear()
	for who in 4:
		hands.append([_pack.pop_back(), _pack.pop_back(), _pack.pop_back()])
	step = Step.CHANGE
	raised.fill(false)
	left.fill(false)
	paid.fill(stake)
	changed.fill(-1)
	winners.clear()
	won = 0


func sum(who: int) -> int:
	return hands[who].reduce(func(a: int, b: int) -> int: return a + b, 0)


## How far below the tide somebody is; less than nothing means over.
func gap(who: int) -> int:
	return tide - sum(who)


static func worth(below: int) -> float:
	return 0.0 if below < 0 else WORTH[mini(below, WORTH.size() - 1)]


## The card worth changing, or -1 to keep all three.
func best_change(who: int) -> int:
	var out := -1
	var most := worth(gap(who))
	for i in 3:
		var mean := 0.0
		for value in range(1, 11):
			mean += worth(gap(who) + int(hands[who][i]) - value) * 0.1
		if mean > most:
			most = mean
			out = i
	return out


## She changes a card, or none with -1. The others follow, and show what they can hide.
func change(card: int) -> void:
	if step != Step.CHANGE:
		return
	_swap(0, card)
	for who in range(1, 4):
		var pick := best_change(who)
		if who == 2:  # Benno parts with his highest or with nothing
			pick = hands[who].find(hands[who].max()) if gap(who) < 1 or rng.randf() < 0.5 else -1
		_swap(who, pick)
	for who in range(1, 4):
		var other: Dictionary = OTHERS[who - 1]
		var close := gap(who) >= 0 and gap(who) <= int(other.raises)
		raised[who] = rng.randf() < (0.85 if close else float(other.bluffs))
		tells[who - 1] = gap(who) < 0 if rng.randf() < HONEST else rng.randf() < FALSE_TELL
	step = Step.BET


func _swap(who: int, card: int) -> void:
	changed[who] = card
	if card >= 0:
		hands[who][card] = _pack.pop_back()


func is_raised() -> bool:
	return raised.has(true)


## What staying in costs her on top, or raising.
func to_stay() -> int:
	return stake if is_raised() else 0


## Ends the hand: &"raise", &"stay" or &"leave".
func bet(how: StringName) -> void:
	if step != Step.BET:
		return
	raised[0] = how == &"raise"
	left[0] = how == &"leave"
	if is_raised():
		for who in range(1, 4):
			left[who] = not raised[who] and (gap(who) < 0 or gap(who) > CALLS)
		for who in 4:
			if not left[who]:
				paid[who] = stake * 2
	var least := INF
	for who in 4:
		if left[who] or gap(who) < 0:
			continue
		if gap(who) < least:
			least = gap(who)
			winners.clear()
		if gap(who) == int(least):
			winners.append(who)
	if winners.has(0):
		@warning_ignore("integer_division")
		won = (pot() - ceili(pot() * HOUSE)) / winners.size()
	step = Step.SHOW


func pot() -> int:
	return paid.reduce(func(a: int, b: int) -> int: return a + b, 0)
