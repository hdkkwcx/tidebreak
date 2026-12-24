class_name Berths
extends RefCounted
## Jetties where boats can tie up, and the skerries off the headland. Landmarks builds them, missions and boats look them up here.

const DECK := 0.6  # metres above the sea

## Where a jetty meets the shore, the way it runs, its length, and whether a ramp comes down to it from the quay.
const JETTIES: Dictionary[StringName, Dictionary] = {
	&"lighthouse": {"foot": Vector2(424.0, 877.0), "toward": Vector2(0.45, 0.893), "long": 36.0, "ramp": false},
	&"boatyard": {"bearing": -72.0, "long": 34.0, "ramp": true},
}

## Basalt stacks standing in the sea west of the lighthouse headland: x, z, radius, height.
const SKERRIES: Array[Vector4] = [
	Vector4(292, 938, 5.5, 11), Vector4(268, 912, 4.0, 7), Vector4(256, 958, 6.5, 15), Vector4(232, 926, 4.5, 9),
	Vector4(219, 893, 5.0, 12), Vector4(203, 948, 4.0, 6), Vector4(247, 878, 3.5, 5), Vector4(188, 905, 5.5, 10),
]


## The shore end of a jetty at sea level, z running out along it.
static func frame(id: StringName) -> Transform3D:
	var jetty := JETTIES[id]
	var foot: Vector2 = jetty.foot if jetty.has("foot") else WorldMap.polar(WorldMap.BAY_RADIUS, jetty.bearing)
	var toward: Vector2 = (jetty.toward if jetty.has("toward") else WorldMap.BAY - foot).normalized()
	return Transform3D(Basis(Vector3(toward.y, 0, -toward.x), Vector3.UP, Vector3(toward.x, 0, toward.y)), Vector3(foot.x, 0, foot.y))


## A boat lying alongside near the end of the jetty, bow out to sea. side: 1 or -1.
static func mooring(id: StringName, side := 1.0, beam := 2.16) -> Transform3D:
	var xf := frame(id)
	return Transform3D(xf.basis.rotated(Vector3.UP, PI), xf * Vector3(side * (1.75 + beam * 0.5), 0.0, JETTIES[id].long - 6.0))


## The spot on the planks beside that boat.
static func landing(id: StringName) -> Vector3:
	return frame(id) * Vector3(0.0, DECK, JETTIES[id].long - 6.0)
