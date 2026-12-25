class_name FacadeKit
extends RefCounted
## Wall bays with real depth, built once and stamped along facades. A bay is 3 m wide and 3.2 m tall with the wall face at z = 0,
## x to the right as seen from outside, y up and z outward. Each bay has one batch per material slot, so
## every building can colour its own.

enum Slot { WALL, TRIM, ACCENT, METAL, GLASS }

const W := 1.5
const H := 3.2

var bays: Dictionary[StringName, Array] = {}  # name -> Array[MeshBatch] by Slot

## The opening in each bay that can be seen or walked through, as x, y, width and height in the bay's own metres.
var holes: Dictionary[StringName, Rect2] = {}

var _slots: Array[MeshBatch]


func _init() -> void:
	_window(&"window", 0.62, 0.85, 2.5, 0.24, 1, true)
	_window(&"window_small", 0.42, 1.3, 2.3, 0.2, 0, true)
	_window(&"window_tall", 0.55, 0.3, 2.6, 0.22, 1, true)
	_window(&"window_wide", 1.2, 0.8, 2.65, 0.26, 2, true)
	_window(&"window_shutters", 0.55, 0.75, 2.5, 0.22, 1, true)
	for side: float in [-1.0, 1.0]:
		_box(Slot.ACCENT, Vector3(side * 0.83 - 0.26, 0.7, 0.0), Vector3(side * 0.83 + 0.26, 2.55, 0.05), 63 - 32)
		for slat in 7:
			_box(Slot.ACCENT, Vector3(side * 0.83 - 0.2, 0.84 + slat * 0.24, 0.05), Vector3(side * 0.83 + 0.2, 0.96 + slat * 0.24, 0.075), 4 + 8 + 16)
	_window(&"balcony", 0.6, 0.06, 2.45, 0.22, 1, false)
	_balcony(1.25, 1.05)
	_window(&"balcony_shutters", 0.6, 0.06, 2.45, 0.22, 1, false)
	for side: float in [-1.0, 1.0]:
		_box(Slot.ACCENT, Vector3(side * 0.9 - 0.27, 0.06, 0.0), Vector3(side * 0.9 + 0.27, 2.48, 0.05), 63 - 32)
	_balcony(1.3, 0.8)
	_curtain()
	_fins()
	_loggia()
	_glazed()
	_ribbon()
	_grid()
	_louvre()
	_lobby(&"lobby", false)
	_lobby(&"lobby_door", true)
	_shop()
	_door(&"door", 0.55, 2.35, 0.4)
	_door(&"door_double", 0.95, 2.6, 0.7)
	_roller()
	_window(&"clerestory", 1.3, 1.9, 2.85, 0.18, 3, true)
	_blank()
	# Ground floors with a real room behind them. The glass slot holds clear panes, and doorways stand open.
	_shop(&"shop_clear")
	_window(&"window_clear", 0.6, 0.85, 2.5, Interiors.WALL, 1, true)
	_entry()
	_gate()
	holes = {&"shop_clear": Rect2(-1.36, 0.0, 2.72, 2.75), &"window_clear": Rect2(-0.6, 0.85, 1.2, 1.65), &"entry": Rect2(-0.6, 0.0, 1.2, 2.75), &"gate": Rect2(-1.3, 0.0, 2.6, 2.42)}


func _start(name: StringName) -> void:
	_slots = []
	for slot in Slot.size():
		_slots.append(MeshBatch.new())
	bays[name] = _slots


func _quad(slot: Slot, a: Vector3, b: Vector3, c: Vector3, d: Vector3, shade := 1.0) -> void:
	_slots[slot].quad(a, b, c, d, Color.WHITE, Vector2(a.y, shade), Vector2(b.y, shade), Vector2(c.y, shade), Vector2(d.y, shade))


func _box(slot: Slot, low: Vector3, high: Vector3, faces := 63, shade := 1.0) -> void:
	_slots[slot].box(Transform3D.IDENTITY, low, high, Color.WHITE, faces, 0.0, shade)


## Wall with a rectangular opening and the sides of the opening running back to the given depth.
func _opening(x0: float, x1: float, y0: float, y1: float, depth: float, slot := Slot.WALL) -> void:
	var p := func(x: float, y: float, z := 0.0) -> Vector3: return Vector3(x, y, z)
	if y0 > 0.001:
		_quad(slot, p.call(-W, 0), p.call(W, 0), p.call(W, y0), p.call(-W, y0))
	_quad(slot, p.call(-W, y1), p.call(W, y1), p.call(W, H), p.call(-W, H))
	_quad(slot, p.call(-W, y0), p.call(x0, y0), p.call(x0, y1), p.call(-W, y1))
	_quad(slot, p.call(x1, y0), p.call(W, y0), p.call(W, y1), p.call(x1, y1))
	_quad(slot, p.call(x0, y0), p.call(x0, y0, -depth), p.call(x0, y1, -depth), p.call(x0, y1), 0.7)
	_quad(slot, p.call(x1, y0, -depth), p.call(x1, y0), p.call(x1, y1), p.call(x1, y1, -depth), 0.7)
	_quad(slot, p.call(x0, y1, -depth), p.call(x1, y1, -depth), p.call(x1, y1), p.call(x0, y1), 0.5)
	_quad(slot, p.call(x0, y0), p.call(x1, y0), p.call(x1, y0, -depth), p.call(x0, y0, -depth), 0.8)


## Pane with UV in metres from its lower left corner; the glass shader builds a room behind it.
func _pane(x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	_slots[Slot.GLASS].quad(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), Color.WHITE,
			Vector2(x0 + W, y0), Vector2(x1 + W, y0), Vector2(x1 + W, y1), Vector2(x0 + W, y1))


func _frame(x0: float, x1: float, y0: float, y1: float, z: float, bar: float, mullions: int, transom: float, slot := Slot.ACCENT) -> void:
	var front := z + 0.05
	_box(slot, Vector3(x0, y0, z), Vector3(x0 + bar, y1, front), 1 + 16)
	_box(slot, Vector3(x1 - bar, y0, z), Vector3(x1, y1, front), 2 + 16)
	_box(slot, Vector3(x0, y0, z), Vector3(x1, y0 + bar, front), 4 + 16)
	_box(slot, Vector3(x0, y1 - bar, z), Vector3(x1, y1, front), 8 + 16)
	for i in mullions:
		var x := lerpf(x0, x1, (i + 1.0) / (mullions + 1.0))
		_box(slot, Vector3(x - bar * 0.4, y0, z), Vector3(x + bar * 0.4, y1, front), 1 + 2 + 16)
	if transom > 0.0:
		var y := lerpf(y0, y1, transom)
		_box(slot, Vector3(x0, y - bar * 0.35, z), Vector3(x1, y + bar * 0.35, front), 4 + 8 + 16)


func _window(name: StringName, half: float, low: float, high: float, depth: float, mullions: int, sill: bool) -> void:
	_start(name)
	_opening(-half, half, low, high, depth)
	_pane(-half, half, low, high, -depth + 0.01)
	_frame(-half, half, low, high, -depth, 0.07, mullions, 0.68 if high - low > 1.2 else 0.0)
	if sill:
		_box(Slot.TRIM, Vector3(-half - 0.1, low - 0.1, -0.02), Vector3(half + 0.1, low, 0.1), 63 - 32)
	# Raised surround: two jambs and a head.
	_box(Slot.TRIM, Vector3(-half - 0.14, low, 0.0), Vector3(-half, high, 0.035), 1 + 2 + 16)
	_box(Slot.TRIM, Vector3(half, low, 0.0), Vector3(half + 0.14, high, 0.035), 1 + 2 + 16)
	_box(Slot.TRIM, Vector3(-half - 0.18, high, 0.0), Vector3(half + 0.18, high + 0.16, 0.07), 63 - 32)


func _balcony(half: float, out: float) -> void:
	_box(Slot.TRIM, Vector3(-half, -0.12, 0.0), Vector3(half, 0.04, out), 63 - 32)
	for side: float in [-1.0, 1.0]:
		_box(Slot.TRIM, Vector3(side * half * 0.7 - 0.06, -0.42, 0.0), Vector3(side * half * 0.7 + 0.06, -0.12, out * 0.55), 63 - 32 - 4)
	for y: float in [0.12, 1.0]:
		_box(Slot.METAL, Vector3(-half, y, out - 0.05), Vector3(half, y + 0.045, out - 0.01), 4 + 8 + 16 + 32)
		for side: float in [-1.0, 1.0]:
			_box(Slot.METAL, Vector3(side * (half - 0.02) - 0.02, y, 0.0), Vector3(side * (half - 0.02) + 0.02, y + 0.045, out), 1 + 2 + 4 + 8)
	var bars := int(half * 2.0 / 0.19)
	for i in bars + 1:
		var x := lerpf(-half + 0.02, half - 0.02, float(i) / bars)
		_box(Slot.METAL, Vector3(x - 0.012, 0.12, out - 0.04), Vector3(x + 0.012, 1.0, out - 0.016), 1 + 2 + 16)
	for i in 4:
		for side: float in [-1.0, 1.0]:
			var z := (i + 0.5) * out / 4.0
			_box(Slot.METAL, Vector3(side * (half - 0.02) - 0.012, 0.12, z - 0.012), Vector3(side * (half - 0.02) + 0.012, 1.0, z + 0.012), 1 + 2)


## Floor-to-floor glazing with a dark spandrel and projecting mullions.
func _curtain() -> void:
	_start(&"curtain")
	_quad(Slot.TRIM, Vector3(-W, 0, -0.04), Vector3(W, 0, -0.04), Vector3(W, 0.55, -0.04), Vector3(-W, 0.55, -0.04), 0.9)
	_pane(-W, W, 0.55, H, -0.08)
	_box(Slot.TRIM, Vector3(-W, 0.5, -0.08), Vector3(W, 0.58, 0.04), 4 + 8 + 16)
	for x: float in [-W, -0.5, 0.5]:
		_box(Slot.METAL, Vector3(x, 0, -0.08), Vector3(x + 0.07, H, 0.12), 1 + 2 + 16)


## Deep vertical stone fins with glass between.
func _fins() -> void:
	_start(&"fins")
	_quad(Slot.TRIM, Vector3(-W, 0, -0.3), Vector3(W, 0, -0.3), Vector3(W, 0.7, -0.3), Vector3(-W, 0.7, -0.3), 0.7)
	_pane(-W, W, 0.7, H, -0.42)
	_box(Slot.TRIM, Vector3(-W, 0.62, -0.42), Vector3(W, 0.72, -0.2), 4 + 8 + 16, 0.8)
	for x: float in [-W, 0.0]:
		_box(Slot.WALL, Vector3(x - 0.17, 0, -0.42), Vector3(x + 0.17, H, 0.12), 1 + 2 + 16)
	_box(Slot.METAL, Vector3(-0.8, 0.7, -0.42), Vector3(-0.74, H, -0.36), 1 + 2 + 16)
	_box(Slot.METAL, Vector3(0.74, 0.7, -0.42), Vector3(0.8, H, -0.36), 1 + 2 + 16)


## All glass, with hardly a frame: a dark strip hides each floor.
func _glazed() -> void:
	_start(&"glazed")
	_pane(-W, W, 0.3, H, -0.05)
	_quad(Slot.TRIM, Vector3(-W, 0, -0.03), Vector3(W, 0, -0.03), Vector3(W, 0.3, -0.03), Vector3(-W, 0.3, -0.03), 0.9)
	_box(Slot.METAL, Vector3(-W, 0.27, -0.05), Vector3(W, 0.33, 0.03), 4 + 8 + 16)
	for x: float in [-W, 0.0]:
		_box(Slot.METAL, Vector3(x - 0.03, 0, -0.05), Vector3(x + 0.03, H, 0.05), 1 + 2 + 16)


## Bands of window that run right round, between bands of wall.
func _ribbon() -> void:
	_start(&"ribbon")
	_quad(Slot.WALL, Vector3(-W, 0, 0), Vector3(W, 0, 0), Vector3(W, 1.0, 0), Vector3(-W, 1.0, 0))
	_quad(Slot.WALL, Vector3(-W, 2.75, 0), Vector3(W, 2.75, 0), Vector3(W, H, 0), Vector3(-W, H, 0))
	_quad(Slot.WALL, Vector3(-W, 2.75, -0.22), Vector3(W, 2.75, -0.22), Vector3(W, 2.75, 0), Vector3(-W, 2.75, 0), 0.5)
	_pane(-W, W, 1.0, 2.75, -0.2)
	_box(Slot.TRIM, Vector3(-W, 0.93, -0.22), Vector3(W, 1.02, 0.1), 4 + 8 + 16)
	for x: float in [-W, 0.0]:
		_box(Slot.METAL, Vector3(x - 0.04, 1.0, -0.2), Vector3(x + 0.04, 2.75, -0.12), 1 + 2 + 16)


## A deep square frame round every window, which throws its own shade.
func _grid() -> void:
	_start(&"grid")
	_opening(-1.26, 1.26, 0.26, 2.94, 0.6)
	_pane(-1.26, 1.26, 0.26, 2.94, -0.58)
	_box(Slot.METAL, Vector3(-0.04, 0.26, -0.58), Vector3(0.04, 2.94, -0.5), 1 + 2 + 16)
	_box(Slot.METAL, Vector3(-1.26, 0.9, -0.58), Vector3(1.26, 0.97, -0.5), 4 + 8 + 16)


## A floor of machines behind slats.
func _louvre() -> void:
	_start(&"louvre")
	_quad(Slot.METAL, Vector3(-W, 0, -0.25), Vector3(W, 0, -0.25), Vector3(W, H, -0.25), Vector3(-W, H, -0.25), 0.5)
	for i in 8:
		var y := 0.1 + i * 0.4
		_quad(Slot.METAL, Vector3(-W, y, 0.0), Vector3(W, y, 0.0), Vector3(W, y + 0.24, -0.2), Vector3(-W, y + 0.24, -0.2))
	_box(Slot.METAL, Vector3(-W - 0.05, 0, -0.2), Vector3(-W + 0.05, H, 0.04), 1 + 2 + 16)


## The tall ground floor of an office tower: panes from floor to ceiling, and a revolving door where people go in. Drawn for a floor
## about twice as high as the bay, so what a person measures by is half its height here.
func _lobby(name: StringName, door: bool) -> void:
	_start(name)
	_box(Slot.WALL, Vector3(-W, 2.9, -0.5), Vector3(W, H, 0.0), 8 + 16)
	_box(Slot.WALL, Vector3(-W, 0.0, -0.5), Vector3(-W + 0.16, 2.9, 0.0), 1 + 16)
	_box(Slot.WALL, Vector3(W - 0.16, 0.0, -0.5), Vector3(W, 2.9, 0.0), 2 + 16)
	_pane(-W, W, 0.0, 2.9, -0.45)
	_box(Slot.METAL, Vector3(-W, 1.32, -0.45), Vector3(W, 1.38, -0.34), 4 + 8 + 16)
	if not door:
		_box(Slot.TRIM, Vector3(-W, 0.0, -0.45), Vector3(W, 0.09, -0.3), 4 + 16)
		for x: float in [-0.48, 0.48]:
			_box(Slot.METAL, Vector3(x - 0.025, 0.0, -0.45), Vector3(x + 0.025, 2.9, -0.36), 1 + 2 + 16)
		return
	# A drum of dark metal and glass, with its leaves half turned.
	for x: float in [-0.98, 0.98]:
		_box(Slot.METAL, Vector3(x - 0.05, 0.0, -0.45), Vector3(x + 0.05, 1.32, -0.02), 63 - 8 - 32)
	_box(Slot.METAL, Vector3(-1.03, 1.12, -0.45), Vector3(1.03, 1.3, 0.04), 63 - 32)
	_quad(Slot.METAL, Vector3(-0.93, 0.0, -0.4), Vector3(0.93, 0.0, -0.4), Vector3(0.93, 1.12, -0.4), Vector3(-0.93, 1.12, -0.4), 0.35)
	for x: float in [-0.46, 0.0, 0.46]:
		_box(Slot.TRIM, Vector3(x - 0.02, 0.02, -0.4), Vector3(x + 0.02, 1.1, -0.34 + 0.2 * float(x == 0.0)), 1 + 2 + 16)
		_box(Slot.TRIM, Vector3(x - 0.2, 0.52, -0.36), Vector3(x + 0.2, 0.54, -0.33), 4 + 16)


## A balcony cut back into the building.
func _loggia() -> void:
	_start(&"loggia")
	var depth := 1.35
	_opening(-1.32, 1.32, 0.12, 2.85, depth)
	_box(Slot.TRIM, Vector3(-W, -0.06, 0.0), Vector3(W, 0.12, 0.08), 63 - 32)
	_pane(-1.32, 0.35, 0.14, 2.5, -depth + 0.02)
	_frame(-1.32, 0.35, 0.14, 2.5, -depth, 0.07, 1, 0.0)
	_quad(Slot.WALL, Vector3(0.35, 0.12, -depth), Vector3(1.32, 0.12, -depth), Vector3(1.32, 2.85, -depth), Vector3(0.35, 2.85, -depth), 0.55)
	_quad(Slot.WALL, Vector3(-1.32, 2.5, -depth), Vector3(0.35, 2.5, -depth), Vector3(0.35, 2.85, -depth), Vector3(-1.32, 2.85, -depth), 0.5)
	_box(Slot.WALL, Vector3(-1.32, 0.12, -0.14), Vector3(1.32, 0.62, -0.02), 4 + 16 + 32)
	_box(Slot.METAL, Vector3(-1.32, 1.02, -0.1), Vector3(1.32, 1.07, -0.05), 4 + 8 + 16 + 32)
	for i in 5:
		_box(Slot.METAL, Vector3(-1.2 + i * 0.6 - 0.015, 0.62, -0.09), Vector3(-1.2 + i * 0.6 + 0.015, 1.02, -0.06), 1 + 2 + 16 + 32)


func _shop(name := &"shop") -> void:
	_start(name)
	_opening(-1.36, 1.36, 0.0, 2.75, 0.32)
	_box(Slot.TRIM, Vector3(-1.36, 0.0, -0.32), Vector3(1.36, 0.42, -0.1), 4 + 16)
	_pane(-1.36, 1.36, 0.42, 2.75, -0.26)
	_frame(-1.36, 1.36, 0.42, 2.75, -0.27, 0.08, 1, 0.78)


func _door(name: StringName, half: float, high: float, depth: float) -> void:
	_start(name)
	_opening(-half - 0.1, half + 0.1, 0.0, high + 0.45, depth)
	_pane(-half, half, high + 0.08, high + 0.45, -depth + 0.01)
	_box(Slot.TRIM, Vector3(-half - 0.1, high, -depth), Vector3(half + 0.1, high + 0.08, -depth + 0.08), 4 + 8 + 16)
	var leaves := 2 if half > 0.8 else 1
	for leaf in leaves:
		var x0 := lerpf(-half - 0.1, half + 0.1, float(leaf) / leaves)
		var x1 := lerpf(-half - 0.1, half + 0.1, (leaf + 1.0) / leaves)
		_quad(Slot.ACCENT, Vector3(x0, 0, -depth + 0.02), Vector3(x1, 0, -depth + 0.02), Vector3(x1, high, -depth + 0.02), Vector3(x0, high, -depth + 0.02), 0.85)
		for panel: Vector2 in [Vector2(0.2, 0.95), Vector2(1.12, high - 0.2)]:
			_box(Slot.ACCENT, Vector3(x0 + 0.16, panel.x, -depth + 0.02), Vector3(x1 - 0.16, panel.y, -depth + 0.05), 63 - 32)
		_box(Slot.METAL, Vector3(x1 - 0.14, 1.0, -depth + 0.02), Vector3(x1 - 0.09, 1.16, -depth + 0.1), 63 - 32)
	_box(Slot.TRIM, Vector3(-half - 0.26, 0, 0), Vector3(-half - 0.1, high + 0.45, 0.06), 1 + 2 + 16)
	_box(Slot.TRIM, Vector3(half + 0.1, 0, 0), Vector3(half + 0.26, high + 0.45, 0.06), 1 + 2 + 16)
	_box(Slot.TRIM, Vector3(-half - 0.34, high + 0.45, 0), Vector3(half + 0.34, high + 0.62, 0.22), 63 - 32)
	_box(Slot.TRIM, Vector3(-half - 0.3, -0.02, 0), Vector3(half + 0.3, 0.05, 0.3), 63 - 32 - 8)


## An open doorway with a glazed light above. The leaf is folded back inside.
func _entry() -> void:
	_start(&"entry")
	var depth := Interiors.WALL
	_opening(-0.6, 0.6, 0.0, 2.75, depth)
	_pane(-0.6, 0.6, 2.3, 2.75, -depth * 0.5)
	_box(Slot.ACCENT, Vector3(-0.6, 2.2, -depth), Vector3(0.6, 2.3, 0.0), 8 + 4 + 16 + 32)
	for side: float in [-1.0, 1.0]:
		_box(Slot.TRIM, Vector3(side * 0.68 - 0.08, 0.0, 0.0), Vector3(side * 0.68 + 0.08, 2.75, 0.05), 1 + 2 + 16)
		_box(Slot.ACCENT, Vector3(side * 0.58 - 0.025, 0.0, -depth), Vector3(side * 0.58 + 0.025, 2.3, -depth + 0.07), 1 + 2 + 16 + 32)


## A vehicle doorway with its shutter rolled up into a drum.
func _gate() -> void:
	_start(&"gate")
	_opening(-1.3, 1.3, 0.0, 2.42, Interiors.WALL)
	for side: float in [-1.0, 1.0]:
		_box(Slot.METAL, Vector3(side * 1.36 - 0.06, 0, 0), Vector3(side * 1.36 + 0.06, 2.5, 0.07), 1 + 2 + 16)
	_box(Slot.METAL, Vector3(-1.44, 2.42, 0), Vector3(1.44, 2.56, 0.16), 63 - 32)
	for i in 3:
		_box(Slot.ACCENT, Vector3(-1.3, 2.42 - i * 0.07, -0.2), Vector3(1.3, 2.48 - i * 0.07, -0.14), 63)


func _roller() -> void:
	_start(&"roller")
	_opening(-1.36, 1.36, 0.0, 2.85, 0.28)
	for i in 15:
		var y := i * 0.19
		_quad(Slot.ACCENT, Vector3(-1.36, y, -0.28), Vector3(1.36, y, -0.28), Vector3(1.36, y + 0.15, -0.22), Vector3(-1.36, y + 0.15, -0.22), 0.9)
		_quad(Slot.ACCENT, Vector3(-1.36, y + 0.15, -0.22), Vector3(1.36, y + 0.15, -0.22), Vector3(1.36, y + 0.19, -0.28), Vector3(-1.36, y + 0.19, -0.28), 0.6)
	for side: float in [-1.0, 1.0]:
		_box(Slot.METAL, Vector3(side * 1.42 - 0.06, 0, 0), Vector3(side * 1.42 + 0.06, 2.95, 0.07), 1 + 2 + 16)
	_box(Slot.METAL, Vector3(-1.48, 2.85, 0), Vector3(1.48, 3.0, 0.16), 63 - 32)


func _blank() -> void:
	_start(&"blank")
	_quad(Slot.WALL, Vector3(-W, 0, 0), Vector3(W, 0, 0), Vector3(W, H, 0), Vector3(-W, H, 0))
