class_name FireHose
extends Node3D
## The hose in Ines's hands. She aims it as she aims a gun, but the water falls on its way, the nozzle pulls, and the tank of the
## Bellman runs dry. What the water meets is told to the Blaze.

const SPEED := 16.5  # metres a second at the nozzle
const FALL := 8.0
const STEP := 0.05  # seconds of flight between two points of the jet
const FLIGHT := 1.9
const LENGTH := 30.0  # metres of hose
const LOOKS_AT := 12.0  # metres ahead at which nozzle and crosshair agree
const MASK := 0b1101
const EVERY := 3  # ticks between two looks at where the water goes

var game: Game
var engine: Car
var blaze: Blaze
var holds := 40.0  # seconds of water
var tank := 40.0
var thrift := 1.0  # below 1 with somebody at the pump
var sway := 0.04  # radians the nozzle wanders
var spraying := false
var met := &""  # what the water reaches: "seat", "flames" or nothing
var path := PackedVector3Array()

var _line := HoseLine.new()
var _nozzle: Node3D
var _jet: GPUParticles3D
var _splash: GPUParticles3D
var _stream := MeshInstance3D.new()
var _sound: AudioStreamPlayer3D
var _clock := 0.0
var _ticks := 0
var _told := 0.0

static var _water: StandardMaterial3D


static func water() -> StandardMaterial3D:
	if _water == null:
		_water = StandardMaterial3D.new()
		_water.albedo_color = Color(0.80, 0.89, 0.93, 0.42)
		_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_water.roughness = 0.15
		_water.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _water


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	add_child(_line)
	_line.start_from(engine)
	_nozzle = HoseLine.make_nozzle()
	game.player.nozzle = true
	_jet = VehicleFx.jet(SPEED, FALL, 0.8)
	_splash = VehicleFx.splash()
	_stream.material_override = water()
	_stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for part: Node3D in [_jet, _splash, _stream]:
		add_child(part)
	_jet.emitting = false
	_splash.emitting = false
	AudioDirector.play_at(&"cloth", game.player.global_position + Vector3.UP)


func _exit_tree() -> void:
	game.player.nozzle = false
	if is_instance_valid(_nozzle):
		_nozzle.queue_free()
	_hush()


func _hush() -> void:
	if is_instance_valid(_sound):
		AudioDirector.stop_on(_sound)
	_sound = null


func _physics_process(delta: float) -> void:
	var player := game.player
	if not is_instance_valid(engine):
		return
	if _nozzle.get_parent() != player.hand():  # also after a change of clothes
		if _nozzle.get_parent():
			_nozzle.get_parent().remove_child(_nozzle)
		player.hand().add_child(_nozzle)
	_line.follow(player)
	_line.draw(player, _nozzle)
	_hold_back()
	_clock += delta
	_told -= delta
	spraying = player.aiming and Input.is_action_pressed("fire") and tank > 0.0 and not player.health.dead
	if spraying:
		tank = maxf(tank - delta * thrift, 0.0)
		_ticks += 1
		if _ticks % EVERY == 0:
			path = fly(mouth(), direction())
			met = blaze.wet(path, delta * EVERY) if blaze else &""
			_draw_water()
		if met == &"flames" and _told <= 0.0:
			_told = 9.0
			Events.message.emit("That is only the flames. Lower, where it glows.", 2.5)
		if tank <= 0.0:
			Events.message.emit("The tank is empty.", 3.0)
	else:
		met = &""
	_jet.emitting = spraying
	_splash.emitting = spraying and met != &"seat"
	_stream.visible = spraying
	if spraying != is_instance_valid(_sound):
		if spraying:
			_sound = AudioDirector.play_on(&"fire_hose", _nozzle)
		else:
			_hush()


## The hose is only so long. A step too far is taken back at once.
func _hold_back() -> void:
	var player := game.player
	var out := (player.global_position - engine.to_global(HoseLine.OUTLET)) * Vector3(1, 0, 1)
	if out.length() > LENGTH:
		player.carry(Transform3D(Basis.IDENTITY, out.limit_length(LENGTH) - out))
		if _told <= 0.0:
			_told = 5.0
			Events.message.emit("That is all the hose there is.", 2.5)


func mouth() -> Vector3:
	var player := game.player
	return player.global_position + Vector3.UP * (1.0 if player.crouching else 1.38) + player.global_basis * Vector3(0.18, 0.0, -0.62)


func direction() -> Vector3:
	var rig := game.player.rig
	var way := (rig.global_position - rig.global_basis.z * (LOOKS_AT + 1.5) - mouth()).normalized()
	var side := rig.global_basis.x
	return way.rotated(side, sin(_clock * 2.3) * 0.7 * sway + sin(_clock * 5.1) * 0.3 * sway).rotated(Vector3.UP, sin(_clock * 1.7 + 1.0) * sway * 0.8)


## Where water goes that leaves `from` along `way`, up to whatever stops it.
func fly(from: Vector3, way: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array([from])
	var space := get_world_3d().direct_space_state
	var speed := way * SPEED
	var at := from
	for i in int(FLIGHT / STEP):
		var next := at + speed * STEP + Vector3.DOWN * FALL * STEP * STEP * 0.5
		speed.y -= FALL * STEP
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, next, MASK, [game.player.get_rid(), engine.get_rid()]))
		if not hit.is_empty():
			out.append(hit.position)
			return out
		out.append(next)
		at = next
	return out


func _draw_water() -> void:
	var from := _nozzle.global_transform * Vector3(0, 0, -0.26)
	_jet.global_transform = Transform3D(Basis.looking_at(direction(), Vector3.UP), from)
	_splash.global_position = path[-1]
	var shown := path.duplicate()
	shown[0] = from
	_stream.mesh = HoseLine.tube(shown, 0.022, 0.022 + 0.012 * shown.size() * 0.5, 6)
