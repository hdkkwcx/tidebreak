class_name GameAudio
extends Node
## Connects what happens in the game to the sounds it makes.

const ENGINES := {
	&"hatch": &"four", &"saloon": &"four", &"coupe": &"six", &"sports": &"six",
	&"pickup": &"diesel", &"van": &"diesel", &"taxi": &"diesel", &"patrol": &"six",
	&"tern": &"four", &"warden": &"six",
}
const SHOTS := {&"pistol": &"pistol_shot", &"smg": &"pistol_shot", &"shotgun": &"shotgun_shot", &"rifle": &"rifle_shot"}

const RUNNING := 2.5  # m/s, where the jog takes over from the walk
const SOAKED := 0.3  # of Weather.wetness
const STEP_GAP := 0.24  # a change of gait must not land the same foot twice

var game: Game

## Set by the city: what is underfoot at a position.
var surface_at := func(_at: Vector3) -> StringName: return &"tarmac"

var _since_step := 0.0
var _airborne := false
var _heat := 0


func _ready() -> void:
	var player := game.player
	player.shot.connect(_on_shot)
	player.entered_car.connect(_on_entered)
	player.exited_car.connect(_on_exited)
	Events.noise_made.connect(_on_noise)
	Events.heat_changed.connect(_on_heat)
	AudioDirector.set_score(true)
	for car: Car in get_tree().get_nodes_in_group("cars"):
		equip(car)
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	AudioDirector.set_radio(&"")
	AudioDirector.set_score(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("radio_next") and game.player.car:
		AudioDirector.next_station()


func _physics_process(delta: float) -> void:
	_steps(delta)


func _on_node_added(node: Node) -> void:
	if node is Car:
		equip.call_deferred(node)


## Gives a car the engine that suits it, once.
static func equip(car: Car) -> void:
	if not is_instance_valid(car) or car.has_meta(&"has_engine_sound"):
		return
	car.set_meta(&"has_engine_sound", true)
	var engine := EngineSound.new()
	engine.character = ENGINES.get(car.spec.id if car.spec else &"saloon", &"four")
	car.add_child(engine)


func _steps(delta: float) -> void:
	var player := game.player
	_since_step += delta
	var landed := player.foot_landed()
	if player.car or player.health.dead:
		return
	if not player.is_on_floor():
		_airborne = _airborne or player.velocity.y < -3.0
		return
	var at := player.global_position
	if _airborne:
		_airborne = false
		AudioDirector.play_at(&"land", at)
	var pace := Vector2(player.velocity.x, player.velocity.z).length()
	if landed and pace > 0.4 and _since_step > STEP_GAP:
		_since_step = 0.0
		var wet := Weather.wetness > SOAKED and not AudioDirector.sheltered
		AudioDirector.play_step(surface_at.call(at), at, 0.25 if player.crouching else clampf(pace / 6.9, 0.3, 1.0), pace > RUNNING, wet)


func _on_shot(traces: Array[Dictionary]) -> void:
	var weapon := game.player.weapon()
	var at := game.player.global_position + Vector3.UP * 1.4
	if weapon.is_melee():
		AudioDirector.play_at(&"swing", at)
	else:
		AudioDirector.play_at(SHOTS.get(weapon.id, &"pistol_shot"), at)
	for i in mini(traces.size(), 3):  # a few pellets are enough to hear
		var trace := traces[i]
		if not trace.hit:
			continue
		if trace.collider is CharacterBody3D:
			AudioDirector.play_at(&"punch_light" if weapon.is_melee() else &"bullet_body", trace.to)
		elif trace.collider is Car:
			AudioDirector.play_at(&"impact_light" if weapon.is_melee() else &"bullet_metal", trace.to)
		else:
			AudioDirector.play_at(&"impact_light" if weapon.is_melee() else &"bullet_stone", trace.to)


## Other people's guns. The player's own shots come with their hits, through _on_shot.
func _on_noise(at: Vector3, _radius: float, source: Node) -> void:
	if source is Constable:
		AudioDirector.play_at(SHOTS.get((source as Constable).weapon.id, &"pistol_shot"), at + Vector3.UP * 1.4)


func _on_entered(car: Car) -> void:
	equip(car)
	AudioDirector.play_at(&"car_door_close", car.global_position)
	if AudioDirector.last_station == &"":
		AudioDirector.next_station()
	else:
		AudioDirector.set_radio(AudioDirector.last_station)


func _on_exited(car: Car) -> void:
	AudioDirector.play_at(&"car_door_open", car.global_position)
	AudioDirector.set_radio(&"")


func _on_heat(level: int) -> void:
	if level > _heat:
		AudioDirector.play_ui(&"ui_heat_up")
	elif level == 0 and _heat > 0:
		AudioDirector.play_ui(&"ui_heat_clear")
	_heat = level

