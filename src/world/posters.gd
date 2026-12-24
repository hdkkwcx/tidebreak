class_name Posters
extends Control
## Draws one bill or notice for the walls of Port Maren into the sign sheet. All of it is invented for this city.

const COUNT := 16
const W := 256.0
const H := 341.0

## Headline, second line, small print, ground, ink, accent.
const BILLS := [
	["REGATTA", "all hands, all hulls", "East jetty, first Sunday", "e9dcc0", "1f3f42", "c1553a"],
	["LOW TIDE JAZZ", "The Copper Gulls", "Every Friday until late", "20303a", "ecd9a8", "d9853b"],
	["LOST CAT", "answers to Rivet", "Ask at the net loft", "f2efe4", "2a2a2c", "7a7a78"],
	["RIDE THE LINE", "Steps to Summit", "Cable car, nine minutes", "3f7f7c", "f3e7c9", "e2a03f"],
	["SAVE THE SLIP", "Harbour is not for sale", "Meeting at the boatyard", "b5432f", "f6ecd6", "1e1c1a"],
	["CINDER CUP", "Hill climb, three laps", "Ashworks road, spring", "e0b04c", "22242a", "a63a28"],
	["STEADY HANDS", "Range nights", "Members and guests", "d8d2bf", "33402f", "8a3324"],
	["MIND THE STEAM", "Vents open without warning", "Ashworks Geothermal", "e8c23c", "1b1b1b", "1b1b1b"],
	["NORTH SWELL", "Boards and black sand", "Lessons for the brave", "24506b", "eef2ea", "e9a24a"],
	["THE LONG COAT", "Autumn is a colour", "Mira Voss", "c9b9a0", "3a2a2a", "7d2f2b"],
	["NIGHT MARKET", "Eat standing up", "Exchange Square", "2c1f33", "f0c777", "d95f43"],
	["TIDES", "High 04:12   Low 10:25", "Harbour office", "f1f0e8", "1f3f55", "4f8f99"],
	["VOTE ODELL", "A harbour that works", "Paid for in small coins", "f0ead8", "2b3f6b", "c4483a"],
	["FRESH ICE", "Crushed or block", "Ask for Bram", "bcdce0", "12384a", "ffffff"],
	["SMALL ENGINES", "Mended while you wait", "Tamsin's, back stairs", "e3d9c6", "4a2f20", "c8762f"],
	["LANTERN WALK", "Bring your own light", "Longest night, the Steps", "17243a", "f7d98c", "f7d98c"],
]

var _bill: Array
var _index: int


func _init(index: int) -> void:
	_index = index
	_bill = BILLS[index]
	size = Vector2(W, H)
	clip_contents = true


func _draw() -> void:
	var ground := Color(_bill[3] as String)
	var ink := Color(_bill[4] as String)
	var accent := Color(_bill[5] as String)
	draw_rect(Rect2(0, 0, W, H), ground)
	_picture(ground, ink, accent)
	var font := SystemFont.new()
	font.font_names = [["Futura", "Avenir Next", "Sans-Serif"], ["Georgia", "Didot", "Serif"], ["Rockwell", "Georgia", "Serif"]][_index % 3]
	font.font_weight = 700
	_line(font, _bill[0], 250.0, 40, ink)
	_line(font, _bill[1], 282.0, 21, ink)
	_line(font, _bill[2], 316.0, 16, accent if accent.get_luminance() - ground.get_luminance() > 0.35 or ground.get_luminance() - accent.get_luminance() > 0.35 else ink)
	draw_rect(Rect2(6, 6, W - 12, H - 12), ink, false, 3.0)


func _line(font: Font, text: String, y: float, largest: int, colour: Color) -> void:
	var size_now := largest
	while size_now > 9 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_now).x > W - 28.0:
		size_now -= 1
	draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, W, size_now, colour)


## A simple cut-paper picture in the space above the words, 256 by 205.
func _picture(ground: Color, ink: Color, accent: Color) -> void:
	var middle := Vector2(W * 0.5, 112.0)
	match _index:
		0, 8:  # sails, or a breaking wave
			for i in 5:
				draw_colored_polygon(PackedVector2Array([Vector2(0, 170 + i * 7), Vector2(80, 158 + i * 7), Vector2(170, 174 + i * 7), Vector2(W, 160 + i * 7), Vector2(W, 212), Vector2(0, 212)]), ink.lerp(ground, 0.7 - i * 0.14))
			for i in 3:
				var x := 62.0 + i * 66.0
				var tall := 118.0 - 18.0 * absf(i - 1)
				draw_colored_polygon(PackedVector2Array([Vector2(x, 166 - tall), Vector2(x, 160), Vector2(x + 44, 160)]), accent if i == 1 else ink)
				draw_colored_polygon(PackedVector2Array([Vector2(x - 5, 180 - tall), Vector2(x - 5, 160), Vector2(x - 26, 160)]), ink.lerp(ground, 0.35))
		1:  # a horn made of rings
			for i in 9:
				draw_arc(middle, 14.0 + i * 9.0, -0.9 - i * 0.12, 2.4 + i * 0.1, 40, accent if i % 3 == 0 else ink.lerp(ground, i * 0.08), 5.0)
			draw_circle(middle, 12.0, ink)
		2:  # the cat
			draw_circle(middle + Vector2(0, 14), 52.0, ink)
			for side: float in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([middle + Vector2(side * 50, -4), middle + Vector2(side * 44, -62), middle + Vector2(side * 8, -34)]), ink)
				draw_circle(middle + Vector2(side * 20, 8), 9.0, Color("d9b648"))
				draw_circle(middle + Vector2(side * 20, 8), 3.5, ink)
				for w in 3:
					draw_line(middle + Vector2(side * 12, 30), middle + Vector2(side * 74, 20 + w * 12), ground.darkened(0.3), 1.5)
			draw_circle(middle + Vector2(0, 26), 4.0, accent)
		3, 15:  # a cabin on its cable, or a string of lanterns
			for i in 4:
				draw_colored_polygon(PackedVector2Array([Vector2(0, 205), Vector2(0, 150 - i * 6 + i * 16), Vector2(70 + i * 22, 78 + i * 24), Vector2(W, 160 + i * 9), Vector2(W, 205)]), ink.lerp(ground, 0.8 - i * 0.18))
			draw_line(Vector2(0, 120), Vector2(W, 30), ink, 2.0)
			for i in (1 if _index == 3 else 5):
				var at := Vector2(150, 67) if _index == 3 else Vector2(24 + i * 52, 111 - i * 18)
				draw_line(at, at + Vector2(0, 16), ink, 2.0)
				if _index == 3:
					draw_rect(Rect2(at + Vector2(-22, 16), Vector2(44, 34)), accent)
					draw_rect(Rect2(at + Vector2(-17, 21), Vector2(34, 13)), ground.lightened(0.5))
				else:
					draw_circle(at + Vector2(0, 28), 15.0, accent.lerp(ground, 0.75))
					draw_circle(at + Vector2(0, 28), 9.0, accent)
		4:  # a raised spanner
			draw_set_transform(middle, 0.5)
			draw_rect(Rect2(-11, -50, 22, 130), ink)
			draw_circle(Vector2(0, -60), 32.0, ink)
			draw_rect(Rect2(-11, -100, 22, 46), ground)
			draw_set_transform(Vector2.ZERO)
		5, 14:  # a gear or a tyre
			for i in 12:
				draw_set_transform(middle, TAU * i / 12.0)
				draw_rect(Rect2(-9, -84, 18, 24), ink)
			draw_set_transform(Vector2.ZERO)
			draw_circle(middle, 68.0, ink)
			draw_circle(middle, 42.0, ground)
			draw_circle(middle, 24.0, accent)
		6:  # a target
			for i in 6:
				draw_circle(middle, 84.0 - i * 14.0, ink if i % 2 == 0 else ground)
			draw_circle(middle, 9.0, accent)
		7:  # hazard bands and a plume
			for i in 9:
				draw_colored_polygon(PackedVector2Array([Vector2(i * 34 - 20, 24), Vector2(i * 34 - 3, 24), Vector2(i * 34 - 23, 48), Vector2(i * 34 - 40, 48)]), ink)
			for i in 6:
				draw_circle(Vector2(128 + sin(i * 1.7) * 14, 186 - i * 22), 12.0 + i * 5.0, ink if i % 2 == 0 else ink.lerp(ground, 0.4))
		9:  # a long coat
			draw_colored_polygon(PackedVector2Array([Vector2(100, 42), Vector2(156, 42), Vector2(182, 200), Vector2(74, 200)]), accent)
			draw_colored_polygon(PackedVector2Array([Vector2(118, 42), Vector2(138, 42), Vector2(128, 96)]), ground)
			draw_line(Vector2(128, 96), Vector2(128, 200), ink, 3.0)
			for i in 4:
				draw_circle(Vector2(120, 112 + i * 20), 3.0, ink)
		10:  # bowls and steam
			for i in 3:
				var at := Vector2(52 + i * 76, 150)
				draw_arc(at, 30.0, 0.0, PI, 24, ink, 6.0)
				draw_line(at + Vector2(-34, 0), at + Vector2(34, 0), accent, 6.0)
				for s in 3:
					draw_arc(at + Vector2(-14 + s * 14, -34), 12.0, -1.2, 1.2, 10, ink.lerp(ground, 0.4), 3.0)
		11:  # tide curve
			var line := PackedVector2Array()
			for x in range(16, 241, 4):
				line.append(Vector2(x, 112 - sin(x * 0.045) * 58.0))
			draw_polyline(line, accent, 6.0)
			for i in 8:
				draw_line(Vector2(16, 42 + i * 20), Vector2(240, 42 + i * 20), ink.lerp(ground, 0.7), 1.0)
		12:  # a face in profile, never quite honest
			draw_circle(middle + Vector2(0, -6), 50.0, accent)
			draw_colored_polygon(PackedVector2Array([Vector2(52, 205), Vector2(78, 160), Vector2(178, 160), Vector2(204, 205)]), ink)
			draw_circle(middle + Vector2(-18, -16), 5.0, ground)
			draw_circle(middle + Vector2(18, -16), 5.0, ground)
			draw_arc(middle + Vector2(0, 0), 26.0, 0.3, PI - 0.3, 20, ground, 5.0)
		13:  # stacked ice
			for i in 6:
				var at := Vector2(58 + (i % 3) * 48 + (i / 3) * 22, 140 - (i / 3) * 50)
				draw_rect(Rect2(at, Vector2(42, 42)), accent.lerp(ink, 0.12 * (i % 3)))
				draw_line(at + Vector2(6, 34), at + Vector2(6, 8), ink.lerp(ground, 0.5), 3.0)
