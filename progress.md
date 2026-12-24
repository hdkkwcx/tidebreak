# Tidebreak progress

Read this first when resuming. Tidebreak is an original open-world action game: its own city (Port Maren),
lead (Ines Varga), story, look and music.

## Decisions
- Godot 4.8, typed GDScript, Forward+, Jolt physics at 120 Hz with physics interpolation.
- Cars use a custom raycast suspension on `RigidBody3D`, not `VehicleBody3D`.
- External assets must be CC0 and listed in `docs/CREDITS.md`. `tools/fetch_polyhaven.py` downloads the set in `tools/assets.json`.
- Shade is lit by the sky shader's reflection map with sunlit streets painted below its horizon, plus a constant. SDFGI was measured at
  1.1 to 1.3 ms more and left shaded streets darker and people black, so it is not used.
- Local Git only. Commit at each working step.

## Milestones
- [x] 1 Foundation
- [x] 2 Core feel (measured and tested; nobody has yet played it by hand)
- [x] 3 City: roads, districts, terrain, water, streaming
- [x] 4 Living world: traffic, pedestrians, day and night, weather, walk-in rooms
- [x] 5 Action: melee, firearms, damage, cover, climbing, swimming, enemy AI
- [x] 6 Heat: witnesses, search, foot constables, patrol cars, road blocks, arrest
- [x] 7 Story and economy: 8 missions, 5 kinds of side job, shops, garage, saves (automated play only)
- [x] 8 Presentation: HUD, minimap, title, menus, settings, full map, phone, photo mode, radio
- [ ] 9 Polish: performance, balance, full playthrough, macOS build

## Commands
- Restore assets: `python3 tools/fetch_polyhaven.py`, then `godot --headless --path . --import`
- Tests: `tests/run.sh [log file] [test_hud,test_menu]`; the second argument runs only those files
- Screenshot: `godot --path . res://scenes/capture.tscn -- --scene=res://scenes/test_block.tscn --out=captures/block.png`
- Play the test block: `godot --path . res://scenes/test_block.tscn`

## Measured
- Car: 0-100 km/h in 8.7 s, 100-0 in 31.0 m. Test block: 5.4 ms median frame.

## State of play
- `main` holds the whole game: `godot --path .` starts it in Port Maren. New work is joined and tested on the `integration` branch first.
- The city, vehicles, audio and characters branches are merged. Characters use the user's Universal Base Characters pack (CC0).
- Every test passes with no script or engine errors when merged to `main`.
- In the city: about 7.5 ms median per frame, with 26 cars and 60 people near the player.

## Known weak points
- All audio is synthesised and nobody has listened to it. Driving and shooting have only been measured, not felt by a player.
- Most buildings cannot be entered. The steering wheel does not turn. The reload animation ignores each weapon's reload time.
- Weather is not saved. AI drivers do not brake earlier in the wet.

## Capture options
`scenes/capture.tscn -- --scene=... --out=... --frames=N --hour=H --weather=<clear|cloudy|mist|rain|storm> --at=<place> --put=x,y,z --yaw=D --pitch=D
--weapon=<id> --press=aim,fire --heat=N --drive=<car>`

`--show=` opens a screen: `pause`, `settings`, `keys`, `map`, `map:lighthouse:0.5` (waypoint and zoom), `phone`, `phone:thread:sloane`, `photo`,
`shop:garage`, `waypoint:hospital`. `car:coupe` puts Ines at the wheel first; join steps with a plus: `--show=car:coupe+shop:garage`.
`--title` shows the title. `scenes/hud_preview.tscn` shows the HUD with sample values.

`scenes/city_tour.tscn -- --out=captures/tour --hour=H --only=quay,in_garage,... --at=x,z,yaw,pitch,lift;...` photographs many
places in one run. `in_`, `back_`, `till_` and `door_` before a place's name show it from inside or from the street.
