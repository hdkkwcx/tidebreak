extends Node3D
## Small proving ground for movement and driving: tarmac, kerbs, ramps, walls and loose crates.

const TEXTURES := "res://assets/textures/%s/%s_%s.jpg"

var player: Player


static func surface(name: String, metres: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE / metres
	material.albedo_texture = load(TEXTURES % [name, name, "albedo"])
	material.normal_enabled = true
	material.normal_texture = load(TEXTURES % [name, name, "normal"])
	var arm: Texture2D = load(TEXTURES % [name, name, "arm"])
	material.ao_enabled = true
	material.ao_texture = arm
	material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	material.roughness_texture = arm
	material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	return material


func _ready() -> void:
	_light()
	var tarmac := surface("asphalt_02", 4.0)
	var paving := surface("concrete_pavement", 3.0)
	var plaster := surface("painted_plaster_wall", 3.0)
	var stone := surface("dark_rock", 5.0)
	_block(Vector3(0, -0.5, 0), Vector3(400, 1, 3000), tarmac)  # long enough for the road bike's top speed
	_block(Vector3(-12, 0.07, 0), Vector3(8, 0.14, 120), paving)
	for i in 6:
		_block(Vector3(-24, 5 + i % 3, -50 + i * 20), Vector3(14, 10 + (i % 3) * 2, 16), plaster if i % 2 else stone)
	_block(Vector3(14, 0.6, -40), Vector3(7, 0.4, 14), paving, Vector3(0.16, 0, 0))
	for i in 10:
		_crate(Vector3(6 + (i % 4) * 1.05, 0.5 + (i / 4) * 1.02, -18))
	var car := Car.new()
	car.position = Vector3(2.6, 0.25, -1.5)
	add_child(car)
	for kind: Array in [[&"dipper", Vector3(34, 0.1, -10)], [&"bustard", Vector3(62, 0.1, 14)]]:
		var craft := Car.create(kind[0])
		craft.position = kind[1]
		add_child(craft)
		GameAudio.equip(craft)
	_bikes(paving)
	player = Player.new()
	player.position = Vector3(0, 0.05, 2.5)
	add_child(player)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Both motorcycles on their stands, left of where she begins, and something to try them on: straight on a slalom, right of it a small
## ramp and a hill to ride up, over and down, left of the start the kerb that was there already.
func _bikes(paving: Material) -> void:
	for kind: Array in [[&"scooter", -2.4], [&"road_bike", -4.6]]:
		var bike := Car.create(kind[0])
		bike.position = Vector3(kind[1], 0.05, -1.5)
		add_child(bike)
		GameAudio.equip(bike)
	for i in 10:
		_post(Vector3(0, 0, -36 - i * 12))
	_block(Vector3(26, 0.1, -40), Vector3(5, 0.3, 8), paving, Vector3(0.12, 0, 0))
	for way: float in [1.0, -1.0]:
		_block(Vector3(44, 5.1, -108 + way * 30.6), Vector3(14, 0.8, 62), paving, Vector3(0.18 * way, 0, 0))


## Light, so a miss costs nothing.
func _post(at: Vector3) -> void:
	var body := RigidBody3D.new()
	body.mass = 1.5
	body.collision_layer = 1 << 3
	body.collision_mask = 0b1111
	body.position = at + Vector3.UP * 0.4
	var shape := CylinderShape3D.new()
	shape.radius = 0.13
	shape.height = 0.8
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.03
	cone.bottom_radius = 0.17
	cone.height = 0.8
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.85, 0.3, 0.06)
	paint.roughness = 0.6
	var mesh := MeshInstance3D.new()
	mesh.mesh = cone
	mesh.material_override = paint
	body.add_child(mesh)
	add_child(body)


func _light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, 128, 0)
	sun.light_color = Color(1.0, 0.9, 0.76)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 180.0
	add_child(sun)
	var sky_material := PhysicalSkyMaterial.new()
	sky_material.turbidity = 6.0
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.ssao_enabled = true
	environment.ssr_enabled = true
	environment.glow_enabled = true
	environment.glow_intensity = 0.35
	environment.fog_enabled = true
	environment.fog_density = 0.0009
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _block(at: Vector3, size: Vector3, material: Material, tilt := Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	body.position = at
	body.rotation = tilt
	_box(body, size, material)
	add_child(body)


func _crate(at: Vector3) -> void:
	var body := RigidBody3D.new()
	body.mass = 18.0
	body.position = at
	body.collision_layer = 1 << 3
	body.collision_mask = 0b1111
	_box(body, Vector3.ONE, surface("rusty_painted_metal", 1.5))
	add_child(body)


func _box(body: Node3D, size: Vector3, material: Material) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	var box := BoxMesh.new()
	box.size = size
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.material_override = material
	body.add_child(mesh)
