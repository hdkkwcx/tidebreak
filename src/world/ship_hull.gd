class_name ShipHull
extends RefCounted
## The form of a big ship's hull as a sum: how wide it is at a height and a distance from the bow. Bow at -Z, the sea at y = 0.

var length := 200.0
var half := 16.0  # of her beam
var draft := 8.0
var top := 9.0  # of the side amidships
var bow_up := 4.0  # how much higher the side is at the stem
var bow_from := 0.24  # share of the length over which it rises
var stern_up := 0.0
var forecastle := Vector2.ZERO  # where a raised bow begins, and how high its side is over `top`
var rake := 9.0  # metres the stem leans out from the sea up to its top
var entry := Vector2(74.0, 34.0)  # how far from the stem she reaches her full beam, at the sea and at the top
var fine := Vector2(1.55, 2.5)  # how full the curve between is, there and there
var run := Vector2(52.0, 20.0)  # the same at the stern
var transom := Vector2(0.45, 0.88)  # share of the beam at the very end
var tuck := 3.0  # height under which the stern is cut away
var hollow := 1.5  # how much the stem curves


## Share of the way from the middle to the stem, where the side rises.
func sheer(z: float) -> float:
	var t := clampf((z + length * 0.5) / (length * bow_from), 0.0, 1.0)
	var back := clampf((z - length * 0.36) / (length * 0.14), 0.0, 1.0)
	var line := top + bow_up * (1.0 - t) ** 2.0 + stern_up * back * back
	return maxf(line, top + forecastle.y * clampf((forecastle.x + 3.0 - z) / 3.0, 0.0, 1.0)) if forecastle.y > 0.0 else line


func _up(y: float) -> float:
	return clampf(y / (top + bow_up), 0.0, 1.0)


## Where the stem is at a height.
func stem(y: float) -> float:
	if y < 0.0:
		return -length * 0.5 + rake - y * 0.25
	return -length * 0.5 + rake * (1.0 - _up(y)) ** hollow


func stern(y: float) -> float:
	return length * 0.5 - maxf(tuck - y, 0.0) * 1.5


func wide(y: float, z: float) -> float:
	var t := _up(y)
	var ahead := clampf((z - stem(y)) / lerpf(entry.x, entry.y, t ** 0.8), 0.0, 1.0)
	var out := 1.0 - (1.0 - ahead) ** lerpf(fine.x, fine.y, t)
	var behind := clampf((stern(y) - z) / lerpf(run.x, run.y, t), 0.0, 1.0)
	var end := lerpf(transom.x, transom.y, smoothstep(0.0, 0.5, t))
	if y < 0.0:
		end *= 1.0 + y / draft * 0.9
		out *= (1.0 - (-y / draft) ** 6.0) ** 0.5 if y > -draft else 0.0
	return half * out * lerpf(end, 1.0, 1.0 - (1.0 - behind) ** 2.2)


## Where her stern is at a height, this far from the middle.
func aft(y: float, x: float) -> float:
	var near := 0.0
	var far := stern(y)
	if wide(y, far) >= absf(x):
		return far
	for i in 18:
		var z := (near + far) * 0.5
		if wide(y, z) > absf(x):
			near = z
		else:
			far = z
	return near


## The right-hand edge of her at a height, or at her sheer if it is INF, from bow to stern, as (x, z). `in_` metres further in.
func edge(y: float, count: int, in_ := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in count + 1:
		var s := spread(float(k) / count)
		var z := lerpf(stem(y), stern(y), s)
		out.append(Vector2(maxf(wide(y, z) - in_, 0.0), clampf(z, stem(y) + in_ * 1.6, stern(y) - in_)))
	return out


## Closer together at both ends, where the form bends.
static func spread(t: float) -> float:
	return lerpf(t, t * t * (3.0 - 2.0 * t), 0.72)


## Both sides and the transom. `bands`: [[height up to which, colour, kind, wear], ...]; the last reaches the sheer.
func draw(mesh: ShipMesh, bands: Array[Array], count: int, flat := false) -> void:
	var low := -draft
	for b in bands.size():
		var band: Array = bands[b]
		var last := b == bands.size() - 1
		var steps := 1 if flat and not last else 4 if last else 2
		mesh.extra = band[3]
		var rows: Array[PackedVector3Array] = []
		var looks: Array[Color] = []
		for i in steps + 1:
			var line := PackedVector3Array()
			for k in range(count, -1, -1):  # from the stern forward, as the right side is seen
				var s := spread(float(k) / count)
				var high: float = band[0]
				if last:
					var rough_z := lerpf(stem(top), stern(top), s)
					high = sheer(rough_z)
				var y := lerpf(low, high, float(i) / steps)
				var z := lerpf(stem(y), stern(y), s)
				line.append(Vector3(wide(y, z), y, z))
			rows.append(line)
			looks.append(ShipMesh.look(band[1], band[2]))
		mesh.skin(rows, looks)
		var left: Array[PackedVector3Array] = []
		for row in rows:
			var line := PackedVector3Array()
			for p in row:
				line.append(Vector3(-p.x, p.y, p.z))
			left.append(line)
		mesh.skin(left, looks, false, true)
		if transom == Vector2.ZERO:
			low = band[0]
			continue
		for i in steps:  # the transom
			var a := rows[i][0]
			var c := rows[i + 1][0]
			mesh.quad(Vector3(-a.x, a.y, a.z), a, c, Vector3(-c.x, c.y, c.z), looks[i])
		low = band[0]


## The bulb before the stem, just awash.
func bulb(mesh: ShipMesh, colour: Color, long: float, radius: float, middle: float) -> void:
	var rows: Array[PackedVector3Array] = []
	var looks: Array[Color] = []
	var from := stem(0.0) + 7.0
	for i in 10:
		var t := 1.0 - (1.0 - i / 9.0) ** 1.8
		var r := radius * sqrt(maxf(1.0 - t ** 2.6, 0.0))
		var line := PackedVector3Array()
		for k in 13:
			var a := TAU * k / 12.0
			line.append(Vector3(cos(a) * r * 0.8, middle + sin(a) * r, from - t * (long + 7.0)))
		rows.append(line)
		looks.append(ShipMesh.look(colour, ShipMesh.Kind.SHELL))
	mesh.extra = 0.5
	mesh.skin(rows, looks, true, true)


## Her body below a deck in pieces that are convex, for boats to run against and feet to stand on.
func solids(deck: float, count: int) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for i in count:
		var points := PackedVector3Array()
		for k in 4:
			var s := spread((i + k / 3.0) / count)
			for y: float in [-3.0, 0.0, deck * 0.5, deck]:
				var z := lerpf(stem(y), stern(y), s)
				var x := wide(y, z)
				points.append(Vector3(x, y, z))
				points.append(Vector3(-x, y, z))
		out.append(points)
	return out
