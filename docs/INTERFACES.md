# Shared contracts

Tidebreak is an original game. Everything made for it must be original too: no names, logos, characters, vehicles,
places, layouts, interface designs, dialogue or music taken from or modelled on an existing game, film, brand or real car.
External assets must be CC0 and listed in `docs/CREDITS.md` with a link.

## World
- Metres, Y up, sea level at y = 0, forward is -Z. The island fits in x and z from -1000 to 1000. North is -Z.
- Traffic drives on the right. Roads come from `RoadGraph` (`src/world/road_graph.gd`).
- Districts: `harbour` (docks, ferries, cranes), `terraces` (old stepped housing, cable cars), `exchange` (civic centre, towers),
  `ashworks` (geothermal plant, industry), `northshore` (black-sand coast, cliffs, villas).
- `WorldMap` (`src/world/world_map.gd`): `static func create(seed: int) -> WorldMap`, `height(x, z) -> float`,
  `district_at(position) -> StringName`, `graph: RoadGraph`, `places: Dictionary[StringName, Transform3D]`,
  `footpaths: Array[PackedVector3Array]`, `parking: Array[Transform3D]`. Same seed, same city. No scene nodes in this class.
- Required places: `boatyard`, `safehouse`, `police_station`, `hospital`, `garage`, `gun_shop`, `clothes_shop`, `ferry_terminal`,
  `cable_car_base`, `cable_car_top`, `power_station`, `lighthouse`.
- Rooms: `map.interiors[place]` for `gun_shop`, `clothes_shop`, `garage`, `safehouse`, `boatyard`, `hospital`, `bar` and `lighthouse`, each a Dictionary with
  `door` (middle of the doorway, facing the street), `counter` (where a customer stands, facing the counter; in the safehouse,
  facing the desk), `clerk` (where a shopkeeper stands, facing the customer), `bounds` (middle of the room) and `size`. The garage
  also has `bay`, where a car parks nose in. `ferry_terminal` is the walk-in ferry hall (`FerryHall`), without a shopkeeper's business. All are at floor level.
  `Interiors` furnishes the ground floor of a lot (`PublicRooms` the hospital and the bar); `FerryHall` and `KeeperRoom` belong to landmarks, which build their walls
  too. In a room x runs to the left of someone walking in and z away from the door. `set_back` and `wide` in `ROOMS` are for a room behind a portico.
  A place that moves into a standing house goes in `LotPlan._late_places()`: a new required lot would reshuffle the whole city.
  `map.interior_at(position) -> StringName` names the room a point is in.
- `City` (`src/world/city.gd`, a Node3D): `map`, `focus` (set it only once that node is in the tree), `night` 0 to 1,
  `load_around(at, distance)` before moving someone far, `is_loaded(at)` (also asks the neighbours close to an edge, whose paving reaches over it), `signal_state(junction, road)`: 0 stop, 1 prepare, 2 go.
- A place marks a building's front door, facing the road (-Z). People stand at `place * Story.STAND`, on the pavement.
- `PortMaren` (`scenes/port_maren.tscn`) is the main scene. It joins `City`, `DayCycle` and `Game`.
- `DayCycle` (`src/world/day_cycle.gd`): `hour`, `night`, `environment`, `weather`, `rain`, `lightning`. It owns the sun, moon, sky shader and fog.
- `Weather` (`src/world/weather.gd`): kinds clear, cloudy, mist, rain, storm. `change_to(kind, hold)` blends over 50 s, `set_now(kind, hold)` is
  immediate, `hold = false` lets it wander again. Static `Weather.wetness` (0 to 1) and `Weather.grip()`. `Events.weather_changed` fires part-way in.
- The sea is y = 0 for people and cars. Boats use `Sea.height(x, z)`, the drawn waves, which run on `Sea.clock`; `Sea.depth(x, z)` is the water under
  them. `shaders/sea_waves.gdshaderinc` holds the same waves: change both. Anything see-through over the sea needs `render_priority` 1 or the sea covers it.
- `Berths` (`src/world/berths.gd`): `JETTIES`, `mooring(id)`, `landing(id)`, `SKERRIES`.
- Shader globals `wetness` and `rainfall`. A ground shader includes `shaders/wet.gdshaderinc` and calls `wet_ground()`.
- `NORMAL_MAP` takes the packed 0 to 1 form. Never pass it an unpacked normal: that lights surfaces from the wrong side.
- `Game` (`src/core/game.gd`) owns `player`, `heat`, `population`, `hud`, `menu`, `audio`, `director` (missions) and `profile` (the save).

### Two islands
- `Atlas` is the whole world as one map: roads, footpaths, heights, districts. `game.graph` is its graph. It starts as Port Maren and `grown` fires when Skelmar joins,
  so do not keep sizes. Port Maren's ids come first; the bridge is its last road. `PortMaren.city_at(at)` gives the city a place belongs to.
- `RoadGraph.raced` (junction -> roads of the course) is set by `Races` during a street race: a `TrafficDriver` on any other road does not book such a junction. Each opens when the last racer is through for the last time.
- `RoadGraph.shut_road(id, closed)` keeps traffic and routes off a road. `route(from, to, true)` ignores that: police and getaways use it.
- `Crossing` holds the numbers of the bridge, `SkelmarMap` those of the island. `SkelmarMap.at()` and `local()` turn island coordinates into world ones and back.
- `Ladder.stand(foot, high, landing)` makes something climbable; take it out of `Ladder.all` when it goes. `Ladder.draw()` builds its look.
- `SkelmarSites.TABLE` lists the plots with something of their own; a builder gets a `SiteKit` (boxes, paving, lamps, lettering, spots, tables). It runs on a worker thread.
- `SiteKit.spot(...)` adds a `DailyLife.Spot`: a clip, a role, hours and days. `Population` puts someone there when it is time.
- `Interiors.SAME_AS` lets a place on Skelmar use the room of one in Port Maren. Compare `Interiors.kind(place)`, not the place itself.
- Tests build Port Maren alone unless they set `PortMaren.alone = false` first.

### Building on Skelmar
- `SkelmarSites.TABLE` lists the special plots, `builder_of(kind)` the class that builds one: `plan(map, site, lots)` reserves ground and fills in the site, on a thread;
  `rooms(map, site)` gives the rooms to enter; `draw(kit)` builds it with a `SiteKit` (`CivicKit`, `MerceryKit` for more). In `plan()` fill `site.bare` (plots without grass:
  middle, direction, half size), `site.trees`, `site.mouths` (holes in the ground) and `site.far` (its outline from afar).
- Tarrowmouth: `Tarrow` holds its geometry in the island's metres (`SkelmarMap.at()` and `local()` convert): `quay(name, along, back)` is a place on a quay with -Z over the water, `SPOTS` the junctions, `LEVEL` the ground.
  `TarrowSites.TABLE` lists its plots, placed by hand after the houses. `TarrowYards` draws by chunk with a `Pen` that serves near and far alike. `TarrowPort` (`PortMaren.port`) is always there: cranes, ships, far lights.
  `TarrowTimes.state(ship, day, hour)` says where a ship is, by the clock alone. New roads go after `port_road`, and `_grade_roads` runs for the old ones first, or the houses change.
  `TarrowCranes.cab` (`CraneCab`) is crane 3 under her hands: `refusal()` says why not, `set_down(quality)` comes with every container. `Lifter` is any vehicle with `CarSpec.lifts` set; it carries a `PortLoad`. `TarrowFleet.READY` lists what stands on the piers.
  `TarrowPort.ships` (`TarrowShips`): `is_berthed(ship)`, `deck_spot(ship, name)`, and `craft` (`TarrowCraft`) with the ready `tug` and `put_lighter(at)`, `take_lighter(barge)`. `HarbourTug.hook(node)` takes in tow any body within reach, `unhook()` lets it go, `parted` says that the line broke.
  `PortHouses` (a `TownPart`) runs the rooms; `TarrowCustoms.spots(site)` names places in the customs house, `store_door`, `open()` and `is_open()` its barred door.
  `PortJobs` holds the paid work there; `SideJobs` offers, runs and saves it like any other (`game.jobs.port`).
- `DailyLife` spots say who stands, sits or walks where and when. A walker has `way` (points), `pace`, `rest` and `goes`: `lap` for rounds, `once` to walk off, else there and
  back. `CourtSites.beat()` makes one. `Shopkeepers.DRESS` and `HOURS` hold the staff. A new hospital or police station goes into `Game.HOSPITALS` or `STATIONS`.
- `Tower.TABLE` holds the office towers, `Lot.design` the row. `Lift` hooks into `game.counters.others`, which takes anything with `is_near(at)`, `prompt()` and `use()`.
- `SchoolRule.covers(at)`, `spares(who)`, `holds_back(who)`, `is_off_limits(at)`: no weapons inside the gates, pupils (group `pupils`) cannot be hurt, no job goes there.
- Trams: `SkelmarMap.trams` (`TramLines`: lines, stops, `near_stop(at)`, `service(line, hour)`) is data, safe on threads. `PortMaren.trams` (`TramService`) runs them and moves
  a rider with `player.carry(by)`; `player.aboard` is the tram or null. `RoadGraph.setbacks[Vector3i(road, from its a, lane)]` puts a stop line further back.
- Ground under ground: `Tunnel.holds(map, at)` and `Tunnel.floor_at(map, at)`. Ask these before calling a low place "fallen out of the world".
- Water: `Sea.level` follows the tide, `Saltmarsh` and `Causeways` go by it, `Glassback.WATER` is the lake. `population.is_wet` keeps people out; `dry_way` finds the way along a quay.
- `Fields`, `Gardens`, `PowerLine`: crops by season of the plot, the gardens behind the houses of the suburb, the pylons.
- `City._mover(what, at)` makes things that move by themselves near her (wind rotor, tunnel lamps).
- In `building.gdshader` UV is (metres above the ground, openness 0 to 1), not a texture place. Corners go anticlockwise seen from the front.

## Physics layers
1 world, 2 characters, 3 vehicles, 4 props, 5 hitboxes, 6 triggers.

## Vehicles
- `Car` (`src/vehicles/car.gd`) owns the simulation. Drivers write `throttle`, `brake`, `steer`, `handbrake`.
- `SteeringHand.turn(car, wish, delta)` turns the player's key or stick (-1 to 1) into `car.steer`: winds the wheel on, keeps to what the front tyres can use
  and steers into a slide. AI drivers write `steer` themselves. The handbrake sets `car.loose` to 1, which takes that help and `CarSpec.rear_hold` away until
  it has faded; `car.drifting` makes it fade slowly. `car.slide` is the angle of a slide in radians, `car.lock()` the most the wheels turn at this speed.
- `Car.create(type, colour)`; types hatch, saloon, estate, coupe, sports, pickup, van, taxi, patrol, lorry, farm_truck, tourer, ambulance,
  fire_engine, school_bus. `CarSpec.named(id)`. `CarSpec.SERVICES` are those that count as stolen even when nobody sits in them.
- `CarSpec.random(rng, mix)` draws a type for a place: `town` (Port Maren, the default), `docks`, `farm` or `city`, listed in `CarSpec.MIXES`.
- `TramService.derail(tram)` takes a tram off its line and leaves a `TramWreck` (a loose body) in its place; null while Ines is aboard. Only `Car._ram_tram` calls it,
  for vehicles whose spec has `rams`. Wrecks are cleared away once out of sight.
- Tuning: `Tuning` (`src/economy/tuning.gd`) has steps, prices, lamp colours and wear. `Tuning.of(car)` reads them off a car, `CarShop.equip(car, kept)` puts them on together with the
  tyres; `CarShop.describe` holds them, and what an old entry lacks means an untouched car. Tuning changes `engine_power`, `brake_force` and `bite` of the car, never its `spec`; what it adds to the engine fades in a bend.
- Papers: a garage entry with `papers` and `paid` was bought at Copperline Motors (`CarDealer`, `CarStock`). It stays in `profile.garage` while the car is out, and after a wreck too, with `wreck` set, until
  `delivery.have_rebuilt(kept)`. Only such a car can be traded in, for `CarStock.worth(kept)`. A car with the `on_duty` meta is a firm's (`CarShop.is_lent`): no garage, race or checkpoint keeps it.
- A car tried out and not brought back in time is followed by a `Reclaim` (child of `CarDealer`): no garage takes it (`CarShop.is_anothers`), it is fetched once Ines has left it, and back at the kerb it costs only its knocks. It is not saved; after loading the car is gone and the debt stays.
- The dealer's page in the TownBook is `profile.town.dealer`: `sold` and `seen` by week, `owes`, and `trial` while a car is out to be tried.
- `CarSpec.ON_CALL` names the vehicles only the phone brings. They have no weight in any traffic mix, no shop sells them and no garage keeps them. `game.delivery.call_out(type)` pays 600
  and sends one, returning why not, or ""; `hired(type)` is the one she has out. Its `bay` meta is an entry with `hired`, which is in no garage.
- A spec with `thrust` gets a `RocketMotor` (flame, light, smoke, sound), which follows `car.burn`; `car.boost` is the switch. `rams` lets a vehicle throw lighter ones aside.
- `TramModel.create(colour)` (`src/vehicles/tram_model.gd`) is the tram's looks only: `open_doors(0 to 1)`, `light(running, night, braking, indicator)`,
  `show_destination(words)`, `hulls` (boxes that leave the doorways open), and its measures as constants (`FLOOR`, `WIRE`, `BOGIES`, `DOORWAYS`).
- A person driving is `driver`. A `TrafficDriver` instead sets `engine_on`, so its car can still be taken. `is_running()` covers both.
- Also `health`, `wrecked`, `beacons`, `indicator`, `is_reversing()`, `wheel_slide(i)`; signals `impact`, `damaged`, `caught_fire`, `exploded`.
- `Boat` extends `Car`: `Car.create(&"tern")` or `(&"warden")` makes one, and everything that takes a `Car` takes it. `wet`, `afloat()`, `way_ashore()`,
  `clear_way(wanted)` for steering round land and rocks. Test for `is Boat` where wheels matter, such as the garage. `CarSpec.BOATS` lists the types.
- `Bike` extends `Car`: `Car.create(&"scooter")` or `(&"road_bike")` makes one, by its `BikeSpec`. Its two wheels count twice, so `grounded_wheels` is 4 with both down. `lean`, `fallen`,
  `throw_rider()`; it calls `driver.thrown_off(way, hurt)` when nobody could stay on, and whoever gets on a fallen one picks it up. `player.is_thrown()` is true until she is on her feet.
- `Aircraft` extends `Car`, `Helicopter` extends `Aircraft`: `Car.create(&"dipper")` or `(&"bustard")` makes one, by `AircraftSpec.lift`. A pilot writes `lean`, `slip`, `rise` and `steer`
  (-1 to 1). Also `clearance` (air below it), `spool` (rotor, 0 to 1), `is_airborne()`, `searchlight`, `look_at_point`, `fittings` (slot -> what is fitted). A wing would be a new `lift` and a
  subclass with its own `_fly()`. `AircraftSpec.points` names places on the airframe (`engine`, `searchlight`, `door`, `hang_left`, `hang_right`). Test for `is Aircraft` where wheels matter.
- **The third island** (`SollenMap`, `SollenCity`, `SollenWay`, `Airfield`, `FieldLights`) is planned in a thread after Skelmar has arrived, and joins the `Atlas` with the prefix `B.`. `Atlas.uncharted`
  is that region until `Profile.found` holds `sollen`: charts ask `charted()` and `charted_roads()`, everything else sees it as it is. Its plan is in metres from `SollenMap.MIDDLE`; what aircraft roll on
  is in `SollenMap.PAVED`, cut and drawn chunk by chunk. All its roads and the way there are barred (`RoadGraph.bar_road`), so no civil driver goes; `shut` is for roads that open again, `is_open()` asks for both. Tests leave it out unless they set `PortMaren.without_base = false`.
- `Garrison` decides what the troops of the base make of her: `interest(away)` says how much anybody cares, `challenge()` warns, `sound_alarm()` and `call_off()` start and end the alarm, `changed` tells of it. A `Soldier` is a `Sentry` that asks it first.
  Another way of getting in belongs into `interest()`. New posts are a line in `_lay_out_posts()`.
- `Game.field` is the air base, or null without its island. `StoryThree` lists the step keys `craft`, `needs_craft` and `plane`; `Stage` raises the flags `on_base`, `off_base`, `in_craft`, `down_safe` and `plane_stopped`.
- A race entry may say `after` (the job that opens it), `closed` (what is said outside its `hours`) and `pace` (top speed of the rivals).
- `FieldForces` sends what the garrison drives and flies. `ChasePilot` steers its helicopter through the same four controls as the player. `FieldTimetable.put(leg)` starts the cargo plane at any leg, `held` keeps the clock away from it.
- `FieldBase` (`src/places/field/`) runs the air base once its island is there. `FlightLine` parks the helicopters and holds them still while there is no ground under them; `FieldDesks` is one of `Counters.others`. A new building is a row in
  `SollenSites.TABLE` and a builder; a room also needs an entry in that builder's `rooms()`.
- `Helipads` keeps what she owns that flies, as `Moorings` keeps boats: an entry in `Profile.hangar`, and the machine carries it as its `berth` meta. A new pad needs a price in `PRICES`, a title in `Places` and a call of `open()`.
- `Aeroplane` is the subclass for `lift = &"wing"`: `lean` moves its engine lever (`power`), which stays where it is put. `AircraftSpec.KINDS` are those with a rotor, `WINGED` those with wings.
  `ParkedPlane` keeps one standing somewhere while it is wanted there; `FieldTimetable.take()` turns the cargo plane on its stand into an `Aeroplane`.
- `AcreHangar` is one more pad for `Helipads` (`HANGAR`), with room for three: `outside` in an entry marks the one before the doors. What is fitted to a machine is in the entry's `fittings`
  by slot (`livery`, `arms`), and `Aircraft.fit(entry)` puts it on. `CraftArms.refusal()` says where and when the armed one stays shut.
- `Aircraft.below(who)` is where somebody is for all that lives on the ground. Use it, not her position, for whatever fills or loads the streets around her.
  The rotor is a solid disc in the collision shapes: blades that touch something cost health.
- `VehicleModel.extras` holds the nodes only some vehicles have: `open_gates(0 to 1)`, `lower_ramp(0 to 1)`, `slide_door(0 to 1)`, and the `Bed` that can be taken out.
- `RouteDriver` drives a car along roads to a goal; `PursuitDriver` (police), `GetawayDriver` (someone fleeing) and `ServiceDriver` (a set way to the kerb) build on it.
  `RouteDriver._sound(on)` is siren and beacons; `RouteDriver.sirens` lists every car that has one on, and traffic makes way for all of them. `LaunchDriver` steers police
  launches. `Dispatch.at_sea()` decides which of them come.
- Cars do not collide with people. `Population._run_over` finds those struck and `VehicleDamage.run_over` hurts them.

- `game.delivery` (`src/economy/car_delivery.gd`): `order(kept)` sends an entry of `profile.garage` to her and returns why not, or ""; `refusal()`, `is_busy()`,
  `coming` (shown on the minimap). A delivered car carries its garage entry as the meta `bay`; `CarDelivery.bay_of(car)` reads it. Code that replaces, stores
  or saves a car must pass the bay on (`CarDelivery.link`), or the car doubles. `CarShop.describe(car)` and `CarShop.bring_out(kept, at, parent)` write one down and make it again.
- `ValetDriver` is a `TrafficDriver` with a set route (`legs`) and a stop (`stop_at`), drawn in to the kerb if it is free.
- `WayIn` (`src/services/way_in.gd`): `stops(graph, at, reach)` where a car can stop near a place, `search(graph, stop, lengths, hidden)` a drive to there that starts out of
  sight, `to_kerb()` and `is_free()`. Deliveries, calls and the school bus all use it.

### Articulated lorry
- `Tractor` and `Trailer` extend `Car`; `CarSpec.fifth_wheel` and `kingpin` make one. `tractor.couple(trailer, at_once)`, `uncouple()` (legs down, then the jaws), `part()`, `refusal(trailer)`, `fold()`. Set down the tractor and
  the trailer comes along. A trailer has no driver: `answerable()` says who is to blame for it.
- Groups: `"cars"` is what one can get into, `"vehicles"` is that and the trailers. Look through `"vehicles"` for whatever may stand in the way, through `"cars"` for something to drive, sell or keep.
- `game.yard` (`TrailerYard`) puts out what stands ready in Landfall, has the key and the hint, and clears away what is left. `PortMaren.lorries` (`LongLorries`) keeps one or two in traffic. `LongWay` holds the
  turns they may take, found with `find()` and checked by `test_long_lorry_streets`: after a change to Skelmar's roads look for them again.

### Ambulance, fire engine, school bus
- `game.rescue` (`src/services/rescue.gd`) hears of people who go down (`Events.character_died`) and cars that burn (`Events.car_on_fire`) and sends one `AmbulanceCall` and one
  `FireCall` at a time; `calls` holds them by vehicle. None sets out during a job or a race. `is_hot(at)`: shots near by in the last 9 s. `send_off(car)` turns a car into traffic
  again; a `PassingDriver` first takes it round whatever blocks its lane; `leave_behind(node)` clears something away once nobody looks.
- `CallOut` is one such drive. Its crew works through lists of steps (dictionaries, described at the top of the file); a subclass fills `_steps` in `_begin_work()` and
  says in `_pack_up()` how to stop half way. `CrewMember` is a `Pedestrian` on duty: `way`, `doing`, `facing`, `pushes`, `ducks`. `FootWay.between(...)` finds a way on foot, a
  few squares a tick: call `advance()` until it says true.
- `PortMaren.rounds` (`Rounds`): what comes to the streets every morning, one at a time and never during a job or a race. `due()` says what may come at this hour, `send(what)`
  sends it at once. `StreetRound` is a `CallOut` without a siren, driven by a `RoundDriver`: `Delivery` (a van to a shop) and `RefuseRound` (the lorry, `Rounds.plan` lays out its
  stops and bins). `StreetThing` is a carton or a bin: `hold`, `put_down`, `open`. A loader on a moving vehicle has `CharacterModel.aboard` set, so that the feet stay on the step.
- A vehicle with three wheels has two front mounts less than 0.1 m from the middle: they share one wheel, see `VehicleModel._add_wheels`.
- Whoever they come for carries the meta `Population.AWAITED` and is not recycled. `TrafficDriver.kept_clear` lists vehicles whose crew is out: traffic stops well behind them.
- `CarSpec.frailty`: share of every knock, bullet and blast that a vehicle feels, 1 without armour. `VehicleDamage` applies it, so pass the full amount.
- `VehicleDamage`: a wreck burns for `BURNS` seconds, or up to `BURNS_AWAITED` while `awaited` is set. `douse(share)` brings `heat` down from 1 to 0.
- `CharacterModel.lay_out(seconds)` straightens a limp body that `is_still()`, bone by bone, on to its back.
- `PortMaren.school_bus` (`SchoolBus`): `TIMES` of the day, the shelter in the space of the site. Its riders are in the group `SchoolBus.BY_BUS` and are pupils like the rest.
- Parking places with a kind from `CarSpec.SERVICES` in `map.parking_mix` are filled before all others.
- `TrafficDriver` backs up (`_backing`, metres) when it stands nose to nose with another driver, or too close behind a crew at work.

## Characters
- `CharacterModel.create(look)` with `ines()` or `random_look(rng, role)`; roles civilian, office, dockworker, shopkeeper, constable, gang.
  Faces -Z. `move(pace, crouching)` picks and paces the gait. `aim(on, pitch)`, `fire()`, `reload()`, `flinch(way)` layer over it.
  `play(clip)`, `restart(clip)`, `go_limp(velocity, blow, at)`, `stand_up()`, `look_toward(point)`, `hand_attachment()`.
- `Cast.create(who)` makes someone from the story, always with the same face. `Guard` attacks on sight. `Sentry` walks `rounds`, fills `notice` from 0 to 1
  and emits `alarmed`; `watched` says which places are his business.
- `WeaponModel.give(person, weapon_id)` puts a weapon in the hand and sets `person.weapon`. `person.fire(last)` and `person.reload(seconds)` then move its
  slide, pump and magazine, throw the case and make the sounds of handling it. `CharacterPoser` holds long guns (`is_long()`) in both hands, at the
  shoulder when aiming and across the body otherwise. Reading a bone from the skeleton misses this: follow it with a `BoneAttachment3D`.
- `flinch(way, strength, at)` reacts by where the blow landed: head, shoulder, chest or leg.
- Whoever fires emits `Events.shot_fired(muzzle, traces, weapon_id)`. `ShotEffects` and `GameAudio` do the rest. A body tells bullets what it is made of
  with the meta `struck` (stone, metal, wood or dirt; or a Dictionary by shape index); without it, walls are stone and flat ground is asked of the city.
- People whom the computer puts in vehicles have no body for a ray: `Ballistics` asks `Occupant.met(car, from, to)`. A rider is hit anywhere, a driver only through the car's own glass; `trace.person` says so, `trace.collider` stays the vehicle.
  `Occupant.strike()` does the rest: a rider comes off, a driver bears `HOLDS` and then stays in the seat as `Fallen` while the car rolls out (`RollOut`). Spared are those a job hangs on (`ValetDriver`, services on a call, getaways, races on four wheels) and the school's bus.
- Move the player with `player.place(transform)`, never by setting her position: a solid body moved in one tick flings what it touches.
- Anything that can be hurt has `take_damage(info: DamageInfo) -> void`.

## Audio
- `AudioDirector` (autoload): `play_at(id, position, volume_db)`, `play_moment(id, position, seconds)` for a short piece of a loop, `play_step(surface, position, effort, running, wet)`, `play_on(id, parent)`, `stop_on(player)`,
  `play_ui(id)`, `set_radio(station)`, `next_station()`, `stations()`, `now_playing()`, `set_score(on)`, signal `station_changed`.
  Sound ids are in `assets/audio/bank.json`. `GameAudio` (`src/audio/game_audio.gd`) connects play to sound.
- What is underfoot comes from `PortMaren._surface()`. A platform that is not stone needs `set_meta(&"underfoot", &"wood")` on its body.

## Interface
- `game.interface` (`src/ui/interface.gd`) owns the map, phone, shops, photo mode and course, and fills in the HUD.
- Side work: the phone lists `game.jobs.offers` by itself. For anything else, append to `game.interface.phone.jobs` a dictionary with `id`, `title`, `summary`, `pay` and `start: Callable`; optional `at: Vector3`
  (lets her set a course there) and `ready: Callable -> bool`. `start` is called once the phone is away and the game runs again.
- Waypoint: `set_waypoint(at)`, `clear_waypoint()`, `waypoint` (INF when unset). The course follows the waypoint, or else `hud.goal_at` while `hud.goal` has words.
  `Course.route_points(graph, from, to)` gives a route along the roads for anything else that needs one.
- HUD: `goal`, `goal_at`, `kicker` (line above the goal), `prompts` ([action, words], refilled every frame by the interface), `say(text, seconds)`,
  `note(over, text)` for small notices, `announce(over, title, under)` for large ones. Three spaces in `goal` set off a timer or a percentage,
  and "Interact to ..." becomes a button prompt.
- Shops: `open_shop(&"gun_shop" | &"clothes_shop" | &"garage")`, `shop_here()`. `counter_at: Callable(place) -> Vector3` says where she is served: the room's
  `counter` in `WorldMap.interiors` if there is one, or the pavement. The rules are in `src/economy/` (`Shop.items()`, `Shop.buy(id)`), apart from the panels.
- `hud.hold` ({text, share}) shows "Hold E" with a bar; the mission director fills it in on every `use` step.
- A story job is saved in `Profile.job` at each checkpoint, with her place and car, and `director.resume()` takes it up. Side jobs keep themselves with `SideJobs.note()` and `resume()`.
- `director.replay(id)` plays a finished job again for `REPLAY_SHARE` of the pay, without moving the story. Steps can hand her a weapon (`gives`) and
  choose what their guards carry (`armed`); a guard with a hand weapon closes in and swings.
- Anything that walks calls `Footing.over_kerbs(self, STEEPEST, delta)` just before `move_and_slide()`, or kerbs stop it.
- Anything placed beside a road should pass `RoadBuilder.is_off_road(transform, size)` first.
- Saving: `game.interface.save_game()`. `Profile.collect` is called before each save, so weapons and armour are always current. Change clothes with
  `player.dress(Wardrobe.look(id))`.
- A new full screen extends `Screen` (or `SheetScreen` for a list): it pauses the game, holds back the HUD and closes without the press reaching Ines.
- Colours, lettering and key caps come from `UiStyle`. Draw a prompt with `UiStyle.key_cap(on, action, at)`, which follows the device in use.
- The title only shows when `PortMaren` is the running scene. `-- --play` skips it; `-- --title` forces it in a capture.

- `game.counters` (`src/economy/counters.gd`): what is served where there is no shop: `offered()`, `prompt(place)`, `use(place)`.

## Places to spend time in
- `game.town` (`src/places/town.gd`) joins rooms, people and memory. `Interiors.ROOMS` describes the rooms, `EveningRooms` furnishes them, `LotPlan.LATE` picks the houses, `CityMaterials.NAMED` their signs.
- `town.book` is a `TownBook`: friendships (`grow`, `rank`), the bag (`put`, `take`), what lasts for hours (`feel`, `feels`), once a day (`once_today`), counts and best scores. It writes to `profile.town`,
  plain data only, and reads with defaults, so old saves load.
- `town.fixtures.add(place, at, toward, words, use, reach)` makes something to use. `words` returns `[action or &"", text]`, or `[]` while there is nothing to do. The nearest one she faces gets the button.
  Quiet while she is seated, driving or wanted (unless `hunted`), and whenever the story wants the button.
- `town.doors.hang(...)` gives a place doors that lock out of `Shopkeepers.HOURS`. They never lock her in.
- `player.take_seat(at, clip)`, `leave_seat()`, `is_seated()`; `act(clip, seconds)` for a short gesture. `player.vigour` scales her running, `heat.ease` how fast a search cools.
- The wrong side of the counter (`src/places/law/`): `town.burglary` (locks, tills, Vesper's), `town.curios` (Penrose's hidden room), `town.jail` (the cell), `town.desks` (what Vesper, Penrose and Tamm offer).
  `town.work` is a `FineWork`, the screen for locks, dials, wires and clocks; the game goes on behind it. Start it with `await town.at_work(func(): town.work.pick(title, lock), clip)`, which returns whether it was done.
  `town.hold(seconds, clip)` keeps her busy without a screen, `town.pass_time(hours, meanwhile)` lets the clock go on behind the curtain.
- Homes (`src/places/home/`): `Homes.of(profile)` has the rules (rent, locks, what stands where), `town.life` lives by them, `HomePieces.ALL` lists the furniture and `SPOTS` where each kind stands.
  A new piece is a row there and a function `_<id>()` that draws it with its back at z = 0. `town.life.refresh(home)` draws a home anew at once. `book.stow(item, away)` moves things between bag and trunk.
  `doors.hang(...)` with hours of zero makes a private door: locked by `Homes`, and shut unless she stands before it.
- `book.note_look(outfit)`, `knows_look()`, `clean_look()`: what the constables know her by. `town.laundry` washes it out and hands on the notes; `Goods.is_kept(id)` are things that cannot be given away or stored.
- `Heat.report()` needs no witness, for alarms. `Heat.reported` is written down by `Record` (outside jobs) and moves `TownBook.standing(district)`. `Game._on_arrested` asks `town.jail.takes(level)` where an arrest ends.
- `player.occupied` freezes her hands and feet, `player.disarmed` puts her weapons away. Both are set by the parts above only.
- People: `Townsfolk.ALL` has their words, likes and what friendship brings; `Town._rows()` what they offer; `HostScreen` shows it.
- Rooms on Skelmar: the island joins after `town` is there, or before it if the game was saved over there. A `TownPart` that wants its rooms has `fit_later(rooms)`, which comes once
  in either case (`Town.welcome`, called by `PortMaren._welcome`), with `game.map.interiors` complete, so `town._spot()` works as in Port Maren. `fit()` knows the rooms of Port Maren only.
  `Town.STORY_ROOMS` lists the rooms chapters two and three play in: while the job in hand names one in any step, every fixture there is quiet (`town.is_story_room(place)`). Add new ones there.
  Room space starts at the door: a point (x, z) of the plot is (x, z - the door's z), and floors above the door need `Fixtures` within 1.2 m of its height. Tests extend `SkelmarCase`.
  `Shopkeepers.HOURS` shuts a room; a room that lets its lamps burn low at night is named in `Interiors._can_be_turned_down`. `life.is_deserted` keeps `DailyLife` people out of a shut one.
- `SwingDoor.hang(frame, mesh, low, high)` is a door that moves by a rule of its own: set `wanted` to 0 or 1.
- Harrier & Lowe (`src/places/skelmar/`): `BankBook.of(profile)` has the rules of account, loan and box, `Bank` the counter, `BankJob` the robbery (`bank_plan`, 0 to 3, then `bank_robbed`).
  Law Courts: `Hearing` (an entry of `Record` contested in three rounds, no luck in it) and `Filing` (papers against the clock), both without a room; `Courts` and its screens put them on the floor.
- Library: `LibraryPapers.ALL` has the old papers, `Library.read(id)` opens one. Eight have a `lead`, kept once as `town.book.count(&"lead_<id>")`; a side quest asks for that. Running, a fight or a shot
  shuts the desk for the day (`library_loud`), never while `is_story_room(&"library")`.
- Market: `Market` works out every price, the news and the hours of the boot checks from the day's number alone. `Freight.of(profile)` holds the crates (page `trade`). A car carries only the number of its
  load as meta `load`; `CarShop.describe()` and `bring_out()` pass it on, so any code that writes a car down or makes it anew has to use those two. `MarketHall` keeps loaded cars out of
  `population.cars`, clears them away far off and brings them back. Traders: Bettine in `market_hall`, Corin Bray in `ferry_terminal`.
- `TownPart.note()` is called before every save of the game, not only those of the town.
- Guests: `GuestWords.ALL` is what is said, three visits each, `Guests` where they sit and what they leave (`guests()` in `TownBook`). `Guests.room_price()` is what a night at the Sound Hotel costs her.
- `look.gd --skelmar=1` also works with `--screens=`: `market:board`, `market:skelmar`, `market:maren`, `library:list`, `library:<paper>`, `guest:casimir`, `guest:philippa` (`guest:philippa:3` for after her last visit), `day:4`.
- Shifts: `ShiftRound` holds the rules without a room, `Shift` puts them on the floor. `Shift.FLOOR` guests stand in the order of `Shopkeepers.COMPANY`.
- Shifts behind the wheel (`src/places/work/`): a `DriveShift` runs one `Mission`. `run(title, steps)`, `pay(marks)` for each piece of work, `bring(...)` for the firm's car, `_watch(delta)` every tick
  (do not override `_physics_process`), `_on_step`, `_clear`. It is not saved: the game is saved at its start and the money stays. Afterwards the car has the meta `DriveShift.LENT`: taking it is theft, no garage keeps it.
  `town.begin_drive(shift)` starts one, `Careers` counts them. `CabShift` has fares, `ParcelRound` five doors in any order (the nearest, or the one with the waypoint).
- `RideFeel.watch(car)`, `step(delta)`: how a passenger or a load takes the driving, 1 to 0. `hud.shift` shows it with `gauge`, `gauge_name`, `gauge_words`; `hud.stops` are further goals, on the HUD and the chart.
- Fires (`src/places/work/`): `FireShift.from(place, bay, engine)` is a shift with the Bellman from any station: `bay` is where it stands, nose out, and fires are looked for around it;
  set `who` to its captain before `town.begin_drive(shift)`. `FireSpots.find()` answers with a place that may burn, `Blaze.light(spot, game)` burns there, `blaze.wet(path, seconds)`
  counts only near a seat, `FireHose` is the hose in her hands and `HoseLine` the one on the ground (the crew of `FireCall` uses it too). `FireHouse` keeps an engine in the bay.
- `player.nozzle` lets her aim with something that is no weapon. `game.hud.shift` takes `under`, `share` (a bar from 0 to 1) and no clock without `left` or with a negative one. `mission.skip_to(step)` leaves steps out.
- `Building.front_openings()` lists the bays of a shed's front. A gated place that stands back from the street gets a drive to the kerb by itself (`_drive_up`).
- Games: `Skerry`, `Deadweight` and `Darts` are rules only, so stand-ins can play them; the screens beside them draw.
- `population.indoors` returns those in rooms, who count as witnesses.
- Side stories (`src/places/together/`): `Quests.ALL` holds the steps, a talk (`who`, `row`, `says`) or a look (`place`, `at`, `prompt`, `finds`); `SideStories` puts them into talks and rooms. `Quests.lead(book, id)` opens one to a stranger.
  `Pasts.ALL` needs a row for every place in `Town.HOSTS`, with a free spot at a wall; `test_quests` (Port Maren) and `test_far_past` (Skelmar) stand on each.
- `Happenings.SPOTS` says where each kind can happen. `AskScreen.put_to_her(title, over, text, answers)` puts a question with answers on the screen. `town.unlit` is a room whose lamps are out.
- `test_balance` holds one stand-in for each source of money. A new source needs one too.
- Businesses (`src/places/nights/`): `Trades.ALL` holds prices, staff and decisions, `Trade.of(profile, place)` the rules (`work(hours)`, `collect()`, `order(days)`, `hire(who)`, `answer(i)`), kept in `book.business(place)`.
  `town.part(Businesses)` counts the hours in which the shop is open (`Shopkeepers.keeps_open`) and she is awake, stretched by `share(place)` so that a whole opening time is a day of trade: the clock moving by more than `LEAP` at one look is sleep or waiting and earns nothing, so skip time with `set_hour` or `pass_time` only.
  `is_hers(place)`, and `lend_a_hand(place)` after work she has done there herself. In her own shop the till and the locked door are no crime.
- Evenings: `AfterHours.PLAN` says which friend sits where, on which day and from when to when (hours past 24 are the night of that day), `SEATS` the seats. A seat must be clear of `COMPANY` and of every seat of hers.
  `town.part(Evenings).people` are those out now, `visit(who, which)` brings a test or a capture there. `HostScreen.where` names a place other than their own.

## Races and letters
- `game.races` (`src/missions/races.gd`): `RACES` holds the courses; `offered()`, `refusal(id)`, `enter(id)`, `prize(id, place)`. `RaceDriver` and `BoatRacer` drive the
  rivals, and carry them along the course where no streets are loaded. Best places and times are in `profile.races`. `curtain(1.0)` darkens the screen, `curtain(0.0)` clears it.
- `SkelmarRaces.RACES` holds Skelmar's six, laid once that island is there. Ask `Races.course(id)` and `known()` instead of `RACES`, and `closed_now(id)` for hours, tide and
  shut roads. While one is on, `holds(road)` keeps traffic, trams, tolls and the causeway gates off its course (`roads_taken` tells them). Before that `clearing(meets)` goes out behind the curtain: whoever has vehicles out that Population does not know takes back those for which `meets` is true. Junctions of Skelmar are written "S.name".
- `Car.town = VehicleModel.TOWN`, set before the car is added, gives a patrol car the lettering of the Skelmar Constabulary.
- `game.letters` (`src/missions/letters.gd`): the texts and spots are in `LettersText.ALL`, found ones in `profile.letters`, gifts given in `profile.letter_gifts`.

## Missions
- `Story.MISSIONS` holds the jobs as lists of steps; the step kinds and keys are described at the top of `src/missions/mission.gd`. `MissionDirector` brings
  the people, cars, boats and guards a step asks for. When the steps of a job change, put its old number of steps in `Story.OLD_STEPS`.
- Chapter one is `Story.MISSIONS` and `Story.ORDER`, chapter two (Skelmar) `StoryTwo.MISSIONS` and `StoryTwo.ORDER`. `Story.jobs` and `Story.whole` hold both. A job is
  only offered once every place it names exists (`Story.is_reachable`), so chapter two waits for the island to join.
- `director.spots` are places only the story knows (dam crest, canal quay, roof terrace), marked by `StoryTwo.mark`. They stay out of `game.places`, which the map draws.
  `director.places()` is both together.
- `Stage` (`director.stage`) does what chapter two needs besides guards: waiting for an hour or a tide (`until`, see `Stage.HOURS`), a passenger (`with`, `leaves`), a lorry
  to take (`wheels`, `needs_wheels`), a boat in the canal (`lies`) and the court's barge (`barge`, `keeps_barge`). `Shadow` is a `Quarry` to be followed unnoticed.
- `game.masts` (`src/missions/masts.gd`): the twelve radio masts. `MastSites.TABLE` holds them and `map.masts` the planned `Mast`s, planned last so that no house moves.
  `count()`, `is_lit(i)`, `switch_on(i)`, `found()`, `next()`, and `refresh()` after a profile changes. In the audio bank a piece with `mast: n` or `needs: n` is on the air only
  then (`AudioDirector.set_masts`, `programmes(id)`).
- `scenes/scenes_two.tscn` takes pictures of single steps: `-- --out=captures/x "--shots=job:step:x,y,z,yaw,pitch:hour;..."`, with x, y, z from the goal.

## Events
Game-wide signals live in the `Events` autoload (`src/core/events.gd`).

## Working in a separate worktree
Poly Haven assets are not in Git. From a worktree, link them, then import:
`ln -s /Users/golden/gta/assets/textures assets/textures; ln -s /Users/golden/gta/assets/models assets/models; godot --headless --path . --import`
Do not commit the links. Run `tests/run.sh`, which also fails on script and engine errors, look at real screenshots of your work, and commit on your own branch only.

## Joining pieces
- `Shopkeepers` (in `PortMaren.keepers`): someone behind each counter while Ines is near; `is_open(place)`. `HOURS` closes a place by day, `COMPANY` seats
  other people in a room. They hold `Pedestrian.pose`, a clip, until something frightens them.
- `AudioDirector.play_station(id, parent)`: a set playing a radio station somewhere in the world.
- `Interiors.light_up(node)`: rooms with `shadow_reach` in `Interiors.ROOMS` light their own walls; the lamps in them shine only on what this has marked. Call it for anything put into one.
- `Opening` (`src/ui/opening.gd`, `scenes/opening.tscn`, the main scene): the cover before the game. It draws every spatial shader of `SHADERS` once, then loads `port_maren.tscn` and stays until `WarmUp` is through.
  A new spatial shader has to go on that list (`test_opening` checks), and skin has to stay first.
- `WarmUp`: draws every particle effect once after loading, one a frame. Add new effects to `_draw_all()` or their first use will stutter.
- `AudioDirector.sheltered`: true under a roof; the street gets quieter. Set by `PortMaren`.
- `Profile.weather`: the kind of weather, saved and restored with the hour.
- `CharacterModel.reload(seconds)`: stretches the reload clip to the weapon's own time.
- `VehicleModel.steering`: the steering wheel, turned by `Car`. Car models need a `Steering` node.
- `tests/run.sh` uses `--fixed-fps 60`, so tests run faster than real time. Wait in frames, never by the clock.
