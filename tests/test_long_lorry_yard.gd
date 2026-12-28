extends LongCase
## What one does with it in a yard: back into a bay with keys alone, uncouple, drive off, come back and couple, be set down elsewhere.


func test_backs_into_a_bay_with_keys() -> void:
	for side: float in [-1.0, 1.0]:
		ground()
		pair()
		# The bay's mouth is 34 m behind the trailer's tail and 7 m to one side; it is 3.6 m wide.
		var bay := Vector3(7.0 * side, 0, 55.0)
		await hold(1.0, 0.0, 0.0)
		var seconds := 0.0
		var folded := 0.0
		var presses := 0
		var last := 0.0
		while (trailer.global_transform * Vector3(0, 0, 4.8)).z < bay.z + 8.0 and seconds < 120.0:
			# As a player does: look along the box, press left or right for a moment, let go when it points where it should.
			var tail := trailer.global_transform * Vector3(0, 0, 2.95)
			var aim := clampf((bay.x - tail.x) * 0.10, -0.42, 0.42)
			var now := atan2(trailer.global_basis.z.x, trailer.global_basis.z.z)
			var bend := tractor.fold()
			var off := aim - now - bend * 0.55  # it goes on turning for as long as they are folded
			var wish := 0.0 if absf(off) < 0.05 else -signf(off)
			if wish != last and wish != 0.0:
				presses += 1
			last = wish
			await hold(0.15, 0.0, 0.5 if tractor.speed > -2.2 else 0.0, wish)
			seconds += 0.15
			folded = maxf(folded, absf(rad_to_deg(bend)))
		await brakes_until_still()
		var nose := trailer.global_transform * Vector3(0, 0, -4.8)
		var end := trailer.global_transform * Vector3(0, 0, 4.8)
		print("     bay %.0f m to the side: %.0f s, %d presses, folded %.0f degrees at most, in the bay %.2f and %.2f m off its middle" % [bay.x, seconds, presses, folded, nose.x - bay.x, end.x - bay.x])
		check(absf(end.x - bay.x) < 0.55 and absf(nose.x - bay.x) < 0.75, "it missed the bay by %.2f m" % (end.x - bay.x))
		check(folded < 50.0, "it folded %.0f degrees" % folded)
		await clear()


func test_the_tail_goes_the_other_way() -> void:
	ground()
	pair()
	await hold(1.0, 0.0, 0.0)
	await hold(8.0, 0.0, 0.6, 1.0)
	var tail := trailer.global_transform * Vector3(0, 0, 4.8)
	print("     right held in reverse: tail %.1f m to the left, folded %.0f degrees" % [-tail.x, rad_to_deg(tractor.fold())])
	check(tail.x < -0.8, "the tail went %.1f m to the right" % tail.x)


func test_lets_go_and_catches_again() -> void:
	ground()
	pair()
	await hold(3.0, 0.0, 0.0, 0.0, true)
	var place := trailer.global_position
	tractor.uncouple()
	await hold(3.0, 0.0, 0.0, 0.0, true)
	check(tractor.trailer == null and not trailer.is_coupled(), "they still hang together")
	await hold(3.0, 0.4, 0.0)
	print("     let go: trailer moved %.3f m, stands %.3f high, tractor is %.1f m on" % [trailer.global_position.distance_to(place), trailer.global_position.y, tractor.global_position.distance_to(place)])
	check(trailer.global_position.distance_to(place) < 0.05, "the tractor dragged it along")
	check(absf(trailer.global_position.y) < 0.04 and trailer.legs == 1.0, "it does not stand on its legs")
	check(trailer.damage.panel_state(&"BumperR") == 0 and trailer.health == trailer.spec.health and tractor.health == tractor.spec.health, "parting did damage")
	check(tractor.under() == null, "it could be coupled from here")
	await brakes_until_still()
	# Back under it, a hand's breadth off the middle.
	for i in 40 * TICKS:
		if tractor.under():
			break
		var gap := trailer.pin().z - tractor.plate().z
		await hold(1.0 / TICKS, 0.0, 0.4 if tractor.speed > -clampf(gap, 0.4, 2.0) and gap > 0.15 else 0.0, 0.0, gap <= 0.15)
	check(tractor.under() == trailer, "the pin does not meet the plate: %s, %s" % [tractor.global_transform.affine_inverse() * trailer.pin(), tractor.refusal(trailer)])
	if tractor.under() == null:
		return
	tractor.couple(trailer)
	fastest = 0.0
	await hold(3.0, 0.0, 0.0, 0.0, true)
	print("     caught again: moved %.3f m, at %.2f m/s at most, legs %.1f" % [trailer.global_position.distance_to(place), fastest, trailer.legs])
	check(fastest < 1.6, "catching it gave a jolt of %.1f m/s" % fastest)
	check(trailer.legs == 0.0 and trailer.on_legs == 0.0, "its legs are still down")
	place = trailer.global_position
	await hold(5.0, 1.0, 0.0)
	check(trailer.global_position.distance_to(place) > 8.0 and worst_gap < 0.03, "it does not follow")


func test_does_not_catch_what_it_should_not() -> void:
	ground()
	pair()
	await hold(2.0, 0.0, 0.0, 0.0, true)
	tractor.uncouple()
	await hold(3.0, 0.0, 0.0, 0.0, true)
	check(tractor.under() == trailer, "it could not be coupled where it was let go")
	tractor.linear_velocity = Vector3(0, 0, -2.0)
	check(tractor.refusal(trailer) == "moving", "coupled on the move")
	tractor.linear_velocity = Vector3.ZERO
	trailer.damage.burn_down()
	check(tractor.under() == null, "coupled a wreck")


func test_set_down_elsewhere_the_trailer_comes_along() -> void:
	ground()
	pair()
	await hold(1.0, 0.0, 0.0)
	await reach_speed(10.0)
	fastest = 0.0
	worst_gap = 0.0
	var spots: Array[Transform3D] = [Transform3D(Basis(Vector3.UP, 2.0), Vector3(300, 0.4, -500)), Transform3D(Basis(Vector3.UP, -0.7), Vector3(-900, 0.35, 800)), Transform3D(Basis.IDENTITY, Vector3(0, 0.8, 0))]
	for at in spots:
		tractor.global_transform = at
		tractor.linear_velocity = Vector3.ZERO
		tractor.angular_velocity = Vector3.ZERO
		tractor.reset_physics_interpolation()
		await hold(2.5, 0.0, 0.0, 0.0, true)
		check(tractor.trailer == trailer and tractor.global_position.distance_to(at.origin) < 1.0, "it did not stay where it was put: %s" % tractor.global_position)
		check(absf(tractor.fold()) < 0.05 and tractor.health == tractor.spec.health and trailer.health == trailer.spec.health, "folded %.0f degrees, or damaged" % rad_to_deg(tractor.fold()))
	print("     set down three times: fastest %.1f m/s, gap %.3f m" % [fastest, worst_gap])
	check(fastest < 4.5 and worst_gap < 0.05, "it was flung: %.1f m/s, %.2f m apart" % [fastest, worst_gap])
	# Held still by the game, and let go again.
	tractor.freeze = true
	await hold(2.0, 0.0, 0.0, 0.0, true)
	fastest = 0.0
	tractor.freeze = false
	await hold(2.0, 0.0, 0.0, 0.0, true)
	check(fastest < 0.1, "thawing gave it %.2f m/s" % fastest)


func test_a_lost_tractor_leaves_a_trailer_that_stands() -> void:
	ground()
	pair()
	await hold(2.0, 0.0, 0.0, 0.0, true)
	tractor.queue_free()
	await physics_frames(3 * TICKS)
	check(not trailer.is_coupled() and trailer.legs == 1.0 and absf(trailer.global_position.y) < 0.05 and trailer.linear_velocity.length() < 0.05, "it does not stand by itself: %.2f high" % trailer.global_position.y)


func test_damage_and_loss() -> void:
	ground()
	pair()
	await hold(1.0, 0.0, 0.0)
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3, 6, 3)
	collider.shape = shape
	wall.add_child(collider)
	wall.position = Vector3(0, 3, 26)
	add_child(wall)
	await hold(9.0, 0.0, 1.0)
	print("     backed into a pillar: trailer %.0f of %.0f, tractor %.0f" % [trailer.health, trailer.spec.health, tractor.health])
	check(trailer.health < trailer.spec.health and tractor.health == tractor.spec.health, "a pillar does it no harm")
	fastest = 0.0
	trailer.take_damage(DamageInfo.make(5000.0, &"fire", trailer.global_position, Vector3.UP, null))
	check(trailer.damage.burning, "it does not burn")
	await hold(9.0, 0.0, 0.0, 0.0, true)
	check(trailer.wrecked and tractor.trailer == null, "a burnt out trailer still hangs on")
	print("     burnt out: fastest %.1f m/s, tractor %.0f" % [fastest, tractor.health])
	check(fastest < 9.0, "the blast flung it at %.0f m/s" % fastest)


## Up the steepest road there is, a tenth, it sets off from standing and crawls; a gentle hill it takes at half its speed.
func test_it_climbs_slowly() -> void:
	for rise: float in [0.05, 0.1]:
		var slope := atan(rise)
		ground(slope)
		pair(Transform3D(Basis(Vector3.RIGHT, slope), Vector3.ZERO))
		await hold(1.0, 0.0, 0.0, 0.0, true)
		var from := tractor.global_position
		await hold(40.0, 1.0, 0.0)
		print("     up %.0f%%: %.0f km/h after 40 s and %.0f m" % [rise * 100.0, tractor.speed * 3.6, from.distance_to(tractor.global_position)])
		check(tractor.speed > (12.0 if rise < 0.08 else 6.0), "it hardly gets up a slope of %.0f%%: %.1f m/s" % [rise * 100.0, tractor.speed])
		check(tractor.speed < (24.0 if rise < 0.08 else 17.0), "it storms up a slope of %.0f%%: %.1f m/s" % [rise * 100.0, tractor.speed])
		check(tractor.trailer == trailer and worst_gap < 0.05, "%.3f m apart" % worst_gap)
		await clear()


## Held fast in the middle of a bend, folded, and let go again: they go on as they stood.
func test_frozen_and_thawed() -> void:
	ground()
	pair()
	await hold(6.0, 0.7, 0.0, 1.0)
	var bend := tractor.fold()
	var from := tractor.global_position
	for one: Car in [tractor, trailer]:
		one.linear_velocity = Vector3.ZERO
		one.angular_velocity = Vector3.ZERO
		one.freeze = true
	await physics_frames(TICKS * 3)
	check(tractor.global_position.distance_to(from) < 0.1 and absf(tractor.fold() - bend) < 0.05, "they move %.2f m though they are held" % tractor.global_position.distance_to(from))
	tractor.freeze = false
	trailer.freeze = false
	fastest = 0.0
	worst_gap = 0.0
	await hold(3.0, 0.0, 0.0, 0.0, true)
	print("     thawed: fastest %.2f m/s, %.3f m apart, folded %.0f degrees" % [fastest, worst_gap, rad_to_deg(tractor.fold())])
	check(fastest < 0.6 and worst_gap < 0.03, "a jolt of %.2f m/s when they are let go, %.3f m apart" % [fastest, worst_gap])
	await hold(3.0, 1.0, 0.0)
	check(tractor.speed > 2.0 and tractor.trailer == trailer, "it does not go on, %.1f m/s" % tractor.speed)
	await clear()
