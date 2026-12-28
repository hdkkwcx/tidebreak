class_name Showcase
extends SubViewportContainer
## A lit turntable with its own small world, for showing clothes, weapons and cars in a shop.

const TURN := 0.35  # radians a second

var _view := SubViewport.new()
var _table := Node3D.new()
var _camera := Camera3D.new()
var _disc := MeshInstance3D.new()
var _ring := MeshInstance3D.new()
var _shown: Node3D


func _init() -> void:
	stretch = true
	mouse_filter = MOUSE_FILTER_IGNORE
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.transparent_bg = false
	add_child(_view)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.02, 0.055, 0.066)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.66, 0.72, 0.72)
	environment.ambient_light_energy = 0.75
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 1.5
	var world := WorldEnvironment.new()
	world.environment = environment
	_view.add_child(world)
	for light: Array in [[Vector3(-42, -38, 0), Color(1.0, 0.93, 0.82), 2.3, true], [Vector3(-18, 150, 0), Color(0.45, 0.85, 0.85), 0.8, false]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = light[0]
		lamp.light_color = light[1]
		lamp.light_energy = light[2]
		lamp.shadow_enabled = light[3]
		lamp.directional_shadow_max_distance = 16.0
		_view.add_child(lamp)
	_view.add_child(_disc)
	_disc.mesh = CylinderMesh.new()
	_disc.mesh.height = 0.06
	_disc.mesh.radial_segments = 96
	_disc.position.y = -0.031
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.035, 0.085, 0.095)
	paint.roughness = 0.85
	_disc.mesh.material = paint
	_view.add_child(_ring)
	_ring.mesh = TorusMesh.new()
	_ring.mesh.rings = 96
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = Color(0.2, 0.55, 0.52)
	_ring.mesh.material = lit
	_view.add_child(_table)
	_view.add_child(_camera)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		var stick := Input.get_axis("look_left", "look_right")
		_table.rotate_y((TURN if absf(stick) < 0.1 else stick * 2.4) * delta)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_table.rotate_y(event.relative.x * 0.01)


func clear() -> void:
	if _shown:
		_shown.queue_free()
		_shown = null


func _put(node: Node3D, facing: float, look_at_height: float, from: Vector3, fov: float, radius: float) -> void:
	var turned := _table.rotation.y if _shown and _shown.get_class() == node.get_class() and _shown.get_script() == node.get_script() else facing
	clear()
	_shown = node
	_table.add_child(node)
	_table.rotation.y = turned
	if radius > 0.0:
		_disc.mesh.top_radius = radius
		_disc.mesh.bottom_radius = radius
		_ring.mesh.inner_radius = radius * 0.996
		_ring.mesh.outer_radius = radius * 1.008
	_disc.visible = radius > 0.0
	_ring.visible = radius > 0.0
	_camera.fov = fov
	_camera.look_at_from_position(from, Vector3(0, look_at_height, 0))


func show_person(look: Dictionary) -> void:
	var person := CharacterModel.create(look)
	person.always_near = true
	_put(person, PI + 0.5, 0.84, Vector3(0, 1.45, 4.9), 28.0, 0.72)


func show_weapon(id: StringName) -> void:
	var weapon := MeshInstance3D.new()
	weapon.mesh = WeaponModel.mesh_of(id)
	var box := weapon.mesh.get_aabb()
	_put(weapon, PI * 0.5 + 0.3, 1.0, Vector3(0, 1.1, 0.5 + box.size.z * 1.5), 26.0, 0.0)
	weapon.position = Vector3(0, 1.0, 0) - box.get_center()


func show_vest() -> void:
	var look := CharacterModel.ines()
	look.outfit = {"tee": [Color("33363c")], "jeans": [Color("222c3b")], "trainers": [Color("33363c"), Color("c9c7c2")], "hivis": [Color("3b4438"), Color.BLACK, Color("4b5648")]}
	show_person(look)


func show_car(spec: CarSpec, paint: Color) -> void:
	var model := VehicleModel.new()
	model.build(spec.model, spec.wheel_positions)
	model.put(&"paint", paint)
	if spec.is_boat():
		_put(model, 0.7, 1.1, Vector3(0, 4.6, 15.5), 34.0, 4.7)
		return
	_put(model, 0.7, 0.62, Vector3(0, 2.6, 9.6), 32.0, 3.0)


## An aircraft as it is written down, from far enough off to have its blades in the picture.
func show_craft(spec: CarSpec, kept: Dictionary) -> void:
	var model := VehicleModel.new()
	model.build(spec.model, spec.wheel_positions)
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_begin = 0.0  # it is looked at from where a street would show the plain model
		part.visibility_range_end = 0.0
		part.visible = part.name != &"Far"
	model.put(&"paint", kept.paint)
	model.put(&"band", Livery.band(Livery.of(kept.get("fittings", {}))))
	Aircraft.dress(model, spec as AircraftSpec, kept.get("fittings", {}))
	# Turned about its middle, which is not where it is measured from.
	var box := AABB()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part.visible:
			box = box.merge(part.transform * part.get_aabb())
	var wide := maxf(box.size.z, box.size.x)
	_put(model, 0.7, box.size.y * 0.45, Vector3(0, 1.0 + wide * 0.42, wide * 1.75), 34.0, wide * 0.5)
	model.position.z = -box.get_center().z


func repaint(paint: Color, band := Color.TRANSPARENT) -> void:
	if _shown is VehicleModel:
		_shown.put(&"paint", paint)
		if band != Color.TRANSPARENT:
			_shown.put(&"band", band)
