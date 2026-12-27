class_name HoseLine
extends MeshInstance3D
## A fire hose from the pump panel of the Bellman over the ground to whoever holds its nozzle. The crew of a FireCall and Ines
## herself (see FireHose) use the same one.

const OUTLET := Vector3(0.44, 1.16, 3.86)  # on the pump panel
const LINK := 0.45  # metres of hose between two bends
const THICK := 0.035
const COLOUR := Color(0.62, 0.57, 0.43)

var engine: Car

var _line := PackedVector3Array()  # where the hose lies on the ground, from the engine on
var _drawn := 0.0


func _init() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOUR
	material.roughness = 0.95
	material_override = material
	visibility_range_end = 90.0
	top_level = true


## Call it once the line is in the scene.
func start_from(car: Car) -> void:
	engine = car
	global_transform = Transform3D.IDENTITY
	_line = PackedVector3Array([_on_ground(car.to_global(OUTLET + Vector3(0.05, 0, 0.45)))])


## The hose lies where its bearer has walked.
func pay_out(who: Node3D) -> void:
	if (who.global_position - _line[-1]).slide(Vector3.UP).length() > LINK:
		_line.append(_on_ground(who.global_position + who.global_basis.z * 0.25))


## Rolled up again on the way back: the end is always near the feet.
func take_in(who: Node3D) -> void:
	var out := engine.to_global(OUTLET)
	while _line.size() > 1 and _line[-1].distance_to(out) > who.global_position.distance_to(out) - 0.3:
		_line.remove_at(_line.size() - 1)


## For somebody who walks to and fro: what lies behind is taken up again, and what lies in loops is pulled straight little by little.
func follow(who: Node3D) -> void:
	while _line.size() > 2 and (who.global_position - _line[-2]).slide(Vector3.UP).length() < LINK:
		_line.remove_at(_line.size() - 1)
	pay_out(who)
	if length() < _line[0].distance_to(_line[-1]) * 1.25 + 2.0:
		return
	for i in range(1, _line.size() - 1):
		_line[i] = _line[i].lerp((_line[i - 1] + _line[i + 1]) * 0.5, 0.05)
	for i in range(_line.size() - 2, 0, -1):
		if _line[i].distance_to(_line[i - 1]) < LINK * 0.45:
			_line.remove_at(i)


func length() -> float:
	var out := 0.0
	for i in range(1, _line.size()):
		out += _line[i].distance_to(_line[i - 1])
	return out


func is_out() -> bool:
	return not _line.is_empty()


## Draws it up to a nozzle in somebody's hand, at most twenty times a second.
func draw(who: Node3D = null, nozzle: Node3D = null) -> void:
	var now := Time.get_ticks_msec() * 0.001
	if absf(now - _drawn) <= 0.05:
		return
	_drawn = now
	draw_now(who, nozzle)


func draw_now(who: Node3D = null, nozzle: Node3D = null) -> void:
	var points := PackedVector3Array([engine.to_global(OUTLET), engine.to_global(OUTLET + Vector3(0, -0.04, 0.22)), engine.to_global(OUTLET + Vector3(0, -0.45, 0.38))])
	points.append_array(_line)
	if who and is_instance_valid(nozzle):
		var hand := who.global_position + who.global_basis * Vector3(0.24, 0.0, 0.0)
		points.append(_on_ground(hand + who.global_basis.z * 0.1))
		points.append(hand + Vector3.UP * 0.7)
		points.append(nozzle.global_transform * Vector3(0, 0, 0.12))
	mesh = tube(points)


func _on_ground(at: Vector3) -> Vector3:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 2.0, 1))
	return (hit.position if not hit.is_empty() else at) + Vector3.UP * THICK


static func make_nozzle() -> Node3D:
	var root := Node3D.new()
	for part: Array in [[0.030, 0.24, 0.02, Color(0.45, 0.07, 0.05)], [0.022, 0.16, -0.17, Color(0.62, 0.47, 0.18)]]:
		var pipe := MeshInstance3D.new()
		var shape := CylinderMesh.new()
		shape.top_radius = part[0]
		shape.bottom_radius = part[0]
		shape.height = part[1]
		shape.radial_segments = 10
		shape.rings = 1
		var look := StandardMaterial3D.new()
		look.albedo_color = part[3]
		look.roughness = 0.4
		shape.material = look
		pipe.mesh = shape
		pipe.rotation.x = PI * 0.5
		pipe.position.z = part[2]
		pipe.visibility_range_end = 60.0
		root.add_child(pipe)
	return root


## `swells` is how thick it is at its end; a hose stays as it is, a jet of water spreads.
static func tube(points: PackedVector3Array, thick := THICK, swells := THICK, sides := 7) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
	var up := Vector3.RIGHT
	for i in points.size():
		var along := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		along = along.normalized() if along.length() > 0.001 else Vector3.FORWARD
		var side := along.cross(up)
		side = side.normalized() if side.length() > 0.05 else along.cross(Vector3.UP).normalized()
		up = side.cross(along).normalized()
		var radius := lerpf(thick, swells, float(i) / maxi(points.size() - 1, 1))
		for k in sides:
			var a := TAU * k / sides
			var out := side * cos(a) + up * sin(a)
			verts.append(points[i] + out * radius)
			normals.append(out)
		if i > 0:
			for k in sides:
				var a := (i - 1) * sides + k
				var b := (i - 1) * sides + (k + 1) % sides
				index.append_array([a, b, a + sides, b, b + sides, a + sides])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = index
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out
