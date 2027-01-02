extends "res://tests/test_handling.gd"
## The manoeuvres of test_handling with every step fitted to every car: more engine, more brakes, and the tyres it left the
## works with, or the best. The road has to be held all the same. What compares with the untuned cars is measured here anew.

## Of those that never see 100 km/h: a speed they do reach and the seconds to it, untuned, as built on 28 Dec 2026 and 1 Jan 2027.
const LESS := {&"delivery_cart": [40, 5.58], &"straddle_carrier": [25, 4.46], &"forklift": [20, 2.84]}

var _tyres := &"harbour"


func _line_up(speeds: Array, wet: float) -> Array[Trial]:
	var trials := await super(speeds, wet)
	for trial in trials:
		CarShop.equip(trial.car, {"engine": 2, "brakes": 2, "tyres": _tyres})
	return trials


## Quicker away by about as much as the engine gained, and no slower than it was anywhere.
func test_pace_is_what_it_was() -> void:
	var trials := await _line_up([0.0], 0.0)
	var reached := {}
	for trial in trials:
		trial.car.throttle = 1.0
	for tick in TICKS * 26:
		await physics_frames(1)
		for trial in trials:
			if not reached.has(trial.car.spec.id) and trial.car.speed >= (LESS[trial.car.spec.id][0] / 3.6 if trial.car.spec.id in CRAWLERS else 27.78):
				reached[trial.car.spec.id] = float(tick) / TICKS
	for trial in trials:
		var id := trial.car.spec.id
		var was: float = LESS[id][1] if id in CRAWLERS else PACE[id][0]
		var pace: int = LESS[id][0] if id in CRAWLERS else 100
		var share: float = reached.get(id, INF) / was
		check(share > 0.78 and share < 1.01, "%s: to %d km/h in %.2f of the time" % [id, pace, share])
		print("     %-14s 0 to %d in %.2f s, was %.2f" % [id, pace, reached.get(id, INF), was])


## 20% better brakes stop it in clearly less road, dry and soaked.
func test_brakes_are_what_they_were() -> void:
	for wet: float in [0.0, 1.0]:
		var trials := await _line_up([100.0], wet)
		var stopped := {}
		for trial in trials:
			trial.car.linear_velocity = Vector3(0, 0, -27.78)
			trial.car.brake = 1.0
			trial.from = trial.car.global_position
		for tick in TICKS * 9:
			await physics_frames(1)
			for trial in trials:
				if not stopped.has(trial.car.spec.id) and trial.car.speed < 0.7:
					stopped[trial.car.spec.id] = trial.car.global_position.distance_to(trial.from)
		var words: Array[String] = []
		for trial in trials:
			var id := trial.car.spec.id
			var share: float = stopped.get(id, INF) / STOPS[id][int(wet)]
			words.append("%s %.2f" % [id, share])
			check(share > (0.75 if _tyres == &"harbour" else 0.68) and share < 0.95, "%s stops in %.2f of the way" % [trial.title(), share])
		print("     %s: %s" % ["wet" if wet else "dry", ", ".join(words)])
