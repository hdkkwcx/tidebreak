class_name Brigade
extends TownPart
## The fire station of Skelmar: whoever signs the turnout sheet goes out with an engine from there. The shift is that of the
## Ashworks, and so is the grade: a fire does not ask which island she learnt it on.

const PLACE := &"fire_station"
const FLOOR_Z := 11.0  # of the site, where the hall begins
const SHEET := Vector2(2.05, 25.5 - FLOOR_Z)  # on the back wall, beside the chart of the streets
const BAY := Vector3(1.7, 0.12, 5.4 - FLOOR_Z)  # where the forecourt is level, beside the way in and the engine that is being washed


func fit_later(rooms: Dictionary) -> void:
	if rooms.has(PLACE):
		town._spot(PLACE, [SHEET.x, SHEET.y - 0.95, SHEET.x, SHEET.y], words, sign_on, 0.9)


func bay() -> Transform3D:
	return (game.map.interiors[PLACE].door as Transform3D) * Transform3D(Basis.IDENTITY, BAY)


func words() -> Array:
	if town.is_busy() or game.director.mission or town.drive or town.is_story_room(PLACE):
		return []
	return [&"interact", "Sign the turnout sheet and take a shift"]


func sign_on() -> void:
	if words().is_empty():
		return
	var shift := FireShift.from(PLACE, bay())
	shift.who = &""  # Coyle is at the other end of the bridge
	town.begin_drive(shift)
