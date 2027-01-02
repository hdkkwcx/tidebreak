extends Node3D
## Looks at one vehicle at a time.
## Single picture: godot --path . res://scenes/capture.tscn -- --scene=res://scenes/vehicle_showroom.tscn --car=saloon --view=front --out=captures/x.png
## Every picture: godot --path . res://scenes/vehicle_showroom.tscn -- --batch=captures/vehicles [--car=saloon] [--views=front,side]
## Interactive: open the scene, left and right change vehicle.

const IDS := ["hatch", "saloon", "coupe", "sports", "pickup", "van", "taxi", "patrol", "lorry", "farm_truck", "tourer", "ambulance", "fire_engine", "school_bus", "estate", "supercar", "rocket_truck", "field_car", "troop_lorry", "armoured_car", "box_van", "trail_car", "refuse_lorry", "delivery_cart", "city_bus", "tractor", "straddle_carrier", "forklift", "scooter", "road_bike", "dunlin", "trawler", "harbour_tug", "tram", "dipper", "bustard", "whinchat", "goosander"]
const VIEWS := {
	"front": [Vector3(-3.3, 1.25, -4.6), Vector3(0, 0.66, -0.3), 28.0],
	"side": [Vector3(-9.0, 1.15, 0.0), Vector3(0, 0.76, 0), 19.0],
	"rear": [Vector3(3.4, 1.7, 4.7), Vector3(0, 0.66, 0.3), 28.0],
	"nose": [Vector3(0.0, 1.0, -7.4), Vector3(0, 0.66, 0), 24.0],
	"tail": [Vector3(0.0, 1.0, 7.4), Vector3(0, 0.66, 0), 24.0],
	"face": [Vector3(-1.75, 0.95, -3.35), Vector3(-0.35, 0.6, -1.6), 40.0],
	"wheel": [Vector3(-2.3, 0.75, -2.5), Vector3(-0.8, 0.45, -1.3), 34.0],
	"above": [Vector3(-3.6, 4.4, -4.4), Vector3(0, 0.5, 0), 38.0],
	"cabin": [Vector3(-1.9, 1.5, -0.7), Vector3(0.1, 0.85, 0.2), 44.0],
	"rearlamp": [Vector3(1.9, 1.1, 3.5), Vector3(0.4, 0.75, 2.0), 36.0],
}

var camera := Camera3D.new()
var current := 0
var car: Car
var tram: TramModel  ## Shown instead of a car.
var options := {"car": "saloon", "view": "front", "batch": "", "views": "front,side,rear", "night": "0", "damage": "0", "paint": "", "lights": "0", "steer": "0", "wait": "40", "player": "0", "boom": "0", "slide": "0", "doors": "0", "gates": "0", "town": "", "burn": "0", "trailer": "0", "fold": "0"}
var _sun := DirectionalLight3D.new()


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=", true, 1)
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	_light()
	_floor()
	add_child(camera)
	camera.current = true
	show_car("saloon" if options.batch else options.car)
	look(options.view)
	if options.batch:
		_batch.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_left"):
		current = posmod(current + (1 if event.is_action_pressed("ui_right") else -1), IDS.size())
		show_car(IDS[current])


func show_car(id: String) -> void:
	if car:
		car.queue_free()
		car = null
	if tram:
		tram.queue_free()
		tram = null
	if options.night == "1":
		Car.hour = 22.0
	if id == "tram":
		tram = TramModel.create()
		tram.open_doors(float(options.doors))
		tram.light(options.lights == "1", options.night == "1")
		tram.show_destination("7  COURT HILL")
		add_child(tram)
		return
	car = Car.create(id)
	car.town = StringName(options.town)
	if options.paint:
		car.paint = Color(options.paint, 0.5)
	car.position = Vector3(0, 0.02, 0)
	add_child(car)
	if options.trailer == "1" and car is Tractor:  # with its trailer, folded by some degrees
		var box := Car.create(&"trailer") as Trailer
		box.paint = car.paint
		add_child(box)
		(car as Tractor).couple(box, true)
		(car as Tractor)._bring_along(deg_to_rad(float(options.fold)))
	car.steer = float(options.steer)
	car.model.open_gates(float(options.gates))
	car.model.lower_ramp(float(options.gates))
	car.model.slide_door(float(options.gates))
	if options.lights == "1":
		car.driver = self
		car.brake = 1.0
		car.throttle = 0.01
		car.beacons = true
		car.indicator = 2
	if options.player == "1":
		var ines := Player.new()
		car.add_child(ines)
		ines.enter_car(car)
		ines.set_physics_process(false)
		ines.rig.queue_free()
	if float(options.slide) > 0.0:  # arrives sideways with the handbrake on
		car.position.z = 14.0
		car.linear_velocity = Vector3(0, 0, -float(options.slide))
		car.angular_velocity.y = 1.2
		car.steer = -0.8
		car.handbrake = true
	if options.burn == "1":  # held still, or it would be out of the picture
		car.freeze = true
		car.burn = 1.0
	if options.boom == "1":
		car.damage.explode.call_deferred()
	if float(options.damage) > 0.0:
		_batter.call_deferred(float(options.damage))


## Front, flank and tail knocks of a given strength for looking at damage.
func _batter(strength: float) -> void:
	var reach: float = car.body_size.z * 0.5
	car.damage.hit(strength, car.to_global(Vector3(-0.45, 0.6, -reach)), car.global_basis * Vector3(0.2, 0, 1), null)
	car.damage.hit(strength, car.to_global(Vector3(-car.body_size.x * 0.5, 0.6, -0.2)), car.global_basis * Vector3(1, 0, 0), null)
	car.damage.hit(strength * 0.7, car.to_global(Vector3(0.6, 0.7, reach)), car.global_basis * Vector3(0, 0, -1), null)


func look(view: String) -> void:
	var v: Array = VIEWS.get(view, [])
	if v.is_empty():  # x_y_z_tx_ty_tz_fov
		var n := view.split_floats("_")
		v = [Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]), n[6]]
	var fit := 1.0
	if view in ["front", "side", "rear", "nose", "tail"]:
		var size := car.body_size if car else Vector3(2.4, 3.3, TramModel.LENGTH)
		fit = maxf(size.z / 4.7, size.y / 1.55)
	camera.fov = v[2]
	camera.look_at_from_position(v[0] * fit, v[1] * fit)
	# Keep the light over the viewer's shoulder so every side reads.
	var from: Vector3 = v[0]
	_sun.rotation_degrees = Vector3(-36, rad_to_deg(atan2(from.x, from.z)) + 42.0, 0)


func _batch() -> void:
	var folder := ProjectSettings.globalize_path("res://" + options.batch)
	DirAccess.make_dir_recursive_absolute(folder)
	var ids: Array = IDS if options.car == "all" else options.car.split(",")
	for id: String in ids:
		show_car(id)
		for view: String in options.views.split(","):
			look(view)
			for i in int(options.wait):
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [folder, id, view])
	print("saved to ", folder)
	get_tree().quit()


func _light() -> void:
	var night: bool = options.night == "1"
	_sun.rotation_degrees = Vector3(-38, -142, 0)
	_sun.light_color = Color(1.0, 0.93, 0.83)
	_sun.light_energy = 0.03 if night else 1.5
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 30.0
	add_child(_sun)
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.20, 0.36, 0.62)
	sky_material.sky_horizon_color = Color(0.74, 0.78, 0.82)
	sky_material.ground_horizon_color = Color(0.42, 0.42, 0.42)
	sky_material.ground_bottom_color = Color(0.16, 0.16, 0.16)
	sky_material.sky_energy_multiplier = 0.10 if night else 1.0
	sky_material.ground_energy_multiplier = 0.10 if night else 1.0
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 1.35
	environment.ssao_enabled = true
	environment.glow_enabled = true
	environment.glow_intensity = 0.35
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _floor() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.23, 0.23, 0.235)
	material.roughness = 0.9
	if ResourceLoader.exists("res://assets/textures/asphalt_02/asphalt_02_albedo.jpg"):
		material.albedo_color = Color(0.85, 0.85, 0.85)
		material.albedo_texture = load("res://assets/textures/asphalt_02/asphalt_02_albedo.jpg")
		material.normal_enabled = true
		material.normal_texture = load("res://assets/textures/asphalt_02/asphalt_02_normal.jpg")
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * 0.25
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(200, 1, 200)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	var box := BoxMesh.new()
	box.size = shape.size
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.material_override = material
	body.add_child(mesh)
	body.position.y = -0.5
	add_child(body)
