class_name VehicleModel
extends Node3D
## The visible car: model parts, wheels, loose panels, lamps, paint and wear. Knows nothing about driving.

const FULL_DETAIL := 70.0
const PANELS: Array[StringName] = [&"Hood", &"Trunk", &"DoorL", &"DoorR", &"BumperF", &"BumperR"]
const EXTRAS: Array[StringName] = [&"GateL", &"GateR", &"Ramp", &"Bed", &"BusDoor", &"RotorMain", &"RotorTail", &"PropL", &"PropR", &"Gear",
	&"Fork", &"ForkLow", &"Swing", &"Stand", &"Hopper", &"Lift", &"LeafAF", &"LeafAR", &"LeafBF", &"LeafBR",
	&"Yoke", &"Ropes", &"Spreader", &"Mast", &"Tines"]
const TOWN := &"Skelmar"  # Port Maren's lettering is the plain one
const OTHER := "_Skelmar"
const PAINT_SHADER := preload("res://src/vehicles/vehicle.gdshader")
const GLASS_SHADER := preload("res://src/vehicles/vehicle_glass.gdshader")

static var _materials: Dictionary[String, Material] = {}
static var _lone: Dictionary[String, Mesh] = {}
static var _hulls: Dictionary[Mesh, PackedVector3Array] = {}  # reading one back from the graphics card holds up the frame

var wheels: Array[Node3D] = []  # hubs, front left, front right, rear left, rear right. A motorcycle has two: front, rear
var spinners: Array[Node3D] = []
var panels: Dictionary[StringName, MeshInstance3D] = {}
var hulls: Array[PackedVector3Array] = []

var steering: MeshInstance3D
## What only some vehicles have, by name: GateL and GateR (rear doors), Ramp, Bed, BusDoor.
var extras: Dictionary[StringName, MeshInstance3D] = {}

var _meshes: Array[MeshInstance3D] = []
var _door_home := Vector3.INF
var _far: MeshInstance3D


static func material(name: String) -> Material:
	if _materials.is_empty():
		var paint := ShaderMaterial.new()
		paint.shader = PAINT_SHADER
		paint.set_shader_parameter("is_paint", true)
		var detail := ShaderMaterial.new()
		detail.shader = PAINT_SHADER
		var glass := ShaderMaterial.new()
		glass.shader = GLASS_SHADER
		_materials = {"Paint": paint, "Detail": detail, "Glass": glass}
	return _materials.get(name, _materials.Detail)


## Reads the hulls of every kind of car ahead of time, or the first of each kind on the road causes a short stall.
static func warm_up() -> void:
	var nowhere: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	for id: StringName in CarSpec.IDS + BikeSpec.KINDS + [&"trailer"]:
		var model := VehicleModel.new()
		model.build(CarSpec.named(id).model, nowhere)
		model.free()


## `town` picks the lettering where a model has more than one: "DoorL_Skelmar" then takes the place of "DoorL".
func build(scene: PackedScene, mounts: Array[Vector3], town := &"") -> void:
	var source := scene.instantiate()
	for node in source.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var id := StringName(mesh.name)
		if String(id).ends_with(OTHER):
			if town != TOWN:
				continue
			id = StringName(String(id).trim_suffix(OTHER))
		elif town == TOWN and source.has_node(String(id) + OTHER):
			continue
		if id.begins_with("Hull"):
			if not _hulls.has(mesh.mesh):
				_hulls[mesh.mesh] = _points(mesh.mesh)
			hulls.append(_hulls[mesh.mesh])
			continue
		if id == &"Wheel":
			_add_wheels(mesh.mesh, mounts)
			continue
		if id == &"WheelF" or id == &"WheelR":
			_add_single_wheel(mesh.mesh, mounts, id == &"WheelF")
			continue
		if id == &"Lid":
			mesh.material_override = _lid()
		mesh.owner = null
		mesh.get_parent().remove_child(mesh)
		add_child(mesh)
		if id == &"Lid":
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		_adopt(mesh)
		if id == &"Far":
			_far = mesh
			mesh.visibility_range_begin = FULL_DETAIL
		else:
			mesh.visibility_range_end = FULL_DETAIL
			mesh.set_instance_shader_parameter("part_origin", mesh.position)
			if id in PANELS:
				panels[id] = mesh
			if id in EXTRAS:
				extras[id] = mesh
				mesh.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			if id == &"Steering":
				steering = mesh
				mesh.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			if id == &"Interior" or id == &"Steering" or id.begins_with("Lights"):
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	source.free()


## Hides the sea inside an open boat. Drawn before the water, which shares its pass.
static func _lid() -> ShaderMaterial:
	if not _materials.has("Lid"):
		material("Detail")
		var lid := ShaderMaterial.new()
		lid.shader = preload("res://shaders/hull_lid.gdshader")
		lid.render_priority = -1
		_materials["Lid"] = lid
	return _materials["Lid"]


func _adopt(mesh: MeshInstance3D) -> void:
	for i in mesh.mesh.get_surface_count():
		var found := mesh.mesh.surface_get_material(i)
		if found is ShaderMaterial:
			continue
		# The imported mesh is shared, so this happens once per model.
		mesh.mesh.surface_set_material(i, material(found.resource_name if found else "Detail"))
	_meshes.append(mesh)


## Two mounts side by side in the middle, as at the front of a three-wheeled cart, share one wheel. The other hub stays empty.
func _add_wheels(mesh: Mesh, mounts: Array[Vector3]) -> void:
	for i in 4:
		var middle := mounts[i].x != 0.0 and absf(mounts[i].x) < 0.1
		var hub := Node3D.new()
		hub.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		hub.position = mounts[i]
		var spinner := Node3D.new()
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.visibility_range_end = FULL_DETAIL
		if i % 2 == 0:
			instance.rotation.y = PI
		if middle:
			instance.position.x = -mounts[i].x
			instance.visible = i % 2 == 0
		hub.add_child(spinner)
		spinner.add_child(instance)
		add_child(hub)
		_adopt(instance)
		wheels.append(hub)
		spinners.append(spinner)


## One of a motorcycle's, which are not alike. Their places are given twice each, as for a car.
func _add_single_wheel(mesh: Mesh, mounts: Array[Vector3], front: bool) -> void:
	var hub := Node3D.new()
	hub.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hub.position = mounts[0 if front else 2]
	var spinner := Node3D.new()
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.visibility_range_end = FULL_DETAIL
	spinner.add_child(instance)
	hub.add_child(spinner)
	add_child(hub)
	_adopt(instance)
	wheels.insert(0 if front else wheels.size(), hub)
	spinners.insert(0 if front else spinners.size(), spinner)


## A single thing made with the vehicles' finishes, such as a helmet.
static func lone_mesh(path: String) -> Mesh:
	if not _lone.has(path):
		var source: Node = (load(path) as PackedScene).instantiate()
		var mesh := (source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var found := mesh.surface_get_material(i)
			if not found is ShaderMaterial:
				mesh.surface_set_material(i, material(found.resource_name if found else "Detail"))
		_lone[path] = mesh
		source.free()
	return _lone[path]


static func _points(mesh: Mesh) -> PackedVector3Array:
	var unique := {}
	for i in mesh.get_surface_count():
		for p: Vector3 in mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			unique[p.snappedf(0.001)] = true
	return PackedVector3Array(unique.keys())


func put(parameter: StringName, value: Variant) -> void:
	for mesh in _meshes:
		if is_instance_valid(mesh):
			mesh.set_instance_shader_parameter(parameter, value)


func forget(mesh: MeshInstance3D) -> void:
	_meshes.erase(mesh)


## Swings a front door open, 0 shut to 1 wide. side: -1 left, 1 right.
func open_door(side: int, amount: float) -> void:
	var door: MeshInstance3D = panels.get(&"DoorL" if side < 0 else &"DoorR")
	if door:
		door.rotation.y = side * amount * 1.1


## Swings the rear doors of an ambulance open, 0 shut to 1 wide.
func open_gates(amount: float) -> void:
	for side: float in [-1.0, 1.0]:
		var gate: MeshInstance3D = extras.get(&"GateL" if side < 0.0 else &"GateR")
		if gate:
			gate.rotation.y = side * amount * 1.9


## Lets the ramp behind them down to the road, 0 folded up to 1 down.
func lower_ramp(amount: float) -> void:
	var ramp: MeshInstance3D = extras.get(&"Ramp")
	if ramp:
		ramp.rotation.x = amount * (PI * 0.5 + asin(clampf(ramp.position.y / ramp.get_aabb().size.y, 0.0, 1.0)))


## Slides the passengers' door of a bus out and back along its side, 0 shut to 1 open. The city bus turns the leaves of its two doorways inwards.
func slide_door(amount: float) -> void:
	for leaf: StringName in [&"LeafAF", &"LeafAR", &"LeafBF", &"LeafBR"]:
		if extras.has(leaf):
			extras[leaf].rotation.y = smoothstep(0.0, 1.0, amount) * PI * (-0.5 if String(leaf).ends_with("F") else 0.5)
	var door: MeshInstance3D = extras.get(&"BusDoor")
	if door:
		if not _door_home.is_finite():
			_door_home = door.position
		door.position = _door_home + Vector3(0.075 * smoothstep(0.0, 0.25, amount), 0.0, door.get_aabb().size.z * smoothstep(0.15, 1.0, amount))


## Works the tail of a refuse lorry. `press`: the packing plate, 0 hanging to 1 drawn right back. `lift`: the comb with a bin on it, 0 down to 1 tipped.
func work_hopper(press: float, lift: float) -> void:
	if extras.has(&"Hopper"):
		extras[&"Hopper"].rotation.x = -press * 0.34
		extras[&"Lift"].rotation.x = -lift * 2.2
