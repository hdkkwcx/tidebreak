extends TestCase

const TICKS := 120

class Suspect extends CharacterBody3D:
	var car: Car
	var hurt := 0.0
	func take_damage(info: DamageInfo) -> void:
		hurt += info.amount


func _box(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	body.position = at
	add_child(body)


func _scene(level: int, suspect_at: Vector3) -> Constable:
	_box(Vector3(0, -1, 0), Vector3(400, 2, 400))
	var suspect := Suspect.new()
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.8
	collider.shape = capsule
	collider.position.y = 0.9
	suspect.add_child(collider)
	suspect.collision_layer = 2
	suspect.position = suspect_at
	add_child(suspect)
	var heat := Heat.new()
	add_child(heat)
	heat.level = level
	heat.last_seen = suspect_at
	var constable := Constable.new()
	constable.heat = heat
	constable.suspect = suspect
	constable.rng.seed = 7
	constable.position.y = 0.05
	add_child(constable)
	return constable


func test_low_heat_ends_in_an_arrest_without_shots() -> void:
	var constable := _scene(1, Vector3(0, 0, -20))
	var arrests := [0]
	constable.arrested.connect(func() -> void: arrests[0] += 1)
	await physics_frames(TICKS * 7)
	check(arrests[0] >= 1, "no arrest, %.1f m away" % constable.global_position.distance_to(constable.suspect.global_position))
	check((constable.suspect as Suspect).hurt == 0.0, "shot at heat 1")


func test_high_heat_shoots_after_a_warning_beat() -> void:
	var constable := _scene(3, Vector3(0, 0, -15))
	await physics_frames(int(TICKS * 0.6))
	check(constable.weapon.loaded == 12, "fired with no warning")
	await physics_frames(TICKS * 6)
	var hurt := (constable.suspect as Suspect).hurt
	check(hurt > 0.0 and hurt < 260.0, "dealt %.0f to a still target in 6 s" % hurt)


func test_a_surrounded_player_has_time_to_react() -> void:
	var first := _scene(3, Vector3(0, 0, -12))
	var suspect := first.suspect as Suspect
	for i in 7:
		var other := Constable.new()
		other.heat = first.heat
		other.suspect = suspect
		other.rng.seed = i
		other.position = suspect.position + Vector3.FORWARD.rotated(Vector3.UP, i * 0.8) * 12.0 + Vector3.UP * 0.05
		add_child(other)
	var ticks := 0
	while suspect.hurt < 100.0 and ticks < TICKS * 30:
		await physics_frames(1)
		ticks += 1
	var seconds := float(ticks) / TICKS
	print("     eight shooters take %.1f s to down a player standing still" % seconds)
	check(seconds > 3.0 and seconds < 20.0, "it took %.1f s" % seconds)


func test_goes_round_a_wall_to_the_last_sighting() -> void:
	var constable := _scene(1, Vector3(0, 0, -24))
	_box(Vector3(0, 2, -10), Vector3(9, 4, 0.6))
	await physics_frames(TICKS * 12)
	check(constable.global_position.z < -11.0, "stuck at %s" % constable.global_position)


func test_loses_sight_and_does_not_track_through_walls() -> void:
	var constable := _scene(2, Vector3(0, 0, -30))
	_box(Vector3(0, 4, -20), Vector3(160, 8, 1))
	constable.heat.last_seen = Vector3(10, 0, 0)
	await physics_frames(TICKS * 3)
	check(constable.mood == Constable.Mood.SEARCH, "mood %d" % constable.mood)
	check(constable.heat.last_seen == Vector3(10, 0, 0), "last sighting changed without a view")
