class_name GameAudio
extends Node
## Connects what happens in the game to the sounds it makes.

## Chosen by the user by ear, like the starts, the doors, the crashes and the glass: "real" ones are recordings. The boats were not asked about.
const ENGINES := {
	&"hatch": &"four_real", &"saloon": &"four_real", &"coupe": &"six", &"sports": &"six",
	&"pickup": &"diesel", &"van": &"diesel", &"taxi": &"diesel", &"patrol": &"six",
	&"lorry": &"truck_real", &"farm_truck": &"truck_real", &"tourer": &"six",
	&"ambulance": &"diesel", &"fire_engine": &"truck_real", &"school_bus": &"truck_real", &"estate": &"four_real",
	&"supercar": &"ten", &"rocket_truck": &"truck_real",
	&"field_car": &"diesel", &"troop_lorry": &"truck_real", &"armoured_car": &"truck_real",
	&"tern": &"four", &"warden": &"six", &"dunlin": &"outboard", &"trawler": &"slow_diesel", &"harbour_tug": &"slow_diesel",
	&"scooter": &"single", &"road_bike": &"twin",
	&"box_van": &"diesel", &"trail_car": &"four_real", &"refuse_lorry": &"truck_real", &"delivery_cart": &"single", &"city_bus": &"truck_real", &"tractor": &"truck_real",
	&"straddle_carrier": &"truck_real", &"forklift": &"diesel",
}
## Starts that differ from the one named after the engine.
const STARTS := {&"saloon": &"engine_quiet_real_start", &"pickup": &"engine_diesel_real_start", &"van": &"engine_diesel_real_start", &"taxi": &"engine_diesel_real_start",
	&"ambulance": &"engine_diesel_real_start", &"box_van": &"engine_diesel_real_start", &"estate": &"engine_quiet_real_start"}
## Cars that see hard work: their catches rattle more and their doors fall shut more softly.
const WORN: Array[StringName] = [&"hatch", &"pickup", &"van", &"lorry", &"farm_truck", &"box_van", &"delivery_cart"]
## Chosen by the user by ear: "real" ones are recordings.
const SHOTS := {&"pistol": &"pistol_shot", &"smg": &"smg_real", &"shotgun": &"shotgun_shot", &"rifle": &"rifle_real"}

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
	Events.shot_fired.connect(_on_gun)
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
	if car is Aircraft:
		car.add_child(RotorSound.new())
		return
	var engine := EngineSound.new()
	var kind := car.spec.id if car.spec else &"saloon"
	engine.character = ENGINES.get(kind, &"four")
	engine.start_id = STARTS.get(kind, &"")
	car.add_child(engine)


static func door(car: Car, opens: bool) -> void:
	if car is Bike:
		return
	var worn := car.spec != null and WORN.has(car.spec.id)
	AudioDirector.play_at(StringName("car_door_%s_%s" % ["open" if opens else "close", "b_real" if worn else "real"]), car.global_position)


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


## Her fists and hand tools. Guns come through _on_gun, whoever fires them, and ShotEffects sees to where the bullets land.
func _on_shot(traces: Array[Dictionary]) -> void:
	if not game.player.weapon().is_melee():
		return
	AudioDirector.play_at(&"swing", game.player.global_position + Vector3.UP * 1.4)
	for trace in traces:
		if trace.hit:
			AudioDirector.play_at(&"punch_light" if trace.collider is CharacterBody3D else &"impact_light_real", trace.to)


func _on_gun(muzzle: Vector3, _traces: Array[Dictionary], weapon: StringName) -> void:
	AudioDirector.play_at(SHOTS.get(weapon, &"pistol_shot"), muzzle)


func _on_entered(car: Car) -> void:
	equip(car)
	door(car, false)
	if AudioDirector.last_station == &"":
		AudioDirector.next_station()
	else:
		AudioDirector.set_radio(AudioDirector.last_station)


func _on_exited(car: Car) -> void:
	door(car, true)
	AudioDirector.set_radio(&"")


func _on_heat(level: int) -> void:
	if level > _heat:
		AudioDirector.play_ui(&"ui_heat_up")
	elif level == 0 and _heat > 0:
		AudioDirector.play_ui(&"ui_heat_clear")
	_heat = level

