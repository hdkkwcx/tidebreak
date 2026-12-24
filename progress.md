# Tidebreak progress

Read this first when resuming. Tidebreak is an original open-world action game: its own city (Port Maren),
lead (Ines Varga), story, look and music.

## Next work list
Steps 1 to 4 from the user's first play (24 Dec 2026) are done. Ask the user how these feel in play before going further:
- Footsteps: the user picked new road, pavement and quay sounds by ear, dry and wet; sand, grass, wood, metal and water keep theirs, with no wet
  versions. Do not change them without asking. Steps now play when a foot lands (`CharacterModel.LANDINGS`): 1.6 a second at a jog, where it was 3.9.
- Wood, metal and water steps are heard in the game for the first time.
- Ringing Oduya near the safehouse, the "Hold E" bar, and story jobs that survive quitting.
- Side jobs are still lost on quitting.

Done after the user finished the story (24 Dec 2026), and not yet judged in play:
- Nothing stands on a road or junction any more: `RoadBuilder.is_off_road()` checks the whole footprint before `City._furnish()` places a thing.
- People walk up kerbs (`Footing.over_kerbs()`). Before this Ines had to jump onto pavements, and constables and guards could not follow her.
- "Shift Change": Oduya's work clothes come with a deck wrench. The dock guards there carry wrenches instead of pistols; with pistols, a player with
  only a wrench lost 10 fights of 10, and now a simple automatic player wins 30 of 30 with about two thirds of her health left.
- Guards start only where they can reach her in a straight line.
- Finished jobs can be played again from the phone (Work, Finished jobs) for a quarter of the pay.
- Cars in the garage can be sent for from the phone (Your cars) for 30 marks. A mechanic drives one through the traffic to the nearest kerb; 21 spots in
  the city took 13 to 30 s. The user decided: a delivered car goes back to its bay, with its damage, when left 250 m behind or on quitting, and it
  works during jobs unless she is wanted. "Take out" at the garage still gives up the bay.
- Traffic now looks ahead along the lane (`TrafficDriver._clear_ahead`). Before, it missed cars stopped on bends and ran into them.

## Decisions
- Godot 4.8, typed GDScript, Forward+, Jolt physics at 120 Hz with physics interpolation.
- Cars use a custom raycast suspension on `RigidBody3D`, not `VehicleBody3D`.
- External assets must be CC0 and listed in `docs/CREDITS.md`. `tools/fetch_polyhaven.py` downloads the set in `tools/assets.json`.
- Shade is lit by the sky shader's reflection map with sunlit streets painted below its horizon, plus a constant. SDFGI was measured at
  1.1 to 1.3 ms more and left shaded streets darker and people black, so it is not used.
- Local Git only. Commit at each working step.
- The sound generator runs with `~/.venvs/tidebreak-audio/bin/python tools/audio/build.py <ids>`; then import. It repeats existing files exactly.

## Milestones
- [x] 1 Foundation
- [x] 2 Core feel (measured and tested)
- [x] 3 City: roads, districts, terrain, water, streaming
- [x] 4 Living world: traffic, pedestrians, day and night, weather, walk-in rooms
- [x] 5 Action: melee, firearms, damage, cover, climbing, swimming, enemy AI
- [x] 6 Heat: witnesses, search, foot constables, patrol cars, road blocks, arrest
- [x] 7 Story and economy: 8 missions, 5 kinds of side job, shops, garage, saves (automated play only)
- [x] 8 Presentation: HUD, minimap, title, menus, settings, full map, phone, photo mode, radio
- [ ] 9 Polish: performance, balance, full playthrough, macOS build

## Commands
- Restore assets: `python3 tools/fetch_polyhaven.py`, then `godot --headless --path . --import`
- Tests: `tests/run.sh [log file] [test_hud,test_menu]`; the second argument runs only those files.
  The city delivery tests made the whole run a few minutes long. Files share no saves, so parts can run side by side, each with its own log
  (four parts: about 2 minutes)
- Dock fight, many times over: `godot --headless --fixed-fps 60 --path . res://scenes/fight_probe.tscn -- --tool=wrench --armed=wrench --times=10`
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
- All audio is synthesised, and the user has only judged the footsteps. Driving and shooting have only been measured, not felt by a player.
- Only the three shops, the boatyard and the safehouse can be entered.
- The user has finished the story (about 1 h 45 min played).
- One slow launch (about 6 minutes) was seen once during development and never explained.

## Capture options
`scenes/capture.tscn -- --scene=... --out=... --frames=N --hour=H --weather=<clear|cloudy|mist|rain|storm> --at=<place> --put=x,y,z --yaw=D --pitch=D
--weapon=<id> --press=aim,fire --heat=N --drive=<car>`

`--show=` opens a screen: `pause`, `settings`, `keys`, `map`, `map:lighthouse:0.5` (waypoint and zoom), `phone`, `phone:thread:sloane`, `photo`,
`shop:garage`, `waypoint:hospital`, `own:coupe` (puts one in the garage), `deliver` (sends for it). `car:coupe` puts Ines at the wheel first; join steps with a plus: `--show=car:coupe+shop:garage`.
`--title` shows the title. `scenes/hud_preview.tscn` shows the HUD with sample values.

`scenes/city_tour.tscn -- --out=captures/tour --hour=H --only=quay,in_garage,... --at=x,z,yaw,pitch,lift;...` photographs many
places in one run. `in_`, `back_`, `till_` and `door_` before a place's name show it from inside or from the street.

## Building the Mac app
`godot --headless --path . --export-release macOS build/Tidebreak.app` (Apple silicon, macOS 13 or later, about 1 GB). It needs the official 4.8
export templates in `~/Library/Application Support/Godot/export_templates/4.8.stable`; only `macos.zip` and `version.txt` are installed.
The app is signed ad hoc, not notarised, so another Mac will ask before opening it. `build/` is not in Git.

## Performance (24 Dec 2026, Apple M6, 1920x1080, quiet machine)
`scenes/bench.tscn -- --seconds=60 --hour=11 --weather=rain --heat=4 --pace=1.6` rides through the city and reports frame times.

| Ride | Median | 95th percentile | Worst |
|---|---|---|---|
| Day | 7.0 ms | 9.0 ms | 29 ms |
| Night, rain | 6.7 ms | 9.6 ms | 28 ms |
| Heat 4 chase | 8.4 ms | 10.4 ms | 19 ms |

The day and night rides were measured before `WarmUp` was added. It draws each effect once at the start; before it, the first burning car
stalled play for about 350 ms.
