extends Node3D
## Walks a camera round Port Maren and saves a picture at each stop, with the game's own sky but none of its people or cars.
## godot --path . res://scenes/city_tour.tscn -- --out=captures/tour --hour=11 --only=quay,steps
## Loose stops: --at=x,z,yaw,pitch,lift;... become at0, at1 and so on.

## Road by plan names, share of the way along it, side of the road, turn from the direction of travel, pitch, height of the eye.
const STOPS := {
	"quay": ["0:-58", "0:-32", 0.4, 1.0, -20.0, -4.0, 1.7],
	"quay_out": ["0:-32", "0:-8", 0.5, 1.0, 60.0, -4.0, 1.7],
	"boatyard": ["0:-86", "0:-58", 0.2, -1.0, 25.0, 0.0, 1.7],
	"haul": ["0:-112", "D1", 0.5, 1.0, 10.0, 0.0, 1.7],
	"docks": ["D1", "D2", 0.5, 1.0, 0.0, 0.0, 1.7],
	"steps": ["2:-34", "2:-10", 0.3, 1.0, -10.0, 4.0, 1.7],
	"steps_up": ["1:-20", "1:4", 0.55, 1.0, -70.0, 10.0, 1.7],
	"terrace": ["3:-22", "3:2", 0.4, -1.0, 12.0, 2.0, 1.7],
	"terrace_top": ["5:-44", "5:-16", 0.5, 1.0, 100.0, -12.0, 1.7],
	"climb": ["3:-22", "4:-12", 0.3, 1.0, 0.0, 6.0, 1.7],
	"square": ["2:58", "3:58", 0.5, 1.0, 70.0, 0.0, 1.7],
	"avenue": ["2:40", "3:40", 0.2, 1.0, 0.0, 8.0, 1.7],
	"shops": ["1:22", "1:40", 0.2, 1.0, 20.0, 0.0, 1.7],
	"towers": ["5:42", "5:62", 0.5, 1.0, 160.0, 0.0, 14.0],
	"wall": ["1:58", "1:78", 0.5, 1.0, 100.0, 5.0, 1.7],
	"ashworks": ["A3", "A5", 0.3, 1.0, -10.0, 4.0, 1.7],
	"ash_gate": ["D4", "A4", 0.5, 1.0, 10.0, 2.0, 1.7],
	"villas": ["V1", "V2", 0.5, 1.0, 10.0, 0.0, 1.7],
	"north_lane": ["V3", "V4", 0.4, 1.0, 40.0, -3.0, 1.7],
	"beach": ["N2", "N3", 0.5, -1.0, -40.0, -8.0, 1.7],
	"coast": ["N4", "N5", 0.5, 1.0, 10.0, -4.0, 1.7],
	"ridge": ["K2", "K1", 0.3, -1.0, 60.0, -10.0, 3.0],
}

var city := City.new()
var day := DayCycle.new()

var _camera := Camera3D.new()


func _ready() -> void:
	var options := {"out": "captures/tour", "hour": "11", "only": "", "at": "", "frames": "50"}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=", true, 1)
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	city.map = WorldMap.create(city.city_seed)
	day.hour = float(options.hour)
	day.hours_per_second = 0.0
	add_child(day)
	_camera.fov = 62.0
	_camera.near = 0.08
	_camera.far = 4000.0
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	_camera.make_current()
	city.night = day.night
	city.focus = _camera
	var stops := {}
	for name: String in STOPS:
		stops[name] = _stop(STOPS[name])
	stops["shore"] = _shore(Vector2(-60, -840), Vector2(0, -1), -65.0)
	stops["shore_back"] = _shore(Vector2(120, -830), Vector2(0, -1), 160.0)
	stops["skyline"] = Transform3D(Basis.from_euler(Vector3(0.02, deg_to_rad(-75), 0)), Vector3(-200, 6.0, 500))
	stops["skyline_zoom"] = Transform3D(Basis.from_euler(Vector3(0.05, deg_to_rad(-65), 0)), Vector3(60, 26.0, 480))
	stops["meadow"] = Transform3D(Basis.from_euler(Vector3(-0.3, 0.6, 0)), city.map.position_on_ground(100, -735) + Vector3.UP * 1.7)
	for place: StringName in city.map.places:
		stops["door_" + place] = _door(city.map.places[place], 8.5, 0.9)
	if "interiors" in city.map:
		for place: StringName in city.map.interiors:
			var inside: Dictionary = city.map.interiors[place]
			stops["in_" + place] = Transform3D(inside.door.basis, inside.door * Vector3(0.6, 1.7, 0.9)) * Transform3D(Basis(Vector3.UP, PI + 0.2), Vector3.ZERO)
			var bounds: Transform3D = inside.bounds
			stops["back_" + place] = Transform3D(bounds.basis, bounds * Vector3(inside.size.x * 0.3, 0, inside.size.z * 0.5 - 2.2)) * Transform3D(Basis(Vector3.UP, 0.35), Vector3.UP * (1.9 - inside.size.y * 0.5))
			var look: Transform3D = inside.counter
			stops["till_" + place] = Transform3D(look.basis, look * Vector3(0.6, 1.85, 2.4))
	var wanted: PackedStringArray = options.only.split(",", false)
	var loose := 0
	for text: String in options.at.split(";", false):
		var at := text.split_floats(",")
		wanted.append("at%d" % loose)
		loose += 1
		stops[wanted[-1]] = Transform3D(Basis.from_euler(Vector3(deg_to_rad(at[3]), deg_to_rad(at[2]), 0)), city.map.position_on_ground(at[0], at[1]) + Vector3.UP * at[4])
	_camera.global_transform = stops.values()[0]
	add_child(city)
	var folder := ProjectSettings.globalize_path("res://" + options.out)
	DirAccess.make_dir_recursive_absolute(folder)
	for name: String in stops:
		if not wanted.is_empty() and not wanted.has(name):
			continue
		_camera.global_transform = stops[name]
		city.load_around(_camera.global_position, City.LOAD_DISTANCE)
		var times: Array[float] = []
		for i in int(options.frames):
			var start := Time.get_ticks_usec()
			await get_tree().process_frame
			if i > int(options.frames) / 3:
				times.append((Time.get_ticks_usec() - start) / 1000.0)
		times.sort()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, name])
		print("%-22s median %.2f ms, draws %d, primitives %.2f M, at %s" % [name, times[times.size() / 2],
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000000.0, _camera.global_position.snapped(Vector3.ONE * 0.1)])
	get_tree().quit()


func _stop(how: Array) -> Transform3D:
	var r := city.map.road_between(how[0], how[1])
	var road := city.map.graph.roads[r]
	var along: float = how[2] if city.map.graph.junctions[road.a] == city.map.graph.junctions[city.map.names[how[0]]] else 1.0 - how[2]
	var edge := city.map.frontage(r, how[3], road.length * along)
	var travel := edge.basis.z.cross(Vector3.UP) * -float(how[3])
	if along != how[2]:
		travel = -travel
	var eye := edge.origin - edge.basis.z * 1.2 + Vector3.UP * float(how[6])
	var turn := Basis.looking_at(travel, Vector3.UP) * Basis.from_euler(Vector3(deg_to_rad(how[5]), deg_to_rad(how[4]), 0))
	return Transform3D(turn, eye)


## Walks from a point until the ground meets the sea, then turns the camera.
func _shore(from: Vector2, way: Vector2, yaw: float) -> Transform3D:
	while city.map.height(from.x, from.y) > 1.3:
		from += way
	return Transform3D(Basis.from_euler(Vector3(-0.12, deg_to_rad(yaw), 0)), city.map.position_on_ground(from.x, from.y) + Vector3.UP * 1.7)


## Stands in the road looking at a front door.
func _door(front: Transform3D, back: float, side: float) -> Transform3D:
	return Transform3D(front.basis * Basis(Vector3.UP, PI + side * 0.35), front * Vector3(-side * 3.0, 1.7, -back))
