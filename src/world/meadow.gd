class_name Meadow
extends Node3D
## Grass that stands up near the viewer. The shader places it from maps of the island, so moving costs nothing.

const FINE := 0.42  # metres between clumps close by
const COARSE := 1.0

var _city: City
var _patches: Array[MultiMeshInstance3D] = []
var _growth: Image
var _wait := 0.0


func _init(city: City, ground: Texture2D, growth: Image, cover: Texture2D) -> void:
	_city = city
	_growth = growth
	var built := ImageTexture.create_from_image(_footprints())
	_add(FINE, 124, 0.0, 0.011, 0.27, 8, 3, cover, built, ground)
	_add(COARSE, 150, 25.0, 0.024, 0.36, 9, 2, cover, built, ground)


func _add(spacing: float, side: int, inner: float, blade: float, tall: float, blades: int, joints: int, cover: Texture2D, built: Texture2D, ground: Texture2D) -> void:
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/meadow.gdshader")
	for pair: Array in [["ground", ground], ["cover", cover], ["built", built], ["noise_map", _city.materials.terrain.get_shader_parameter("noise_map")],
			["corner", _city.map.low], ["samples", float(_city.map.samples)], ["spacing", spacing], ["side", side], ["inner", inner], ["blade", blade], ["tall", tall]]:
		material.set_shader_parameter(pair[0], pair[1])
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _clump(blades, joints)
	many.instance_count = side * side
	var still := PackedFloat32Array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0])
	while still.size() < side * side * 12:
		still.append_array(still)
	many.buffer = still.slice(0, side * side * 12)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var wide := _city.map.extent()
	node.custom_aabb = AABB(Vector3(_city.map.low.x, -10, _city.map.low.y), Vector3(wide, 460, wide))
	add_child(node)
	_patches.append(node)


func use_cover(cover: Texture2D) -> void:
	for patch in _patches:
		(patch.material_override as ShaderMaterial).set_shader_parameter("cover", cover)


## A few blades and one flower, described by numbers the shader turns into shapes.
func _clump(blades: int, joints: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var roots := PackedVector2Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	for i in blades:
		var root := Vector2(random.randf() - 0.5, random.randf() - 0.5)
		var look := Color(float(i) / blades, random.randf(), random.randf(), 0.0)
		var first := points.size()
		for j in joints:
			for x: float in [-1.0, 1.0]:
				uvs.append(Vector2(x, float(j) / joints))
		uvs.append(Vector2(0, 1))
		for k in joints * 2 + 1:
			points.append(Vector3.ZERO)
			roots.append(root)
			colours.append(look)
		for j in joints - 1:
			var at := first + j * 2
			indices.append_array([at, at + 1, at + 2, at + 1, at + 3, at + 2])
		var tip := first + joints * 2
		indices.append_array([tip - 2, tip - 1, tip])
	var from := points.size()
	for corner: Vector2 in [Vector2(-1, 0.5), Vector2(0, 0), Vector2(1, 0.5), Vector2(0, 1)]:
		points.append(Vector3.ZERO)
		uvs.append(corner)
		roots.append(Vector2.ZERO)
		colours.append(Color(0, 0.5, 0, 1))
	indices.append_array([from, from + 1, from + 2, from, from + 2, from + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = roots
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## White where something stands, one pixel to the metre.
func _footprints() -> Image:
	var size := int(_city.map.extent())
	var low := _city.map.low
	var out := PackedByteArray()
	out.resize(size * size)
	var fill := func(centre: Vector2, x: Vector2, half: Vector2) -> void:
		var reach := absf(x.x) * half.x + absf(x.y) * half.y
		var deep := absf(x.y) * half.x + absf(x.x) * half.y
		for py in range(maxi(int(centre.y - deep - low.y), 0), mini(int(centre.y + deep - low.y) + 1, size)):
			for px in range(maxi(int(centre.x - reach - low.x), 0), mini(int(centre.x + reach - low.x) + 1, size)):
				var d := Vector2(px + 0.5 + low.x, py + 0.5 + low.y) - centre
				if absf(d.dot(x)) <= half.x and absf(d.dot(x.orthogonal())) <= half.y:
					out[py * size + px] = 255
	for lot in _city.map.lots:
		var middle := lot.transform * Vector3(0, 0, lot.depth * 0.5)
		fill.call(Vector2(middle.x, middle.z), Vector2(lot.transform.basis.x.x, lot.transform.basis.x.z), Vector2(lot.width, lot.depth) * 0.5 + Vector2.ONE * 0.2)
	for site in _city.map.sites:
		for area in site.bare:
			var at := site.front * Vector3(area[0].x, 0, area[0].y)
			var way := site.front.basis * Vector3(area[1].x, 0, area[1].y)
			fill.call(Vector2(at.x, at.z), Vector2(way.x, way.z), area[2])
	for line in _city.map.stairs:
		var run := Vector2(line[1].x - line[0].x, line[1].z - line[0].z)
		var middle := (line[0] + line[1]) * 0.5
		fill.call(Vector2(middle.x, middle.z), run.normalized().orthogonal(), Vector2(2.3, run.length() * 0.5))
	var square := WorldMap.polar(464.0, 68.0)
	for turn in 4 if _city.map.covers(square.x, square.y) else 0:
		fill.call(square, Vector2.from_angle(turn * PI / 8.0), Vector2(23.6, 23.6))
	return Image.create_from_data(size, size, false, Image.FORMAT_R8, out)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	if _city.apart(eye) > 80.0:
		_patches[0].visible = false
		_patches[1].visible = false
		return
	for patch in _patches:
		(patch.material_override as ShaderMaterial).set_shader_parameter("eye", eye)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.4
	# In stone streets, or high above everything, there is nothing to draw.
	var near := false
	var far := false
	if eye.y - _city.map.height(eye.x, eye.z) < 70.0:
		for z in range(-80, 81, 8):
			for x in range(-80, 81, 8):
				var px := clampi(int((eye.x + x - _city.map.low.x) / WorldMap.CELL), 0, _city.map.samples - 1)
				var pz := clampi(int((eye.z + z - _city.map.low.y) / WorldMap.CELL), 0, _city.map.samples - 1)
				if _growth.get_pixel(px, pz).r > 0.05:
					far = true
					near = near or maxi(absi(x), absi(z)) <= 32
	_patches[0].visible = near
	_patches[1].visible = far
