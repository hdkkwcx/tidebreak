class_name City
extends Node3D
## Draws Port Maren. Ground, roads, water and simple buildings are always there; detailed buildings, props and
## collision stream in around `focus` (or the active camera when focus is null).
## Worker threads build the data, and the main thread attaches a little of it each frame.

signal chunk_ready(key: Vector2i)

const CHUNK := 128.0
const PER_SIDE := 16
const LOAD_DISTANCE := 250.0
const KEEP_DISTANCE := 310.0
const FRAME_BUDGET_USEC := 1500
const MAX_JOBS := 4
const LIGHTS := 24

class Chunk:
	var key: Vector2i
	var origin: Vector3
	var buildings: Array[Building] = []
	var trees: Dictionary[StringName, Array] = {}
	var ground_faces := PackedVector3Array()
	var ground: MeshInstance3D
	var far: Array[Node3D] = []
	var job := -1
	var built := false
	var steps: Array[Callable] = []
	var near: Node3D
	var body: StaticBody3D
	var ready := false
	var mesh: ArrayMesh
	var placed: Dictionary[StringName, PackedFloat32Array] = {}
	var props: Dictionary[StringName, Array] = {}
	var boxes: Array[Array] = []
	var hulls: Array[PackedVector3Array] = []
	var faces := PackedVector3Array()
	var rooms: Array[Dictionary] = []
	var lamps: Array[Transform3D] = []
	var signals: Array[Array] = []  # [junction, road, transform]
	var lenses: MultiMesh

@export var city_seed := 7

var map: WorldMap
var focus: Node3D
var materials: CityMaterials
var props: PropKit
## 0 by day, 1 at night. Drives windows, street lights, signs and the lighthouse.
var night := 0.0:
	set(value):
		night = clampf(value, 0.0, 1.0)
		if materials:
			materials.night = night
		if landmarks:
			landmarks.night = night
var landmarks: Landmarks

var _roads: RoadBuilder
var _chunks: Dictionary[Vector2i, Chunk] = {}
var _lights: Array[SpotLight3D] = []
var _light_timer := 0.0
var _signal_timer := 0.0
var _clock := 0.0
var _water: MeshInstance3D
var _growth: Image  # r how much grass grows, g (metres to the kerb + 8) / 16, b lushness; one pixel per ground sample


static func chunk_of(at: Vector3) -> Vector2i:
	return Vector2i(clampi(floori((at.x + WorldMap.HALF) / CHUNK), 0, PER_SIDE - 1), clampi(floori((at.z + WorldMap.HALF) / CHUNK), 0, PER_SIDE - 1))


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if map == null:
		map = WorldMap.create(city_seed)
	materials = CityMaterials.new()
	materials.night = night
	materials.paint_signs(self)
	var rooms: Array[Projection] = []
	var halves := PackedVector3Array()
	for place in map.interiors:
		rooms.append(Projection((map.interiors[place].bounds as Transform3D).affine_inverse()))
		halves.append(map.interiors[place].size * 0.5)
	materials.building.set_shader_parameter("rooms", rooms)
	materials.building.set_shader_parameter("room_half", halves)
	materials.building.set_shader_parameter("room_count", rooms.size())
	if Building.kit == null:
		Building.kit = FacadeKit.new()
	props = StreetKit.new(materials)
	_roads = RoadBuilder.new(map)
	_build_base()
	_build_water()
	landmarks = Landmarks.new(self)
	add_child(landmarks)
	landmarks.night = night
	for i in LIGHTS:
		var light := SpotLight3D.new()
		light.light_color = Color(1.0, 0.68, 0.38)
		light.light_cull_mask = ~Interiors.LAYER
		light.spot_range = 26.0
		light.spot_angle = 74.0
		light.spot_attenuation = 0.9
		light.spot_angle_attenuation = 0.45
		light.light_energy = 0.0
		light.visible = false
		light.distance_fade_enabled = true
		light.distance_fade_begin = 60.0
		light.distance_fade_length = 30.0
		add_child(light)
		_lights.append(light)
	if focus:
		load_around(focus.global_position)


func _exit_tree() -> void:
	if Sea.map == map:
		Sea.map = null
	for chunk: Chunk in _chunks.values():
		if chunk.job >= 0:
			WorkerThreadPool.wait_for_task_completion(chunk.job)
			chunk.job = -1


## True once the detailed chunk under a point has its collision.
func is_loaded(at: Vector3) -> bool:
	return _chunks[chunk_of(at)].ready


## Loads everything near a point before returning. Use it when starting, teleporting or loading a save.
func load_around(at: Vector3, distance := 90.0) -> void:
	var wanted: Array[Chunk] = []
	for chunk: Chunk in _chunks.values():
		if _distance(chunk, at) <= distance and not chunk.ready:
			if chunk.job < 0 and not chunk.built:
				_start(chunk)
			wanted.append(chunk)
	for chunk in wanted:
		if chunk.job >= 0:
			WorkerThreadPool.wait_for_task_completion(chunk.job)
			chunk.job = -1
			_plan_steps(chunk)
		while not chunk.steps.is_empty():
			(chunk.steps.pop_front() as Callable).call()


func _process(delta: float) -> void:
	_clock += delta
	materials.water.set_shader_parameter("clock", Sea.clock)
	BoatWake.look().set_shader_parameter("clock", Sea.clock)
	var viewer: Node3D = focus if is_instance_valid(focus) else get_viewport().get_camera_3d()
	if viewer:
		_stream(viewer.global_position)
		_water.position = Vector3(snappedf(viewer.global_position.x, 2.5), 0, snappedf(viewer.global_position.z, 2.5))
		_light_timer -= delta
		if _light_timer <= 0.0:
			_light_timer = 0.25
			_place_lights(viewer.global_position)
	_signal_timer -= delta
	if _signal_timer <= 0.0:
		_signal_timer = 0.2
		_show_signals()


func _physics_process(delta: float) -> void:
	Sea.clock += delta


func _distance(chunk: Chunk, at: Vector3) -> float:
	var low := chunk.origin
	return Vector2(maxf(maxf(low.x - at.x, at.x - low.x - CHUNK), 0.0), maxf(maxf(low.z - at.z, at.z - low.z - CHUNK), 0.0)).length()


func _stream(at: Vector3) -> void:
	var jobs := 0
	var waiting: Array[Chunk] = []
	for chunk: Chunk in _chunks.values():
		var distance := _distance(chunk, at)
		if chunk.job >= 0:
			if WorkerThreadPool.is_task_completed(chunk.job):
				WorkerThreadPool.wait_for_task_completion(chunk.job)
				chunk.job = -1
				_plan_steps(chunk)
			else:
				jobs += 1
		elif distance > KEEP_DISTANCE and (chunk.near or chunk.built):
			_drop(chunk)
		elif distance <= LOAD_DISTANCE and not chunk.built:
			waiting.append(chunk)
	waiting.sort_custom(func(a: Chunk, b: Chunk) -> bool: return _distance(a, at) < _distance(b, at))
	for chunk in waiting:
		if jobs >= MAX_JOBS:
			break
		_start(chunk)
		jobs += 1
	var start := Time.get_ticks_usec()
	var attaching: Array[Chunk] = []
	for chunk: Chunk in _chunks.values():
		if not chunk.steps.is_empty():
			attaching.append(chunk)
	attaching.sort_custom(func(a: Chunk, b: Chunk) -> bool: return _distance(a, at) < _distance(b, at))
	for chunk in attaching:
		while not chunk.steps.is_empty():
			if Time.get_ticks_usec() - start > FRAME_BUDGET_USEC:
				return
			(chunk.steps.pop_front() as Callable).call()


func _start(chunk: Chunk) -> void:
	chunk.built = true
	chunk.job = WorkerThreadPool.add_task(_build_near.bind(chunk), false, "city chunk")


func _drop(chunk: Chunk) -> void:
	chunk.steps.clear()
	chunk.built = false
	chunk.ready = false
	chunk.mesh = null
	chunk.lenses = null
	chunk.lamps = []
	chunk.signals = []
	chunk.placed = {}
	chunk.rooms = []
	if chunk.near:
		chunk.near.queue_free()
		chunk.near = null
	for node in chunk.far:
		node.visible = true


# --- Always-present geometry -------------------------------------------------------------------------------------

func _build_base() -> void:
	var list: Array[Chunk] = []
	for x in PER_SIDE:
		for z in PER_SIDE:
			var chunk := Chunk.new()
			chunk.key = Vector2i(x, z)
			chunk.origin = Vector3(x * CHUNK - WorldMap.HALF, 0, z * CHUNK - WorldMap.HALF)
			_chunks[chunk.key] = chunk
			list.append(chunk)
	for lot in map.lots:
		if lot.style != &"landmark":
			var middle := lot.transform * Vector3(0, 0, lot.depth * 0.5)
			_chunks[chunk_of(middle)].buildings.append(Building.new(lot, map.seed))
	var results: Array[Dictionary] = []
	results.resize(list.size())
	_growth = Image.create_empty(WorldMap.SIDE, WorldMap.SIDE, false, Image.FORMAT_RGB8)
	var task := WorkerThreadPool.add_group_task(func(i: int) -> void: results[i] = _base_data(list[i]), list.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	for i in list.size():
		var chunk := list[i]
		var data := results[i]
		if data.is_empty():
			continue
		_growth.blit_rect(data.growth, Rect2i(Vector2i.ZERO, data.growth.get_size()), chunk.key * int(CHUNK / WorldMap.CELL))
		var ground := MeshInstance3D.new()
		ground.mesh = data.ground
		ground.position = chunk.origin
		add_child(ground)
		chunk.ground = ground
		if (data.far as ArrayMesh).get_surface_count() > 0:
			var far := MeshInstance3D.new()
			far.mesh = data.far
			far.position = chunk.origin
			far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(far)
			chunk.far.append(far)
		for prop: StringName in chunk.trees:
			var name := StringName(prop + "_far")
			if props.meshes.has(name):
				var trees := _scatter(name, _buffer(chunk.trees[prop], chunk.origin, 0.25))
				trees.position = chunk.origin
				trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(trees)
				chunk.far.append(trees)


func _base_data(chunk: Chunk) -> Dictionary:
	var side := int(CHUNK / WorldMap.CELL) + 1
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var growth := PackedByteArray()
	var highest := -INF
	for iz in side:
		for ix in side:
			var x := chunk.origin.x + ix * WorldMap.CELL
			var z := chunk.origin.z + iz * WorldMap.CELL
			var h := map.height(x, z)
			highest = maxf(highest, h)
			# Tuck the ground under road surfaces so it never shows through.
			points.append(Vector3(ix * WorldMap.CELL, h - 0.4 * smoothstep(-0.6, -1.8, map.road_clearance(x, z)), iz * WorldMap.CELL))
			normals.append(map.normal(x, z))
			var cover := _ground_cover(x, z, h)
			colours.append(cover)
			var grows := clampf(1.0 - cover.r * 2.4, 0.0, 1.0) * clampf(1.0 - cover.g * 2.4, 0.0, 1.0) * clampf(1.5 - cover.a * 2.2, 0.0, 1.0)
			grows *= smoothstep(0.72, 0.84, normals[-1].y) * smoothstep(1.6, 2.4, h)
			growth.append_array([int(grows * 255.0), int(clampf((map.road_clearance(x, z) + 8.0) / 16.0, 0.0, 1.0) * 255.0), int(cover.b * 255.0)])
	var out := {}
	if highest < -22.0:
		return out
	var indices := PackedInt32Array()
	for iz in side - 1:
		for ix in side - 1:
			var i := iz * side + ix
			indices.append_array([i, i + 1, i + side, i + 1, i + side + 1, i + side])
	for place in map.interiors:
		var room := map.interiors[place]
		if room.has("over_water"):
			continue
		var span := (room.bounds as Transform3D).origin - chunk.origin
		if absf(span.x - CHUNK * 0.5) < CHUNK * 0.5 + 25.0 and absf(span.z - CHUNK * 0.5) < CHUNK * 0.5 + 25.0:
			indices = _cut_floor(points, normals, colours, indices, room, chunk.origin)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, materials.terrain)
	var faces := PackedVector3Array()
	faces.resize(indices.size())
	for i in indices.size():
		faces[i] = points[indices[i]]
	var road := MeshBatch.new()
	_roads.build(chunk.key, chunk.origin, road, true)
	road.add_to(mesh, materials.road)
	faces.append_array(road.faces())
	chunk.ground_faces = faces
	out["ground"] = mesh
	out["growth"] = Image.create_from_data(side, side, false, Image.FORMAT_RGB8, growth)
	var far := MeshBatch.new()
	for building in chunk.buildings:
		building.draw_far(far, chunk.origin)
	var far_mesh := ArrayMesh.new()
	far.add_to(far_mesh, materials.skyline)
	out["far"] = far_mesh
	_plant(chunk)
	return out


## Takes the ground away inside a room, so that a hillside never shows through the floor. Works on the drawn mesh and on
## collision; map.height is untouched.
func _cut_floor(points: PackedVector3Array, normals: PackedVector3Array, colours: PackedColorArray, indices: PackedInt32Array, room: Dictionary, origin: Vector3) -> PackedInt32Array:
	var into := (room.bounds as Transform3D).affine_inverse() * Transform3D(Basis.IDENTITY, origin)
	var half: Vector3 = room.size * 0.5
	var low := Vector2(-half.x - 0.12, -half.z + 0.1)
	var high := Vector2(half.x + 0.12, half.z + 0.1)
	var out := PackedInt32Array()
	for t in range(0, indices.size(), 3):
		var ring: Array[Array] = []  # [x and z in the room, point, normal, colour]
		var box := Rect2()
		for k in 3:
			var i := indices[t + k]
			var local := into * points[i]
			var flat := Vector2(local.x, local.z)
			box = Rect2(flat, Vector2.ZERO) if k == 0 else box.expand(flat)
			ring.append([flat, points[i], normals[i], colours[i]])
		if box.end.x <= low.x or box.end.y <= low.y or box.position.x >= high.x or box.position.y >= high.y:
			out.append_array([indices[t], indices[t + 1], indices[t + 2]])
			continue
		# Slice off what lies beyond each side in turn; whatever is left at the end is inside and goes.
		for side in 4:
			var axis := side / 2
			var sign := 1.0 if side % 2 else -1.0
			var limit := high[axis] if side % 2 else -low[axis]
			var inside: Array[Array] = []
			var beyond: Array[Array] = []
			for k in ring.size():
				var a := ring[k]
				var b := ring[(k + 1) % ring.size()]
				var da := (a[0] as Vector2)[axis] * sign - limit
				var db := (b[0] as Vector2)[axis] * sign - limit
				(beyond if da > 0.0 else inside).append(a)
				if (da > 0.0) != (db > 0.0):
					var share := da / (da - db)
					var cut := [(a[0] as Vector2).lerp(b[0], share), (a[1] as Vector3).lerp(b[1], share), (a[2] as Vector3).lerp(b[2], share), (a[3] as Color).lerp(b[3], share)]
					inside.append(cut)
					beyond.append(cut)
			if beyond.size() > 2:
				var first := points.size()
				for corner in beyond:
					points.append(corner[1])
					normals.append(corner[2])
					colours.append(corner[3])
				for k in range(1, beyond.size() - 1):
					out.append_array([first, first + k, first + k + 1])
			ring = inside
			if ring.size() < 3:
				break
	return out


## What the ground itself sounds like underfoot, from the same weights the terrain is drawn with.
func ground_sound(x: float, z: float) -> StringName:
	var cover := _ground_cover(x, z, map.height(x, z))
	if cover.r > 0.45:
		return &"stone"
	var sand := cover.g * (1.0 - cover.r)
	return &"sand" if sand > 0.45 or cover.a * (1.0 - cover.r) * (1.0 - cover.g) > 0.6 else &"grass"  # cinders crunch like sand


## Terrain shader weights: paving, black sand, lushness, ash.
func _ground_cover(x: float, z: float, h: float) -> Color:
	var clear := map.road_clearance(x, z)
	var coast := map.coast_distance(Vector2(x, z))
	var district := map.district_at(Vector3(x, h, z))
	var paved := 0.0
	var ash := 0.0
	var lush := 0.35
	match district:
		&"harbour":
			paved = smoothstep(60.0, 30.0, clear)
			ash = 0.5
		&"exchange":
			paved = smoothstep(15.0, 7.0, clear)
			lush = 0.75
		&"terraces":
			# The old town only; the hill roads above it are open country.
			paved = smoothstep(9.0, 1.0, clear) * smoothstep(800.0, 745.0, WorldMap.bearing(Vector2(x, z)).x)
			lush = 0.7
		&"ashworks":
			paved = smoothstep(9.0, 1.0, clear) * 0.7
			ash = 0.85
			lush = 0.1
		&"northshore":
			lush = 0.62
	if map.info.size() > 0 and h > 60.0:
		ash = maxf(ash, smoothstep(70.0, 130.0, h) * 0.7)
	var sand := smoothstep(4.6, 3.0, h) * smoothstep(12.0, 30.0, coast.y) if district != &"harbour" else 0.0
	if h < 0.2:
		sand = 1.0
		paved = 0.0
	return Color(clampf(paved, 0, 1), clampf(sand, 0, 1), lush, clampf(ash, 0, 1))


## Chooses where trees and shrubs grow in a chunk.
func _plant(chunk: Chunk) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = hash([map.seed, chunk.key, "plants"])
	var cells := 14
	var step := CHUNK / cells
	for i in cells * cells:
		var x := chunk.origin.x + (i % cells + random.randf()) * step
		var z := chunk.origin.z + (i / cells + random.randf()) * step
		var roll := random.randf()
		var kind := random.randf()
		var turn := random.randf() * TAU
		var size := random.randf_range(0.75, 1.3)
		var h := map.height(x, z)
		if h < 1.6 or map.road_clearance(x, z) < 2.2 or map.is_built(x, z, 1.6):
			continue
		var coast := map.coast_distance(Vector2(x, z))
		if coast.y < 26.0 or map.normal(x, z).y < 0.72:
			continue
		var chance := 0.4
		var prop: StringName = &"fig"
		match map.district_at(Vector3(x, h, z)):
			&"harbour": chance = 0.05
			&"exchange":
				chance = 0.5
				prop = &"fig" if kind < 0.6 else &"palm"
			&"terraces":
				chance = 0.55 if h < 75.0 else 0.3
				prop = &"fig" if kind < 0.55 else (&"parasol" if kind < 0.8 else &"palm")
			&"ashworks":
				chance = 0.07
				prop = &"parasol"
			&"northshore":
				chance = 0.42 if h > 4.5 else 0.12
				prop = &"palm" if h < 7.0 and kind < 0.75 else (&"parasol" if kind < 0.7 else &"fig")
		chance *= smoothstep(200.0, 110.0, h) * (0.55 + 0.9 * smoothstep(-0.2, 0.3, map._hill_noise.get_noise_2d(x * 2.0, z * 2.0)))
		var at := Transform3D(Basis.from_euler(Vector3(random.randf_range(-0.06, 0.06), turn, 0)).scaled(Vector3.ONE * size), Vector3(x, h - 0.05, z))
		if roll < chance:
			chunk.trees.get_or_add(prop, []).append(at)
		elif roll < chance * 2.4 and h > 3.5:
			chunk.trees.get_or_add(&"shrub", []).append(at)
	# Street trees and palms along the avenues, between the lamps.
	for piece: Array in _roads.by_chunk.get(chunk.key, []):
		var strip: RoadBuilder.Strip = piece[0]
		var road := map.graph.roads[strip.road]
		if map.info[strip.road].kind != &"avenue" and not (road.district == &"exchange" and map.info[strip.road].kind == &"street"):
			continue
		for lamp in _roads.lamps(strip, piece[1], piece[2]):
			var at := lamp
			at.origin = lamp.origin + lamp.basis.x * RoadBuilder.LAMP_SPACING * 0.5 + lamp.basis.z * 0.45
			var clear := map.road_clearance(at.origin.x, at.origin.z)
			if clear > -0.4 or clear < -strip.pavement:
				continue
			var prop: StringName = &"palm" if road.district == &"harbour" else &"fig"
			chunk.trees.get_or_add(prop, []).append(Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.72, 0.95)), at.origin))


func _build_water() -> void:
	var image := Image.create_from_data(WorldMap.SIDE, WorldMap.SIDE, false, Image.FORMAT_RF, map.ground_bytes())
	var levels := ImageTexture.create_from_image(image)
	Sea.map = map
	for look: ShaderMaterial in [materials.water, BoatWake.look()]:
		look.set_shader_parameter("ground", levels)
		look.set_shader_parameter("half_size", WorldMap.HALF + WorldMap.CELL * 0.5)
	BoatWake.look().set_shader_parameter("noise_map", materials.water.get_shader_parameter("noise_map"))
	if DisplayServer.get_name() != "headless":
		add_child(Meadow.new(self, levels, _growth))
	# Rings of quads that grow with distance, following the viewer in whole steps.
	var points := PackedVector3Array()
	var indices := PackedInt32Array()
	var spans: Array[float] = []
	var at := 0.0
	var step := 2.5
	while at < 9000.0:
		spans.append(at)
		at += step
		if at > 70.0:
			step *= 1.12
	spans.append(9000.0)
	var line: Array[float] = []
	for i in range(spans.size() - 1, 0, -1):
		line.append(-spans[i])
	line.append_array(spans)
	var count := line.size()
	for z in line:
		for x in line:
			points.append(Vector3(x, 0, z))
	for z in count - 1:
		for x in count - 1:
			var i := z * count + x
			indices.append_array([i, i + 1, i + count, i + 1, i + count + 1, i + count])
	var normals := PackedVector3Array()
	normals.resize(points.size())
	normals.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = AABB(Vector3(-9000, -3, -9000), Vector3(18000, 6, 18000))
	_water = MeshInstance3D.new()
	_water.mesh = mesh
	_water.material_override = materials.water
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)


# --- Detailed chunks ---------------------------------------------------------------------------------------------

## Runs on a worker thread.
func _build_near(chunk: Chunk) -> void:
	var parts := CityParts.new()
	parts.origin = chunk.origin
	parts.land = map
	var solid := parts.solid
	chunk.placed = {}
	chunk.lamps = []
	chunk.signals = []
	parts.faces = chunk.ground_faces.duplicate()
	for building in chunk.buildings:
		building.signs = building.signs.slice(0, building.fixed_signs)
		building.draw(parts)
	var dressing := Dressing.new(parts, hash([map.seed, chunk.key, "dressing"]))
	for piece: Array in _roads.by_chunk.get(chunk.key, []):
		dressing.street(piece[0], piece[1], piece[2])
	dressing.ground(CHUNK)
	chunk.boxes = parts.boxes
	chunk.hulls = parts.hulls
	chunk.faces = parts.faces
	chunk.props = parts.props
	chunk.rooms = parts.rooms
	for room in chunk.rooms:
		var furniture := ArrayMesh.new()
		(room.mesh as MeshBatch).add_to(furniture, materials.furniture)
		room.mesh = furniture
	_grass(chunk)
	for line in map.stairs:
		if chunk_of((line[0] + line[1]) * 0.5) == chunk.key:
			_stairs(chunk, solid, line)
	_furnish(chunk)
	var mesh := ArrayMesh.new()
	solid.add_to(mesh, materials.building)
	parts.glass.add_to(mesh, materials.glass)
	parts.signs.add_to(mesh, materials.sign)
	parts.clear.add_to(mesh, materials.clear)
	parts.glow.add_to(mesh, materials.glow)
	chunk.mesh = mesh
	for prop: StringName in chunk.trees:
		chunk.props.get_or_add(prop, []).append_array(chunk.trees[prop])
	for prop: StringName in chunk.props:
		chunk.placed[prop] = _buffer(chunk.props[prop], chunk.origin, 0.25 if prop in [&"fig", &"parasol", &"palm", &"shrub", &"tuft"] else 0.0, prop in StreetKit.PAINTED)
		if props.solid_size.has(prop):
			var size: Vector3 = props.solid_size[prop]
			for at: Transform3D in chunk.props[prop]:
				var local := Transform3D(at.basis.orthonormalized(), at.origin - chunk.origin)
				chunk.boxes.append([local * Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5, 0)), size, PropKit.MADE_OF.get(prop, &"metal")])


## Tufts of coarse grass on open ground, only in detailed chunks.
func _grass(chunk: Chunk) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = hash([map.seed, chunk.key, "grass"])
	var out: Array[Transform3D] = []
	for i in 2600:
		var x := chunk.origin.x + random.randf() * CHUNK
		var z := chunk.origin.z + random.randf() * CHUNK
		if map._detail_noise.get_noise_2d(x * 1.7, z * 1.7) < -0.12:
			continue
		var h := map.height(x, z)
		if h < 2.6 or map.road_clearance(x, z) < 1.0:
			continue
		var cover := _ground_cover(x, z, h)
		if cover.r > 0.45 or cover.g > 0.4 or cover.a > 0.6 or map.normal(x, z).y < 0.78 or map.is_built(x, z, 0.4):
			continue
		# Grass grows in clumps.
		for k in random.randi_range(3, 8):
			var gx := x + random.randfn(0.0, 0.7)
			var gz := z + random.randfn(0.0, 0.7)
			if map.road_clearance(gx, gz) < 0.4 or map.is_built(gx, gz, 0.1):
				continue
			var size := Vector3(1, random.randf_range(0.7, 1.4), 1) * random.randf_range(0.8, 1.5)
			out.append(Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(size), Vector3(gx, map.height(gx, gz) - 0.04, gz)))
	if not out.is_empty():
		chunk.props[&"tuft"] = out


## Transforms and tints as a MultiMesh buffer. vary is how far the tint may stray.
static func _buffer(places: Array, origin: Vector3, vary: float, painted := false) -> PackedFloat32Array:
	const PAINTS := [Color(0.35, 0.12, 0.07), Color(0.05, 0.16, 0.2), Color(0.28, 0.26, 0.2), Color(0.08, 0.17, 0.1), Color(0.33, 0.2, 0.05), Color(0.12, 0.13, 0.15)]
	var out := PackedFloat32Array()
	for at: Transform3D in places:
		var b := at.basis
		var o := at.origin - origin
		var tint := Color.WHITE
		var number := hash(at.origin)
		if painted:
			tint = PAINTS[number % PAINTS.size()]
		elif vary > 0.0:
			var light := 1.0 + ((number % 100) / 100.0 - 0.5) * vary * 2.0
			tint = Color(light * (1.0 + ((number / 100) % 100) / 100.0 * vary), light, light * 0.95)
		out.append_array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z, tint.r, tint.g, tint.b, 1.0])
	return out


func _scatter(prop: StringName, buffer: PackedFloat32Array) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = props.meshes[prop]
	many.instance_count = buffer.size() / 16
	many.buffer = buffer
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	return node


## Broad basalt steps with landings and side walls; the collision is a smooth ramp.
func _stairs(chunk: Chunk, solid: MeshBatch, line: PackedVector3Array) -> void:
	var from := line[0]
	var to := line[1]
	var flat := Vector3(to.x - from.x, 0, to.z - from.z)
	var length := flat.length()
	var ahead := flat / length
	var right := ahead.cross(Vector3.UP)
	var xf := Transform3D(Basis(right, Vector3.UP, -ahead), from - chunk.origin)
	var climb := to.y - from.y
	var risers := maxi(roundi(absf(climb) / 0.16), 1)
	var rise := climb / risers
	var tread := 0.34
	var flights := maxi(ceili(risers / 12.0), 1)
	var landing := (length - risers * tread) / (flights + 1)
	var stone := MeshBatch.tint(Color(0.8, 0.92, 1.15) * 2.0, 16)
	var top := MeshBatch.tint(Color(0.9, 0.9, 0.92), 14)
	var pale := MeshBatch.tint(Color(0.75, 0.74, 0.7), 11)
	var half := 1.7
	var at := 0.0
	var y := 0.0
	var step := 0
	var ramp := PackedVector3Array([Vector3(0, 0, 0)])
	for flight in flights + 1:
		solid.box(xf, Vector3(-half, y - 1.2, -at - landing), Vector3(half, y, -at), top, 4 + (16 if rise > 0 else 32), 3.0)
		at += landing
		ramp.append(Vector3(0, y, -at))
		if flight == flights:
			break
		for i in mini(12, risers - step):
			y += rise
			step += 1
			solid.box(xf, Vector3(-half, y - 0.5, -at - tread), Vector3(half, y, -at), stone, 4 + (16 if rise > 0 else 32), 3.0)
			at += tread
		ramp.append(Vector3(0, y, -at))
	for i in ramp.size() - 1:
		var a := ramp[i]
		var b := ramp[i + 1]
		var p := func(x: float, v: Vector3) -> Vector3: return xf * (v + Vector3(x, 0, 0))
		chunk.faces.append_array([p.call(-half, a), p.call(half, b), p.call(half, a), p.call(-half, a), p.call(-half, b), p.call(half, b)])
		for side: float in [-1.0, 1.0]:
			# Sloping side wall with a pale coping.
			var x0 := side * half
			var x1 := side * (half + 0.32)
			var up := Vector3.UP * 0.85
			var down := Vector3.DOWN * 2.2
			var u := Vector2(3, 1)
			var inner := [Vector3(x0, 0, 0), Vector3(x1, 0, 0)]
			for face in 2:
				var e: Vector3 = inner[face]
				if (side > 0.0) == (face == 1):
					solid.quad(xf * (a + e + down), xf * (b + e + down), xf * (b + e + up), xf * (a + e + up), stone, u, u, u, u)
				else:
					solid.quad(xf * (b + e + down), xf * (a + e + down), xf * (a + e + up), xf * (b + e + up), stone, u, u, u, u)
			var lo := minf(x0, x1) - 0.04
			var hi := maxf(x0, x1) + 0.04
			solid.quad(xf * (a + up + Vector3(lo, 0.06, 0)), xf * (a + up + Vector3(hi, 0.06, 0)), xf * (b + up + Vector3(hi, 0.06, 0)), xf * (b + up + Vector3(lo, 0.06, 0)), pale, u, u, u, u)
			var middle := (a + b) * 0.5 + Vector3((x0 + x1) * 0.5, 0.0, 0)
			var slope := b - a
			if slope.length() > 0.05:
				var turn := Basis.looking_at(slope.normalized(), Vector3.UP)
				chunk.boxes.append([xf * Transform3D(turn, middle), Vector3(0.32, 1.7, slope.length())])
	chunk.lamps.append(Transform3D(Basis(Vector3.UP, atan2(-right.x, -right.z)), (from + to) * 0.5 - right * 2.4 + Vector3.UP * 0.0))
	chunk.props.get_or_add(&"lamp", []).append(chunk.lamps[chunk.lamps.size() - 1])


## Lamps, signals, benches, bins and other things along the streets of a chunk.
func _furnish(chunk: Chunk) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = hash([map.seed, chunk.key, "street"])
	var add := func(prop: StringName, at: Transform3D) -> void: chunk.props.get_or_add(prop, []).append(at)
	# Places a group [[prop, transform], ...] beside a lamp if all of it keeps off the road; near a junction the pavement may end first.
	var beside := func(group: Array[Array]) -> bool:
		for thing in group:
			if not _roads.is_off_road(thing[1], props.solid_size[thing[0]]):
				return false
		for thing in group:
			add.call(thing[0], thing[1])
		return true
	for piece: Array in _roads.by_chunk.get(chunk.key, []):
		var strip: RoadBuilder.Strip = piece[0]
		var road := map.graph.roads[strip.road]
		var facts := map.info[strip.road]
		if facts.kind == &"coast":
			_barriers(chunk, strip, piece[1], piece[2])
			continue
		for lamp in _roads.lamps(strip, piece[1], piece[2]):
			chunk.lamps.append(lamp)
			add.call(&"lamp", lamp)
			var x := lamp.basis.x
			var out := lamp.basis.z
			var wide := strip.pavement
			var roll := random.randf()
			if wide > 2.4:
				if roll < 0.55:
					# Bench with its back to the traffic, and a bin beside it.
					for side: float in [1.0, -1.0]:
						if beside.call([[&"bench", Transform3D(lamp.basis.rotated(Vector3.UP, PI), lamp.origin + x * 3.4 * side + out * 0.06)],
								[&"bin", Transform3D(lamp.basis, lamp.origin + x * 5.0 * side + out * 0.1)]] as Array[Array]):
							break
				elif roll < 0.8 and wide > 3.0:
					beside.call([[&"planter", Transform3D(lamp.basis, lamp.origin - x * 4.5 + out * 0.2)]] as Array[Array])
				if road.district in [&"exchange", &"harbour"] and random.randf() < 0.22 and wide > 3.0:
					beside.call([[&"kiosk", Transform3D(lamp.basis.rotated(Vector3.UP, PI), lamp.origin - x * 8.5 + out * 0.2)]] as Array[Array])
				if random.randf() < 0.3:
					beside.call([[&"cabinet", Transform3D(lamp.basis, lamp.origin + x * 9.0 + out * 0.05)]] as Array[Array])
			elif random.randf() < 0.35:
				add.call(&"bin", Transform3D(lamp.basis, lamp.origin + x * 1.2))
			if road.district == &"ashworks" or (road.district == &"harbour" and facts.kind == &"haul"):
				if random.randf() < 0.5:
					add.call(&"barrels", Transform3D(lamp.basis, lamp.origin - x * 6.0 + out * (wide + 1.4)))
	for j in _roads.junctions_by_chunk.get(chunk.key, PackedInt32Array()):
		# The regular lamps stop short of junctions, so each street mouth gets its own, set back where turning cars cannot clip it.
		for arm: WorldMap.Arm in map.arms[j]:
			if map.info[arm.road].kind == &"coast":
				continue
			var corner := _roads._mouth(arm, Vector3.ZERO)
			var post := Transform3D(Basis(Vector3.UP.cross(corner.side), Vector3.UP, corner.side), corner.right + corner.side * clampf(corner.pavement - 0.5, 0.55, 1.1) + corner.direction * 6.5 + Vector3.UP * corner.rise)
			chunk.lamps.append(post)
			add.call(&"lamp", post)
		if not map.graph.signalled[j]:
			continue
		for arm: WorldMap.Arm in map.arms[j]:
			var mouth := _roads._mouth(arm, Vector3.ZERO)
			# Traffic arrives on its own right, which is the left when looking out of the junction.
			var at: Vector3 = mouth.left - mouth.side * 0.5 + mouth.direction * 5.4 + Vector3.UP * mouth.rise
			var facing: Vector3 = mouth.direction
			var place := Transform3D(Basis(Vector3.UP.cross(-facing), Vector3.UP, -facing), at)
			add.call(&"signal", place)
			chunk.signals.append([j, arm.road, place])
	for building in chunk.buildings:
		var lot := building.lot
		if lot.style in [&"warehouse", &"shed"] and random.randf() < 0.6:
			var at := lot.transform * Vector3((random.randf() - 0.5) * lot.width * 0.7, 0, -1.4)
			if map.road_clearance(at.x, at.z) > 0.6:
				add.call([&"crate", &"barrels"][random.randi_range(0, 1)], Transform3D(lot.transform.basis.rotated(Vector3.UP, random.randf_range(-0.2, 0.2)), map.position_on_ground(at.x, at.z)))


## Low walls wherever a country road has a drop beside it.
func _barriers(chunk: Chunk, strip: RoadBuilder.Strip, first: int, end: int) -> void:
	for i in range(first, end):
		var a := strip.centre[i]
		var b := strip.centre[i + 1]
		var middle := (a + b) * 0.5
		var right := (strip.right[i] + strip.right[i + 1]).normalized()
		for side: float in [1.0, -1.0]:
			var out := right * side
			var edge := middle + out * (strip.out + 1.35)
			var beyond := middle + out * (strip.out + 9.0)
			if map.height(beyond.x, beyond.z) > middle.y - 1.7 or map.road_clearance(edge.x, edge.z) < -1.2:
				continue
			var along := (b - a).normalized()
			var x := along * -side
			var up := out.cross(-x).normalized()
			up = up if up.y > 0.0 else -up
			var stretch := (b - a).length() / 4.0
			chunk.props.get_or_add(&"barrier", []).append(Transform3D(Basis(x * stretch * 1.02, up, x.cross(up)), edge))


## Splits attaching a finished chunk into small steps for the frame budget.
func _plan_steps(chunk: Chunk) -> void:
	chunk.near = Node3D.new()
	chunk.near.position = chunk.origin
	chunk.near.visible = false
	chunk.steps.append(func() -> void:
		var node := MeshInstance3D.new()
		node.mesh = chunk.mesh
		chunk.near.add_child(node)
		add_child(chunk.near))
	for prop: StringName in chunk.placed:
		chunk.steps.append(func() -> void:
			var node := _scatter(prop, chunk.placed[prop])
			if prop in StreetKit.SMALL:
				node.visibility_range_end = 110.0
				if prop in StreetKit.FLAT:
					node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif prop == &"shrub":
				node.visibility_range_end = 220.0
			if prop == &"tuft":
				node.visibility_range_end = 130.0
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			chunk.near.add_child(node))
	for room in chunk.rooms:
		chunk.steps.append_array(Interiors.attach_steps(room, chunk.near))
	if not chunk.signals.is_empty():
		chunk.steps.append(_add_lenses.bind(chunk))
	chunk.steps.append(func() -> void:
		chunk.body = StaticBody3D.new()
		chunk.body.collision_layer = 1
		chunk.body.collision_mask = 0
		var ground := ConcavePolygonShape3D.new()
		ground.set_faces(chunk.faces)
		_shape(chunk.body, ground, Transform3D.IDENTITY)
		chunk.faces = PackedVector3Array())
	chunk.steps.append(func() -> void:
		var struck := {}  # what a bullet finds, by shape; the ground is shape 0 and walls go unmentioned
		for i in chunk.boxes.size():
			var box: Array = chunk.boxes[i]
			var shape := BoxShape3D.new()
			shape.size = (box[1] as Vector3).max(Vector3.ONE * 0.05)
			_shape(chunk.body, shape, box[0])
			if box.size() > 2:
				struck[i + 1] = box[2]
		chunk.body.set_meta(&"struck", struck))
	chunk.steps.append(func() -> void:
		for hull in chunk.hulls:
			var shape := ConvexPolygonShape3D.new()
			shape.points = hull
			_shape(chunk.body, shape, Transform3D.IDENTITY))
	chunk.steps.append(func() -> void:
		chunk.near.add_child(chunk.body)
		chunk.near.visible = true
		for node in chunk.far:
			node.visible = false
		chunk.ready = true
		chunk_ready.emit(chunk.key))


static func _shape(body: StaticBody3D, shape: Shape3D, at: Transform3D) -> void:
	var owner := body.create_shape_owner(body)
	body.shape_owner_set_transform(owner, at)
	body.shape_owner_add_shape(owner, shape)


# --- Lights ------------------------------------------------------------------------------------------------------

## Moves the few real lamps to the street lamps nearest the viewer.
func _place_lights(at: Vector3) -> void:
	if night < 0.02:
		for light in _lights:
			light.visible = false
		return
	var near: Array[Transform3D] = []
	for chunk: Chunk in _chunks.values():
		if chunk.ready and _distance(chunk, at) < 90.0:
			near.append_array(chunk.lamps)
	near.sort_custom(func(a: Transform3D, b: Transform3D) -> bool: return a.origin.distance_squared_to(at) < b.origin.distance_squared_to(at))
	for i in _lights.size():
		var light := _lights[i]
		light.visible = i < near.size()
		if light.visible:
			light.global_transform = Transform3D(Basis(near[i].basis.x, -near[i].basis.z, near[i].basis.y).orthonormalized(), near[i] * Vector3(0, 6.1, -1.6))
			light.light_energy = 22.0 * night


## What a driver on `road` arriving at `junction` sees: 0 stop, 1 prepare to stop, 2 go. Unsignalled junctions always say go.
func signal_state(junction: int, road: int) -> int:
	if not map.graph.signalled[junction]:
		return 2
	var arms: Array = map.arms[junction]
	var first: Vector2 = arms[0].direction
	var group := 0
	for arm: WorldMap.Arm in arms:
		if arm.road == road:
			group = 0 if absf(arm.direction.dot(first)) > 0.7 else 1
	var time := fposmod(_clock + junction * 5.3, 30.0)
	if group == 1:
		time = fposmod(time + 15.0, 30.0)
	return 2 if time < 11.0 else (1 if time < 13.5 else 0)


func _add_lenses(chunk: Chunk) -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.1
	ball.height = 0.1
	ball.radial_segments = 10
	ball.rings = 4
	var arrays := ball.get_mesh_arrays()
	var uvs := PackedVector2Array()
	uvs.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	uvs.fill(Vector2(1.6, 3.0))
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, materials.glow)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = chunk.signals.size() * 3
	for i in chunk.signals.size():
		var place: Transform3D = chunk.signals[i][2]
		for lens in 3:
			many.set_instance_transform(i * 3 + lens, Transform3D(place.basis, place * Vector3(0, 3.52 - lens * 0.31, -0.24) - chunk.origin))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.near.add_child(node)
	chunk.lenses = many
	_show_signals()


func _show_signals() -> void:
	const LIT := [Color(1.0, 0.09, 0.05), Color(1.0, 0.5, 0.06), Color(0.1, 0.9, 0.42)]
	for chunk: Chunk in _chunks.values():
		if chunk.lenses == null:
			continue
		for i in chunk.signals.size():
			var state := signal_state(chunk.signals[i][0], chunk.signals[i][1])
			for lens in 3:
				chunk.lenses.set_instance_color(i * 3 + lens, LIT[lens] if state == lens else LIT[lens] * 0.05)
