class_name CraftRocket
extends Node3D
## A rocket on its way. Nothing steers it: it goes where it was pointed, sinks a little, and goes off on the first thing it meets.

const PACE := 105.0  # metres per second more than whoever fired it
const FALLS := 2.4
const LIFE := 4.0
const HARM := 420.0  # to what it strikes, on top of the blast

var velocity := Vector3.ZERO
var shooter: Node3D
var spared: Array[RID] = []

var _age := 0.0


func _ready() -> void:
	var body := MeshInstance3D.new()
	body.mesh = CraftArms._tube(0.03, 0.045, 0.7)
	body.rotation.x = -PI * 0.5
	body.material_override = CraftArms._look_of(Color(0.2, 0.22, 0.2), 0.5, 0.2)
	add_child(body)
	if DisplayServer.get_name() == "headless":
		return
	var smoke := VehicleFx.rocket_smoke()
	smoke.position.z = 0.5
	add_child(smoke)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.62, 0.3)
	light.light_energy = 6.0
	light.omni_range = 14.0
	light.position.z = 0.8
	add_child(light)


func _physics_process(delta: float) -> void:
	_age += delta
	velocity.y -= FALLS * delta
	var from := global_position
	var to := from + velocity * delta
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Ballistics.MASK, spared))
	if not hit.is_empty():
		_go_off(hit.position, hit.collider)
	elif to.y < Sea.level(to.x, to.z):
		_go_off(Vector3(to.x, Sea.level(to.x, to.z), to.z), null)
	elif _age > LIFE:
		_go_off(to, null)
	else:
		global_position = to
		look_at(to + velocity, Vector3.UP if absf(velocity.normalized().y) < 0.98 else Vector3.RIGHT)


## The bang can be seen everywhere, but at the school it hurts nobody: see SchoolRule.
func _go_off(at: Vector3, struck: Object) -> void:
	set_physics_process(false)
	VehicleFx.explosion(get_parent(), at)
	AudioDirector.play_at(&"explosion", at)
	Events.noise_made.emit(at, 180.0, shooter)
	if not SchoolRule.covers(at, VehicleDamage.BLAST_RADIUS):
		var by: Node3D = shooter if is_instance_valid(shooter) else null
		if struck is Car:
			(struck as Car).take_damage(DamageInfo.make(HARM, &"fire", at, velocity.normalized(), by))
		VehicleDamage.burst(get_world_3d().direct_space_state, at, by, spared)
	queue_free()
