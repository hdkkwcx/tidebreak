# Places worth walking into

The plan for new places to enter, approved by the user on 26 Dec 2026. What is built is described in `progress.md`, under the same heading. This file says what is still to come and the rules for it.

**Stand on 27 Dec 2026:** phases 0 to 2 are on `main` (pull requests 5 and 14). The user on phase 1: "Good, go on like this", so the mix stays: talk, small games, things to use. Phase 3 is built (see `progress.md`). Phase 4 is next.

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
- [ ] **4. Work and wheels**
- [ ] **5. Nights and money**
- [ ] **6. The rooms of Skelmar**
- [ ] **7. Tying it together**

House numbers are lots of the map. Those of phases 4 and 5 were still empty on 27 Dec 2026. The final choice is made by looking at pictures.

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
Brings careers with ranks, and buying and tuning cars.

| Place | House | What one does there |
|---|---|---|
| Harbour cab office | warehouse 43 | Taxi shifts: fares one after another, tips for smooth driving, better cars with rank |
| Ashworks fire house | shed 790 | Fire shifts: drive the engine to a fire and put it out. Port Maren has no station yet |
| Car showroom | warehouse 38, by the ferry | Look at, try out, buy and trade in cars |
| *Coldwell, extended* | as now | Engine, brakes and lamp colours besides paint and tyres. Parcel rounds with ranks |

The showroom neither sells nor takes a car of `CarSpec.ON_CALL`, nor one whose `bay` has `hired`. "Special cars" stays a page of its own on the phone.

### Phase 5, nights and money
Brings owning a business.

| Place | House | What one does there |
|---|---|---|
| Lamplight Cinema | block 126 | Short films drawn by the game itself; sit and watch. The projection room is a way up to the roof |
| Cinder Street Vinyl | terrace 216 | Records to find and buy, played at home |
| Tidewrack Books | quay house 27 | Books that teach something small for good, and a map of secret places |
| The Basalt Room | block 128 | A card club behind an ordinary door. One needs a friend's word to get in |

**Businesses to buy:** noodle bar, arcade, laundry, cinema. Each has stock, one member of staff and a decision now and then. Takings are counted by game days and stop after three without a visit, so that nobody grows rich by sleeping.

### Phase 6, the rooms of Skelmar
- **Bank:** an account, a loan, a deposit box, and a robbery planned over several visits.
- **Library:** reading old papers opens leads to quests. **Market hall:** buy cheap, sell dear on market days.
- **Law courts:** contest a fine or work it off. **Fire station:** shifts as in phase 4. **Sound Hotel, Meridian House:** a guest's story each.
- **School:** no crime and no new activity; `SchoolRule` stays as it is. The rooms chapter two uses must look and work the same during its jobs.

### Phase 7, tying it together
- Eight side quests that lead through several places, and things to find that tell the past of each house.
- Happenings: a power cut, a brawl, an inspector, a lost child, a rival's offer. At most one at a time, never during a job.
- Balance of prices, wages and takings against jobs and races. A stand-in plays 20 game days and prints her money.

## How the shared systems behave
- **Friendship:** about 14 people with names in the end, nine so far. It grows through visits, gifts and quests and falls through crimes they see. It opens discounts, tips, lessons, a hiding place. With two of them it can become more than
  friendship, told in talk alone.
- **Standing:** one figure for each district, moved by what is seen there. It changes prices and how soon people call the constables.
- **Schedules** (not built yet)**:** each named person has a day: work, meal, evening, home. Only those near Ines exist as figures; for the rest the clock is enough.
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
