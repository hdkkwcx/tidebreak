class_name WarmUp
extends Node3D
## Draws every effect once, hidden under the ground in front of the camera, just after the game loads.
## Otherwise the first burning car would stall play for a third of a second while its shaders compile.
## One a frame: on the first start of a new build some take seconds, and the cover (`Opening`) shall not stand still for all of them together.

const WAIT := 4  # frames, so a camera exists
const SHOWN := 40
const GROUP := &"warm_up"  # as long as somebody is in it, the cover stays

var shots: ShotEffects

var _frames := 0
var _steps: Array[Callable] = []


func _init() -> void:
	add_to_group(GROUP)


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == WAIT:
		_draw_all()
	elif not _steps.is_empty():
		_frames = WAIT + 1  # counts on from the last one
		(_steps.pop_front() as Callable).call()
	elif _frames > WAIT + SHOWN:
		queue_free()


func _draw_all() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or DisplayServer.get_name() == "headless":
		return
	var ahead := camera.global_position - camera.global_basis.z * 9.0
	global_position = Vector3(ahead.x, camera.global_position.y - 6.0, ahead.z)
	for effect: Callable in [VehicleFx.fire, VehicleFx.tyre_smoke, VehicleFx.engine_smoke.bind(false), VehicleFx.engine_smoke.bind(true), VehicleFx.spray, VehicleFx.jet, VehicleFx.steam, VehicleFx.splash, VehicleFx.pall, VehicleFx.rocket_smoke, VehicleFx.downwash.bind(5.0, false), VehicleFx.downwash.bind(5.0, true)]:
		_steps.append(func() -> void: add_child(effect.call()))
	_steps.append(_lump.bind(PlaneMesh.new(), BoatWake.look))
	_steps.append(_lump.bind(BoxMesh.new(), RocketMotor.look))
	_steps.append(_lump.bind(BoxMesh.new(), FireHose.water))
	_steps.append(_lump.bind(BoxMesh.new(), Blaze.embers))
	_steps.append(_lump.bind(PlaneMesh.new(), Helicopter.disc_look.bind(4)))
	_steps.append(_lump.bind(BoxMesh.new(), PortKit.pane_look))
	_steps.append(_lump.bind(BoxMesh.new(), PortWater.jet_look))
	_steps.append(_lump.bind(PlaneMesh.new(), PortWater.basin_look))
	for look: StringName in TarrowShips.looks():
		_steps.append(_lump.bind(BoxMesh.new(), func() -> Material: return TarrowShips.looks()[look]))
	_steps.append(func() -> void: add_child(Gulls.flock(2)))
	for shader: Shader in [Interiors.ROOM_PAINT, Interiors.ROOM_FAR]:  # the second takes over by night, across the street
		_steps.append(_room.bind(shader))
	_steps.append(func() -> void:
		var lamp := MastLamp.new()  # twelve of these come with the second island
		lamp.lit = true
		add_child(lamp)
		add_child(MastBox.new()))
	_steps.append(func() -> void: VehicleFx.explosion(self, global_position))
	if shots:
		_steps.append_array(shots.rehearsal(global_position))


func _lump(mesh: Mesh, look: Callable) -> void:
	var lump := MeshInstance3D.new()
	lump.mesh = mesh
	lump.material_override = look.call()
	add_child(lump)


func _room(shader: Shader) -> void:
	var batch := MeshBatch.new()
	batch.box(Transform3D.IDENTITY, Vector3.ZERO, Vector3.ONE, Color.WHITE)
	var room := ArrayMesh.new()
	var paint := ShaderMaterial.new()
	paint.shader = shader
	batch.add_to(room, paint)
	var wall := MeshInstance3D.new()
	wall.mesh = room
	add_child(wall)
