class_name SafeDial
extends RefCounted
## The rules of opening a safe by ear. Three numbers, turning right, left and right again. The wheel ticks at every mark,
## and heavier at the one that counts. Rest there for a moment and it falls into place; pass it and come round again.

const MARKS := 60
const FAST := 16.0  # marks a second at full turn
const REST := 0.55
const NEAR := 4  # marks from the right one, the ticks begin to change

var numbers: Array[int] = []
var at := 0
var turned := 0.0  # marks, may run past a full turn
var rested := 0.0


static func make(rng: RandomNumberGenerator) -> SafeDial:
	var made := SafeDial.new()
	var last := 0
	for i in 3:
		last = posmod(last + (1 if i % 2 == 0 else -1) * rng.randi_range(12, 44), MARKS)
		made.numbers.append(last)
	return made


func is_open() -> bool:
	return at >= numbers.size()


func mark() -> int:
	return posmod(roundi(turned), MARKS)


func way() -> float:
	return 1.0 if at % 2 == 0 else -1.0


## Marks still to go in the right direction.
func ahead() -> int:
	return posmod(roundi(way() * (numbers[at] - mark())), MARKS)


## turn is -1 to 1. Returns "tick", "near" or "heavy" as marks pass, "set" as a number falls, "open" for the last,
## "lost" when she turns the wrong way with something already set.
func step(delta: float, turn: float) -> String:
	if is_open():
		return ""
	var before := mark()
	turned += turn * absf(turn) * FAST * delta
	if mark() != before:
		rested = 0.0
		var on := numbers[at]
		if turn * way() < 0.0 and at > 0 and posmod(roundi(way() * (mark() - numbers[at - 1])), MARKS) > MARKS - 3 and absf(turn) > 0.0:
			at -= 1
			return "lost"
		if mark() == on:
			return "heavy"
		return "near" if mini(posmod(mark() - on, MARKS), posmod(on - mark(), MARKS)) <= NEAR else "tick"
	if mark() == numbers[at] and absf(turn) < 0.05:
		rested += delta
		if rested >= REST:
			rested = 0.0
			at += 1
			return "open" if is_open() else "set"
	return ""
