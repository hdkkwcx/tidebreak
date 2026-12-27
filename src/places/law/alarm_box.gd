class_name AlarmBox
extends RefCounted
## Five wires and a fitter's note about the one that rings the bell. The note always points to exactly one.

const COLOURS := {&"red": ["Red", Color(0.80, 0.20, 0.15)], &"brown": ["Brown", Color(0.45, 0.28, 0.15)], &"yellow": ["Yellow", Color(0.92, 0.76, 0.25)], &"blue": ["Blue", Color(0.24, 0.45, 0.78)],
	&"green": ["Green", Color(0.25, 0.58, 0.35)], &"white": ["White", Color(0.92, 0.92, 0.88)], &"black": ["Black", Color(0.16, 0.16, 0.17)]}
const PLACES := ["first", "second", "third", "fourth", "last"]

var wires: Array[StringName] = []
var right := 0
var note := ""


static func make(rng: RandomNumberGenerator) -> AlarmBox:
	var made := AlarmBox.new()
	var left: Array = COLOURS.keys()
	for i in 5:
		made.wires.append(left.pop_at(rng.randi() % left.size()))
	made.right = rng.randi() % 5
	made.note = made._write(rng.randi() % 4)
	return made


func name_of(i: int) -> String:
	return String(wires[i])


func _write(kind: int) -> String:
	if kind == 0 and right < 4:
		return "Bell wire: next to the %s one, on its left. Do not mix them up again." % name_of(right + 1)
	if kind == 1 and right > 0:
		return "The %s wire feeds the lamp. The bell hangs on the one to the right of it." % name_of(right - 1)
	if kind == 2:
		var others: Array[String] = []
		for i in 5:
			if i != right:
				others.append(name_of(i))
		return "Leave alone: %s, %s, %s and %s. All live." % others
	return "Bell is the %s from the left. Colours mean nothing here, the last man ran out." % PLACES[right]
