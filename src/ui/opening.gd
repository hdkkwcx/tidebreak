class_name Opening
extends CanvasLayer
## The first scene: the name on a dark cover, drawn before the city is built, so that the window is never empty. Behind it the shaders are
## made ready one after another. On the first start of a new build macOS compiles them all, which takes over a minute; later it is a moment.
## Names no class of the game itself: that would load all of it before the first picture.

const WORLD := "res://scenes/port_maren.tscn"
const PATIENCE := 1500  # ms from the start of the program before it says what it is doing; on a very first start they are over before the first picture
const FADE := 1.6  # the same as the title's own cover, which lies under this one
const QUICK := 60  # ms; shaders that take less were ready before, and more are drawn at once
## Every shader for things in the world. Skin has to stay first: the light under it switches Godot to another way of drawing, for which
## everything prepared before would be compiled again, a minute in one piece.
const SHADERS: Array[String] = ["src/player/shaders/skin.gdshader",
	"shaders/basin.gdshader", "shaders/beam.gdshader", "shaders/boat_wake.gdshader", "shaders/building.gdshader", "shaders/far_light.gdshader", "shaders/fountain.gdshader", "shaders/furniture.gdshader",
	"shaders/glass.gdshader", "shaders/glow.gdshader", "shaders/gulls.gdshader", "shaders/hull_lid.gdshader", "shaders/lantern.gdshader", "shaders/leaves.gdshader", "shaders/meadow.gdshader",
	"shaders/rain_drop.gdshader", "shaders/rain_veil.gdshader", "shaders/road.gdshader", "shaders/rocket_flame.gdshader", "shaders/room.gdshader",
	"shaders/room_far.gdshader", "shaders/rotor_disc.gdshader", "shaders/ship.gdshader", "shaders/ship_fading.gdshader", "shaders/ship_rail.gdshader", "shaders/sign.gdshader", "shaders/skyline.gdshader", "shaders/steam.gdshader",
	"shaders/terrain.gdshader", "shaders/tram_rail.gdshader", "shaders/water.gdshader", "src/combat/weapon.gdshader",
	"src/player/shaders/cloth.gdshader", "src/player/shaders/far.gdshader", "src/player/shaders/hair.gdshader", "src/vehicles/skid_marks.gdshader",
	"src/vehicles/vehicle.gdshader", "src/vehicles/vehicle_glass.gdshader"
]

var leads_to := WORLD  # tests put something small there

var _root := Control.new()
var _done := 0.0  # share of the shaders


func _init() -> void:
	layer = 30  # over the title
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.draw.connect(_draw_cover)
	add_child(_root)
	await _pictures(2)
	if DisplayServer.get_name() != "headless":
		await _prepare()
	_done = 1.0
	_root.queue_redraw()
	await _pictures(2)
	var tree := get_tree()
	var world: PackedScene = load(leads_to)
	reparent(tree.root)  # stays over the city when this scene makes way for it
	tree.current_scene = null
	tree.change_scene_to_packed(world)
	await tree.scene_changed
	while not tree.get_nodes_in_group(&"warm_up").is_empty():  # `WarmUp` has the effects drawn
		await _pictures(1)
	var tween := create_tween()
	tween.tween_property(_root, "modulate:a", 0.0, FADE)
	await tween.finished
	queue_free()


## The title waits underneath with "New game" in focus: nobody shall press what they cannot see.
func _input(_event: InputEvent) -> void:
	if _root.modulate.a == 1.0:
		get_viewport().set_input_as_handled()


## Draws every shader once on a small box under the cover, with the player's own quality, as that decides what is compiled.
func _prepare() -> void:
	var stage := Node3D.new()
	add_child(stage)
	var eye := Camera3D.new()
	stage.add_child(eye)
	eye.make_current()
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	stage.add_child(sun)
	stage.add_child(OmniLight3D.new())
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	stage.add_child(air)
	load("res://src/core/settings.gd").restore().apply(get_viewport(), air.environment)
	await _pictures(1)  # the sky, the shadows and what is done to the whole picture
	var box := BoxMesh.new()
	box.add_uv2 = true
	var next := 0
	var at_once := 1
	while next < SHADERS.size():
		var before := Time.get_ticks_msec()
		for path in SHADERS.slice(next, next + at_once):
			var look := ShaderMaterial.new()
			look.shader = load("res://" + path)
			var thing := MeshInstance3D.new()
			thing.mesh = box
			thing.material_override = look
			thing.position.z = -4.0
			stage.add_child(thing)
		next = mini(next + at_once, SHADERS.size())
		_done = float(next) / SHADERS.size()
		_root.queue_redraw()
		await _pictures(1)
		at_once = at_once * 2 if Time.get_ticks_msec() - before < QUICK else 1
	eye.clear_current()
	stage.queue_free()


func _pictures(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _draw_cover() -> void:
	_root.draw_rect(Rect2(Vector2.ZERO, _root.size), UiStyle.DEEP)
	UiStyle.write(_root, UiStyle.title(), Vector2(122, 238), "Tidebreak", 136, UiStyle.INK, 0.0, true)  # where the title has it
	if Time.get_ticks_msec() < PATIENCE:
		return
	UiStyle.write(_root, UiStyle.body(), Vector2(128, 312), "Preparing the harbour", 26, UiStyle.DIM)
	_root.draw_line(Vector2(128, 340), Vector2(752, 340), UiStyle.RULE, 2.0)
	_root.draw_line(Vector2(128, 340), Vector2(128 + 624 * _done, 340), UiStyle.TEAL, 3.0)
