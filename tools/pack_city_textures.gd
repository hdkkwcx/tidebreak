extends SceneTree
## Packs the CC0 textures named below into two sheets that import as texture arrays for the city shaders:
## colour, and surface (normal x, normal y, roughness). Run after tools/fetch_polyhaven.py:
## godot --headless --path . --script tools/pack_city_textures.gd
## The order must match CityMaterials.Layer. "tint" layers are turned grey so shaders can colour them.

const SIZE := 1024
const COLUMNS := 6
const LAYERS := [
	["painted_plaster_wall", "tint"], ["grey_plaster_02", "tint"], ["blue_plaster_weathered", "tint"], ["damaged_plaster", ""],
	["brick_wall_001", ""], ["clay_roof_tiles_02", ""], ["grey_roof_tiles", ""], ["roof_slates_02", ""],
	["box_profile_metal_sheet", "tint"], ["rusty_painted_metal", ""], ["metal_plate", ""], ["brushed_concrete", "tint"],
	["concrete_floor_02", ""], ["concrete_pavement", ""], ["cobblestone_pavement", ""], ["dark_rock", ""],
	["dark_rock_02", ""], ["asphalt_02", ""], ["worn_asphalt", ""], ["coast_sand_rocks_02", ""],
	["damp_sand", ""], ["aerial_grass_rock", ""], ["sparse_grass", ""], ["leafy_grass", ""],
]


func _init() -> void:
	var results: Array[Array] = []
	results.resize(LAYERS.size())
	var task := WorkerThreadPool.add_group_task(func(i: int) -> void: results[i] = _pack(i), LAYERS.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	for sheet in 2:
		var image := Image.create(SIZE * COLUMNS, SIZE * LAYERS.size() / COLUMNS, false, Image.FORMAT_RGB8)
		for i in LAYERS.size():
			image.blit_rect(results[i][sheet], Rect2i(0, 0, SIZE, SIZE), Vector2i(i % COLUMNS, i / COLUMNS) * SIZE)
		var out := "res://assets/city/%s.jpg" % ["colour", "surface"][sheet]
		assert(image.save_jpg(out, 0.88 if sheet == 0 else 0.93) == OK)
		print("wrote ", out)
	quit()


func _map(name: String, suffix: String) -> Image:
	var image := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/%s/%s_%s.jpg" % [name, name, suffix]))
	image.convert(Image.FORMAT_RGB8)
	image.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	return image


func _pack(i: int) -> Array:
	var name: String = LAYERS[i][0]
	var tint: bool = LAYERS[i][1] == "tint"
	var albedo := _map(name, "albedo")
	var colour := albedo.get_data()
	var normal := _map(name, "normal").get_data()
	var arm := _map(name, "arm").get_data()
	var tiny: Image = albedo.duplicate()
	tiny.resize(1, 1, Image.INTERPOLATE_LANCZOS)
	var mean := tiny.get_pixel(0, 0)
	for p in range(0, colour.size(), 3):
		var ao := 0.45 + 0.55 * arm[p] / 255.0
		for c in 3:
			var value := colour[p + c] * ao
			if tint:
				# Keep the stains and brightness pattern, drop most of the hue, and centre on light grey.
				value = lerpf(value / mean[c], (colour[p] / mean.r + colour[p + 1] / mean.g + colour[p + 2] / mean.b) / 3.0 * ao, 0.4) * 0.74
			colour[p + c] = clampi(int(value), 0, 255)
		normal[p + 2] = arm[p + 1]
	return [Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGB8, colour),
			Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGB8, normal)]
