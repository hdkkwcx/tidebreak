# Tidebreak progress

Read this first when resuming. Tidebreak is an original open-world action game: its own two islands (Port Maren and
Skelmar), lead (Ines Varga), story, look and music.

## Where things stand, 2 Jan 2027
- **Under way: a plan in two parts** (approved by the user on 1 Jan 2027). Part A, repairs: the junctions at (-500, 715) and (4250, -38), the rivals of "Low Water", tests that fail now and then, looks, behaviour, sounds (on a page for the user first).
  Part B, the port of Tarrowmouth on Skelmar: on `main` since 2 Jan 2027 (pull requests 63, 65, 67 and 68), except for its sounds; see "Tarrowmouth, the port" below. No story chapter for it, nothing for Windows, no new release.
  Of Part A, looks (64), behaviour (66), the junction at (-500, 715) (69), `test_boats` (70) and "Low Water" (73) are merged, and the trams by (4250, -38) with the pull request that brings this line.
- **Skelmar is built:** all seven stages are on `main`. The Mac app in `build/` holds everything below that is marked done. 328 tests passed on that game code, without script or engine errors.
- **First public release, v0.1.0** (28 Dec 2026, asked for by the user; a pre-release on GitHub): `Tidebreak-Mac.zip` and `Tidebreak-Windows.zip`, both from `main` at 7e0d078, whose tests had passed. Copies: `build/Tidebreak-Mac-28-dec-2.zip` and `build/Tidebreak-Windows-28-dec-2.zip`.
  On Windows the whole game is inside `Tidebreak.exe`, without a `.pck` beside it: `embed_pck`, the size check in `package.sh` and the line in the read-me were changed for this build only, kept in `build/Tidebreak-v0.1.0-windows.patch` (not in Git). The Mac zip was packed by hand with a read-me of its own and the licences.
  Checked: the Mac app and the data inside the `.exe` ran 3600 frames each without a picture and without script errors; pictures from the data of the `.exe`, drawn on the Mac, looked right; no private paths or addresses in the files. **The `.exe` has not been started on a PC.** Neither was played. Windows stays frozen.
- **The Mac app in `build/`** is `main` at 07f8add since 2 Jan 2027, with the port and the repairs up to pull request 83 (84 is not in it); its data still calls itself 0.1.0. Checked: signature intact, and with a data folder of its own it ran 3600 frames without a picture and without script errors; a picture of its start at the harbour looked right. Nobody has played it.
  v0.1.0 itself is kept in `build/Tidebreak-v0.1.0/`. Checked then: same content, signature intact, and with a data folder of its own it started, loaded the harbour and quit without script errors. Its picture was not looked at.
- **All older Mac apps were deleted on 29 Dec 2026** (asked for by the user). To build one again, `main` at:
  1ca8392 (lorry, motorcycles in the streets), 88edd9d (trawler, inflatable, work vehicles), c627f14 (air base and buses), dc1e3ab (before the buses), 3eff5a8 (all phases of the places, the cover at the start), 3961185 (the steadier Hammerman), b60eeca (armour for the special cars).
  Not 17d5709: it has the faults told under "What hid behind second tries". The app with the waiting side roads had the same game code as v0.1.0. No commit was noted for those of 25 Dec, 26 Dec (09:13 and 20:57) and 27 Dec (02:09).
  Builds of the places, 27 Dec: 1ad6431 (phases 1 and 2, Mac and Windows), 5699517 (phase 3), 68bf008 (all seven phases), f297f2c (the open road through the power station), a67e7e3 (the same game as 3eff5a8). The commit of phase 4 was not noted; 6b9a039 is where that phase came into `main`.
- **`build/saved-games-2026-12-26` and `-late`** are copies of the saves of that day. Keep them.
- **The Windows zip before the release, `build/Tidebreak-Windows-28-dec.zip`** (998 MB), was made on 28 Dec 2026 from `main` at 50b21f3 because the user asked for this one build: with the lorry, without motorcycles in the streets, the garage and the shops.
  Import and export ran without errors, and its data ran twice for 3600 frames on the Mac without a picture and without script errors. **The `.exe` has not been started yet:** the user wants to try it on a PC. The zip of 25 Dec is unchanged.
- **Nobody is sent over ground that is not loaded** (28 Dec 2026): a van drove over the edge of the loaded streets and fell out of the world (`test_rounds`: "the round ended by itself"). Only the stop and the start were looked at, not the way between.
  `WayIn.search` now looks at the whole way, which goes for rounds, ambulance, fire engine, school bus and cars from the garage. Until the ground is there no way is found, and they ask again. Test: `test_no_way_leads_over_missing_ground`.
- **Every bin can be brought back** (28 Dec 2026): about one refuse round in ten left an emptied bin in the road (`test_refuse_round`: "a bin is not back in its place"). It had stood beside the lorry's tail, 3.6 m behind the middle, where the loader gets past with free hands
  but not with a bin. That place is no longer used. Test: `test_every_bin_can_be_brought_back`.
- **Nobody parks where the shops' van is about to stand** (28 Dec 2026): it chose a free kerb, cars came up there while it was on its way, and it had to unload in the lane. Past two long parked ones the driver found no way to the shop (`test_rounds`: "crew 0 cannot get from ...").
  `Rounds.is_kept_free` keeps the place clear until it leaves. Test: `test_nobody_parks_where_the_van_is_to_stand`. In the tests of the rounds Ines now stands beside the road: in it, she held the van up.
- **Traffic gets free again** (28 Dec 2026, branch `traffic-repairs`; all in `TrafficDriver` unless told otherwise):
  - *A post:* past the sharp bend from road 55 into 17 (Port Maren) cars swing wide, and their nose came up against a post at the far kerb. Drivers look for cars and people only, so they pushed on, and everybody behind them stood. After 3 s without getting anywhere they back off, twice at most, and only when off their lane: before something across the lane it would only cost time (`test_car_delivery` showed it).
    They no longer swing that wide: see the sharp corners below.
  - *Lost for good:* behind the start of its road a car took the same metres off its place 120 times a second (-36,000 m was seen) and stood for ever. One such car stood in 6 of the 16 long jams counted below.
  - *Nose to side:* a car that turns and one that waits at the line there often stand at 95 to 155 degrees. That counts as nose to nose now. And nobody waits any longer for somebody whom he blocks himself.
  - *Tram and van:* a van on its round backs up when a tram stands before it (`TramService.make_way`, `give_way()`). Before, it stood until the round was given up (1 of 96 deliveries on Skelmar, at junction 130).
  - *People beside the body:* walking pace lasts as long as somebody is there, not for a fixed distance. `test_bus_people` ("hurt 5") had failed in 3 of 10 runs on `main`; 20 of 20 passed since. The light hits on Ines at fires were partly this, partly the test, which puts her down before moving cars.
  - **Counted** in Port Maren, runs of 300 s with the motorcycles in, 12 before and 24 after. Per 12 runs: jams of 20 s 16 and 6.5, of 12 s 28 and 12; runs with a long one 6 of 12 and 9 of 24. One run held 8 of the 16, and the two dozens after gave 4 and 9 long ones: a sign, no proof.
    What is left: a sharp corner where the one that waits has somebody close behind, and a second try at the post.
  - Tests: `test_traffic`, `test_trams`, `test_bus_people`; each new one fails without its repair.
- **Drivers take sharp corners by a line their car can follow** (2 Jan 2027, pull request 69). The junction by (-500, 715), Port Maren (53: roads 86, 87, 96), had locked for good in 5 to 6 of 40 runs, and cars met a post past the bend from road 55 into 17.
  - *Cause:* every turn was squeezed between two places 8 m either side of the junction's middle. At a sharp corner to the right that left a radius of 0.3 to 3 m, where a car needs about 4.5. It swung out, up to 10.6 m, and met whoever came.
  - *Now* (`TrafficDriver._lay_turn`, also for the garage's driver) the turn begins sooner and ends later, as wide as the car needs or the kerb allows (`RoadGraph.kerb_tip`), and slowly. For cars from 103 degrees on, for vehicles over 6.5 m from 69; those choose another road where they cannot get round.
    Right-angled corners are as before on purpose: laid out anew they were taken more slowly, and cars waited longer at the junctions of Skelmar.
  - *Counted:* no lock at junction 53 in 56 runs of 200 s (1 of 12 with the old drivers beside them). A saloon strays 1.0 m at most in Port Maren, a van 1.5 (before: 10.6 and 10.3). No road was changed. Test: `test_sharp_corners`.
  - **Left:** on Skelmar a saloon still strays up to 4.2 m at the corner from road 184 into 186 (163 degrees), and the turn from 177 into 207 was not completed in a trial. A lorry that has no other road is up to 4.5 m wide at the sharpest corners.
- **Side roads wait during street races** (28 Dec 2026, decided by the user; pull request 58): whoever comes from a road that is not part of the course waits at the line of every junction the race still has to come through (`RoadGraph.raced`, set by `Races`).
  Each opens when the last racer still in the race is through for the last time. In Port Maren the cars on the course itself stay, by the user's choice.
  - *Counted* with a stand-in at the wheel, ten races, three runs each: cars from the side before the last racer was through, Port Maren 135 before and 0 after, Skelmar 28 and 0. Touches with ordinary cars in Port Maren 192 and 109, of these with cars from the side 64 and 0.
    What is left are cars on the course; "The Long Way Round" is the roughest. If the races still feel unfair: close the courses as on Skelmar, or fewer cars there (`Races._line_up`, 9 now).
  - *The price:* queues of up to 5 cars, the longest wait seen 71 s. Cars still standing 25 s after a race: 33 before, 30 after, nearly all behind the racers' cars, which stay parked past the finish.
  - Cars come to rest up to 1.2 m past their line (measured, 14 kinds), hence `OVER_LINE`. Trams do not wait; on Skelmar the hours and `roads_taken` see to that, not checked for every course.
- **Rivals drive one behind the other through narrow bends** (2 Jan 2027, `RaceDriver._behind_others`). In "Low Water" (`test_races_skelmar_drives`, "held up for 9 s", up to 14 s on GitHub) two abreast pushed each other off the road: at the hairpins by (4488, 996) and (3750, 991),
  and at a faster bend by (4128, 1008), where one always ended against the notice board. It holds on the races of Skelmar, for bends of less than 9 m radius, and of less than 40 m where the road is under 10 m wide. Whoever is ahead goes first.
  - *Counted,* whole races with a stand-in at Ines's wheel, eight kinds of car at seven paces: somebody stood for 2 s or more in 32 of 32 races before and in 10 of 64 after; longest 7.8 s both times. Lap times are the same. Test: `test_races_skelmar_bends`.
  - **Left:** knocked over or onto the bank, mostly by Ines's car, a rival lies there until he is set back on the road after 6 s, and that only where she cannot see it. One whose car is wrecked stays where he is for the rest of the race.
- **Rivals ease off when they touch the one in front** (2 Jan 2027, pull request 78, `RaceDriver._without_pushing`). Whoever drove at another's tail or door for seconds turned him round, and both ended beside the road, in bends and on the way to them. Now the one behind goes 4 m/s slower while they touch. Races of Skelmar only.
  - *Found* when `test_races_skelmar_bends` failed three times on GitHub and never on the Mac. Part of that was the test: it sent one fixed start, and it left the course open, so that a long lorry came the other way. In a race the course is cleared (`Races._close_roads`).
    It now clears it too, and sends 20 pairs, each with kinds, gap, pace and skill of its own, half of them close behind each other. It fails on the drivers before.
  - *Counted,* pairs at the two hairpins: 5 of 240 stood for 1 s or more before, 0 of 480 after. Night timetable, stands of 2 s or more: 8 of 32 races before, 0 of 32 after (16 of them with a softer setting of the same rule); "Low Water" 2 of 12 and 0 of 12; "Both Shores" 1 of 8 and 1 of 8 (2.2 s).
    The winner's time is the same by night, and about 2 s longer in the other two (191 s and 222 s).
  - **Left, not explained:** in the night timetable Silke got no further than 738 m, twice in one run on GitHub (run 53296802887, at (3604, -33), "held up for 22 s"). Never seen on the Mac. Perhaps her car was wrecked: that was so in the two longest stands counted here, elsewhere on the course.
    If it returns, the message of the race tests now says how much health the car has, whether it is wrecked or on its side, and what it touches.
  - **Left:** rivals do not count a player among those they ease off for, so they can still push Ines.
  - *Still on GitHub's machine* after that (run 53310617932, second try): 2 of 20 pairs stood at the second hairpin, 5.1 s at (3743, 2, 985), undamaged and touching nothing. The place itself was the cause, see the next point.
- **Rivals ease off with the wheel at its stop** (2 Jan 2027, `RaceDriver._steer_to`, `_open_up`). Just past both hairpins of "Low Water" a low wall begins at the edge of the road, at (3745, 987) and (4485, 998). The faster a car goes, the less its wheels turn: a rival who came round with the wheel at its stop kept his speed,
  was carried wide, ran his nose into the end of the wall and had to back out for seconds. Very likely Dorn's 14 s at (3743, 2, 984) too. Now he slows until the car turns tightly enough, and takes the tightest bends about a tenth wider than the line, on the tarmac. Races of Skelmar only.
  - *Counted,* cars set down alone up to 35 m before the hairpin, off their line and askew, as after a knock: 35 of 240 stood for 1 s or more before, 13 after; 39 and 17 ran into something. Those left began close before the corner, too fast for it.
  - *The price:* 0.2 s at the second hairpin and 1.0 s at the first for a car that was on its line. "Low Water" takes the winner 195.1 s instead of 191.9, "Both Shores" 223.2 s instead of 222.2 (12 races each, nobody stood for 2 s in any), so they are a little easier for the player; the night timetable is as before.
  - Test: `test_he_takes_hairpins_as_a_car_can`.
- **Each test run keeps its saves in a folder of its own** (2 Jan 2027, `tests/runner.gd`), made at the start and taken away at the end. Before, all runs on a machine shared the folder of the player's own games: a run stopped after its first mast left mast 1 lit, and the next `test_masts` said "no switch at hand".
  Two runs at once could meet there as well. A stopped run still leaves its small folder in `Tidebreak tests`, beside Godot's own, but nobody reads it again. Probes and captures (`src/tools`) still use the usual folder. Test: `test_own_folder`.
- **Trams and cars no longer wait for each other at the lines of Skelmar** (2 Jan 2027), seen first as a van and a tram by (4227, -24). Two causes:
  - *The junction kept for nothing:* trams stop further back than cars. One that had come a little past its own place booked the junction, while the car at the line in front of it waited for the junction to be free. Now the tram gives it up when whoever holds it up is still on the tram's own road and has not booked
    (`Tram._waits_before`). Once its nose is in the junction it keeps it.
  - *A lorry inside a tram:* vehicles of rounds, rescue, the school bus and the garage looked for cars only before they were put on the street, not for trams. Ordinary traffic did look.
  - *Counted,* 16 runs of 300 s each by (4250, -38), 8:00, in turn: a tram stood behind something for 20 s or more 27 times before and 3 times after, in 13 and 3 runs. None of the 3 is this wait. Longest wait of anybody 132 s and 82 s; the usual longest one hardly changes (48 and 43 s in the middle run).
  - **`test_trams_and_cars_never_share_a_place` measures each vehicle by its own shape** (2 Jan 2027). It took all of them for 1.7 m wide and 4 m long, and so now and then called a scooter 2.3 m beside a tram a touch, while it was blind to the ends of a lorry. Now it lays the shapes they collide with over each other, seen from above.
    *Counted* in the same 16 runs of 300 s: 2 false touches the old way, 1 with plain boxes of `body_size` (a square corner that no car has), none with the true shapes. Test of the measure: `test_each_vehicle_is_as_wide_as_it_is`.
  - **To do, for the game:** an ambulance scrapes along standing trams, seen by (4108, -29) and (4124, -28). The test looks at ordinary traffic only, as before, and so does not see it. The cause is `RouteDriver`, see "`RouteDriver` loses sight of what it is passing" below.
  - Tests, in `test_trams`: `test_it_leaves_the_junction_when_a_little_too_far`, `test_it_keeps_the_junction_it_stands_in`, `test_no_round_begins_inside_a_tram`.
- **Known causes of second tries:** `test_refuse_traffic` (cars knotted in a junction, also on `main` before 28 Dec 2026, see above) and `test_races_skelmar` (cross traffic drove onto the course at one of 14 junctions: side roads wait since pull request 58).
- **Mended, `test_businesses`** ("noodles: a first shift pays 405", seen once on GitHub, 2 Jan 2027): `work_a_shift` allows 400 marks, a limit made for plain pay, but there the noodle bar is Ines's own (pay x1.2) and Suvi a close friend (tips x1.3). Orders are drawn at random, and a rich draw goes over it:
  15 of 4000 shifts, about 1 in 270 (worked out with a copy of the rules, not played; highest 424, at plain pay 338). Nothing is wrong with the pay. The limit is 480 there since 2 Jan 2027, decided by the user, and 400 everywhere else.
- **What has come off a car no longer stops anybody** (2 Jan 2027, the player notices it): a lost door, bumper or bonnet, the broken arm of the bridge and the broken boom at Sollen Field did not look out for vehicles, and the physics then takes a thing for immovable.
  At 47 km/h a door stopped hatch, saloon, fire engine and road bike dead, a bumper threw a car 1 m into the air. Now cars keep 97 to 100 % of their speed, the road bike 91 to 94 %. The port's carrier and forklift roll over a door too, and the carrier sets a container down on one
  (before, it stood on the door and said the ground was uneven). Whoever makes a loose body gives it `collision_mask` with vehicles in it. Tests: `test_loose_parts`, `test_port_vehicles`, `test_bridge`, `test_garrison`.
- **`test_pursuit`, "the driver did not run":** a fault in the game, mended 2 Jan 2027. Ines can take a car that still rolls, and its driver always got out on the left, also right before a car coming up there. Now on the right if they would be hit sooner on the left and there is room (`Population.turn_out`).
  The test as it was: 4 of 250 failed before, 0 of 1000 after.
- **`test_fire_engine`, "it did not drive off":** mended 2 Jan 2027. The engine ran into a door the blast had thrown off, went round it into a house front and could not leave (15 of 240 arrivals ended across the street, 0 of 240 after). It also backs away from a wall now, the crew does not get out
  into a gap with no way out, and the hose is held 6.2 m from the middle of a turned wreck.
- **A van went round a scooter that was not in its way** (`test_rounds`, "room is still kept behind it"; mended 2 Jan 2027): `Rescue.in_the_way` looked straight ahead where the lane bends, and took everything for an obstacle whose middle was within 2.6 m, however narrow. It measures along the lane now, with real widths.
  It also missed what stood in the lane behind a bend. Counted at the first stop, 160 times each: 4 on `main` before pull request 72, 4 with it, 0 after the repair. It holds for every vehicle that leaves a stop: fire engine, ambulance, school bus, vans, refuse lorry.
- **`test_parcel_rounds`, "37 marks a minute"** (also 53; twice on GitHub on 2 Jan 2027, on `main`, passed on the second try): the stand-in at the wheel drove badly, pay and traffic are right. It lost sight of a standing bus while it pulled out to pass it and steered back into its corner; and it sped up half way round
  a left turn, into the parked cars, where it was wedged now and then. 32 rounds before: 65 to 100 marks a minute, 29 to 70 % of the load whole. Now it looks along its route, waits for what moves and keeps its speed down through the bend: 40 rounds with varied starts, each about 115 marks a minute with the whole load. The cab shift of `test_cabs` has the same driver: 140 to 142 marks a minute (134 to 137 before; the test allows 145).
  **Left:** `RouteDriver` itself has both faults, and police, rivals, getaway cars, ambulance and fire engine drive with it. Mending it there could make chases and races harder or easier, so that is for the user to decide. With other doors the stand-in still hits a house now and then, when it turns round in a narrow street or draws up at a door.
  **`RouteDriver` loses sight of what it is passing** (the first of the two faults, measured 2 Jan 2027, nothing changed yet): `_way_round` looks ahead from the nose only. Once the nose is clear of the tail of whatever stands there, the shift goes back to 0, and it steers for its lane again, into the side of what it is passing.
  - *Built by hand:* an ambulance comes up in the kerb lane behind two vehicles that stand one behind the other (15.6 m from middle to middle, held in place, empty street), 8 starts each. It touched them every time: trams for 4.9 to 10.5 s (56 to 159 of 1700 health lost), lorries for 1.8 to 15.7 s (only 2 of 8 got past within 40 s), saloons for 0.7 to 4.7 s.
    Steering with the car's own 0.055 instead of 0.05 does not help: 8 of 8 again.
  - *Who has it, from the code:* police (`PursuitDriver`), getaway cars and those Ines follows unseen (`GetawayDriver`, `ErrandDriver`), the field forces (`FieldDriver`), ambulance and fire engine (`ServiceDriver`) use `_way_round` as it is. Rivals (`RaceDriver`) have one of their own, but it takes the shift from the same place, so they lose sight too; on Skelmar it only keeps
    them on the road and behind each other in bends. Only the ambulance was measured.
  - *Who does not:* `PassingDriver`, with which a service vehicle leaves a stop, draws a line past the obstacle and follows it. Ordinary traffic, buses, rounds and long lorries do not drive with `RouteDriver`.
  - *Another way, for ambulance and fire engine only:* `ServiceDriver` lays its line past what stands in the lane. With a line drawn by hand 3.3 m to the left, 0 of 8 touched the trams, nearest 1.03 m, past in 7 to 9 s instead of 13 to 21. It would have to look for oncoming traffic, which was not tried. Waits for the user, like the rest.
- **Counted and off the list** (2 Jan 2027, `main` at d10c50b, whole files in fresh processes, two at a time): `test_field_forces` ("the patrol has gone 9 m", mended 27 Dec) 0 of 64, the patrol drives 38 to 45 m where the test asks for 15.
- **A car on the course of a race** (`test_races_skelmar`, "a car is left on the course"; taken off this list too early after 0 of 64 on the Mac, seen again on GitHub, mended 2 Jan 2027): it was not left there, it turned in after the clearing. Clearing took what stood within 9 m of the course. A car that has begun its turn no longer
  looks whether the road ahead is closed, and does so up to 11.6 m away. Now whoever is on the way over a junction of the course goes too, behind the curtain (`TrafficDriver.goes_over`). Built by hand the car stood at GitHub's very spot. Clean counts on the Mac do not clear a test that fails on GitHub only.
- **"1 times a wheel off the road"** (`test_long_lorry_streets`, once on GitHub for #84, mended 2 Jan 2027, `test_tarmac`): the check was wrong, not the lorry, which stays 0.56 m inside the edge at its worst. `Geometry2D.is_point_in_polygon` sends a ray to a place
  outside, and where that runs through a corner of the outline it may count wrongly, in both directions. About one run of that test in 750 would have met it. `RoadBuilder.is_tarmac` now looks at the outline's box and then calculates by itself (`holds`).
  Nothing built has moved: street furniture on all three islands, the lorries' 77 ways and both plans are the same as before. Do not use `is_point_in_polygon` where one wrong answer matters.
- **Service vehicles on the course of a race** (2 Jan 2027, `test_race_services`): the clearing knew only `Population.cars`. At the horn these were on the course, all built by hand: an ambulance and a fire engine, which wait at no line,
  the car being brought to Ines, and in her view a van at work and a long lorry. Now `Races.clearing` has each owner take its own back. Whoever waited for the ambulance is rung for again after the race. Her own car goes back into its bay and she gets the money for the delivery back.
  - A siren counts with its whole way, and between the points of it too: they lie far apart over a junction, and three ways across the Night Timetable went unnoticed at first.
  - The school bus needs nothing: every course stays at least 493 m from the school, and it starts at most 330 m from its stop. City buses drive in Port Maren only, where no course is closed.
  - *Police left over from a chase* (built by hand): they park and stand where they were until she does not see them, so two patrol cars, a crew and a constable on foot were on the course at the horn. They go too, each crew with its car (`Constable.came_in`), but only while nobody wants her (`Dispatch.make_way_for_race`).
  - A loop with a type (`for car: Car in list.duplicate()`) stops with an error at an entry that was just deleted, `is_instance_valid` inside it comes too late, and the rest of the course stayed uncleared. Mended in `races.gd`, `dispatch.gd`, `rescue.gd`; the rest of `src`: next point.
  - *Open, for the user:* a car of her own that she left standing on the course stays there (from the code, not built).
- **Something deleted in a list** (looked through on 2 Jan 2027, by a trial in Godot 4.8 and a watcher over the whole suite):
  - *What fails:* a loop with a type over a copy, an untyped sum or the keys of a dictionary (straight over a typed list it is fine); every lambda with a type in `filter`, `any`, `all`, `map`, `sort_custom`, where `filter` then gives an empty list and `any` false; `as T`, `x is T` and a typed parameter.
    So write `Variant` there and ask `is_instance_valid` first.
  - *Mended*, where the code reckons with something deleted or the list is tidied only now and then: the guards left in a job, the crew of a call, the trawler's crew, and all who read the passers-by (witnesses, tram and bus stops). A test for each.
  - *Not seen in the game itself:* 16 lists held something deleted for a while in 174 test files, and wherever the game had done the deleting, the readers were safe already. For the passers-by, the guards and the crews only tests did it.
  - *Left as they are*, tidied right before they are read: `trailer_yard.gd`, `tarrow_fleet.gd`, `parked_bikes.gd`, `field_forces.gd`, `Dispatch.on_duty` and `patrols`; `hud.gd` loops over two typed lists.
- **Failed now and then, cause mended, failure not seen again:** `test_delivery_to_places_3` (once on GitHub on 26 Dec 2026, passed on the second try).
  The delivery did not stop short, as this note said: the car came, 7 m away as usual there, but **damaged** ("race_long_way: 7 m away, health 890"; part 1 on 28 Dec: 882). Driven again and again: others hit it at junction 53 by (-506, 718), in 4 of 60 trips, down to 91 % health.
  With the sharp corners of pull request 69: 1 of 98, 96.5 %.
- **`test_boats`, "no launch came near":** mended 2 Jan 2027 (pull request 70). The launches had arrested her and gone home before the test looked.
- **The first start of a new Mac build** (27 Dec 2026, `Opening`, pull request 37): the cover stands at once, and behind it the shaders are made ready one by one with a line that fills. Measured with copies that had an app ID and a data folder of their own,
  three first starts each, on a Mac that never ran the game: first picture after 8 s (before: 104 to 108 s of empty window), longest standstill 15 s (before 97 to 101), ready after 131 s (before 126 to 130).
  **The wait itself is no shorter:** it is macOS compiling, on all cores. Later starts are as before: cover after 0.8 s, title after 2.9.
  - The skin (`SSS_STRENGTH`) switches Godot to another way of drawing. Coming late, it had everything before it compiled again, 59 s in one piece, so it is first on the list. Without that light the whole start would be 3 s shorter: not worth it.
  - **Godot's shader baker is no help here:** it needs Apple's Metal tools, which come with Xcode and are not on this Mac. Without them it saved 7 s and logged "Not enough bytes for uniform in shader container". It also does nothing in a `--headless` export.
  - **Can the wait be shorter? Looked into on 27 Dec 2026, and left as it is by the user's decision** (pull request 40, closed; the branch `shorter-first-start` holds the five lines for `export_presets.cfg`):
    - *Where the time goes.* macOS keeps two caches, `libraries` (shader text turned into Metal code) and `functions` (that code fitted to the chip). Runs up to a few seconds after the title: 131 s with both empty, 122 with only the first empty,
      15 with only the second, 7 with both full. So the text costs about 115 s and the chip 8. Drawing the shaders on the city's own meshes instead of a box would save only in those 8: not done.
    - *Why so much.* With motion vectors (MetalFX) or skin in view Godot compiles 22 versions of every world shader, 5 basic and 17 more, before the first picture. The game uses a few. No project setting was found that leaves the others out.
    - *The switch.* `GODOT_MTL_SHADER_LOAD_STRATEGY=lazy` compiles only what is used, as Godot always does on iOS. It has to be in the app's `Info.plist` (`application/additional_plist_content`, `LSEnvironment`), and holds when the app is started from the Finder or with `open`.

      | | without | with |
      |---|---|---|
      | Ready, a Mac that never ran the game (3 runs without; 4 with) | 130 to 131 s | 54 s |
      | Ready, a Mac that knows an older build (phase 3 of the places; 3 runs each) | 10.8, 11.4, 12.3 s | 14.9, 14.9, 15.1 s |
      | Title, later starts | 2.9 s | 2.9 s |
      | GPU time, mean of the eight views of `still.tscn` (3 runs each) | 17.74 ms | 17.99 ms |

    - *Why it was left out.* It saves 77 s once on each new Mac, but costs 0.25 ms on every frame (0.12 to 0.31 by view, the same in whatever order the versions ran), and new builds start 3 s later on a Mac that knows the game.
    - *Likely cause of that cost,* read in the source of Godot 4.8 and not proven: in `drivers/metal/rendering_device_driver_metal.cpp` all stages of a shader share one `MTLCompileOptions`, and `setPreserveInvariance` is changed for each. Lazy loading reads it
      later, when it may hold another stage's value. **If a later Godot mends this, try the switch again:** measure `still.tscn` with and without the variable first.
    - *Otherwise harmless:* three still views looked the same (flicker in motion was not looked for), and 15 views on all three islands by day, by night and in a storm, right after such a first start, had no frame over 32 ms.
    - *Four shaders at a time* behind the cover instead of one: about 1 s less, and a line that jumps. Not done.
    - *Not tried:* the shader baker with Apple's Metal tools. It could save most of the 115 s, but needs Xcode here, and probably macOS 14 for the players, as Godot skips the main shaders for 13. Only worth it if the Mac app goes to others.
    - *How to measure:* a copy of the app with another `CFBundleIdentifier` and, in an `override.cfg` beside its data, `config/use_custom_user_dir`: then both the caches of macOS and those of Godot are empty, and the saves are never touched. One start at a time.
  - The time on a Mac that knows an older build hangs on which build that was: 11 to 12 s after phase 3 of the places, 30 s in the one run after the builds of 27 Dec.
  - Left: while the city is built the cover stands still for up to 15 s on that very first start. To check a build, still let the first start run to its end.
- **Races end cleanly** (28 Dec 2026): a rival's wreck that had been taken away stopped `Races._hold_all()` with a script error, and whoever was still held at the start stayed held, her car too. Test: `test_a_rival_who_is_gone_holds_nobody_up`.
  "The Old Runway" failed on GitHub because an old aircraft wreck stood where the race turns off (moved in 5c565db): 11 runs of 11 were clean since. `fight_probe.gd` compiles again.
- Parts 2, 3 and 5 of the older work list are done. So is part 4 (sound): the user chose the car sounds by ear on 25 Dec 2026.
- The bridge to Skelmar opens when the first story is finished. Chapter two starts from there.
- Fixed on 25 Dec 2026: opening the phone started a looping ring that nothing stopped. It opens with the usual interface sound now, and ringing somebody
  rings once. `test_game_audio` fails if any interface sound loops. The Windows zip of 25 Dec was made before this and still has the fault, and the old slippery cars.

### The air base, Sollen Field (begun 27 Dec 2026)
The plan and what the user decided are in `docs/SOLLEN.md`: seven stages, built without stopping between them. The user approved all of it on 26 Dec 2026.
- [x] **1. Helicopters that fly.** Tarnmoor Dipper (light, 245 km/h) and Tarnmoor Bustard (transport, 216 km/h), from `tools/blender/build_aircraft.py`. Try them in the test block:
  `godot --path . res://scenes/test_block.tscn`. W and S lean, A and D turn, Q and E slide sideways, Space and C go up and down, L is the searchlight. With hands off it hangs still.
  F high up only asks; a second press jumps. New with it: **a fall now hurts**, from about 8 m, and 28 m is the end. Sounds are synthesised (`tools/audio/effects_air.py`), not judged by ear yet.
- [x] **2. Flying over the islands, and her own pads** (`src/world/helipads.gd`). Measured at 245 km/h, 60 m up (`scenes/fly_probe.tscn`, options in the script): median 17.7 ms over Port Maren, 19.2 over Skelmar,
  15.6 across the Sound, never without ground below, so the way the city loads stayed as it is. Streets are filled around the point below her (`Aircraft.below()`); from 130 m up nobody walks there.
  **Pads:** one on piles by the boatyard, hers from the start, and one beyond the old runway on Long Acre for 15,000 marks. Whatever she lands there, with nobody after her, is hers for good
  (`Profile.hangar`, `Profile.pads`; older saves load without them). One to a pad. The box in the corner mends it, and rebuilds a wreck. Saving in the air wakes her on the ground, or on a jetty.
  The constabulary: no officers on foot from 25 m up, no cars from 160 m, nobody out at sea. To try: `--show=own:dipper` puts one on the yard's pad. Tests: `test_helipads`, `test_helipad_acre`.
- [x] **3. The bare island** (`src/world/sollen_*.gd`, `airfield.gd`, `field_lights.gd`): 2.4 km long, east of Skelmar, with a runway of 2,000 by 45 m, taxiways, apron, four helicopter pads, roads, a basin for boats
  and one hill for the radar. A road on piers leads there from junction A3 on Long Acre; boats pass below. No chart shows island or road until she has come within 260 m of its shore (`Profile.found`), but by night
  its lamps show from Long Acre. Skelmar's houses, parking places and road numbers are the same as before. Tests: `test_sollen`. Pictures: `look.tscn` with x 6300 to 7300, z -1300 to 1100.
- [x] **4. The base** (`sollen_sites.gd` says what stands where; `field_sites.gd`, `garrison_sites.gd`, `field_fence.gd` draw it; `src/places/field/` is what happens there): three hangars, tower, field office, armoury,
  three barracks, fuel store, motor pool, radar, quay with a floating stage, four lookouts, floodlights, and a fence with two holes in it. To use: the switch of the field lights at the top of the tower (stairs outside),
  a drawer in the registry, a rifle rack that fills up again, a rail of uniforms. Five helicopters stand on the pads and in two hangars (`FlightLine`); one she takes is replaced once she has been away.
  `Profile.field` keeps what the base remembers of her.
- [x] **5. Troops and alarm** (`src/places/field/garrison.gd`, `soldier.gd`, `field_gate.gd`): posts, rounds, lookouts and a drill party in the mornings and afternoons, at most 36 men, filled around her and emptied behind her.
  Seen, she is told to leave and has 14 seconds; whoever stays, shoots, strikes a man or takes off in a machine sets off the alarm. They fight on the base only, give up when she is 160 m off the shore or unseen for 45 seconds, and the constabulary has no part in it.
  Ways in: a uniform (they look twice only within a few metres), a lorry (the boom goes up), a boat at night, the holes in the fence, or straight through the boom. With the field lights out they see 14 m instead of 25.
  Cost on the apron, measured with `bench.tscn -- --on=field`: median 15.5 ms without troops, 15.7 with them, 15.6 in an alarm.
- [x] **6. Machines** (`field_forces.gd`, `field_driver.gd`, `chase_pilot.gd`, `cargo_plane.gd`, `timetable.gd`; drawn in `tools/blender/vehicle_designs_5.py` and `build_aircraft.py`): field car, troop lorry and armoured car, all to steal and drive.
  A car goes its round while all is quiet. In an alarm field cars bring men, an armoured car comes with a gun, and a helicopter with a gunner follows her out to sea, then flies home and lands.
  The cargo plane lands at 5, 11, 17 and 23 o'clock, stands 2.6 hours on the apron with its ramp down and leaves. On the ground it brakes for what stands in its way and gives up if held long enough (`halted`). Nobody can fly it yet.
  Cost on the apron at 9:30, without garrison, with it, in an alarm: GPU median 15.2, 15.3, 15.3 ms; physics 1.5, 1.9, 3.1 ms. The display held the frames at 16.6 ms, so go by these.
  Tests: `test_field_forces`. New sounds, **not yet heard by the user**: `field_siren`, `propellers`.
- [x] **7. Missions** (`src/missions/story_three.gd`, watched by `Stage`): chapter three, after chapter two. **Empty Water**: a parish struck out of the register, lights at sea, a drawer in the field office.
  **Borrowed Wings**: take a helicopter, lose the one that follows, land on a pad of her own, which makes it hers. **Last Load**: stop the cargo plane before it takes off and get the deeds out of it.
  Then the parish is in the register again: from 9 to 18 o'clock visitors may walk about (`Garrison.is_open_day()`; taking off in a machine still means an alarm), and Brack starts **Open Day** (`sollen_races.gd`),
  two laps of 3.9 km up the runway and down the taxiway, from ten to five. Rivals go up to 60 m/s there (`pace`) instead of 34. A stand-in in a sports car came third in 3:44.
  Checkpoints do not save aircraft: her own are kept by `Helipads`, and others go back to the base. Tests: `test_chapter_three`, `test_races_sollen`. **Not played through by a person yet.**

**What was prepared then, built on 28 Dec 2026** (nobody has flown it by hand or listened to it yet; sounds are borrowed, but for the rocket's):
- **Paint** (`Livery`, `AircraftShop`): eight schemes at the box of any pad or in the hangar, with a preview, for 0.75% of the machine's price.
- **Her own hangar** (`AcreHangar`, 40,000 marks) in the ruin's old one by the airstrip on Long Acre: sliding doors, room for three with the one outside, a bench to mend, rebuild, paint and fit out. No house or road of Skelmar moved.
- **A light plane, Tarnmoor Whinchat** (`whinchat`, `Aeroplane`): lifts off after about 150 m, climbs 5.7 m/s, some 200 km/h, glides 1 to 8, warns 1.2 s before it stalls. W and S move the engine lever, Space and C climb and sink, A and D bank.
  It stands at the old airstrip and, on open days, at Sollen. Landed on her strip with nobody after her, it is hers.
- **The cargo plane** can be taken from its stand, which sets off the alarm. It needs Sollen's runway (about 1,040 m to lift off) and is too large to keep. "Last Load" is as it was.
- **Gun and rockets** (`CraftArms`, `CraftRocket`) for the Dipper, 65,000 marks, fitted and loaded only in the hangar: 360 rounds and 8 rockets. Buildings feel nothing. By a road, or aimed at one, the gun means heat 4 and a rocket heat 5; at Sollen an alarm.
  Shut near the school and during jobs, races and shifts. There is no police helicopter: heat 4 and 5 bring what they always did.
- Races used to take any aircraft for a car; now they refuse.
- **Loading at the planes' speed** (`fly_probe`, on a busy Mac): ground below in every run, up to 425 km/h, median 17 to 19 ms. Once a single frame of 130 ms over Port Maren.
- **Weak points:** an 8 m building stands 20 m past the strip's east end. Beyond the last island the wind turns a plane round, and over all of Skelmar while the story keeps the bridge shut.
- To look at: `--show=fly:whinchat:80`, `fly:dipper:60:armed+launch`, `hangar:dipper:wasp:armed`. Tests: `test_aircraft_paint`, `test_hangar`, `test_plane`, `test_cargo_flight`, `test_armed_helicopter`.

### Tarrowmouth, the port (begun 1 Jan 2027)
In Skelmar's south-west corner, as vast as the user asked for. The approved plan called it "Ostrand Docks", but Ostrand is a real port in Sweden; a web search for "Tarrowmouth" found no such place.
1. **Ground, built:** three piers, basins 13 m deep, quay walls with rungs, two moles, lighthouse, calmer water behind them (0.67 km²), its own district, people and traffic (`Tarrow`, `TarrowQuays`). Nothing else of Skelmar moved: `test_tarrow` holds houses and old roads to sums taken before.
2. **Working ground, built:** containers, tank farm, sheds, silos, the floating dock with a ship in it, far lights, dockers in three shifts (`TarrowYards`, `TarrowLights`).
   It is a floating dock since the sea is drawn wherever the ground lies below 0: one dug into the land would be full of water.
3. **Cranes and quay vehicles, built:** five cranes of over 70 m that load by the ships' timetable (`TarrowCranes`); Ines works number 3 from its cab (`CraneCab`: W and S run the trolley, Space and C the hoist).
   The straddle carrier "Dunmarrow Longshanks" and the forklift "Quillan Limpet" stand ready on two piers with containers and pallets to lift (`Lifter`, `TarrowFleet`, `vehicle_designs_9.py`). They belong to the port and fit into no garage.
   "Heavy Hands" is a paid shift on crane 3: four containers, paid by how gently they land. **Weak points:** from afar the carrier's hoist hangs at ground height; nobody has judged the feel, the sounds or a gamepad.
4. **Ships, built** (`TarrowTimes`, `TarrowCourses`, `TarrowShips`): the container ship Tarrow Meridian (200 m), the liner Vesperine, the tanker Ostra Keld and the grain ship Long Furrow come, lie and sail by the clock,
   each with two tugs, wake and horn; the way in takes six minutes. One can walk the liner's promenade and climb the container ship's ladder.
   **A tug to take** lies at the fish quay (`HarbourTug`, 23 km/h): R makes its line fast to the lighter (`TowBarge`) and casts it off. The line parts if she tears at it.
5. **Houses, built** (`TarrowTerminal`, `TarrowControl`, `TarrowCustoms`, `TarrowBar`, `TarrowFish`, `PortHouses`): terminal with dome, cafe and a board that follows the timetable, control tower with a lift and a telescope, House of Customs, The Eighth Bell, fish hall with its auction at dawn.
6. **To do there, built** (`PortJobs`, offered on the phone while she is on Skelmar):
   - "Nothing to Declare": crates from a dark buoy, by boat, and up The Cut past the wardens.
   - "Heavy Hands": four containers on crane 3, while the container ship is in.
   - "Donated Goods", 20:00 to 4:00: papers from the strong-box in the customs store past two guards, then the sealed container with the straddle carrier to the dark end of the pier, in five minutes.
   - "Dead Weight": tow a lighter of 260 t from off the entrance to the floating dock. A plain helmsman took 157 s for the tow.
   - The race "Graveyard Shift".
7. **Waiting for the user's ear:** five pairs of sounds on the listening page (horn, crane motor, container, locks, gong), generators on the branch `port-sounds`. Until then the port borrows other sounds.
8. **Measured** against `main` before the port (1ed7efe), graphics card, nobody about, in turn: outside the port 0.05 ms more by day on average, 0.13 at most; by night 0.03 to 0.26 ms. In the middle of the port 1 to 2.5 ms more than the bare ground before,
   but 13 to 17 ms in all, less than the capital (21 to 23). Ordinary rides into it: worst frame 29 ms. At 108 km/h: 27.5 and 31 ms, the capital 32 to 47. By night a Mac that warms up adds 1 ms to everything: measure such things in turn.
   `bench.tscn --rush` now names its slow frames. Those of 150 to 250 ms are Ines, run over, waking up in hospital behind the curtain.
9. **Still to come:** its sounds, once the user has chosen (the generators are on the branch `port-sounds`). **Weak points:** no ropes on the ready tug; she is not carried along when she walks on a moving tug; the fish hall is bare between the stalls and its price board has no numbers; the cookhouse board does not follow her standing.

### The bus of Port Maren (built 28 Dec 2026)
Line 7, **Harbour Ring**: 2.4 km through 18 junctions with 12 stops, laid by the turns a 10 m bus can take (`BusLine`). No house, lamp or parked car moved: `plan_print` gives the same fingerprint.
- **The bus** (`city_bus`, Dunmarrow Ostler, `vehicle_designs_7.py`): two doors to the kerb, 19 seats, an inside to walk about in (`BusCabin`, a body of its own on physics layer 7).
- **Service** (`BusService`): 1 bus at night, 6 in the rush hours. By the timetable each has its place at any time; only those near Ines are real ones, driven through the traffic (`BusDriver`), and none comes or goes in her sight.
  A late one stays late. A lap at 8 o'clock with her aboard took 628 s, 579 by the timetable.
- **Riding:** 2 marks. She can stand, walk, sit and get off at any stop; the HUD names the next one.
- **Trouble:** it goes round parked cars, opens short of a blocked stop, makes way for sirens, waits before a closed street, empties at a shot. A bus that has waited ten seconds at a green light goes next (`RoadGraph.asked`).
  No crew sets to work at a bus stop, and one that keeps her own bus waiting makes way.
- **Weak points:** a car left right at the mouth of a junction is not driven round. The whole lap is not in the tests, as it takes four minutes. The horn is borrowed (`horn_truck`).
- Tests: `test_bus_line`, `test_bus_ride`, `test_bus_streets`, `test_bus_traffic`, `test_bus_troubles`, `test_bus_crews`.

**Measured.** Frame times against `main` without buses, 8:00 with a crowd, eight views: +0.11 ms on average; the one view over the limit (+0.34) was noise (-0.08 with twenty samples each).
Jams in three runs of nine minutes at six places: 3 with buses, 4 without; traffic as fast (6.84 and 6.71 m/s), no bus hit anything.
The air base adds 0.62 ms in one view right before the hangar (17.9 ms there): a bigger wall in place of sky. Left as it is.

### The articulated lorry (built 28 Dec 2026)
A tractor (`tractor`, Dunmarrow Bosun, 7.4 t) and a box trailer (`trailer`, Holdfast, 9.7 m, 13 t) on a joint: `Tractor`, `Trailer`, drawn by `tools/blender/vehicle_designs_8.py`. How it connects is in `docs/INTERFACES.md`.
- **Take one** at Sound Freight in Landfall (two tractors, three trailers) or at the lorry park, where a coupled pair stands. Back under the trailer's front and stop: the interact key couples and uncouples, and a hint says how far off the pin is.
- **Driving:** 0 to 50 in 12 s, 100 km/h at most, 49 m to stop from 80. The trailer cuts in on bends and folds up if she overdoes it. In reverse the steering key sets the angle of the fold; let go, and the tractor straightens the pair.
- **Long Haul** can be done with her own trailer, for the same pay.
- **In the traffic of Skelmar** (`LongDriver`, `LongLorries`, `LongWay`): two by day, one at night, only over the 190 of 330 turns that they fit through. None in Port Maren, where 129 of 190 would fit.
  Jams in six runs of 375 s at five junctions: 2 with (0, 0, 2, 0, 0, 0), 6 without (4, 0, 1, 1, 0, 0); the rest of the traffic as fast (8.67 and 8.62 m/s). One bump at 2 m/s.
  With the final change to the drivers, which look for people across their whole width: Port Maren 5 in six runs of 540 s (1, 0, 0, 3, 0, 1) at 6.77 m/s, before it 8 at 6.88. Not counted on Skelmar again (the first version of it: 2 against 2).
  Frame times against `main`, 11:00 with a crowd, eight views, three runs each: -0.03 ms on average, +0.02 at worst.
- **A trailer is in the group `vehicles`, not in `cars`:** whoever looks for things in the way asks for `vehicles`; `cars` are those one can get into. It must not go into `CarSpec.IDS`.
- **Not checked:** the feel, the sound, a gamepad. **Weak points:** the white sides glow in full sun; the driver is hard to see at night; fire engine, bus, police and races take a trailer for an obstacle, but only the ambulance was tried against one.
- **To tune:** `tractor.tres`, `trailer.tres`, the fold angle in `tractor.gd`, the camera's distance and `OVER_LOAD` in `camera_rig.gd`.
- Tests: `test_long_lorry`, `_yard`, `_streets`, `_junctions`, `_landfall`, `_haul`, `_in_the_way`.

### What hid behind second tries (28 Dec 2026)
The bus line was merged although `test_rounds` had passed only on GitHub's second try; `main` was red afterwards. Each of these had a cause:
- **A bus and a box van stood nose to flank at junction 22 for good.** Heavy vehicles braked too softly and stopped up to 3.6 m too far over their line, and the turning bus had 0.2 m of air
  for cars 2.0 m wide. Now the line allows for the length (`TrafficDriver._line_before`), the pedal for the weight (`_pedal`), and `BusLine._hold_back` for 0.4 m and vehicles 2.5 m wide.
- **A bus rolled into the refuse crew it was to make room for.** In reverse the pedal was the same on every hill, too weak for 8 t: every heavy vehicle rolled 5 m down instead of going back.
- **The patrol of the air base stood frozen** where the loaded ground ends (2 of 56). It sets out only where the ground goes on, and is replaced if it stands.
- **A refuse bin came up under Ines's feet,** and the loader leaves a bin she stands on. New bins keep 6 m away from her.
- **Traffic ran over whoever stood just beside the strip a driver looks at** (`test_fire_house`, without a failed check: the shift was gone and the test waited for it). The strip was 1.7 m wide whatever he drove, 2.3 m for the bus,
  so within about 15 cm outside it people were brushed at full speed, and that kills. Filmed in figures: a van at 50 km/h, 49 m of free road before it, Ines 1.34 m from its middle. `TrafficDriver` and `BusDriver` now look for people
  across the whole width and 0.1 m on either side (`_wide_query`), and pass those who stand outside the strip at walking pace (`_pace_beside_people`): a touch hurts from 3 m/s on. Whoever stands in the strip is waited for, as before.
  The first version waited for everybody, and a refuse lorry stood for ever before Ines's shoulder at the kerb: GitHub's second try showed it (`test_refuse_round`). Tests: `test_traffic_people`, `test_bus_people`.
- **The blind driver of `test_fire_house` met a bus:** the line goes past the gate, engine and bus stood locked together, and by the code the bus line may tow the engine after 25 s (the lock was seen, the towing not). No buses in that test now.
- `test_fire_house` let the hose spray at whatever stood beside a random call. It aims along the street now. What it met on GitHub is not known.

Jams at six places of the bus line, six runs of nine minutes each: 8 before (1, 2, 0, 5, 0, 0) and 8 after (2, 5, 0, 0, 0, 1). The runs differ so much that three are too few to compare by.
Both runs with 5 had them at one junction, the one by (-40, 320): cars from its side roads stand face to face in the middle. It did that before the buses too; the cause is not looked for.

**Known cause of a second try, `test_fire_house`** ("137 marks a minute at the first grade", then 141; the test allows 75 to 135; `main` on 28 Dec 2026, GitHub run 52313928619, and pull request 55).
A fire is paid by its distance from the fire house, but the second drive begins at the first fire, so a second fire close to the first pays well for a short drive. 72 whole shifts on 2 Jan 2027: 90 to 136 marks a minute, 103 in the middle, one over 135.
**The pay stays as it is** (decided by the user, 2 Jan 2027, against paying the metres really driven), and so does the limit: the test can still fail about once in 70 shifts.

**`test_bus_people` failed now and then** ("hurt 5"): mended on 28 Dec 2026, see "Traffic gets free again".

`tests/test_waiting_lines.gd` covers the first two for every vehicle in the traffic. The rule in `CLAUDE.md` has changed with this: a second try has to be explained before merging, unless the same failure happens on `main` too.

### Round 1 of the vehicle plan, measured together (28 Dec 2026)
Frame times with a crowd and traffic at 8:00, nine viewpoints on both islands, three runs each by turns against the version before: 0.03 ms more on average, 0.29 ms at worst (the harbour, limit 0.3).
**The stand-in at the helm** in the boat races now turns back for a missed mark like the one in the cars (`RaceCase`): in the quicker Dunlin she cut one corner so close that about every fourth run missed it.

### Sounds of the newer vehicles (chosen by the user by ear, 28 Dec 2026)
All synthesised. Engines and starts in `tools/audio/engines.py`, the rest in `effects_work.py`. Do not change them without asking.
- **New:** `single` (scooter, cart), `twin` (road bike), `outboard` (Dunlin), `slow_diesel` (Marthe Elin), each with its own start; `bus_doors`, `refuse_press`, `craft_rocket_away`.
- **Kept as they were, over a new one:** the bus has the lorry's engine and start, the helicopter's gun sounds like the rifle.
- Not asked about: box van, off-roader, the aircraft, `horn_truck` for the bus. The user heard the sounds on a page, not in play: how loud the press and the rocket are there was set by figures.
- Tests: `test_audio` (`test_cars_sound_as_chosen`).

### Four work vehicles (built 28 Dec 2026)
Step 2 of the vehicle plan. Drawn in `tools/blender/vehicle_designs_6.py`; bins and boxes in `build_street.py`.
- **Box van, Dunmarrow Sumpter** (`box_van`, 126 km/h): in traffic, and from 5:30 to 11:30, not on Sundays, it delivers near Ines: parks by a shop, the driver carries one or two boxes to the door and drives on (`Delivery`).
- **Off-roader, Brannoch Bracken** (`trail_car`, 157 km/h, 7.3 s): open, four driven wheels. Climbs 30 degrees, dry and wet, where hatch, saloon, pickup and van give up at once.
- **Refuse lorry, Dunmarrow Raker** (`refuse_lorry`): Monday to Friday, 6 to 11 h, in both towns, three to five stops. The loader rides on the step, fetches the bins, has them tipped and puts them back (`RefuseRound`).
  If Ines takes it, both men run. It is in nobody's ordinary traffic.
- **Three-wheeled cart, Quillan Cockle** (`delivery_cart`, 50 km/h): one wheel in front. In the physics it still has four, the front two 12 cm apart, so no other car changed.
- **When** (`Rounds`): one at a time, from out of sight, never during a job or a race. To tune: `PAUSE`, `FIRST`.
- **A car sent for from the garage** used to wait behind the refuse lorry until it gave up. Now the crew packs up after six seconds, as for a race, and no round begins while a car is on its way
  (`CarDelivery.waits_behind`). Found by GitHub: `test_delivery_to_places_2` failed about every second time.
- **Mended on the way:** crews on foot no longer try to climb ledges too tall for them (`FootWay`), which goes for ambulance and fire crews too.
- **The draws of Port Maren's traffic** in `test_new_vehicles` were made anew on purpose, as three of the four joined it.
- **Not checked:** the sounds of box van and off-roader are borrowed and not yet heard by the user.
- **Weak points:** many shops lie on streets where a van may not stop, so deliveries are rare there. `TrafficDriver` looks 1.7 m wide ahead, so other wide vehicles can still brush people beside the lane.
- Tests: `test_work_vehicles`, `test_off_road`, `test_rounds`, `test_refuse_round`, `test_refuse_skelmar`, `test_refuse_traffic`, `test_refuse_trouble`.

### Two more boats (built 28 Dec 2026)
Step 6 of the vehicle plan. Models: `tools/blender/boat_designs_2.py`.
- **Skerrow Dunlin** (`dunlin`), a fast inflatable, 52,000 marks at the boatyard: 98 km/h, 0 to 54 km/h in 1.7 s, stops from top speed in 39 m (the Gannet: 87 km/h, 2.3 s, 37 m). The police have none.
  In "Round the Skerries" she left everyone behind, so one rival brings a Dunlin when Ines does, and only then. Stand-ins of equal skill come 3 s apart (`test_races_afloat`).
- **The trawler Marthe Elin** (`trawler`, 19 m; `TrawlerDay`, `TrawlerService`, `Trawler`): leaves the fishing quay at 5:00, tows two legs off the south-west coast, is home by 15:00 and lies there overnight.
  By the clock she is somewhere at any time; within 600 m she is a real boat with a skipper and a deckhand. She stops for swimmers, goes round boats, and waits during boat races and story jobs with a boat.
  Ines can climb aboard, walk on the deck under way and take the wheel: the crew jumps, it counts as theft, and she makes 18 km/h. Taken or sunk, she is replaced the next day (`Profile.trawler_lost`).
- `trawler` stays out of `CarSpec.BOATS`: `test_boats` allows 0.25 m between hull and swell, and so deep a hull strays up to 0.54.
- **Not checked:** a gamepad, "Lee Shore" played beside the trawler.
- **Weak points:** on deck the camera passes through net drum and wheelhouse; gulls look large close to the camera; the far picture has no wake.
- Tests: `test_more_boats`, `test_trawler`, `test_races_afloat`.

### Motorcycles in the city (built 28 Dec 2026)
Step 4 of the vehicle plan. The user rode both in the test block on 28 Dec 2026 and called them good: **do not change how Ines's own bike rides without asking.**
- **Quillan Thimble** (`scooter`): 0 to 60 in 5.3 s, 86 km/h. **Astrel Whimbrel** (`road_bike`): 0 to 100 in 3.7 s, 233 km/h. Drawn by `tools/blender/build_bikes.py`. They are in `BikeSpec.KINDS`, not in `CarSpec.IDS`.
- **Riding** (`src/vehicles/bike.gd`, a `Car` with two wheels): the bar asks for a bend, the bike tips to the lean that bend needs, and the bend follows from the lean. Space locks the rear wheel. Getting off above 25 km/h is a fall.
  A wall at 40 km/h or a crooked landing throws her (`Player.thrown_off`). She gets up and can ride the same bike again. At 80 km/h it costs about half her health, at 170 it is the end. A companion sits behind her with a helmet on.
- **Hers:** the garage keeps, mends, tunes and paints one, the delivery service rides it to her, Copperline Motors has one of each every week. No brakes to buy for it, no races, no crates from the market hall.
- **Parked** (`ParkedBikes`): 196 places in Port Maren, at most 9 bikes near her. They follow from the map alone. One on its stand sleeps. One she rides away on is cleared once she has left it far behind.
- **In the traffic** (`RiderDriver`, shares in `BikeSpec.TRAFFIC`): about two near her in Port Maren, one on Skelmar. At a red light a rider passes the standing cars, waits beside the first and is away before it: only where there are lights, never over tram rails,
  beside a crew or on the right of a long vehicle. One who is struck falls, gets up and runs, or is dead (`ThrownRider`), and the police see it as running somebody over. She can pull one off.
- **Mended for all drivers:** the look ahead cut the corner at the end of a road and missed a bike that stood at the line. One piece of it ends there now (`TrafficDriver._free_way`).
- **Jams, Port Maren,** five places, 300 s a run at 11:00: 10 in 18 runs with riders, 13 in 18 without; the traffic as fast (7.76 and 7.71 m/s in the last twelve of each). Six runs alone had said 5 against 1. Most are at the junctions of roads 17, 45, 46 and 55, cars nose to nose:
  mended since, see "Traffic gets free again". Skelmar: none in six runs each, counted before the last changes to the drivers. In the 18 runs with riders nobody fell by himself and nobody touched anything while passing a queue (18 began to, 13 reached the front).
- **Frame times** against `main`, 11:00 with a crowd, eight views on both islands, three runs each by turns, graphics chip: 0.06 ms more on average, 0.16 at worst (limit 0.3). Against the version before the lorry: -0.03 on average, 0.03 at worst.
  That also covers the lorry's last change to the drivers. Short rides with `bench.tscn` showed no more time for physics (4 to 5 ms in both).
- **Decided by the user on 28 Dec 2026: her own bike keeps steering on slopes as it does.** It runs wide downhill and turns in too far uphill (`aside` in `Bike._integrate_forces`). That is no fault to mend: only the computer's riders have the cure, or they left their lane by up to 10 m.
- **Not checked:** the feel in the streets, the sound of several at once, pictures of the garage page with a bike, a gamepad, police chases, shooting from the saddle.
- **Weak points:** bullets pass through riders, as through people in cars; a rider does not come back for his bike; in the turn of a junction one can still be struck from behind.
- **To tune:** `BikeSpec.TRAFFIC`, `ParkedBikes.MOST`; `CREEP`, `ROOM`, `FAR` and `SIDEWAYS` in `rider_driver.gd`; `KNOCKED_AT`, `BAR_IN`, `BAR_OUT`, `LEAN_PULL_BIKE`, `THROW_AT` and `HURT` in `bike.gd`; the two `.tres` files; `TILT` in `camera_rig.gd`.
- Tests: `test_bikes`, `_garage`, `_dealer`, `_parked`, `_riders`, `_filtering`, `_hills`. The test block (`godot --path . res://scenes/test_block.tscn`) has both beside a slalom, a ramp and a hill.

### Two special cars by phone (built 26 Dec 2026, the Hammerman rebuilt on 27 Dec after the user's first drive)
Phone, "Special cars": 600 marks for every call, and a driver of Slipway Hire brings it to the nearest road. Nobody else has one: not in traffic, at the kerb, in shops, side jobs or rivals' hands.
- **Astrel Shearwater** (`supercar`): 0 to 100 in 1.9 s, 362 km/h, 25 m from 100 to a stop, 1.6 g in bends. Four driven wheels and downforce (`CarSpec.downforce`).
- **Dunmarrow Hammerman** (`rocket_truck`): 60 tonnes, a lorry's size. As a lorry 12 s and 151 km/h; with the rocket (hold Shift, A on the gamepad) 0 to 100 in 2.2 s and 251 km/h, without a fuel limit.
- **The Hammerman stays upright and grips** (27 Dec 2026, after the user's first drive: it tipped over too easily and slid). 60 tonnes instead of 30, with engine, rocket, brakes and drag doubled, so its pace is the same.
  Weight alone changed nothing: at 30, 60 and 90 t it tipped in the same crashes, as walls and banks do not give. What helps is a centre of mass at 0.4 m instead of 0.8 and `CarSpec.steady` (`Car._stay_upright`),
  which pulls it level beyond 3.5 degrees of lean. Grip 1.5 instead of 0.95; without the lower centre it fell over in plain bends. Two seconds of steering at 100 km/h turn it 56 degrees (before 37), and it
  stops from 100 in 40 m, wet or dry (before 42 and 51). Of 405 crashes 24 left it far off level before, none now (`test_steady`). To tune: `grip` and `steady` in `rocket_truck.tres`. **Not driven by the user yet.**
- **Ramming** (`Car._ram`): it feels a little ahead of its nose and throws lighter vehicles aside before they touch. Left to the collision alone they rolled under it and it came to rest on top.
  It loses a tenth of its speed at most to a car, a third to a tram, and very little health. Houses still stop it.
- **Trams** leave their rails (`TramService.derail`): a loose body takes the tram's place, up to three passengers climb out and run, and the timetable sends another. Not while Ines is aboard. It counts as vandalism.
- **Calling** (`CarDelivery.call_out`): not while she is wanted; the 600 come back if it cannot reach her. Left 250 m behind or wrecked it is gone. The garage mends and paints it but never keeps it. A job saved
  in one brings it back, still hired. Both may be used in races.
- **Loading at 360 km/h:** the main worry, and there is none. `bench.tscn -- --rush=100 --on=G11:G21` (or `--on=bridge`): never bare ground, everything loaded as far as the next junction, no slower than at 250 km/h.
- **Sounds:** a new ten-cylinder engine and the rocket, both synthesised and chosen by the user by ear on 26 Dec 2026, over an eight, the sports car's six and a deeper rocket. The Hammerman has the lorry's engine.
- **Frame time:** flame, light and smoke together cost about 0.5 ms, standing in Port Maren at night at 2560x1600 (17.1 against 16.6 ms).
- **Armour** (`CarSpec.frailty`, the share of a hit that gets through; asked for on 26 Dec 2026): 0.2 for both, 1 for everything else. Dents, panels, glass and lamps hold out in the same measure.
  Into a wall at 360 km/h the Shearwater keeps 56% (before: burnt out at 180), the Hammerman 96% at 250 km/h. Rifle shots to set them on fire: 192 and 1324 (before 39 and 265; a saloon 30). If chases
  get dull, raise the figure in `assets/vehicles/supercar.tres` or `rocket_truck.tres`.
- Tests: `test_specials`, `test_steady`, `test_hire`, `test_tram_ram`, `test_armour`; `TramCase` holds what the two tram files share.

### Places worth walking into (all phases built, 27 Dec 2026)
**The whole plan, with phases 4 to 7, is in `docs/PLACES.md`. The user on phase 1, 27 Dec 2026: "Good, go on like this". Phases 2 and 3 are not judged yet.**

Asked for on 26 Dec 2026: many more places to enter, each with something to do that lasts. The user chose both islands, Port Maren first, and phases of three or four places without a stop for approval.
The rule: no room is only scenery. What is done there changes money, health, a friendship, a belonging, the police or the save. **Phase 1, an evening out:**
- **Third Bell Noodles** (up from the ferry, 11:00 to 23:30): sit at the bar and eat. A meal heals and helps for eight hours: small wounds close further, or she runs a little faster. Buns go in the bag.
- **Sundry Arcade** (opposite Mira Voss, 12:00 to 01:00): Skerry and Deadweight, two games of our own. Tickets buy gifts and a jacket. One machine a day is out of order and can be mended for 45 marks.
- **Ostler Barbers** (by the safehouse, 9:00 to 21:00): seven cuts, eight colours. A new look ends one search sooner (1.6 times), and the chair can be taken during a search once nobody has seen her for 4 s.
- **Pilot's Rest:** darts against three people for 10 to 80 marks, a piano with a song to learn, stools. A drink makes the hand wander.
- **Shifts** at the noodle bar and the Pilot's Rest: two and a half minutes; guests say an order once. A stand-in who forgets nothing earns about 255 marks at first; four grades raise it to 1.6 times.
- **Friendships** with Suvi, Pim, Cass and Halina, by visits, gifts and shifts. Friends give discounts, close friends something free each day. Phone: "People" and "Bag".
- **Doors** of the three new places lock out of hours. The older shops stay open as before. Shopkeepers and guests now count as witnesses.
- Fairness, tried by stand-ins: darts against Nell, Dow and Wick are won 86, 69 and 39 times in 100 by a middling hand. With a reaction time of 0.15 s Skerry gives about 1050 points, and Pim's 1500 falls about once in ten.
- **Frame time:** right in front of the window of a new room, at 20:00 with a crowd, at first 1.1 ms more than before. Mended in phase 2, see there.
- Ines's other haircuts are borrowed from another body of the same set (`CharacterModel.LENDER`), as her own model has only the knot.
- Phase 1 is in `main` (pull request 5, 377 tests on GitHub, no second try).

**For the user to play and to listen to** (phases 4 to 7: tested, tried by stand-ins and looked at in pictures, but never played by a person):
1. Kestrel Cabs, a shift with four fares: is the ride gauge fair? Then a parcel round.
2. Ashworks Fire House, a shift: does aiming the water feel right, and does the engine reach the fire in time?
3. Copperline Motors: a trial drive, a purchase, tuning at Coldwell and Dray.
4. An evening: a film at the cinema, a record for the home, cards in the Basalt Room.
5. Skelmar: an account and a loan at the bank, a load over the bridge, and the four visits of the robbery.
6. One side story, from the first word of a friend to its end, and an evening with Cass or Nadia: is the tone right?
- Sounds nobody has heard yet: `cab_radio`, `car_keys`, `station_bell`, `fire_hose`, `fire_burns`, `card_deal`, `chips_down`, the four records, `vault_wheel`, `vault_door`.

**Phase 7, tying it together** (`src/places/together/`):
- In `main` since 27 Dec (pull request 33, 617 tests on GitHub, no second try).
- **Eight side stories** (`Quests`), each through at least three places. A friend speaks of one, or an old paper in the library of Skelmar leads to it. The phone lists them under "Side stories", with what comes next.
- **What the houses were** (`Pasts`): one thing to find in each of seventeen houses, the bank of Skelmar among them. Whoever has found all gets a picture for her home and 500 marks.
- **Happenings** (`Happenings`): the lamps go out, two people fight, an inspector writes, a child is lost, a gentleman makes an offer. One a day at most, on a little more than half of the days, never while she has something else in hand.
- **Closer than friends** (`Closeness`) with Cass or Nadia, five evenings each, told in talk alone. She has to say yes each time, she can remain friends, and nothing asks for it.
- **Balance:** `test_balance` lives twenty days by the real rules of every source. Marks a minute: races 241, cab 117, trade 104, parcels 83, noodle bar 81, four businesses 81 (over the whole day, their price not counted), Pilot's Rest 74, fire engine 76,
  burglary 62, Slack Tide 9, darts 8. Drives and driving are reckoned, not driven. Nothing comes near twice the races. The bank robbery pays 14,000 marks once, as much as the last job of the story.
- Left as it is: takings do not depend on opening hours, and a friend does not come in while Ines is in the room already (somebody would have to appear before her eyes).
- Tests: `test_quests`, `test_happenings`, `test_far_past`, `test_balance`, and `test_old_saves` for a save from before.
- Frame times against phase 6, by turns, before six houses by day and by night: 0.02 ms less to 0.05 ms more.
- **Drivers of the constabulary, the ambulance, the fire engine and the cab** (`RouteDriver`), held up twice, now go round the obstacle along their street. Before, they swung out beside the straight line to their goal, wider each time, and could end
  against house walls until the car was scrap (seen in about 1 cab shift of 12 driven by the stand-in; none in 24 since).

**Phase 6, the rooms of Skelmar** (`src/places/skelmar/`):
- In `main` since 27 Dec (pull request 32, 603 tests on GitHub, no second try after the last repairs).
- **Bank, Harrier & Lowe** (Ottoline Lowe): an account that pays 1% a day on the first 10,000 marks, counted in waking hours; loans of 1,000 to 10,000 with letters and in the end the bailiffs; a box for 200 marks.
  It can be robbed once, in four visits, for 14,000 marks.
- **Law Courts:** a hearing with three ways to answer, and filing in the archive, which works off 95 to 144 marks of a fine a go, twice a day.
- **Library** (Osmund): fourteen old papers, eight of which lead to the side stories of phase 7. Whoever is loud finds the desk shut.
- **Trade over the bridge:** six goods between Bettine in the Market Hall and Corin Bray at the freight desk of the ferry terminal, price boards, a page on the phone. The load stays with the car. Lamp oil without a stamp may be found at the toll gate.
  Stand-ins over 60 days, marks a minute: sports car 82, hatch 93, saloon 99, estate 106, pickup 118, van 127, lorry 133; careless trade about 1. The races bring about 215.
- **Two guests,** Casimir Dole in the Grand Hotel and Philippa Renn in Meridian House: three visits each.
- **Fire shifts from Skelmar's station:** sign the turnout sheet on the back wall (`Brigade`). The grade is the same as at the Ashworks.
- The story comes first in all these rooms (`Town.is_story_room`): while a job plays there, the new things wait.
- Tests: `test_skelmar_rooms`, `test_bank`, `test_bank_job`, `test_courts`, `test_library`, `test_market`, `test_guests`, `test_brigade`.
- New sounds, not yet heard by the user: `vault_wheel`, `vault_door`.
- Frame times against phase 5, by turns, before six houses by day and by night: 0.01 to 0.18 ms more (the bank, at night; limit 0.3).
  **Skin in view costs about 0.6 ms** at 2560x1600, from the first person near enough to be drawn in full: the light in their skin is a pass over the whole picture. In play Ines is always in view and pays for it.
  `still.tscn` hid her for a day, and one passer-by before the bank then looked like 0.8 ms more. She now stands ahead of the camera there, as in play.
- **Ground near the edge of a chunk** (mended here, an old fault): a piece of road is built by the chunk in which it begins, so for some metres past an edge the paving is the neighbour's. `City.is_loaded` asked one chunk only, and
  whatever was put down there before the neighbour had come (cars, fires, people) sank 0.3 m into the earth or fell through. It now asks every chunk within 14 m.
- Mended with it at the fire shifts: the helper gets out only where there is ground and a short way to the pump, the mark behind the engine lies on the road on a hill too, and a long drive pays a little more (0.15 marks a metre, was 0.12).
  `test_fire_house` failed about 1 run in 4 before and passed 30 of 30 after.

**Phase 5, nights and money** (`src/places/nights/`):
- In `main` since 27 Dec (pull request 31). Frame times against phase 4, by turns, before six houses by day and by night: from 0.51 ms less to 0.25 ms more (the record shop in the morning, a plain house before).
- **Lamplight Cinema** (Nadia Ferrant): four films of our own, about two minutes each, painted by the game shot by shot (`FilmReel`). Six showings a day, 12 marks. Friends may enter the projection room; from there a ladder leads to the roof.
  The sign reads LAMP until three faults behind it are mended (150 marks).
- **Cinder Street Vinyl** (Joss Arkwell): records to hear in the shop, to buy, and to play at home. **Tidewrack Books** (Maud Ellery): books that teach something once read, such as cheaper repairs.
- **The Basalt Room** (Isaura Quent): Slack Tide, a card game of our own for several stakes, once Halina or Penrose has spoken for her. Stand-ins: a careless hand loses 9.5% of its stakes, a fair one wins 2.7%, a good one 8.6%.
- **Businesses:** laundry 14,000, noodle bar 18,000, arcade 26,000, cinema 40,000 marks, sold only to a close friend. A ledger with stock, three helpers to choose from and decisions. A till fills only while Ines is up, sixteen hours a day at most, and stops after three days
  without a visit. Sleeping and waiting earn nothing. Stand-ins over 60 days: careful play pays a shop back in 29 to 31 days, plain play in 33 to 35, careless play brings about 1.2% of the price a day.
- **Evenings:** nine friends go out twice a week after work, to the Pilot's Rest, the cinema or the Basalt Room. An hour together adds friendship, once a day. The phone says where they are.
- Weak points: takings do not depend on a shop's opening hours; a shop's decisions repeat after five; a friend does not come in while Ines is already in the room.
- Tests: `test_cinema`, `test_records`, `test_books`, `test_slack_tide`, `test_businesses`, `test_evenings`, `test_old_saves`.
- New sounds, not yet heard by the user: `card_deal`, `chips_down` and the four records.

**Phase 4, work and wheels** (`src/places/work/`):
- In `main` since 27 Dec (pull request 30). Frame times against the version before, by turns, at the three houses by day and by night: from 1.2 ms less to 0.14 ms more.
- **Kestrel Cabs** (Rafe Tolliver, never closes): a shift is four fares. The HUD shows how the passenger feels: hard braking, fast bends, knocks and lateness cost the tip. One fare in three is odd (in a hurry, asleep, leaves something behind, runs without paying).
  Better cars by grade; at the top also fares to Skelmar and back, once the bridge is open.
- **Ashworks Fire House** (Idris Coyle, never closes): two calls. She drives the Bellman, takes the hose at the back and aims the water herself, for 40 to 65 s. A car, crates and bins, or a shed burn; only water near the glowing seats counts.
  From the third grade a helper stands at the pump. Polishing the brass (20 marks, once a day) and a dressing (30).
- **Copperline Motors** (Lotte Amsel, 9:00 to 19:00): four cars a week, two new and two used with faults under the bonnet, three minutes to try one out. Bought cars have papers: they can be traded in for half, and a write-off is rebuilt for a tenth.
- **Coldwell and Dray:** engine and brakes in two steps, five lamp colours, wear. The extra power fades out in bends, so the cars hold the road as before; a tuned car gains at most 8 s in a race. **Parcel rounds** from a rack: five doors in any order, knocks cost pay.
- **Every piece of work is paid at once.** Quitting, a wreck, an arrest or death keep what was earned. Grades are on the phone under "Work".
- **Gates** that stand back from the pavement get a concrete drive or a longer ramp and a dropped kerb (`Building._doorway`, `_drive_up`).
- **Tried by stand-ins, in empty streets:** cab 100 to 130 marks a minute at the first grade, fire 100 (173 at the last), parcels 72 to 105, a planned Skelmar run 176. The aim was 100, and 160 at the top. A player in traffic will be slower; nobody has measured that.
- **Weak points:** nobody has driven a shift by hand. A car that is not brought back from trying out can be kept, without papers. The camera is cramped when she gets into the engine in its bay. The stand-ins' figures vary from run to run.
- **Mended on 27 Dec 2026: the road through the power station** (A2 to A5, road 101). The station stood on it, not only its yard: 75 m of the road ran through the turbine hall and a cooling stack. Neither has moved, as either would have changed the houses after it.
  The station now stands round the road (`Landmarks._power_station`, `_yard`): hall and stacks on the seaward side, the separators on the other, the road in a walled hollow between them, the pipes on a gantry above the wires.
  The plan of the town is the same to the last house (`plan_print.tscn`). `test_power_station` drives a car through both ways; `test_no_plot_lies_over_a_road` finds no other such plot on Port Maren or Skelmar.
  In `main` with pull request #35. 621 tests passed; frame times at the station are 0.15 to 0.5 ms lower than before, by day and by night.
  The cause is still there: `LotPlan._fits` looks at twelve points of a plot, 30 m apart under a large one. Looking closer could move houses, so a test watches instead. The first valve of "Pressure Drop" was in the lanes; it is in the yard before the hall now (decided by the user), the other two spots are where they were.
- **Mended before the merge:** fires in bends on a slope lay up to 0.4 m under the pavement, where no water reached them; the helper at the hose gave up if the way was blocked once. 144 fires were measured afterwards: all within 2 cm of the ground.
- Tests: `test_cabs`, `test_parcel_rounds`, `test_shifts_over_the_bridge`, `test_fire_house`, `test_car_dealer`, `test_car_dealer_2`, `test_tuning`, `test_tuning_handling`, `test_tuning_handling_2`, `test_old_saves` (a save as of phase 3 loads and loses nothing).
- New sounds, not yet heard by the user: `cab_radio`, `car_keys`, `station_bell`, `fire_hose`, `fire_burns`.

**Phase 3, somewhere to live** (`src/places/home/`, `src/world/home_rooms.gd`):
- **Dovecote Rentals** (up from the ferry, 9:00 to 18:00, Ansel Dovecote): a flat on the Terraces for 150 marks a week or 6,000 for good, Quayle Cottage by the lighthouse for 28,000. What she owns sells for four fifths.
  Rent is taken every seventh day, never during a job. If she is short: a message, a week's grace, then a new lock. Paying at the desk opens it, and nothing is lost. A friend pays a tenth less, a close friend has two weeks.
- **Furnishing:** both homes start bare. Ten spots in the flat, fourteen in the cottage, 51 pieces from 40 to 900 marks. The catalogue by the door shows each in its place before it is paid for. Better pieces make a night help for longer.
- **Living there:** sleep (rested: small wounds close further), shower (sobers her, and a visit counts double for 6 hours), cook (12 marks, every 8 hours, heals 25), wardrobe, and one trunk for all homes that nobody searches.
  Shower, stove, wardrobe and trunk are in the safehouse and at Landfall too.
- **The keeper's cellar:** a hatch with a dial in the cottage. A brass plate there names a year, the logbook at the lighthouse has the figures. Below: 1,500 marks, the old lens for the living room, a bunk to lie low, and searches end 3.2 times as fast.
- **Greywater Laundry** (west side, 7:00 to 22:00, Wenna Sorrel): a reported crime notes what she wore. For three days a search ends more slowly for that outfit (0.8 times) and witnesses ring sooner (0.75 of the time). Washing for 25 marks clears it, other clothes avoid it.
  Four notes from pockets, one after another, lead to a stair, to Penrose, to Halina and to a locker at the ferry terminal. Folding a basket pays 25 marks once a day.
- **How it is drawn:** the furniture is one mesh for each home, built on another thread, a child of the room's mesh with the same paint, so the lamps light it as they do the walls (`HomeLife`, `HomePieces`).
- **Frame time:** close in front of each new window, furnished, with a crowd, `main` and this by turns, three runs each: at first 0.4 to 0.6 ms more, now -0.10 to 0.14 (limit 0.3). From the street the real lamps of these four rooms are out
  (`Town._is_at`), and the room's own paint shows their light instead; they come on as Ines reaches the door. People there get the simple mesh from 8 m. **The older rooms could have the same.**
- The floor pattern of every room now ends at the front wall (`Interiors.FLOOR_FROM`); it used to show below the shop windows. At some doorsteps a small patch of floor still lies over the stone.
- Not built: washing never fails to turn out the next note, although the plan said "sometimes". The notes come with four separate washes, each once the last is settled.
- Phase 3 is in `main` (pull request 28, all tests passed on GitHub, no second try).
- Phone: "Homes" shows rent and sets a course. New sounds, not yet heard by the user: `shower`, `frying`, `washing_drum`, `trunk_lid`.
- Tests: `test_homes`, `test_laundry`. Pictures: `look.tscn` with `--home=0` to `4` (which piece of every kind) or `--home=bare`.

**Phase 2, the wrong side of the counter** (`src/places/law/`, `src/world/law_rooms.gd`):
- **Break-ins:** every place that closes can be entered at night with a bent wire (Penrose sells them). Pins are lifted one by one; a slip can be heard, and the third breaks the wire. Tills hold 60 to 160 marks.
- **Vesper Jewellers** (Exchange, 9:00 to 19:00): by day gifts, a clock to regulate for 80 marks (the dial of a safe, to practise), and a tooth for Penrose's music box. By night 40 s to find the alarm box and cut
  one of five wires by the fitter's note, a night man on his rounds, four glass cases (standing she breaks them, crouching she cuts them) and a safe opened by ear. Loot and shelves come back after 3 to 5 days.
- **Afterwards:** the shop stays shut for a day and the paper writes about it. If she was seen, its keeper wants nothing to do with her for 3 days and the friendship cools.
- **Penrose Antiques** (Exchange, 10:00 to 21:30): buys five stolen things a day for 40 to 70 per cent, by friendship. A clue in the room opens the cabinet to a hidden room; there a search ends 3.2 times sooner.
  *The solution:* set the tall clock to twenty past four, as on the brass plate of the painting.
- **Constabulary hall:** Sergeant Tamm keeps a book of what was reported. It can be paid; owing 1000 or more, searches last longer. Stolen things can be handed in "found in the street".
- **The cell:** an arrest at level 3 or more, outside a job, ends there. Pay bail, wait ten hours (half is struck off), pick the lock while Tamm writes, or loosen the grating on three stays: a drain leads to Penrose's
  hidden room, and later back. Stolen goods stay in the locker, from where they can be stolen again. Weapons come back in every case. Below level 3, and on Skelmar, an arrest is as before.
- **Standing:** each district remembers what was seen there, a point fades a day. It moves prices (8% less to 20% more) and how soon people call the constables.
- **Closed rooms** burn their lamps low.
- **Tried by a stand-in:** crouching past the night man to the alarm box goes unseen 22 times in 28, walking upright never (0 of 14). He sees less in the dark (`Sentry.gloom`); the story's guards are unchanged.
- **Frame time:** in front of the six new rooms (phases 1 and 2) a frame took 1.0 to 1.9 ms longer than before, against the 0.3 the plan allows. The lamps were most of it: a real lamp is paid for by every
  point it reaches, those of the street as well. Then came the see-through panes, which were lit like solid things, the guests, and sunlight worked out where no sun gets in.
  Now a room works out its own lamplight (`shaders/room_lamps.gdshaderinc`, set up by `Interiors.paint_of`). Real lamps shine only on people and things marked `Interiors.INDOORS`, and one casts shadows within 10 m.
  From across the street a simpler paint takes over (`Town._tend_lamps`), and guests get their simple mesh from 13 m. Old against new by turns, with a crowd: 0.1 ms more or less by night, up to 0.3 by day, 0.2 at quality "High".
  The rooms look nearly as before; by night their ceilings are a little warmer. **Whatever moves into such a room needs `Interiors.light_up(node)`,** or the lamps miss it.
- **Nobody has played it by hand,** and nobody has heard the new sounds: `pin_`, `pick_snap`, `lock_opens`, `dial_`, `safe_opens`, `glass_cut`, `wire_snip`, `alarm_bell`, `cabinet_slide`, `cell_door`.
- Phase 2 is in `main` (pull request 14, 393 tests on GitHub, no second try).
- Everything that was planned is built. Details in `docs/PLACES.md`.

### Two people and their AI (26 Dec 2026)
- **The repository is public since 26 Dec 2026,** at github.com/hdkkwcx/tidebreak. The user's e-mail address was taken out of the history, so every commit has a new ID; the old one is `tidebreak-archive`, private.
- **A friend of the user joins,** a beginner with Codex on Windows, as a collaborator. The setup is in `docs/FIRST_STEPS.md`. The user took the rules for how they work out again on 26 Dec 2026; what every AI needs is in `AGENTS.md`. `main` changes only by pull request with passing tests; nobody can skip that, the user included.
  The user's own agents merge their own once the tests pass, without a review. So does the friend. The rule "main: pull request with passing tests" on GitHub holds this; "main: the owner approves" is switched off and can be switched on again.
- **GitHub runs all tests on every pull request** (`.github/workflows/tests.yml`): six parts, about 7 minutes, 5 more when assets change. A file that fails runs once more; the report names it. Look at those names.
- **Weak points:** nobody has followed the first steps on Windows yet. "Low Water" failed once more on the Mac on 26 Dec 2026 ("she never finishes"), with other work running; not looked into.
- **A fire crew that gave up at once:** beside a parked car a firefighter could step into a gap wide enough to stand in (28 cm to each side) but not to walk out of (34), and the engine left the wreck
  burning. Seen in 11 of 112 runs of `test_fire_engine` under load. `CallOut._has_room` now asks for 42 cm: none in 48. It holds for the ambulance too. Once in about 50 runs the engine still gets stuck in a jam as it leaves.
- `test_city_streams_and_frees` counted frames while threads loaded the city, so it failed on slow machines. It waits by the clock now.

### Cars that hold the road (done, 25 Dec 2026; the user has not driven them yet)
The user found the cars slippery. Now no car spins in a turn or a swerve unless the handbrake is used, dry or wet.
- **Found on the way:** a key gives full throttle, and at full throttle every rear-drive car but the lorry spun in an ordinary turn at 60 km/h. The first
  measurements used 60% throttle and missed it.
- **Hands** (`src/vehicles/steering_hand.gd`, the player only, keyboard and gamepad, not boats): the wheel is wound on over about a quarter of a second, turns no
  further than the front tyres can use, and steers into a slide.
- **Rear tyres** hold better sideways (`rear_hold` in `assets/vehicles/*.tres`, 1.07 to 1.18). It is apart from `rear_grip`, which also carries engine and brakes.
- **Power gives way to the bend** (`Car._apply_tyre`): the engine gets the rear grip that cornering leaves over. Both of these hold for traffic, police and rivals too.
- **Drifting:** the handbrake takes all this help away and gives more opposite lock. Let go of the wheel and the car comes back; keep steering with the throttle down
  and the slide lasts, about 1 s in most rear-drive cars and up to 3 s in the coupe. Front-drive cars slide for about a second.
- **Character:** in a swerve at 100 km/h, dry, the coupe slides 14 degrees, hatch, saloon and taxi 10, van 9, lorry 4. Before, the coupe spun and the saloon reached 62.
  At 140 km/h the coupe reaches 31 and needs 3 s to settle. The swerve gets a car as far out of the way as before (3 to 5 m at 100 km/h).
- **Unchanged:** 0 to 100, top speed and braking, dry and wet. `tests/test_handling.gd` holds them to within 2% and tries turns, long bends, swerves, braking in bends,
  handbrake turns and drifts for all 11 cars. With any one of the three changes taken out, it fails.
- **Others on the road:** rivals' times stay within a few seconds; a stand-in catches the photographer in "High Line" 18 times of 40, before 20 of 40. Nothing was adjusted.
- Frame times beside the version before: no slower, 13.8 ms in both rides against 14.6 and 16.9 (each ride takes another way).
- **To adjust by feel:** `rear_hold` per car (higher is calmer), `SteeringHand.WIND` (higher is quicker), `SteeringHand.CATCH` (more help), `Car.DRIFT_SECONDS`.
- "Low Water" failed once in a full run at that time, and so did "The Cold Side" later. Cause found, see "Rare failures".

### Trams that no longer wait for good (done, 25 Dec 2026)
- **Seen on the version before:** a tram stood for over 3 minutes at (4256, -255) because of somebody on foot at its side. `captures/tram_stalls.sh` (not in Git) counts such waits.
- **A tram now** leaves the junction to a car that waits in front of it, does not wait for people who stand along its side, and measures the way free beside it as far as it needs to stop.
  Before, it halted within one tick in a bend.
- **Cars that wait for a turning tram** stand further back. The old reckoning took a car's middle for its nose, and cars come to rest 1 to 2 m over their line. 16 lanes instead of 8.
- **A car on the handbrake stays where it is on a hill.** Before, every car crept 3.6 m in 30 s on 12 degrees. It only counts below 0.3 m/s, so drifts and handbrake turns are as they were.
- Five new tests, all of which fail on the version before or on the unfinished changes. Cars in traffic are no slower (5.6 against 5.5 m/s at the busiest corner, three runs each).
- Weak point: once in about 50 minutes of rush hour, before the stop lines were moved, a tram's side brushed a standing car at (4219, -259).

### Loading Skelmar (done, 25 Dec 2026)
- Measure with `godot --path . res://scenes/start_times.tscn -- --save=skelmar` (also `--save=maren`, `--enter=skelmar`, `--title`), with nothing else running.
- **With a save on Skelmar** the title stands after 2.5 s, before 4.8 s: the game loaded her place, then the harbour behind the title, then her place again on "Continue".
- **When the island joins** the longest frame is about 20 ms, before 33 to 38. It joins in five steps, one a frame (`PortMaren._arriving`); whoever needs it earlier gets all of it at once.
- **The frame of 370 to 530 ms** noted before is not Skelmar's. It is the first picture the game draws, on either island, and lies behind the cover. So does the second that "Continue" takes.
- Leaving the game while the chart is drawn anew no longer leaves the drawing behind. `tests/test_arrival.gd` tries all this.

### Rare failures (25 Dec 2026)
- **"Low Water" and "The Cold Side"** stood still for 40 to 49 s: the stand-in at Ines's wheel had passed outside the last marks, driven past the finish and waited there. No fault of
  the game. Thrown past the marks on purpose it failed the same way; now it goes back for them, as a player would.
- **A delivered car that never came:** not seen again in 18 deliveries. By the code, a driver in a jam waited a minute before each new try, up to three times, and the test ends after 150 s.
  Now one who has stood for 35 s looks for another way. Behind a wall the car comes after 56 s, before 77.
- **The lift of Meridian House:** 36 rides of 36 went well, also with constables about. No cause found. The test now says where she stands, whether the doors are open and who is near.

### Junctions that locked up (done, 25 Dec 2026)
- **Found through a test:** a car sent to Ines never came. Every car at the junction (-452, 596) in Port Maren stood for good, in 3 of 14 test processes (four deliveries each). Older than this day's work.
- **Causes, all in `TrafficDriver`:** a car that had booked the junction kept it while another stood in its way, and that one waited for the booking; a red light at the *next* junction gave up the booking
  of the one its tail was still in; and cars tried turns of 1.4 m radius, ended up on the wrong side and met somebody nose to nose. Such turns (under 2.5 m, 54 on both islands) are no longer picked.
- **Now** none of 32 such processes (128 deliveries) had a jam. A car that is stuck over its line loses the junction after 10 s. Since 26 Dec 2026 drivers can also back up when they stand nose to nose.
- **A road that closes** (race, bridge, tide) is no longer entered by cars that had picked it before. It put a car on a race course in about 1 race of 10; now none in 32.
- **Radio:** a mast's programme could begin with the last instant of the piece before it, through rounding.
- **Weak point then:** once in 32 runs of 100 s a tram of line 2 brushed a car that stood 3 m or more over its line, at (3847, -44). See the tram and the overstayed car, 26 Dec 2026, below.

- **Traffic in Skelmar moves faster for it:** four busy places for 5 minutes each, one run a version: cars average 7.6, 7.7, 7.9 and 6.4 m/s, before 6.1, 5.1, 6.4 and 3.5. No tram waited over 60 s (before, two did).
- **Frame times are the same** as before the day's work: eight fixed views, two runs each, all within 0.1 ms (`scenes/still.tscn`, nobody about). A ride through Skelmar has a median of 13.9 ms in both.

### Small additions (done, 25 Dec 2026; the user has not seen them yet)
- **Children at the playground** of Ferryman's Green: after school until half past six, at weekends from half past nine, not in rain. On the swings, the seesaw, the ship, in the sand, and playing catch.
  They have a child's proportions (`CharacterModel._make_small`), not only a smaller scale, and `SchoolRule` protects them as it does pupils.
- **Trams of line 1 come from the depot and go back to it** when the hour asks for more or fewer and Ines is within 260 m. One going home calls at Weighbridge Quay, shows DEPOT and stands in the hall;
  one at a time sets out. Elsewhere, and on line 2, trams still come and go where nobody looks. `TramLines.ways_home` and `ways_out`, `TramService._change_tracks`.
- **Real constables at the school gates:** a test with three who may shoot at sight. In the street they fire; once she is inside nobody does, they follow and arrest her, and nobody fires out of the school.
  With the rule taken out the test counts 40 shots.

### Service vehicles and the family car (built 26 Dec 2026 in the cloud, then checked on the Mac)
Step 1 of the plan below. The user allowed Ines to take the ambulance and the fire engine like any car, with the police after her as for a patrol car. They belong to the streets, not to the
story: none sets out during a job or a race. All four are drawn in `tools/blender/vehicle_designs_3.py`.
- **Ambulance, Dunmarrow Almoner:** white and green, with the mark of the two hospitals, a flame in a green disc. Doors that open at the back, a ramp, a bed on wheels. St. Elmo's lettering in Port Maren,
  Southside Infirmary's on Skelmar. Two stand under the emergency canopy at Southside, one near St. Elmo.
  - **The call:** somebody goes down within 150 m of Ines, 5 s later an ambulance sets out from out of sight, 75 to 330 m away, with its siren. One medic kneels, the other brings the bed. They lift
    the patient on to it, wheel it back, load, shut the doors and drive off into the traffic. About 50 s at the scene.
  - The crew stays in or ducks while there are shots within 70 m, and for 9 s after. If Ines takes the vehicle, or a medic is hurt, the crew runs. Nobody comes for Guards, into rooms or into water.
- **Fire engine, Dunmarrow Bellman:** crew cab, lockers, ladder, a pump panel at the back. Comes to burning wrecks on both islands (Port Maren has no station; its doors say Port Maren all the same).
  One works the pump, the other runs out a hose and puts the fire out in 9 s of water. Then it backs off, waits for a gap in the oncoming traffic and drives round the wreck; the queue behind it stays back until it is past. A wreck now burns up to 150 s while an engine is on its way, else 14 s as before.
  The two dummies in the fire station have given way to real ones that can be driven.
- **School bus, Dunmarrow Drover:** in the school's green and saffron. Stands at the shelter on Hollin Road from 7:52 to 8:09 and 15:08 to 15:26 of a school day; ten pupils get off or on. It is outside the gates
  because an 8 m bus cannot turn in through them. The tram and the cars behind it wait, for up to 50 s.
- **Estate, Brannoch Linden:** in ordinary traffic on both islands, about one car in seven. The draws in `test_port_maren_draws_the_cars_it_should` were made anew for it.
- **Traffic:** drivers make way for every siren and leave the junction to it, stay 9.5 m behind a crew at work, and can back up: when two stand nose to nose, the one off its lane goes back after 4 s, the other after 14.
- **Sounds:** nothing new was made. The ambulance has the van's engine, engine and bus the lorry's, the estate the saloon's; the sirens are the patrol car's, pitched up for the ambulance and down for the engine.
- **The tram and the overstayed car:** a car stuck over its line loses the junction after 10 s, the tram is let in, and then the car drove off regardless, through the tram's way. Now it waits while others cross
  (set up in a test, which fails on the old code).
- **Why a tram brushed cars near (3847, -44),** found on the Mac on 26 Dec 2026, when `test_trams_and_cars_never_share_a_place` failed there once. It was not the overstayed car, and `main` had it too:
  a tram is 2.40 m wide but looked out for things only 2.24 m wide, and pushed a waiting car aside by up to 20 cm. It now looks 5 cm further than its sides. And `TramLines._hold_back` left out the tram's own road,
  so that cars in the lane beside it waited where it turns across them. Five stop lines on Skelmar moved back by 2.5 to 5 m for it; `test_a_turning_tram_clears_the_cars_that_wait` looks at those lanes too.
  In rush hour, runs of 300 s: 4 contacts in 5 runs of `main`, none in 10 with this.
- **Weak point, older than this branch; most of it mended on 2 Jan 2027, see "Trams and cars no longer wait for each other":** a lorry that comes to rest over its line at the junction near (4250, -38) could hold up traffic and trams there for more than two minutes (3 of 10 runs, on `main` as well). It has not booked the junction,
  so `_held` stays at 0 and nobody recycles it.
- **Measured and tested** in a headless Linux session with Godot 4.8 and Blender 5.3.1 as on the Mac: 348 tests, none failed, without script or engine
  errors. Before the work there were 328, and `test_city_streams_and_frees` failed there; it failed in three whole runs of four and passed in the last, so it hangs on how busy that machine is.
- **Checked on the Mac on 26 Dec 2026:** 348 tests, none failed. Frame times in a crowd against the version before, eight views, three runs each: 0.02 ms more on average, 0.18 at most (limit 0.3).
  Pictures of all four with Metal, by day and by night, are right, but for the school bus's sign, which seems to float a little over the roof. Sound has not been listened to.
- **Tried in the streets,** with a wreck in the lane: of 12 calls at 12 places on both islands the engine put out 10 fires, and 9 times it was on its way within 5 to 23 s of the crew getting in. Once it could not
  back off, as both lanes stood full, and waited longer than 90 s. Twice it gave up on the way, stuck in a jam. On the way there it sometimes nudges other cars, up to 7 m/s.
- **Weak points:** where the ground behind the ambulance is steep or crowded the bed cannot get through, and the crew leaves without the patient (1 of 16 places tried); in 1 of 16 none could set out. The bed is
  pushed with a carrying pose. Whoever is lifted passes through the medics' hands, not into them. Medics do not climb stairs higher than a kerb. A burnt-out wreck stays where it is.
- **To adjust by feel:** `Rescue.RING`, `PAUSE`, `NEAR` (how soon, how often, how far), `FireCall.SECONDS`, `SchoolBus.TIMES`, `traffic_weight` in `estate.tres`.

### Plan: more kinds of vehicles (asked for on 25 Dec 2026, step 1 done)
The game has 15 cars, 4 boats and the tram. A new car is a design in `tools/blender/vehicle_designs*.py`, a `.tres` with its figures, a line in `CarSpec.IDS` and `MIXES`, and an engine sound.
Everything else (doors, dents, lamps, traffic, garage, police) takes it from there. In this order, each step playable and tested by itself:
1. **Four that belong to places already there** (done, see above): ambulance, fire engine, school bus, estate car.
2. **Work and leisure:** a refuse lorry with a morning round, a box van for the shops, an open off-roader for the farm tracks and the mountain, and a small three-wheeled delivery cart for the old
   waterfront. The cart needs a look at `Car`: it counts on four wheels.
3. **A bus line in Port Maren,** which has no trams: a 10 m bus, stops, a timetable, riding along. `TramService` shows how; a bus must drive in traffic, so `RouteDriver` steers it. The largest step for the town.
4. **Motorcycles:** a scooter and a road bike. The most fun and the most work: two wheels that balance and lean, a riding pose, falling off, helmets, traffic that filters. A class of its own beside `Car`,
   first as a trial in the test block, and only on the islands when it is good to ride.
5. **An articulated lorry** for Landfall: a trailer on a joint, wide turns, reversing. Traffic may only use it on wide roads, because of the sharp junctions above.
6. **On the water:** a fishing trawler that works off the coast, and a fast inflatable for the police or for sale. Boats exist already, so these are cheap and can come at any time.
- **For every one of them:** original shapes and names; the same checks as for the last three cars (keeps its lane, fits between the lines, can be boarded, 0 to 100 and braking as set, sounds like something);
  pictures from all sides; no more than 0.3 ms of frame time in a crowd (`scenes/still.tscn`). `test_port_maren_draws_the_cars_it_should` must be changed on purpose where Port Maren's mix changes.
- **Suggested next:** motorcycles if the user wants something new to drive, else step 2 or the bus line for a livelier town.
- **For the user to decide:** which step next. Decided on 25 Dec 2026: Ines may take ambulance and fire engine, and the police come; the new ones are in the world only, not in missions.

### Next work list
1. Tarrowmouth, step 9 (above), and the rest of Part A.
2. Whatever the user reports from playing and listening: the list below.

### Waiting for the user
- **Ride the bus** from any stop on the waterfront, best at 8 or 17 o'clock: whether they come often enough, whether the ride is smooth, and how doors and engine sound.
- **Fly** the light plane from the old airstrip on Long Acre, the cargo plane from Sollen, and the armed Dipper: how they answer to keys and gamepad, whether 65,000 marks and eight rockets are right, and how it all sounds.
- **Listen in play** to the sounds chosen on 28 Dec: bikes, cart, trawler, inflatable, bus doors, the refuse lorry's press, the helicopter's rocket. Say if one is too loud or too soft. Box van and off-roader still have borrowed engines.
- **Look for the work vehicles** on a weekday between 6 and 11: the refuse lorry on its round, a box van at a shop. Drive the off-roader up the Glassback and the cart along the waterfront. Say whether they come too often or too seldom.
- **Try the Dunlin** (boatyard, 52,000 marks) and **board the Marthe Elin** (fishing quay before 5:00 or after 15:00, else off the south-west coast). Say whether the inflatable is too fast, and listen to both engines.
- **Ride a motorcycle through the streets:** take a parked scooter, buy one at Copperline Motors, have it brought by phone. Say whether there are too many or too few, parked and in the traffic, and whether riders at red lights look right.
  **Listen** to several of them in the traffic.
- **Look at the cover** on the first start of the new app: whether "Preparing the harbour" may stay, or other words.
- **Drive the road through the power station** in the Ashworks, by day and by night, and play "Pressure Drop" there: the first valve is now in the yard before the turbine hall. Say whether the station still looks like one plant.
- **Follow a side story** (phone, "Side stories"): ask Cass about the third chair, Suvi about her bells, or Pim about the nine-year score once they are friends. Look at the walls: every house remembers something. Say whether the hints are enough,
  and whether happenings come too often.
- **Spend a day in the capital of Skelmar:** open an account at Harrier & Lowe, read old papers in the library, carry a boot full of goods over the bridge and back, visit the two guests, take a fire shift from the station. Then watch the bank and rob it.
  Say whether the four visits are fun, and whether the porter is fair. **Listen to** the vault.
- **Spend a night out:** see a film at the Lamplight Cinema and mend its sign, buy a record at Cinder Street Vinyl and play it at home, read a book from Tidewrack, play Slack Tide in the Basalt Room. Become a close friend of Wenna and buy the laundry.
  Say whether films, cards and the ledger are fun. **Listen to** the four records and the cards.
- **Work a shift behind the wheel** (phone, "Work"): a cab shift in traffic (is the passenger's gauge fair?), a fire (aim low; put one out through the flames), a parcel round with a waypoint on the last door. Try out, buy and trade in a car at Copperline Motors,
  and have one tuned at Coldwell's. **Listen to** the cab radio, the car keys, the station bell, the hose and the fire.
- **Break into Vesper's** after 19:00: buy bent wires at Penrose's first. Then sell the loot to him, or hand it in to Sergeant Tamm. Get arrested at level 3 and find a way out of the cell.
- **Move in somewhere** (phone, "Homes", sets a course): rent the flat at Dovecote Rentals, furnish it, sleep, cook and shower there. Say whether prices, rent and the number of pieces are right. Commit a small crime, look at "Bag" on the
  phone, and have the outfit washed at Greywater's. With 28,000 marks: Quayle Cottage and its hatch. Listen to the shower, the pan, the washing drum and the lid of the trunk.
- **Spend an evening in the new places** (phone, "People", sets a course to each): eat at Third Bell Noodles and work a shift, play both machines at the Sundry, get a haircut, play darts and the piano at
  the Pilot's Rest. Say whether the shifts and games are fun, too easy or too hard. **Listen to the new sounds,** all synthesised: kitchen bell, bowls, a glass filling, scissors, coins, darts, the arcade machines, the piano.
- **Try the two special cars** (phone, "Special cars"): whether the Hammerman now stays up and grips as it should, whether it throws too much or too little, and how the Shearwater drives.
- **Look at the four new vehicles and listen to them:** make somebody fall down near a road and wait for the ambulance; set a car on fire and wait for the engine; stand at Hollin Road High School at
  eight; look for the estate in the traffic. Say whether the calls come too often or too seldom, and whether the sirens may stay as they are (the patrol car's, pitched).
- **Say which vehicles come next** (plan above).
- **Look at the small additions:** the playground of Ferryman's Green after school or at the weekend, and the tram depot near the stop Weighbridge Quay when the rush hours begin and end.
- **Drive the saloon, the coupe and the sports car, in the dry and in rain,** and say whether they are right, still loose, or now too stiff. Try a handbrake turn and a drift.
- **Try the Windows game on one friend's PC before sending it to the others.** If it fails, ask for `%APPDATA%\Godot\app_userdata\Tidebreak\logs\godot.log`
  and the name of the graphics card. Try: walk, drive, shoot, enter a building, save, quit, load.
- **Listen to the chosen car sounds in play:** hatch, saloon, lorry and farm truck, doors, crashes, a crash into a wall. The boats keep their old engines, as the page did not ask about them.
- Play the three changed jobs (phone, Work, Finished jobs) and say how they feel: "High Line", "Shift Change", "Lee Shore".
- Try the guns and the wrench: how the reloads, the camera kick and the hit reactions feel.
- Try what part 5 added: buy a boat at the boatyard, race for Quill (flags on the map), look for the old letter boxes, and walk into St. Elmo Hospital, the
  Pilot's Rest (open 17:00 to 05:00) and the lighthouse keeper's room.
- **Say whether the letters may stand as they are.** They give Ines a mother, Judit, and a father, Tomas Reil, whose end is left open. `docs/STORY.md` has the outline.
- **Listen to Skelmar's new sounds,** all synthesised: the trams (motor, rails, squeal in bends, bell, door chime, doors), the lorry, farm truck and tourer engines.
  The school bell is the cable car's bell, pitched down; the lift of Meridian House hums with the cable car's motor.
- Play chapter two on Skelmar, above all "The Missing Page" (following a car), "Closed Session" (hiding) and "Under Way" (the barge), and say how hard they feel.
- **Listen to "Skelmar Long Wave",** 13 pieces in `assets/audio/music/long_wave/`: nine of music and four programmes. Nobody has heard them yet. The name was not checked
  against real stations.
- Drive Brack's six races. Their prizes were set beside Quill's and tried only by computer drivers.
- Listen to the two new boat sounds, `boat_wash` and `boat_slap`. They are synthesised, like the rest.

### Skelmar, the second island (done)
**Approved by the user on 24 Dec 2026:** `docs/SKELMAR.md` is the plan to follow. It takes the place of `docs/SECOND_ISLAND.md` where the two differ; that
file still holds the details of the districts, the bridge, the story and the limits. The user asked for all seven stages without waiting for approval between them.
1. [x] Side jobs survive quitting: `SideJobs.note()` and `resume()`, with her place, her car, the passenger or the fetched car, the time and the toughs left.
2. [x] An overpass in the test block, then two regions and a bare bridge. Skelmar's land, streets and about 2,000 plain houses stand too, planned on a thread
   while Port Maren runs (it joins after 3 to 5 s, no frame over 25 ms).
3. [x] The real bridge: `GreatBridge` (basalt towers, fans of stays, ladder to a platform on the first tower), `BridgeGates` (shut until the story ends, 15 marks
   toll, closed by the police at four stars; an arm breaks when hit fast), `Ships`. Beside `main` at the same moment: 11.3 against 11.5 ms, then 9.4 against 9.2 ms.
4. [x] Landfall and The Cut, with daily life. `DailyLife` says who is about by district, hour, weekday and rain; `Population` fills its spots (benches, tables, stalls)
   and lets people come out of doors, walk on round corners and go in again. Landfall: lorry parks, freight yard, filling stations, neon hotels, a second garage and
   home. The Cut: quays with barges, café tables, a market on Wednesdays and Saturdays. She can sleep in either home. 2,860 buildings.
5. [x] Court Hill (law courts, town hall, library, market hall, hospital, fire station, constabulary, parks, cemetery), The Mercery (18 towers; Meridian House with
   lobby, lift and roof terrace; Mercery Cross, Lantern Row, car park below the square, bank, the Sound Hotel to sleep in), Hollin Road High School with its day,
   two tram lines to ride (33 stops, depot), Long Acre (fields that grow, airstrip, power line) and the suburb with its gardens.
6. [x] Saltmarsh (causeways that the tide covers, reeds, mud) and The Glassback (dam, lake, road tunnel, firs, snow). 2,835 buildings, 50.4 km of road, 8 km2.
7. [x] Chapter two, races, masts, rooms, final checks.
   - [x] Chapter two: eight jobs about Tomas Reil (`src/missions/story_two.gd`, outline in `docs/STORY.md`). New kinds of step: follow a car unnoticed, take a
     lorry, ride with a passenger, wait for an hour or a tide, follow a barge. All eight play through in the tests, and a job survives quitting on either island.
   - [x] Long Haul, a side job that takes a loaded lorry over the bridge, either way. Rooms: 19 on Skelmar, ten were asked for.
   - [x] The 12 radio masts (`src/missions/masts.gd`): climb, throw the switch, and "Skelmar Long Wave" gains a programme. Gifts at 4, 8 and 12.
   - [x] Six races, started by Brack: The Old Runway, Seven Bridges (by boat, one is lent), Low Water (between tides), The Night Timetable (after 21:00), Both Shores
     (over the bridge) and The Cold Side (after three wins). Traffic, trams and tolls keep off the course.
   - [x] Patrol cars on Skelmar read "Skelmar Constabulary". The key of the full map fits. Trams in the depot are no longer put down in her sight.

Found on the way, in stages 5 and 6:
- **Every new car stalled the game for about 13 ms, a traffic light for 10,** in Port Maren too: each read its shape back from the graphics card. Both are now
  read once, at start-up. Worst frame in the towers before 33 ms, now 18. Never call `surface_get_arrays()` or `get_mesh_arrays()` while the game runs.
- Medians on 24 Dec 2026 with other work running: towers 13.2 ms, towers at night 14.4, Court Hill 13.6, mountains 11.5, marsh 9.0, tunnel 10.1. Port Maren
  turn about with the version before stage 4: 8.9 before, 9.2 now, then 12.1 before, 11.9 now. No frame over 20 ms in any of them. The towers are the heaviest place.
- Weak point then: a tram and a standing car overlapped once in 45 minutes of rush hour, at the turn onto the ring of Court Hill; the lines there were moved back since.
  Children at the playground, trams to and from the depot, and the test with real constables at the school gates came on 25 Dec 2026.
- The name: a quick web search on 24 Dec 2026 found no game, film, brand or company called Skelmar, Dunmarrow, Velmora Solan or Holdfast Carriers. Not a trademark search.

Found on the way, in stage 7:
- **Closed Session could not be done unseen at first.** A stand-in with the controls (`tests/test_closed_session.gd`) was seen 4 times of 4: pews, rail and counter were
  too low to kneel behind, and the second guard walked through the only door. Rounds and furniture were changed; now 4 of 4 unseen, in 47 to 71 s, and walking
  straight up is still seen at once. The other new jobs were only played by putting her at each goal, so nobody has yet judged how hard they are.
- Shots at glass raised script errors since The Mercery was built. Glass is now a surface of its own, with its own sound and mark.
- The quays of The Cut have rungs, and a boat below them can be boarded and left there.
- **Frame times, 25 Dec 2026.** Rides through Port Maren came out 1.4 ms slower than before stage 4 (six pairs, 11.35 against 9.95), but a ride takes another way each time.
  From the same viewpoints (`scenes/still.tscn`, new) both versions agree within 0.11 ms with nobody about and 0.3 ms with a crowd. Compare versions with that tool.
  Skelmar: towers 13.3 ms, at night 14.2, bridge 7.7, mountains 10.6. Worst frame of all rides 18.4 ms.

### How each part is finished
- Each part gets its own branch and joins `main` only when every test passes, frame times hold (compare with `scenes/still.tscn`) and I have looked at pictures of it.
- After each part I update `progress.md`, rebuild the app and tell you what to try. I then go on to the next part unless you stop me.
- Your save keeps working. A job saved halfway through a mission that changes restarts from that mission's beginning.

### While you are out
- Anything that needs you is set aside and listed at the top of `progress.md`, and I carry on with the rest.
- **Also yours:** choosing between old and new sounds by ear.

### Part 2: Mission variety
- **Chase, in "High Line":** a Trust man photographs the meeting with Lind and drives off. Catch him and stop his car to get the film. He takes real roads through traffic, and you lose him if he gets too far ahead.
- **Stealth, in "Shift Change":** a terminal office you can walk into, and guards on rounds who notice you gradually, with a sign on screen. Crouching, cover and noise matter. Being seen starts today's fight instead of failing the job; staying unseen pays a bonus.
- **Boat escape, in "Lee Shore":** leave the lighthouse by sea with police launches behind you, round the coast and home to the boatyard. Deep water starts about 120 m from the lighthouse, so it needs a jetty.
- This needs the first boat you can drive: floating, wake, spray, camera, getting on and off. Part 5 builds on it.
- Each new section gets a checkpoint, and an automatic player runs it many times to check it is fair.

Done on 24 Dec 2026. What was built, and what the automatic players found:
- **Chase:** `Quarry` runs it, `GetawayDriver` drives. The leader slows when far ahead and speeds up when pressed. Lind lends her car. Stand-ins that
  drive well catch him in about a minute; the slower ones lose mostly by getting stuck themselves.
- **Stealth:** `FerryHall` is the room, `Sentry` the guards. An arc on screen points at whoever is noticing her. A stand-in that thinks three seconds
  ahead gets the ledger out unseen 14 times of 14, one that only looks at where the guards are now seldom does, and one that jogs is caught in 2 s.
- **Boat escape:** `Boat` floats on the waves the shader draws (`Sea.WAVES` and `shaders/sea_waves.gdshaderinc` must stay the same; a test checks).
  `LaunchDriver` steers the launches. A stand-in that runs from them shook them off in 5 runs of 6, in 95 to 170 s, and never lost its boat; one that
  steers straight for home gets boxed in at the quay and arrested. If it feels too long in play, lower `LaunchDriver.SIGHT` or `Dispatch.LAUNCH_RELIEF`.
- Found on the way, and older than this work: the spot people stand on in front of a building was 2.2 m from the door, which at the lighthouse, the
  safehouse and the upper cable car is in the traffic lane. Waiting there got Ines run over in 1 try of 4. `Story.STAND` is now 1.3 m, and 24 tries of 24 were safe.
- Measured beside `main` on the same afternoon: 8.8 to 9.3 ms median on this branch, 11.7 to 12.8 ms on `main`. The machine was busy, so the
  figures only say that the branch is not slower.

### Part 3: Weapons up close
- New models for the wrench and all four guns, built in Blender by a script like the cars, with moving slides, pumps and magazines. All original designs.
- Long guns held with both hands. Today every gun uses the pistol pose.
- Impact: better flash and smoke, ejected cases, camera kick, a hit mark, controller rumble, and enemies who react to where they are hit.
- Different marks and sounds for stone, metal, wood, earth and water. Sounds for reloads, empty guns, falling cases and ricochets already exist, but the game never plays them.
- Damage and fire rate stay as they are, so the fights stay balanced.

Done on 24 Dec 2026:
- **Models:** `tools/blender/build_weapons.py` builds all five. The slide, pump or bolt works with every shot, the pistol locks open when empty, and a reload
  carries the magazine, or four shells one by one, between belt and gun.
- **Holding:** both hands on long guns, at the shoulder or across the body. The wrench is swung down like a tool instead of punched with.
- **Impact:** flash with a tongue of flame, a little smoke, cases that bounce and ring, a camera knocked back along its own line so the crosshair stays true,
  controller rumble (off together with screen shake), and people who react by where they are hit. The hit mark was there already and stays.
- **Surfaces:** stone, metal, wood, earth, sea and people each have their own debris, mark and sound; ricochets off slanted hits, and other people's near misses
  are heard to pass. The sounds that had never been played are now in use.
- The gunner on a police launch used to fire without a sound. Every gun now sounds through `Events.shot_fired`.
- Damage, spread and rate of fire are unchanged.

### Part 4: Better sound
- Guns first, then engines, crashes and doors, using CC0 recordings listed in `docs/CREDITS.md`. Your chosen footsteps stay untouched.
- Found so far: [68 sports car recordings](https://muted.io/performance-cars) and [single gunshots](https://bigsoundbank.com/sound-0438-shot-in-357-magnum-9-mm.html), both marked CC0. The Free Firearm Sound Library waits for your download; until then I prepare everything else, so the guns can be swapped in quickly.
- Risk: few free engine recordings hold steady revs. If they do not loop cleanly, I will layer them over the current engines.
- Music: keep our own tunes and replay them with recorded CC0 instruments, if I find a good set.
- As with the footsteps, you hear old and new side by side, and nothing is replaced until you choose. I carry on with part 5 in the meantime.

Done on 24 Dec 2026, as far as it goes without the user:
- **Guns:** six near and three far versions of each, from 27 recorded shots. A close microphone gives the crack, one further out gives the tail. The submachine
  gun has its own voice; until now it borrowed the pistol's. `cut_guns.py` cuts the takes, `effects_recorded.py` makes the sounds.
- **Music:** `tools/fetch_orchestra.py` brings a CC0 orchestra, and `PLAYERS=recorded` hands Radio Capstan and The Lamp Room to it. The notes match the
  synthesised versions (0.92 to 0.98 alike) and stay on the beat. Slackwater is electronic and stays.
- **Found on the way:** traffic locked itself up in junctions, 2.2 times a minute for 20 s or more. Drivers now book a junction before they enter it
  and need room beyond it (`TrafficDriver._may_cross`): 0.2 a minute, and traffic is faster. `captures/lockups.sh` measures it.
- **Chosen by the user by ear, do not change without asking:** the pistol stays synthesised, near and far. The submachine gun and the rifle are recorded, near
  and far. The shotgun is synthesised close by and recorded across the harbour. Radio Capstan's three tunes and "Half Past Two" are played by the recorded
  orchestra; "Last Cable Car" and "Rain on Slate" stay synthesised. The "Gunshots" setting is gone. `music.RECORDED` lists the recorded tunes.
- **Car sounds, chosen by the user by ear on 25 Dec 2026, do not change without asking:** recorded are the small four (hatch, saloon), the truck engine (lorry, farm truck), all doors, glass
  and crashes, the starts of the fours, the diesels and the truck, and the stop. The diesel of van, pickup and taxi and the six (coupe, sports car, patrol car, tourer) stay synthesised.
  - **Who gets which:** `GameAudio.ENGINES`, `STARTS` and `WORN`. The saloon has the quiet start, the hatch the one with the open silencer. The second car's doors are those of hatch, pickup, van,
    lorry and farm truck. `test_cars_sound_as_chosen` holds all of it.
  - **Into a wall** was a sound the game never played. A knock of medium strength against something upright that does not move plays it now (`Car.struck_wall`); light and heavy ones sound as chosen for them.
  - **Into something small** is heard at the bridge's gates and, very softly, from a shotgun's cartridge. No loose things stand about that a car could hit.
  - `cut_cars.py` cuts the takes, `effects_car.py` and `engines_recorded.py` make the sounds, `listen.py` makes a page for the next pairs. What was not chosen is gone, old and new.
  - The user's eight recordings lie in `tools/audio/sources/`, which Git ignores.

### Part 5: More to discover
- **Boats:** three kinds, moored around the harbour, to take, buy and keep at the boatyard. Police launches come at higher heat.
- **Buildings:** four more to enter: hospital lobby, ferry hall, lighthouse keeper's room and a late-night harbour bar.
- **Collectibles:** 24 lost letters from the old waterfront, each a few lines of story, with rewards at 8, 16 and 24.
- **Races:** five street races and one boat race against rivals, with entry fees, prizes and saved best times.

Done on 24 Dec 2026:
- **Boats:** the Tern, the Auk and the Gannet lie at six jetties. The yard sells, keeps, mends and buys them, and makes papers for a taken one.
- **Races:** Quay Dash, Exchange Blocks, The High Road, Ashworks Ring, The Long Way Round (after two wins) and Round the Skerries. Fees 100 to 600 marks, first
  prizes 600 to 4,200, half once a race has been won. Driven by a script, all six finish and finish close.
- **Letters:** 24 iron boxes, two of them afloat, opened with the wrench. Gifts at 8 (2,000 marks), 16 (the postwoman's coat) and 24 (July, the Gannet that Teodor
  built). The phone keeps the letters and gives hints; the small map shows a box within 70 m.
- **Rooms:** the hospital dresses wounds for 90 marks. At the Pilot's Rest a drink costs 14 and Halina pencils the nearest unopened letter box on the
  chart. At the lighthouse Agda lets Ines wait until the tide turns. All three have people in them, who run from a shot.
- Measured turn about with `main`, six rides each at 1920x1080, day and rainy night: medians of 8.7 to 12.6 ms on this branch and 9.0 to 13.1 ms on `main`.
  The graphics chip switches between two speeds from run to run, so the figures only say that the branch is not slower.
- Found on the way: the lighthouse terrace had no steps, so nobody could walk up to the new door.

### Left out
- Item 1, driving and shooting feel, waits for your notes from playing. Part 3 changes how shooting looks and sounds, not its numbers.

## Waiting for the user's opinion in play
Steps 1 to 4 from the user's first play (24 Dec 2026) are done. Ask the user how these feel in play before going further:
- Footsteps: the user picked new road, pavement and quay sounds by ear, dry and wet; sand, grass, wood, metal and water keep theirs, with no wet
  versions. Do not change them without asking. Steps now play when a foot lands (`CharacterModel.LANDINGS`): 1.6 a second at a jog, where it was 3.9.
- Wood, metal and water steps are heard in the game for the first time.
- Ringing Oduya near the safehouse, the "Hold E" bar, and story jobs that survive quitting.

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
- [x] 7 Story and economy: 8 missions, 5 kinds of side job, shops, garage, saves (the user has finished this story)
- [x] 8 Presentation: HUD, minimap, title, menus, settings, full map, phone, photo mode, radio
- [x] 9 Skelmar: second island, great bridge, chapter two (8 more missions), trams, masts, six races (automated play only)
- [ ] 10 Polish: balance and a full playthrough of chapter two by a person

## Commands
- Restore assets: `python3 tools/fetch_polyhaven.py`, then `godot --headless --path . --import`
- Tests: `tests/run.sh [log file] [test_hud,test_menu]`; the second argument runs only those files.
  `tests/parallel.sh` does the same with each file in its own process, eight at a time (4 and a half minutes for all 66 files). Files share no saves; keep it that way, and
  split a file that takes over a minute, as `DeliveryCase` does
- Frame times from fixed viewpoints, to compare two versions: `godot --path . res://scenes/still.tscn -- --crowd=1` (without `--crowd=1` nobody is about)
- Pictures of steps of chapter two: `res://scenes/scenes_two.tscn` (options at the top of `src/tools/scenes_two.gd`)
- Chase, stealth and boat escape, many times over: `res://scenes/chase_probe.tscn`, `sneak_probe.tscn` and `sail_probe.tscn` (options at the top of each script)
- Start a story job at a step for a picture: `--show=job:lee_shore:3` with the capture scene
- Weapons: `blender -b --python-exit-code 1 -P tools/blender/build_weapons.py -- [pistol]`, then import
- Boats: `blender -b --python-exit-code 1 -P tools/blender/build_boats.py -- [tern|warden]`, then import
- Dock fight, many times over: `godot --headless --fixed-fps 60 --path . res://scenes/fight_probe.tscn -- --tool=wrench --armed=wrench --times=10`
- Screenshot: `godot --path . res://scenes/capture.tscn -- --scene=res://scenes/test_block.tscn --out=captures/block.png`
- Play the test block: `godot --path . res://scenes/test_block.tscn`

## Measured
- Car: 0-100 km/h in 8.7 s, 100-0 in 31.0 m. Test block: 5.4 ms median frame.

## State of play
- `main` holds the whole game: `godot --path .` starts it in Port Maren. New work gets a branch of its own.
- The old worktrees in `.claude/worktrees` were removed on 29 Dec 2026, all merged before; their branches are still there. Their measuring scripts, notes and trial sounds are in `captures/from-worktrees/` on the Mac (not in Git), without pictures and logs.
- The city, vehicles, audio and characters branches are merged. Characters use the user's Universal Base Characters pack (CC0).
- Every test passes with no script or engine errors when merged to `main`.
- Frame times on 25 Dec 2026: 9 to 13 ms median in Port Maren and up to 14 ms in Skelmar's towers, with 26 cars and 60 people at most near the player.

## Known weak points
- The user has judged the footsteps, the guns, two radio stations and the car sounds (25 Dec 2026) by ear, and no other sounds. Driving and shooting have only been measured, not felt by a player.
- Fifteen buildings of Port Maren can be entered (three shops, boatyard, safehouse, ferry hall, hospital, bar, keeper's room, noodle bar, arcade, barber, jeweller, antiques shop, constabulary), and 19 rooms on Skelmar.
- The user has finished the story (about 1 h 45 min played).
- One slow launch (about 6 minutes) was seen once during development and never explained.

## Capture options
`scenes/capture.tscn -- --scene=... --out=... --frames=N --hour=H --weather=<clear|cloudy|mist|rain|storm> --at=<place> --put=x,y,z --yaw=D --pitch=D
--weapon=<id> --press=aim,fire --heat=N --drive=<car>`

`--show=` opens a screen: `pause`, `settings`, `keys`, `map`, `map:lighthouse:0.5` (waypoint and zoom), `phone`, `phone:thread:sloane`, `photo`,
`shop:garage`, `waypoint:hospital`, `own:coupe` (puts one in the garage), `deliver` (sends for it). `car:coupe` puts Ines at the wheel first; join steps with a plus: `--show=car:coupe+shop:garage`.
`room:noodles` puts Ines at the counter of a room, `room:noodles:2:4:180` at x and z of its own space, turned so far; `host:suvi`, `arcade:skerry`, `darts:nell`, `piano`, `barber:cut_bob`, `shift:bar`.
`scenes/look.tscn -- --out=captures/x --hour=20 "--rooms=noodles,0,1.7,1,0,-5;..."` photographs rooms, and `"--screens=phone:people;room:barber+barber"` screens, many in one run (about 15 s).
Several such runs at once need windows that do not cover each other (`--windowed --resolution 1100x688 --position x,y`): macOS stops drawing a covered one, and the run hangs.
`--title` shows the title. `scenes/hud_preview.tscn` shows the HUD with sample values.

`scenes/city_tour.tscn -- --out=captures/tour --hour=H --only=quay,in_garage,... --at=x,z,yaw,pitch,lift;...` photographs many
places in one run. `in_`, `back_`, `till_` and `door_` before a place's name show it from inside or from the street.

## Building the Mac app
`godot --headless --path . --export-release macOS build/Tidebreak.app` (Apple silicon, macOS 13 or later, about 1 GB). It needs the official 4.8
export templates in `~/Library/Application Support/Godot/export_templates/4.8.stable`; only `macos.zip` and `version.txt` are installed.
The app is signed ad hoc, not notarised, so another Mac will ask before opening it. `build/` is not in Git.

## Building the Windows game
`tools/windows/package.sh` exports the game (64-bit Intel/AMD) and packs it with `READ ME.txt`, a starter for Vulkan and the licences into
`build/Tidebreak-Windows.zip`. It needs `windows_release_x86_64.exe` from the official 4.8 export templates, in the folder named above.
- It draws with Direct3D 12 and falls back to Vulkan. The official templates bring no Direct3D files of their own, so the game uses the one in Windows.
- Windows uses FSR2 where the Mac uses MetalFX. On the M6 at Medium it costs 0 to 0.2 ms more from the viewpoints of `still.tscn`, and looks right by day and in rain at night.
- New players on Windows start at Medium quality (`Settings.first_quality`).
- The Windows data was run on the Mac with the Mac program, and showed the start of the game correctly. **The `.exe` itself has never been run:** there is no PC here.
- The game is not signed, so Windows warns before the first start.

## Performance of Port Maren before Skelmar (24 Dec 2026, Apple M6, 1920x1080, quiet machine)
Newer figures are under "Found on the way, in stage 7". Rides differ from run to run; do not compare them with this table.

`scenes/bench.tscn -- --seconds=60 --hour=11 --weather=rain --heat=4 --pace=1.6` rides through the city and reports frame times.

| Ride | Median | 95th percentile | Worst |
|---|---|---|---|
| Day | 7.0 ms | 9.0 ms | 29 ms |
| Night, rain | 6.7 ms | 9.6 ms | 28 ms |
| Heat 4 chase | 8.4 ms | 10.4 ms | 19 ms |

The day and night rides were measured before `WarmUp` was added. It draws each effect once at the start; before it, the first burning car
stalled play for about 350 ms.
