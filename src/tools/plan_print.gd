extends Node
## Prints a fingerprint of Port Maren's plan, to prove that a change has not moved anything in it.
## `godot --headless --path . res://scenes/plan_print.tscn`


func _ready() -> void:
	var start := Time.get_ticks_msec()
	print("PLAN %s, %d ms" % [fingerprint(WorldMap.create(7)), Time.get_ticks_msec() - start])
	if "--skelmar" in OS.get_cmdline_user_args():
		_skelmar()
	get_tree().quit()


## Skelmar's figures, and its chart as a picture: height, water, roads, and buildings by district.
func _skelmar() -> void:
	var start := Time.get_ticks_msec()
	var map := SkelmarMap.plan(7)
	var took := Time.get_ticks_msec() - start
	var land := 0
	for i in map.samples * map.samples:
		land += int(map._ground[i] > 0.0)
	var length := 0.0
	var steepest := 0.0
	for road in map.graph.roads:
		length += road.length
		for i in range(1, road.points.size()):
			var run := Vector2(road.points[i].x - road.points[i - 1].x, road.points[i].z - road.points[i - 1].z).length()
			steepest = maxf(steepest, absf(road.points[i].y - road.points[i - 1].y) / run)
	var styles := {}
	for lot in map.lots:
		styles[lot.style] = styles.get(lot.style, 0) + 1
	print("SKELMAR %d ms, %.2f km2 of land, %.1f km of road in %d pieces, steepest %.0f%%, %d buildings %s" % [took, land * 16.0 / 1e6, length / 1000.0, map.graph.roads.size(),
		steepest * 100.0, map.lots.size(), styles])
	if "--sites" in OS.get_cmdline_user_args():
		for site in map.sites:
			print("SITE %-16s front %s yaw %.0f" % [site.id, site.front.origin.round(), rad_to_deg(site.front.basis.get_euler().y)])
		print("GARDENS %d, PYLONS %d" % [map.gardens.size(), map.pylons.size()])
	var picture := Image.create_empty(map.samples, map.samples, false, Image.FORMAT_RGB8)
	for z in map.samples:
		for x in map.samples:
			var h := map._ground[z * map.samples + x]
			var colour := Color(0.12, 0.3, 0.36).lerp(Color(0.4, 0.62, 0.66), clampf(1.0 + h / 20.0, 0, 1)) if h <= 0.0 else Color(0.72, 0.76, 0.6).lerp(Color(0.95, 0.95, 0.95), clampf(h / 230.0, 0, 1))
			if x > 0 and z > 0 and h > 0.0:
				colour *= 1.0 + clampf((h - map._ground[z * map.samples + x - 1] + h - map._ground[(z - 1) * map.samples + x]) * 0.06, -0.4, 0.4)
			if map._edge[z * map.samples + x] <= 0.0:
				colour = Color(0.25, 0.25, 0.27)
			picture.set_pixel(x, z, colour)
	picture.resize(2050, 2050, Image.INTERPOLATE_NEAREST)
	for lot in map.lots:
		for a: float in [-0.35, 0.0, 0.35]:
			for b: float in [0.15, 0.5, 0.85]:
				var at := lot.transform * Vector3(lot.width * a, 0, lot.depth * b)
				picture.fill_rect(Rect2i(int((at.x - map.low.x) / 2.0) - 1, int((at.z - map.low.y) / 2.0) - 1, 3, 3), Color(0.72, 0.3, 0.2) if lot.floors < 8 else Color(0.3, 0.1, 0.5))
	for road in map.graph.roads:
		if road.raised:
			for p in road.points:
				picture.fill_rect(Rect2i(int((p.x - map.low.x) / 2.0) - 2, int((p.z - map.low.y) / 2.0) - 2, 4, 4), Color(0.9, 0.5, 0.1))
	picture.save_png("res://captures/skelmar.png")


static func fingerprint(map: WorldMap) -> String:
	var lots := []
	for lot in map.lots:
		lots.append([lot.transform, lot.width, lot.depth, lot.floors, lot.style, lot.place, lot.footing, lot.road])
	var roads := []
	for road in map.graph.roads:
		roads.append([road.a, road.b, road.points, road.length])
	return "ground %d roads %d (%d) lots %d (%d) paths %d parking %d" % [hash(map.ground_bytes()), map.graph.roads.size(), hash(roads), lots.size(), hash(lots),
		hash(map.footpaths), hash(map.parking)]
