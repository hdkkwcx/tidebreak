# Plan: a second island and a great bridge

Status: approved on 24 Dec 2026 with the changes in `SKELMAR.md`, which goes first where the two differ.

**In short:** a new island called Skelmar lies east of Port Maren, about four times its size. A 1.5 km bridge joins the two, high enough for ships to
pass under. You drive across without a loading screen. Nothing in Port Maren moves, and your save goes on working.

![Sketch of the two islands, to scale](second_island.svg)

## The place
Port Maren has 2.7 km² of land, 24 km of road and 1,250 buildings. Skelmar would have about 10 km², 65 to 75 km of road and 3,500 to 4,000 buildings.
It should feel different the moment you leave the bridge: a wide country with a capital in it, where Port Maren is one town round one bay.

| District | What it is like | What only it has |
|---|---|---|
| **Landfall** | The bridge foot: toll gates, lorry parks, cheap hotels, neon | First garage and safehouse on this side |
| **Court Hill** | The old capital: law courts, arcades, squares, a tram line | The tallest roofs, and the courthouse to walk into |
| **The Cut** | Brick warehouses along a canal, now bars and workshops | A canal wide enough to take a boat through the city |
| **Saltmarsh** | Flat wetland, houses on stilts, causeways that flood at high water | Roads that depend on the tide |
| **Long Acre** | Farmland, wind pumps, dead straight roads, a disused airstrip | Top speed, and room to be chased |
| **The Glassback** | Black mountains with a dam, a tunnel and snow on the top | Hairpins, the best view, the hardest race |

## The bridge
- It leaves the east coast road, where the land is already 15 to 20 m high, and comes down at Landfall.
- **Size:** about 1.5 km long, two lanes each way and a footpath. The deck is about 38 m above the sea in the middle, between two towers of about 130 m.
- **Look:** our own design. Towers like bundles of basalt columns, a nod to the lighthouse, with cables in a single fan.
- **Use:** drive it, walk it, sail under it, climb a tower by a service ladder, race over it. The police can close it at heat 4.
- Seen from almost everywhere in Port Maren, so it changes the old town too.

## The story
- The last story job ends the Trust's hold on the harbour. The bridge is the Trust's stopped project: **it stands closed until "Tidebreak" is done**, then
  opens with a new job, "First Crossing". You have finished the story, so in your save it would open at once.
- **Chapter two, eight jobs.** The 24 letters end with a question: Tomas Reil, Ines's father, was taken off a ferry alive thirty-one years ago and brought to this
  shore. Whoever has read them knows more than the people she asks. Whoever has not still gets the whole story.
- The other side has its own power: not a trust that buys, but a court that forgets. Ines wants a name struck from a file, and then wants to know why.

## Things to do
- Eight story jobs. The five kinds of side job on both islands, and one new kind: **long hauls** across the bridge.
- Six races, one over the bridge and back, and one along the canal by boat.
- Ten buildings to enter, a second home, a second garage. Cars kept on one side can be sent for on the other.
- One new thing to find, not letters again. My proposal: **twelve radio masts** to climb, each of which puts a new programme on the air.
- Three new vehicles: a lorry, a farm truck and a fast long-distance car. Motorbikes would be a large piece of work of their own, so they are left out.

## How it would be built
Ground, sea, maps and swimming limits all assume one square of 2 km round the middle of the bay. There are two ways past that:

1. **One huge map.** Simple to think about, but everything is always in memory, and new streets would reshuffle the houses of Port Maren.
2. **Two regions, each with its own ground, streets and buildings (recommended).** Port Maren stays exactly as it is, and Skelmar is a second one beside it. A thin
   layer asks the right region for the height of the ground, the roads and the places.

**Measured on this Mac:** Port Maren takes 0.4 s to plan and 1.0 s to draw its base, and 135 MB of memory. Four times that at every start would be too much.
So only the region you are in is complete, and the other is an outline on the horizon. The bridge takes about a minute to drive, and Skelmar should need roughly six
seconds of work, spread over that minute in the background.

What has to change:
- **Ground and streets:** `WorldMap` gets an origin and a size of its own instead of fixed numbers. `City` streams per region, so it does not look through 1,300 tiles in every frame.
- **Roads above other things:** today the ground *is* the road, so nothing can pass over or under anything. The bridge, the tunnel and the canal need a second level that
  cars, people, police and the camera all understand. **This is the hardest part and the biggest risk.**
- **Sea:** depth and swell from both regions. The current that turns boats back moves out round both islands.
- **Finding the way:** one road network across the bridge. Looking up the nearest road takes 0.13 ms and grows with the number of roads, so it needs an index.
- **Maps:** the full map shows both islands and zooms further out. The small map only needs the right region.
- **Grass shader, traffic, police launches, races:** each has a few numbers tied to the bay (`meadow.gdshader`, `Sea.strength`, `LaunchDriver`).
- **Save:** places are kept in metres, and Port Maren keeps its place, so old saves stay valid. New fields get defaults.

**Limits I would hold to**, measured the same way as now:
- Frame time no more than 0.5 ms above today's, on either island and on the bridge, and no frame over 30 ms while crossing.
- Starting the game takes no longer than now. Memory grows by 200 MB at most while both regions are in use.
- Every test for Port Maren passes unchanged, which is also the proof that nothing there has moved.

## Stages
Each stage gets its own branch and joins `main` only when it can be played, all tests pass and frame times hold.

1. **Two regions and a bare bridge.** Grey Skelmar with hills and one road, and a plain bridge with traffic on it. It answers the hard questions first. If the second level or
   the background loading does not work well here, we change the plan before anything else is built.
2. **The real bridge.** Towers, cables, lights, tolls, boats below, police closing it, the closed state before the story ends.
3. **Landfall and The Cut.** Streets, buildings, people, traffic, a safehouse, a garage, first side jobs. From here Skelmar is worth visiting.
4. **Court Hill and Long Acre.** The capital, its tram and its courthouse, the farmland and the airstrip.
5. **Saltmarsh and The Glassback.** Causeways and the tide, the dam, the tunnel and snow.
6. **Chapter two.** Eight jobs, new people, their dialogue on the phone and in play.
7. **Races, masts and rooms**, then balance and a full run through everything by the automatic players.

I cannot honestly say how long it takes until stage 1 is done. It is by far the largest piece of work in this game, larger than parts 2 to 5 together. You could stop after stage 3
and still have a finished, smaller addition.

## For you to decide
1. **Size.** Four times Port Maren (recommended), or twice, which leaves out Long Acre and The Glassback and is done much sooner.
2. **The father.** May chapter two be about Tomas Reil? It builds on the backstory in the letters, which is new since you last played.
3. **When the bridge opens.** After the story (recommended), or from the start for everyone.
4. **The name.** Skelmar is a proposal. I will check that no game, film or brand uses it before it goes into the game.
