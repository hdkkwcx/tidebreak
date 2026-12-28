class_name Delivery
extends StreetRound
## The van of a wholesaler before a shop in the morning: the driver opens the box, carries a carton or two to the door, shuts up and drives on.

const HANDS_AT := Vector3(0.0, 0.98, -0.42)  # where a carton is held, seen from whoever carries it
const WALK := 1.35
const BESIDE_DOOR := 0.85

var door := Transform3D.IDENTITY  # where one stands before it, with its back to it
var cartons := 2
var brought := 0

var _carton: StreetThing
var _open := false


func _init() -> void:
	hands = 1


func kind() -> StringName:
	return &"box_van"


func role() -> StringName:
	return &"courier"


func _spot() -> Vector3:
	return door.origin


func _begin_work() -> void:
	var who := crew[0]
	var steps: Array = [{"reach": func() -> Array: return [behind(0.0, 1.15), behind(0.3, 1.5)], "close": 0.5, "face": _at_tail, "clip": &"Interact", "seconds": 1.2,
		"start": func() -> void: _open = true, "each": _swing.bind(true)}]
	for i in cartons:
		steps.append_array(_bring(who, i))
	steps.append_array(_shut(who))
	_steps[who] = steps


func _at_tail() -> Vector3:
	return behind(0.0, -1.0)


func _swing(share: float, opens: bool) -> void:
	if share > 0.0 and is_instance_valid(car):
		car.model.open_gates(smoothstep(0.0, 1.0, share if opens else 1.0 - share))


func _bring(who: CrewMember, number: int) -> Array:
	return [
		{"reach": func() -> Array: return [behind(0.0, 0.62), behind(0.0, 1.15), behind(0.3, 1.5)], "close": 0.5, "face": _at_tail, "clip": &"PickUp_Table", "seconds": 1.1, "finish": _take.bind(who)},
		{"reach": _places_at_door, "wide": 0.36, "close": 0.7, "pace": WALK, "pushes": true, "face": func() -> Vector3: return door.origin + door.basis.z, "clip": &"PickUp_Table", "seconds": 0.7,
			"finish": _put_down.bind(number)},
		{"face": func() -> Vector3: return door.origin + door.basis.z, "clip": &"Interact" if number == 0 else &"Stand", "seconds": 1.3 if number == 0 else 0.4},
	]


func _places_at_door() -> Array:
	return [door * Vector3(BESIDE_DOOR * 0.5, 0.05, -0.55), door * Vector3(-0.6, 0.05, -0.8), door * Vector3(0.0, 0.05, -1.6)]


func _shut(who: CrewMember) -> Array:
	return [{"reach": func() -> Array: return [behind(0.0, 1.15), behind(0.3, 1.5), who.global_position], "close": 0.6, "face": _at_tail, "clip": &"Interact", "seconds": 1.1, "each": _swing.bind(false),
		"finish": func() -> void: _open = false}] + _way_in(who)


func _take(who: CrewMember) -> void:
	_carton = StreetThing.create(&"Carton")
	_carton.hold(true)
	who.add_child(_carton)
	_carton.transform = Transform3D(Basis.IDENTITY, HANDS_AT)
	who.pushes = true


## Beside the door, one on top of the other.
func _put_down(number: int) -> void:
	if not is_instance_valid(_carton):
		return
	var at := door * Vector3(BESIDE_DOOR, 0.0, 0.18)
	_carton.reparent(game.rescue)
	_carton.put_down(at, -door.basis.z)
	if number > 0:
		_carton.position += Vector3.UP * (StreetThing.SIZES[&"Carton"].y * number + 0.01)
		_carton.rotation.y += 0.12
	_carton.reset_physics_interpolation()
	game.rescue.leave_behind(_carton)
	_carton = null
	brought += 1


## Whatever is in hand goes to the ground there and then.
func _drop(_taken: bool) -> void:
	if is_instance_valid(_carton) and _carton.is_inside_tree():
		_carton.reparent(game.rescue)
		_carton.hold(false)
		game.rescue.leave_behind(_carton)
	_carton = null
	if is_instance_valid(car) and _open:
		car.model.open_gates(0.0)
		_open = false


func _pack_up() -> void:
	for who in crew:
		if is_instance_valid(_carton):
			_drop_carton()
		_steps[who] = _shut(who) if _open else _way_in(who)


func _drop_carton() -> void:
	_carton.reparent(game.rescue)
	_carton.hold(false)
	game.rescue.leave_behind(_carton)
	_carton = null


func _leave() -> void:
	if _open and is_instance_valid(car):
		car.model.open_gates(0.0)
		_open = false
	super()
