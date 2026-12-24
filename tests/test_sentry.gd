extends TestCase
## Guards on watch: what they notice, what they miss, and how the alarm spreads.

const TICKS := 120


class Walker extends CharacterBody3D:
	var height := 1.78
	func take_damage(_info: DamageInfo) -> void:
		pass


func _floor() -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(80, 1, 80)
	collider.shape = shape
	collider.position.y = -0.5
	body.add_child(collider)
	add_child(body)


## Stands at the origin looking along -Z.
func _sentry(suspect: Node3D) -> Sentry:
	var man := Sentry.new()
	man.suspect = suspect
	man.weapon = Weapon.make(&"wrench")
	add_child(man)
	return man


func _walker(at: Vector3) -> Walker:
	var walker := Walker.new()
	walker.position = at
	add_child(walker)
	return walker


func test_sees_ahead_by_degrees_and_not_behind() -> void:
	_floor()
	var ahead := _walker(Vector3(0, 0, -9))
	var man := _sentry(ahead)
	await physics_frames(TICKS / 3)
	check(man.notice > 0.05 and man.notice < 0.9, "noticed %.2f after a third of a second at 9 m" % man.notice)
	await physics_frames(TICKS * 3)
	check(man.watch == Sentry.Watch.ALARM, "never raised the alarm")
	var behind := _walker(Vector3(30, 0, 6))
	var other := _sentry(behind)
	other.position = Vector3(30, 0, 0)
	await physics_frames(TICKS * 3)
	check(other.notice == 0.0, "noticed %.2f of someone standing behind" % other.notice)
	check(Sentry.rate(8.0, true, 1.0) < Sentry.rate(8.0, false, 1.0) and Sentry.rate(8.0, false, 6.0) > Sentry.rate(8.0, false, 1.0), "posture and pace make no difference")


func test_a_bench_hides_someone_who_crouches() -> void:
	_floor()
	var bench := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4, 1.28, 0.2)
	collider.shape = shape
	collider.position.y = 0.64
	bench.add_child(collider)
	bench.position = Vector3(0, 0, -7.2)
	add_child(bench)
	var low := _walker(Vector3(0, 0, -8))
	low.height = 1.12
	var man := _sentry(low)
	await physics_frames(TICKS * 2)
	check(man.notice == 0.0, "saw her through a bench: %.2f" % man.notice)
	low.height = 1.78
	await physics_frames(TICKS)
	check(man.notice > 0.2, "missed her standing up: %.2f" % man.notice)


func test_running_feet_turn_his_head_but_do_not_give_her_away() -> void:
	_floor()
	var runner := _walker(Vector3(0, 0, 9))
	runner.velocity = Vector3(6, 0, 0)
	var man := _sentry(runner)
	man.set_physics_process(false)
	for i in TICKS * 2:
		man._listen(1.0 / TICKS)
	check(man.notice > Sentry.CURIOUS and man.notice <= Sentry.HEARD_LIMIT + 0.02, "noise alone noticed %.2f" % man.notice)
	man.notice = 0.0
	runner.velocity = Vector3(1.6, 0, 0)
	for i in TICKS * 2:
		man._listen(1.0 / TICKS)
	check(man.notice == 0.0, "heard her creeping")


func test_a_blow_from_behind_settles_it_and_a_body_raises_the_alarm() -> void:
	_floor()
	var ines := _walker(Vector3(0, 0, 1.2))
	ines.height = 1.12
	var man := _sentry(ines)
	await physics_frames(5)
	man.take_damage(DamageInfo.make(28.0, &"blunt", man.global_position, Vector3.FORWARD, ines))
	check(man.health.dead and man.watch != Sentry.Watch.ALARM, "still standing with %.0f health" % man.health.current)
	var other := _sentry(ines)
	other.position = Vector3(0, 0, 8)
	other.others = [man, other]
	ines.global_position = Vector3(0, 0, 20)
	await physics_frames(TICKS)
	check(other.watch == Sentry.Watch.ALARM, "walked past a man on the floor")


func test_the_street_is_nobodys_business() -> void:
	_floor()
	var man := _sentry(_walker(Vector3(0, 0, -5)))
	man.watched = func(_at: Vector3) -> bool: return false
	await physics_frames(TICKS * 2)
	check(man.notice == 0.0, "challenged someone in the street")
