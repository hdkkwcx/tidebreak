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
- [ ] 4 Living world: traffic, pedestrians, day/night, weather, clouds and stars done
- [ ] 5 Action: melee, firearms, damage, enemy AI done; cover to do
- [ ] 6 Heat: witnesses, search, foot constables, arrest done; police cars to do
- [ ] 7 Story and economy: all 8 missions run in the city (automated); shops, garage, saved belongings done; side jobs to do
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
- All 85 tests pass with no script or engine errors. Always run `tests/run.sh`: the plain runner cannot see script errors.
- In the city: about 7.5 ms median per frame, with 26 cars and 60 people near the player.

## Known weak points
- All audio is synthesised and nobody has listened to it. Driving and shooting have only been measured, not felt by a player.
- Shops cannot be entered. Distant towers look striped; grass is flat close up.
- The steering wheel does not turn. The reload animation ignores each weapon's reload time.

## Capture options
`scenes/capture.tscn -- --scene=... --out=... --frames=N --hour=H --weather=<clear|cloudy|mist|rain|storm> --at=<place> --yaw=D --pitch=D --weapon=<id> --press=aim,fire`

`--show=` opens a screen: `pause`, `settings`, `keys`, `map`, `map:lighthouse:0.5` (waypoint and zoom), `phone`, `phone:thread:sloane`, `photo`,
`shop:garage`, `waypoint:hospital`. `car:coupe` puts Ines at the wheel first; join steps with a plus: `--show=car:coupe+shop:garage`.
`--title` shows the title. `scenes/hud_preview.tscn` shows the HUD with sample values.

## Stopped here (usage limit, 24 Dec 2026)
- `integration` is ahead of `main` by the pursuit driver (`src/police/pursuit_driver.gd`, tests in `tests/test_pursuit.gd`).
  Not yet used by the game: `Game._dispatch` must spawn patrol cars, handle `unload` (put two constables on the street) and recycle them.
  Known failure: `test_backs_out_when_facing_a_wall`. The car backs out but cannot find its way round a 9 m wall within 30 s.
- Then: visible drivers in traffic who get out when their car is taken, roadblocks at heat 4 and up, arrest at a stopped car, cover, side jobs.
- Three agents had just started and were stopped; almost nothing was made. Start them again on: sky, weather and light
  (`day_cycle.gd`); city polish and walk-in interiors (`src/world/city*.gd`); title screen, full map, phone and shops (`src/ui`, `src/economy`).
