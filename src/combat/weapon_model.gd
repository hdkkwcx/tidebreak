class_name WeaponModel
extends Node3D
## The weapon in a character's hand: built by tools/blender/build_weapons.py, with its slide, pump or bolt and its magazine moving here.
## Origin at the grip, barrel along -Z, +Y up.

const SHOWN := 70.0
const HEARD := 25.0  # cases and magazines are only worth throwing this near the camera

## How each one works. back: travel of the slide in metres. after, out, home: seconds before it moves, going back and coming forward.
## butt: middle of the shoulder rest, for weapons held with both arms. case: what a shot leaves behind.
const WORKS := {
	&"wrench": {},
	&"pistol": {"back": 0.030, "after": 0.0, "out": 0.03, "home": 0.06, "case": &"case", "locks": true},
	&"shotgun": {"back": 0.085, "after": 0.20, "out": 0.13, "home": 0.15, "case": &"shell", "butt": Vector3(0, -0.012, 0.346)},
	&"smg": {"back": 0.040, "after": 0.0, "out": 0.025, "home": 0.045, "case": &"case", "butt": Vector3(0, 0.0, 0.283)},
	&"rifle": {"back": 0.048, "after": 0.0, "out": 0.03, "home": 0.055, "case": &"long_case", "butt": Vector3(0, 0.004, 0.306)},
}

static var _material: ShaderMaterial
static var _meshes: Dictionary[StringName, ArrayMesh] = {}

var id := &""
## Where the left palm goes, moving with the pump. Local to the weapon.
var hold := Vector3.ZERO

var _marks: Dictionary[StringName, Vector3] = {}
var _slide: Node3D
var _magazine: Node3D
var _cycle := -1.0  # seconds since the shot, or below 0 when nothing moves
var _thrown := true
var _locked := false
var _swap := -1.0  # share of a pistol's reload done, or below 0
var _swap_rate := 1.0


## Puts a weapon in someone's hand, replacing whatever was there. Fists leave it empty.
static func give(person: CharacterModel, weapon: StringName) -> WeaponModel:
	var hand := person.hand_attachment()
	for old in hand.get_children():
		if old is WeaponModel:
			hand.remove_child(old)
			old.queue_free()
	person.weapon = null
	if not WORKS.has(weapon):
		return null
	var model := WeaponModel.new()
	model.id = weapon
	model._build()
	hand.add_child(model)
	person.weapon = model
	return model


static func look() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://src/combat/weapon.gdshader")
	return _material


func _build() -> void:
	var source: Node = (load("res://assets/weapons/%s.glb" % id) as PackedScene).instantiate()
	for child in source.get_children():
		var part := child as MeshInstance3D
		if part == null:
			_marks[child.name] = (child as Node3D).position
			continue
		source.remove_child(part)
		part.owner = null
		part.material_override = look()
		part.visibility_range_end = SHOWN
		add_child(part)
		if part.name == &"Slide":
			_slide = part
		elif part.name == &"Magazine":
			_magazine = part
			part.visible = id != &"shotgun"  # there it is the shell in her fingers
	source.free()
	hold = _marks.get(&"Hold", Vector3.ZERO)


func _ready() -> void:
	set_process(false)  # only while something moves


func is_long() -> bool:
	return WORKS[id].has("butt")


func butt() -> Vector3:
	return WORKS[id].butt


func mark(name_: StringName) -> Vector3:
	return _marks.get(name_, Vector3.ZERO)


func muzzle() -> Vector3:
	return global_transform * mark(&"Muzzle")


# ---- moving parts ----------------------------------------------------------------------------------------------------

## A shot: the slide runs back, throws the case and comes home, or stays back on an empty pistol.
func fired(last := false) -> void:
	if _slide == null:
		return
	_cycle = 0.0
	_thrown = false
	_locked = last and WORKS[id].get("locks", false)
	set_process(true)


## A fresh magazine for a pistol, along with the clip that moves her hands. Long guns are loaded by CharacterPoser.
func swap_magazine(seconds: float) -> void:
	_swap = 0.0
	_swap_rate = 1.0 / maxf(seconds, 0.1)
	set_process(true)


func _swapping(delta: float) -> void:
	var before := _swap
	_swap += delta * _swap_rate
	if before < 0.18 and _swap >= 0.18:
		set_magazine(false)
		drop_magazine()
	elif before < 0.55 and _swap >= 0.55:
		set_magazine(true)
	elif before < 0.84 and _swap >= 0.84:
		_locked = false
		_draw_back(0.0)
	if _swap >= 1.0:
		_swap = -1.0
		set_process(false)


func _process(delta: float) -> void:
	if _swap >= 0.0:
		_swapping(delta)
		return
	_cycle += delta
	var work: Dictionary = WORKS[id]
	var at: float = _cycle - work.after
	if not _thrown and at >= work.out:
		_thrown = true
		throw(work.case, mark(&"Eject"))
		if id == &"shotgun" and is_inside_tree():
			AudioDirector.play_at(&"shotgun_pump", global_position)
	if at < 0.0:
		_draw_back(0.0)
	elif at < work.out:
		_draw_back(at / work.out)
	elif _locked:
		_draw_back(0.85)
		set_process(false)
	elif at < work.out + work.home:
		_draw_back(1.0 - (at - work.out) / work.home)
	else:
		_draw_back(0.0)
		set_process(false)


## 0 is forward, 1 fully back.
func _draw_back(share: float) -> void:
	if _slide == null:
		return
	var shift := Vector3.BACK * float(WORKS[id].back) * share
	_slide.position = shift
	if id == &"shotgun":
		hold = mark(&"Hold") + shift


## Works the slide by hand, at the end of a reload.
func rack(share: float) -> void:
	if not is_processing():
		_locked = false
		_draw_back(share)


func lock_open() -> void:
	if WORKS[id].get("locks", false):
		_locked = true
		_draw_back(0.85)


## Moves the magazine, or the shell in the fingers, away from its place in the weapon. Null-safe for the wrench.
func set_magazine(shown: bool, offset := Vector3.ZERO) -> void:
	if _magazine:
		_magazine.visible = shown
		_magazine.position = offset


func drop_magazine() -> void:
	throw(StringName("magazine_" + id), mark(&"Load"), 0.15)


## Sends something flying from the weapon, out to the right.
func throw(kind: StringName, from: Vector3, force := 1.0) -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null or camera.global_position.distance_to(global_position) > HEARD:
		return
	var frame := global_transform.orthonormalized()
	var way := frame.basis * Vector3(randf_range(1.7, 2.5), randf_range(0.6, 1.3), randf_range(0.2, 0.9)) * force
	Events.case_thrown.emit(kind, Transform3D(frame.basis, global_transform * from), way)


# ---- for shops -------------------------------------------------------------------------------------------------------

## The whole weapon as one mesh.
static func mesh_of(weapon: StringName) -> ArrayMesh:
	if not _meshes.has(weapon):
		var source: Node = (load("res://assets/weapons/%s.glb" % weapon) as PackedScene).instantiate()
		var tool := SurfaceTool.new()
		for part: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
			if part.name == &"Magazine" and weapon == &"shotgun":
				continue
			for i in part.mesh.get_surface_count():
				tool.append_from(part.mesh, i, part.transform)
		source.free()
		tool.set_material(look())
		_meshes[weapon] = tool.commit()
	return _meshes[weapon]


## One part of a weapon by itself, for the magazine that falls to the ground.
static func part_of(weapon: StringName, part: String) -> Mesh:
	var source: Node = (load("res://assets/weapons/%s.glb" % weapon) as PackedScene).instantiate()
	var found: Mesh = (source.get_node(part) as MeshInstance3D).mesh
	source.free()
	return found
