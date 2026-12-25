class_name Shadow
extends Quarry
## Following a car without being noticed. Too close behind him, or up against him, and he grows suspicious; too far and he is gone.

signal noticed
signal arrived

const TOO_NEAR := 15.0
const NEAR := 27.0
const WARN := 0.45

var suspicion := 0.0
var errand := ErrandDriver.new()

var _warned := false


func _init() -> void:
	driver.free()
	driver = errand


func _ready() -> void:
	super()
	errand.arrived.connect(func() -> void: arrived.emit())


func _physics_process(delta: float) -> void:
	super(delta)
	if not errand.off or errand.has_stopped() or not is_instance_valid(car):
		return
	if car.wrecked or car.health < car.spec.health * GetawayDriver.TOUGH * 0.72:
		noticed.emit()  # rammed or shot at
		return
	var gap := errand.lead()
	suspicion = clampf(suspicion + rate(gap) * delta, 0.0, 1.0)
	if suspicion > WARN and not _warned:
		_warned = true
		Events.message.emit("He is looking in his mirror. Fall back.", 3.0)
	elif suspicion < 0.2:
		_warned = false
	if suspicion >= 1.0:
		noticed.emit()


## How fast he grows suspicious with her this far behind, per second.
static func rate(gap: float) -> float:
	return 0.30 if gap < TOO_NEAR else lerpf(0.13, 0.0, (gap - TOO_NEAR) / (NEAR - TOO_NEAR)) if gap < NEAR else -0.09
