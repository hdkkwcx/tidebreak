class_name Ballistics
extends RefCounted
## Resolves a shot or swing into hits. Layers: world, characters, vehicles, props.

const MASK := 0b1111


## Returns one dictionary per pellet: from, to, hit, normal, collider.
static func fire(weapon: Weapon, space: PhysicsDirectSpaceState3D, from: Vector3, aim: Vector3, shooter: Node3D,
		rng: RandomNumberGenerator, steadiness := 1.0, exclude: Array[RID] = []) -> Array[Dictionary]:
	var traces: Array[Dictionary] = []
	var forward := aim.normalized()
	var across := forward.cross(Vector3.UP if absf(forward.y) < 0.99 else Vector3.RIGHT).normalized()
	var up := across.cross(forward)
	var cone := (weapon.spread + weapon.heat) * steadiness
	for i in weapon.pellets:
		var angle := rng.randf() * TAU
		var radius := sqrt(rng.randf()) * cone
		var way := (forward + (across * cos(angle) + up * sin(angle)) * radius).normalized()
		var query := PhysicsRayQueryParameters3D.create(from, from + way * weapon.reach, MASK, exclude)
		var hit := space.intersect_ray(query)
		while not hit.is_empty() and SchoolRule.spares(hit.collider):  # it passes them by, and they run
			(hit.collider as Pedestrian).flee(from)
			query.exclude = query.exclude + [hit.rid]
			hit = space.intersect_ray(query)
		var trace := {"from": from, "to": query.to, "hit": not hit.is_empty(), "normal": Vector3.UP, "collider": null, "shape": -1}
		if trace.hit:
			trace.to = hit.position
			trace.normal = hit.normal
			trace.collider = hit.collider
			trace.shape = hit.shape
			var amount := weapon.damage_at(from.distance_to(hit.position))
			var kind := &"blunt" if weapon.is_melee() else &"bullet"
			if hit.collider.has_method("take_damage"):
				hit.collider.take_damage(DamageInfo.make(amount, kind, hit.position, way, shooter))
			if hit.collider is RigidBody3D:
				hit.collider.apply_impulse(way * amount * 0.9, hit.position - hit.collider.global_position)
		traces.append(trace)
	return traces
