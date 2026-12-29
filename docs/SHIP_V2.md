# Jerry-Rig v2: the layout

Status: chosen on 2026-12-29. Both decks stand in the game as plain gray blocks, as a second ship: `godot --path . -- --host --world=jerry_rig_v2`. Only the two gravity switches work aboard. The plan is [V2 in PLAN.md](./PLAN.md#v2-the-new-jerry-rig). The ship in the game today is in [SHIP.md](./SHIP.md).

The pictures are on the [Jerry-Rig v2 page](https://claude.ai/artifact/Ehf7UJHF5HQpbgxG69Xkkp), with a pinned copy in [design/jerry-rig-v2/](./design/jerry-rig-v2/README.md). **Where a picture and this page differ, this page wins:** the pictures were made first, and [some of their rooms didn't fit](#where-this-differs-from-the-pictures).

![Plans of both decks, bow to the left and port at the bottom](./design/jerry-rig-v2/decks.svg)

Orange is a doorway, yellow a ladder, blue a maintenance terminal, green a start point and lilac the pit. The pale shape is the hull at chest height.

## What is settled

- **Settled:** which rooms there are, which deck they're on, what is next to what, the two loops, and the shape of the hull.
- **Placeholder:** every number. Playtest 1 is there to change them. Change them in [`layout.py`](./design/jerry-rig-v2/layout.py), run it, and say why in the PR. The game builds the walls, doorways, openings and railings from the same numbers, so they follow by themselves. The furniture is placed by hand in each room's scene.

## Rules

- **Two loops.** Each deck has a passage all the way round the hold. Whatever blocks one side, the other still gets you there. Nothing may close a loop for good.
- **Work below, life above.** The main deck has the machines, the crew deck the people.
- **Orange means a way through, yellow means something to hold.** Nothing else is orange or yellow.
- **Port and starboard mirror each other** in the gun rooms, the shell lockers, the fore stores and the cabins, so reloading and finding your way work the same on both sides.
- **No doorway opens onto a ladder's hole or within a meter of the pit.** The script checks it.
- **Six cabins, all the same,** so nobody gets a worse one. Those nobody lives in are locked, with a dark window and a VACANT sign. For playtest 1 they're all open.

## Measurements

Coordinates are the game's, in meters: x port is negative, z bow is negative, y is up. The main deck's floor is y 0 with its ceiling at 3, and the crew deck's is y 3.5 with its ceiling at 6.5. Walls are 0.3 thick, and an outline runs along their middle. The hold and the engine room go from y 0 to 6.5.

The outer walls aren't straight all the way, because the hull is round:

- On the crew deck, outer walls lean in from y 5.6, by 0.9 m at the ceiling. In a cabin that's a sloped ceiling over the bunk.
- In the engine room the side walls lean in below y 1.4, so its floor is 1.4 m narrower on each side.

<!-- layout:start -->

### Main deck

| Room | Outline (x, z) | Clear size | Notes |
| --- | --- | --- | --- |
| Suit room (`suit`) | (-2, -19.5) · (-2, -14.25) · (3.05, -14.25) · (3.05, -18.6) · (2.4, -19.5) | 4.75 × 4.95 at most | Hooks for six along the starboard wall. |
| Airlock (`airlock`) | (-2, -17.2) · (-3.8, -17.2) · (-4.5, -14.8) · (-2, -14.8) | 2.20 × 2.10 at most | The round outer door is in the hull at z -16. Shut for now. |
| Breakers, bow (`breakers_bow`) | (3.05, -16.3) · (4.2, -16.3) · (5.1, -14.25) · (3.05, -14.25) | 1.75 × 1.75 at most |  |
| Fore passage (`fore`) | x -5.15 to 5.15, z -14.25 to -12.05 | 10.00 × 1.90 | Part of the loop. |
| Port passage (`port`) | x -5.15 to -3.15, z -12.05 to 9.05 | 1.70 × 20.80 | Part of the loop. |
| Starboard passage (`starboard`) | x 3.15 to 5.15, z -12.05 to 9.05 | 1.70 × 20.80 | Part of the loop. |
| Aft passage (`aft`) | x -5.15 to 5.15, z 9.05 to 11.25 | 10.00 × 1.90 | Part of the loop. |
| Workshop (`workshop`) | x -3.15 to 3.15, z -12.05 to -5.35 | 6.00 × 6.40 | Bench in the middle, spares on the fore wall, rinse pump aft to port. |
| Hold (`hold`) | x -3.15 to 3.15, z -5.35 to 9.05 | 6.00 × 14.10 | Two decks tall. Cargo in the fore half, the pit in the aft half. |
| Parts store (`parts`) | (-5.15, -12.05) · (-6.3, -12.05) · (-7.4, -8.75) · (-5.15, -8.75) | 1.95 × 3.00 at most | Narrow at its fore end, where the hull closes in. |
| Tool store (`tools`) | (5.15, -12.05) · (6.3, -12.05) · (7.4, -8.75) · (5.15, -8.75) | 1.95 × 3.00 at most | Mirror of the parts store. |
| Shell locker, port (`shells_port`) | (-5.15, -8.75) · (-7.4, -8.75) · (-7.8, -6.75) · (-5.15, -6.75) | 2.35 × 1.70 at most | Opens into the gun room only. |
| Shell locker, starboard (`shells_starboard`) | (5.15, -8.75) · (7.4, -8.75) · (7.8, -6.75) · (5.15, -6.75) | 2.35 × 1.70 at most | Mirror. |
| Port gun (`gun_port`) | x -8.1 to -5.15, z -6.75 to 0.25 | 2.65 × 6.70 | The gunner sits in the blister, see below. |
| Starboard gun (`gun_starboard`) | x 5.15 to 8.1, z -6.75 to 0.25 | 2.65 × 6.70 | Mirror. |
| Breakers, port (`breakers_port`) | x -8.1 to -5.15, z 0.25 to 2.65 | 2.65 × 2.10 |  |
| Breakers, starboard (`breakers_starboard`) | x 5.15 to 8.1, z 0.25 to 2.65 | 2.65 × 2.10 |  |
| Air store (`air`) | x -8.1 to -5.15, z 2.65 to 5.85 | 2.65 × 2.90 | Air tanks. |
| Filter store (`filters`) | x -8.1 to -5.15, z 5.85 to 9.05 | 2.65 × 2.90 | Recycler cartridges. |
| Gas hose store (`gas`) | x 5.15 to 8.1, z 2.65 to 9.05 | 2.65 × 6.10 | Hoses and spare gas cells. |
| Engine room (`engine`) | x -6.25 to 6.25, z 11.25 to 20.35 | 12.20 × 8.80 | Two decks tall. Gas column at z 15.2, four drive bays in the stern wall. |

### Crew deck

| Room | Outline (x, z) | Clear size | Notes |
| --- | --- | --- | --- |
| Bridge (`bridge`) | (-2.35, -21.6) · (-3.25, -20) · (-4.3, -18) · (-5.15, -16) · (-5.95, -14.25) · (5.95, -14.25) · (5.15, -16) · (4.3, -18) · (3.25, -20) · (2.35, -21.6) | 11.60 × 7.05 at most | Glass nose. The ceiling slopes from y 6.5 at z -17.6 to y 5.1 at the fore end, over the desk. |
| Mess and rec hall (`mess`) | (-5.95, -14.25) · (-7.1, -12) · (-7.85, -10) · (-8.4, -7.75) · (8.4, -7.75) · (7.85, -10) · (7.1, -12) · (5.95, -14.25) | 16.50 × 6.20 at most | Table and galley to port, couches and arcade machines to starboard. |
| Landing (`landing`) | x -5.15 to 5.15, z -7.75 to -5.35 | 10.00 × 2.10 | Part of the loop. |
| Pantry (`pantry`) | x -8.5 to -5.15, z -7.75 to -5.35 | 3.05 × 2.10 | The food store. Opens into the mess, behind the galley. |
| Washroom (`wash`) | x 5.15 to 8.5, z -7.75 to -5.35 | 3.05 × 2.10 |  |
| Port gallery (`gallery_port`) | x -5.15 to -3.15, z -5.35 to 9.05 | 1.70 × 14.10 | Part of the loop. Open to the hold, with a railing. |
| Starboard gallery (`gallery_starboard`) | x 3.15 to 5.15, z -5.35 to 9.05 | 1.70 × 14.10 | Part of the loop. Open to the hold, with a railing. |
| Cabin 1 (`cabin_1`) | x -8.95 to -5.15, z -5.35 to -0.55 | 3.50 × 4.50 | Over the port gun. |
| Cabin 2 (`cabin_2`) | x -8.95 to -5.15, z -0.55 to 4.25 | 3.50 × 4.50 |  |
| Cabin 3 (`cabin_3`) | x -8.95 to -5.15, z 4.25 to 9.05 | 3.50 × 4.50 |  |
| Cabin 4 (`cabin_4`) | x 5.15 to 8.95, z -5.35 to -0.55 | 3.50 × 4.50 | Over the starboard gun. |
| Cabin 5 (`cabin_5`) | x 5.15 to 8.95, z -0.55 to 4.25 | 3.50 × 4.50 |  |
| Cabin 6 (`cabin_6`) | x 5.15 to 8.95, z 4.25 to 9.05 | 3.50 × 4.50 |  |
| Crew deck aft passage (`crew_aft`) | x -5.15 to 5.15, z 9.05 to 11.25 | 10.00 × 1.90 | Part of the loop. Its fore edge is a railing over the hold. |
| Cable store (`cables`) | x -8.5 to -5.15, z 9.05 to 11.25 | 3.05 × 1.90 |  |
| Breakers, crew deck (`breakers_crew`) | x 5.15 to 8.5, z 9.05 to 11.25 | 3.05 × 1.90 | Today's electrical room, moved. |
| Observation deck (`observation`) | x -6.25 to 6.25, z 11.25 to 13.9 | 12.20 × 2.35 | A balcony over the engine room, with a railing at its aft edge. |

### Doorways

The middle of the opening on the wall's line, and its clear size. The 3 m high ones are where passages meet, with no frame.

| Between | x | z | Width | Height |
| --- | --- | --- | --- | --- |
| Suit room and fore passage | 0 | -14.25 | 1.5 | 2.2 |
| Suit room and airlock | -2 | -16 | 1.6 | 2.2 |
| Suit room and breakers, bow | 3.05 | -15.2 | 1 | 2.2 |
| Fore passage and workshop | 0 | -12.05 | 1.5 | 2.2 |
| Fore passage and port passage | -4.15 | -12.05 | 1.7 | 3 |
| Fore passage and starboard passage | 4.15 | -12.05 | 1.7 | 3 |
| Aft passage and port passage | -4.15 | 9.05 | 1.7 | 3 |
| Aft passage and starboard passage | 4.15 | 9.05 | 1.7 | 3 |
| Workshop and port passage | -3.15 | -8.9 | 1.6 | 2.2 |
| Workshop and starboard passage | 3.15 | -8.9 | 1.6 | 2.2 |
| Workshop and hold | 0 | -5.35 | 2 | 2.2 |
| Hold and port passage | -3.15 | 1.6 | 2.6 | 2.5 |
| Hold and starboard passage | 3.15 | 1.6 | 2.6 | 2.5 |
| Hold and aft passage | 0 | 9.05 | 2.6 | 2.5 |
| Port passage and parts store | -5.15 | -9.6 | 1.1 | 2.2 |
| Starboard passage and tool store | 5.15 | -9.6 | 1.1 | 2.2 |
| Port passage and port gun | -5.15 | -3.3 | 1.6 | 2.2 |
| Starboard passage and starboard gun | 5.15 | -3.3 | 1.6 | 2.2 |
| Port gun and shell locker, port | -6.35 | -6.75 | 1.1 | 2.2 |
| Starboard gun and shell locker, starboard | 6.35 | -6.75 | 1.1 | 2.2 |
| Port passage and breakers, port | -5.15 | 1.45 | 1 | 2.2 |
| Starboard passage and breakers, starboard | 5.15 | 1.45 | 1 | 2.2 |
| Port passage and air store | -5.15 | 4.25 | 1.1 | 2.2 |
| Port passage and filter store | -5.15 | 7.45 | 1.1 | 2.2 |
| Starboard passage and gas hose store | 5.15 | 4.6 | 1.4 | 2.2 |
| Aft passage and engine room | -3.2 | 11.25 | 1.4 | 2.2 |
| Aft passage and engine room | 0 | 11.25 | 1.8 | 2.2 |
| Aft passage and engine room | 3.2 | 11.25 | 1.4 | 2.2 |
| Bridge and mess and rec hall | 0 | -14.25 | 1.6 | 2.2 |
| Mess and rec hall and landing | -2.4 | -7.75 | 1.5 | 2.2 |
| Mess and rec hall and landing | 2.4 | -7.75 | 1.5 | 2.2 |
| Mess and rec hall and pantry | -6.4 | -7.75 | 1 | 2.2 |
| Landing and washroom | 5.15 | -6.55 | 1 | 2.2 |
| Landing and port gallery | -4.15 | -5.35 | 1.7 | 3 |
| Landing and starboard gallery | 4.15 | -5.35 | 1.7 | 3 |
| Port gallery and Cabin 1 | -5.15 | -1.5 | 1.15 | 2.2 |
| Port gallery and Cabin 2 | -5.15 | 0.8 | 1.15 | 2.2 |
| Port gallery and Cabin 3 | -5.15 | 8 | 1.15 | 2.2 |
| Starboard gallery and Cabin 4 | 5.15 | -1.5 | 1.15 | 2.2 |
| Starboard gallery and Cabin 5 | 5.15 | 0.8 | 1.15 | 2.2 |
| Starboard gallery and Cabin 6 | 5.15 | 8 | 1.15 | 2.2 |
| Crew deck aft passage and port gallery | -4.15 | 9.05 | 1.7 | 3 |
| Crew deck aft passage and starboard gallery | 4.15 | 9.05 | 1.7 | 3 |
| Crew deck aft passage and cable store | -5.15 | 10.15 | 1 | 2.2 |
| Crew deck aft passage and breakers, crew deck | 5.15 | 10.15 | 1 | 2.2 |
| Crew deck aft passage and observation deck | -3.4 | 11.25 | 1.4 | 2.2 |
| Crew deck aft passage and observation deck | 3.4 | 11.25 | 1.4 | 2.2 |

### Ladders

| Ladder | From | To | x, z | Opening in the crew deck |
| --- | --- | --- | --- | --- |
| Fore | Port passage | Landing | -4.95, -7 | x -5 to -3.8, z -7.6 to -6.4 |
| Hold | Hold | Crew deck aft passage | 2.6, 8.85 | None: it ends at a gap in the railing |
| Stern | Engine room | Observation deck | -5.95, 12.1 | x -6.1 to -4.9, z 11.5 to 12.7 |

### Terminals and start points

| Terminal | x, z |
| --- | --- |
| Suit room | -1.4, -14.6 |
| Fore passage | -3.2, -13.9 |
| Port passage | -4.85, -5.1 |
| Starboard passage | 4.85, 6.6 |
| Aft passage | 1.7, 10.9 |
| Engine room | -1.7, 11.6 |
| Engine room | -5, 17.5 |
| Bridge | 2.7, -14.6 |
| Landing | 0, -7.4 |
| Crew deck aft passage | 0, 10.9 |

Start points, in the mess: (-0.7, -12.2), (0.7, -12.2), (-0.7, -11), (0.7, -11), (-0.7, -9.8), (0.7, -9.8), all at y 3.5.

<!-- layout:end -->

## Openings between the decks

- **The hold** is open to the galleries, the landing and the aft passage above it, over its whole length. A railing 1 m high goes all the way round at the edge of the crew deck, with one gap for the hold's ladder, x 1.3 to 3.15 at z 9.05. The ladder is at x 2.6, and the gap is wider than it, because its uprights fill the middle: people get on from beside it.
- **The pit** holds the gravity stabilizer at the hold's aft end: x −1.6 to 1.6, z 4.5 to 7.7, 0.8 m deep, with a slope 1 m long at its fore end and one at its aft end, so whoever falls in walks out. The core is a sphere 2.2 m across around (0, 0.6, 6.1), so half of it stands above the floor. A striped edge goes round it.
- **The engine room** is open to the observation deck, which ends in a railing at z 13.9.
- **The openings for the fore and stern ladders** have the same railing on their inboard side, the one people walk past. The other sides stay open to get on and off.
- **Getting off the fore and stern ladders:** the wall goes on above them, so at the top people turn away from it and climb onto the deck beside the opening.
- **The stern ladder** starts 1.2 m above the floor, because the wall behind it leans in below that. It's in reach from the floor.

## Gun blisters

Each gun room has a round opening 3.2 m across in its outer wall, at z −3 and y 1.55. The gunner's seat turns in it, and the blister reaches out to 9.8 m from the middle of the ship. In the gray box it's a closed bulge with a window. The hull goes round it (4I).

## Where things go

Placeholders, and how the gray box has them, as plain blocks in no color that means something:

| Room | Blocks |
| --- | --- |
| Bridge | Desk across the nose, z −20.8 to −20.2. Two seats at (±1, −19.3). Star map in the middle at (0, −17.6). Contract terminal on the starboard wall |
| Mess | Table 4 × 1 with benches, middle at (−3.2, −11.2). Galley counter along the port wall. Couches and a low table round (3.8, −11.3), two arcade machines by the aft wall. The middle, x −1.2 to 1.2, stays clear |
| Cabin | Bunk 2 × 0.9 along the outer wall under the window, a locker beside the doorway, 0.4 m from it so that a rail fits between, one wall empty |
| Workshop | Bench 3.6 × 1.3 at (0, −9). Shelves on the fore wall, both sides of the doorway. Pump and tap in the aft port corner |
| Hold | Crates at the sides of the fore half, clear of the rails in the fore corners. A lane 2 m wide stays clear from the workshop to the side hatches |
| Gun room | The seat's ring at the opening, one low shelf |
| Stores and closets | Shelves or breakers on the outer wall and one side wall, 0.5 m deep. Those in the bow have them on the outer wall only, or there's no room to stand |
| Engine room | Gas column 2.4 m across at (0, 15.2). Drive bays 2.2 m across in the stern wall at x ±3, y 1.6 and 5.0. Recycler on the starboard wall |

## Rails

Built by [`v2_rails.gd`](../scripts/ship/v2/v2_rails.gd) from the layout and the furniture, so they follow when either changes. Yellow, about 1 m above the floor unless it says otherwise. They stay out of doorways and off start points, and a rail that people walk under is at least 2.4 m up.

- **Passages and galleries:** one along the inner wall or on top of the railing, broken at each doorway, and one along the ceiling round the whole loop, 0.25 m under it. Above the galleries it runs over the middle of the walkway. On the landing it runs between the railing at the fore ladder's opening and the one along the hold, so that someone hanging from it gets past both with their feet.
- **Hold:** an upright from floor to ceiling in each corner but the one with the ladder, which does the same up to the crew deck. A rail over the ladder would be in the way of whoever comes up it without gravity. And two along the ceiling at x ±2.6. From anywhere in the hold there's something to reach with a push or a thruster pulse.
- **Bridge, mess, workshop and engine room:** one along each long wall. In the engine room also two rings round the gas column, one at the height of each deck. Hold A or D to go round it.
- **Cabins, stores, closets and gun rooms:** one upright beside the doorway.
- **Three doorways on the way through the ship** have an upright on both sides, because nothing else is near enough to hold: from the bridge to the mess, from the hold to the workshop, and the middle one from the engine room.
- **Ladders:** a hand that reaches between the rungs without gravity holds the ladder, not the wall behind it.

## Where this differs from the pictures

The pictures were drawn by eye. Measured against each other and the hull, some things had to move:

| What | Change | Why |
| --- | --- | --- |
| Engine room | 1 m shorter, floor narrower | Its stern corners reached out of the hull |
| Suit room | 1 m shorter and 1 m narrower, one corner cut | The same at the bow, and the airlock needs the space |
| Airlock | 1.2 m further aft, and deep enough for two people | The hull is too narrow at floor height where it was. Its ring on the hull moves with it |
| Parts and tool stores, shell lockers | Outer walls follow the hull | They reached out of it |
| Pit's step | A slope at both ends instead of a step on the fore side | The core fills the middle, so someone who falls in behind it can't get round to the front. And a step higher than about 0.1 m needs a jump |
| Pit | 0.8 m deep instead of 2.6, core half out of the floor, 1.3 m further forward | It went through the bottom, and the hold's aft doorway opened straight onto it |
| Fore ladder | In the port passage and up to the landing | The pantry's door opened onto it, so the pantry opens into the mess instead |
| Stern ladder | From the engine room to the observation deck | In the aft passage it blocked the cable store |
| Doorways between the mess and the landing | Closer to the middle | The same |

Inside, the ship is about 42 m long, from the bridge's fore end to the stern wall. Today's is 26 m. At 5 m/s that's 8 to 9 seconds.
