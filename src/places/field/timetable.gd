class_name FieldTimetable
extends Node
## When the cargo plane comes and goes. Far from the base only the clock runs; near it the plane is really there.

const LANDS: Array[float] = [5.0, 11.0, 17.0, 23.0]
const STAYS := 2.6  # hours on its stand
const NEAR := 3000.0
const FAR := 4200.0

var base: FieldBase
var plane: CargoPlane
var held := false  ## A mission has the plane to itself.

var _last := -1.0
var _flown_off := false  # she has it, and the next one is not due yet


func _physics_process(_delta: float) -> void:
	var hour: float = base.game.profile.hour
	var here := base.game.player.global_position
	var away := Vector2(here.x, here.z).distance_to(SollenMap.MIDDLE)
	var last := _last
	_last = hour
	if plane and not is_instance_valid(plane):
		plane = null
	if last < 0.0 or held:
		return
	if base.game.races.running in SollenRaces.RACES:  # the runway is taken
		if plane and plane.leg != CargoPlane.Leg.STAND and base.game.races.line_is_set():
			plane.queue_free()
			plane = null
		return
	if plane:
		if away > FAR and plane.is_on_ground() or away > FAR * 1.6:
			plane.queue_free()
			plane = null
		elif plane.leg == CargoPlane.Leg.STAND and not plane.is_halted and since_landing(hour) > STAYS:
			plane.begin(CargoPlane.Leg.TAXI_OUT)
		return
	var due_now := LANDS.any(func(due: float) -> bool: return passed(last, hour, due))
	_flown_off = _flown_off and not due_now
	if away > NEAR or _flown_off:
		return
	if due_now:
		put(CargoPlane.Leg.APPROACH)
	elif since_landing(hour) > 0.35 and since_landing(hour) < STAYS - 0.2 and not base.game.population._in_view(CargoPlane._on_ground(CargoPlane.STAND)):
		put(CargoPlane.Leg.STAND)


func put(leg: CargoPlane.Leg) -> CargoPlane:
	if is_instance_valid(plane):
		plane.queue_free()
	_clear_stand()
	plane = CargoPlane.new()
	plane.begin(leg)
	if leg == CargoPlane.Leg.STAND:
		plane._power = 0.0
	base.add_child(plane)
	return plane


## One she took and brought back, or never got away with, is towed off before the next comes.
func _clear_stand() -> void:
	for node in get_tree().get_nodes_in_group("aircraft"):
		var craft := node as Aircraft
		if craft.spec.id == &"goosander" and craft.driver == null and SollenMap.off_shore(craft.global_position) <= 0.0:
			craft.queue_free()


## Whether somebody at this place could climb into the cockpit of the one on the stand. Not while a job has it, or any other job is on.
func can_be_taken(from: Vector3) -> bool:
	if not is_instance_valid(plane) or held or plane.leg != CargoPlane.Leg.STAND or plane.is_halted or base.game.director.mission or base.game.player.car:
		return false
	var at := plane.global_transform.affine_inverse() * from
	return absf(at.x) < 4.4 and at.z > -11.0 and at.z < -4.0 and absf(at.y) < 2.0


## The one on the stand becomes a machine she flies. Nobody mistakes that for part of the timetable.
func take() -> Aeroplane:
	var craft := Car.create(&"goosander") as Aeroplane
	craft.transform = plane.global_transform.translated(Vector3.UP * 0.05)
	base.game.add_child(craft)
	craft.health = craft.spec.health * clampf(1.0 - 0.5 * plane.damage / CargoPlane.TOUGH, 0.5, 1.0)
	craft.ramp = plane._ramp
	craft.set_meta(&"field", true)
	base.remove_child(plane)
	plane.queue_free()
	plane = null
	_flown_off = true
	base.line.look_after(craft)
	base.game.player.enter_car(craft)
	base.garrison.sound_alarm()
	return craft


## Hours since the last one came in.
static func since_landing(hour: float) -> float:
	var least := 24.0
	for due in LANDS:
		least = minf(least, fposmod(hour - due, 24.0))
	return least


static func passed(from: float, to: float, due: float) -> bool:
	var span := fposmod(to - from, 24.0)
	return span > 0.0 and span < 1.0 and fposmod(due - from, 24.0) <= span and due != from
