class_name TrafficSignals
extends RefCounted
## Two-phase signals. Each junction is offset so the city does not change all at once.

const GREEN := 11.0
const CLEAR := 3.0
const CYCLE := (GREEN + CLEAR) * 2.0

var graph: RoadGraph
var time := 0.0


## Seconds for which a junction stays green that way, or 0.
func green_left(junction: int, heading: Vector3) -> float:
	if not graph.signalled.get(junction, false):
		return INF
	var start := GREEN + CLEAR if absf(heading.x) > absf(heading.z) else 0.0
	return maxf(start + GREEN - fposmod(time + junction * 5.3, CYCLE), 0.0) if may_go(junction, heading) else 0.0


func may_go(junction: int, heading: Vector3, _road := -1) -> bool:
	if not graph.signalled.get(junction, false):
		return true
	var phase := fposmod(time + junction * 5.3, CYCLE)
	var start := GREEN + CLEAR if absf(heading.x) > absf(heading.z) else 0.0
	return phase >= start and phase < start + GREEN
