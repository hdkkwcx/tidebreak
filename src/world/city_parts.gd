class_name CityParts
extends RefCounted
## What a worker thread collects while it draws the buildings of one chunk: a batch per material, collision and props.

var origin: Vector3  # the chunk's corner, taken off every position
var land: WorldMap
var solid := MeshBatch.new()
var glass := MeshBatch.new()
var signs := MeshBatch.new()
var clear := MeshBatch.new()  # panes that really are see-through
var glow := MeshBatch.new()
var lantern := MeshBatch.new()  # great panes that let the sun in and glow by night, see lantern.gdshader
var rails := MeshBatch.new()  # of the trams, see TramWay
var lining: MeshBatch  # walls, floor and furniture of the room being drawn
var boxes: Array[Array] = []  # [transform, size]
var hulls: Array[PackedVector3Array] = []
var faces := PackedVector3Array()
var props: Dictionary[StringName, Array] = {}  # prop -> transforms in the world
var rooms: Array[Dictionary] = []  # see Interiors.furnish
var lamps: Array[Transform3D] = []  # street lamps besides those along the roads
var words: Array[Array] = []  # [text, transform in the chunk, height, colour, how brightly it shines at night, typeface]
var movers: Array[Array] = []  # [what, transform in the chunk]: the few things that move by themselves
var spots: Array[DailyLife.Spot] = []  # where people do something, in the world


func place(prop: StringName, at: Transform3D) -> void:
	props.get_or_add(prop, []).append(at)


## A lit panel. day and night are its strengths.
func light(xf: Transform3D, low: Vector3, high: Vector3, colour: Color, day: float, night: float, faces_shown := 63) -> void:
	var from := glow.points.size()
	glow.box(xf, low, high, colour, faces_shown)
	for i in range(from, glow.points.size()):
		glow.uvs[i] = Vector2(day, night)
