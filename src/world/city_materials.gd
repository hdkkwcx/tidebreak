class_name CityMaterials
extends RefCounted
## The handful of materials the whole city shares, and the painted sign sheet.

const SHOP_NAMES := ["Brine & Copper", "Halloran Chandlery", "The Slate Kettle", "Mirelle Fabrics", "Ember Row Bakery", "Tidewrack Books",
	"Osk Lantern Co.", "Fennick's Grocers", "Lower Step Cafe", "Pumice Dental", "Corriveau Tailors", "Saltglass Studio",
	"North Swell Surf", "Quillon Post", "The Basalt Room", "Marrow & Thyme", "Vantry Hardware", "Greywater Laundry",
	"Isolde Florist", "Cinder Street Vinyl", "Pell Optical", "Harrow Cycles", "Anchorstone Bank", "Dovecote Rentals",
	"Kestrel Cabs", "Little Caldera", "Ravel Shoes", "Juniper Dispensary", "Sable Coffee", "Oriel Pianos",
	"Third Bell Noodles", "Maren Ferry Tickets", "Tamsin's Repairs", "The Cable House", "Lamplight Cinema", "Ferrow Steakhouse",
	"Undertow Tattoo", "Mosswell Garden", "Bright Haul Seafood", "Pilot's Rest", "Wick & Wax", "Copperline Motors",
	"Sundry Arcade", "Ostler Barbers", "Ashworks Fire House", "Penrose Antiques", "Hearthside Homes", "Gannet Deli",
	"Seamark Uniforms", "Vesper Jewellers", "Rook & Tern", "Tallow Lane Gym", "Plover Toys", "Ashfall Grill"]
## Places one can walk into that have their name from that list. No other house in either town bears it.
const NAMED: Dictionary[StringName, String] = {&"noodles": "Third Bell Noodles", &"arcade": "Sundry Arcade", &"barber": "Ostler Barbers",
	&"vesper": "Vesper Jewellers", &"penrose": "Penrose Antiques", &"dovecote": "Dovecote Rentals", &"laundry": "Greywater Laundry",
	&"cab_office": "Kestrel Cabs", &"fire_house": "Ashworks Fire House", &"car_dealer": "Copperline Motors",
	&"cinema": "Lamplight Cinema", &"vinyl": "Cinder Street Vinyl", &"books": "Tidewrack Books", &"basalt": "The Basalt Room"}
## Cells after the shop names, addressed as -1, -2 and so on.
const PLACE_NAMES := ["PORT MAREN CONSTABULARY", "ST. ELMO HOSPITAL", "TIDEBREAK BOATYARD", "COLDWELL MOTOR WORKS", "KEEL STREET ARMS", "MIRA VOSS CLOTHING",
	"FERRY TERMINAL", "STEPS CABLE CAR", "ASHWORKS GEOTHERMAL", "SUMMIT STATION"]
## The sheet holds signs in its upper two thirds and posters below.
const SHEET := Vector2i(2048, 3072)
const COLUMNS := 2
const ROWS := 32
const SIGNS_HIGH := 2048
const MOST_ROOMS := 8  # as many as building.gdshader holds
const POSTER := Vector2i(256, 341)

var building := ShaderMaterial.new()
var road := ShaderMaterial.new()
var terrain := ShaderMaterial.new()
var glass := ShaderMaterial.new()
var skyline := ShaderMaterial.new()
var sign := ShaderMaterial.new()
var leaves := ShaderMaterial.new()
var glow := ShaderMaterial.new()
var lantern := ShaderMaterial.new()
var water := ShaderMaterial.new()
var furniture := ShaderMaterial.new()
var rails := ShaderMaterial.new()  # tram rails
var clear := StandardMaterial3D.new()  # panes with a real room behind them

var _rooms: Array[Array] = []  # [middle, into the room, half its size]

var night := 0.0:
	set(value):
		night = value
		for material: ShaderMaterial in [road, glass, skyline, sign, glow, lantern, water]:
			material.set_shader_parameter("night", value)
		clear.albedo_color = Color(0.40, 0.49, 0.49, 0.09).lerp(Color(0.05, 0.07, 0.09, 0.09), value)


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
			[leaves, "leaves"], [furniture, "furniture"], [glow, "glow"], [lantern, "lantern"], [water, "water"]]:
		var material: ShaderMaterial = pair[0]
		material.shader = load("res://shaders/%s.gdshader" % pair[1])
	furniture.set_shader_parameter("noise_map", stains)
	rails.shader = load("res://shaders/tram_rail.gdshader")
	rails.render_priority = -1  # under skid marks and glass
	for material: ShaderMaterial in [building, road, terrain]:
		material.set_shader_parameter("colour_layers", load("res://assets/city/colour.jpg"))
		material.set_shader_parameter("surface_layers", load("res://assets/city/surface.jpg"))
		material.set_shader_parameter("noise_map", stains)
	water.set_shader_parameter("noise_map", stains)
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color = Color(0.40, 0.49, 0.49, 0.09)
	clear.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # glass this faint does not show its lamps, but each pixel paid for them
	clear.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaves.set_shader_parameter("sheet", load("res://assets/city/leaves.png"))


## Part of the sheet holding a sign, in texture coordinates.
static func sign_cell(index: int) -> Rect2:
	var i := index if index >= 0 else SHOP_NAMES.size() - 1 - index
	var size := Vector2(1.0 / COLUMNS, float(SIGNS_HIGH) / SHEET.y / ROWS)
	return Rect2(Vector2(i % COLUMNS, i / COLUMNS) * size, size).grow_individual(-0.001, -0.001, -0.001, -0.001)


static func poster_cell(index: int) -> Rect2:
	var i := posmod(index, Posters.COUNT)
	var size := Vector2(POSTER) / Vector2(SHEET)
	return Rect2(Vector2(i % 8 * size.x, float(SIGNS_HIGH) / SHEET.y + i / 8 * size.y), size).grow(-0.001)


## Paints the sign sheet once. Needs a renderer; the city still works without one.
## Rooms people can walk into, which rain must not wet. The shader only has space for the nearest.
func add_rooms(interiors: Dictionary) -> void:
	for place: StringName in interiors:
		_rooms.append([(interiors[place].bounds as Transform3D).origin, Projection((interiors[place].bounds as Transform3D).affine_inverse()), interiors[place].size * 0.5])
	show_rooms(Vector3.ZERO)


func show_rooms(near: Vector3) -> void:
	if _rooms.size() > MOST_ROOMS:
		_rooms.sort_custom(func(a: Array, b: Array) -> bool: return near.distance_squared_to(a[0]) < near.distance_squared_to(b[0]))
	var rooms: Array[Projection] = []
	var halves := PackedVector3Array()
	for room: Array in _rooms.slice(0, MOST_ROOMS):
		rooms.append(room[1])
		halves.append(room[2])
	building.set_shader_parameter("rooms", rooms)
	building.set_shader_parameter("room_half", halves)
	building.set_shader_parameter("room_count", rooms.size())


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
	var cell := Vector2(SHEET.x / COLUMNS, SIGNS_HIGH / ROWS)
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
	for i in Posters.COUNT:
		var sheet := Posters.new(i)
		sheet.position = Vector2(i % 8 * POSTER.x, SIGNS_HIGH + i / 8 * POSTER.y)
		port.add_child(sheet)
	host.add_child(port)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := port.get_texture().get_image()
	image.generate_mipmaps()
	sign.set_shader_parameter("sheet", ImageTexture.create_from_image(image))
	port.queue_free()
