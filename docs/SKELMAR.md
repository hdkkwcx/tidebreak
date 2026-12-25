# Skelmar: a living second island

## The island
You come off the bridge at **Landfall**, among toll gates, lorry parks and neon hotel signs. Trams climb from there to **Court Hill**, the old capital, with its arcades, squares and law courts. Beside it rise the glass and stone towers of the **business district**, the skyline you see from the bridge. Below them runs **The Cut**, a canal lined with brick warehouses that are now bars and workshops, and you can take a boat right through it. South of the city the streets thin out into **Saltmarsh**, with houses on stilts and causeways that vanish at high water. Inland lies **Long Acre**: wind pumps, straight roads and a disused airstrip. Behind everything stands **The Glassback**, black mountains with a dam, a tunnel and snow on top. In the morning the trams fill and the school bell rings; by midnight only the canal bars and the lorry parks are awake.

## What changes from `docs/SECOND_ISLAND.md`
- **Size:** three times Port Maren, so about 8 km² of land, 50 to 55 km of road and 2,600 to 3,000 buildings.
- **Kept:** all six districts, the full Court Hill, trams, tides, 12 radio masts, the bridge opening after the story, and chapter two about Tomas Reil.
- **The name:** Skelmar stays. A quick web search on 24 Dec 2026 found no game, film or brand that uses it.

## New: a city that works
- **Planning:** main roads, then side streets, then lanes. Shops gather at tram stops, workshops by the canal, and homes sit away from the lorries.
- **Neighbourhoods:** town flats on Court Hill, canal lofts, a suburb with gardens and driveways on the Long Acre side, stilt houses, farms.
- **Public places:** hospital, fire station, police station, library, market hall, parks, sports ground, cemetery, town hall and tram depot.
- **Infrastructure:** the dam feeds a substation and power lines. Also a water tower, a treatment works, street lighting, bins, signs and bus shelters.
- **Daily life:** people have a home, a work place and hours. Rush hours, school run, lunch, market days, evening bars and quiet nights. Rain changes who is out.
- **Limit:** about 60 people and 26 cars are near you at once, as now. The hour and district decide who they are, so streets feel busy without slowing the game.

## New: the business district
- **Place:** a quarter on the flat ground between Court Hill and The Cut. The space comes from Long Acre's farmland, so the island stays the same size.
- **Look:** 15 to 20 office towers of our own design, the tallest about 150 m, while the old city beside them stays low.
- **On the ground:** wide avenues, the central tram interchange, a plaza, a bank, a hotel, a shopping arcade and underground car parks.
- **Its day:** packed at rush hour and lunch, nearly empty late at night.
- **To do:** one tower with a lobby and a lift to a roof terrace, plus courier and taxi jobs.
- **Speed:** towers are seen from far away, even from Port Maren, so they get simple distant versions to stay within the frame-time limit.

## New: the high school
- **Campus, on the edge of Court Hill:** main building, science wing, gym, library, canteen, courtyard, sports field with a running track, bicycle racks, staff car park and tram stop.
- **Inside:** you can walk into the entrance hall, a corridor with lockers, a classroom, the gym and the canteen.
- **Its day:** arrivals, lessons, breaks, lunch, sports and clubs; empty at night and at weekends.
- **My rule for it:** weapons stay away inside the gates, pupils cannot be hurt anywhere, by cars either, and no fight or chase job is set there.

## Order of work
1. Save side jobs on quitting, which is already next on the list.
2. Two regions and a bare bridge. First a small overpass in the test block, because roads above roads are the biggest risk.
3. The real bridge: towers, cables, tolls, boats below, police closing it.
4. Landfall and The Cut, with the daily-life system, so every later district is built on it.
5. Court Hill, the business district, trams, the high school and the public buildings; then Long Acre and its suburb.
6. Saltmarsh with its tide, then The Glassback.
7. Chapter two, then races, masts, remaining rooms, balance and a full automatic play-through.

## How I'd work, following your picture
- After your yes I go from stage to stage without asking, use subagents where work can run side by side, commit often and keep `progress.md` current.
- I stop only for a real blocker, such as the overpass test failing. Sounds you need to judge by ear are collected in a list for you.
- The project's own rules still hold: everything original, nothing copied from GTA, CC0 assets only, local Git only.
- A stage joins `main` only when all tests pass, pictures look right, and frames are at most 0.5 ms slower than now with none over 30 ms while crossing the bridge.
- Port Maren and your save stay as they are, and you can stop after any stage from 4 on with a complete game.
