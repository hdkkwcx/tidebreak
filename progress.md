# Tidebreak progress

Read this first when resuming. Tidebreak is an original open-world action game: its own city (Port Maren),
lead (Ines Varga), story, look and music.

## Decisions
- Godot 4.8, typed GDScript, Forward+, Jolt physics at 120 Hz with physics interpolation.
- Cars use a custom raycast suspension on `RigidBody3D`, not `VehicleBody3D`.
- External assets must be CC0 and listed in `docs/CREDITS.md`. `tools/fetch_polyhaven.py` downloads the set in `tools/assets.json`.
- Local Git only. Commit at each working step.

## Milestones
- [ ] 1 Foundation (in progress)
- [ ] 2 Core feel: movement, camera, first car
- [ ] 3 City: roads, districts, terrain, water, streaming
- [ ] 4 Living world: traffic, pedestrians, day/night, weather
- [ ] 5 Action: melee, firearms, cover, damage, enemy AI
- [ ] 6 Heat system: witnesses, search, pursuit, arrest
- [ ] 7 Story and economy: 8 missions, side jobs, shops, garage, saves
- [ ] 8 Presentation: HUD, maps, phone, menus, gamepad, radio
- [ ] 9 Polish: performance, balance, full playthrough, macOS build

## Next
- Choose the asset set, import characters and animations, add the input map, test runner and capture script.
