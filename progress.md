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

## In parallel worktrees (branches `worktree-agent-*`)
City, vehicles, characters and audio. Merge each one only after reading its report, running all tests and looking at its captures.

## Done on main, not yet wired into play
- Health, weapons and hit resolution (`src/combat`), witness-based heat (`src/police/heat.gd`), saves (`src/economy/profile.gd`),
  mission runner with checkpoints (`src/missions/mission.gd`).

## Characters: choice for the user
- The user's Universal Base Characters pack (CC0, two stylised bodies, no clothes) is being dressed and tested as one body set.
- A MakeHuman-based CC0 set (dressed, varied, more realistic) is the other. Matching captures will let the user choose.

## Playable now
- `godot --path . res://scenes/sandbox.tscn`: traffic, pedestrians, combat, heat, constables, arrest and hospital.
- Story and missions are written (`docs/STORY.md`, `src/missions/story.gd`) and run in the sandbox through `src/missions/mission_director.gd`.
  Only mission 1 and one guard fight have been tested in the world; the rest are tested as logic and need the real city.

## Next
- Weather effects, police AI, enemy AI, menus and phone. Traffic, signals, day cycle, pedestrians, population streaming and the HUD are done and tested.
- Then merge the four branches, build the main game scene and write the 8 missions against real places.
