class_name SteeringHand
extends RefCounted
## Turns a key or a stick into what a driver's hands would do: winds the wheel on, no further than the front tyres can
## use, and steers into a slide nobody asked for. The handbrake asks for one, so it takes the help away for a while.

const WIND := 4.5  ## Shares of the usable lock a second, turning in.
const UNWIND := 7.0  ## And letting go or crossing over.
const TYRE_SLIP := 0.13  ## Radians the front tyres need beyond the line of the bend to hold it.
const EASY := deg_to_rad(3.0)  ## A slide this small belongs to any quick bend.
const DRIFT := deg_to_rad(11.0)  ## From here on, foot down and steering, she wants the slide to last.
const CATCH := 0.75  ## Share of the rest that is steered against.

var wheel := 0.0  ## What her hands hold, before any help.


## What to write to `car.steer` for a wish of -1 to 1. Call once a tick.
func turn(car: Car, wish: float, delta: float) -> float:
	var loose := car.loose
	car.drifting = wish != 0.0 and car.throttle > 0.7 and absf(car.slide) > DRIFT
	var pace := absf(car.speed)
	var lock := car.lock()
	var slide := car.slide if car.grounded_wheels > 1 else 0.0
	var usable := _bend(car, pace) + TYRE_SLIP * pow(car.cornering() / car.grip, 2.0)
	if wish * slide > 0.0:  # steering into the slide herself, she may have all it takes
		usable += absf(slide)
	var most := lerpf(minf(usable / lock, 1.0), 1.0, loose)
	var wanted := clampf(wish, -1.0, 1.0) * most
	var letting_go := absf(wanted) < absf(wheel) or wanted * wheel < 0.0
	wheel = move_toward(wheel, wanted, (UNWIND if letting_go or car.handbrake else WIND) * delta)
	var help := signf(slide) * maxf(absf(slide) - EASY, 0.0) * CATCH * (1.0 - loose) / lock
	return clampf(wheel + help, -1.0, 1.0)


## The angle of the front wheels that follows the tightest bend the tyres hold at a speed.
func _bend(car: Car, pace: float) -> float:
	var pressed := 9.8 + car.spec.downforce * pace * pace / car.mass
	return atan(car.wheelbase() * car.cornering() * Weather.grip() * pressed / maxf(pace * pace, 1.0))
