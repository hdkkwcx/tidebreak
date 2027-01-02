class_name TarrowTimes
extends RefCounted
## When the ships of Tarrowmouth come and go. By the clock alone, so that a ship is where it ought to be at whatever moment Ines arrives.

const WAY := 3.0  # hours of the game, six minutes, from the open sea to the berth, and back
## ship -> {"quay": where it lies, "along": metres from that quay's first corner to its middle, "calls": [[in, out], ...] in hours of the day, "days": days of
## the week from 0, a Monday, or empty for all}. In and out are the hours at which it touches and leaves the quay. A call may run past midnight.
## The hours leave room in the fairway, and for the two pairs of tugs (TarrowCourses.TUGS) to come back from one ship before the next: test_port_ships counts both.
const SHIPS := {
	&"container_ship": {"quay": &"containers", "along": 240.0, "calls": [[7.2, 12.5], [19.0, 26.5]], "days": []},
	&"liner": {"quay": &"liners", "along": 150.0, "calls": [[8.0, 20.0]], "days": [0, 2, 4, 5, 6]},
	&"tanker": {"quay": &"tankers", "along": 250.0, "calls": [[10.1, 21.3]], "days": [1, 3, 5]},
	&"grain_ship": {"quay": &"grain", "along": 230.0, "calls": [[12.5, 23.3]], "days": [0, 1, 3, 4, 6]},
}

## What a ship does: [&"away" | &"arriving" | &"berthed" | &"leaving", how much of that is done from 0 to 1].
static func state(ship: StringName, day: int, hour: float) -> Array:
	var entry: Dictionary = SHIPS[ship]
	for back in 2:  # a call may have begun yesterday
		var on := day - back
		var now := hour + back * 24.0
		if not entry.days.is_empty() and posmod(on, 7) not in entry.days:
			continue
		for call: Array in entry.calls:
			if now >= call[0] - WAY and now < call[0]:
				return [&"arriving", (now - call[0] + WAY) / WAY]
			if now >= call[0] and now < call[1]:
				return [&"berthed", (now - call[0]) / (call[1] - call[0])]
			if now >= call[1] and now < call[1] + WAY:
				return [&"leaving", (now - call[1]) / WAY]
	return [&"away", 0.0]


static func is_berthed(ship: StringName, day: int, hour: float) -> bool:
	return state(ship, day, hour)[0] == &"berthed"
