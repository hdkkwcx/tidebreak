class_name WindRotor
extends MeshInstance3D
## The wheel and tail of a wind pump. It turns while it can be seen near by.

static var _wheel: ArrayMesh

var speed := 1.0


static func create(material: Material, at: Transform3D) -> WindRotor:
	if _wheel == null:
		var batch := MeshBatch.new()
		var tin := SiteKit.paint(Color(0.70, 0.72, 0.70), 8)
		var steel := SiteKit.paint(SiteKit.STEEL)
		for i in 16:
			var turn := Transform3D(Basis(Vector3.BACK, TAU * i / 16.0))
			for side: float in [1.0, -1.0]:  # seen from both sides
				var twist := Basis(Vector3.UP, 0.45)
				var p: Array[Vector3] = [Vector3(-0.16, 0.7, 0), Vector3(0.16, 0.7, 0), Vector3(0.34, 2.0, 0), Vector3(-0.34, 2.0, 0)]
				if side < 0.0:
					p.reverse()
				batch.quad(turn * (twist * p[0]), turn * (twist * p[1]), turn * (twist * p[2]), turn * (twist * p[3]), tin)
			var next := Transform3D(Basis(Vector3.BACK, TAU * (i + 1) / 16.0))
			for radius: float in [0.75, 1.6]:
				batch.rod(turn * Vector3(0, radius, 0.05), next * Vector3(0, radius, 0.05), 0.02, steel, 3)
		batch.rod(Vector3(0, 0, -0.25), Vector3(0, 0, 0.3), 0.12, steel, 8)
		_wheel = ArrayMesh.new()
		batch.add_to(_wheel, material)
	var rotor := WindRotor.new()
	rotor.mesh = _wheel
	rotor.transform = at
	rotor.speed = 0.7 + fposmod(at.origin.x * 0.37, 0.7)
	return rotor


func _process(delta: float) -> void:
	rotate_object_local(Vector3.BACK, delta * speed)
