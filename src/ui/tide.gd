class_name Tide
extends RefCounted
## The harbour's tide, which every job in Port Maren depends on. Two high waters a day, for the clock and the tables.

const PERIOD := 12.0  # game hours between high waters, so the table repeats each day
const HIGH_WATER := 4.4
const MEAN := 1.9
const RANGE := 1.3


static func height(hour: float) -> float:
	return MEAN + RANGE * cos((hour - HIGH_WATER) / PERIOD * TAU)


static func rising(hour: float) -> bool:
	return sin((hour - HIGH_WATER) / PERIOD * TAU) < 0.0


## Hour of the next high or low water.
static func next(high: bool, hour: float) -> float:
	var at := HIGH_WATER if high else HIGH_WATER + PERIOD * 0.5
	return fposmod(at + ceilf((hour - at) / PERIOD) * PERIOD, 24.0)


## "2.1 m, rising".
static func describe(hour: float) -> String:
	var state := "slack" if absf(sin((hour - HIGH_WATER) / PERIOD * TAU)) < 0.12 else ("rising" if rising(hour) else "falling")
	return "%.1f m, %s" % [height(hour), state]
