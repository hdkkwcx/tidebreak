class_name GardenProps
extends RefCounted
## What grows in parks and front gardens: clipped hedge, flower beds, yews, reeds. Made once with the other props.


static func add(kit: StreetKit) -> void:
	_hedge(kit)
	_flowerbed(kit)
	_yew(kit)
	_reeds(kit)
	kit.solid_size[&"yew"] = Vector3(0.8, 4.0, 0.8)


## Two metres of box hedge, one metre high and 0.7 thick. Its placer stretches it.
static func _hedge(kit: StreetKit) -> void:
	kit._start()
	kit._solid.box(Transform3D.IDENTITY, Vector3(-1.0, -0.1, -0.29), Vector3(1.0, 0.93, 0.29), MeshBatch.tint(Color(0.30, 0.44, 0.20), 23), 63 - 8, 3.0)
	for side: float in [-1.0, 1.0]:
		var face := Basis(Vector3.UP, 0.0 if side > 0.0 else PI)
		for i in 6:
			var at := Vector3(-0.8 + (i % 3) * 0.8, 0.24 + 0.5 * (i / 3), side * (0.30 + 0.02 * (i % 2)))
			kit._card(at, Vector3(at.x, at.y - 0.1, 0), 1.05, 0.66, i % 2, Color(0.62, 0.86, 0.50) * kit._random.randf_range(0.8, 1.05), 0.03, face)
	for i in 4:
		var at := Vector3(-0.75 + i * 0.5, 0.95 + 0.01 * (i % 2), 0)
		kit._card(at, Vector3(at.x, 0.3, 0), 0.72, 0.8, i % 2, Color(0.75, 1.0, 0.58), 0.03, Basis(Vector3.RIGHT, -PI * 0.5))
	kit._finish(&"hedge")


## Two metres by one of earth, leaves and blossom.
static func _flowerbed(kit: StreetKit) -> void:
	kit._start()
	kit._solid.box(Transform3D.IDENTITY, Vector3(-1.0, -0.2, -0.5), Vector3(1.0, 0.1, 0.5), MeshBatch.tint(Color(0.55, 0.45, 0.38), 18), 63 - 8, 3.0)
	const BLOOM := [Color(0.86, 0.22, 0.24), Color(0.95, 0.88, 0.92), Color(0.94, 0.72, 0.18), Color(0.46, 0.34, 0.74)]
	for i in 8:
		var at := Vector3(-0.82 + (i % 4) * 0.55, 0.12, -0.24 + 0.48 * (i / 4))
		for k in 2:
			kit._card(at + Vector3(0, 0.16, 0), at - Vector3.UP * 0.3, 0.6, 0.5, k, Color(0.8, 1.05, 0.6) * kit._random.randf_range(0.75, 1.05), 0.15)
		for k in 6:
			var p := at + Vector3(kit._random.randf_range(-0.27, 0.27), kit._random.randf_range(0.2, 0.42), kit._random.randf_range(-0.24, 0.24))
			kit._solid.box(kit._at(p) * Transform3D(Basis(Vector3.UP, k * 1.1), Vector3.ZERO), Vector3.ONE * -0.035, Vector3.ONE * 0.035, kit._paint(BLOOM[(i / 2 + k / 4) % 4]), 63 - 8, 3.0)
	kit._finish(&"flowerbed")


## A dark upright evergreen, about 6 m.
static func _yew(kit: StreetKit) -> void:
	for far in 2:
		kit._start()
		var bark := MeshBatch.tint(Color(0.72, 0.52, 0.40) * 1.9, 16)
		kit._solid.rod(Vector3(0, -0.4, 0), Vector3(0, 1.6, 0), 0.16, bark, 6)
		kit._solid.column(Transform3D.IDENTITY, 0.75, 0.1, 0.7, 5.2, 7, MeshBatch.tint(Color(0.16, 0.24, 0.12), 23), true, 3.0)
		var count := 64 if far == 0 else 14
		for i in count:
			var t := float(i) / count
			var angle := i * 2.399
			var r := (1.05 * sin(PI * clampf(t * 0.8 + 0.2, 0.0, 1.0)) + 0.12)
			var at := Vector3(cos(angle) * r, 0.7 + t * 5.2, sin(angle) * r)
			var size := lerpf(1.35, 0.8, t) if far == 0 else 2.0
			kit._card(at, Vector3(0, at.y - 0.4, 0), size, size, i % 2, Color(0.42, 0.62, 0.40) * kit._random.randf_range(0.75, 1.1), 0.12)
		kit._finish(&"yew" if far == 0 else &"yew_far")


static func _reeds(kit: StreetKit) -> void:
	kit._start()
	var spot := Vector2(164.0, 100.0) / 1024.0
	for i in 26:
		var angle := i * 2.399
		var out := Vector3(cos(angle), 0, sin(angle))
		var across := Vector3(-out.z, 0, out.x) * 0.017
		var root := out * 0.55 * sqrt(i / 26.0)
		var high := kit._random.randf_range(0.8, 1.6)
		var bend := root + out * high * 0.08 + Vector3.UP * high * 0.65
		var tip := root + out * high * 0.28 + Vector3.UP * high
		var tint := Color(0.7, 1.0, 0.45).lerp(Color(1.4, 1.15, 0.55), kit._random.randf() * 0.6)
		var from := kit._leaves.points.size()
		kit._leaves.quad(root - across, root + across, bend + across * 0.8, bend - across * 0.8, tint, spot, spot, spot, spot)
		kit._leaves.quad(bend - across * 0.8, bend + across * 0.8, tip + across * 0.1, tip - across * 0.1, tint, spot, spot, spot, spot)
		for k in range(from, kit._leaves.points.size()):
			kit._leaves.normals[k] = (Vector3.UP + out * 0.25).normalized()
			kit._leaves.uv2s.append(Vector2(kit._leaves.points[k].y * 0.4, clampf(0.5 + kit._leaves.points[k].y * 0.4, 0.0, 1.0)))
		if i % 5 == 0:
			kit._solid.rod(tip - Vector3.UP * 0.05, tip + Vector3.UP * 0.16, 0.022, kit._paint(Color(0.30, 0.19, 0.11)), 5)
	kit._finish(&"reeds")
