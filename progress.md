# Tidebreak progress

Read this first when resuming. Tidebreak is an original open-world action game: its own city (Port Maren),
lead (Ines Varga), story, look and music.

## Decisions
- Godot 4.8, typed GDScript, Forward+, Jolt physics at 120 Hz with physics interpolation.
- Cars use a custom raycast suspension on `RigidBody3D`, not `VehicleBody3D`.
- External assets must be CC0 and listed in `docs/CREDITS.md`. `tools/fetch_polyhaven.py` downloads the set in `tools/assets.json`.
- Local Git only. Commit at each working step.

## Milestones
- [x] 1 Foundation
- [ ] 2 Core feel: movement, camera, first car (working and tested; needs an original car model, character look and hands-on tuning)
- [ ] 3 City: roads, districts, terrain, water, streaming
- [ ] 4 Living world: traffic, pedestrians, day/night, weather
- [ ] 5 Action: melee, firearms, cover, damage, enemy AI
- [ ] 6 Heat system: witnesses, search, pursuit, arrest
- [ ] 7 Story and economy: 8 missions, side jobs, shops, garage, saves
- [ ] 8 Presentation: HUD, maps, phone, menus, gamepad, radio
- [ ] 9 Polish: performance, balance, full playthrough, macOS build

## Commands
- Restore assets: `python3 tools/fetch_polyhaven.py`, then `godot --headless --path . --import`
- Tests: `godot --headless --path . res://tests/runner.tscn`
- Screenshot: `godot --path . res://scenes/capture.tscn -- --scene=res://scenes/test_block.tscn --out=captures/block.png`
- Play the test block: `godot --path . res://scenes/test_block.tscn`

## Measured
- Car: 0-100 km/h in 8.7 s, 100-0 in 31.0 m. Test block: 5.4 ms median frame.

## Next
- Review the test block visually, then model the first original car and dress the characters in Blender.
- Contracts are in `docs/INTERFACES.md`. City, vehicles, characters and audio are being built in parallel worktrees, then merged and checked together.
