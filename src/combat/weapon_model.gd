class_name WeaponModel
extends Node3D
## The weapon in a character's hand, built from simple solids. Origin at the grip, barrel along -Z, +Y up.

const STEEL := Color(0.1, 0.11, 0.125)
const DARK := Color(0.045, 0.047, 0.052)
const WOOD := Color(0.24, 0.12, 0.055)
const BRASS := Color(0.6, 0.42, 0.18)
const CHROME := Color(0.5, 0.52, 0.54)

## Each part: centre, size, colour, and for round parts a true at the end. Round parts run along Z.
const PARTS := {
	&"wrench": [
		[Vector3(0, 0, -0.11), Vector3(0.022, 0.03, 0.34), CHROME],
		[Vector3(0, 0, 0.02), Vector3(0.03, 0.036, 0.13), Color(0.5, 0.06, 0.04)],
		[Vector3(0, 0.012, -0.3), Vector3(0.03, 0.085, 0.05), CHROME],
		[Vector3(0, 0.045, -0.335), Vector3(0.028, 0.024, 0.05), CHROME],
		[Vector3(0, -0.02, -0.335), Vector3(0.028, 0.024, 0.05), CHROME],
	],
	&"pistol": [
		[Vector3(0, -0.012, 0.004), Vector3(0.028, 0.105, 0.046), DARK],
		[Vector3(0, 0.054, -0.055), Vector3(0.027, 0.034, 0.185), STEEL],
		[Vector3(0, 0.033, -0.06), Vector3(0.024, 0.018, 0.16), DARK],
		[Vector3(0, 0.054, -0.15), Vector3(0.013, 0.013, 0.012), DARK, true],
		[Vector3(0, 0.012, -0.045), Vector3(0.008, 0.006, 0.05), DARK],
		[Vector3(0, 0.074, 0.025), Vector3(0.016, 0.008, 0.008), DARK],
		[Vector3(0, 0.074, -0.138), Vector3(0.005, 0.008, 0.008), BRASS],
	],
	&"shotgun": [
		[Vector3(0, -0.015, 0.01), Vector3(0.034, 0.09, 0.05), WOOD],
		[Vector3(0, 0.0, 0.17), Vector3(0.036, 0.085, 0.28), WOOD],
		[Vector3(0, 0.05, -0.08), Vector3(0.042, 0.062, 0.22), STEEL],
		[Vector3(0, 0.066, -0.42), Vector3(0.024, 0.024, 0.5), STEEL, true],
		[Vector3(0, 0.036, -0.36), Vector3(0.026, 0.026, 0.38), DARK, true],
		[Vector3(0, 0.036, -0.34), Vector3(0.044, 0.044, 0.15), WOOD, true],
		[Vector3(0, 0.083, -0.65), Vector3(0.006, 0.01, 0.01), BRASS],
	],
	&"smg": [
		[Vector3(0, -0.012, 0.004), Vector3(0.03, 0.1, 0.044), DARK],
		[Vector3(0, 0.055, -0.08), Vector3(0.042, 0.06, 0.27), STEEL],
		[Vector3(0, -0.045, -0.115), Vector3(0.024, 0.16, 0.036), DARK],
		[Vector3(0, 0.055, -0.25), Vector3(0.022, 0.022, 0.09), DARK, true],
		[Vector3(0, 0.092, -0.08), Vector3(0.016, 0.014, 0.18), DARK],
		[Vector3(0, 0.06, 0.13), Vector3(0.012, 0.012, 0.17), DARK],
		[Vector3(0, 0.03, 0.215), Vector3(0.026, 0.09, 0.014), DARK],
	],
	&"rifle": [
		[Vector3(0, -0.012, 0.006), Vector3(0.032, 0.1, 0.046), DARK],
		[Vector3(0, 0.055, -0.09), Vector3(0.044, 0.068, 0.27), STEEL],
		[Vector3(0, 0.058, -0.32), Vector3(0.046, 0.05, 0.22), WOOD],
		[Vector3(0, 0.062, -0.5), Vector3(0.018, 0.018, 0.2), DARK, true],
		[Vector3(0, 0.062, -0.61), Vector3(0.026, 0.026, 0.05), DARK, true],
		[Vector3(0, -0.04, -0.13), Vector3(0.026, 0.15, 0.06), DARK],
		[Vector3(0, 0.03, 0.17), Vector3(0.036, 0.085, 0.24), WOOD],
		[Vector3(0, 0.107, -0.09), Vector3(0.02, 0.026, 0.11), DARK],
		[Vector3(0, 0.098, -0.42), Vector3(0.006, 0.03, 0.01), DARK],
	],
}
const MUZZLES := {
	&"pistol": Vector3(0, 0.054, -0.16), &"shotgun": Vector3(0, 0.066, -0.68),
	&"smg": Vector3(0, 0.055, -0.3), &"rifle": Vector3(0, 0.062, -0.64),
}

static var _meshes: Dictionary[StringName, ArrayMesh] = {}

var id := &""


## Puts a weapon in someone's hand, replacing whatever was there. Fists leave it empty.
static func give(person: CharacterModel, weapon: StringName) -> WeaponModel:
	var hand := person.hand_attachment()
	for old in hand.get_children():
		if old is WeaponModel:
			hand.remove_child(old)
			old.queue_free()
	if not PARTS.has(weapon):
		return null
	var model := WeaponModel.new()
	model.id = weapon
	hand.add_child(model)
	return model


func _ready() -> void:
	var shown := MeshInstance3D.new()
	shown.mesh = mesh_of(id)
	shown.visibility_range_end = 70.0
	add_child(shown)


func muzzle() -> Vector3:
	return global_transform * (MUZZLES.get(id, Vector3.ZERO) as Vector3)


static func mesh_of(weapon: StringName) -> ArrayMesh:
	if _meshes.has(weapon):
		return _meshes[weapon]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in PARTS[weapon]:
		if part.size() > 3:
			_add_tube(tool, part[0], part[1], part[2])
		else:
			_add_block(tool, part[0], part[1], part[2])
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.metallic = 0.55
	material.roughness = 0.42
	tool.set_material(material)
	_meshes[weapon] = tool.commit()
	return _meshes[weapon]


## A box whose long edges are bevelled, so they catch the light.
static func _add_block(tool: SurfaceTool, at: Vector3, size: Vector3, colour: Color) -> void:
	var cut := minf(size.x, size.y) * 0.18
	var x := size.x * 0.5
	var y := size.y * 0.5
	_add_prism(tool, at, size.z * 0.5, colour, PackedVector2Array([
		Vector2(x, -y + cut), Vector2(x, y - cut), Vector2(x - cut, y), Vector2(-x + cut, y),
		Vector2(-x, y - cut), Vector2(-x, -y + cut), Vector2(-x + cut, -y), Vector2(x - cut, -y)]))


static func _add_tube(tool: SurfaceTool, at: Vector3, size: Vector3, colour: Color) -> void:
	var ring := PackedVector2Array()
	for i in 14:
		ring.append(Vector2.from_angle(TAU * i / 14.0) * Vector2(size.x, size.y) * 0.5)
	_add_prism(tool, at, size.z * 0.5, colour, ring)


## Extrudes an anticlockwise outline along Z.
static func _add_prism(tool: SurfaceTool, at: Vector3, half: float, colour: Color, ring: PackedVector2Array) -> void:
	tool.set_color(colour)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var out := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
		var corners := [Vector3(a.x, a.y, half), Vector3(b.x, b.y, half), Vector3(b.x, b.y, -half), Vector3(a.x, a.y, -half)]
		tool.set_normal(out)
		for k: int in [0, 2, 1, 0, 3, 2]:
			tool.add_vertex(at + corners[k])
		for end: float in [half, -half]:
			tool.set_normal(Vector3(0, 0, signf(end)))
			var near := Vector3(a.x, a.y, end) if end < 0.0 else Vector3(b.x, b.y, end)
			var far := Vector3(b.x, b.y, end) if end < 0.0 else Vector3(a.x, a.y, end)
			tool.add_vertex(at + Vector3(0, 0, end))
			tool.add_vertex(at + near)
			tool.add_vertex(at + far)
