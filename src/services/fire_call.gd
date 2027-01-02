class_name FireCall
extends CallOut
## A fire engine comes to a burning wreck: one of the crew works the pump at the back, the other runs out a hose and puts the fire out.

const AWAY := 6.6  # metres between the nozzle and the fire
const FROM_WRECK := 6.2  # and between them and its middle, which the blast may have turned towards them
const SECONDS := 9.0  # of water until it is out
const OUTLET := HoseLine.OUTLET

var hose := HoseLine.new()
var nozzle: Node3D
var jet: GPUParticles3D
var steam: GPUParticles3D

var _runs_out := false


func kind() -> StringName:
	return &"fire_engine"


func role() -> StringName:
	return &"firefighter"


func siren_pitch() -> float:
	return 0.84


func set_out(way: Dictionary) -> void:
	super(way)
	(target as Car).damage.awaited = true


func _is_wanted() -> bool:
	return super() and (target as Car).damage.burning


## Once it is out the rest goes as planned.
func _is_over() -> bool:
	return super() and (not is_instance_valid(target) or (target as Car).damage.heat > 0.0)


func _forget_target() -> void:
	super()
	if is_instance_valid(target):
		(target as Car).damage.awaited = false


func _fire() -> Vector3:
	return (target as Car).damage.seat_of_fire() if is_instance_valid(target) else car.global_position


func _begin_work() -> void:
	var pump := crew[0]
	var hand := crew[1]
	_steps[pump] = [
		{"reach": func() -> Array: return [_behind(-0.35, 0.95), _behind(0.2, 1.2)], "close": 0.45, "pace": 3.0, "face": func() -> Vector3: return car.to_global(OUTLET * Vector3(0, 0.8, 1)), "clip": &"Interact",
			"until": func() -> bool: return not _is_wanted()},
		{"face": func() -> Vector3: return car.to_global(OUTLET * Vector3(0, 0.8, 1)), "until": func() -> bool: return not _runs_out},
	]
	(_steps[pump] as Array).append_array(_way_in(pump))
	_steps[hand] = [
		{"reach": func() -> Array: return [_behind(0.65, 0.9), _behind(1.3, 0.4)], "close": 0.45, "pace": 3.0, "face": func() -> Vector3: return car.to_global(OUTLET), "clip": &"Interact", "seconds": 1.0, "finish": _take_hose},
		{"reach": _places_to_stand, "close": 0.6, "wide": 0.32, "pace": 2.6, "on_way": _pay_out, "face": _fire, "seconds": 0.6},
		{"face": _fire, "each": func(_share: float) -> void: _spray(), "until": func() -> bool: return not _is_wanted(), "finish": _shut_off},
		{"face": _fire, "seconds": 1.6},
	]
	(_steps[hand] as Array).append_array(_hose_home())
	(_steps[hand] as Array).append_array(_way_in(hand))


func _hose_home() -> Array:
	return [{"reach": func() -> Array: return [_behind(0.65, 0.9), _behind(1.3, 0.4)], "close": 0.45, "on_way": _take_in, "face": func() -> Vector3: return car.to_global(OUTLET), "clip": &"Interact",
		"seconds": 0.8, "finish": _stow_hose}]


## Metres to the right of the engine's middle, and behind its back.
func _behind(x: float, z: float) -> Vector3:
	return car.to_global(Vector3(x, 0.05, car.body_size.z * 0.5 + z))


## Round the fire, the side of the engine first, where nothing solid is between it and the nozzle.
func _places_to_stand() -> Array:
	var fire := _fire()
	var out := (car.global_position - fire) * Vector3(1, 0, 1)
	out = out.normalized() if out.length() > 1.0 else car.global_basis.z
	var places := []
	var space := get_world_3d().direct_space_state
	for turn: float in [0.35, -0.35, 0.8, -0.8, 1.3, -1.3, 1.9, -1.9]:
		var ahead := out.rotated(Vector3.UP, turn)
		var at := fire + ahead * AWAY
		while Vector2(at.x - target.global_position.x, at.z - target.global_position.z).length() < FROM_WRECK:
			at += ahead * 0.2
		at.y = target.global_position.y
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.3, fire, 0b101, [(target as Car).get_rid()])).is_empty():
			places.append(at)
	return places if not places.is_empty() else [fire + out * AWAY]


# ---- the hose --------------------------------------------------------------------------------------------------------------

func _take_hose() -> void:
	var hand := crew[1]
	nozzle = HoseLine.make_nozzle()
	if hand.model:
		hand.model.hand_attachment().add_child(nozzle)
	else:
		hand.add_child(nozzle)
	add_child(hose)
	hose.start_from(car)
	_runs_out = true
	hose.draw_now(hand, nozzle)


func _pay_out() -> void:
	hose.pay_out(crew[1])
	hose.draw(crew[1], nozzle)


func _take_in() -> void:
	if not hose.is_out() or crew.size() < 2:
		return
	hose.take_in(crew[1])
	hose.draw(crew[1], nozzle)


func _stow_hose() -> void:
	_runs_out = false
	hose.hide()
	if is_instance_valid(nozzle):
		nozzle.queue_free()


# ---- water ------------------------------------------------------------------------------------------------------------------

func _spray() -> void:
	var hand := crew[1]
	var from := hand.global_position + Vector3.UP * 1.35
	var to := _fire() - from
	if hand.model:
		hand.model.aim(true, atan2(to.y + 0.5, Vector2(to.x, to.z).length()))
	if jet == null:
		jet = VehicleFx.jet()
		add_child(jet)
		steam = VehicleFx.steam()
		add_child(steam)
		steam.global_position = _fire()
	var mouth := nozzle.global_transform * Vector3(0, 0, -0.26) if is_instance_valid(nozzle) else from
	# A little above the flames, because the water falls on its way.
	jet.global_transform = Transform3D(Basis.looking_at(_fire() + Vector3.UP * 0.75 - mouth, Vector3.UP), mouth)
	(target as Car).damage.douse(get_physics_process_delta_time() / SECONDS)


func _shut_off() -> void:
	if jet:
		jet.emitting = false
		steam.emitting = false
	if crew.size() > 1 and crew[1].model:
		crew[1].model.aim(false)


func _work(delta: float) -> void:
	if crew.any(func(who: CrewMember) -> bool: return who.ducks) and jet and jet.emitting:
		_shut_off()
	elif jet and not jet.emitting and _is_wanted() and _is_quiet() and _steps.has(crew[-1]) and _steps[crew[-1]].size() > 0 and _steps[crew[-1]][0].has("each"):
		jet.emitting = true
		steam.emitting = true
	super(delta)


func _pack_up() -> void:
	_shut_off()
	if crew.size() > 1:
		_steps[crew[1]] = (_hose_home() if _runs_out else []) + _way_in(crew[1])
	_steps[crew[0]] = [{"until": func() -> bool: return not _runs_out}] + _way_in(crew[0])


func _drop(_taken: bool) -> void:
	_shut_off()
	_runs_out = false
	if is_instance_valid(nozzle):
		nozzle.queue_free()
	if hose.is_inside_tree() and hose.visible:
		hose.top_level = false
		hose.reparent(rescue)
		hose.global_transform = Transform3D.IDENTITY
		rescue.leave_behind(hose)


func _exit_tree() -> void:
	super()
	if not hose.is_inside_tree():
		hose.free()
