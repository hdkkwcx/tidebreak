# Tidebreak progress

Read this first when resuming. Tidebreak is an original open-world action game: its own city (Port Maren),
lead (Ines Varga), story, look and music.

## Next work list (from the user's first play, 24 Dec 2026)
Step 1, `CLAUDE.md`, is done. The user approved steps 2 to 4.

**Step 2: footsteps on road, pavement and quay.** The user finds these three strange. They like the "slippery surface" steps, probably sand or
grass, so leave those two alone.
- [ ] Quay: `PortMaren._surface()` guesses from map position, so paved quays and yards count as grass or sand, and shop floors as stone.
  Use the ground really under her feet. `City` knows the paved share of the ground (`paved`, near `city.gd:391`).
- [ ] Road (`step_tarmac` in `tools/audio/effects_foot.py`): mostly gritty grains, close to gravel. Make it a duller, softer shoe on asphalt.
- [ ] Pavement (`step_stone`): ringing tones at 780 to 980 Hz sound glassy. Make it a short, dry tap.
- [ ] Running: `_step()` always plays heel and toe 70 to 105 ms apart. Give running its own version with one firm hit.
- [ ] Timing: `GameAudio._steps()` plays by distance covered. Play when a foot lands.
- [ ] Wet versions of these three for rain (`Weather.wetness`); steps ignore rain today.
- [ ] Use `step_wood`, `step_metal` and `step_water` where they belong; they exist but never play.

**Step 3: the Oduya call and mission clarity.** Done on the `footsteps-and-calls` branch, not yet on `main`.
- [x] "Ring Oduya from the safehouse" (last step of `dead_reckoning` in `story.gd`) only accepts holding E at the door. `Phone._ring()` does
  nothing for missions, which left the user stuck. Ringing her near the safehouse must finish it too.
- [x] Her line plays when the step begins; play it after the call.
- [x] Show "Hold E" and a progress bar on every `use` step, and fix wording that misleads in the other missions.
- [x] Save the mission and its checkpoint. Quitting in the middle loses the mission today.

**Where step 2 stands:** new sounds are written (`step()` in `effects_foot.py`) but not in the game. `tools/audio/compare_steps.py captures/footsteps`
makes the numbered comparison; run it with `~/.venvs/tidebreak-audio/bin/python`. Waiting for the user to pick by number. Then wire them in.
Measured: the animations land 2.8, 1.6 and 2.4 steps a second (walk, jog, sprint), but the game plays 2.5, 3.9 and 4.8. The quay plays grass today.

**Step 4: check and rebuild.**
- [ ] Before rebuilding, give the user a short before-and-after audio file of road, pavement and quay, walking and running, and wait for approval.
- [ ] Add tests for the ground type, the phone call and the saved checkpoint. Run everything, then rebuild `build/Tidebreak.app`.

## Decisions
- Godot 4.8, typed GDScript, Forward+, Jolt physics at 120 Hz with physics interpolation.
- Cars use a custom raycast suspension on `RigidBody3D`, not `VehicleBody3D`.
- External assets must be CC0 and listed in `docs/CREDITS.md`. `tools/fetch_polyhaven.py` downloads the set in `tools/assets.json`.
- Shade is lit by the sky shader's reflection map with sunlit streets painted below its horizon, plus a constant. SDFGI was measured at
  1.1 to 1.3 ms more and left shaded streets darker and people black, so it is not used.
- Local Git only. Commit at each working step.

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
- Only the three shops, the boatyard and the safehouse can be entered.
- The user has played about 30 minutes, into the second mission. Later missions have only been played automatically.
- One slow launch (about 6 minutes) was seen once during development and never explained.

## Capture options
`scenes/capture.tscn -- --scene=... --out=... --frames=N --hour=H --weather=<clear|cloudy|mist|rain|storm> --at=<place> --put=x,y,z --yaw=D --pitch=D
--weapon=<id> --press=aim,fire --heat=N --drive=<car>`

`--show=` opens a screen: `pause`, `settings`, `keys`, `map`, `map:lighthouse:0.5` (waypoint and zoom), `phone`, `phone:thread:sloane`, `photo`,
`shop:garage`, `waypoint:hospital`. `car:coupe` puts Ines at the wheel first; join steps with a plus: `--show=car:coupe+shop:garage`.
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
