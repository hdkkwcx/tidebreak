class_name Cast
extends RefCounted
## What the people of the story look like when Ines meets them. Fixed seeds, so they are the same every time.

const PEOPLE := {
	&"lind": {"role": &"constable", "seed": 72},
}


static func create(who: StringName) -> CharacterModel:
	var person: Dictionary = PEOPLE[who]
	var rng := RandomNumberGenerator.new()
	rng.seed = person.seed
	return CharacterModel.create(CharacterModel.random_look(rng, person.role))
