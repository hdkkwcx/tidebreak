# Places worth walking into

The plan for new places to enter, approved by the user on 26 Dec 2026. What is built is described in `progress.md`, under the same heading. This file says what is still to come and the rules for it.

**Stand on 27 Dec 2026:** phases 0 to 3 are on `main` (pull requests 5, 14 and 28). The user on phase 1: "Good, go on like this", so the mix stays: talk, small games, things to use. Phases 4 to 7 were planned in detail on 27 Dec 2026 and wait for the user's "start".

## What the user chose
- Both islands, Port Maren first.
- Buying, small games, touching the room, breaking in. Friendships and reputation, paid work, property, daily life, businesses, secrets, opening hours and events, police and jail, car trade, side quests.
- Twelve or more places, three or four a phase, playable after each.

**The rule for every place:** it has something to do that changes money, health, a friendship, a belonging, the police or the save. No room is only scenery.

## The phases
- [x] **0. Groundwork:** things to use in a room, what the town remembers, doors, a bag, witnesses in shops.
- [x] **1. An evening out:** Third Bell Noodles, Sundry Arcade, Ostler Barbers, more at the Pilot's Rest.
- [x] **2. The wrong side of the counter:** Vesper Jewellers, Penrose Antiques, the constabulary hall.
- [x] **3. Somewhere to live:** Dovecote Rentals, a flat, a cottage with a cellar, Greywater Laundry.
- [x] **4. Work and wheels:** Kestrel Cabs, Ashworks Fire House, Copperline Motors, tuning and parcel rounds.
- [x] **5. Nights and money:** Lamplight Cinema, Cinder Street Vinyl, Tidewrack Books, the Basalt Room, businesses, evenings of the friends.
- [x] **6. The rooms of Skelmar:** bank and robbery, courts, library, trade over the bridge, two guests, fire shifts.
- [x] **7. Tying it together:** eight side stories, the past of each house, happenings, closer friends, balance.

House numbers are lots of the map. All seven of phases 4 and 5 were checked on 27 Dec 2026: empty, and of the right kind. The final choice is made by looking at pictures.

### Phase 3, somewhere to live
Brings renting, owning, furnishing, storage and daily life.

| Place | House | What one does there |
|---|---|---|
| Dovecote Rentals | quay house 781, near the ferry | Rent, buy and give up homes. Rent falls due by the week |
| A flat on the Terraces | terrace 320, above the town | A bare flat: choose bed, table, colours, lamps and pictures, place by place |
| A house by the lighthouse | villa 1118 | The dear one: more room, a view, a cellar with a secret |
| Greywater Laundry | terrace 774 | Washing takes the trace of a crime out of her clothes. Notes in pockets begin small quests |
| *Safehouse, extended* | as now | Shower, cook, change clothes, store things |

**The user decided on 27 Dec 2026:** the flat is let (or bought later), the cottage only sold. Whoever does not pay is locked out until she does, and loses nothing. Furniture goes on fixed spots, with a choice of pieces for each.

### Phase 4, work and wheels
Brings careers with ranks, and buying and tuning cars. Branch `places-work`.

| Place | House | What one does there |
|---|---|---|
| Kestrel Cabs | warehouse 43 at (313, 448), 157 m from the ferry | Cab shifts |
| Ashworks Fire House | shed 790 at (-354, 406) | Fire shifts |
| Copperline Motors | warehouse 38 at (232, 354), 43 m from the ferry | Look at, try out, buy and trade in cars |
| *Coldwell and Dray, extended* | as now | Engine, brakes and lamp colours. Parcel rounds |

**What is already there:** single fares and parcels by phone (`SideJobs`), the Bellman with a computer crew that puts out wrecks (`FireCall`), the garage with paint and tyres (`CarShop`), four grades for shifts (`ShiftRound.GRADES`).

In this order, each step tested by itself:
1. **Groundwork.** Careers: one count and one grade for each kind of work, in `TownBook`, shown on the phone under "Work". Three signs: all 64 cells of the painted sheet are taken, so "Kestrel Travel", "Copperline Phones" and "Fathom Insurance"
   become Kestrel Cabs, Copperline Motors and Ashworks Fire House; the few houses that bear those names now get others. The shed needs a gate: today only warehouses have one, sheds get a house door.
2. **Kestrel Cabs** (Rafe Tolliver at the radio, never closes). A shift is four fares in the firm's Parlour, about eight minutes. The tip falls with hard braking, bends taken too fast, knocks and lateness, and a small gauge shows how the passenger feels.
   One fare in three is out of the ordinary: in a hurry, asleep, leaves something on the seat, or gets out without paying. Grades bring the estate, the saloon, then the tourer and fares to Skelmar. The single fare on the phone stays as it is.
3. **Ashworks Fire House** (Captain Idris Coyle, never closes). A shift is two calls. The bell rings, she drives the Bellman with its siren, takes the hose and **aims the water herself**. The tank lasts about 40 s, so it matters where she aims.
   Three kinds of fire: a car, crates and bins on the pavement, a shed with flames in its windows (the house takes no harm). Taking the engine is no crime while she is on shift. Grades bring a bigger tank, then a helper at the pump.
4. **Copperline Motors** (Lotte Amsel, 9:00 to 19:00). Four cars stand inside and change every week, new ones and cheaper used ones with faults that a look under the bonnet shows. Three minutes to try one out; damage is charged. Of the types on the streets, from the Crofter
   (6,200) to the Petrel (142,000). Nothing of `CarSpec.ON_CALL`, nothing with `hired`, no service or garrison vehicles.
   **Papers:** any car left at Coldwell's is hers for nothing today, so trading in stolen ones would be a mint: a Petrel off the street would bring 70,000. So bought cars have papers, and only those can be traded in, at half price by condition. A bought car that is wrecked comes back for a
   tenth of its price; others are gone, as now. Cars already in a garage have no papers, and lose nothing they have today.
5. **Coldwell and Dray, extended.** Engine in two steps (8 and 15% more power), brakes in two steps, five lamp colours. Kept with the car wherever paint and tyres are: garage, repair, delivery, jobs, saves. `test_handling` runs again with every step fitted.
   **Parcel rounds:** a loaded van, five addresses in the order she chooses, against the clock; what breaks comes off the pay.
6. **Pay:** about 100 marks a minute at first and 160 at the top grade, as at the noodle bar. Quitting in a shift pays for what is done.

New friends: Rafe Tolliver and Idris Coyle. Tests: `test_cabs`, `test_fire_house`, `test_car_dealer`, `test_tuning`, `test_parcel_rounds`. New sounds: station bell, cab radio, hose, showroom door.

### Phase 5, nights and money
Brings owning a business, and evenings for the people she knows. Branch `places-nights`.

| Place | House | What one does there |
|---|---|---|
| Lamplight Cinema | block 126 at (209, 248) | Films, and a way up to the roof |
| Cinder Street Vinyl | terrace 216 at (-28, 135) | Records to find, buy and play at home |
| Tidewrack Books | quay house 27 at (-92, 319) | Books that teach something for good |
| The Basalt Room | block 128 at (255, 274) | A card club behind an ordinary door |

All four names are on the painted sheet already.
1. **Lamplight Cinema** (Nadia Ferrant, 13:00 to 00:30). Four films of about two minutes, drawn by the game itself, at fixed hours; she can leave at any time. Each hides a hint to something in the town. Four ticket stubs make a poster for her home. The projection room (by friendship, or with a bent wire)
   leads to the roof: nobody looks for her there, and the broken sign can be mended.
2. **Cinder Street Vinyl** (Joss Arkwell, 11:00 to 20:00). Twelve records, five in the shop and seven to be found. Eight hold pieces the radio already plays, four are new. A record player becomes a piece of furniture; music in the evening makes a night help for longer. One can listen in the shop.
3. **Tidewrack Books** (Maud Ellery, 10:00 to 19:00). Eight books, each read at home over two evenings, each with one small lasting gain: more time at a lock, better dressings, cheaper repairs, a calmer hand at darts, and so on. The map of secrets marks one undiscovered thing a week.
4. **The Basalt Room** (21:00 to 04:00). Needs a word from Halina or Penrose as a friend. A card game of our own, **Slack Tide**: three cards each, a tide figure on the table, one card may be changed, nearest to the tide without going over wins. Three opponents, each with a habit one can learn. Over many games the
   house keeps a little, and nobody wins more than 600 marks a night.
5. **Businesses:** laundry 14,000, noodle bar 18,000, arcade 26,000, cinema 40,000, each only from a close friend, who stays on. Stock to order, one member of staff to choose, a decision every few days. About 3% of the price a day, for three days at most without a visit.
   **Changed from the first plan:** only hours she is awake count, and of those only the ones in which the shop is open. By game days alone, sleeping six times in a row would bring in three days' takings in a few minutes.
6. **Evenings:** once her or his shop is shut, a friend can be met at the bar, the cinema or the club, by day of the week. Only those near Ines exist as figures.

New friends: Nadia Ferrant, Joss Arkwell and Maud Ellery, fourteen in all. Tests: `test_cinema`, `test_records`, `test_books`, `test_slack_tide`, `test_businesses`, `test_evenings`.

### Phase 6, the rooms of Skelmar
All these rooms stand already, with a counter and mostly a clerk. This phase gives them something to do. No new houses. Branch `places-skelmar`.
1. **First, a lock for the story:** a test that plays every step of chapters two and three in these rooms. Whatever is new keeps quiet while a job uses the room.
2. **Harrier & Lowe, the bank:** an account that arrests and hospital bills cannot touch, a loan of up to 10,000 repaid by the week, a deposit box. **The robbery** takes four visits: look at the hours of the guard, get at a key, open the back way, then by night the strongroom, whose door is there already.
   About 14,000 marks, once. Seen, it is level 4. The bank is shut for a week, and her account is safe.
3. **Library:** old papers to read; each of eight opens the lead to a quest of phase 7. Reading is quiet: whoever runs is asked to leave.
4. **Market Hall:** six goods whose prices move by the day and between the islands. Buy cheap, carry them over, sell dear. Limited by the boot of the car.
5. **Law Courts:** contest what stands in Tamm's book, with evidence or a good argument, or work it off in the archive.
6. **Fire station:** the shifts of phase 4, with the same grades. **Sound Hotel and Meridian House:** one guest's story each, over three visits.
7. **School:** nothing new, `SchoolRule` stays as it is.

Tests: `test_bank`, `test_market`, `test_courts`, `test_skelmar_rooms`.

### Phase 7, tying it together
Branch `places-together`.
1. **Eight side quests,** each through at least three places, most of them begun by something people say already:
   The Third Chair (Cass's father), Eleven Years at Sea (Suvi's old ship), The Nine-Year Score (Pim), Forty-One (the key Ansel does not have), The Neighbour's Song (Wenna), Drawings in the Margin (Tamm and Lind), A Shade Too Green (Vesper), Where the Keeper Went (Agda).
2. **The past of each house:** one thing to find in every place, fourteen in all, with a page on the phone.
3. **Five happenings:** a power cut, a brawl, an inspector, a lost child, a rival's offer. At most one at a time and one a day, never during a job, a race, a shift or a chase.
4. **Closer than friends,** with two of the fourteen, told in talk alone and never needed for anything.
5. **Balance:** a stand-in plays 20 game days of work, races, burglary, trade and business and prints her money by source. Nothing may bring in more than twice as much a minute as the races.
6. **Whatever was put off** in phases 4 to 6, and a last look at every room.

Tests: `test_quests`, `test_happenings`, `test_balance`.

## How phases 4 to 7 are carried out
- They begin when the user says "start", one after another, without a stop for approval between them.
- Each phase goes: read this plan again and mend it by what the last phase taught, build step by step, all tests, pictures, frame times, stand-ins, pull request, merge once every test has passed, notes in `progress.md`, a Mac app. Then the next.
- The work stops, and the user is asked, only if a test can only be passed by weakening it, if frame time stays above the limit, or if something would change what is already in a save.
- Until the user has played, the feel is set by stand-ins. What the user says about an earlier phase comes before the next step.

## How the shared systems behave
- **Friendship:** about 14 people with names in the end, nine so far. It grows through visits, gifts and quests and falls through crimes they see. It opens discounts, tips, lessons, a hiding place. With two of them it can become more than
  friendship, told in talk alone.
- **Standing:** one figure for each district, moved by what is seen there. It changes prices and how soon people call the constables.
- **Schedules** (begun in phase 5)**:** each named person has a day: work, meal, evening, home. Only those near Ines exist as figures; for the rest the clock is enough.
- **Police:** arrest up to level 2 is as it was. From level 3 it means a night in the cell, with a fine by what was reported.
- **Being caught costs** the stolen goods in the bag, never weapons, homes, cars or story progress.
- **Older shops** that are always open stay so. Romance is optional.

## What to build with
- **A room in a standing house:** a line in `Interiors.ROOMS`, the house in `LotPlan`'s table, the furniture in a builder beside `src/world/law_rooms.gd`. No lot, road or parking place moves.
- **Things to use:** `Town` (`game.town`, `src/places/town.gd`) and `Fixtures`. The nearest thing she faces gets the button, after story steps.
- **What is remembered:** `TownBook`, one key of `Profile`, always read with a default so that old saves load.
- **Staff, hours, guests:** `Shopkeepers.HOURS`, `DRESS`, `COMPANY`, `EVENINGS`. **People she can befriend:** `Townsfolk`.
- **Signs:** the painted sheet already holds the names of most places.
- **Light:** rooms with `shadow_reach` work out their own lamplight. Whatever is put into one needs `Interiors.light_up(node)`. At most ten lamps a room.
- **No new animations** are planned: sit, eat, drink, lean, pick up, kneel, push, dance and talk exist.

## How each phase is finished
1. **Tests:** every new door is walked through, every spot is free, every thing is used, everything kept is saved and loaded, and an older save still loads. All older tests pass, none is weakened.
2. **Map unchanged:** houses, roads and parking are as before, except for the names of the places.
3. **Speed:** `scenes/still.tscn` against the version before, with a crowd, by turns, in front of every new window: at most 0.3 ms more. Compare by day and by night.
4. **Eyes:** pictures of each room by day and night, from the door, from inside and from the street.
5. **A stand-in** plays each game and shift many times, so that they are neither unfair nor a mint.
6. **One branch and one pull request a phase,** then a Mac app to play.

New sounds are synthesised and listed for the user to hear. Names, texts, films, games and music are original.

## What can go wrong
- **The size.** If a phase grows too large, its extras move to phase 7; its places do not.
- **The button.** Many things want "Interact". Tests try each new one beside shops, races, letter boxes and story steps.
- **Money.** New income can make jobs and races pointless. Hence the caps, and the check over 20 days.
- **Only the user can judge** whether it is fun. After each phase `progress.md` says what to try.
