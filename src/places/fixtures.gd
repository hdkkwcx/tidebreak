class_name Fixtures
extends Node
## Everything in a room that Ines can use, one spot for each. The nearest one she faces gets the button.
## Counters asks it like any other counter. It keeps quiet while the story, a chase or a drive wants her hands.

class Fixture:
	var place: StringName  # the room it is in, or empty for something out in the street
	var at: Vector3  # where she stands to use it, in the world
	var toward: Vector3  # what she looks at
	var reach := 0.9
	var words: Callable  # -> [action or empty, words], or an empty Array while there is nothing to do
	var use: Callable
	var hunted := false  # can also be used while the constables search for her

var game: Game
var all: Array[Fixture] = []
## Set while a shift is on: only its own fixtures count then.
var only: Array[Fixture] = []

## What she can do without getting up from where she sits.
var seated: Fixture

var _found: Fixture
var _asked := -1


func add(place: StringName, at: Vector3, toward: Vector3, words: Callable, use: Callable, reach := 0.9) -> Fixture:
	var made := make(place, at, toward, words, use, reach)
	all.append(made)
	return made


static func make(place: StringName, at: Vector3, toward: Vector3, words: Callable, use: Callable, reach := 0.9) -> Fixture:
	var made := Fixture.new()
	made.place = place
	made.at = at
	made.toward = toward
	made.words = words
	made.use = use
	made.reach = reach
	return made


## What she could use now, or null. Looked up once a frame.
func found() -> Fixture:
	var frame := Engine.get_process_frames() * 1000003 + Engine.get_physics_frames()
	if frame != _asked:
		_asked = frame
		_found = _find()
	return _found


func _find() -> Fixture:
	var player := game.player
	if player.car or player.health.dead or game.interface._wanted_by_story():
		return null
	if player.is_seated():
		if seated == null or game.heat.level > 0 and not seated.hunted or (seated.words.call() as Array).is_empty():
			return null
		return seated
	var best: Fixture
	var least := INF
	var here := player.global_position
	for fixture: Fixture in (all if only.is_empty() else only):
		if absf(here.x - fixture.at.x) > fixture.reach or absf(here.z - fixture.at.z) > fixture.reach or absf(here.y - fixture.at.y) > 1.2:
			continue
		if game.heat.level > 0 and not fixture.hunted:
			continue
		var away := Vector2(here.x - fixture.at.x, here.z - fixture.at.z).length()
		if away > fixture.reach:
			continue
		if game.town.is_story_room(fixture.place):
			continue
		var way := fixture.toward - here
		way.y = 0.0
		var facing := (-player.global_basis.z).dot(way.normalized()) if way.length() > 0.05 else 1.0
		var worth := away - 0.7 * facing
		if worth < least and not (fixture.words.call() as Array).is_empty():
			least = worth
			best = fixture
	return best


func is_near(_at: Vector3) -> bool:
	return found() != null


func prompt() -> Array:
	return found().words.call() if found() else []


func use() -> void:
	var fixture := found()
	if fixture == null or fixture.words.call()[0] == &"":
		return
	_asked = -1
	fixture.use.call()
