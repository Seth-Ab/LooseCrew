# Jerry-Rig v2: the layout

Status: chosen on 2026-12-29. It's the ship in the game: every room is finished and it has [its hull](#the-hull). [Every working system](#the-working-systems) is aboard, so a whole job can be flown, and [the crew's save](#saves) goes on here. The plan is [V2 in PLAN.md](./PLAN.md#v2-the-new-jerry-rig). The first ship is in [SHIP.md](./SHIP.md), and still there as `--world=jerry_rig` until the owner says it can go (#231).

The pictures are on the [Jerry-Rig v2 page](https://claude.ai/artifact/Ehf7UJHF5HQpbgxG69Xkkp), with a pinned copy in [design/jerry-rig-v2/](./design/jerry-rig-v2/README.md). **Where a picture and this page differ, this page wins:** the pictures were made first, and [some of their rooms didn't fit](#where-this-differs-from-the-pictures).

![Plans of both decks, bow to the left and port at the bottom](./design/jerry-rig-v2/decks.svg)

Orange is a doorway, yellow a ladder, blue a maintenance terminal, green a start point and lilac the cargo lift's place. The pale shape is the hull at chest height.

## What is settled

- **Settled:** which rooms there are, which deck they're on, what is next to what, the two loops, and the shape of the hull.
- **Placeholder:** every number. Playtest 1 is there to change them, and [its first part made the ship bigger](#bigger-after-the-first-walk). Change them in [`layout.py`](./design/jerry-rig-v2/layout.py), run it, and say why in the PR. The game builds the walls, doorways, openings and railings from the same numbers, so they follow by themselves. The furniture is placed by hand in each room's scene.

## Rules

- **Two loops.** Each deck has a passage all the way round the hold. Whatever blocks one side, the other still gets you there. Nothing may close a loop for good.
- **Work below, life above.** The main deck has the machines, the crew deck the people.
- **Orange means a way through, yellow means something to hold.** Nothing else is orange or yellow.
- **Port and starboard mirror each other** in the gun rooms, the shell lockers, the fore stores and the cabins, so reloading and finding your way work the same on both sides.
- **No doorway opens onto a ladder's hole or within a meter of the cargo lift's place.** The script checks it.
- **Six cabins, all the same,** so nobody gets a worse one. Those nobody lives in are locked, with a dark window and a VACANT sign. For playtest 1 they're all open.

## Doors

**Decided by the owner on 2026-12-29, after playtest 2: every door is opened by hand** (#218). Until then, the ones on the way through the ship opened by themselves (#210), also for whoever only walked past, and in the passages that was annoying: 709 doors opened or closed in about 20 minutes. Opening by themselves may come back as an upgrade.

A tap of E on a door opens it, from either side, also with something in hand, while holding a rail, while drifting and while towing a crewmate. A tap on the plate on its frame closes it sooner. Every doorway with a frame has a door, and **every door closes by itself** (the owner, after the playtest on 2026-12-30: "all the doors need to be auto-close"), 0.6 s after the last one near it has gone. Near is 2.2 m from the eyes to the opening, in one of its two rooms, which is more than E reaches (1.8 m). So a door waits for whoever opened it, however slowly they drift, and in a small room it stays open as long as somebody is by it.

The passages of the main deck's loop meet in openings 3 m high with no frame and no door, so nothing closes the loop. The suit room's round outer door stays shut. A door that a tripped breaker leaves half open comes with power, in stage 5, and locked cabins with 4E.

- **A door never closes on anything:** a player, a loose item, a hose, the hook's line or a hand in the doorway keeps it open, and if something gets in while it closes, it opens again.
- **Two leaves slide into the walls beside the doorway,** so none swings into a room, and the opening keeps its full width. `layout.py` checks that there's wall enough for them, and that no two doors slide into the same piece.
- **One look for all:** dull gray with a striped edge, in worn paint beside a finished room and in plain shapes elsewhere. Every door has a handle, and a plate on its frame on both sides.
- **For the upgrade,** a door whose `opens_itself` is set ([`v2_door.gd`](../scripts/ship/v2/v2_door.gd)) opens for whoever comes near. None is.

Closed doors also hide what's behind them: each player's computer draws only the rooms their camera can see into, and turns on only the lamps that shine there ([`v2_view.gd`](../scripts/ship/v2/v2_view.gd)). It works that out from the layout and the doors, so a moved wall or doorway needs nothing more.

## Measurements

Coordinates are the game's, in meters: x port is negative, z bow is negative, y is up. The main deck's floor is y 0 with its ceiling at 3, and the crew deck's is y 3.5 with its ceiling at 7. Walls are 0.3 thick, and an outline runs along their middle. Two rooms go through both decks: the hold from y 0 to 7, level with the galleries' ceiling, and the engine room from y 0 to 7.8, which is the observation deck's ceiling too.

The outer walls aren't straight all the way, because the hull is round:

- On the crew deck, outer walls lean in from y 6.1, by 0.9 m at the ceiling. In a cabin that's a sloped ceiling over the bunk. On the bridge they start at y 5.5, and in the engine room at y 5.2, up to its higher ceiling, 2.6 m in.
- In the engine room the side walls lean in below y 1.4, so its floor is 1.4 m narrower on each side. From z 20.2 they also close in toward the stern, by 1.2 m, so its aft corners are cut off.

## Bigger after the first walk

In the first part of playtest 1 (one player, 2026-12-29) the ship looked good, but the hold, the cabins and the engine room felt a little small. They were: the scenes behind the pictures have bigger ones. So the ship grew (#205):

| Clear size | Before | Pictures | Now |
| --- | --- | --- | --- |
| Hold (wide × long × high) | 6.0 × 14.1 × 6.5 | 6.2 × 17.2 × 7.0 | 7.0 × 17.1 × 7.0 |
| Engine room (wide × long × high) | 12.2 × 8.8 × 6.5 | 12.0 × 12.1 × 9.0 | 13.6 × 11.3 × 7.8 |
| Cabin (out from the gallery × along it) | 3.5 × 4.5 | 5.5 × 4.6 | 4.1 × 5.5 |
| Hull (long × wide) | 46.5 × 19.1 | | 53.5 × 22.0 |

- **The hull has the shape the crew chose, 1.15 times as big.** `layout.py` keeps the chosen numbers and multiplies them, and it sits a little further aft round the rooms.
- **The three rooms got most of the space.** The mess, bridge, gun rooms and stores grew a little with the hull.
- **What people's size decides stayed the same:** how wide passages, galleries and doorways are, the 3.5 m between the floors, railings, rails, ladder openings, and the furniture people use. The gas column and the drive bays grew with their room.
- **The engine room isn't as high as in the picture,** because the hull is round: a higher ceiling would reach out of it.
- **The crew deck's ceiling went up with the hold's,** to 3.5 m over its floor, so that the galleries and the hold keep one ceiling with no edge between them.

## Bigger cabins after playtest 3

After playtest 3 the owner said the bedrooms still felt really small. The hull had room, so each cabin grew and two closets moved a deck down. No outline of the hull changed.

| What | Before | Now |
| --- | --- | --- |
| Cabin, clear | 4.1 × 5.5 m | 4.4 × 6.23 m (z −6.85 to 12.75, out to x ±10.35) |
| Cabins' doors (z) | −2.0, 0.3, 9.5 | −1.665, 1.025, 11.4. Cabins 3 and 6 open off the crew deck's aft passage |
| Cable store | Crew deck, 3.65 m deep | Main deck, x −9.1 to −5.65, z 10.55 to 12.75, 3 m high, upright walls, off the aft passage |
| Breakers, crew deck | Crew deck, 3.65 m deep | Main deck, x 5.65 to 9.1, the same way |
| Hold's and galleries' frames (z) | −0.85 and 1.3 | −0.32 (the wall between two cabins) and 2.15 |

## A smaller observation deck

On a second walk alone, on the bigger ship (2026-12-29), the size was right. One thing changed (#208): the observation deck's railing almost touched the gas column, which stands free in the picture. The deck now ends at z 15.15 instead of 16.1, and the engine room and what's in it stayed the same.

- **1 m of air between the railing and the column,** so people get between them, and hold the column's upper ring all the way round.
- **2.25 m of deck to walk on,** from the wall to the railing.
- **No further forward,** because of the stern ladder: 0.95 m of deck is left behind its opening. With 0.8 m (z 15.0), people who hold the ladder a bit off its middle often didn't get off it. `layout.py` checks that much for every ladder that comes up through the floor.

<!-- layout:start -->

### Main deck

| Room | Outline (x, z) | Clear size | Notes |
| --- | --- | --- | --- |
| Suits (`suit`) | x -3.65 to 3.5, z -20.9 to -16.1 | 6.85 × 4.50 | The airlock too. Bays for six suits along the fore wall, and the round outer door in the port wall, shut for now. |
| Comms (`comms`) | (3.5, -18.3) · (4.8, -18.3) · (5.8, -16.1) · (3.5, -16.1) | 2.00 × 1.90 at most |  |
| Fore passage (`fore`) | x -5.65 to 5.65, z -16.1 to -13.9 | 11.00 × 1.90 | Part of the loop. |
| Port passage (`port`) | x -5.65 to -3.65, z -13.9 to 10.55 | 1.70 × 24.15 | Part of the loop. |
| Stbd passage (`starboard`) | x 3.65 to 5.65, z -13.9 to 10.55 | 1.70 × 24.15 | Part of the loop. |
| Aft passage (`aft`) | x -5.65 to 5.65, z 10.55 to 12.75 | 11.00 × 1.90 | Part of the loop. |
| Workshop (`workshop`) | x -3.65 to 3.65, z -13.9 to -6.85 | 7.00 × 6.75 | Bench in the middle, spares on the fore wall, rinse pump aft to port. |
| Hold (`hold`) | x -3.65 to 3.65, z -6.85 to 10.55 | 7.00 × 17.10 | Two decks tall. Cargo in the fore half, the cargo lift's place in the aft half. |
| Parts (`parts`) | (-5.65, -13.9) · (-6.9, -13.9) · (-8.1, -10.4) · (-5.65, -10.4) | 2.15 × 3.20 at most | Narrow at its fore end, where the hull closes in. |
| Tools (`tools`) | (5.65, -13.9) · (6.9, -13.9) · (8.1, -10.4) · (5.65, -10.4) | 2.15 × 3.20 at most | Mirror of the parts store. |
| Port shells (`shells_port`) | (-5.65, -10.4) · (-8.1, -10.4) · (-8.6, -8.25) · (-5.65, -8.25) | 2.65 × 1.85 at most | Opens into the gun room only. |
| Stbd shells (`shells_starboard`) | (5.65, -10.4) · (8.1, -10.4) · (8.6, -8.25) · (5.65, -8.25) | 2.65 × 1.85 at most | Mirror. |
| Port gun (`gun_port`) | x -9.1 to -5.65, z -8.25 to 0.05 | 3.15 × 8.00 | A ball turret in the outer wall, see below. |
| Stbd gun (`gun_starboard`) | x 5.65 to 9.1, z -8.25 to 0.05 | 3.15 × 8.00 | Mirror. |
| Breakers (`breakers_port`) | x -9.1 to -5.65, z 0.05 to 2.75 | 3.15 × 2.40 |  |
| Computer (`computer`) | x 5.65 to 9.1, z 0.05 to 2.75 | 3.15 × 2.40 |  |
| Air (`air`) | x -9.1 to -5.65, z 2.75 to 6.65 | 3.15 × 3.60 | Air tanks. |
| Filters (`filters`) | x -9.1 to -5.65, z 6.65 to 10.55 | 3.15 × 3.60 | Recycler cartridges. |
| Gas (`gas`) | x 5.65 to 9.1, z 2.75 to 6.2 | 3.15 × 3.15 | Hoses and spare gas cells. |
| Stabilizer (`stabilizer`) | x 5.65 to 9.1, z 6.2 to 10.55 | 3.15 × 4.05 | Spinning rings on a mount, clear of the way fore, aft and to port. |
| Engine room (`engine`) | (-6.95, 12.75) · (-6.95, 20.2) · (-5.75, 24.35) · (5.75, 24.35) · (6.95, 20.2) · (6.95, 12.75) | 13.60 × 11.30 at most | Two decks tall. Gas column at z 17.6, four drive bays in the stern wall, catwalks round the column and along the sides. Its aft corners are cut off. |
| Cables (`cables`) | x -9.1 to -5.65, z 10.55 to 12.75 | 3.15 × 1.90 | Was on the crew deck until the cabins grew after playtest 3. |
| Coolant (`coolant`) | x 5.65 to 9.1, z 10.55 to 12.75 | 3.15 × 1.90 | Right in front of the engine room's machines. |

### Crew deck

| Room | Outline (x, z) | Clear size | Notes |
| --- | --- | --- | --- |
| Bridge (`bridge`) | (-2.45, -25.75) · (-3.95, -23.6) · (-4.75, -21.1) · (-4.85, -20) · (-5.75, -17.9) · (-6.55, -16.1) · (6.55, -16.1) · (5.75, -17.9) · (4.85, -20) · (4.75, -21.1) · (3.95, -23.6) · (2.45, -25.75) | 12.80 × 9.35 at most | Fore of z -21.1 are the pilots' pit and the glass nose over it, see below. |
| Mess (`mess`) | (-6.55, -16.1) · (-7.8, -13.8) · (-8.8, -11.6) · (-9.5, -9.25) · (9.5, -9.25) · (8.8, -11.6) · (7.8, -13.8) · (6.55, -16.1) | 18.70 × 6.55 at most | Table and galley to port, couches and arcade machines to starboard. |
| Landing (`landing`) | x -5.65 to 5.65, z -9.25 to -6.85 | 11.00 × 2.10 | Part of the loop. |
| Pantry (`pantry`) | x -9.6 to -5.65, z -9.25 to -6.85 | 3.65 × 2.10 | The food store. Opens into the mess, behind the galley. |
| Washroom (`wash`) | x 5.65 to 9.6, z -9.25 to -6.85 | 3.65 × 2.10 |  |
| Port gallery (`gallery_port`) | x -5.65 to -3.65, z -6.85 to 10.55 | 1.70 × 17.10 | Part of the loop. Open to the hold, with a railing. |
| Stbd gallery (`gallery_starboard`) | x 3.65 to 5.65, z -6.85 to 10.55 | 1.70 × 17.10 | Part of the loop. Open to the hold, with a railing. |
| Cabin 1 (`cabin_1`) | x -10.35 to -5.65, z -6.85 to -0.32 | 4.40 × 6.23 | Over the port gun. |
| Cabin 2 (`cabin_2`) | x -10.35 to -5.65, z -0.32 to 6.21 | 4.40 × 6.23 |  |
| Cabin 3 (`cabin_3`) | x -10.35 to -5.65, z 6.21 to 12.75 | 4.40 × 6.24 |  |
| Cabin 4 (`cabin_4`) | x 5.65 to 10.35, z -6.85 to -0.32 | 4.40 × 6.23 | Over the starboard gun. |
| Cabin 5 (`cabin_5`) | x 5.65 to 10.35, z -0.32 to 6.21 | 4.40 × 6.23 |  |
| Cabin 6 (`cabin_6`) | x 5.65 to 10.35, z 6.21 to 12.75 | 4.40 × 6.24 |  |
| Aft gallery (`crew_aft`) | x -5.65 to 5.65, z 10.55 to 12.75 | 11.00 × 1.90 | Part of the loop. Its fore edge is a railing over the hold. |
| Observation (`observation`) | x -6.95 to 6.95, z 12.75 to 15.15 | 13.60 × 2.10 | A balcony over the engine room, with a railing at its aft edge. |

### Doorways

The middle of the opening on the wall's line, and its clear size. The 3 m high ones are where passages meet, with no frame and no door. [What the doors do](#doors).

| Between | x | z | Width | Height | Door closes |
| --- | --- | --- | --- | --- | --- |
| Suits and fore passage | 0 | -16.1 | 1.5 | 2.2 | By itself |
| Suits and comms | 3.5 | -17.1 | 1 | 2.2 | By itself |
| Fore passage and workshop | 0 | -13.9 | 1.5 | 2.2 | By itself |
| Fore passage and port passage | -4.65 | -13.9 | 1.7 | 3 | No door |
| Fore passage and stbd passage | 4.65 | -13.9 | 1.7 | 3 | No door |
| Aft passage and port passage | -4.65 | 10.55 | 1.7 | 3 | No door |
| Aft passage and stbd passage | 4.65 | 10.55 | 1.7 | 3 | No door |
| Workshop and port passage | -3.65 | -10.5 | 1.6 | 2.2 | By itself |
| Workshop and stbd passage | 3.65 | -10.5 | 1.6 | 2.2 | By itself |
| Workshop and hold | 0 | -6.85 | 2 | 2.2 | By itself |
| Hold and port passage | -3.65 | 1.8 | 2.6 | 2.5 | By itself |
| Hold and stbd passage | 3.65 | 1.8 | 2.6 | 2.5 | By itself |
| Hold and aft passage | 0 | 10.55 | 2.6 | 2.5 | By itself |
| Port passage and parts | -5.65 | -11.25 | 1.1 | 2.2 | By itself |
| Stbd passage and tools | 5.65 | -11.25 | 1.1 | 2.2 | By itself |
| Port passage and port gun | -5.65 | -4.1 | 1.6 | 2.2 | By itself |
| Stbd passage and stbd gun | 5.65 | -4.1 | 1.6 | 2.2 | By itself |
| Port gun and port shells | -7 | -8.25 | 1.1 | 2.2 | By itself |
| Stbd gun and stbd shells | 7 | -8.25 | 1.1 | 2.2 | By itself |
| Port passage and breakers | -5.65 | 1.4 | 1 | 2.2 | By itself |
| Stbd passage and computer | 5.65 | 1.4 | 1 | 2.2 | By itself |
| Port passage and air | -5.65 | 4.7 | 1.1 | 2.2 | By itself |
| Port passage and filters | -5.65 | 8.6 | 1.1 | 2.2 | By itself |
| Stbd passage and gas | 5.65 | 4.9 | 1.4 | 2.2 | By itself |
| Stbd passage and stabilizer | 5.65 | 8.9 | 1.4 | 2.2 | By itself |
| Aft passage and engine room | -3.6 | 12.75 | 1.4 | 2.2 | By itself |
| Aft passage and engine room | 0 | 12.75 | 1.8 | 2.2 | By itself |
| Aft passage and engine room | 3.6 | 12.75 | 1.4 | 2.2 | By itself |
| Bridge and mess | 0 | -16.1 | 1.6 | 2.2 | By itself |
| Mess and landing | -2.7 | -9.25 | 1.5 | 2.2 | By itself |
| Mess and landing | 2.7 | -9.25 | 1.5 | 2.2 | By itself |
| Mess and pantry | -7.2 | -9.25 | 1 | 2.2 | By itself |
| Landing and washroom | 5.65 | -8.05 | 1 | 2.2 | By itself |
| Landing and port gallery | -4.65 | -6.85 | 1.7 | 3 | No door |
| Landing and stbd gallery | 4.65 | -6.85 | 1.7 | 3 | No door |
| Port gallery and Cabin 1 | -5.65 | -1.665 | 1.15 | 2.2 | By itself |
| Port gallery and Cabin 2 | -5.65 | 1.025 | 1.15 | 2.2 | By itself |
| Aft gallery and Cabin 3 | -5.65 | 11.4 | 1.15 | 2.2 | By itself |
| Stbd gallery and Cabin 4 | 5.65 | -1.665 | 1.15 | 2.2 | By itself |
| Stbd gallery and Cabin 5 | 5.65 | 1.025 | 1.15 | 2.2 | By itself |
| Aft gallery and Cabin 6 | 5.65 | 11.4 | 1.15 | 2.2 | By itself |
| Aft gallery and port gallery | -4.65 | 10.55 | 1.7 | 3 | No door |
| Aft gallery and stbd gallery | 4.65 | 10.55 | 1.7 | 3 | No door |
| Aft passage and cables | -5.65 | 11.65 | 1 | 2.2 | By itself |
| Aft passage and coolant | 5.65 | 11.65 | 1 | 2.2 | By itself |
| Aft gallery and observation | -3.8 | 12.75 | 1.4 | 2.2 | By itself |
| Aft gallery and observation | 3.8 | 12.75 | 1.4 | 2.2 | By itself |

### Ladders

| Ladder | From | To | x, z | Opening in the crew deck |
| --- | --- | --- | --- | --- |
| Fore | Port passage | Landing | -5.45, -8.5 | x -5.5 to -4.3, z -9.1 to -7.9 |
| Hold | Hold | Aft gallery | 3.1, 10.35 | None: it ends at a gap in the railing |
| Stern | Engine room | Observation | -6.65, 13.6 | x -6.8 to -5.6, z 13 to 14.2 |

### The bridge's nose

The pit's floor is at y 2.9, from z -21.1 to the fore end, with steps down in the middle to z -21.95. Half of the glass, from the inside, as (x, y):

| z | From the sill up |
| --- | --- |
| -21.1 | (4.6, 3.75) · (4.6, 5.5) · (3.1, 7) |
| -23.6 | (3.8, 3.75) · (3.75, 5.3) · (2.4, 6.45) |
| -25.6 | (2.3, 3.75) · (2.15, 4.75) · (1.2, 5.45) |

### Terminals and start points

| Terminal | x, z |
| --- | --- |
| Suits | -1.7, -16.45 |
| Fore passage | -3.6, -15.75 |
| Port passage | -5.35, -6.6 |
| Stbd passage | 5.35, 7.6 |
| Aft passage | 1.9, 12.4 |
| Engine room | -1.9, 13.1 |
| Engine room | -5.86, 19.45 |
| Bridge | -5.05, -17.55 |
| Landing | 0, -8.9 |
| Aft gallery | 0, 12.4 |

Start points, in the mess: (-0.7, -13.9), (0.7, -13.9), (-0.7, -12.7), (0.7, -12.7), (-0.7, -11.5), (0.7, -11.5), all at y 3.5.

<!-- layout:end -->

## Openings between the decks

- **The hold** is open to the galleries, the landing and the aft passage above it, over its whole length. A railing 1 m high goes all the way round at the edge of the crew deck, with one gap for the hold's ladder, x 1.8 to 3.65 at z 10.55. The ladder is at x 3.1, and the gap is wider than it, because its uprights fill the middle: people get on from beside it.
- **The cargo lift's place** is in the hold's aft half: x −1.6 to 1.6, z 5.8 to 9, flush with the floor when the lift is up ([The cargo lift](#the-cargo-lift)).
- **The engine room** is open to the observation deck, which ends at z 15.15. [Why there](#a-smaller-observation-deck). In the middle, catwalks go on from it, level with it: an eight-sided ring round the gas column and a platform along each side wall. Railings go along every edge.
- **The openings for the fore and stern ladders** have the same railing on their inboard side, the one people walk past. The other sides stay open to get on and off.
- **Getting off the fore and stern ladders:** the wall goes on above them, so at the top people turn away from it and climb onto the deck beside the opening.
- **The stern ladder** starts 1.2 m above the floor, because the wall behind it leans in below that. It's in reach from the floor.

## Gun blisters

Each gun room has a round opening 3.2 m across in its outer wall, at z −3.8 and y 1.55, and in front of it the hull's gun pod is open (a 3 m well with a bolted oxide ring round its mouth). A [ball turret](#the-ball-turrets) rides out through it.

## The ball turrets

[`ball_turret.gd`](../scripts/ship/v2/ball_turret.gd). A caged glass ball, 2.2 m across, with a padded seat and two grips in it and a barrel outside the glass at each side.

- **At rest** it's drawn in: its open back sits in an iris behind the opening's ring, with the seat in sight from the room, and the barrels point out past the skin. A solid plug stays in the opening at all times, so nothing can get into the well or be shut outside. E at it gets in.
- **Riding out** takes 1.5 s: the ball runs 3.25 m out on two rails until all of it is clear of the hull, the iris closes behind it, steam hisses from the ring and a lamp blinks. Holding E points the guns straight, brings it back and puts the gunner where they got in.
- **In the seat:** an instrument panel under the sight (two dials, one of which climbs as the guns fire, a small screen and a row of lamps), yellow grips, and a soft lamp over the gunner that comes on when someone is in.
- **Aiming:** the mouse turns ball and guns, 70° to each side and 65° up and down, at 70° a second, with a sight on the glass. The gunner's eyes are at the ball's middle, so the view only turns. No shot can reach the own ship.
- **Firing:** LMB fires the barrels by turns: tracers that end on whatever is solid or after 300 m, flashes, recoil and cases. The belts from the ammunition boxes run to the breeches. There is no damage, ammunition or targets yet (M5).
- **One gunner a turret.** Who gets in keeps what they held, which shows on an ammunition box meanwhile, and can't be grabbed. A blackout or leaving the game brings it in empty, and it also comes back when the air runs out.
- Port and starboard are the same turret, turned round.

## Where things go

What's solid in each room. The gray blocks for it are still there, only not drawn:

| Room | Blocks |
| --- | --- |
| Bridge | Finished: [the bridge](#the-bridge). In the pit, y 2.9: the desk, its middle at z −24, and two seats at (±1.2, −22.26). Up in the room: the star projector at (−2.95, −20.2) and a second desk at (3, −20.45). Contract terminal on the starboard wall |
| Mess | Finished: [the mess hall](#the-mess-hall). Table 4 × 1 with benches, middle at (−3.8, −12.9). Galley counter along the port wall. Couches with backs and a low table round (4.4, −12.9), two arcade machines and a jukebox by the aft wall. A fridge, a bookcase, a cupboard and a plant fill the corners. The middle, x −1.2 to 1.2, stays clear |
| Cabin | Finished: [the cabins](#the-cabins). Bunk 2 × 0.9 along the outer wall under the window, a locker at the far end of the gallery wall, away from the doorway, a corner to sit by the window, one wall empty |
| Workshop | Finished: [the workshop](#the-workshop). Bench 3.6 × 1.3 at (0, −10.4). Shelves on the fore wall, both sides of the doorway, with their tops at 0.9 m. Counter with pump and tap in the aft port corner |
| Hold | Finished: [the hold](#the-hold). Crates at the sides of the fore half, clear of the rails in the fore corners. A lane 2 m wide stays clear from the workshop to the side hatches |
| Gun room | Finished: [the gun rooms](#the-gun-rooms). The gun at the opening, shell racks at both ends of the outer wall and on the aft wall, two ammunition boxes |
| Stores and closets | Finished: [the stores](#the-stores), [the port breaker closet](#the-port-passage) and [the system rooms](#the-system-rooms). Shelves in the stores, breakers in the port closet, and Comms, Computer and Coolant rebuilt as rooms of their own |
| Engine room | Gas column 2.8 m across at (0, 17.6). Drive bays 2.6 m across in the stern wall at x ±3.4, y 1.9 and 5.9. Recycler on the starboard wall |

## The working systems

Aboard since #220, in the looks they have on today's ship. Both ships use the same scripts. The room tickets of stage 4 give them their new looks.

| What | Where |
| --- | --- |
| Console, star chart and lever | The desk across the nose, in its own worn look (`v2_bridge_console.tscn`). The star chart is on its port wing, and its map also floats, bigger, over the projector |
| Code book | On its hook on the bridge's port wall, behind whoever stands at the chart |
| Contract terminal | Bridge, starboard wall, aft |
| Windows | Clear glass in the bridge's nose, the mess hall and the cabins, with the one sky and the ship's own outside behind it. See [Windows](#windows) |
| Gas tanks | Up to three glass tubes in the gas column, behind its cage. The gas stands as high as the ship has gas |
| Hose rack | Free on the floor aft of the column, at z 20.6. Each hose's 9 m reach every port from there. It has a rail of its own on top |
| Thruster bays | In the stern wall. The ports and levers of the upper two are down where people reach them, in the middle |
| Oxygen recycler | Engine room, starboard wall, z 17 |
| Spares and air tanks | A spare cartridge on the workshop's starboard shelf. Two air tanks on its port one and four in the air store, so there's one for each of six. Every tank starts in [a rack](#the-tank-racks) |
| Rinse pump | The workshop's counter |
| Filling station | On the air store's aft wall, starboard half: a cradle and a valve that fill an air tank (#282) |
| Fire extinguisher | On its bracket at the landing's fire point, which fills it up (#278) |
| Cargo | A customer's crate waits in the loading bay, on its marked place at (−3.2, 8.5), and the crew fetches it (#275). Resuming with it aboard puts it beside the lane in the hold, at (1.9, −2.6) |

Whoever blacks out wakes in the mess, where the start points are. Upgrades have no places aboard yet: the shop sells none but fuel cells and thrusters, and both of those show. The gravity stabilizer's room has a marked place for its later controls (#45).

## Saves

Both ships share one save, so a crew that started on the first ship goes on aboard this one with the same money, engines, place and job. Upgrades that show nowhere here are kept in it. What was in a socket goes back into it if this ship has it, and otherwise where a session starts it. A cartridge with no place of its own goes in a free rack in the workshop, or else on its bench (`SpareSpots`). An older version of the game can't open a save from after the switch.

## Rails

Built by [`v2_rails.gd`](../scripts/ship/v2/v2_rails.gd) from the layout and the furniture, so they follow when either changes. Yellow, about 1 m above the floor unless it says otherwise. They stay out of doorways and off start points, and a rail that people walk under is at least 2.4 m up.

- **Passages and galleries:** one along the inner wall or on top of the railing, broken at each doorway, and one overhead round the whole loop, 2.75 m over the floor on both decks. On the main deck that's 0.25 m under the ceiling, on the crew deck 0.75 m. Above the galleries it runs over the middle of the walkway. On the landing it runs between the railing at the fore ladder's opening and the one along the hold, so that someone hanging from it gets past both with their feet.
- **Hold:** an upright from floor to ceiling in each corner but the one with the ladder, which does the same up to the crew deck. A rail over the ladder would be in the way of whoever comes up it without gravity. And two along the ceiling at x ±3.1. From anywhere in the hold there's something to reach with a push or a thruster pulse. The grappling hook's 15 m line is shorter than the hold now: from the workshop's doorway it gets to the galleries' railings beside the cargo lift's place, not to the far wall.
- **Bridge, mess, workshop and engine room:** one along each long wall. On the bridge the crew desks take most of it, so there's an upright beside the code book, one overhead across the pit, and those of the pilots' desk. In the engine room also two rings round the gas column, one at the height of each deck: 1 m over the floor, and 1.5 m over the observation deck. Hold A or D to go round it.
- **Cabins, stores, closets and gun rooms:** one upright beside the doorway. So has the stabilizer room, with a rail along its fore and aft walls too. The gun rooms also have a short upright on each side of the turret's hatch, and the air store a rail along the front of its shelf.
- **Four doorways on the way through the ship** have an upright on both sides, because nothing else is near enough to hold: from the bridge to the mess, from the hold to the workshop and to the aft passage, and the middle one from the engine room.
- **Ladders:** a hand that reaches between the rungs without gravity holds the ladder, not the wall behind it.

## The kit of parts

Every room of the new ship is dressed with the parts in [`worn_kit.gd`](../scripts/ship/worn_kit.gd), in old, chipped paint. Run `godot --path . scenes/ship/worn_preview.tscn` to see each of them, and a piece of passage as big as the one in [`pass.jpg`](./design/jerry-rig-v2/img/pass.jpg). [The port passage](#the-port-passage) is the first room built with them.

**The look**

- **Dull and dirty.** Plates are bone, putty and ash gray, with ribs in gun gray. Petrol, oxide, olive, sand and navy are for single things. All of them are in `WornKit.COLORS`, and no other script has a color of its own.
- **Few things glow:** tubes, bulkhead lamps, door signs and small lamps on panels.
- **Names are on real signs,** since a playtest on 2026-12-29, in every room, finished or gray: lit steel boxes on brackets over the doors (`door_sign()`), which dim with the lamps in an alarm, enamel plates over shelves and places to work (`name_plate()`), and direction boards where passages meet. Since the playtest on 2026-12-30 **nothing with a name lies on the floor**, only marks for what the floor is for. Only marks stay sprayed on: what a floor is for, a crane's load, a crate's owner.
- **Where a sign hangs** (the same playtest):
  - What it names is right under or beside it, and it can be seen from the way in. A plate that names nothing goes.
  - A room has its name over its door, not on a plate inside it. Say it once: fewer signs, and better.
  - A plate over a shelf is centered over that shelf, at one height in a room, about 2.0 to 2.2 m, straight, on a flat piece of wall: not over a panel's edge or a pipe, not behind anything, not in a corner.
  - A direction board (`WornRoom.direction_board()`) is on the wall that faces whoever arrives, with up to three places that way and an arrow for each, pointing right as seen from there. The names are the rooms' own, so a renamed room keeps its board right. Check the arrows against the layout when a room moves.
- **Materials differ by how they shine,** since a playtest on 2026-12-29 where everything looked like drywall. A part's color says what it's made of (`WornKit.STUFF`): painted steel has a soft gloss, bare metal (`steel`, `alloy`, `iron`, `brass` and the decks) is brushed and mirrors lamps, plastic (`cream`, `shell`, `husk`) is smooth and never chips, rubber and sewn padding (`pad`, `pad_dark`) hardly shine, and rugs, wool and leaves are woven. After the next walk the walls' pale and colored panels (`bone`, `putty`, `petrol`, `oxide`, `olive`, `sand`, `navy`) got hammered paint, with small dimples, and their metal ones are dark brown rolled sheet (`umber`). Bright brushed `steel` is only for worktops and tools. The lamps in the mirror are made up by the shader, so they cost next to nothing, and they dim in an alarm.
- **Pipes end in something:** a flange, and in a wall a box they go into. Their ends are closed.
- **Paint chips** down to dark metal with a rusty rim, most along edges and in patches. Dirt runs down walls and gathers in corners, and dust lies on whatever faces up.
- **No two plates are alike.** Sizes, colors and extras (vents, hatches, open bays, dials) come from the kit's seed, and each plate has its own piece of the wear.
- **How worn** a part is can be set for each one: wear, rust, dust and grime, from 0 to 2. An ordinary wall has 0.8, 0.5, 0.5 and 1.
- **The light** is warm and low, with a thin haze: `assets/worn/worn_air.tres`.

**Limits**

| What | Limit | Why |
| --- | --- | --- |
| Plates and what's on them | 12 cm off the wall at most. On a slope or in a corner, 12 cm into a player who is as close as the walls let them | They don't collide, so nobody may notice sinking into them |
| Ribs | Collide when they're deeper than 10 cm | Shallower ones are only looks, so they don't narrow a passage |
| A hall rib's foot, a doorway's sill | 4 cm and 3 cm high, no collision | Nothing to trip over |
| Surfaces of one kit | 3: paint, decals, lamps | Each is one draw call for the whole room |
| Grates | Nothing shows through them | The bars are drawn, so they don't flicker far away |
| Lamps | Give no light by themselves | A room has a few lights of its own, because each costs time |
| Grab rails | Only the look | The `GripRail` under it is what hands meet |

The preview's passage is 2.5 m wide and 2.7 m high, like the picture's. The ship's side passages are 1.7 m wide and 3 m high, so ribs as deep as the picture's (20 cm) would leave 1.3 m between them. The port passage has shallower ones.

## The lettering

The typeface is called Haul and was drawn for this game, after stock fonts looked machine-made in the walk on 2026-12-30. `docs/design/lettering/make_fonts.py` draws every letter from strokes and writes the files in `assets/fonts/haul/`: change a letter there and run it. `Haul` (`scripts/ship/haul.gd`) names the cuts:

| Cut | For |
| --- | --- |
| `SIGN` | Signs, stencils, name plates, the ship's name |
| `TUBE` | The tube screens. Monospaced |
| `TEXT` | Menus, the HUD, small print. The project's font |
| `HAND` | What the crew wrote itself: `sticker()` uses it unless its color is `warning` |
| `YARD` | The shipyard's own script |

- **The yard's script** is over the name on every door sign and name plate, and alone on crates and brands (`stencil()` with `yard`). It has one sign for each letter and number, so it says what the letters say, and somebody may work it out. Nobody ever has to read it.
- **The yard's signs are plain nouns:** `FIRE`, `TOOLS`, `EMPTY`. No jokes, no sentences, no orders but `KEEP CLEAR`.
- **The crew's notes** are a few words in lower case about one real thing, with a name if it's somebody's: `bulb out`, `jumper, Dot`, `48, counted`. Few of them.
- **Contracts and the shop** read like a freight listing: what it is, how many, what it needs. The customer's line says something a customer would, and never a punch line.

## The tank racks

Every tank aboard starts in a rack (`spares_socket.gd`, under `Spares` in each room's scene), and there are a few empty ones where a crew would want to put a tank down. A rack is the workshop's mount with its lamp and number. It stands on a shelf, on a floor stand or hangs on a wall bracket (`stand`), and a plate over each group says what goes there. It takes a tank that's put in with E, or one let go within 0.2 m of its mount, never from further. A floor or wall rack is solid at the back, the sides and below, and open in front.

| Socket | Where | Takes | Starts with |
| --- | --- | --- | --- |
| `WorkshopAirTank1`, `2` | Workshop, port fore shelf | Air tank | `AirTank1`, `AirTank2` |
| `WorkshopTank` | The same shelf | Tank | `Tank1` |
| `AirStoreAirTank1` to `4` | Air store, the shelf on the outer wall | Air tank | `AirTank3` to `AirTank6` |
| `AirStoreTank` | Air store, floor stand on the door's wall, aft of the door | Tank | `Tank2` |
| `HoldTank` | Hold, floor stand on the starboard wall at z 4.2 | Tank | `Tank3` |
| `HoldSpareTank` | Hold, floor stand on the port wall at z 4.75 | Tank | Empty |
| `HoldSpareAirTank` | Hold, floor stand on the port wall at z 5.35 | Air tank | Empty |
| `SuitAirTank1`, `2` | Suit room, on the wall over the bench, by the outer door | Air tank | Empty |
| `EngineAirTank` | Engine room, on the fore wall between the middle and the starboard way in | Air tank | Empty |

A save keeps which rack each tank is in. A tank that a save had lying loose, or worn, starts in the rack it starts a session in, or in a free one if that's taken.

## The items

What players carry is built with the same kit, in the item's own script (`dress()` in [`item.gd`](../scripts/systems/item.gd)). Run `godot --path . scenes/items/item_preview.tscn` to see every item loose, secured, in a hand and on a back. So far the two tanks ([`tank_looks.gd`](../scripts/systems/tank_looks.gd)), the recycler cartridge ([`cartridge_looks.gd`](../scripts/systems/cartridge_looks.gd)), the customer's crate ([`crate_looks.gd`](../scripts/systems/crate_looks.gd)), the fire extinguisher ([`extinguisher_looks.gd`](../scripts/systems/extinguisher_looks.gd)), the grappling hook ([`hook_looks.gd`](../scripts/systems/hook_looks.gd)), the fuel hose ([`hose_looks.gd`](../scripts/systems/hose_looks.gd)), the docket ([`docket_looks.gd`](../scripts/systems/docket_looks.gd)) and the code book ([`code_book_looks.gd`](../scripts/systems/code_book_looks.gd)) are done, after [`cast.jpg`](./design/jerry-rig-v2/img/cast.jpg) and [`store.jpg`](./design/jerry-rig-v2/img/store.jpg):

- **Air tank:** a blue bottle with a domed shoulder, two rubber straps, a brass valve and `O2` on three sides. A gauge on its front follows its air. The blue is `air` in `WornKit.COLORS` and means a tank to breathe from. The bottles that are only scenery are petrol and navy, and have no band.
- **Plain tank:** olive and blunt, with rolled ribs instead of straps, a guard round its valve, and `TANK` on it. No gauge.
- **Recycler cartridge:** two worn eight-sided caps, a brass handle and a filter behind bars. A fresh filter glows green, so it also shows in red light. A spent one is black, and each good stroke of the pump cleans one of its ten rows, from the top down. Clean rows are green but don't glow: only a fresh cartridge does. The green is `filter` in `WornKit.COLORS`. The filter is over the band, so that it's in sight in your own hand too.
- **The customer's cartridge** has pale, nearly new caps and bars with `DEPOT` on them. The ship's are old, with dark bars and `FILTER`. Once the crew has paid for it, it looks like theirs.
- **Customer's crate:** worn boards in a dark frame, two woven straps, `HALFWAY DEPOT`, and `IF USED: HALF PAY` in red. Paper tape with a red seal goes over the lid. Opened, the lid hangs folded behind it, the straps are loose, and the tape is torn with half a seal on it. The inside is padded, and bare when it's empty.
- **Fire extinguisher:** a slim red bottle with a brass neck, two levers, `FIRE` on it and a gauge that follows its charge. Its hose and black horn are clipped to its side, and in a hand the horn points ahead. It sprays a white cloud that thins out after 4 m and stops at walls.
- **Grappling hook:** a tool somebody built aboard, from an old pipe, a small winch between two plates that don't match, and a grip in worn yellow tape. Its claw is folded on the muzzle. While the line is attached, the claw is open at its far end and the muzzle is bare. The line is a thin pale cable that shines a little, so that it shows in red light.
- **Fuel hose:** a brass nose, a steel locking ring with lugs, a yellow sleeve to hold it by, and black hose.
- **Docket:** paper off the terminal's roll, with punched edges, torn off at the foot, and a red stamp in the yard's script below the writing.
- **Code book:** loose pages on wire rings in a worn red cover, mended with tape, with colored tabs. Its pages and the docket's paper are `sheet` in `WornKit.COLORS`, which is only for print to read, and has no chips in it. Neither sticks out of its page's size, so they hide no more on the desk and the wall.
- **Yellow** is only on the part of a tool that's there to hold, a mesh named `Grip`.
- **The band** shows the item's state, as [on the first ship](./SHIP.md#colors). It glows, so it's also what tells a tank from scenery in red light. It sits between two dark rims, like a lamp let into the item, at the same height on both tanks.
- **The front** faces whoever holds it, and on a back it faces away, so a crewmate can read the gauge. In the air store the tanks face the room.
- **Only looks:** they stay within 3 cm of what collides, but for valves, handles, ports and the horn. The round foot of an air tank sinks into the rubber of its rack.

## The port passage

The port passage on the main deck, its breaker closet and its maintenance terminal are the first piece at final quality (3C, #212). They show how [`pass.jpg`](./design/jerry-rig-v2/img/pass.jpg) and [`term.jpg`](./design/jerry-rig-v2/img/term.jpg) turn out in a passage 1.7 m wide, and stage 4 follows them.

- **Nothing moved.** The gray walls and blocks are still what's solid, only not drawn. So the way through, the rails and the doorways are the same as before, and the dressing collides with nothing.
- **Ribs are 8 cm deep,** and the slopes along the floor and over the inner wall take 26 cm off the corners. There's no slope behind the ladder, beside doorways or at the terminal. The upper corner on the outer side has three pipes instead.
- **Flat where hands go:** the wall behind the rail and behind the ladder.
- **Light:** five warm lamps along the ceiling, and two that are dead. The terminal glows amber and the closet is a cold green. The haze is thinner than in the kit's preview, because this passage is 25 m long.
- **In an alarm** the lamps go dim and red ones come on, as soon as any system in the `ship_systems` group is down. `tools/ship_shots.sh --world=jerry_rig_v2 --light=alarm` puts one there for a picture.
- **The terminal and the breakers are only looks** until stage 5, and look it: a shutter over the keys says KEYS LOCKED, and the breakers are behind grilles with a padlock.
- **The hold's name is on its door too,** on a steel plate, because that doorway is so high that the sign over it is up behind the ceiling rail.

**How long a view takes to draw,** at 1600×900, from `tools/ship_shots.sh --world=jerry_rig_v2 --perf`. A frame at 60 fps has 16.7 ms for everything.

| View | Windows PC (RTX 3060), gray blocks | Windows PC, finished | Mac (M4 Pro), finished, before the materials |
| --- | --- | --- | --- |
| `pass`, past the closet's open door | 0.99 ms | 2.28 ms | 2.11 ms |
| `term`, the terminal | 0.80 ms | 1.86 ms | 1.88 ms |
| `closet`, inside it | 0.80 ms | 1.89 ms | 1.82 ms |
| `passage-fore`, down its length to the bow | 0.81 ms | 1.93 ms | 1.82 ms |
| `passage-aft`, down its length to the stern | 0.90 ms | 2.19 ms | 1.98 ms |
| **At most** | | **3 ms** | **8 ms** |

8 ms is half a frame, which leaves the other half for the crew, their items and the bigger rooms of stage 4.

## The hold

The hold, both galleries and the crew deck's aft passage are finished as one space (4C, #222), after [`v2_hold.jpg`](./design/jerry-rig-v2/img/v2_hold.jpg). [The landing](#the-other-passages) at the fore end is open to it.

- **Big panels, a different one in each bay** (reworked after a walk on 2026-12-29: the small plates looked busy, patchy and all alike). Between two frames there's one thing: a ribbed panel, a vent, lockers, a service panel with dials, pipes, cable trays, a cargo track or plain sheets, up to 1.75 m wide. Port has petrol accents and starboard oxide ones. The paint is less worn, too. The passages keep their small plates, because there they looked right. So that the two belong together, a few bays of the hold, the galleries and the aft passage have small plates too (`patched`), and a few stretches of the port passage have big sheets. Some bays are brushed steel, moulded plastic or padding.
- **Slopes cut the upper corners off,** 1.02 m up and in, over the cabins' doors and round the aft passage, so the hold is eight-sided from the galleries up. They're solid and in the [layout](./design/jerry-rig-v2/layout.py) (`SLOPES`). Otherwise what's solid is what the gray box had, but for the pit, which is gone, and the crane. The railings look thinner than what stops people, so nobody slips through.
- **Frames 8 cm deep** stand in line on both decks and across the ceilings, at z −5.6, −3.3, −0.32, 2.15, 3.49, 5.9 and 8.2: clear of the cabins' doors, the side doors and the gravity switch. A steel beam runs along the crew deck's edge.
- **Flat where hands go:** behind the uprights in the corners and beside the doors, behind the ladder and at the switch.
- **[The cargo lift](#the-cargo-lift)** is in the aft half: a platform with a striped edge, flush with the floor when it's up.
- **The customer's place** is marked on the floor between the port crates and the port door, x −3.3 to −2.1 and z −1.45 to −0.25. Nothing puts a crate there yet.
- **The crates** are the layout's blocks, 7 of them, strapped down and with the names of other ships and places on them. They don't open or move.
- **The crane** is an overhead travelling crane (#250). Two runways hang from the frames at x ±2.2, 16 m long, from over the crates to past the cargo lift's place. A bridge lies across under them, on a red carriage with four wheels at each end, so it would roll fore and aft. The hoist hangs from the bridge on a trolley with wheels of its own, so it would go to port and starboard: its hook would get 1.96 m to each side, over all of the lift's place and as far as the crates' inner edges. All of the beams have stops at their ends. It's parked over the lift's place with the hoist 0.8 m to port and the hook drawn up, 5.6 m over the floor, and every part of it is more than 0.7 m from every rail, wherever it would roll. The beams are a dull sand and the hoist red, because yellow is for what people can hold. It doesn't work, and its label says OUT OF ORDER. The winch upgrade has its mount on the bridge's fore side, clear of the trolley's way, with a cable shorter than today's.
- **The galleries** have grated floors, the slopes over the doors, with three pipes along the starboard one. The rails over the walkways hang from the ceiling.
- **Light:** three warm lamps burn in the hold and one is dead, and there are two in each gallery and in the aft passage. Each cabin's door has a small one that is only looks. In an alarm they dim, and five red ones come on.
- **Only the crates, the crane's hoist and carriages and the railings cast shadows** (its beams would put the rails beside them in the dark), with the plain shell behind the plates. The plates themselves needn't.

**How long a view takes to draw,** as [above](#the-port-passage), on the Windows PC with other work running on it. At most 3 ms:

| View | Finished |
| --- | --- |
| `hold`, the picture's, from up at the fore end | 2.96 ms |
| `hold-fore`, from the workshop's door | 2.31 ms |
| `hold-aft`, from the aft end | 2.12 ms |
| `gallery`, down the port one | 2.76 ms |
| `gallery-starboard`, down the other one to the bow | 2.33 ms |
| `crew-aft`, across the aft passage | 1.81 ms |

`tools/ship_shots.sh` measured too much before #222: its extra views had fewer shadow slots than the game's own, so lamps redrew their shadows all the time.

## The suit room

The suit room (`suit_room.gd`) is the airlock too: people suit up there to go outside, and what's brought in lands there. Until the walk on 2026-12-29 the airlock was a small room of its own beside it (4H, #228), which felt cramped and awkward. After [`v2_airlock.jpg`](./design/jerry-rig-v2/img/v2_airlock.jpg):

- **One room across the ship,** 6.85 × 4.5 m, with solid slopes along both long walls, so it's eight-sided like the picture's. The slopes stop beside the doorways.
- **The round outer door** fills the port end, 2.6 m across, with a porthole, a wheel, `SHUT - LOCKED` and a red lamp. It stays shut until #13 and #184 are decided. Its collar is a dull sand, because orange is for ways through and yellow for what people can hold.
- **The place for cargo** in front of it is marked on the floor with stripes, with a straight way from there to the door.
- **Six suit bays** (`01`–`06`) stand along the fore wall under one lit header, each 0.92 m wide with a color of its own, padding, a hook, a gauge and an air hose. They're empty.
- **By the way in** are a bench, a locked maintenance terminal and a cabinet.
- **The corner to get ready in** is along the starboard wall, fore of the radio room's door (it had lockers until playtest 3): a padded bench with boots under it, a coil of safety line and two pairs of gloves on pegs, three helmets on an open rack, a suit on a stand with a patch half sewn on, a mirror, a `SUIT CHECK` board and two air hose reels with their couplings. The bench, the rack and the stand are solid.
- **Two rails along the ceiling** lead from one end to the other without gravity, besides the one by the door.
- **The inner door** is the one to the fore passage. It opens with E and closes by itself.
- **The comms room** (`comms_room.gd`), off the starboard end, is an amber-lit radio booth with wall-mounted receiver racks, a green-trace oscilloscope, a patch panel, a headset, a hand microphone, an antenna feed up through the ceiling and a slim operator's ledge, leaving room for two players to turn round. See [The system rooms](#the-system-rooms).
- **In an alarm** the lamps dim and a red one comes on in each of the two rooms.

**How long a view takes to draw,** at 1600×900, from `tools/ship_shots.sh --world=jerry_rig_v2 --perf`:

| View | Windows PC (RTX 3060), finished |
| --- | --- |
| `suit`, the six bays | 1.57 ms |
| `suit-door`, to the round outer door | 1.53 ms |
| `suit-aft`, to the get-ready corner and the radio room | 1.59 ms |
| `comms`, into the comms room | 1.46 ms |
| **At most** | **3 ms** |

## The workshop

The workshop (`workshop.gd`, 4D, #224) is on the shortest way from the bow to the hold. It has no picture of its own; the shelves are after [`store.jpg`](./design/jerry-rig-v2/img/store.jpg).

- **The bench** in the middle has a steel top with a rubber mat, drawers and open bins on both sides, and a long lamp low over it.
- **The spares** are on both sides of the way to the bow, each kind under its name: `AIR TANKS`, `TANKS`, `CARTRIDGES`, `HOOK`. Each has a place on the shelves (`spares_socket.gd`, under `Spares` in the room's scene): a socket with a mount shaped for its item, a number and a lamp that's green while it's full. Two are for air tanks, one for a tank, two for cartridges and one for the hook. Two air tanks, a tank and one spare cartridge start in theirs. The hook starts on the bench, so its place starts empty.
- **The tool wall** is aft to starboard. The tools are only looks.
- **The rinse counter** in the aft port corner has the pump, the cradle and the hose that work, in the current ship's looks.
- **Behind the rails** the wall is flat, and what's different from bay to bay is over them.

## The bridge

The bridge (`bridge_deck.gd`, #221), after [`v2_cockpit.jpg`](./design/jerry-rig-v2/img/v2_cockpit.jpg).

- **Two levels** (owner, 2026-12-30: the first shape was too flat, and the picture's has more levels, more angles and much bigger windows). The room's floor goes up to a heavy eight-sided frame at z −21.1. Fore of it four steps lead down into the pilots' pit, 0.6 m lower, so whoever stands behind sees out over the pilots' heads. For people the steps are a ramp. The [numbers](#the-bridges-nose) are in the layout.
- **The nose** is flat panes from hip height up to over the pilots' heads, in heavy ribs along every edge (`v2_nose_frame.gd`). `V2Room` builds what's solid of it from the layout, and the glass (`v2_window.gd`) is on the same panes.
- **The walls** are upright to y 5.5 and lean in from there, with big sheets, a band along the bend and a long lamp on each side.
- **Over the pilots** hang a yellow bar to hold, three small lamps, bundles of cable down the frame's corners and somebody's charm on a cord. The switch panel that hung there went after playtest 3.
- **The desk, its wings and the contract terminal** are the ship's own, with the same screens, controls and shapes as on today's ship, drawn by scripts of their own (`v2_console.gd`, `v2_desk_wing.gd`, `v2_flight_lever.gd`, `v2_docket_clip.gd`, `v2_contract_terminal.gd`). Today's ship looks as before.
- **Two padded seats** in the pit, one of them mended with tape, and a captain's chair on a low step behind the star projector. Nobody can sit yet: chairs are furniture.
- **In the middle** stands the projector (`ship_hologram.gd`): the ship itself as a slowly turning hologram, made from the hull's own mesh, over a brass lens (`hologram_beam.gd`) with a round rail. It goes out in an alarm. Nothing about it is sent.
- **The star chart's map** over the desk's port wing is a hologram too (`chart_projection.gd`): see-through planets with scan lines and a bright rim, thin lanes of light and the plotted course in warm yellow. The first ship uses the same map.
- **Crew desks** stand along both sides, two to port and two to starboard, each with two screens, a sloped top full of switches and a chair, turned so that whoever sits there looks out through the nose. The aft one to starboard is the contract terminal, which works as before. The screens on the others only look.
- **Aft** are the door to the mess, a bench, coats on hooks, a fire extinguisher, lockers and the gravity switch. The maintenance terminal is the aft desk to port.

`tools/ship_shots.sh --world=jerry_rig_v2 --views=bridge,bridge-pilot,bridge-map,bridge-desk,bridge-aft` shows it. It takes 1.2 to 2.3 ms to draw at 1600×900, slowest looking aft.

## The mess hall

The mess and rec hall (`mess_hall.gd`, with rounded shapes in `soft_parts.gd`, 4F, #226), after [`mess.jpg`](./design/jerry-rig-v2/img/mess.jpg). Everybody starts here.

- **To port** are the long rounded-corner table with its metal edge band and puffy vinyl benches under three low lamps, and one joined galley counter along both aft-port walls. Its brushed-steel worktops meet at a mitred corner notched cleanly round the hull rib, with cabinets underneath, a recessed sink and tap under the window, a four-burner stove with an oven door and a cooker hood, a splashback, and jars and hanging pans on shelves clear of the ribs and windows.
- **To starboard** rounded couches with armrests, puffy piped cushions, buttons, a sagging middle and a folded draped blanket stand on a thick fringed rug over smooth deck plates, round a rounded low table with a small ship of light over it, which turns slowly. By the aft wall are two rounded-profile arcade machines, `OUT OF ORDER`.
- **Two windows on each side** (`v2_side_window.gd`), in frames through the hull's thickness.
- **The outer walls lean in** over 2.6 m, so what covers them and the edges of the ceiling and the floor is cut to shape.
- **Slopes over the walls fore and aft** (`SLOPES` in the layout, 0.9 m, mitred to the leaning sides) meet all four corners cleanly in one line, covered by corner ribs from floor to ceiling.
- **Strings of small lamps** hang as somebody left them: from hooks at uneven places, some lower than others, crossing over the middle, and with bulbs that are askew, weak or gone. They hang 0.65 m under the ceiling at most, over everybody's head, and are soft: nobody bumps into them.
- **Every corner and wall has something of the crew's,** all solid, clear of the windows and only looks: a rounded 1950s fridge with chrome-free handles, a badge and notes beside the pantry door and the galley cupboard, a low coffee sideboard in the fore-port corner under the window, a bookcase with a radio flat against the fore wall clear of the starboard window, and Basil the plant (with its name wrapped around the drum) beside a jukebox.
- **Signs of life:** crew-sized mugs with handles, plates, bowls, a stew pot and bottles on a wooden tray on the table, bigger mugs on hooks on the fore wall, a game of cards, a bristle dartboard with twenty wedges, rings, wires, numbers, darts and holes, a board of pictures and notes, posters and a clock. What stands on the table collides, and what's on a wall is at most 12 cm deep.
- **New and solid,** within what was there: the couches' backs and armrests, the lamps over the table, the cooker hood, the sink tap, the low corner sideboard and the plates on the table.

**How long a view takes to draw,** at 1600×900, from `tools/ship_shots.sh --world=jerry_rig_v2 --perf`:

| View | Windows PC (RTX 3060), gray blocks | Finished |
| --- | --- | --- |
| `mess`, to the bridge's door | 1.02 ms | 1.80 ms |
| `mess-port`, the table and the galley | | 1.68 ms |
| `mess-starboard`, the couches | | 1.81 ms |
| `workshop`, from its aft end | | 1.79 ms |
| `spares`, the shelves | 1.01 ms | 1.55 ms |
| `rinse`, the counter with the pump | 1.00 ms | 1.49 ms |
| `tools`, the wall of tools | | 1.50 ms |
| **At most** | | **3 ms** |

The whole game, hosted at 1920×1080 on the same PC with no limit on its frame rate, before and after these two rooms:

| From | Before | After |
| --- | --- | --- |
| The mess hall, to the bridge | 527 fps | 363 fps |
| The mess hall, through the open door to the landing | 323 fps | 235 fps |
| The workshop, through the open door to the hold | 353 fps | 259 fps |
| The hold, through the open door to the workshop | 312 fps | 286 fps |
| The hold, from the crew deck | 234 fps | 234 fps |

## The engine room

The engine room and the observation deck (`engine_room_v2.gd`, `engine_machinery_v2.gd`, `observation_v2.gd`, #223), after [`v2_engine2.jpg`](./design/jerry-rig-v2/img/v2_engine2.jpg).

- **Multi-level floor, nowhere one flat rectangle:** around the gas column, five smooth-ramped steel staircases (walkable without jumping, `V2Layout.floor_at()`) step down `-0.32 m` into a sunken open-grating walkway spanning a wet, grimy pipe bilge (`y = -0.60 m`, well inside the hull) lit from below by glowing pink radial fuel conduits and flanged steam/coolant pipes. Aft of the hose rack, a wide ramped step climbs `+0.24 m` onto the central stern service bridge (inset with a grated stern pipe trench), flanked by `+0.34 m` raised steel beds under the lower drive bays. Every raised bed, pit wall and step riser is sealed with steel skirts and curbs.
- **Machinery to wind around:** twin finned vertical compressors, a steam-venting four-wheel valve manifold bank, an oil/gas separator drum, a fuel transfer pump skid with a slow-turning vertical eccentric shaft, a finned heat-exchanger condenser, a waist-high coolant manifold (keeping the sightline from the middle door to the recycler open), an aft-starboard alternator/generator with a slow-turning flywheel, a bypass valve tree, and mid-stern injector and aftercooler skids flanking the drives. Passages narrow to 0.86–1.22 m with multiple routes and no dead ends, leaving room for two at the recycler, every drive port and lever, the hose rack and the fuel cells, plus 1.5 m of clear flat wall beside the main deck's middle door for the tank rack. Fat overhead pipes cross the walkways (two slung low at `y = 1.98 m` to duck under, with hazard trim), paired with four beveled floor pipe crossings to step over without jumping, overhead cable looms and dangling iron chains.
- **Walls and recycler bay:** leaning at the foot and top, with big panels in the upright bays and heavy frames into the ceiling beams. All locker panels are gone: behind and beside the oxygen recycler on the starboard wall sit ribbed dark-metal scrubber casings, pleated air filter grilles, pressure gauges and flanged air-pipe manifold headers tying straight into the recycler's intake ducts (`oxygen_recycler_v2.tscn`). High-contrast cream framing, soft status markers and a warm bulkhead lamp keep the recycler easy to spot both from the main door and in a red alarm.
- **The gas column:** a heavy bilge sump pedestal from `y = -0.60` with bolted collars for seven glowing under-grate fuel conduits, pressure dials, a curved warning band, an iron cage round three fuel cells (`gas_tank_v2.gd`, swirling with `gas_glow.gdshader`), and a stepped double-cone brass and sand turbine cap up to the ceiling.
- **Catwalks:** open gratings go on from the observation deck round the gas column, 1.3 m wide, with an arm to a platform along each side wall. To starboard on its platform is a station with two screens, to port are gear cabinets. All edges have railings.
- **The stern wall and bigger, stranger drives (`engine_bay_v2.gd`):** each drive sits in a thick eight-sided housing flanking a central trunk with glowing windows and valved drive feeds. Fitted drives have wide bolted bell mouths, protruding iron bar intake cages, deep incandescent furnace throats behind spinning turbine blades, curled external feed pipes and thick umbilical hoses plugging into the stern wall — distinct silhouettes for `scrap`, `standard`, `efficient` and `heavy`. Empty bays show bolted octagonal blast covers with dangling cut wires and `NO UNIT` plates. All moving shafts, fans, glowing throats and venting steam (`engine_steam.gdshader`) cast no shadows.
- **Hose rack (`hose_rack_v2.gd`):** worn reels and hoses at `(0, 0, 20.6)` whose paths climb cleanly up the central stern ramp onto the `+0.24 m` drive deck without clipping any machinery.
- **Workbench:** in the fore corner to starboard, with a tool board over it.

`tools/ship_shots.sh --world=jerry_rig_v2 --views=engine,engine-stern,engine-deck,engine-walk,engine-station,observation` shows it. At 1600×900 on the Windows PC with all four drives fitted (`--engine-preset=fitted`), views draw in **2.13 to 2.78 ms** (under the 3 ms cap). `tools/engine_test.sh --world=jerry_rig_v2` (including all four bays on foot and in zero-g) and `tools/emergency_test.sh --world=jerry_rig_v2` check the engines and the recycler emergency aboard this ship.

## The gun rooms

Finished after [`gun.jpg`](./design/jerry-rig-v2/img/gun.jpg): [`gun_room.gd`](../scripts/ship/v2/gun_room.gd) dresses both, starboard as port's mirror image.

- **The opening** has a thick, bolted oxide ring round it, with a red lamp on each side and a grated plate on the floor in front. The [ball turret](#the-ball-turrets) sits in it, and its feed ports and beacon are on the ring.
- **Shells** stand in four tiers of racks at both ends of the outer wall and on the aft wall, and an olive box marked LIVE at each side of the turret feeds a belt into the ring. On the inner wall are the tally (SHOTS FIRED 0000) and ear covers on hooks.
- **Shape:** the rooms are eight-sided (slopes of 0.55 m in the layout), with two heavy frames that make the gun's end a bay of its own. The floor is level. The hoist's rail runs on the ceiling from the locker's door.
- **What's solid:** the racks, ammo boxes and belts each have a block in the scene. The way from the passage to the turret is 2.2 m wide between the boxes.

### The shell lockers

[`shell_locker.gd`](../scripts/ship/v2/shell_locker.gd). A narrow, eight-sided closet: LIVE SHELLS stand in a rack behind bars with padded edges, filling the fore wall. The slanted outer wall has the tally, a sling for carrying a shell, the barrel brush and a lamp. A hoist's hook runs under the ceiling.

## The cabins

The six crew cabins (`cabin.gd`, one script with a table of what differs), after `cab_moss.jpg`, `cab_burp.jpg`, `cab_dot.jpg`, `cab_fern.jpg`, `cab_ink.jpg` and `cab_tick.jpg`. Cabin 1 to 6 follow that order.

- **One shape, all in sight from the door.** The eight sides are in the ends and the ceiling: slopes at the floor and ceiling and shallow ribs flat on the walls. No frame stands in the room. A bunk in an alcove with shallow side housings under an eight-sided window with the sky outside, a tall numbered locker at the far end of the gallery wall, out of the way of the view from the door, a fold-down desk, a shelf nook, a coat on hooks, a rug. Starboard cabins are mirrored; signs are not. The middle, about 2.5 × 2.5 m, is clear.
- **A corner to sit** by the window at the door end: a padded chair in the cabin's color, a small round table with a cup and something of theirs, and a lamp on the wall.
- **One thing each,** big (drawn an eighth bigger than before), with an accent color and light of its own: plants (1), a tub with a brass tap (2), rocks and a punching bag (3), an aquarium (4), a record player with a brass horn (5), a honeycomb wall (6).
- **Light:** a warm ceiling lamp, about a third brighter than before, and small ones by the bunk, the belongings and the chair. The colored glow stays near what glows.
- **The empty wall** is at the door end: a calm padded panel in a brass frame with hooks, kept free for decorations bought later. The `DecorWall` node in each scene marks it.

### The washroom

The washroom (`washroom.gd`).

- **Tiles** to shoulder height, stained and mismatched, old teal enamel above, a tiled floor with a drain, pipes along the ceiling.
- **The shower** has a raised tray, a half-drawn curtain, a brass head and a rule: two minutes.
- **The toilet** is for when there's no gravity, with thigh straps, a handle and HOLD ON.
- **A basin** with a dull steel plate for a mirror, towels, a locked medicine box and a duck.

## The stores

Seven store rooms — six on the main deck (`parts`, `tools`, `air`, `filters`, `gas`, `cables`) and one on the crew deck (`pantry`) — share open four-tier steel racks with worn oxide or umber edge bands, angled ceiling slopes with gauges and vents, stepped structural ribs, overhead pipes and thick doorway sills, after [`store.jpg`](./design/jerry-rig-v2/img/store.jpg). Shared shapes live in `store_parts.gd` and common room framing in `store_base.gd`. Everything decorative is built strictly inside its `GrayBlock` or within 12 cm of a wall, and lookalike reserve items (air bottles, cartridges, spare gas cells) sit behind straps, iron retaining bars or padlocked wire cages so nobody mistakes them for items they can take.

- **Parts** (`store_parts_room.gd`): bins, tins and coils along the hull, and a spare fan in a bolted ring.
- **Tools** (`store_tools.gd`): a bench with a vise and a grinder, a tool board, a drill press and a rack of prybars.
- **Air** (`store_air.gd`): the four working air tanks in [racks](#the-tank-racks) on their shelf (top y 0.9), under one plate, `AIR TANKS`. A tank stands in a floor rack aft of the door. Reserve bottles behind bars. On the aft wall the filling station (`fill_station.tscn`): under the plate `FILL` is an open niche with a cradle for one air tank and, beside it, a red valve wheel. Over the wheel are a lamp and a gauge that follows the tank. The lamp is amber while it fills, green when the tank is full, red while the oxygen recycler is down and dark otherwise. The hose is on the tank while there's one in the cradle. The other half is only looks, and shut: a capped cradle and three dead gauges behind a padlocked guard, with no wheels on their stems. That half is solid, and the niche is open so that hands and tanks get in.
- **Filters** (`store_filters.gd`): clean cartridges on the outer wall, glowing softly, and a crooked pile of spent ones: `SPENT - DO NOT BREATHE`, `RINSE ME :(`.
- **Gas hoses** (`store_gas.gd`): three spare fuel cells in a locked cage, hose drums and a windlass. It gave the aft half of its length to [the stabilizer room](#the-stabilizer-room).
- **Pantry** (`store_pantry.gd`): sacks, jars and ration boxes, nets of odd fruit and a cold box. Warmer and cleaner than the others.
- **Cables** (`store_cables.gd`): drums on an axle, six heavy looms on hooks and, over the big drums, the `LINE FRAME` (`StoreParts.line_frame()`): eight numbered sources on the left, eight numbered places on the right and four straight cords between them that don't cross. It keeps to the part of the wall that the side shelf and the rack's top lip don't hide from the door. Only looks.

## The stabilizer room

`stabilizer` (x 5.65 to 9.1, z 6.2 to 10.55) is the aft half of what was the gas hose store, with its own door off the starboard passage, opened by hand. When gravity fails someone has to get to the machine, and a room with a door on the loop is a clear place to go to from either way round. It's [`stabilizer_room.gd`](../scripts/ship/v2/stabilizer_room.gd), and it follows the rings in [`v2_hold.jpg`](./design/jerry-rig-v2/img/v2_hold.jpg).

- **The shape** is eight-sided, with slopes along all four walls under the ceiling and two heavy frames across.
- **The machine** ([`gravity_stabilizer_v2.gd`](../scripts/ship/v2/gravity_stabilizer_v2.gd)) is 2 m across: three nested rings round a glowing core in a cage, inside an eight-sided frame with beads of light, on a stepped plinth and hung from a mount in the ceiling. Thick cables run along the floor and pipes overhead into boxes on the walls. It's a new look of `GravityStabilizer`, so it spins, slows, jerks, wobbles and flickers as today's does, and decides nothing. Three gauges with lamps toward the door show grease, alignment and coil, and the better model adds two canisters.
- **The way round** is over 1 m wide on the door's side and fore and aft. The machine stands close to the outer wall, and one solid cylinder from floor to ceiling keeps anyone drifting out of the rings.
- **The later controls** (grease pump, hand wheel and coil, #45) have a marked plate with three capped flanges on the fore wall, over the rail. Nothing on it works yet.
- **In an alarm** the warm lamps dim and a red one comes on. The core goes on glowing while the machine runs.

Pictures: `tools/ship_shots.sh --world=jerry_rig_v2 --views=stabilizer,stabilizer-fore,store-gas`, each about 2 ms a view at 1600×900 on the Windows PC.

## The other passages

### The starboard passage

The main deck's starboard passage (`starboard_passage.gd`), sister to the port passage (`port_passage.gd`) after [`pass.jpg`](./design/jerry-rig-v2/img/pass.jpg).

- **Same eight-sided bones, mirrored to starboard:** eleven 8 cm ribs clear of the doors and the terminal, low corner slopes along both walls, an upper slope over the inner wall (with the hold's door sign on it) and three pipes (`oxide`, `sand`, `ash`) in the outer upper corner. The inner wall stays flat behind the grab rail.
- **Its own colors and crew spots:** warmer `putty`, `umber` and `oxide` plates with calm steel, moulded and olive bays. Between the workshop and the gun room hangs a cork `NOTICES` board with crew notes; halfway down, an open `LIVE - MENDING` junction box with spliced taped cables sits beside a leaky overhead pipe wrapped in a brass clamp and rag, dripping into a worn ochre bucket tucked into a flat alcove (solid `DripBucket` block, leaving 1.4 m clear).
- **The maintenance terminal** stands aft against the outer wall, under a small amber lamp and `LOG FAULTS`.
- **Light:** five warm amber ceiling trays burn (three shadow lights, two fill lights) and two are dead, with three red alarm lights for emergencies.

### The fore and aft passages

The main deck's two cross-passages (`cross_passage.gd`), 11 m wide and 1.9 m deep, linking the port and starboard sides at the bow and the stern.

- **Eight-sided bays, not one flat box:** heavy stepped gun-gray frames across the passages divide them into short octagonal segments centered on the doors, with low corner slopes, an inner upper slope (and flat band behind the inner wall's grab rail), and three overhead pipes along the outer corner ending in flanged end-wall boxes.
- **Wayfinding:** lit `door_sign()`s over the doors (with the aft hold sign on its upper slope) and six direction boards. In the fore passage one on each end wall (`Port gun`, `Air`, `Engine room`, and the same to starboard) and one at each end of the fore wall, for whoever comes up a side passage (`Suits`, `Workshop`, the other gun room). In the aft passage two on the hold's wall, for whoever comes out of the engine room (`Filters`, `Port gun`, `Suits` to port, `Stabilizer`, `Stbd gun`, `Suits` to starboard). The aft passage's ends and aft wall are taken by doors. On the crew deck the landing has one at each end of its fore wall, for whoever comes forward along a gallery (`Mess`, `Washroom` to port, `Mess`, `Fore ladder` to starboard). Where the galleries meet the aft gallery, no wall faces whoever arrives, and the doors there have their signs.
- **Fore passage:** centered on the suit room and workshop crossing with a flat bordered steel deck plate, an `AIRLOCK LOG` terminal to port, and a framed `MAIN DECK MAP` loop schematic on the fore wall.
- **Aft passage:** warmer, darker and grimy toward the engine room (`umber`, `alloy`, `oxide`), with a grated floor, an `ENGINE LOG` terminal, and thick flanged pipes punching through the engine bulkhead into a brass `ENGINE FEED` crossover manifold with twin pressure gauges, a warm amber warning lamp and a red shutoff valve wheel.
- **Light:** three warm ceiling trays in each passage (two shadow lights, one center fill light), shifting deeper amber in the aft passage, plus a red alarm light each.

### The landing

The crew-deck landing (`landing_v2.gd`), where the fore ladder comes up between the mess and the hold, open to the hold along its aft railing.

- **Lookout shape:** a solid 0.90 m upper slope (`ForeSlope`) along the fore wall with four heavy frames running up the wall, across the slope and over the ceiling to the hold's edge beam, matching `crew_aft` and the galleries. Both `MESS AND REC HALL` door signs sit on the fore slope; `WASHROOM` sits over the starboard door.
- **The lookout wall:** centered on the maintenance terminal under a brass-bezel `SHIP TIME` bulkhead clock. To port stands a red `FIRE POINT` (solid `FirePoint` block) with a break-glass call box and a bracket (`fire_bracket.tscn`) that holds the ship's one [fire extinguisher](#the-items) and fills it up. The lamp on the bracket is green when it's full, amber while it fills and red when the bracket is empty. The call box is only looks. To starboard sits a tufted vinyl lookout bench (solid `Bench` block) with a padded wall bolster under a framed `DECK PLAN` cutaway map with a glowing `you are here` indicator.
- **Fore ladder opening:** the deck is grated across the hold overlook and cut cleanly around the fore ladder hole, trimmed with a steel coaming, hazard stripes, flat wall plates behind the uprights and an enamel `FORE LADDER` plaque centered above it.
- **Light:** two warm ceiling trays (one dead tray in the middle), a warm fill light from the hold side, and a red alarm light.

### The system rooms

`breakers_port` (`breaker_closet.gd`) stays the ship's one breaker room. The other three small technical rooms were rebuilt from scratch so a player tells them apart at a glance by shape, light and machinery. Nothing inside offers an interaction yet (controls sit behind glass, guards or bolted covers); each keeps one clear `RepairSpot` (`Marker3D`, about 0.6 × 0.6 m at 1.2 m height with clear floor in front) for a later repair game, one upright grab rail beside its door, and moving or blinking parts that run locally in `_process()`/shaders with shadows off and stop still in an alarm.

- **Comms (`comms`, `comms_room.gd`):** the radio room off the suit room (2.0 × 1.9 m, narrow at the outer hull), in warm amber light. Everything mounts on the walls so two players can turn round: stacked receiver racks with backlit tuning scales, guarded knobs and analog meters along the angled starboard wall over a slim padded operator's ledge, a big round cathode-ray oscilloscope with a live green carrier trace, a hand microphone on a cradle, a heavy coaxial `ANTENNA FEED` trunk with ceramic standoffs rising through a bolted ceiling collar, a fore-wall `PATCH PANEL` that's a map of the ship (twelve rooms where they are, the bow on top and the crew deck over the main deck, then RADIO, CH. A, ALL and MUSIC, with letters 29 mm high to be read from 1 m) and isn't in use yet, so its lamps are dark, its sockets covered and its three cords parked on their reels, a headset on a hook, and a bolted transceiver service hatch (`RepairSpot`) on the aft wall.
- **Computer (`computer`, `computer_room.gd`):** the ship's mainframe room off the starboard passage (3.15 × 2.4 m), in cool pale light — the only tidy room aboard. Along the starboard wall stand three tall cabinets: two glazed tape drives with four slowly turning magnetic tape reels flanking one warm-lit open `CORE BAY` (`RepairSpot`) with pulled-out circuit boards and a gooseneck work lamp. The fore wall carries a recessed smoked-glass `MAINFRAME` lamp matrix blinking in calm binary and shift patterns, the aft wall holds an operator console with a tube screen, guarded keys, a round padded stool and a high shelf of spare tape spools and punched-card trays, and slotted cooling channels run along the floor.
- **Coolant (`coolant`, `coolant_room.gd`):** the heat-dump plant off the aft passage right against the engine room bulkhead (3.15 × 1.9 m), dim in teal and frost. Against the outer wall stand two fat vertical pressure tanks with vertical sight glasses flanking a bolted octagonal window of glowing swirling coolant; along the aft wall sit a centrifugal pump with a spinning spoked cast-iron flywheel, a ribbed heat exchanger and thick lagged pipes with locked hand wheels running into the engine bulkhead; on the fore wall sit a four-gauge `MANIFOLD` and a frosted filter service hatch (`RepairSpot`); a recessed drain grate lies in the damp floor under frost collars and slow condensation drips.

Pictures of all of them: `tools/ship_shots.sh --world=jerry_rig_v2 --views=gun,shells,gun-starboard,shells-starboard,cabin-1,cabin-2,cabin-3,cabin-4,cabin-5,cabin-6,wash,shower,starboard,starboard-mending,cross-fore,cross-aft,landing,landing-wall,comms,computer,coolant,store-parts,store-tools,store-air,store-filters,store-gas,store-pantry,store-cables`. A view takes 1.2 to 2.2 ms to draw at 1600×900 on the Windows PC, with at most 3 ms allowed.

## Windows

Every window is clear glass (a faint tint, a little dirt at the rim, a soft reflection), and behind it is the real outside. Nothing is painted on a pane, and players, items, hands and the hook stop at the glass.

- **The sky** (`v2_sky.gd`) is one for the whole ship, on the outside's layer, and goes with the camera. It follows `ShipState` on each peer as the first ship's window does, with the same comfort limits, and nothing is sent. The ship flies toward the bow, so on the way the stars spread from a point ahead, pass the sides going aft and close in behind. The planet is ahead to starboard. It slides aft out of sight on leaving and grows where it was on arriving.
- **Frames** (`v2_window_frames.gd`): each side window has one eight-sided frame through the hull's thickness, the same from both sides, with a rubber gasket at the glass. The hull's skin is cut open where it comes out (it stays solid there for rays), and has a collar on a plate of its own round the hole.
- **What's drawn:** to `V2View` a window is a way out into space, and from space a way into its room. So a gun blister or a turret shows the rooms behind the windows it can see, and whoever is in them. From outside, rooms show through windows that are in view and within 55 m, and further off a warm pane stands in. The hull and the sky aren't drawn while no window is in view. For a camera outside the hull, items' state labels are hidden too, because they draw through walls.

## The cargo lift

A platform 3.2 × 3.2 m in the aft half of the hold, the layout's `lift`, that goes 6.35 m down through the belly to the loading bay (`scripts/ship/v2/cargo_lift.gd`, #233).

- **Buttons:** on a post at the platform's port side, on a post beside it in the hold, and in the bay. Each sends it to the other end. It takes about 9.5 s, at 1 m/s at most, and eases at both ends.
- **While it isn't up** a striped barrier 1.1 m high rises round the hole, the belly doors open, and a red lamp turns on each button post while it moves. People and loose things on it ride along.
- **It never crushes.** If someone or something is under it on the way down, or across its edge near the floor, it goes back. If that happens again on the way back, it stops, and a button sends it on the way it was going.
- **Only parked or docked.** On the way, and before docking, the buttons say why not. The ship can't leave while the lift isn't up, or while a player, the docket or the customer's cargo is in the bay: the lever says which. Other things left there stay.
- **The loading bay** (`scenes/ship/v2/loading_bay.tscn`) is a closed gray room 12 × 12 × 5 m that stands in for wherever the ship is. It isn't a room of the ship, and people breathe there. Whoever blacks out down there wakes in the mess.
- **The customer's crate** starts there when the job is taken (#275), on a marked place in plain sight of the platform. The ship doesn't leave until it's up. It can be carried or stood on the platform, or floated up the open shaft without gravity, by one player alone. Then it may stand anywhere aboard. Giving the job up takes it away wherever it is.
- **Nobody gets stuck by it.** A button says when something is in the lift's way. If it's a loose thing down there and nobody is near enough to move it, because whoever left it has quit or blacked out, say, the next press sets it aside, beside the pit, and the lift goes. So does anything that got through the bay's walls. The crate can be reached from everywhere it fits. On the way, one that gets out of the ship comes back to the hold.
- **Saves** keep whether the crate is in the bay or aboard, not the exact place: it comes back on its marked place in either. One from before it waited in the bay has it aboard.

`tools/lift_test.sh` rides it with a host, a client and a late joiner.

## The hull

The outside is built in code by `scripts/ship/v2/v2_hull.gd`, in `scenes/ship/jerry_rig_v2_exterior.tscn`, from the layout's `hull` stations, its nose and the rooms' windows. After [`v2hero.jpg`](./design/jerry-rig-v2/img/v2hero.jpg) and the other outside pictures:

- **Separate 3D armor plates over a closed skin,** following `skin_x()` and `_skin_y()` in staggered rows 1 to 2.5 m long across the sides, roof, bow chin and belly. Plates have varied heights (1.5 to 3.8 cm), varied seam widths, subtle tone variation, deliberate gray repair clusters and a few teal plates, and are trimmed tightly round the windows, ribs, gun pods, airlock, humps, roof radiators and belly doors. The skin underneath stays sealed and is what collides; plates and fittings don't collide. Its shader (`v2_hull_paint.gdshader`) adds edge wear, metallic chips along plate borders, rust streaks down from seams and vents, stern exhaust soot, the two slanted bow stripes and the painted name.
- **Fittings and roof work:** four heavy stepped frames with double rows of rivets round the hull, louvred roof radiator bays with hazard borders, rows of slatted vents, bolted hatches with recessed handles, pairs of small round ports, yellow roof rails, side grab bars, navigation lamps, twin manoeuvring thruster pods, dark rounded-end side housings with louvres, smooth three-pipe runs in clamp brackets above the name, and twin landing skids with a ventral keel spine under the belly.
- **The nose** is one shape. The skin carries on forward from the hull's foremost frame as a brow with a rolled lip over the glass, a sloped coaming turns it in below the sill into the chin, and each rib between the panes is one beam seen from both sides: its inner part lit by the bridge, its outer part in the hull's paint.
- **Gun pods:** smooth 32-sided teardrop pods on both sides, with a flashing strip where each meets the side, each open round a bolted accent ring, with a dark well behind it that [the ball turret](#the-ball-turrets) rides out of.
- **Dish, antennas and fins:** a tilted 32-sided parabolic dish with a three-leg tripod and feed horn on the fore hump, twin cross-piece aerial masts with red beacons on the aft hump, and swept stern fins with longitudinal ribs, an accent leading/tip edge and port-red / starboard-green tip lamps.
- **Nozzles and plumes (`v2_stern_nozzle.gd`):** four 36-sided smooth cowls round 36-sided metallic exhaust bells with 24 external cooling ribs, reinforcing hoops and a dark soot-stained throat that glows in the drive's own color when running, with long soft exhaust plumes, redder at the edge and nearly white inside. Empty bays show shuttered caps. Each nozzle syncs with `EngineView`'s state on load and on every change.
- **The airlock's round door** is on the port side, each of the rooms' `windows` has a bolted eight-sided collar on a plate of its own, with a warm lit pane in it only when seen from far off, and `JERRY-RIG` is painted across the lower side plates.
- **The belly doors** under the hold are two leaves in a striped, hinged hatch surround. [The cargo lift](#the-cargo-lift) opens them with `show_open(0..1)`, which draws them and moves what's solid with them. A skirt past each end keeps anything from getting by.
- **The paint is data.** Bone and oxide is `BONE_AND_OXIDE`, a color for each part, and `repaint()` takes others. Yellow is kept strictly to the roof rails, the airlock ring and hazard strips.
- **Paint is for sale** in the shop, to a ship that has a `HullPaint` (only this one). Each paint is a `ShopItem` of kind `paint` in `assets/shop/`. A bought paint stays the crew's, and going back to one is free wherever the ship is parked. Rails, the airlock ring and hazard marks keep their color in every paint.

| Paint | Price | Sold at |
|---|---|---|
| Bone and oxide | what the ship starts with | |
| Brown primer | 150 cr | depot, yard |
| Olive and bone | 200 cr | depot, yard |
| Slate and brass | 200 cr | depot, yard |
| Deep water | 250 cr | yard |
| Night haul | 300 cr | yard |

Slate has tarnished brass where the concept picture has yellow, because yellow is for rails. `tools/ship_shots.sh --world=jerry_rig_v2 --views=out-hero --paint=ID` shows one.
- **Light, space and outside culling:** a warm shadow-casting sun from bow-port-above and a weak cool rim fill light only visual layer 2 (`EXTERIOR_LAYER`), where [the sky](#windows) is too. While the camera is outside the ship, `v2_hull.gd` hides the cargo lift's below-hull bay and guide posts while the belly doors are shut. `ExteriorView` frames the hero angle for the menu.

**How long a view takes to draw,** at 1600×900 with all four engines fitted (`tools/ship_shots.sh --world=jerry_rig_v2 --stage=fitted --perf --views=out-hero,out-stern`, Windows PC RTX 3060, at most 3 ms): `out-hero` 1.14 ms, `out-stern` 1.08 ms (~0.38 s hull build time at startup).

`tools/v2_test_rooms.gd -- --hull` checks that it's in no room, that every line from outside to a place in a room meets it, and that the doors open and shut.

## Where this differs from the pictures

The pictures were drawn by eye. Measured against each other and the hull, some things had to move:

| What | Change | Why |
| --- | --- | --- |
| Engine room | 1 m shorter and 1 m lower, floor narrower | Its stern corners and its ceiling reached out of the hull |
| The hull's nose | Fore of z −21.1, everything over y 3.75 is glass in flat panes instead of a band of windows, over a low chin, with a heavy frame where the hull goes on. See [The hull](#the-hull) | The bridge's bigger windows and lower pit (owner, 2026-12-30) |
| Suit room and airlock | One room across the bow, as wide as two in the picture | The airlock on its own was cramped, and suiting up and bringing things in belong together (owner, 2026-12-29) |
| Parts and tool stores, shell lockers | Outer walls follow the hull | They reached out of it |
| Pit | None: a cargo lift's place instead, flush with the floor, and the stabilizer has [a room of its own](#the-stabilizer-room) | The owner wants a big way in for cargo there (2026-12-29) |
| Hold's crane | A bridge on two runways along the hold instead of one beam across, sand and red instead of yellow, with its hook drawn up | One beam across couldn't reach anything, and one along the hold could only go back and forth (owner, 2026-12-29). Yellow is for what people can hold, and a hook hanging down is in the way of whoever drifts across |
| Hold's ladder | In the aft starboard corner instead of halfway along the side | It goes up to the gap in the railing there |
| Hold's doors | One on each side instead of two | The layout has one, 2.6 m wide |
| Fore ladder | In the port passage and up to the landing | The pantry's door opened onto it, so the pantry opens into the mess instead |
| Stern ladder | From the engine room to the observation deck | In the aft passage it blocked the cable store |
| Doorways between the mess and the landing | Closer to the middle | The same |

Inside, the ship is about 48 m long, from the bridge's fore end to the stern wall. Today's is 26 m. At 5 m/s that's 9 to 10 seconds.
