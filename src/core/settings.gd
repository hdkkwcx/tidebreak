class_name Settings
extends RefCounted
## Player settings, stored apart from the save game.

const PATH := "user://settings.cfg"
const QUALITY: Array[String] = ["Low", "Medium", "High", "Ultra"]

var quality := 2
var fullscreen := false
var volume := 0.8
var look_speed := 1.0
var invert_look := false
## Level of each audio bus under `volume`, 0 to 1.
var music := 1.0
var effects := 1.0
var ambience := 1.0
var interface := 1.0
var subtitles := 1  # small, medium, large
var shake := true


## Where a new player starts. High was measured on an Apple M6; what is inside a PC is anybody's guess.
static func first_quality(system: String) -> int:
	return 1 if system == "Windows" else 2


static func restore(path := PATH) -> Settings:
	var settings := Settings.new()
	settings.quality = first_quality(OS.get_name())
	var file := ConfigFile.new()
	if file.load(path) == OK:
		settings.quality = clampi(int(file.get_value("video", "quality", settings.quality)), 0, QUALITY.size() - 1)
		settings.fullscreen = bool(file.get_value("video", "fullscreen", false))
		settings.volume = clampf(float(file.get_value("audio", "volume", 0.8)), 0.0, 1.0)
		settings.look_speed = clampf(float(file.get_value("input", "look_speed", 1.0)), 0.2, 3.0)
		settings.invert_look = bool(file.get_value("input", "invert_look", false))
		for bus: String in ["music", "effects", "ambience", "interface"]:
			settings.set(bus, clampf(float(file.get_value("audio", bus, 1.0)), 0.0, 1.0))
		settings.subtitles = clampi(int(file.get_value("video", "subtitles", 1)), 0, 2)
		settings.shake = bool(file.get_value("video", "shake", true))
	return settings


func save(path := PATH) -> Error:
	var file := ConfigFile.new()
	file.set_value("video", "quality", quality)
	file.set_value("video", "fullscreen", fullscreen)
	file.set_value("audio", "volume", volume)
	file.set_value("input", "look_speed", look_speed)
	file.set_value("input", "invert_look", invert_look)
	for bus: String in ["music", "effects", "ambience", "interface"]:
		file.set_value("audio", bus, get(bus))
	file.set_value("video", "subtitles", subtitles)
	file.set_value("video", "shake", shake)
	return file.save(path)


func apply(viewport: Viewport, environment: Environment = null) -> void:
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_TEMPORAL if OS.get_name() == "macOS" else Viewport.SCALING_3D_MODE_FSR2
	viewport.scaling_3d_scale = [0.59, 0.67, 0.77, 1.0][quality]
	if environment:
		environment.ssao_enabled = quality >= 1
		environment.ssr_enabled = quality >= 2
		environment.ssil_enabled = quality >= 3
		environment.volumetric_fog_enabled = quality >= 2
		if environment.sky and environment.sky.sky_material is ShaderMaterial:
			(environment.sky.sky_material as ShaderMaterial).set_shader_parameter("steps", [10, 16, 24, 36][quality])
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	for bus: String in ["music", "effects", "ambience", "interface"]:
		AudioDirector.set_bus_level(bus.capitalize(), get(bus))
	Hud.subtitle_size = Menu.SIZES[subtitles]
	ScreenShake.enabled = shake
	CameraRig.look_scale = look_speed
	CameraRig.look_invert = invert_look
	if DisplayServer.get_name() != "headless" and fullscreen != (DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
