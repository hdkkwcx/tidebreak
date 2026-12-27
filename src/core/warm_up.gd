class_name WarmUp
extends Node3D
## Draws every effect once, hidden under the ground in front of the camera, just after the game loads.
## Otherwise the first burning car would stall play for a third of a second while its shaders compile.

const WAIT := 4  # frames, so a camera exists
const SHOWN := 40

var shots: ShotEffects

var _frames := 0


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == WAIT:
		_draw_all()
	elif _frames > WAIT + SHOWN:
		queue_free()


func _draw_all() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or DisplayServer.get_name() == "headless":
		return
	var ahead := camera.global_position - camera.global_basis.z * 9.0
	global_position = Vector3(ahead.x, camera.global_position.y - 6.0, ahead.z)
	for effect: GPUParticles3D in [VehicleFx.fire(), VehicleFx.tyre_smoke(), VehicleFx.engine_smoke(false), VehicleFx.engine_smoke(true), VehicleFx.spray(), VehicleFx.jet(), VehicleFx.steam(), VehicleFx.splash(), VehicleFx.pall(), VehicleFx.rocket_smoke(), VehicleFx.downwash(5.0, false), VehicleFx.downwash(5.0, true)]:
		add_child(effect)
	var foam := MeshInstance3D.new()
	foam.mesh = PlaneMesh.new()
	foam.material_override = BoatWake.look()
	add_child(foam)
	var flame := MeshInstance3D.new()
	flame.mesh = BoxMesh.new()
	flame.material_override = RocketMotor.look()
	add_child(flame)
	for look: Material in [FireHose.water(), Blaze.embers()]:
		var lump := MeshInstance3D.new()
		lump.mesh = BoxMesh.new()
		lump.material_override = look
		add_child(lump)
	var disc := MeshInstance3D.new()
	disc.mesh = PlaneMesh.new()
	disc.material_override = Helicopter.disc_look(4)
	add_child(disc)
	for shader: Shader in [Interiors.ROOM_PAINT, Interiors.ROOM_FAR]:  # the second takes over by night, across the street
		var batch := MeshBatch.new()
		batch.box(Transform3D.IDENTITY, Vector3.ZERO, Vector3.ONE, Color.WHITE)
		var room := ArrayMesh.new()
		var paint := ShaderMaterial.new()
		paint.shader = shader
		batch.add_to(room, paint)
		var wall := MeshInstance3D.new()
		wall.mesh = room
		add_child(wall)
	var lamp := MastLamp.new()  # twelve of these come with the second island
	lamp.lit = true
	add_child(lamp)
	add_child(MastBox.new())
	VehicleFx.explosion(self, global_position)
	if shots:
		shots.rehearse(global_position)
