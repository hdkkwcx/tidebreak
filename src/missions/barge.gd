class_name Barge
extends AnimatableBody3D
## The court's barge in the canal: it keeps ahead of her boat down to the last quay and ties up there.

const SLOW := 4.0
const FAST := 12.5
const NEAR := 45.0
const LONG := 9.0

var follower: Node3D
var until := 0.0  # z of its last berth, on Skelmar's own scale
var tied := false

var _z := 0.0
var _off := 0.0  # metres from the middle of the canal toward the berth
var _speed := 0.0


static func create(from: float, to: float, behind: Node3D, material: Material) -> Barge:
	var made := Barge.new()
	made._z = from
	made.until = to
	made.follower = behind
	made.collision_layer = 1 << 2
	made.collision_mask = 0
	made.sync_to_physics = false
	var hull := SiteKit.paint(Color(0.10, 0.22, 0.17))
	var trim := SiteKit.paint(Color(0.16, 0.17, 0.17))
	var solid := MeshBatch.new()
	var xf := Transform3D.IDENTITY
	solid.box(xf, Vector3(-1.9, -0.8, -LONG), Vector3(1.9, 0.95, LONG), hull, 63 - 8)
	for end: float in [-1.0, 1.0]:
		solid.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, end * (LONG + 0.55))), Vector3(-1.3, -0.8, -0.6), Vector3(1.3, 1.1, 0.6), hull, 63 - 8)
	solid.box(xf, Vector3(-1.97, 0.86, -LONG - 0.05), Vector3(1.97, 1.02, LONG + 0.05), trim, 63 - 8)
	solid.box(xf, Vector3(-1.45, 1.0, -LONG + 1.8), Vector3(1.45, 2.3, LONG - 5.2), trim, 63 - 8)  # the hold, shut
	solid.box(xf, Vector3(-1.2, 1.0, LONG - 4.2), Vector3(1.2, 3.0, LONG - 1.4), SiteKit.paint(Color(0.80, 0.78, 0.70)), 63 - 8)
	solid.box(xf, Vector3(-1.24, 2.0, LONG - 4.26), Vector3(1.24, 2.6, LONG - 1.34), SiteKit.paint(SiteKit.DARK), 63 - 8)
	solid.box(xf, Vector3(-1.35, 3.0, LONG - 4.4), Vector3(1.35, 3.1, LONG - 1.2), trim)
	var mesh := ArrayMesh.new()
	solid.add_to(mesh, material)
	var look := MeshInstance3D.new()
	look.mesh = mesh
	made.add_child(look)
	for part: Array in [[Vector3(0, 0.1, 0), Vector3(3.9, 1.9, LONG * 2.0 + 2.0)], [Vector3(0, 1.9, -1.0), Vector3(2.9, 1.2, LONG * 2.0 - 7.0)], [Vector3(0, 2.0, LONG - 2.8), Vector3(2.4, 2.1, 2.8)]]:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		(shape.shape as BoxShape3D).size = part[1]
		shape.position = part[0]
		made.add_child(shape)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 3.5, LONG - 1.0)
	lamp.light_color = Color(1.0, 0.82, 0.55)
	lamp.omni_range = 9.0
	made.add_child(lamp)
	made.set_meta(&"struck", &"metal")
	return made


func _ready() -> void:
	_put(0.0)


## Puts it at its last quay at once.
func make_fast() -> void:
	_z = until
	_off = 8.0
	tied = true
	_put(0.0)


func _physics_process(delta: float) -> void:
	if tied:
		_put(delta)
		return
	var gap := _z - (follower.global_position.z - SkelmarMap.MIDDLE.y)
	var wanted := lerpf(FAST, SLOW, smoothstep(NEAR, NEAR + 90.0, gap))
	var left := until - _z
	wanted = minf(wanted, sqrt(2.0 * 0.9 * maxf(left, 0.0)) + 0.3)
	_speed = move_toward(_speed, wanted, 1.6 * delta)
	_z = minf(_z + _speed * delta, until)
	_off = lerpf(8.0, 0.0, smoothstep(0.0, 70.0, left))
	tied = left < 0.05
	_put(delta)


## Along the canal, bow ahead, riding on the water.
func _put(_delta: float) -> void:
	var middle := Vector2(SkelmarMap.canal_x(_z), _z)
	var ahead := Vector2(SkelmarMap.canal_x(_z + 9.0), _z + 9.0)
	var way := (ahead - middle).normalized()
	var beside := Vector2(-way.y, way.x) * -1.0  # to the east bank
	var p := SkelmarMap.at(middle + beside * _off)
	global_transform = Transform3D(Basis.looking_at(Vector3(way.x, 0, way.y), Vector3.UP), Vector3(p.x, Sea.level(p.x, p.y), p.y))
