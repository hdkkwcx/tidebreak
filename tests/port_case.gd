class_name PortCase
extends SkelmarCase
## Helpers for the houses of Tarrowmouth: places are given in the space of a plot.


func _site(id: StringName) -> WorldMap.Site:
	for site in _world.skelmar.map.sites:
		if site.id == id:
			return site
	return null


## Loads the plot and puts her on it.
func _put(site: WorldMap.Site, at: Vector3) -> void:
	_world.load_around(site.middle())
	_world.game.prepare_ground.call(site.front * at)
	_world.game.player.place(site.front * Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.3))
	await physics_frames(30)


func _here(site: WorldMap.Site) -> Vector3:
	return site.front.affine_inverse() * _world.game.player.global_position


## Walks her from point to point in straight lines. Says where she got stuck, or nothing.
func _walk(site: WorldMap.Site, points: Array, frames := 2400) -> String:
	var player := _world.game.player
	for to: Vector3 in points:
		var goal := site.front * to
		Input.action_press("move_forward")
		for i in frames:
			var way := goal - player.global_position
			way.y = 0.0
			if way.length() < 0.35:
				break
			player.rig.yaw = atan2(-way.x, -way.z)
			await get_tree().physics_frame
		Input.action_release("move_forward")
		await physics_frames(20)
		var left := _here(site) - to
		if Vector2(left.x, left.z).length() > 1.0:
			return "stuck at %s on the way to %s" % [_here(site), to]
		if absf(left.y) > 0.5:
			return "at %s, and not at the height of %s" % [_here(site), to]
	return ""


## Every half metre of a line over the floor has room for somebody as wide as she is.
func _blocked(site: WorldMap.Site, from: Vector3, to: Vector3) -> String:
	var count := int(from.distance_to(to) / 0.5) + 1
	for i in count + 1:
		var at := from.lerp(to, float(i) / count)
		var what := _is_free(site.front * at)
		if what != "":
			return "%s stands at %s" % [what, at]
	return ""
