class_name Profile
extends RefCounted
## Everything that is saved: money, belongings, story progress, place and time.

const VERSION := 1

var money := 250
var weapons: Dictionary[StringName, Dictionary] = {}
var cars: Array[StringName] = []
var finished: Array[StringName] = []
var outfit := {}
var position := Vector3.ZERO
var hour := 8.0
var seconds_played := 0.0


func earn(amount: int) -> void:
	money += maxi(amount, 0)
	Events.money_changed.emit(money)


func spend(amount: int) -> bool:
	if amount < 0 or amount > money:
		return false
	money -= amount
	Events.money_changed.emit(money)
	return true


func finish(mission: StringName) -> void:
	if not finished.has(mission):
		finished.append(mission)


## Writes to a temporary file first and keeps the previous save as a backup.
func save(path: String) -> Error:
	var data := {
		"version": VERSION, "money": money, "weapons": weapons, "cars": cars, "finished": finished, "outfit": outfit,
		"position": position, "hour": hour, "seconds_played": seconds_played,
	}
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(var_to_str(data))
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(path + ".tmp", path)


## Loads a save, falling back to the backup if the main file is damaged. Null if neither can be read.
static func restore(path: String) -> Profile:
	for candidate: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var text := FileAccess.get_file_as_string(candidate)
		# Saves hold plain data only, never objects or scripts.
		if text.contains("Object(") or text.contains("Resource("):
			continue
		var data: Variant = str_to_var(text)
		if not data is Dictionary or data.get("version", 0) != VERSION:
			continue
		var profile := Profile.new()
		profile.money = data.money
		profile.weapons.assign(data.weapons)
		profile.cars.assign(data.cars)
		profile.finished.assign(data.finished)
		profile.outfit = data.outfit
		profile.position = data.position
		profile.hour = data.hour
		profile.seconds_played = data.seconds_played
		return profile
	return null
