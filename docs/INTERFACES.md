# Shared contracts

Tidebreak is an original game. Everything made for it must be original too: no names, logos, characters, vehicles,
places, layouts, interface designs, dialogue or music taken from or modelled on an existing game, film, brand or real car.
External assets must be CC0 and listed in `docs/CREDITS.md` with a link.

## World
- Metres, Y up, sea level at y = 0, forward is -Z. The island fits in x and z from -1000 to 1000. North is -Z.
- Traffic drives on the right. Roads come from `RoadGraph` (`src/world/road_graph.gd`).
- Districts: `harbour` (docks, ferries, cranes), `terraces` (old stepped housing, cable cars), `exchange` (civic centre, towers),
  `ashworks` (geothermal plant, industry), `northshore` (black-sand coast, cliffs, villas).
- `WorldMap` (`src/world/world_map.gd`): `static func create(seed: int) -> WorldMap`, `height(x, z) -> float`,
  `district_at(position) -> StringName`, `graph: RoadGraph`, `places: Dictionary[StringName, Transform3D]`,
  `footpaths: Array[PackedVector3Array]`, `parking: Array[Transform3D]`. Same seed, same city. No scene nodes in this class.
- Required places: `boatyard`, `safehouse`, `police_station`, `hospital`, `garage`, `gun_shop`, `clothes_shop`, `ferry_terminal`,
  `cable_car_base`, `cable_car_top`, `power_station`, `lighthouse`.
- `City` (`src/world/city.gd`, a Node3D): `map: WorldMap`, `focus: Node3D`; streams chunks around `focus`.

## Physics layers
1 world, 2 characters, 3 vehicles, 4 props, 5 hitboxes, 6 triggers.

## Vehicles
- `Car` (`src/vehicles/car.gd`) owns the simulation. Drivers write `throttle`, `brake`, `steer`, `handbrake`.
- Models: `assets/vehicles/<id>.glb`, forward -Z, origin on the ground at the centre. Nodes: `Body`, `Glass`, `Interior`, `Wheel`
  (one wheel centred on its axle along X), `LightsFront`, `LightsRear`. The paint material is named `Paint`.
- `CarSpec` (`src/vehicles/car_spec.gd`, a Resource): id, display name, model, wheel positions and radius, handling values, price, traffic weight.

## Characters
- `CharacterModel` (`src/player/character_model.gd`, a Node3D): `static func create(look: Dictionary) -> CharacterModel`,
  `play(clip, blend, rate)`, `has_clip(clip)`, `skeleton`, `hand_attachment()`. Faces -Z. Clip names drop the `_Loop` suffix.
- Anything that can be hurt has `take_damage(info: DamageInfo) -> void`.

## Audio
- `AudioDirector` (autoload, `src/audio/audio_director.gd`): `play_at(id, position, volume_db)`, `play_ui(id)`, `set_radio(station)`,
  `next_station()`. `EngineSound` is a node added to a `Car` that follows `rpm`, `throttle` and `skid`.

## Events
Game-wide signals live in the `Events` autoload (`src/core/events.gd`).

## Working in a separate worktree
Poly Haven assets are not in Git. From a worktree, link them, then import:
`ln -s /Users/golden/gta/assets/textures assets/textures; ln -s /Users/golden/gta/assets/models assets/models; godot --headless --path . --import`
Do not commit the links. Run the tests, look at real screenshots of your work, and commit on your own branch only.
