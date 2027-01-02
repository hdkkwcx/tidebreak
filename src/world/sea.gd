class_name Sea
extends RefCounted
## What the sea does to things that end up in it. For swimmers and cars the surface is flat, at y = 0 except where the
## tide of Saltmarsh reaches; boats ride the waves that shaders/sea_waves.gdshaderinc draws.

const FLOAT_DEPTH := 1.1  # feet below the surface when a person floats
const DEEP := 1.05  # feet this deep means swimming
## Direction x and z, length and height. The same numbers as in the shader.
const WAVES: Array[Vector4] = [Vector4(0.86, 0.51, 47.0, 0.34), Vector4(0.98, -0.17, 29.0, 0.22), Vector4(0.45, 0.89, 17.0, 0.12),
	Vector4(-0.31, 0.95, 9.7, 0.06), Vector4(0.71, -0.71, 5.9, 0.035)]

static var clock := 0.0  ## Seconds, moved on by the city, which hands it to the shaders as well.
static var tide := 0.0  ## How high the water stands in Saltmarsh, set by Causeways.
static var map: WorldMap
## Where boats and swimmers may go besides the sea round Port Maren: [from, to, metres round the line between them].
static var waters: Array[Array] = []


## How far a point lies beyond the waters of the islands, as a push back towards them. Zero inside. `reach` is the range round Port Maren.
static func adrift(x: float, z: float, reach: float) -> Vector3:
	var at := Vector2(x, z)
	var back := -at.normalized() * (at.length() - reach)
	if at.length() <= reach:
		return Vector3.ZERO
	for water in waters:
		var near := Geometry2D.get_closest_point_to_segment(at, water[0], water[1])
		var out: float = at.distance_to(near) - water[2]
		if out <= 0.0:
			return Vector3.ZERO
		if out < back.length():
			back = (near - at).normalized() * out
	return Vector3(back.x, 0, back.y)


## Metres of water at a place, 34 outside the map.
static func depth(x: float, z: float) -> float:
	if map == null or not map.covers(x, z):
		return 34.0
	return maxf(level(x, z) - map.height(x, z), 0.0)


## The surface without its waves.
static func level(x: float, z: float) -> float:
	if x < 2000.0:
		return 0.0
	var lake := Glassback.water_at(x, z)
	if not is_nan(lake):
		return lake
	return tide * Saltmarsh.reach(x, z) if tide != 0.0 else 0.0


## How much of the full swell reaches a place: little in the shallows and inside the bay.
static func strength(x: float, z: float) -> float:
	var bay := smoothstep(430.0, 240.0, Vector2(x - 50.0, (z - 640.0) * 0.8).length())
	return clampf(depth(x, z) / 9.0, 0.06, 1.0) * lerpf(1.0, 0.24, maxf(bay, _in_port(x, z)))


## 1 behind the moles of Tarrowmouth, 0 outside.
static func _in_port(x: float, z: float) -> float:
	if x < 2000.0 or z < 1100.0 or x > 3300.0:
		return 0.0
	var area := Tarrow.SHELTER
	var d := (SkelmarMap.local(x, z) - area.get_center()).abs() - area.size * 0.5
	return smoothstep(60.0, -20.0, Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() + minf(maxf(d.x, d.y), 0.0))


## Height of the water at a place, waves included.
static func height(x: float, z: float) -> float:
	var sum := 0.0
	for wave in WAVES:
		var k := TAU / wave.z
		sum += cos(k * (wave.x * x + wave.y * z) - sqrt(9.8 * k) * clock) * wave.w
	return sum * strength(x, z) + level(x, z)


## feet: how high they are over Sea.level().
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
