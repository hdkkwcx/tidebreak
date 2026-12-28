extends RefuseCase
## The refuse lorry in Port Maren: from stop to stop on a working morning, with a loader who empties the bins at the kerb.


func _init() -> void:
	save = "user://refuse_round_test.save"


func test_rounds_in_port_maren() -> void:
	await _open(Vector3(250, 8, 270))
	await _round([Vector3(250, 8, 230), Vector3(-60, 25, 150), Vector3(330, 5, 560)])
	await _close()
