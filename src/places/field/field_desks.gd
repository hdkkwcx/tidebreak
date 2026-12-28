class_name FieldDesks
extends Node
## What she can use on Sollen Field, by the same button as the counters: the switch of the field lights, a drawer in the registry, the racks of
## the armoury, the rail of uniforms, and the cockpit of the cargo plane.

const REACH := 1.9
const UNIFORM := &"field"
const RACK_AGAIN := 1500.0  # seconds played until the racks are full again
const RIFLE_ROUNDS := 84
const DRAWER_MONEY := 1200

var base: FieldBase
var spots: Dictionary[StringName, Vector3] = {}

var _at := &""


func _ready() -> void:
	spots = {
		&"switch": base.spot(&"field_tower", Vector3(0, FieldSites.CAB, 12.7)),
		&"drawer": base.spot(&"field_office", Vector3(-5.0, 0.05, 14.8)),
		&"rack": base.spot(&"armoury", Vector3(0, 0.05, 13.2)),
		&"rail": base.spot(&"barracks_one", Vector3(6.3, 0.05, 12.4)),
	}


func is_near(at: Vector3) -> bool:
	_at = &""
	for id in spots:
		if spots[id].distance_to(at) < REACH:
			_at = id
	if _at == &"" and base.timetable.can_be_taken(at):
		_at = &"plane"
	return _at != &""


func prompt() -> Array:
	var profile := base.game.profile
	match _at:
		&"plane":
			return [&"interact", "Climb into the cargo plane"]
		&"switch":
			return [&"interact", "Put the field lights %s" % ("out" if base.lights.burning else "on")]
		&"drawer":
			return [&"", "An empty drawer. You have read what was in it"] if profile.field.get("drawer", false) else [&"interact", "Read the file that was struck out"]
		&"rack":
			return [&"interact", "Take a rifle and %d rounds" % RIFLE_ROUNDS] if _rack_is_full() else [&"", "You have cleared this rack. It is filled again later"]
		&"rail":
			return [&"interact", "Back into your own clothes" if in_uniform() else "Put on a uniform"]
	return []


func use() -> void:
	var game := base.game
	match _at:
		&"plane":
			base.timetable.take()
		&"switch":
			base.lights.burning = not base.lights.burning
			AudioDirector.play_ui(&"ui_confirm")
			game.hud.note("Field lights", "Burning" if base.lights.burning else "Out. It is dark on the field")
		&"drawer":
			if not game.profile.field.get("drawer", false):
				game.profile.field.drawer = true
				game.profile.earn(DRAWER_MONEY)
				AudioDirector.play_ui(&"ui_open")
				Events.message.emit("File 0, struck out by order of the court: \"Sollen Field. Runway, two kilometres. Garrison, none. Cost, none. Anyone who can read this has the wrong drawer.\" An envelope lies under it.", 9.0)
		&"rack":
			if _rack_is_full():
				game.profile.field.rack = game.profile.seconds_played
				game.player.give(&"rifle", RIFLE_ROUNDS)
				AudioDirector.play_ui(&"cloth")
		&"rail":
			_change()


func _rack_is_full() -> bool:
	var taken: float = base.game.profile.field.get("rack", -INF)
	return base.game.profile.seconds_played - taken > RACK_AGAIN


func in_uniform() -> bool:
	return Wardrobe.worn(base.game.profile) == UNIFORM


func _change() -> void:
	var profile := base.game.profile
	if in_uniform():
		profile.outfit = {"id": StringName(profile.field.get("own", &"yard"))}
	else:
		profile.field.own = Wardrobe.worn(profile)
		if not profile.wardrobe.has(UNIFORM):
			profile.wardrobe.append(UNIFORM)
		profile.outfit = {"id": UNIFORM}
	base.game.player.dress(Wardrobe.look(Wardrobe.worn(profile)))
	AudioDirector.play_ui(&"cloth")
