class_name ClubRoom
extends LawRooms
## The room of the Basalt Room. Room space is that of Interiors.

const LAMPS_AT: Array[Vector2] = [Vector2(0.0, 9.0), Vector2(-4.4, 6.0), Vector2(4.4, 5.0)]


func _fit_out() -> void:
	_shell(Color(0.60, 0.58, 0.54))
	for at in LAMPS_AT:
		_pendant(at.x, at.y, 0.8, TEAL, 0.3)
	_lamps.assign(LAMPS_AT.map(func(at: Vector2) -> Vector3: return Vector3(at.x, _tall - 0.85, at.y)))
