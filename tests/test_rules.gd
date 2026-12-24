extends TestCase
## Health, weapons, heat and saves.

class Target extends StaticBody3D:
	var taken := 0.0
	func take_damage(info: DamageInfo) -> void:
		taken += info.amount

class Witness extends Node:
	var silenced := false


func test_armour_absorbs_then_death_fires_once() -> void:
	var health := Health.new()
	add_child(health)
	health.armour = 35.0
	var deaths := [0]
	health.died.connect(func(_info: DamageInfo) -> void: deaths[0] += 1)
	health.take_damage(DamageInfo.make(50.0, &"bullet", Vector3.ZERO, Vector3.FORWARD))
	check(is_equal_approx(health.current, 85.0) and is_zero_approx(health.armour), "health %.1f armour %.1f" % [health.current, health.armour])
	health.take_damage(DamageInfo.make(500.0, &"fall", Vector3.ZERO, Vector3.DOWN))
	health.take_damage(DamageInfo.make(500.0, &"fall", Vector3.ZERO, Vector3.DOWN))
	check(health.dead and deaths[0] == 1, "died %d times" % deaths[0])


func test_weapon_rate_magazine_and_reload() -> void:
	var pistol := Weapon.make(&"pistol")
	pistol.reserve = 5
	check(pistol.try_fire() and not pistol.try_fire(), "rate of fire not limited")
	var fired := 1
	for i in 600:
		pistol.tick(1.0 / 120.0)
		if pistol.try_fire():
			fired += 1
	check(fired == 12 and pistol.loaded == 0, "fired %d" % fired)
	check(pistol.start_reload() and not pistol.try_fire(), "fired while reloading")
	pistol.tick(2.0)
	check(pistol.loaded == 5 and pistol.reserve == 0, "reloaded %d, kept %d" % [pistol.loaded, pistol.reserve])
	check(pistol.damage_at(90.0) < pistol.damage_at(10.0), "no falloff")


func test_shots_hit_what_they_aim_at() -> void:
	var target := Target.new()
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	target.add_child(collider)
	target.position = Vector3(0, 1, -10)
	add_child(target)
	await physics_frames(2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var space := target.get_world_3d().direct_space_state
	var rifle := Weapon.make(&"rifle")
	Ballistics.fire(rifle, space, Vector3(0, 1, 0), Vector3.FORWARD, null, rng)
	check(is_equal_approx(target.taken, rifle.damage), "took %.1f" % target.taken)
	Ballistics.fire(rifle, space, Vector3(0, 1, 0), Vector3.RIGHT, null, rng)
	check(is_equal_approx(target.taken, rifle.damage), "hit while aiming away")


func test_heat_needs_a_witness_who_finishes_the_call() -> void:
	var heat := Heat.new()
	add_child(heat)
	Events.crime_committed.emit(&"theft", Vector3.ZERO, 5.0)
	heat.advance(20.0, Vector3.ZERO)
	check(heat.level == 0, "unseen crime raised heat")
	var witness := Witness.new()
	add_child(witness)
	heat.find_witnesses = func(_at: Vector3, _range: float) -> Array: return [witness]
	Events.crime_committed.emit(&"theft", Vector3.ZERO, 5.0)
	heat.advance(1.0, Vector3.ZERO)
	witness.silenced = true
	heat.advance(20.0, Vector3.ZERO)
	check(heat.level == 0, "silenced witness still reported")
	witness.silenced = false
	Events.crime_committed.emit(&"theft", Vector3.ZERO, 5.0)
	heat.advance(Heat.CALL_TIME + 0.1, Vector3.ZERO)
	check(heat.level == 2, "level %d after a report" % heat.level)


func test_leaving_the_search_area_ends_the_chase_sooner() -> void:
	var heat := Heat.new()
	add_child(heat)
	var officer := Node.new()
	officer.add_to_group("police")
	add_child(officer)
	heat.find_witnesses = func(_at: Vector3, _range: float) -> Array: return [officer]
	var seconds: Array[float] = []
	for where: Vector3 in [Vector3.ZERO, Vector3(500, 0, 0)]:
		Events.crime_committed.emit(&"assault", Vector3.ZERO, 5.0)
		check(heat.level == 2, "an officer's sighting should count at once")
		var time := 0.0
		while heat.level > 0 and time < 200.0:
			heat.advance(0.1, where)
			time += 0.1
		seconds.append(time)
	check(seconds[1] < seconds[0] * 0.6, "inside %.0f s, outside %.0f s" % seconds)


func test_save_round_trip_and_backup() -> void:
	var path := "user://test_profile.save"
	var profile := Profile.new()
	check(not profile.spend(9999) and profile.spend(50), "spending rules")
	profile.position = Vector3(12.5, 3.0, -80.25)
	profile.weapons[&"pistol"] = {"loaded": 7, "reserve": 24}
	profile.finish(&"slack_water")
	check(profile.save(path) == OK, "first save failed")
	check(profile.save(path) == OK, "second save failed")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{ damaged")
	file.close()
	var loaded := Profile.restore(path)
	check(loaded != null, "backup not used")
	if loaded:
		check(loaded.money == 200 and loaded.position == profile.position, "money or position lost")
		check(loaded.weapons[&"pistol"].reserve == 24 and loaded.finished == [&"slack_water"], "belongings lost")
	for suffix: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(path + suffix)
