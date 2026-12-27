# Plan: a secret air base with troops, helicopters and a 2 km runway

**Goal:** the freedom and thrill you like in GTA, with our own places, names, vehicles and missions. Nothing is copied: that is a rule of this project.

## What you get
- **The island:** flat, about 2.4 km long, off Skelmar's east coast. A causeway with a checkpoint leads there. Working name "Sollen Field"; I check that no game or brand uses it.
- **The secret:** the court struck the base out of its register, so the map shows empty sea until you find it. At night you see its lights from Long Acre.
- **The runway:** 2 km long and 45 m wide, with lights, taxiways, hangars, tower, barracks, radar, fuel store, helicopter pads and a small harbour.
- **Helicopters you can fly:** a small patrol one with a searchlight, and a large transport. You can land them on both other islands too.
- **Troops:** gate guards, patrols, tower lookouts, morning parade and change of guard. About 30 to 40 near you at once.
- **Vehicles:** jeep, troop lorry, armoured car. A cargo plane lands on a timetable; you cannot fly it yet.
- **Ways in:** by boat at night, in a supply lorry, in a stolen uniform, or through the gate by force.
- **Alarm:** warning, then alarm, then they shoot. Soldiers stay on the base; a helicopter chases you out to sea. The police stay as they are.

## Order of work
1. **Trial helicopter in the test block.** Take off, hover, fly, land, crash, on keyboard and gamepad. Everything else depends on how it feels, so tell me any time what to change.
2. **Flying over the two islands.** Detailed ground now loads only within 250 m, so from the air houses could pop up. I fix that and measure it before building more.
3. **The bare island:** ground, causeway, runway, sea limits, map and saved games. The game now knows two islands and must learn a third.
4. **The base itself:** buildings, lights, fences, three or four rooms to enter, each with something to do.
5. **Troops and alarm,** built on the guards who already notice Ines step by step. Then uniform, lorry and boat as ways in.
6. **Vehicles, chasing helicopter and cargo plane,** with their sounds, which you judge by ear.
7. **Missions:** find the base, steal a helicopter, stop the cargo plane on the runway. Plus a runway race on open day.

## Limits I hold to
- Each stage gets its own branch and joins `main` only when all tests pass and I have looked at pictures of it.
- Frame time at most 0.5 ms above today's on the ground. For flying I measure first, then tell you what is possible.
- Port Maren, Skelmar and your save stay as they are. After stage 4 you could stop and still have a base worth visiting.

## Decided by the user on 26 Dec 2026
- **Approved:** all seven stages, to be built without stopping between them. The trial helicopter stays in the test block to fly at any time.
- **Opening:** the base can be reached once the bridge is open, so after the first story.
- **Ownership:** a stolen helicopter landed at a helipad of your own is yours for good, and is kept in the save.
- **Weapons:** none on your helicopters at first; the chasing one has a gunner.
- **Built to grow:** one aircraft system with room for armed helicopters, planes you can fly, private hangars, customization and repairs.
- **Saves:** every new field gets a default, and a test loads a save from before this work.
