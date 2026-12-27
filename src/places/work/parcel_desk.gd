class_name ParcelDesk
extends TownPart
## The rack of parcels in both garages, Coldwell's and Dray's. Whoever takes the list from it gets a loaded van.

const AT: Array[StringName] = [&"garage", &"landfall_garage"]
const SPOT := [-5.9, 3.3, -7.0, 3.3]  # before the rack that Interiors draws in every garage

var _fitted: Dictionary[StringName, bool] = {}
var _wait := 0.0


func fit(rooms: Dictionary) -> void:
	for place in AT:
		if rooms.has(place) and not _fitted.has(place):
			_fitted[place] = true
			town._spot(place, SPOT, _words, set_out.bind(place), 1.1)


## Dray's garage is there only once the second island is.
func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0 and game.map:
		_wait = 2.0
		if _fitted.size() < AT.size():
			fit(game.map.interiors)


func _words() -> Array:
	if town.is_busy():
		return []
	if game.director.mission or town.drive:
		return [&"", "Parcels, for when the job in hand is done"]
	return [&"interact", "Take out a parcel round (%s)" % Careers.title(town.book, &"parcels").to_lower()]


func set_out(place: StringName) -> void:
	if town.drive or game.director.mission:
		return
	var drive := ParcelRound.new()
	drive.kind = &"parcels"
	drive.from = place
	town.begin_drive(drive)
	drive.begin()


## For pictures: a round under way, two doors done.
func show_round() -> void:
	if town.drive:
		game.director.abandon()
		await town.talk_over()
	set_out(&"garage")
	var drive := town.drive as ParcelRound
	game.player.enter_car(drive.car)
	game.player.rig.yaw = drive.car.rotation.y
	drive.mission.begin(1)
	drive.mission.begin(2)
	drive.feel.level = 0.83
