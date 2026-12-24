class_name CityMaterials
extends RefCounted
## The handful of materials the whole city shares, and the painted sign sheet.

const SHOP_NAMES := ["Brine & Copper", "Halloran Chandlery", "The Slate Kettle", "Mirelle Fabrics", "Ember Row Bakery", "Tidewrack Books",
	"Osk Lantern Co.", "Fennick's Grocers", "Lower Step Cafe", "Pumice Dental", "Corriveau Tailors", "Saltglass Studio",
	"North Swell Surf", "Quillon Post", "The Basalt Room", "Marrow & Thyme", "Vantry Hardware", "Greywater Laundry",
	"Isolde Florist", "Cinder Street Vinyl", "Pell Optical", "Harrow Cycles", "Anchorstone Bank", "Dovecote Rentals",
	"Kestrel Travel", "Little Caldera", "Ravel Shoes", "Juniper Dispensary", "Sable Coffee", "Oriel Pianos",
	"Third Bell Noodles", "Maren Ferry Tickets", "Tamsin's Repairs", "The Cable House", "Lamplight Cinema", "Ferrow Steakhouse",
	"Undertow Tattoo", "Mosswell Garden", "Bright Haul Seafood", "Pilot's Rest", "Wick & Wax", "Copperline Phones",
	"Sundry Arcade", "Ostler Barbers", "Fathom Insurance", "Penrose Antiques", "Hearthside Homes", "Gannet Deli",
	"Seamark Uniforms", "Vesper Jewellers", "Rook & Tern", "Tallow Lane Gym", "Plover Toys", "Ashfall Grill"]
## Cells after the shop names, addressed as -1, -2 and so on.
const PLACE_NAMES := ["PORT MAREN CONSTABULARY", "ST. ELMO HOSPITAL", "TIDEBREAK BOATYARD", "COLDWELL MOTOR WORKS", "KEEL STREET ARMS", "MIRA VOSS CLOTHING",
	"FERRY TERMINAL", "STEPS CABLE CAR", "ASHWORKS GEOTHERMAL", "SUMMIT STATION"]
const SHEET := Vector2i(2048, 2048)
const COLUMNS := 2
const ROWS := 32

var building := ShaderMaterial.new()
var road := ShaderMaterial.new()
var terrain := ShaderMaterial.new()
var glass := ShaderMaterial.new()
var skyline := ShaderMaterial.new()
var sign := ShaderMaterial.new()
var leaves := ShaderMaterial.new()
var glow := ShaderMaterial.new()
var water := ShaderMaterial.new()

var night := 0.0:
	set(value):
		night = value
		for material: ShaderMaterial in [road, glass, skyline, sign, glow, water]:
			material.set_shader_parameter("night", value)


func _init() -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.012
	noise.fractal_octaves = 5
	var stains := NoiseTexture2D.new()
	stains.width = 512
	stains.height = 512
	stains.seamless = true
	stains.generate_mipmaps = true
	stains.noise = noise
	for pair: Array in [[building, "building"], [road, "road"], [terrain, "terrain"], [glass, "glass"], [skyline, "skyline"], [sign, "sign"],
			[leaves, "leaves"], [glow, "glow"], [water, "water"]]:
		var material: ShaderMaterial = pair[0]
		material.shader = load("res://shaders/%s.gdshader" % pair[1])
	for material: ShaderMaterial in [building, road, terrain]:
		material.set_shader_parameter("colour_layers", load("res://assets/city/colour.jpg"))
		material.set_shader_parameter("surface_layers", load("res://assets/city/surface.jpg"))
		material.set_shader_parameter("noise_map", stains)
	water.set_shader_parameter("noise_map", stains)
	leaves.set_shader_parameter("sheet", load("res://assets/city/leaves.png"))


## Part of the sheet holding a sign, in texture coordinates.
static func sign_cell(index: int) -> Rect2:
	var i := index if index >= 0 else SHOP_NAMES.size() - 1 - index
	var size := Vector2(1.0 / COLUMNS, 1.0 / ROWS)
	return Rect2(Vector2(i % COLUMNS, i / COLUMNS) * size, size).grow_individual(-0.001, -0.001, -0.001, -0.001)


## Paints the sign sheet once. Needs a renderer; the city still works without one.
func paint_signs(host: Node) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var port := SubViewport.new()
	port.size = SHEET
	port.render_target_update_mode = SubViewport.UPDATE_ONCE
	port.disable_3d = true
	var grounds := [Color("1f3f42"), Color("e6ddc6"), Color("5b2a22"), Color("22303f"), Color("3d4a35"), Color("c9a45c"), Color("2a2a2c"), Color("8fb0ac")]
	var inks := [Color("ead9ac"), Color("24414a"), Color("f0dcc0"), Color("d9e4e4"), Color("ecdfb8"), Color("2c2016"), Color("e8b56a"), Color("1c2f33")]
	var names := SHOP_NAMES + PLACE_NAMES
	var cell := Vector2(SHEET.x / COLUMNS, SHEET.y / ROWS)
	for i in names.size():
		var panel := ColorRect.new()
		var style := i * 5 % grounds.size() if i < SHOP_NAMES.size() else 3
		panel.color = grounds[style]
		panel.position = Vector2(i % COLUMNS, i / COLUMNS) * cell
		panel.size = cell
		var label := Label.new()
		label.text = names[i] if i % 3 else (names[i] as String).to_upper()
		label.size = cell
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var font := SystemFont.new()
		font.font_names = [["Georgia", "Didot", "Serif"], ["Futura", "Avenir Next", "Sans-Serif"], ["Rockwell", "Georgia", "Serif"]][i % 3]
		font.font_weight = 700
		label.add_theme_font_override("font", font)
		label.add_theme_font_size_override("font_size", 44)
		label.add_theme_color_override("font_color", inks[style])
		panel.add_child(label)
		for y: float in [3.0, cell.y - 6.0]:
			var rule := ColorRect.new()
			rule.color = inks[style]
			rule.position = Vector2(6, y)
			rule.size = Vector2(cell.x - 12, 3)
			panel.add_child(rule)
		port.add_child(panel)
	host.add_child(port)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := port.get_texture().get_image()
	image.generate_mipmaps()
	sign.set_shader_parameter("sheet", ImageTexture.create_from_image(image))
	port.queue_free()
