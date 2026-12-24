class_name RoadCase
extends TestCase
## Shared road loop and driver set-up for traffic and population tests.

const TICKS := 120


## A loop of four roads with two lanes each way, on a flat floor.
func _loop(signalled := false) -> RoadGraph:
	_floor()
	var graph := RoadGraph.new()
	for at: Vector3 in [Vector3(0, 0, 0), Vector3(0, 0, -120), Vector3(120, 0, -120), Vector3(120, 0, 0)]:
		graph.add_junction(at, signalled)
	for i in 4:
		var road := RoadGraph.Road.new()
		road.a = i
		road.b = (i + 1) % 4
		road.lanes = 2
		road.points = PackedVector3Array([graph.junctions[road.a], graph.junctions[road.b]])
		graph.add_road(road)
	return graph


func _floor() -> void:
	var floor_body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1000, 2, 1000)
	collider.shape = shape
	collider.position.y = -1
	floor_body.add_child(collider)
	add_child(floor_body)


func _spawn(graph: RoadGraph, road: int, along: float, signals: TrafficSignals = null, forward := true) -> TrafficDriver:
	var car := Car.new()
	car.transform = graph.lane_transform(road, forward, 0, along).translated(Vector3.UP * 0.3)
	add_child(car)
	var driver := TrafficDriver.new()
	driver.graph = graph
	driver.signals = signals
	car.add_child(driver)
	driver.start(road, forward, 0, along)
	return driver
