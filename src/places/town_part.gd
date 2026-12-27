class_name TownPart
extends Node3D
## One piece of what goes on in the rooms of the town. Town owns it and asks it for what there is to use, to say and to feel.
## A new place needs no change in Town: a part of its own in Town.PARTS is enough.

var town: Town
var game: Game


## Once, with map.interiors: adds its fixtures with town._spot().
func fit(_rooms: Dictionary) -> void:
	pass


## The same with the rooms of an island that has joined later, such as Skelmar's. Each room is offered once, on Town's word that it is there.
func fit_later(_rooms: Dictionary) -> void:
	pass


## Rows for the talk with somebody, made with Town._row(). They stand before gifts.
func rows(_who: StringName) -> Array:
	return []


## True while it has her hands, so that nothing else is offered.
func is_busy() -> bool:
	return false


## A share of how much sooner a search ends while she is there: 1 changes nothing.
func ease_of_search() -> float:
	return 1.0


## Just before the game is saved.
func note() -> void:
	pass
