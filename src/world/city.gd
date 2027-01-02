class_name City
extends Node3D
## Draws one island. Simple buildings are always there; detailed buildings, props and collision stream in around `focus`
## (or the active camera when focus is null). So does the ground with its roads: all of it while the viewer is on a map that
## is not `partial`, what lies within BASE_DISTANCE on one that is, and a coarse outline of the rest.
## Worker threads build the data, and the main thread attaches a little of it each frame.

signal chunk_ready(key: Vector2i)

const OVERLAP := 14.0  # metres that a piece of road may reach over the edge of its chunk
const CHUNK := WorldMap.CHUNK
const PER_SIDE := 16  # chunks along a side of Port Maren
const LOAD_DISTANCE := 250.0
const KEEP_DISTANCE := 310.0
const FRAME_BUDGET_USEC := 1500
const MAX_JOBS := 4
const LIGHTS := 24
const BASE_DISTANCE := 1000.0
const BASE_KEEP := 1250.0
const APPROACH := 900.0  # a map that is not partial has all its ground from this far outside its edge
const BASE_JOBS := 3
const BLOCK := 4  # chunks along a side of one piece of the outline
const COARSE := 16.0  # metres between the points of the outline

class Chunk:
	var key: Vector2i
	var origin: Vector3
	var buildings: Array[Building] = []
	var trees: Dictionary[StringName, Array] = {}
	var ground_faces := PackedVector3Array()
	var ground: MeshInstance3D
	var far: Array[Node3D] = []
	var trees_far: Array[Node3D] = []
	var based := false  # the ground is there, or being made
	var base_job := -1
	var base: Dictionary = {}
	var sea := false  # nothing but deep water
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
	var words: Array[Array] = []
	var movers: Array[Array] = []
	var spots: Array[DailyLife.Spot] = []
	var lamps: Array[Transform3D] = []
	var signals: Array[Array] = []  # [junction, road, transform]
	var lenses: MultiMesh

	func ground_ready() -> bool:
		return based and base_job < 0

@export var city_seed := 7
@export var partial := false
@export var has_landmarks := true

var sister: City  # one that is there already, to share materials, props and water with
var place := "two"  # of a sister among the islands, as the water's shader calls it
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
var lamps: Array[Transform3D] = []  # besides those of the streets, such as the bridge's

var _roads: RoadBuilder
var _chunks: Dictionary[Vector2i, Chunk] = {}
var _lights: Array[SpotLight3D] = []
var _light_timer := 0.0
var _signal_timer := 0.0
var _neons: Array[Label3D] = []
var _neon_night := -1.0
var _clock := 0.0
var _water: MeshInstance3D
var _live: Dictionary[Vector2i, Chunk] = {}  # those with details, or getting them
var _basing: Array[Chunk] = []  # those whose ground is being made
var _outline: Dictionary[Vector2i, MeshInstance3D] = {}
var _cover: ImageTexture
var _cover_age := -1.0  # seconds since the growth map changed, or below 0 if it is up to date
var _cover_job := -1
var _sweep := 0.0
var _based: Dictionary[Vector2i, Chunk] = {}  # those with their own ground, or getting it
var _outlines: Array[ArrayMesh] = []  # made ahead by prepare() on a partial map, as are the next four
var _fars: Array[ArrayMesh] = []
var _levels: ImageTexture
var _meadow: Meadow
var _opening: Array[Callable] = []  # what is still to be put into the scene, a little each frame
var _lens_mesh: ArrayMesh
var _growth: Image  # r how much grass grows, g (metres to the kerb + 8) / 16, b lushness; one pixel per ground sample


static func chunk_of(at: Vector3) -> Vector2i:
	return Vector2i(clampi(floori((at.x + WorldMap.HALF) / CHUNK), 0, PER_SIDE - 1), clampi(floori((at.z + WorldMap.HALF) / CHUNK), 0, PER_SIDE - 1))


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if map == null:
		map = WorldMap.create(city_seed)
	if sister:
		_share()
	else:
		materials = CityMaterials.new()
		materials.night = night
		materials.paint_signs(self)
		if Building.kit == null:
			Building.kit = FacadeKit.new()
		props = StreetKit.new(materials)
	_lens()  # before anyone moves
	materials.add_rooms(map.interiors)
	if not map.mouths.is_empty():
		for material: ShaderMaterial in [materials.building, materials.road]:
			material.set_shader_parameter("tube_from", (map.mouths[0].xf as Transform3D).origin)
			material.set_shader_parameter("tube_to", (map.mouths[1].xf as Transform3D).origin)
	if _roads == null:
		prepare()
	if partial:
		_open_up()
	else:
		_build_base()
		_build_water()
	if has_landmarks:
		_build_landmarks()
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


func _share() -> void:
	materials = sister.materials
	props = sister.props


## What has to be known before anything is drawn. A second island calls this from a thread, before it joins the scene.
func prepare() -> void:
	if sister:
		_share()
	_roads = RoadBuilder.new(map)
	_growth = Image.create_empty(map.samples, map.samples, false, Image.FORMAT_RGB8)
	for x in map.chunks():
		for z in map.chunks():
			var chunk := Chunk.new()
			chunk.key = Vector2i(x, z)
			chunk.origin = Vector3(x * CHUNK + map.low.x, 0, z * CHUNK + map.low.y)
			_chunks[chunk.key] = chunk
	for lot in map.lots:
		if lot.style != &"landmark":
			var middle := lot.transform * Vector3(0, 0, lot.depth * 0.5)
			_chunks[map.chunk_of(middle)].buildings.append(Building.new(lot, map.seed))
	if partial:
		_make_outline()
		_levels = ImageTexture.create_from_image(Image.create_from_data(map.samples, map.samples, false, Image.FORMAT_RF, map.ground_bytes()))
		_cover = ImageTexture.create_from_image(_growth)
		if DisplayServer.get_name() != "headless":
			_meadow = Meadow.new(self, _levels, _growth, _cover)


## Puts a prepared map into the scene over the next frames, so that nobody notices it arrive.
func _open_up() -> void:
	var blocks := ceili(float(map.chunks()) / BLOCK)
	for i in _outlines.size():
		if _outlines[i]:
			_opening.append(_attach_outline.bind(Vector2i(i % blocks, i / blocks), _outlines[i]))
	var list: Array[Chunk] = _chunks.values()
	for i in list.size():
		if _fars[i].get_surface_count() > 0:
			_opening.append(_attach_far.bind(list[i], _fars[i]))
	_opening.append(_build_water)
	_outlines = []
	_fars = []


## The one-off structures of this island. Port Maren's, unless a child class has others.
func _build_landmarks() -> void:
	landmarks = Landmarks.new(self)
	add_child(landmarks)
	landmarks.night = night


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_meadow) and not _meadow.is_inside_tree():
		_meadow.free()


func _exit_tree() -> void:
	if Sea.map == map:
		Sea.map = null
	if _cover_job >= 0:
		WorkerThreadPool.wait_for_task_completion(_cover_job)
		_cover_job = -1
	for chunk: Chunk in _chunks.values():
		if chunk.base_job >= 0:
			WorkerThreadPool.wait_for_task_completion(chunk.base_job)
			chunk.base_job = -1
		if chunk.job >= 0:
			WorkerThreadPool.wait_for_task_completion(chunk.job)
			chunk.job = -1


## True once there is ground to stand on at a point. A road belongs to the chunk in which its piece begins, so close to an edge the
## paving may be the neighbour's: before that one is there too, only the lowered earth lies here, and whoever is put down sinks in.
func is_loaded(at: Vector3) -> bool:
	return map.covers(at.x, at.z) and _around(at, OVERLAP).all(func(chunk: Chunk) -> bool: return chunk.ready)


## Loads everything near a point before returning. Use it when starting, teleporting or loading a save.
func load_around(at: Vector3, distance := 90.0) -> void:
	var wanted: Array[Chunk] = []
	for chunk in _around(at, distance):
		if not chunk.ready:
			_need_base(chunk)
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
	var began := Time.get_ticks_usec()
	while not _opening.is_empty() and Time.get_ticks_usec() - began < FRAME_BUDGET_USEC:
		(_opening.pop_front() as Callable).call()
	if sister == null:
		for look: ShaderMaterial in [materials.water, BoatWake.look()]:
			look.set_shader_parameter("clock", Sea.clock)
			look.set_shader_parameter("tide", Sea.tide)
	var viewer: Node3D = focus if is_instance_valid(focus) else get_viewport().get_camera_3d()
	if viewer:
		_stream(viewer.global_position)
		_stream_base(viewer.global_position, delta)
		if _water:
			_water.position = Vector3(snappedf(viewer.global_position.x, 2.5), 0, snappedf(viewer.global_position.z, 2.5))
		_light_timer -= delta
		if _light_timer <= 0.0:
			_light_timer = 0.25
			_place_lights(viewer.global_position)
			if sister == null:
				materials.show_rooms(viewer.global_position)
	_signal_timer -= delta
	if _signal_timer <= 0.0:
		_signal_timer = 0.2
		_show_signals()
		if absf(night - _neon_night) > 0.04:
			_neon_night = night
			_neons.assign(_neons.filter(func(words: Variant) -> bool: return is_instance_valid(words)))
			for words in _neons:
				words.modulate = _neon(words)


func _physics_process(delta: float) -> void:
	if sister == null:
		Sea.clock += delta


func _distance(chunk: Chunk, at: Vector3) -> float:
	var low := chunk.origin
	return Vector2(maxf(maxf(low.x - at.x, at.x - low.x - CHUNK), 0.0), maxf(maxf(low.z - at.z, at.z - low.z - CHUNK), 0.0)).length()


## Metres from a point to the edge of this map's square, 0 inside it.
func apart(at: Vector3) -> float:
	var wide := map.extent()
	return Vector2(maxf(maxf(map.low.x - at.x, at.x - map.low.x - wide), 0.0), maxf(maxf(map.low.y - at.z, at.z - map.low.y - wide), 0.0)).length()


## The chunks within a distance of a point.
func _around(at: Vector3, distance: float) -> Array[Chunk]:
	var out: Array[Chunk] = []
	if apart(at) > distance:
		return out
	var from := map.chunk_of(at - Vector3(distance, 0, distance))
	var to := map.chunk_of(at + Vector3(distance, 0, distance))
	for x in range(from.x, to.x + 1):
		for z in range(from.y, to.y + 1):
			var chunk := _chunks[Vector2i(x, z)]
			if _distance(chunk, at) <= distance:
				out.append(chunk)
	return out


func _stream(at: Vector3) -> void:
	var jobs := 0
	for chunk: Chunk in _live.values():
		if chunk.job >= 0:
			if WorkerThreadPool.is_task_completed(chunk.job):
				WorkerThreadPool.wait_for_task_completion(chunk.job)
				chunk.job = -1
				_plan_steps(chunk)
			else:
				jobs += 1
		elif _distance(chunk, at) > KEEP_DISTANCE:
			_drop(chunk)
	if jobs < MAX_JOBS:
		var waiting: Array[Chunk] = []
		for chunk in _around(at, LOAD_DISTANCE):
			if not chunk.built and chunk.ground_ready():
				waiting.append(chunk)
		waiting.sort_custom(func(a: Chunk, b: Chunk) -> bool: return _distance(a, at) < _distance(b, at))
		for chunk in waiting:
			if jobs >= MAX_JOBS:
				break
			_start(chunk)
			jobs += 1
	var start := Time.get_ticks_usec()
	var attaching: Array[Chunk] = []
	for chunk: Chunk in _live.values():
		if not chunk.steps.is_empty():
			attaching.append(chunk)
	attaching.sort_custom(func(a: Chunk, b: Chunk) -> bool: return _distance(a, at) < _distance(b, at))
	for chunk in attaching:
		while not chunk.steps.is_empty():
			if Time.get_ticks_usec() - start > FRAME_BUDGET_USEC:
				return
			(chunk.steps.pop_front() as Callable).call()


## Brings the ground of the chunks that should have it, nearest first, and takes it from those left far behind.
func _stream_base(at: Vector3, delta: float) -> void:
	if not _basing.is_empty() and WorkerThreadPool.is_task_completed(_basing[0].base_job):
		_finish_base(_basing.pop_front())  # one a frame is enough
	if _cover_age >= 0.0:
		_cover_age += delta
		if _cover_age > 1.0 and _cover and _cover_job < 0 and apart(at) < 200.0:
			_cover_age = -1.0
			var now := _growth.duplicate() as Image
			_cover_job = WorkerThreadPool.add_task(func() -> void: _cover = ImageTexture.create_from_image(now), false, "grass map")  # too big to send in a frame
	if _cover_job >= 0 and WorkerThreadPool.is_task_completed(_cover_job):
		WorkerThreadPool.wait_for_task_completion(_cover_job)
		_cover_job = -1
		if _meadow:
			_meadow.use_cover(_cover)
	_sweep -= delta
	if _sweep > 0.0:
		return
	_sweep = 0.15
	var gap := apart(at)
	if not partial and gap <= 0.0 and _outline.is_empty():
		return  # it is all there
	var dropped := 0
	var waiting: Array[Chunk] = []
	if partial:
		for chunk in _around(at, BASE_DISTANCE):
			if not chunk.based:
				waiting.append(chunk)
	elif gap < APPROACH and _based.size() < _chunks.size():
		for chunk: Chunk in _chunks.values():
			if not chunk.based:
				waiting.append(chunk)
	if partial or gap > APPROACH + 200.0:
		for chunk: Chunk in _based.values():
			if chunk.base_job < 0 and not chunk.built and (not partial or _distance(chunk, at) > BASE_KEEP):
				if _outline.is_empty():
					_show_outline()
				_drop_base(chunk)
				dropped += 1
				if dropped >= 12:
					break
	waiting.sort_custom(func(a: Chunk, b: Chunk) -> bool: return _distance(a, at) < _distance(b, at))
	for chunk in waiting:
		if _basing.size() >= BASE_JOBS:
			break
		chunk.based = true
		_based[chunk.key] = chunk
		chunk.base_job = WorkerThreadPool.add_task(func() -> void: chunk.base = _base_data(chunk), false, "city ground")
		_basing.append(chunk)


func _finish_base(chunk: Chunk) -> void:
	if chunk.base_job >= 0:
		WorkerThreadPool.wait_for_task_completion(chunk.base_job)
		chunk.base_job = -1
	_attach_base(chunk, chunk.base)
	chunk.base = {}
	_cover_age = maxf(_cover_age, 0.0)
	_check_outline(chunk.key / BLOCK)


## Makes sure the ground of a chunk is there before going on.
func _need_base(chunk: Chunk) -> void:
	if chunk.based and chunk.base_job < 0:
		return
	if not chunk.based:
		chunk.based = true
		_based[chunk.key] = chunk
		chunk.base = _base_data(chunk)
	_basing.erase(chunk)
	_finish_base(chunk)


func _drop_base(chunk: Chunk) -> void:
	chunk.based = false
	_based.erase(chunk.key)
	chunk.ground_faces = PackedVector3Array()
	if chunk.ground:
		chunk.ground.queue_free()
		chunk.ground = null
	for node in chunk.trees_far:
		node.queue_free()
		chunk.far.erase(node)
	chunk.trees_far.clear()
	_check_outline(chunk.key / BLOCK)


func _start(chunk: Chunk) -> void:
	chunk.built = true
	_live[chunk.key] = chunk
	chunk.job = WorkerThreadPool.add_task(_build_near.bind(chunk), false, "city chunk")


func _drop(chunk: Chunk) -> void:
	_live.erase(chunk.key)
	chunk.steps.clear()
	chunk.built = false
	chunk.ready = false
	chunk.mesh = null
	chunk.lenses = null
	chunk.lamps = []
	chunk.signals = []
	chunk.placed = {}
	chunk.rooms = []
	chunk.words = []
	chunk.movers = []
	chunk.spots = []
	if chunk.near:
		chunk.near.queue_free()
		chunk.near = null
	for node in chunk.far:
		node.visible = true


# --- Always-present geometry -------------------------------------------------------------------------------------

func _build_base() -> void:
	var list: Array[Chunk] = _chunks.values()
	var results: Array[Dictionary] = []
	results.resize(list.size())
	var task := WorkerThreadPool.add_group_task(func(i: int) -> void:
		results[i] = _base_data(list[i])
		results[i].far = _far_data(list[i]), list.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	for i in list.size():
		list[i].based = true
		_based[list[i].key] = list[i]
		_attach_far(list[i], results[i].far)
		_attach_base(list[i], results[i])


## The ground, and the trees on it as they look from afar.
func _attach_base(chunk: Chunk, data: Dictionary) -> void:
	if not data.has("ground"):
		return
	_growth.blit_rect(data.growth, Rect2i(Vector2i.ZERO, data.growth.get_size()), chunk.key * int(CHUNK / WorldMap.CELL))
	var ground := MeshInstance3D.new()
	ground.mesh = data.ground
	ground.position = chunk.origin
	add_child(ground)
	chunk.ground = ground
	for prop: StringName in chunk.trees:
		var name := StringName(prop + "_far")
		if props.meshes.has(name):
			var trees := _scatter(name, _buffer(chunk.trees[prop], chunk.origin, 0.25))
			trees.position = chunk.origin
			trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			trees.visible = not chunk.ready
			add_child(trees)
			chunk.far.append(trees)
			chunk.trees_far.append(trees)


func _attach_far(chunk: Chunk, mesh: ArrayMesh) -> void:
	if mesh.get_surface_count() == 0:
		return
	var far := MeshInstance3D.new()
	far.mesh = mesh
	far.position = chunk.origin
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far.visible = not chunk.ready
	add_child(far)
	chunk.far.append(far)


## A chunk's buildings as they look from afar.
func _far_data(chunk: Chunk) -> ArrayMesh:
	var far := MeshBatch.new()
	for building in chunk.buildings:
		building.draw_far(far, chunk.origin)
	var mesh := ArrayMesh.new()
	far.add_to(mesh, materials.skyline)
	return mesh


# --- The outline of what is far away -----------------------------------------------------------------------------

## One coarse sheet of ground for each block of chunks, and on a partial map the buildings that stand on it.
func _show_outline() -> void:
	_make_outline()
	var blocks := ceili(float(map.chunks()) / BLOCK)
	for i in _outlines.size():
		if _outlines[i]:
			_attach_outline(Vector2i(i % blocks, i / blocks), _outlines[i])
	_outlines = []


func _make_outline() -> void:
	var blocks := ceili(float(map.chunks()) / BLOCK)
	_outlines.resize(blocks * blocks)
	var task := WorkerThreadPool.add_group_task(func(i: int) -> void: _outlines[i] = _outline_mesh(Vector2i(i % blocks, i / blocks)), _outlines.size())
	if partial:
		var list: Array[Chunk] = _chunks.values()
		_fars.resize(list.size())
		var second := WorkerThreadPool.add_group_task(func(i: int) -> void: _fars[i] = _far_data(list[i]), list.size())
		WorkerThreadPool.wait_for_group_task_completion(second)
	WorkerThreadPool.wait_for_group_task_completion(task)


func _attach_outline(block: Vector2i, mesh: ArrayMesh) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = Vector3(map.low.x + block.x * BLOCK * CHUNK, 0, map.low.y + block.y * BLOCK * CHUNK)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_outline[block] = node
	_check_outline(block)


## Shown until every chunk on it has its own ground.
func _check_outline(block: Vector2i) -> void:
	if not _outline.has(block):
		return
	var whole := true
	for x in BLOCK:
		for z in BLOCK:
			var chunk: Chunk = _chunks.get(block * BLOCK + Vector2i(x, z))
			whole = whole and (chunk == null or chunk.ground_ready())
	_outline[block].visible = not whole


func _outline_mesh(block: Vector2i) -> ArrayMesh:
	var count := int(BLOCK * CHUNK / COARSE) + 1
	var corner := Vector2(map.low.x + block.x * BLOCK * CHUNK, map.low.y + block.y * BLOCK * CHUNK)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var highest := -INF
	for iz in count:
		for ix in count:
			var x := corner.x + ix * COARSE
			var z := corner.y + iz * COARSE
			var h := map.height(x, z)
			highest = maxf(highest, h)
			colours.append(_ground_cover(x, z, h))
			normals.append(map.normal(x, z))
			# Below everything round it, so that it never shows through the real ground.
			for gz: float in [-12.0, -6.0, 0.0, 6.0, 12.0]:
				for gx: float in [-12.0, -6.0, 0.0, 6.0, 12.0]:
					h = minf(h, map.height(x + gx, z + gz))
			points.append(Vector3(ix * COARSE, h - 0.6, iz * COARSE))
	if highest < -22.0:
		return null
	var indices := PackedInt32Array()
	for iz in count - 1:
		for ix in count - 1:
			var i := iz * count + ix
			indices.append_array([i, i + 1, i + count, i + 1, i + count + 1, i + count])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, materials.terrain)
	return mesh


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
			if Tunnel.at_mouth(map, x, z):
				grows = 0.0
			growth.append_array([int(grows * 255.0), int(clampf((map.road_clearance(x, z) + 8.0) / 16.0, 0.0, 1.0) * 255.0), int(cover.b * 255.0)])
	var out := {}
	chunk.sea = highest < -22.0
	if chunk.sea:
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
	for mouth in map.mouths:
		var span := (mouth.bounds as Transform3D).origin - chunk.origin
		if absf(span.x - CHUNK * 0.5) < CHUNK * 0.5 + 40.0 and absf(span.z - CHUNK * 0.5) < CHUNK * 0.5 + 40.0:
			indices = _cut_floor(points, normals, colours, indices, mouth, chunk.origin)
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
	if chunk.trees.is_empty():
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
	_plant_streets(chunk, random)


## Street trees and palms along the avenues, between the lamps.
func _plant_streets(chunk: Chunk, random: RandomNumberGenerator) -> void:
	for piece: Array in _roads.by_chunk.get(chunk.key, []):
		var strip: RoadBuilder.Strip = piece[0]
		var road := map.graph.roads[strip.road]
		var prop := _street_tree(road.district, map.info[strip.road].kind)
		if prop == &"":
			continue
		for lamp in _roads.lamps(strip, piece[1], piece[2]):
			var at := lamp
			at.origin = lamp.origin + lamp.basis.x * RoadBuilder.LAMP_SPACING * 0.5 + lamp.basis.z * 0.45
			var clear := map.road_clearance(at.origin.x, at.origin.z)
			if clear > -0.4 or clear < -strip.pavement:
				continue
			chunk.trees.get_or_add(prop, []).append(Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.72, 0.95)), at.origin))


## The tree that lines a kind of street, or none.
func _street_tree(district: StringName, kind: StringName) -> StringName:
	if kind == &"avenue" or (district == &"exchange" and kind == &"street"):
		return &"palm" if district == &"harbour" else &"fig"
	return &""


func _build_water() -> void:
	if _levels == null:
		_levels = ImageTexture.create_from_image(Image.create_from_data(map.samples, map.samples, false, Image.FORMAT_RF, map.ground_bytes()))
		_cover = ImageTexture.create_from_image(_growth)
		if DisplayServer.get_name() != "headless":
			_meadow = Meadow.new(self, _levels, _growth, _cover)
	var levels := _levels
	if _meadow:
		add_child(_meadow)
	if sister:
		for look: ShaderMaterial in [materials.water, BoatWake.look()]:
			look.set_shader_parameter("ground_" + place, levels)
			look.set_shader_parameter("middle_" + place, map.low + Vector2.ONE * map.extent() * 0.5)
			look.set_shader_parameter("half_" + place, (map.extent() + WorldMap.CELL) * 0.5)
		return
	Sea.map = map
	for look: ShaderMaterial in [materials.water, BoatWake.look()]:
		look.set_shader_parameter("ground", levels)
		look.set_shader_parameter("half_size", (map.extent() + WorldMap.CELL) * 0.5)
	BoatWake.look().set_shader_parameter("noise_map", materials.water.get_shader_parameter("noise_map"))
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
	for piece: Array in _roads.by_chunk.get(chunk.key, []):
		if map.graph.roads[(piece[0] as RoadBuilder.Strip).road].raised:
			if map.info[(piece[0] as RoadBuilder.Strip).road].tunnel:
				Tunnel.draw(parts, map, piece[0], piece[1], piece[2])
				continue
			Viaduct.draw(solid, parts.faces, parts.boxes, map, piece[0], piece[1], piece[2], chunk.origin)
	_build_more(chunk, parts, solid)
	chunk.boxes = parts.boxes
	chunk.hulls = parts.hulls
	chunk.faces = parts.faces
	chunk.props = parts.props
	chunk.rooms = parts.rooms
	chunk.words = parts.words
	chunk.movers = parts.movers
	chunk.spots = parts.spots
	chunk.lamps.append_array(parts.lamps)
	for room in chunk.rooms:
		var furniture := ArrayMesh.new()
		(room.mesh as MeshBatch).add_to(furniture, materials.furniture)
		room.mesh = furniture
	_grass(chunk)
	for line in map.stairs:
		if map.chunk_of((line[0] + line[1]) * 0.5) == chunk.key:
			_stairs(chunk, solid, line)
	_furnish(chunk)
	if map.buses:
		BusStops.draw(parts, map, chunk)
	var mesh := ArrayMesh.new()
	solid.add_to(mesh, materials.building)
	parts.glass.add_to(mesh, materials.glass)
	parts.signs.add_to(mesh, materials.sign)
	parts.clear.add_to(mesh, materials.clear)
	parts.glow.add_to(mesh, materials.glow)
	parts.lantern.add_to(mesh, materials.lantern)
	parts.rails.add_to(mesh, materials.rails)
	chunk.mesh = mesh
	for prop: StringName in chunk.trees:
		chunk.props.get_or_add(prop, []).append_array(chunk.trees[prop])
	for prop: StringName in chunk.props:
		chunk.placed[prop] = _buffer(chunk.props[prop], chunk.origin, 0.25 if prop in [&"fig", &"parasol", &"palm", &"fir", &"shrub", &"tuft"] else 0.0, prop in StreetKit.PAINTED)
		if props.solid_size.has(prop):
			for at: Transform3D in chunk.props[prop]:
				props.add_boxes(chunk.boxes, prop, Transform3D(at.basis, at.origin - chunk.origin))


## What else a child class has in a chunk. Runs on a worker thread.
func _build_more(_chunk: Chunk, _parts: CityParts, _solid: MeshBatch) -> void:
	pass


## The spots of the detailed chunks near a point. See DailyLife.
func spots_near(at: Vector3, reach: float) -> Array:
	var out := []
	for chunk in _around(at, reach):
		if chunk.ready:
			for spot in chunk.spots:
				if spot.at.origin.distance_squared_to(at) < reach * reach:
					out.append(spot)
	return out


## Where people stand who have just stepped out of a house near a point.
func doors_near(at: Vector3, reach: float) -> Array:
	var out := []
	for chunk in _around(at, reach):
		for building in chunk.buildings:
			var door := building.lot.transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.7))
			if building.lot.place == &"" and door.origin.distance_squared_to(at) < reach * reach:
				out.append(door)
	return out


## Whether a building stands near a place.
func has_houses(at: Vector3, reach: float) -> bool:
	return _around(at, reach).any(func(chunk: Chunk) -> bool: return chunk.buildings.any(func(building: Building) -> bool: return building.lot.transform.origin.distance_squared_to(at) < reach * reach))


## The same before shops only, and before the doors of the places one can walk into and that close at night. For those who deliver there.
func shops_near(at: Vector3, reach: float) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for chunk in _around(at, reach):
		for building in chunk.buildings:
			if building.shops and building.lot.place == &"":
				out.append(building.lot.transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.7)))
	for place in map.interiors:
		if Shopkeepers.HOURS.has(place):
			out.append((map.interiors[place].door as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.7)))
	return out.filter(func(door: Transform3D) -> bool: return door.origin.distance_squared_to(at) < reach * reach)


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
	var doors := _doors_by(chunk)
	# Places a group [[prop, transform], ...] beside a lamp if all of it keeps off the road; near a junction the pavement may end first.
	var beside := func(group: Array[Array]) -> bool:
		for thing in group:
			if not _roads.is_off_road(thing[1], props.solid_size[thing[0]]) or _is_before_a_door(doors, thing[1].origin, props.solid_size[thing[0]].x * 0.5):
				return false
		for thing in group:
			add.call(thing[0], thing[1])
		return true
	for piece: Array in _roads.by_chunk.get(chunk.key, []):
		var strip: RoadBuilder.Strip = piece[0]
		var road := map.graph.roads[strip.road]
		var facts := map.info[strip.road]
		if facts.kind in [&"coast", &"farm"]:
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
				if road.district in [&"exchange", &"harbour", &"mercery", &"court"] and random.randf() < 0.22 and wide > 3.0:
					beside.call([[&"kiosk", Transform3D(lamp.basis.rotated(Vector3.UP, PI), lamp.origin - x * 8.5 + out * 0.2)]] as Array[Array])
				if random.randf() < 0.3:
					beside.call([[&"cabinet", Transform3D(lamp.basis, lamp.origin + x * 9.0 + out * 0.05)]] as Array[Array])
			elif random.randf() < 0.35:
				add.call(&"bin", Transform3D(lamp.basis, lamp.origin + x * 1.2))
			if road.district == &"ashworks" or (road.district in [&"harbour", &"cut", &"landfall"] and facts.kind == &"haul"):
				var stack := Transform3D(lamp.basis, lamp.origin - x * 6.0 + out * (wide + 1.4))
				if random.randf() < 0.5 and not _is_before_a_door(doors, stack.origin, 0.7):
					add.call(&"barrels", stack)
	for j in _roads.junctions_by_chunk.get(chunk.key, PackedInt32Array()):
		# The regular lamps stop short of junctions, so each street mouth gets its own, set back where turning cars cannot clip it.
		for arm: WorldMap.Arm in map.arms[j]:
			if map.info[arm.road].kind in [&"coast", &"farm"]:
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
				var goods: StringName = [&"crate", &"barrels"][random.randi_range(0, 1)]
				var turned := lot.transform.basis.rotated(Vector3.UP, random.randf_range(-0.2, 0.2))
				if not _is_before_a_door(doors, at, 0.7):
					add.call(goods, Transform3D(turned, map.position_on_ground(at.x, at.z)))


## Doorways into rooms in or close by a chunk: [the door, half the width to keep free].
func _doors_by(chunk: Chunk) -> Array[Array]:
	var out: Array[Array] = []
	for place in map.interiors:
		var door: Transform3D = map.interiors[place].door
		if door.origin.distance_to(chunk.origin) < CHUNK * 1.5 + 20.0:
			out.append([door, 3.6 if Interiors.has_gate(place) else 1.3])
	return out


## Whether something this wide would stand in the way of whoever goes in or out, between the door and the kerb.
static func _is_before_a_door(doors: Array[Array], at: Vector3, half: float) -> bool:
	for door in doors:
		var local := (door[0] as Transform3D).affine_inverse() * at
		if absf(local.x) < door[1] + half and local.z < 0.5 and local.z > -8.0:
			return true
	return false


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
			if prop == &"tuft" or prop == &"wheat" or prop == &"reed":
				node.visibility_range_end = 130.0
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			chunk.near.add_child(node))
	for room in chunk.rooms:
		chunk.steps.append_array(Interiors.attach_steps(room, chunk.near))
	for sign: Array in chunk.words:
		chunk.steps.append(_add_words.bind(chunk, sign))
	for mover: Array in chunk.movers:
		chunk.steps.append(func() -> void: chunk.near.add_child(_mover(mover[0], mover[1])))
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


func _mover(what: StringName, at: Transform3D) -> Node3D:
	match what:
		&"tunnel_lamp": return Tunnel.lamp(at)
		&"tunnel_air": return Tunnel.air(at)
		&"radar": return RadarDish.create(materials.building, at)
	return WindRotor.create(materials.building, at)


## Lettering that is not on the painted sheet: names over gates, neon, notices.
func _add_words(chunk: Chunk, sign: Array) -> void:
	var words := Label3D.new()
	words.text = sign[0]
	words.font = UiStyle.title() if sign[5] == &"title" else UiStyle.name_face() if sign[5] == &"script" else UiStyle.strong()
	words.font_size = 96
	words.pixel_size = float(sign[2]) / 70.0
	words.outline_size = 0
	words.modulate = sign[3]
	words.shaded = sign[4] <= 0.0
	words.double_sided = false
	if sign.size() > 6:
		words.horizontal_alignment = sign[6]
	words.transform = sign[1]
	words.visibility_range_end = 60.0 + float(sign[2]) * 220.0
	words.set_meta(&"lit", sign[4])
	chunk.near.add_child(words)
	if sign[4] > 0.0:
		words.set_meta(&"colour", sign[3])
		words.modulate = _neon(words)
		_neons.append(words)


func _neon(words: Label3D) -> Color:
	var strength := lerpf(1.0, 1.0 + float(words.get_meta(&"lit")), night)
	var colour: Color = words.get_meta(&"colour")
	return Color(colour.r * strength, colour.g * strength, colour.b * strength)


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
	for chunk: Chunk in _live.values():
		if chunk.ready and _distance(chunk, at) < 90.0:
			near.append_array(chunk.lamps)
	for lamp in lamps:
		if lamp.origin.distance_squared_to(at) < 8100.0:
			near.append(lamp)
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


## The lens of a traffic light. Made once: reading the ball back from the graphics card holds up the frame.
func _lens() -> ArrayMesh:
	if _lens_mesh == null:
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
		_lens_mesh = ArrayMesh.new()
		_lens_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_lens_mesh.surface_set_material(0, materials.glow)
	return _lens_mesh


func _add_lenses(chunk: Chunk) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = _lens()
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
	for chunk: Chunk in _live.values():
		if chunk.lenses == null:
			continue
		for i in chunk.signals.size():
			var state := signal_state(chunk.signals[i][0], chunk.signals[i][1])
			for lens in 3:
				chunk.lenses.set_instance_color(i * 3 + lens, LIT[lens] if state == lens else LIT[lens] * 0.05)
