class_name Atlas
extends WorldMap
## The whole world as one map: Port Maren, and from the moment they are ready the bridge and the second island. Whoever
## asks for the height of the ground, a road or a place asks here, and the region it lies in answers. Roads and junctions of
## Port Maren keep their numbers; those of the regions after it are moved up by what `first_road` and `first_junction` say.

class Region:
	var map: WorldMap
	var first_road := 0
	var first_junction := 0

signal grown  ## another region has joined

var regions: Array[Region] = []


## Starts with one region. Its roads are shared, not copied.
static func over(first: WorldMap) -> Atlas:
	var atlas := Atlas.new()
	atlas.seed = first.seed
	atlas.low = first.low
	atlas.samples = first.samples
	atlas.names = first.names
	atlas.add(first)
	return atlas


func add(map: WorldMap) -> Region:
	var region := Region.new()
	region.map = map
	region.first_road = graph.roads.size()
	region.first_junction = graph.junctions.size()
	for j in map.graph.junctions.size():
		var id := graph.add_junction(map.graph.junctions[j], map.graph.signalled[j])
		var list: Array[Arm] = []
		for arm: Arm in map.arms.get(j, []):
			list.append(_moved_arm(arm, region.first_road))
		arms[id] = list
	for road in map.graph.roads:
		graph.add_road(road if region.first_road == 0 else _moved_road(road, region.first_junction))
	info.append_array(map.info)
	footpaths.append_array(map.footpaths)
	stairs.append_array(map.stairs)
	parking.append_array(map.parking)
	lots.append_array(map.lots)
	places.merge(map.places)
	interiors.merge(map.interiors)
	regions.append(region)
	grown.emit()
	return region


static func _moved_road(road: RoadGraph.Road, by: int) -> RoadGraph.Road:
	var out := road.copy()
	out.a += by
	out.b += by
	return out


static func _moved_arm(arm: Arm, by: int) -> Arm:
	var out := Arm.new()
	out.road = arm.road + by
	out.at_a = arm.at_a
	out.direction = arm.direction
	out.half_width = arm.half_width
	out.pavement = arm.pavement
	out.trim = arm.trim
	return out


## The region a point lies in, or null out at sea between them.
func region_at(x: float, z: float) -> Region:
	for region in regions:
		if region.map.covers(x, z):
			return region
	return null


## The region a junction of the joined graph belongs to.
func region_of_junction(junction: int) -> Region:
	for i in range(regions.size() - 1, -1, -1):
		if junction >= regions[i].first_junction:
			return regions[i]
	return null


func height(x: float, z: float) -> float:
	var region := region_at(x, z)
	return region.map.height(x, z) if region else -34.0


func ground_bytes() -> PackedByteArray:
	return regions[0].map.ground_bytes()


func covers(x: float, z: float) -> bool:
	return region_at(x, z) != null


func road_clearance(x: float, z: float) -> float:
	var region := region_at(x, z)
	return region.map.road_clearance(x, z) if region else 99.0


func is_built(x: float, z: float, margin := 0.0) -> bool:
	var region := region_at(x, z)
	return region != null and region.map.is_built(x, z, margin)


func district_at(position: Vector3) -> StringName:
	var region := region_at(position.x, position.z)
	return region.map.district_at(position) if region else &"sound"


func coast_distance(p: Vector2) -> Vector2:
	var region := region_at(p.x, p.y)
	return region.map.coast_distance(p) if region else Vector2(-500, -500)


func natural_height(x: float, z: float) -> float:
	var region := region_at(x, z)
	return region.map.natural_height(x, z) if region else -34.0
