class_name BoatWake
extends MeshInstance3D
## The foam trail of a boat: a ribbon along its path that widens as it ages. The shader lays it on the waves.
## It also follows the picture of a boat that is too far off to be real; then `pace` says how fast that goes.

const LIFE := 7.0  # seconds
const STEP := 1.1  # metres between two ribs
const MOST := 110
const JUMP := 30.0  # further than any boat goes between two frames

static var _look: ShaderMaterial

var ship: Node3D  ## A Boat, or the picture of one.
var hull := Vector3.ONE  ## Its size.
var full := 8.0  ## Metres per second at which it foams most.
var lasts := LIFE
var pace := 0.0

var _ribs: Array[Dictionary] = []  # at, side, born, strong
var _ribbon := ImmediateMesh.new()
var _clock := 0.0


static func look() -> ShaderMaterial:
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = preload("res://shaders/boat_wake.gdshader")
		_look.render_priority = 1  # after the sea, which is drawn in the same pass
	return _look


func _ready() -> void:
	top_level = true
	mesh = _ribbon
	material_override = look()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = Transform3D.IDENTITY


func _process(delta: float) -> void:
	_clock += delta
	while not _ribs.is_empty() and (_clock - _ribs[0].born > lasts or _ribs.size() > MOST):
		_ribs.pop_front()
	var boat := ship as Boat
	var xf := ship.get_global_transform_interpolated()
	var stern := xf * Vector3(0, 0, hull.z * 0.46)
	var strong := smoothstep(full * 0.15, full, absf(boat.speed if boat else pace)) * (boat.wet if boat else 1.0) if boat == null or boat.afloat() else 0.0
	stern.y = 0.0
	if not _ribs.is_empty() and _ribs.back().at.distance_to(stern) > JUMP:  # set down somewhere else
		_ribs.clear()
	if (strong > 0.02 or not _ribs.is_empty() and _ribs.back().strong > 0.0) and (_ribs.is_empty() or _ribs.back().at.distance_to(stern) > STEP):
		var side := xf.basis.x
		side.y = 0.0
		_ribs.append({"at": stern, "side": side.normalized(), "born": _clock, "strong": strong})
	_ribbon.clear_surfaces()
	if _ribs.size() < 3:
		return
	var half := hull.x * 0.5
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _ribs.size() + 1:
		# The newest end follows the boat between two ribs.
		var rib: Dictionary = _ribs[i] if i < _ribs.size() else {"at": stern, "side": _ribs.back().side, "born": _clock, "strong": strong}
		var age: float = _clock - rib.born
		var wide: float = half * 0.9 + age * LIFE / lasts * (0.5 + 0.9 * rib.strong)
		for way: float in [-1.0, 1.0]:
			_ribbon.surface_set_normal(Vector3.UP)
			_ribbon.surface_set_color(Color(rib.strong, 0, 0))
			_ribbon.surface_set_uv(Vector2(way * 0.5 + 0.5, age / lasts))
			_ribbon.surface_add_vertex(rib.at + rib.side * way * wide)
	_ribbon.surface_end()
