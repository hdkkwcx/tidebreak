class_name FieldGate
extends Node3D
## The boom across the way onto Sollen Field. It goes up for a lorry, for somebody in uniform at the wheel and on open days, holds up everybody else, and
## breaks if it is driven through.

const AT := Vector2(-414, -20)
const LONG := 8.4
const COMES := 16.0  # metres at which the gate takes notice of a car
const BREAKS := 7.0  # metres per second
const MENDED := 240.0

var base: FieldBase
var broken := false

var _arm := AnimatableBody3D.new()
var _shape := CollisionShape3D.new()
var _open := 0.0
var _mended := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var p := SollenMap.at(AT)
	var high := SollenMap.LEVEL
	var points := base.island.map.graph.roads[-1].points
	for q in points:  # the road still comes down here
		if absf(q.x - p.x) < 3.0:
			high = q.y
	position = Vector3(p.x, high, p.y - LONG * 0.5 - 0.1)
	var steel := SiteKit.paint(SiteKit.STEEL)
	var post := MeshBatch.new()
	post.box(Transform3D.IDENTITY, Vector3(-0.22, -0.8, -0.25), Vector3(0.22, 1.15, 0.15), SiteKit.paint(FieldSites.OLIVE))
	_show(post, self)
	var arm := MeshBatch.new()
	for i in 7:
		arm.box(Transform3D.IDENTITY, Vector3(-0.05, -0.07, 0.2 + i * LONG / 7.0), Vector3(0.05, 0.07, 0.2 + (i + 1) * LONG / 7.0), SiteKit.paint(FieldSites.RED if i % 2 else SiteKit.PALE))
	arm.box(Transform3D.IDENTITY, Vector3(-0.14, -0.2, -0.9), Vector3(0.14, 0.2, -0.2), steel)
	_show(arm, _arm)
	_arm.position.y = 1.0
	_arm.collision_layer = 1
	_arm.collision_mask = 0
	_arm.sync_to_physics = false
	var box := BoxShape3D.new()
	box.size = Vector3(0.16, 0.5, LONG)
	_shape.shape = box
	_shape.position = Vector3(0, -0.1, 0.2 + LONG * 0.5)
	_arm.add_child(_shape)
	add_child(_arm)


func _show(batch: MeshBatch, on: Node3D) -> void:
	var mesh := ArrayMesh.new()
	batch.add_to(mesh, base.island.materials.building)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.visibility_range_end = 400.0
	on.add_child(node)


func _physics_process(delta: float) -> void:
	if broken:
		_mended -= delta
		if _mended < 0.0 and base.game.player.global_position.distance_to(global_position) > 200.0:
			broken = false
			_arm.visible = true
			_shape.set_deferred("disabled", false)
		return
	var car := base.game.player.car
	var middle := global_position + Vector3(0, 0, LONG * 0.5)
	var near := car != null and car.global_position.distance_to(middle) < COMES
	var lets := near and base.garrison.state == Garrison.State.CALM and (base.garrison.is_expected() or base.desks.in_uniform() or base.garrison.is_open_day())
	_open = move_toward(_open, 1.0 if lets else 0.0, delta * 0.8)
	_arm.rotation.x = -_open * 1.35
	if near and not lets and absf(car.linear_velocity.x) > BREAKS and absf(car.global_position.x - middle.x) < car.spec.body_size.z * 0.5 + 0.6 + absf(car.linear_velocity.x) * delta * 3.0 \
			and absf(car.global_position.y - middle.y) < 2.5 and absf(car.global_position.z - middle.z) < LONG * 0.5:
		_break(car)


func _break(car: Car) -> void:
	broken = true
	_mended = MENDED
	_arm.visible = false
	_shape.set_deferred("disabled", true)
	AudioDirector.play_at(&"impact_prop_real", global_position + Vector3.UP)
	var piece := RigidBody3D.new()
	piece.mass = 14.0
	piece.collision_layer = 1 << 3
	piece.collision_mask = 0b101  # cars too, or it would count as immovable and stop them dead
	var shape := CollisionShape3D.new()
	shape.shape = _shape.shape
	piece.add_child(shape)
	var batch := MeshBatch.new()
	for i in 7:
		batch.box(Transform3D.IDENTITY, Vector3(-0.05, -0.07, (i / 7.0 - 0.5) * LONG), Vector3(0.05, 0.07, ((i + 1) / 7.0 - 0.5) * LONG), SiteKit.paint(FieldSites.RED if i % 2 else SiteKit.PALE))
	_show(batch, piece)
	add_child(piece)
	piece.global_position = global_position + Vector3(signf(car.linear_velocity.x) * 1.5, 1.4, LONG * 0.5)
	piece.linear_velocity = car.linear_velocity * 0.8 + Vector3.UP * 4.0
	piece.angular_velocity = Vector3(0.6, 2.4, 1.2)
	get_tree().create_timer(30.0, false).timeout.connect(piece.queue_free)
	base.garrison.sound_alarm()
