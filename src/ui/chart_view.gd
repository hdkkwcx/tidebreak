class_name ChartView
extends Control
## The chart of Port Maren: water, land, buildings, roads and a plotted course. The minimap and the full map both use it.
## Set `middle_at` (world x and z), `turn` and `zoom`, then call `refresh()`. Draw anything else on `marks`.

const GROUND := preload("res://src/ui/chart_ground.gdshader")
const LINE := preload("res://src/ui/chart_line.gdshader")
const BLOCK := preload("res://src/ui/chart_block.gdshader")
const DISC := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]

var middle_at := Vector2.ZERO
var turn := 0.0
var zoom := 0.6  # pixels per metre
var radius := 0.0  # above 0 cuts the chart to a circle
var course: Course

var marks := Control.new()

static var _meshes := {}  # built once for each city: graph instance id and its roads -> [roads, blocks, [heights, square] of each region]

var _ground := ColorRect.new()
var _blocks := MeshInstance2D.new()
var _casing := MeshInstance2D.new()
var _roads := MeshInstance2D.new()
var _course_edge := MeshInstance2D.new()
var _course := MeshInstance2D.new()
var _last_size := Vector2.INF
var _last_canvas_middle := Vector2.INF
var _last_centre := Vector2.INF
var _last_turn := INF
var _last_zoom := INF
var _last_radius := INF
var _drawn_course := -1
var _redrawing := -1  # the task that draws the grown chart


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	for layer: Control in [_ground, marks]:
		layer.mouse_filter = MOUSE_FILTER_IGNORE
		layer.set_anchors_preset(PRESET_FULL_RECT)
	_ground.material = _shader(GROUND)
	_blocks.material = _shader(BLOCK, Color(0.70, 0.76, 0.68, 0.17))
	_casing.material = _shader(LINE, Color(0.03, 0.075, 0.08, 0.85))
	_casing.material.set_shader_parameter("grow", 1.5)
	_roads.material = _shader(LINE, Color(0.62, 0.69, 0.64))
	_course_edge.material = _shader(LINE, UiStyle.DEEP)
	_course_edge.material.set_shader_parameter("grow", 2.2)
	_course.material = _shader(LINE, UiStyle.BUFF)
	for layer: MeshInstance2D in [_course_edge, _course]:
		layer.material.set_shader_parameter("along", true)
		layer.material.set_shader_parameter("least", 2.6)
	_course.material.set_shader_parameter("dash", 13.0)
	add_child(_ground)
	for layer: MeshInstance2D in [_blocks, _casing, _roads, _course_edge, _course]:
		add_child(layer)
	add_child(marks)


func show_city(graph: RoadGraph, map: WorldMap = null) -> void:
	if graph == null:
		return
	var key := _key(graph, map)
	if not _meshes.has(key):
		_meshes.clear()
		_meshes[key] = _drawn(_wanted(graph, map))
	var made: Array = _meshes[key]
	_casing.mesh = made[0]
	_roads.mesh = made[0]
	_blocks.mesh = made[1]
	_ground.material.set_shader_parameter("has_heights", not made[2].is_empty())
	for i in (made[2] as Array).size():
		_ground.material.set_shader_parameter(["heights", "heights_two", "heights_three"][i], made[2][i][0])
		_ground.material.set_shader_parameter(["square", "square_two", "square_three"][i], made[2][i][1])


## How many of the roads the chart shows.
static func _shown(graph: RoadGraph, map: WorldMap) -> int:
	return (map as Atlas).charted_roads() if map is Atlas else graph.roads.size()


## Another island adds to the same graph.
static func _key(graph: RoadGraph, map: WorldMap) -> Array:
	return [graph.get_instance_id(), _shown(graph, map)]


## What there is to draw, taken before a thread draws it: the world may go on growing meanwhile.
static func _wanted(graph: RoadGraph, map: WorldMap) -> Dictionary:
	var regions: Array[WorldMap] = []
	if map is Atlas:
		for region in (map as Atlas).charted():
			regions.append(region.map)
	elif map:
		regions.append(map)
	return {"roads": graph.roads.slice(0, _shown(graph, map)), "junctions": graph.junctions.duplicate(), "regions": regions}


static func _drawn(what: Dictionary) -> Array:
	return [_ribbons(what.roads, what.junctions), _footprints(what.regions), what.regions.map(_square)]


## Draws the chart anew in a thread after the world has grown, and shows it when it is done.
func show_grown(graph: RoadGraph, map: WorldMap) -> void:
	var made := [[]]
	_finish_drawing()
	var key := _key(graph, map)
	var what := _wanted(graph, map)
	var task := WorkerThreadPool.add_task(func() -> void: made[0] = _drawn(what), false, "chart")
	_redrawing = task
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
		if _redrawing != task:
			return  # the game was left, or the world has grown again
	_finish_drawing()
	_meshes.clear()
	_meshes[key] = made[0]
	show_city(graph, map)


func _finish_drawing() -> void:
	if _redrawing >= 0:
		WorkerThreadPool.wait_for_task_completion(_redrawing)
	_redrawing = -1


func _exit_tree() -> void:
	_finish_drawing()


func refresh() -> void:
	var middle := size * 0.5
	var on_canvas := get_global_transform() * middle
	var moved := middle_at != _last_centre or turn != _last_turn or size != _last_size or zoom != _last_zoom
	if moved or on_canvas != _last_canvas_middle or radius != _last_radius:
		var placed := Transform2D(turn, Vector2.ONE * zoom, 0.0, middle) * Transform2D(0.0, -middle_at)
		for layer: MeshInstance2D in [_blocks, _casing, _roads, _course_edge, _course]:
			if moved:
				layer.transform = placed
			if layer != _blocks and zoom != _last_zoom:
				layer.material.set_shader_parameter("scale", zoom)
			if on_canvas != _last_canvas_middle:
				layer.material.set_shader_parameter("middle", on_canvas)
			if radius != _last_radius:
				layer.material.set_shader_parameter("radius", radius)
		if middle_at != _last_centre:
			_ground.material.set_shader_parameter("centre", middle_at)
		if size != _last_size:
			_ground.material.set_shader_parameter("extent", size)
		if turn != _last_turn:
			_ground.material.set_shader_parameter("turn", turn)
		if zoom != _last_zoom:
			_ground.material.set_shader_parameter("scale", zoom)
		if radius != _last_radius:
			_ground.material.set_shader_parameter("radius", radius)
		_last_centre = middle_at
		_last_size = size
		_last_canvas_middle = on_canvas
		_last_turn = turn
		_last_zoom = zoom
		_last_radius = radius
	_course.visible = course != null and course.is_set()
	_course_edge.visible = _course.visible
	if _course.visible:
		if _drawn_course != course.plotted:
			_drawn_course = course.plotted
			_course.mesh = _course_mesh(course.points)
			_course_edge.mesh = _course.mesh
		_course.material.set_shader_parameter("from", course.travelled)
		_course_edge.material.set_shader_parameter("from", course.travelled)
		_course.material.set_shader_parameter("tint", course.tint)
	marks.queue_redraw()


## Where a world position falls in this control.
func to_view(at: Vector3) -> Vector2:
	return size * 0.5 + (Vector2(at.x, at.z) - middle_at).rotated(turn) * zoom


func to_world(point: Vector2) -> Vector2:
	return middle_at + ((point - size * 0.5) / zoom).rotated(-turn)


static func _shader(shader: Shader, tint := Color.WHITE) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = shader
	if shader != GROUND:
		made.set_shader_parameter("tint", tint)
	return made


static func _packed(side: Vector2, half_width: float) -> Color:
	return Color(side.x * 0.35 + 0.5, side.y * 0.35 + 0.5, clampf(half_width / 16.0, 0.0, 1.0))


static func _ribbons(roads: Array, junctions: PackedVector3Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var widest: Dictionary[int, float] = {}
	for road: RoadGraph.Road in roads:
		var half_width := road.lanes * road.lane_width
		_ribbon(tool, road.points, half_width, false)
		for end: int in [road.a, road.b]:
			widest[end] = maxf(widest.get(end, 0.0), half_width)
	for junction in widest:
		var at := junctions[junction]
		for i: int in [0, 1, 2, 0, 2, 3]:
			tool.set_color(_packed(DISC[i], widest[junction]))
			tool.set_uv(DISC[i])
			tool.add_vertex(Vector3(at.x, at.z, 0))
	return tool.commit()


static func _course_mesh(points: PackedVector3Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ribbon(tool, points, 0.5, true)
	return tool.commit()


static func _ribbon(tool: SurfaceTool, points: PackedVector3Array, half_width: float, measured: bool) -> void:
	var flat := PackedVector2Array()
	for p in points:
		var q := Vector2(p.x, p.z)
		if flat.is_empty() or flat[-1].distance_squared_to(q) > 0.01:
			flat.append(q)
	if flat.size() < 2:
		return
	var sides := PackedVector2Array()
	for i in flat.size():
		var before := (flat[i] - flat[maxi(i - 1, 0)]).normalized()
		var after := (flat[mini(i + 1, flat.size() - 1)] - flat[i]).normalized()
		var way := (before + after).normalized() if (before + after).length() > 0.2 else after
		sides.append(way.orthogonal() * minf(1.0 / maxf(way.dot(after if after != Vector2.ZERO else before), 0.5), 1.4))
	var gone := 0.0
	for i in range(1, flat.size()):
		var next := gone + flat[i].distance_to(flat[i - 1])
		for corner: Array in [[i - 1, -1.0, gone], [i, -1.0, next], [i, 1.0, next], [i - 1, -1.0, gone], [i, 1.0, next], [i - 1, 1.0, gone]]:
			tool.set_color(_packed(sides[corner[0]] * corner[1], half_width))
			tool.set_uv(Vector2(corner[2] if measured else 0.0, corner[1]))
			tool.add_vertex(Vector3(flat[corner[0]].x, flat[corner[0]].y, 0))
		gone = next


## Houses, and what is paved for aircraft.
static func _footprints(regions: Array[WorldMap]) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for map in regions:
		for lot in map.lots:
			var inset := 0.6
			var corners: Array[Vector3] = []
			for local: Vector3 in [Vector3(-lot.width * 0.5 + inset, 0, inset), Vector3(lot.width * 0.5 - inset, 0, inset), Vector3(lot.width * 0.5 - inset, 0, lot.depth - inset), Vector3(-lot.width * 0.5 + inset, 0, lot.depth - inset)]:
				corners.append(lot.transform * local)
			_square_of(tool, corners)
			any = true
		if map is SollenMap:
			for area in SollenMap.PAVED:
				var a := SollenMap.at(area.position)
				var b := SollenMap.at(area.end)
				_square_of(tool, [Vector3(a.x, 0, a.y), Vector3(b.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(a.x, 0, b.y)])
				any = true
	return tool.commit() if any else null


static func _square_of(tool: SurfaceTool, corners: Array[Vector3]) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.add_vertex(Vector3(corners[i].x, corners[i].z, 0))


static func _square(map: WorldMap) -> Array:
	return [_heights(map), Vector3(map.low.x, map.low.y, map.samples)]


static func _heights(map: WorldMap) -> ImageTexture:
	var image := Image.create_from_data(map.samples, map.samples, false, Image.FORMAT_RF, map.chart_bytes())
	image.convert(Image.FORMAT_RH)
	return ImageTexture.create_from_image(image)
