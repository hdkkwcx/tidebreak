class_name Berths
extends RefCounted
## Jetties where boats can tie up, and the skerries off the headland. Landmarks builds them, missions and boats look them up here.

const DECK := 0.6  # metres above the sea
const YARD := &"boatyard"

## Where a jetty meets the shore, the way it runs, its length, and whether a ramp comes down to it from the quay.
## yachts: the row of berths across it that Landmarks fills with yachts.
const JETTIES: Dictionary[StringName, Dictionary] = {
	&"lighthouse": {"foot": Vector2(424.0, 877.0), "toward": Vector2(0.45, 0.893), "long": 36.0, "ramp": false},
	&"boatyard": {"bearing": -72.0, "long": 34.0, "ramp": true},
	&"north_quay": {"bearing": -30.0, "long": 74.0, "ramp": true, "yachts": true},
	&"custom_house": {"bearing": -16.0, "long": 74.0, "ramp": true, "yachts": true},
	&"northshore": {"foot": Vector2(161.0, -914.0), "toward": Vector2(0.174, -0.985), "long": 36.0, "ramp": false},
	&"westshore": {"foot": Vector2(-926.0, -163.0), "toward": Vector2(-0.985, -0.174), "long": 36.0, "ramp": false},
}
## What the chart calls the jetties that have no other place beside them.
const LANDINGS: Array[StringName] = [&"northshore", &"westshore", &"north_quay"]
const YACHT_ROW := Vector2i(10, 55)  # first and last berth across a yacht jetty; its end is kept for boats that come and go

## Boats anybody could take: [jetty, side, metres along it, what may lie there]. Side 1 at the lighthouse is kept for the story.
const MOORED: Array[Array] = [
	[&"north_quay", 1.0, 68.0, [&"gannet", &"tern"]], [&"north_quay", -1.0, 68.0, [&"tern", &"auk"]],
	[&"custom_house", 1.0, 68.0, [&"tern"]], [&"custom_house", -1.0, 68.0, [&"gannet"]],
	[&"boatyard", -1.0, 17.0, [&"tern"]],
	[&"lighthouse", -1.0, 28.0, [&"auk", &"tern"]],
	[&"northshore", 1.0, 30.0, [&"tern", &"auk"]], [&"northshore", -1.0, 29.0, [&"auk"]],
	[&"westshore", 1.0, 30.0, [&"auk"]], [&"westshore", -1.0, 29.0, [&"tern", &"gannet"]],
]
## Ines's own places at the yard's jetty: side, metres along it.
const SLIPS: Array[Vector2] = [Vector2(1, 28), Vector2(-1, 28), Vector2(1, 17)]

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


## A boat lying alongside, bow out to sea. side: 1 or -1. along: metres from the shore, or 6 m short of the end.
static func mooring(id: StringName, side := 1.0, beam := 2.16, along := -1.0) -> Transform3D:
	var xf := frame(id)
	return Transform3D(xf.basis.rotated(Vector3.UP, PI), xf * Vector3(side * (1.75 + beam * 0.5), 0.0, along if along >= 0.0 else JETTIES[id].long - 6.0))


## The spot on the planks beside that boat.
static func landing(id: StringName) -> Vector3:
	return frame(id) * Vector3(0.0, DECK, JETTIES[id].long - 6.0)


## The jetty whose planks are nearest, and how far away they are: {id, away}.
static func nearest(at: Vector3) -> Dictionary:
	var best := {"id": &"", "away": INF}
	for id in JETTIES:
		var local := frame(id).affine_inverse() * at
		var away := Vector2(maxf(absf(local.x) - 1.4, 0.0), maxf(maxf(-local.z, local.z - JETTIES[id].long), 0.0)).length()
		if away < best.away:
			best = {"id": id, "away": away}
	return best
