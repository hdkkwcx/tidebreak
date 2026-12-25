# Tidebreak

An original open-world action game for macOS, made with Godot 4.8 and typed GDScript. Ines Varga, a ferry mechanic, is pulled into smuggling
in Port Maren, a harbour city on a volcanic island.

Read `progress.md` first: state of play, next work list, weak points, capture options. `docs/INTERFACES.md` says how the systems connect,
`docs/STORY.md` holds the story, `docs/SKELMAR.md` the approved plan for the second island (details in `docs/SECOND_ISLAND.md`), `docs/CREDITS.md` the asset licences.

## Commands (from the repository root)
- Play: `godot --path .` (add `-- --play` to skip the title)
- Test everything: `tests/parallel.sh` (about 2 minutes, eight files at a time), or `tests/run.sh` in one process. Some files only: `tests/run.sh captures/tests.log test_story,test_menu`
- After adding a `class_name` or an asset: `godot --headless --path . --import`
- Picture of the game: `godot --path . res://scenes/capture.tscn -- --scene=res://scenes/port_maren.tscn --out=captures/x.png --frames=600 --hour=10`
- Several pictures of either island in one run: `godot --path . res://scenes/look.tscn -- --out=captures/x --hour=10 "--eyes=x,y,z,yaw,pitch;..."`
- Skelmar's plan as a chart with figures: `godot --headless --path . res://scenes/plan_print.tscn -- --skelmar`
- Frame times: `godot --path . res://scenes/bench.tscn -- --seconds=60 --hour=11` (add `--on=bridge` or `--on=G11:G21` for a road of Skelmar)
- Compare two versions from fixed viewpoints: `godot --path . res://scenes/still.tscn` (add `-- --crowd=1` for people and traffic)
- Build the app: `godot --headless --path . --export-release macOS build/Tidebreak.app`
- Build the Windows zip for friends: `tools/windows/package.sh` (makes `build/Tidebreak-Windows.zip`)
- Restore the downloaded textures and models, which Git ignores: `python3 tools/fetch_polyhaven.py`, then import

## Layout
- `src/`: `core` (Game, input, events), `player`, `vehicles`, `ai` (traffic, pedestrians), `police`, `combat`, `missions`, `economy`, `ui`, `audio`,
  `world` (city, weather, interiors), `tools` (capture, bench)
- `tests/test_*.gd` extend `TestCase`. `tools/blender` builds the cars, boats, weapons and characters, `tools/audio` synthesises every sound.
- Do not edit generated files by hand (`assets/vehicles/*.glb`, `assets/audio`): change the generator and run it again.

## Code rules
- Metres, Y up, forward is -Z, sea level is y = 0, traffic drives on the right. Physics runs at 120 Hz with interpolation.
- Physics layers: 1 world, 2 characters, 3 vehicles, 4 props, 5 hitboxes, 6 triggers.
- Type everything. Keep comments short, and say why rather than what.
- Move the player with `player.place(transform)`, never by setting her position: a jump in one tick counts as speed and launches cars.
- Add new particle effects to `WarmUp._draw_all()`, or the first use stalls the game.
- In tests, wait in frames, not by the clock: the runner goes faster than real time.

## Working rules
- Everything is original: no names, characters, places, logos, dialogue, music or interface designs from existing games, films, brands or real cars.
- Outside assets must be CC0 (fonts may be SIL OFL) and listed in `docs/CREDITS.md`.
- Local Git only; do not push. Work on a branch, and bring it to `main` only when `tests/run.sh` passes without script or engine errors.
- Tests do not show how things look, sound or feel. Look at captures of visual changes, and ask the user to listen to sound changes.
- Update `progress.md` when a piece of work is finished.
