extends RefuseCase
## The refuse lorry in the streets of Skelmar.


func _init() -> void:
	save = "user://refuse_skelmar_test.save"


func test_rounds_on_skelmar() -> void:
	await _open(Vector3(3765, 5, -100))
	await _round([Vector3(3765, 5, -100), Vector3(4352, 43, -560), Vector3(4430, 9, 200)])
	await _close()
