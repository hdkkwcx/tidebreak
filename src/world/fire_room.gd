class_name FireRoom
extends LawRooms
## The room of Ashworks Fire House. Room space is that of Interiors.

const LAMPS_AT: Array[Vector2] = [Vector2(0.0, 5.0), Vector2(-6.0, 4.0), Vector2(6.0, 5.0), Vector2(-6.0, 10.5), Vector2(6.0, 11.0)]


func _fit_out() -> void:
	_shell(Color(0.60, 0.60, 0.58))
	var back := _deep - 0.02
	_block(Vector3(_spec.counter[0] - 1.6, 0, _spec.counter[1] + 0.8), Vector3(_spec.counter[0] + 1.6, 1.05, _spec.counter[1] + 1.4), OAK)
	_box(Vector3(-2.0, 1.6, back - 0.04), Vector3(2.0, 2.8, back), CREAM)
	for at in LAMPS_AT:
		_pendant(at.x, at.y, 1.1, TEAL, 0.34)
	_lamps.assign(LAMPS_AT.map(func(at: Vector2) -> Vector3: return Vector3(at.x, _tall - 1.15, at.y)))
