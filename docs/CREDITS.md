# Asset credits

Tidebreak is an original game. Its name, setting, characters, story, code and music are its own.
Every external asset is listed here with its source and licence. Only CC0 sources are accepted, except for lettering, which may also be under the SIL Open Font License.

## Characters and animation (CC0 1.0)
- Universal Animation Library and Universal Animation Library 2, by Quaternius: https://quaternius.com
- Universal Base Characters (Standard), by Quaternius: https://quaternius.com/packs/universalbasecharacters.html
  - Licence: CC0 1.0 Universal, https://creativecommons.org/publicdomain/zero/1.0/, stated in the pack's own `License_Standard.txt`.
  - Heads, hands, skin, eyes, brows, beard and hair of everyone in the game (`assets/characters/ubc/`), refitted to ordinary builds, with face
    sliders, age, freckles and beard shadow added here. The clothes come from the sources below.
- Human base mesh, morph targets and bone weights: MPFB by the MakeHuman team, https://github.com/makehumancommunity/mpfb2
  - Licence files: `LICENSE.md` section C ("These assets have been released under CC0 1.0 Universal") and the full CC0 text in `LICENSE.ASSETS.md`.
  - Only data files are used. The add-on's GPL program code is neither included nor run.
- MakeHuman system assets (CC0): https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html
  - Clothing: male_casualsuit01, 03, 04, 05, male_worksuit01, female_casualsuit01, female_elegantsuit01, shoes01, shoes02.
  - Hair: short01 to short04, afro01, bob01, bob02, ponytail01, braid01, long01. Skin: the young, middleage and old maps for both sexes.
  - Eyes, eyelashes01.
  - Every one of these states in its own files: "This asset was explicitly released as CC0 in september 2020."
- Community garments by MargaretToigo, marked "license CC0" in their own mesh and fitting files and listed as CC0 by the archive:
  - toigo_fisherman_sweater http://www.makehumancommunity.org/node/1187, toigo_male_suit_3 http://www.makehumancommunity.org/node/1733,
    toigo_female_suit_2 http://www.makehumancommunity.org/node/1739, toigo_long_full_skirt http://www.makehumancommunity.org/node/1727,
    toigo_ankle_boots_male http://www.makehumancommunity.org/node/1743
  Basis: the CC0 statement is made for each asset, in its mesh and fitting files. Their separate material files say nothing about a licence.
- Logos on the source clothing textures are removed; only shading is kept. Hats, vests, straps, belt and tool roll are modelled for this project.
- `tools/blender/build_characters.py` downloads these and refuses any garment, shoe or hair file whose own header does not state CC0.

## Textures and props (CC0 1.0), from Poly Haven
- https://polyhaven.com/a/asphalt_02
- https://polyhaven.com/a/worn_asphalt
- https://polyhaven.com/a/concrete_pavement
- https://polyhaven.com/a/cobblestone_pavement
- https://polyhaven.com/a/concrete_floor_02
- https://polyhaven.com/a/brushed_concrete
- https://polyhaven.com/a/painted_plaster_wall
- https://polyhaven.com/a/grey_plaster_02
- https://polyhaven.com/a/blue_plaster_weathered
- https://polyhaven.com/a/damaged_plaster
- https://polyhaven.com/a/brick_wall_001
- https://polyhaven.com/a/clay_roof_tiles_02
- https://polyhaven.com/a/grey_roof_tiles
- https://polyhaven.com/a/roof_slates_02
- https://polyhaven.com/a/box_profile_metal_sheet
- https://polyhaven.com/a/rusty_painted_metal
- https://polyhaven.com/a/metal_plate
- https://polyhaven.com/a/dark_rock
- https://polyhaven.com/a/dark_rock_02
- https://polyhaven.com/a/coast_sand_rocks_02
- https://polyhaven.com/a/damp_sand
- https://polyhaven.com/a/aerial_grass_rock
- https://polyhaven.com/a/sparse_grass
- https://polyhaven.com/a/leafy_grass
- https://polyhaven.com/a/concrete_road_barrier
- https://polyhaven.com/a/fire_hydrant
- https://polyhaven.com/a/metal_trash_can
- https://polyhaven.com/a/painted_wooden_bench
- https://polyhaven.com/a/power_box_01
- https://polyhaven.com/a/exterior_aircon_unit
- https://polyhaven.com/a/lateral_sea_marker
- https://polyhaven.com/a/ocean_buoy
- https://polyhaven.com/a/lifebuoy
- https://polyhaven.com/a/plastic_crate_01
- https://polyhaven.com/a/cardboard_box_01
- https://polyhaven.com/a/planter_box_01
- https://polyhaven.com/a/coast_rocks_01
- https://polyhaven.com/a/coast_rocks_05
- https://polyhaven.com/a/coastal_cliff_01
- https://polyhaven.com/a/island_tree_01
- https://polyhaven.com/a/island_tree_02
- https://polyhaven.com/a/modular_wooden_pier
- https://polyhaven.com/a/modular_chainlink_fence
- https://polyhaven.com/a/modular_electricity_poles
- https://polyhaven.com/a/outdoor_table_chair_set_01

## Lettering (SIL Open Font License 1.1)
- Archivo, copyright 2020 The Archivo Project Authors: https://github.com/Omnibus-Type/Archivo
  - `assets/fonts/archivo/archivo.ttf`, unmodified, with its licence beside it in `OFL.txt`.
- Libre Caslon Text, copyright 2018 The Libre Caslon Text Project Authors: https://github.com/thundernixon/Libre-Caslon
  - `assets/fonts/libre_caslon/upright.ttf` and `italic.ttf`, unmodified, with their licence beside them in `OFL.txt`.
- Both were downloaded from https://github.com/google/fonts. The licence allows bundling with the game; the files must not be sold by themselves.

## Sound and music
- Sounds and music are synthesised by the scripts in `tools/audio/`, except for these, which use CC0 recordings:
  - The recorded gunshots (`assets/audio/gun*/*_real*`, made by `effects_recorded.py`): The Free Firearm Sound Library, by Ben Jaszczak, Brian Nelson,
    Kevin Heras and Matthew Nanney, https://opengameart.org/content/the-free-firearm-sound-library, CC0. The cut takes are in `tools/audio/recordings/`.
  - Four radio pieces (`twelve_crates`, `rope_and_salt`, `ferry_at_noon`, `half_past_two`) are played on VSCO 2 Community Edition by Versilian Studios,
    https://github.com/sgossner/VSCO-2-CE, CC0 1.0 (its `LICENSE` file).
- **Prepared and not yet used in the game** (nothing of it is in `assets/audio`): car engines, doors, glass and crashes made from the recordings below by
  `engines_recorded.py` and `effects_car.py`. `listen.py` renders them beside the present ones for a choice by ear. `cut_cars.py` cut the takes in `tools/audio/recordings/`.
  - BigSoundBank, https://bigsoundbank.com. The files themselves say "CC0 / WTFPL / Public domain". Damaged silencer, accelerations (`s0675.html`): the four-cylinder
    engine. Small petrol engine (`s0966.html`): the works on top of it, a start and a stop. Big diesel (`s0967.html`) and truck (`s1145.html`): the two diesels and their starts.
    Car doors (`s0971.html`, `s1276.html`): doors, and the blow in the crashes. Glass (`s0148.html`, `s0771.html`): windows, shots at glass, and glass in the crashes.
  - Performance Cars, free sample pack by muted.io, https://muted.io/performance-cars, whose page states CC0 with a link to the CC0 1.0 deed (read on 25 Dec 2026); the pack itself holds no licence text. Numbers 010, 011, 018, 019
    and 031: the sports engine.
  - 100 CC0 metal and wood SFX by rubberduck, https://opengameart.org/content/100-cc0-metal-and-wood-sfx, CC0 by its title; the files name the artist
    and no licence. Sheets, hits and slams: the metal and wood in the crashes.

## Derived from the above
- `assets/city/colour.jpg` and `surface.jpg` are resized copies of the Poly Haven textures, made by `tools/pack_city_textures.gd`.
- `assets/city/leaves.png` uses leaf scans from `island_tree_01`, arranged by `tools/paint_leaves.gd`; needles and fronds are drawn by the script.
