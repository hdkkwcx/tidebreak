class_name RadarDish
extends MeshInstance3D
## The aerial on Sollen's hill. It turns whether anybody admits to it or not.

const SPEED := 0.75  # radians a second

static var _made: ArrayMesh


static func create(material: Material, at: Transform3D) -> RadarDish:
	if _made == null:
		var batch := MeshBatch.new()
		var steel := SiteKit.paint(Color(0.64, 0.66, 0.62))
		var dark := SiteKit.paint(SiteKit.DARK)
		batch.column(Transform3D.IDENTITY, 0.5, 0.4, 0.0, 0.9, 10, dark)
		batch.box(Transform3D.IDENTITY, Vector3(-0.35, 0.8, -0.3), Vector3(0.35, 1.8, 0.6), dark)
		for i in 15:  # a shallow curve of slats
			var y := 1.1 + i * 0.24
			var last := Vector3.ZERO
			for k in 13:
				var x := lerpf(-4.6, 4.6, k / 12.0)
				var p := Vector3(x, y, -0.4 - x * x * 0.055 - (i - 7.0) * (i - 7.0) * 0.012)
				if k > 0:
					batch.rod(last, p, 0.035, steel, 4)
				last = p
		for k in 7:
			var x := lerpf(-4.5, 4.5, k / 6.0)
			batch.rod(Vector3(x, 1.0, -0.3 - x * x * 0.055 - 0.6), Vector3(x, 4.55, -0.3 - x * x * 0.055 - 0.6), 0.05, dark, 4)
			batch.rod(Vector3(x, 2.8, -0.35 - x * x * 0.055), Vector3(0, 1.5, 0.3), 0.035, dark, 4)
		batch.rod(Vector3(0, 1.4, 0), Vector3(0, 2.3, -3.6), 0.05, dark, 5)
		batch.box(Transform3D.IDENTITY, Vector3(-0.3, 2.1, -3.9), Vector3(0.3, 2.6, -3.5), dark)
		_made = ArrayMesh.new()
		batch.add_to(_made, material)
	var dish := RadarDish.new()
	dish.mesh = _made
	dish.transform = at
	return dish


func _process(delta: float) -> void:
	rotate_y(-SPEED * delta)
