class_name Profile
extends RefCounted
## Everything that is saved: money, belongings, story progress, place and time.

const VERSION := 1

var money := 250
var weapons: Dictionary[StringName, Dictionary] = {}
## Cars left at the garage: {type, paint: Color, health: 0 to 1, tyres}. Older saves kept only the types, in `cars`.
## `id` and `out` belong to CarDelivery: a car with `out` set is on the streets, and is back in its bay after loading.
var garage: Array[Dictionary] = []
## Boats kept at the yard: {type, paint: Color, health: 0 to 1}. They lie at its jetty.
var boats: Array[Dictionary] = []
var trawler_lost := -1  ## The day on which the Marthe Elin was taken or sunk. The next one brings another.
## Aircraft kept at her pads: {type, paint: Color, health: 0 to 1, fittings: slot -> what is fitted, pad}. Health 0 is a wreck that can be rebuilt.
var hangar: Array[Dictionary] = []
var pads: Array[StringName] = []  # pads she has paid for, see Helipads
## Races driven: id -> {best: seconds, place: best place so far, runs}.
var races: Dictionary[StringName, Dictionary] = {}
var letters: Array[int] = []  # old letter boxes opened, counted from 0
var letter_gifts := 0  # what they have brought her so far, see Letters
var masts: Array[int] = []  # radio masts of Skelmar that work again, counted from 0
var masts_found: Array[int] = []  # those she has stood below, which are on her chart
var mast_gifts := 0
var finished: Array[StringName] = []
## {"id": which outfit from Wardrobe}. Empty means her working clothes.
var outfit := {}
var wardrobe: Array[StringName] = []  # outfits bought
var armour := 0.0
var found: Array[StringName] = []  # places no chart showed until she had been there
## What Sollen Field remembers of her: the drawer she opened, when the rack was emptied, what she wore before the uniform.
var field := {}
var read: Array[StringName] = []  # messages already opened on the phone
var position := Vector3.ZERO
var hour := 8.0
var day := 0  # days since a Monday
var weather := &"clear"
var seconds_played := 0.0
## The story job in hand, as it stood at its last checkpoint: {id, step, at: Transform3D, car}. Empty when there is none.
## `car` is what MissionDirector._note_car() writes, or empty. A side job has `side` set and all its steps with it, see SideJobs.note().
var job := {}
## What the town remembers of her: friends, bag, meals, scores, hair. Plain data, read and written through TownBook.
var town := {}

## Called before saving, so the game can write down what Ines carries at that moment.
var collect := func() -> void: pass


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
	collect.call()
	var data := {
		"version": VERSION, "money": money, "weapons": weapons, "cars": [], "finished": finished, "outfit": outfit,
		"position": position, "hour": hour, "day": day, "weather": weather, "seconds_played": seconds_played,
		"garage": garage, "boats": boats, "trawler_lost": trawler_lost, "hangar": hangar, "pads": pads, "found": found, "field": field, "races": races, "letters": letters, "letter_gifts": letter_gifts, "masts": masts, "masts_found": masts_found, "mast_gifts": mast_gifts, "wardrobe": wardrobe, "armour": armour, "read": read, "job": job, "town": town,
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
		profile.garage.assign(data.get("garage", []))
		for kept in profile.garage:
			kept.erase("out")
		for type: StringName in data.cars:
			profile.garage.append({"type": type, "paint": Color.TRANSPARENT, "health": 1.0, "tyres": &"harbour"})
		profile.boats.assign(data.get("boats", []))
		profile.trawler_lost = data.get("trawler_lost", -1)
		profile.hangar.assign(data.get("hangar", []))
		profile.pads.assign(data.get("pads", []))
		profile.found.assign(data.get("found", []))
		profile.field = data.get("field", {})
		profile.races.assign(data.get("races", {}))
		profile.letters.assign(data.get("letters", []))
		profile.letter_gifts = data.get("letter_gifts", 0)
		profile.masts.assign(data.get("masts", []))
		profile.masts_found.assign(data.get("masts_found", []))
		profile.mast_gifts = data.get("mast_gifts", 0)
		profile.finished.assign(data.finished)
		profile.outfit = data.outfit
		profile.wardrobe.assign(data.get("wardrobe", []))
		profile.armour = data.get("armour", 0.0)
		profile.read.assign(data.get("read", []))
		profile.job = data.get("job", {})
		profile.town = data.get("town", {})
		profile.position = data.position
		profile.hour = data.hour
		profile.day = data.get("day", 0)
		profile.weather = data.get("weather", &"clear")
		profile.seconds_played = data.seconds_played
		return profile
	return null
