class_name Ballistics
extends RefCounted
## Resolves a shot or swing into hits. Layers: world, characters, vehicles, props.

const MASK := 0b1111
const SILL := 0.62  # of a car's height: above it there is glass, as for VehicleDamage
const SWATH := 14.0  # metres to the side of the aim in which a pellet may still find somebody


## Returns one dictionary per pellet: from, to, hit, normal, collider, and `person` if it met somebody in a vehicle.
static func fire(weapon: Weapon, space: PhysicsDirectSpaceState3D, from: Vector3, aim: Vector3, shooter: Node3D,
		rng: RandomNumberGenerator, steadiness := 1.0, exclude: Array[RID] = []) -> Array[Dictionary]:
	var traces: Array[Dictionary] = []
	var forward := aim.normalized()
	var across := forward.cross(Vector3.UP if absf(forward.y) < 0.99 else Vector3.RIGHT).normalized()
	var up := across.cross(forward)
	var cone := (weapon.spread + weapon.heat) * steadiness
	var seats: Array[Car] = []
	if not weapon.is_melee():
		seats = _seats_near(from, forward, weapon.reach, exclude)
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
		var seat := _first_seat(seats, from, query.to, hit)
		if seat is Bike:  # a rider sits in the open: the shot goes no further
			var at := Occupant.met(seat, from, query.to)
			trace.merge({"to": at, "hit": true, "normal": -way, "collider": seat, "person": true}, true)
			Occupant.strike(seat, DamageInfo.make(weapon.damage_at(from.distance_to(at)), &"bullet", at, way, shooter))
			traces.append(trace)
			continue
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
			if seat:  # through the glass
				trace.person = true
				Occupant.strike(seat, DamageInfo.make(amount, &"bullet", hit.position, way, shooter))
		traces.append(trace)
	return traces


## Vehicles along the aim with somebody in them whom the computer put there. They have no body of their own for a ray to meet.
static func _seats_near(from: Vector3, forward: Vector3, reach: float, exclude: Array[RID]) -> Array[Car]:
	var out: Array[Car] = []
	for node in (Engine.get_main_loop() as SceneTree).get_nodes_in_group("vehicles"):
		var car := node as Car
		if car == null or Occupant.of(car) == null or exclude.has(car.get_rid()):
			continue
		var way := car.global_position - from
		var along := way.dot(forward)
		if along > -car.body_size.z and along < reach + car.body_size.z and (way - forward * along).length() < SWATH:
			out.append(car)
	return out


## The one whose driver or rider this shot meets: riders before anything else that it would hit, those in a car only through its own glass.
static func _first_seat(seats: Array[Car], from: Vector3, to: Vector3, hit: Dictionary) -> Car:
	var best := from.distance_to(hit.position) if not hit.is_empty() else INF
	var out: Car = null
	for car in seats:
		if not car is Bike and (hit.is_empty() or hit.collider != car or car.to_local(hit.position).y < car.spec.body_size.y * SILL):
			continue
		var at := Occupant.met(car, from, to)
		if not at.is_finite():
			continue
		if car is Bike:
			if hit.get("collider") != car and from.distance_to(at) > best:
				continue
			best = from.distance_to(at)
		elif out is Bike:
			continue  # somebody on a motorcycle was in the way
		out = car
	return out
