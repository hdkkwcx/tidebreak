# Tidebreak

An original open-world action game for macOS, made with Godot 4.8 and typed GDScript. Ines Varga, a ferry mechanic, is pulled into smuggling
in Port Maren, a harbour city on a volcanic island.

Read `progress.md` first: state of play, next work list, weak points, capture options. It is long: search it for the part you are changing. `docs/INTERFACES.md` says how the systems connect,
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

### On Windows
- Commands here are written for a Unix shell. Run the `.sh` files with Git Bash, not PowerShell or WSL:
  `& "C:\Program Files\Git\bin\bash.exe" tests/parallel.sh`. Write `python` for `python3`.
- Use `godot_console` for `godot`, or the output is lost. The test scripts take the program from the variable `GODOT` (see `docs/FIRST_STEPS.md`).
- If your sandbox blocks Godot, Git or the network, ask for permission. Never report a test as passed that did not run.

## Working rules
- Everything is original: no names, characters, places, logos, dialogue, music or interface designs from existing games, films, brands or real cars.
- Outside assets must be CC0 (fonts may be SIL OFL) and listed in `docs/CREDITS.md`.
- No passwords, tokens or personal data in Git: the repository is public.
- Tests do not show how things look, sound or feel. Look at captures of visual changes, and ask the person you work for to listen to sound changes.
- Never weaken, skip or delete a test to make it pass.

## Contributors
For everyone but the owner of the repository and the owner's own agents (theirs are in `CLAUDE.md`), and for their AI. The person may be new to programming: use plain words, and say what you are about to do before you do it.
- **One task, one branch, one pull request.** Start from an up-to-date `main`, name the branch after the task, change nothing that the task does not need.
  Push that branch only. Never push to `main`. GitHub runs the tests on every pull request (`.github/workflows/tests.yml`).
- **Merge only your person's own pull request,** and only when all tests have passed, the person has filled in "What I saw in the game" and says that it may go in: `gh pr merge <number> --merge`.
  What touches something on the list "Ask the owner" below waits for the owner's word. Leave everybody else's pull requests and branches alone.
- **Before the pull request** run `tests/parallel.sh`, and take a picture if the change can be seen.
- **You write the pull request,** by the template in `.github/pull_request_template.md`. Say plainly what you did not check. Leave "What I saw in the game" empty and
  give the person the steps to try it: that part is written by them, never by you.
- **After two failed attempts at the same fault, stop.** Sum up what you tried and what you saw, for the person to send to the owner.
- **Ask the owner before touching:** traffic (`TrafficDriver`, trams), `PortMaren`, `Atlas`, save files (`Profile`), `project.godot`, `.github`, these rules,
  and generated or binary files (`.glb`, sounds, pictures), which Git cannot merge.
- **Leave `progress.md` and `tools/windows/` alone.** The owner updates the first from the pull request; the second is frozen.
