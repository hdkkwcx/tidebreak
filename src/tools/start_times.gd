extends Node
## How long the game takes to start, and the frames that stand out while Skelmar joins or loads.
## godot --path . res://scenes/start_times.tscn -- --save=skelmar        a save that begins there; --save=maren the usual one
## godot --path . res://scenes/start_times.tscn -- --save=maren --enter=skelmar   loads such a save from the title, after 1.5 s

const SEEN := 25.0  # ms; shorter frames are not listed

var _path := "user://start_times.save"
var _last := 0
var _frames: Array[float] = []
var _notes: Array[String] = []
var _began := 0


func _ready() -> void:
	var options := {"save": "maren", "enter": "", "seconds": "12"}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=", true, 1)
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_profile(options.save).save(_path)
	await get_tree().process_frame
	_began = Time.get_ticks_usec()
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = _path
	var made := Time.get_ticks_usec()
	add_child(world)
	var ready := Time.get_ticks_usec()
	_last = ready
	var joined := false
	var entered: bool = options.enter == ""
	while Time.get_ticks_usec() - ready < float(options.seconds) * 1e6:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - _last) / 1000.0
		_last = now
		_frames.append(ms)
		var at := (now - ready) / 1e6
		if ms > SEEN:
			_notes.append("%.2f s: %.0f ms" % [at, ms])
		if not joined and world.skelmar:
			joined = true
			_notes.append("%.2f s: Skelmar is there" % at)
		if not entered and at > 1.5:
			entered = true
			var before := Time.get_ticks_usec()
			world.enter(_profile(options.enter))
			_notes.append("%.2f s: enter() took %.0f ms" % [at, (Time.get_ticks_usec() - before) / 1000.0])
	_frames.sort()
	print("START save %s enter %s: scene %.0f ms, _ready %.0f ms, median %.1f ms | %s" % [options.save, options.enter, (made - _began) / 1000.0, (ready - made) / 1000.0, _frames[_frames.size() / 2], ", ".join(_notes)])
	DirAccess.remove_absolute(_path)
	get_tree().quit()


func _profile(where: String) -> Profile:
	var profile := Profile.new()
	profile.finished.append(Story.ORDER[-1])
	profile.hour = 11.0
	if where == "skelmar":
		profile.position = Vector3(4259.0, 27.2, -262.0)
	return profile
