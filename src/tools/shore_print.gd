extends SceneTree
## Heights along the line of the great bridge at Skelmar's shore. godot --headless --path . -s src/tools/shore_print.gd
func _init() -> void:
	var map := SkelmarMap.plan(7)
	print("first junction ", map.graph.junctions[0], " next ", map.graph.junctions[1])
	for x in range(2260, 2420, 8):
		print(x, " ", snappedf(map.natural_height(x, -52), 0.1), " ", snappedf(map.natural_height(x, -40), 0.1), " ", snappedf(map.natural_height(x, -28), 0.1), "  now ", snappedf(map.height(x, -40), 0.1))
	quit()
