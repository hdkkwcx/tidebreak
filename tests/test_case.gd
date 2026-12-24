class_name TestCase
extends Node
## Base for tests. Every method named test_* runs in turn and may await.

var failures: PackedStringArray = []


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func physics_frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
