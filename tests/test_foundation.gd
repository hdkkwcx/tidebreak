extends TestCase


func test_input_actions_have_events() -> void:
	for action in ["move_forward", "look_left", "accelerate", "brake", "fire", "enter_vehicle", "pause"]:
		check(InputMap.has_action(action), "missing action " + action)
		if InputMap.has_action(action):
			check(not InputMap.action_get_events(action).is_empty(), "no events for " + action)


func test_character_animations_import() -> void:
	var wanted := {
		"res://assets/characters/ual1.glb": ["Walk", "Sprint", "Driving", "Pistol_Shoot", "Swim_Fwd"],
		"res://assets/characters/ual2.glb": ["Melee_Hook", "Idle_TalkingPhone"],
	}
	for path: String in wanted:
		var scene: PackedScene = load(path)
		check(scene != null, "cannot load " + path)
		if scene == null:
			continue
		var root := scene.instantiate()
		var players := root.find_children("*", "AnimationPlayer", true, false)
		check(players.size() == 1, "expected one AnimationPlayer in " + path)
		if players.size() == 1:
			var names := ",".join((players[0] as AnimationPlayer).get_animation_list())
			for clip: String in wanted[path]:
				check(names.contains(clip), "%s lacks %s" % [path, clip])
		root.free()
