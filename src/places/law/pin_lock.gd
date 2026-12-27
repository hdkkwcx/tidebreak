class_name PinLock
extends RefCounted
## The rules of picking a lock: each pin has a height at which it catches. Hold to lift it, let go at the right moment.
## Too high and it drops, taking the one before along. The third time the pick breaks, and that can be heard.

const SPEED := 0.62  # heights a second
const FALL := 2.4
const ROOM := [0.15, 0.12, 0.095, 0.08]  # how forgiving a pin is, by the grade of the lock
const SLIPS := 3

var pins: Array[float] = []
var room := 0.12
var at := 0  # the pin being lifted
var lift := 0.0
var slips := 0
var broken := 0  # picks


static func make(grade: int, rng: RandomNumberGenerator) -> PinLock:
	var made := PinLock.new()
	made.room = ROOM[clampi(grade, 0, ROOM.size() - 1)]
	for i in 3 + clampi(grade, 0, 3):
		made.pins.append(rng.randf_range(0.35, 0.92 - made.room))
	return made


func is_open() -> bool:
	return at >= pins.size()


## How near the pin is to catching, 0 to 1. The screen trembles by it, and the ticks get closer.
func feel() -> float:
	if is_open():
		return 1.0
	return clampf(1.0 - (pins[at] - lift) / 0.22, 0.0, 1.0) if lift < pins[at] else 1.0


func catches() -> bool:
	return not is_open() and lift >= pins[at] and lift <= pins[at] + room


## Returns "set", "slip", "snap", "open" or nothing.
func step(delta: float, held: bool) -> String:
	if is_open():
		return ""
	if held:
		lift += SPEED * delta
		if lift > pins[at] + room:
			lift = 0.0
			at = maxi(at - 1, 0)
			slips += 1
			if slips % SLIPS == 0:
				broken += 1
				return "snap"
			return "slip"
		return ""
	if catches():
		lift = 0.0
		at += 1
		return "open" if is_open() else "set"
	lift = maxf(lift - FALL * delta, 0.0)
	return ""
