class_name SkelmarCity
extends City
## Draws the second island. It shares materials, props and water with Port Maren's city, and is made in a thread while the game runs.


var _pylons: ArrayMesh


## Everything that takes time. Safe in a thread, as long as `beside` stays in the scene.
static func plan(beside: City, with_seed: int) -> SkelmarCity:
	var city := SkelmarCity.new()
	city.partial = true
	city.has_landmarks = false
	city.sister = beside
	city.map = SkelmarMap.plan(with_seed)
	city.prepare()
	return city


func _ground_cover(x: float, z: float, h: float) -> Color:
	return (map as SkelmarMap).cover(x, z, h)


func _plant(chunk: Chunk) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = hash([map.seed, chunk.key, "plants"])
	var cells := 14
	var step := CHUNK / cells
	for i in cells * cells:
		var x := chunk.origin.x + (i % cells + random.randf()) * step
		var z := chunk.origin.z + (i / cells + random.randf()) * step
		var roll := random.randf()
		var kind := random.randf()
		var turn := random.randf() * TAU
		var size := random.randf_range(0.75, 1.3)
		var h := map.height(x, z)
		if h < 1.0 or map.road_clearance(x, z) < 2.2 or map.is_built(x, z, 1.6) or map.normal(x, z).y < 0.72:
			continue
		var p := SkelmarMap.local(x, z)
		var chance := 0.2
		var prop: StringName = &"fig"
		match SkelmarMap.district_of(p):
			&"landfall":
				chance = 0.08 if p.x > -1450.0 else 0.2
				prop = &"parasol"
			&"cut": chance = 0.05
			&"mercery": chance = 0.0
			&"court": chance = 0.5
			&"southside": chance = 0.3
			&"hollin": chance = 0.45
			&"acre":
				var field := Fields.at(p)
				chance = 0.05 if int(field.x) == Fields.PASTURE and field.y > 4.0 else 0.0
				if chance == 0.0:
					continue  # hedges and orchards are planted with the fields
			&"saltmarsh":
				chance = 0.03
				if h < 1.6:
					continue
			&"glassback":
				chance = 0.8
				prop = &"fir" if h > 26.0 or kind < 0.5 else &"parasol"
				if not is_nan(Glassback.water_at(x, z)) and h < Glassback.WATER + 1.5:
					continue
		if prop == &"fig" and kind > 0.85:
			prop = &"parasol"
		chance *= smoothstep(185.0, 130.0, h) * (0.4 + 1.1 * smoothstep(-0.2, 0.3, map._hill_noise.get_noise_2d(x * 2.0, z * 2.0)))
		var at := Transform3D(Basis.from_euler(Vector3(random.randf_range(-0.06, 0.06), turn, 0)).scaled(Vector3.ONE * size), Vector3(x, h - 0.05, z))
		if roll < chance:
			chunk.trees.get_or_add(prop, []).append(at)
		elif roll < chance * 2.2 + 0.02:
			chunk.trees.get_or_add(&"shrub", []).append(at)
	var orchard := Fields.orchard(map, chunk.origin, random)
	if not orchard.is_empty():
		chunk.trees.get_or_add(&"fig", []).append_array(orchard)
	for site in map.sites:
		for tree in site.trees:
			if map.chunk_of((tree[1] as Transform3D).origin) == chunk.key:
				chunk.trees.get_or_add(tree[0], []).append(tree[1])
	_plant_streets(chunk, random)


## Houses, and what the builders of the sites want seen from afar.
func _far_data(chunk: Chunk) -> ArrayMesh:
	var mesh := super(chunk)
	var far := MeshBatch.new()
	for site in map.sites:
		if not site.far.is_empty() and map.chunk_of(site.middle()) == chunk.key:
			far.merge(site.far, Transform3D(site.front.basis, site.front.origin - chunk.origin))
	far.add_to(mesh, materials.skyline)
	return mesh


func _street_tree(district: StringName, kind: StringName) -> StringName:
	return &"fig" if kind == &"avenue" or (district in [&"mercery", &"southside"] and kind == &"street") else &""


func _build_more(chunk: Chunk, parts: CityParts, _solid: MeshBatch) -> void:
	for site in map.sites:
		if map.chunk_of(site.middle()) == chunk.key:
			SkelmarSites.draw(SiteKit.new(parts, site))
	for building in chunk.buildings:
		if building.lot.style == &"motel":
			LandfallSites.hotel_sign(parts, building)
		elif Interiors.SAME_AS.has(building.lot.place):
			_name_over_door(parts, building)
		elif building.lot.style == &"house":
			Gardens.draw(parts, map as SkelmarMap, building)
	CanalQuay.draw(parts, map, chunk)
	Fields.draw(parts, map, chunk)
	Saltmarsh.draw(parts, map as SkelmarMap, chunk)
	Glassback.draw(parts, map as SkelmarMap, chunk)
	Tunnel.fronts(parts, map, chunk)
	PowerLine.obstacles(map as SkelmarMap, parts, chunk)


func prepare() -> void:
	super()
	var batch := MeshBatch.new()
	PowerLine.draw(map as SkelmarMap, batch)
	_pylons = ArrayMesh.new()
	batch.add_to(_pylons, materials.building)


func _open_up() -> void:
	super()
	_opening.append(func() -> void:
		var node := MeshInstance3D.new()
		node.mesh = _pylons
		add_child(node)
		var lake := MeshInstance3D.new()
		lake.mesh = Glassback.surface()
		var look := materials.water.duplicate() as ShaderMaterial
		look.set_shader_parameter("rest", Glassback.WATER)
		lake.material_override = look
		lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lake)
		_pylons = null)


## Rooms on this island share the look of those in Port Maren, but not their names.
static func _name_over_door(parts: CityParts, building: Building) -> void:
	var lot := building.lot
	var xf := Transform3D(lot.transform.basis, lot.transform.origin - parts.origin)
	var y: float = Interiors.spec_of(lot.place).rise * 0.82
	var name := Places.title(lot.place)
	var half := name.length() * 0.19
	parts.solid.box(xf, Vector3(-half, y - 0.42, -0.22), Vector3(half, y + 0.42, -0.1), SiteKit.paint(Color(0.10, 0.20, 0.23)))
	parts.words.append([name, xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, y, -0.24)), 0.42, Color(0.93, 0.86, 0.68), 1.2, &"strong"])
