extends "res://src/world/test_block.gd"
## The proving ground with the HUD showing sample values, for checking its layout.


func _ready() -> void:
	super()
	var graph := RoadGraph.new()
	for x in 4:
		for z in 4:
			graph.add_junction(Vector3(x * 90 - 130, 0, z * 80 - 170 + (x % 2) * 18))
	for i in 16:
		for j: int in [i + 1 if i % 4 < 3 else -1, i + 4 if i < 12 else -1]:
			if j >= 0:
				var road := RoadGraph.Road.new()
				road.a = i
				road.b = j
				road.lanes = 1 + i % 2
				road.points = PackedVector3Array([graph.junctions[i], graph.junctions[j]])
				graph.add_road(road)
	var health := Health.new()
	add_child(health)
	health.current = 72.0
	health.armour = 40.0
	var heat := Heat.new()
	add_child(heat)
	heat.level = 3
	heat.last_seen = Vector3(60, 0, -40)
	var hud := Hud.new()
	hud.graph = graph
	hud.player = player
	hud.health = health
	hud.heat = heat
	hud.weapon = Weapon.make(&"pistol")
	hud.weapon.reserve = 48
	hud.money = 12480
	hud.kicker = "Slack Water"
	hud.prompts = [[&"enter_vehicle", "Get in"]]
	hud.goal = "Bring the van down to the boatyard slip"
	hud.goal_at = Vector3(-90, 0, -300)
	add_child(hud)
	hud.course = Course.new()
	hud.course.graph = graph
	hud.course.set_target(hud.goal_at, player.global_position)
	hud.waypoint = Vector3(150, 0, -60)
	Events.district_entered.emit(&"harbour")
	hud.note("Message from Oduya", "From up here your yard is the only light on the west quay. Go to bed.")
	hud.announce("Story", "Slack Water")
	hud._hurts.append({"way": Vector3(-1, 0, 0.4), "left": 60.0})
	hud._mark_left = 60.0
	hud._district_left = 4.0
	Events.money_changed.emit(12960)
	for i in 60:
		await get_tree().process_frame
	hud._card_left = 4.0
	hud._district_left = 4.0
	hud._mark_left = 0.3
	hud._notes[0].left = 5.0
	hud._money_left = 3.0
	hud.say("Ines: Tide turns in ten minutes. We're loading now or not at all.", 60.0)
