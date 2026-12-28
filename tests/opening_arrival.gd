extends Node
## Stands for the city in `test_opening`: notes what the title would ask as it enters.

var was_current := false
var covered := false
var pressed := 0


func _ready() -> void:
	add_to_group(WarmUp.GROUP)  # the test takes it out again, so that the cover stays until then
	was_current = get_tree().current_scene == self
	covered = get_tree().root.get_children().any(func(node: Node) -> bool: return node is Opening)


func _unhandled_input(event: InputEvent) -> void:
	pressed += int(event.is_action_pressed(&"ui_accept"))
