class_name Ladder
extends RefCounted
## A ladder Ines can climb: on the great bridge, and on every radio mast. Whoever builds one adds it to `all` and takes it away again.

const RUNG := 0.3
const NEAR := 1.1

static var all: Array[Ladder] = []

var foot: Transform3D  # where she stands before it, -Z to the rungs
var high: float  # metres to the top landing
var top: Vector3  # where she steps off


static func stand(at: Transform3D, metres: float, landing: Vector3) -> Ladder:
	var ladder := Ladder.new()
	ladder.foot = at
	ladder.high = metres
	ladder.top = landing
	all.append(ladder)
	return ladder


## The ladder within reach of someone standing here, or null.
static func near(at: Vector3) -> Ladder:
	var found: Ladder
	var least := 1.0
	for ladder in all:
		var away := minf(ladder.foot.origin.distance_to(at) / NEAR, ladder.top.distance_to(at) / (NEAR + 0.3))
		if away < least:  # the nearest: on the deck of a mast one ladder ends where the next begins
			least = away
			found = ladder
	return found


func from_top(at: Vector3) -> bool:
	return top.distance_to(at) < foot.origin.distance_to(at)


## Adds the ladder itself to a batch: two rails and the rungs, with hoops round her back higher up. `origin` is the batch's own.
func draw(into: MeshBatch, colour: Color, origin: Vector3, hoops := true) -> void:
	var xf := Transform3D(foot.basis, foot.origin - origin)
	for x: float in [-0.24, 0.24]:
		into.rod(xf * Vector3(x, 0, -0.42), xf * Vector3(x, high + 1.1, -0.42), 0.03, colour, 4)
	for i in int(high / RUNG) + 1:
		into.rod(xf * Vector3(-0.24, i * RUNG, -0.42), xf * Vector3(0.24, i * RUNG, -0.42), 0.016, colour, 3)
	if hoops:
		for i in range(1, int(high / 3.0)):
			var y := i * 3.0
			var ring: Array[Vector3] = []
			for k in 7:
				var a := PI * k / 6.0
				ring.append(xf * Vector3(cos(a) * 0.42, y, -0.35 + sin(a) * 0.8))
			for k in 6:
				into.rod(ring[k], ring[k + 1], 0.018, colour, 3)
