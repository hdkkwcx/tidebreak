class_name SollenCity
extends City
## Draws the third island, Sollen. Made in a thread while the game runs, like Skelmar, and with the same materials.


static func plan(beside: City, with_seed: int) -> SollenCity:
	var city := SollenCity.new()
	city.partial = true
	city.has_landmarks = false
	city.sister = beside.sister
	city.place = "three"
	city.map = SollenMap.plan(with_seed, beside.map)
	city.prepare()
	return city


func _ground_cover(x: float, z: float, h: float) -> Color:
	return (map as SollenMap).cover(x, z, h)


func _plant(chunk: Chunk) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = hash([map.seed, chunk.key, "plants"])
	var cells := 12
	var step := CHUNK / cells
	for i in cells * cells:
		var x := chunk.origin.x + (i % cells + random.randf()) * step
		var z := chunk.origin.z + (i / cells + random.randf()) * step
		var roll := random.randf()
		var turn := random.randf() * TAU
		var size := random.randf_range(0.6, 1.1)
		var h := map.height(x, z)
		var p := SollenMap.local(x, z)
		if h < 1.4 or map.road_clearance(x, z) < 3.0 or map.normal(x, z).y < 0.72 or SollenMap.is_paved(p, 34.0) or map.is_built(x, z, 2.0):
			continue
		var woods := smoothstep(230.0, 90.0, p.distance_to(SollenMap.WOODS))
		var shore := smoothstep(70.0, 20.0, map.coast_distance(Vector2(x, z)).x)
		var at := Transform3D(Basis.from_euler(Vector3(random.randf_range(-0.08, 0.08), turn, 0)).scaled(Vector3.ONE * size), Vector3(x, h - 0.05, z))
		if roll < woods * 0.8:
			chunk.trees.get_or_add(&"parasol" if roll < woods * 0.5 else &"fir", []).append(at)
		elif roll < 0.02 + woods + shore * 0.16:
			chunk.trees.get_or_add(&"shrub", []).append(at)


func _far_data(chunk: Chunk) -> ArrayMesh:
	var mesh := super(chunk)
	var far := MeshBatch.new()
	Airfield.draw_far(far, chunk.origin)
	for site in map.sites:
		if not site.far.is_empty() and map.chunk_of(site.middle()) == chunk.key:
			far.merge(site.far, Transform3D(site.front.basis, site.front.origin - chunk.origin))
	far.add_to(mesh, materials.skyline)
	return mesh


func _street_tree(_district: StringName, _kind: StringName) -> StringName:
	return &""


func _build_more(chunk: Chunk, parts: CityParts, _solid: MeshBatch) -> void:
	Airfield.draw(parts)
	FieldFence.draw(parts, map as SollenMap, chunk.origin)
	for site in map.sites:
		if map.chunk_of(site.middle()) == chunk.key:
			SollenSites.draw(parts, site)
