class_name Sea
extends RefCounted
## What the sea does to things that end up in it. The surface is y = 0 everywhere.

const FLOAT_DEPTH := 1.28  # feet below the surface when a person floats
const DEEP := 1.05  # feet this deep means swimming


static func is_swimming(feet: float, already: bool) -> bool:
	return feet < (-DEEP + 0.15 if already else -DEEP)


## Vertical speed that brings a floating person to rest at the surface.
static func rise(feet: float, falling: float, delta: float) -> float:
	var wanted := clampf((-FLOAT_DEPTH - feet) * 3.2, -1.5, 2.4)
	return lerpf(falling, wanted, 1.0 - exp(-6.0 * delta))


static func swim_clip(model: CharacterModel, pace: float) -> void:
	if pace > 0.3:
		model.play(&"Swim_Fwd", 0.3, clampf(pace / 1.6, 0.7, 1.6))
	else:
		model.play(&"Swim_Idle", 0.3)
