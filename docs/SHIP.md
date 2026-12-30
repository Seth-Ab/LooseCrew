# Jerry-Rig ship design

> This is the first ship. The game now runs aboard a bigger one with a new layout: see [SHIP_V2.md](./SHIP_V2.md) for its rooms and measurements. This one is still there as `--world=jerry_rig` until the owner says it can go ([V2 in PLAN.md](./PLAN.md#v2-the-new-jerry-rig), 4J).

Status: the kit of parts is built ([`ship_kit.gd`](../scripts/ship/ship_kit.gd), shown in `scenes/ship/kit_preview.tscn`) and each room has its own scene in `scenes/ship/rooms/`. The bridge ladder and the observation deck (without its fitted-out decor) are built too, every room is dressed and lit, and the outer hull is the [Tug](#outside). The [upgrades](#where-upgrades-go) replace their empty mounts when they're fitted. The day-one ship has been [compared with the design page](#compared-with-the-design-page) view by view. How each part works in the game is in [PLAN.md](./PLAN.md) (M2 decisions). Tickets [#27](https://github.com/Seth-Ab/LooseCrew/issues/27) to [#50](https://github.com/Seth-Ab/LooseCrew/issues/50) build this design.

The Jerry-Rig is what you get when a crew can't afford a ship but can afford parts of several. **Many ships, one hull:** nothing matches and everything holds. It starts bare and working. Every upgrade has a marked empty mount from day one, so the crew can see what's missing, and the ship fills up as they earn it.

The original is an interactive 3D page, the [Jerry-Rig ship design](https://claude.ai/artifact/72WFgDrHdHpiSunEm8nSAJ). A pinned copy with its source is in [design/jerry-rig/](./design/jerry-rig/README.md). Its coordinates are the game's, so exact positions come from there. It shows each view on **Day one** and **Fitted out**, in ship light and in an alarm. The outside has since changed: it comes from a second page, the [Jerry-Rig exterior](https://claude.ai/artifact/JFEReKBHc1w58UMMNn9eai), pinned in [design/jerry-rig-exterior/](./design/jerry-rig-exterior/README.md) with the owner's picks.

Three kinds of statement are mixed in the design, and this page marks them:

- **Settled:** the layout, the look, and how the engines and gravity stabilizer work.
- **Placeholder:** every number for gas, thrust, distance, time and wear. Tune them in playtests.
- **Proposal:** where each upgrade goes, and the fuel pump, sensor dish and better stabilizer, which weren't in the game plan. [#49](https://github.com/Seth-Ab/LooseCrew/issues/49) settles what they do.

## What changes from the gray box

Rooms, doorways, rails and item spots stay where they are, with these exceptions:

- A **bridge ladder** joins the crew deck to the bridge.
- An **observation deck** opens off the crew-deck hall into the top half of the engine room, with a small **electrical room** at its starboard end.
- The **engine room** loses its engine block (done) and gains four thruster bays, a gas tank and the gravity stabilizer. Its stern handrail splits into three.
- The handrail across the aft end of the crew hall becomes upright rails beside the new doorway.

The outer hull has a new shape, the Tug ([Outside](#outside)). It goes round the same rooms and reaches into none of them. This is built (`scripts/ship/jerry_rig_hull.gd`).

## The kit of parts

Every room is built from the same nine pieces. What changes from room to room is one donor color and the clutter.

| Piece | Size | Rule |
| --- | --- | --- |
| Rib | 0.13 m deep octagon in halls, 0.13 m wide strips in rooms | One each side of every doorway, then at most every 2.5 m |
| Light strip | Up to 1.25 m, on the 45° slope 0.45 m from the corner | The main light source. A few are dead, at most one per room |
| Panel | Raised 35 mm, rounded corners | Two per bay: a low one to 1 m and a tall one above |
| Open bay | A missing tall panel with pipes behind it | One or two per room, more in the engine room. Never right beside something used in an emergency |
| Patch | A bolted plate, turned 3 to 4 degrees | One or two per room, in the donor color |
| Doorway | Orange frame through the full wall, 2.4 m high | Every way through, and nothing else |
| Empty mount | Dark plate, white corners, name of the part | Shows where an upgrade goes. The part replaces it |
| Rail | 35 mm radius, dark end caps | Position and length as in the scene |
| Sign | Pale plate, dark Rubik lettering | Upright in halls, on the slope above the door |

## Colors

**These six carry meaning. Never use them as decoration:**

| Color | Hex | Godot | Use |
| --- | --- | --- | --- |
| Grip yellow | `#f2b81a` | `Color(0.949, 0.722, 0.102)` | Anything you can hold: rails, ladders, handles |
| Way-through orange | `#d98c33` | `Color(0.851, 0.549, 0.200)` | Doorways, the hatch |
| Air blue | `#5999d9` | `Color(0.349, 0.600, 0.851)` | Air tanks and air pipes |
| Cartridge green | `#4dbf8c` | `Color(0.302, 0.749, 0.549)` | Recycler parts and "working" lamps |
| Fuel pink | `#e0569b` | `Color(0.878, 0.337, 0.608)` | Gas in the tank and in live hoses |
| Gravity lilac | `#b9a2ff` | `Color(0.725, 0.635, 1.000)` | The stabilizer core and its coils |

A few things use one of these colors, or one close to it, for something else on purpose:

- **An item's band** shows its state, not what it is: amber loose, green secured, and the holder's color in someone's hand. The state labels and socket lamps use the same colors, brighter than the ship's.
- **A stabilizer gauge** below half is orange, as on the design page. It's a warning there, not a way through.
- **The cargo winch's hook** is yellow and one of the switchboard's plugs is green, as on the design page, though you can't hold or use either yet.
- **The orange edge** on the bridge ladder's platform marks where you step or float off, so it's a way through.
- **The window isn't orange,** because nobody can go through it. Its trim, frames and the way to the glass are `dark` on the bridge and the hull's trim outside, and its brow is the hull's accent.
- **Donor brass** (shells, pipes, a pilot seat, a pot) and **plum** are near orange and lilac but browner and duller. Navy panels are darker than air blue.

Shared by every room:

| Color | Hex | Godot | Use |
| --- | --- | --- | --- |
| Wall | `#9ea3ad` | `Color(0.620, 0.639, 0.678)` | Base walls, same as the gray box |
| Panel | `#b3b8c1` | `Color(0.702, 0.722, 0.757)` | Raised panels |
| Rib | `#7d838f` | `Color(0.490, 0.514, 0.561)` | Ribs, frames, trim |
| Floor | `#5c616b` | `Color(0.361, 0.380, 0.420)` | Floor |
| Floor tile | `#686e79` | `Color(0.408, 0.431, 0.475)` | Tiles on the floor |
| Light strip | `#fff3df` | `Color(1.000, 0.953, 0.875)` | Warm white, glowing |

Donor colors, one per room, for the ship its panels came from:

| Color | Hex | Godot | Use |
| --- | --- | --- | --- |
| Teal | `#3f8f8c` | `Color(0.247, 0.561, 0.549)` | Bridge, Crew 3 |
| Bone | `#ddd5c2` | `Color(0.867, 0.835, 0.761)` | Utility, crew deck |
| Olive | `#7b8055` | `Color(0.482, 0.502, 0.333)` | Artillery port |
| Navy | `#40598c` | `Color(0.251, 0.349, 0.549)` | Artillery starboard, cargo |
| Slate | `#56657d` | `Color(0.337, 0.396, 0.490)` | Engine room |
| Plum | `#7d5f8c` | `Color(0.490, 0.373, 0.549)` | Crew 1 |
| Brass | `#b08a4a` | `Color(0.690, 0.541, 0.290)` | Crew 2, pipes |

Room items also use brick, `#a5533f` (`Color(0.647, 0.325, 0.247)`). See [ROOM_ITEMS.md](./ROOM_ITEMS.md).

`ship.js` draws the engine room's panels in a lighter slate, `#687a97` (`Color(0.408, 0.478, 0.592)`), than the `#56657d` its color list gives. Pick one by eye when building the kit. The remaining small colors (dark metal, steel, tape, hull grays) are at the top of `ship.js`.

## The rooms

### Main deck: work

| Room | Came from | Donor color | Character |
| --- | --- | --- | --- |
| Bridge | The nose of a tour ship | Teal | The only room with a view, and the only one that was ever meant to be nice |
| Corridor | A station module, bought whole | Teal | The one sound piece of the ship. It's the Crew Locker hallway, and every other room borrows from it |
| Artillery port | A patrol boat, sold as surplus | Olive | A gun room with no gun, which is a joke and a goal |
| Artillery starboard | A customs cutter | Navy | The same job, mirrored, from a different ship |
| Utility | The galley of a freighter | Bone | The spares live in an old kitchen. In a crisis everyone runs here |
| Cargo | A shipping container | Navy | One end cut off and a ladder welded in |
| Engine room | Built round whatever thrusters you can get | Slate | One bad thruster and three empty bays |

- **Bridge.** The Wheelhouse window fills nearly the whole front wall: an opening 8.2 × 1.94 m, with five tall panes that bulge up to 1.4 m out of the bow and lean forward at the top. A dark trim goes round it. The grab rail crosses it at 1.2 m. Players and items stop at the wall, so nobody gets into the bulge. The sky is one picture, thrown onto the panes so that it looks flat from between the seats, with straight star paths across the frames. The walls beside it keep only their corner ribs. The status screen drops into the desk and goes from 2.4 to 2 m wide, so it no longer hides the middle of the window. A yellow lever at the desk's port end, marked "Leave", starts a trip, and stands forward while the ship is on its way. The desk wraps round the seats with a bone-topped wing on each side, each with a yellow grab rail. The port wing has the star chart: a green projection of the map, 1.5 m wide, floats over the wing at a slant, with the places on thin stalks, and a second green tube screen under it has the words (#181). Below that are three number wheels, two buttons and a zoom dial, and the code book hangs on the wall behind it. In an alarm the projection goes out. Dark plates with pale corners mark where the signal scope and the rest will go. The pilot seats don't match, and one is held together with tape. One wall bay is open to the wiring. It's the second from the bow to starboard, not the third as in `ship.js`, where its pipes would poke through the contract terminal. The terminal is a chunky bone cabinet on a narrow stand, there from the start: a green tube screen at eye height, three dark buttons, a paper slot and a yellow lever. Its screen shows a star map with one offer beside it, or a list of them all. In an alarm it shows the alarm instead.
- **Bridge ladder.** An opening at the fore end of the crew hall leads to a 2.8 × 1.1 m platform, just big enough to step out and turn. The ladder hangs off its port end, so the bridge door underneath stays clear. It uses the same rails as the one in cargo, but they stand 0.95 m apart, not 0.6 m, so a player fits between them above the platform. The bridge ceiling rises to 6.5 m here, 6.4 m wide, inside the sloped hump the hull already has. Someone off duty can reach the console without going round through cargo.
- **Corridor.** Ribs frame every doorway and break the 11 m run into short bays. Light strips and room signs sit on the sloped upper panels, so the ceiling rail stays clear. It has one patch and one open bay. The signs at its ends hang just under the ceiling rail, lower than on the design page, where the rail runs through their lettering.
- **Artillery rooms.** An eight-sided ring in the outer wall marks where the gun goes, bolted shut for now. A rack of spent shells explains the room. The two mirror each other so reloading works the same way, and olive against navy tells you which side you're on, even upside down.
- **Utility.** The 4 m spares shelf faces the door and is the clearest thing in the room: pale panels sit behind the blue tanks and green cartridges. The counter and mug are the only leftovers, well away from the shelf.
- **Cargo.** Container walls, floor runners and strapped crates. The crates are no longer orange, because orange means a way through. The hatch and its rim turn orange for the same reason, and the ladder rails stay yellow. The ladder's back plate ends at the crew deck, and the slope along the port wall ends before the ladder. On the design page both are in the way of the climb.
- **Engine room.** Each thruster bay on the stern wall sits straight behind a nozzle outside. The gas tank is glass, so anyone can read it from the door or the observation deck. The gravity stabilizer stands to starboard under the observation deck.

### Crew deck: rest

| Room | Came from | Donor color |
| --- | --- | --- |
| Crew-deck hall and common space | A sleeper ship | Plum in the hall, bone in the common space |
| Crew 1 | A sleeper ship | Plum |
| Crew 2 | A sleeper ship | Brass |
| Crew 3 | A sleeper ship | Teal |
| Observation deck | A balcony over the engine | None: seats in plum and teal |
| Electrical room | A corner of the balcony, walled off later | None: cabinets in teal, bone, slate and plum |

- **Crew-deck hall.** The same hallway upstairs, opening into a small common space round the hatch. A crate table and two stools are the lounge. The open bay is beside the camera screens' mount, not behind it as on the design page. There are two ways down: the hatch to cargo and the ladder to the bridge.
- **Crew rooms.** Bunk, locker, nothing else. The bare rooms are the point: crew members fill them as they finish jobs. All three have the same layout, so nobody gets a worse room, and a marked wall space shows where the first cosmetic goes.
- **Observation deck.** Somewhere to sit and watch the engines, and a second way between decks when gravity fails. In zero-g, go over the railing: it stays open to the engine room all along. The deck stops short of the engines, so the rest of the room keeps its full 6.5 m height.
- **Electrical room.** Behind a door at the deck's starboard end, 2.8 × 2.25 m, so two people fit. A switchboard with three cabinets of breakers (one is out, and taped over), a cable tray and two server racks. A small window looks down over the engines and whoever is working on them. Nothing in it works yet, so nothing is yellow but the rail. The cabinets are pale, so they don't look like the emergency battery.

### Outside

The owner picked the outside on the [exterior page](./design/jerry-rig-exterior/README.md): hull **Tug**, window **Wheelhouse**, paint **Faded slate**, name **Stencil**. All four are built. The outside tells its story with worn paint, swapped plates and repairs, not with donor colors, which are for the rooms only.

- The hull is short, tall and square-shouldered, with five frames showing on the outside. A blunt chin with two headlamps sits under the window, behind a bumper.
- The Wheelhouse bulges out of the bow in dark frames, under a pale brow with two lamps. The glass is clear, so the real bridge and whoever is in it show from outside, lit by its own lamps.
- A gun blister swells out of each hip beside its artillery room, with a bare mount on top. The sensor dish's bare mount is on the spine, behind the aerial.
- The engine pods are eight-sided, alike, and tucked under the shoulders. A pipe and two boxes run along each shoulder.
- Yellow rails run along the roof, ready for work outside.
- The four stern nozzles match the thrusters fitted inside, each in a cowl on the dark stern block. Empty bays are capped, and only running ones glow.
- One color per zone, and these are for the hull only:

| Zone | Hex | Godot | Use |
| --- | --- | --- | --- |
| Main | `#6c7d88` | `Color(0.424, 0.490, 0.533)` | Sides, pods, blisters |
| Top | `#55646e` | `Color(0.333, 0.392, 0.431)` | Roof, slopes, spine, bow face |
| Dark | `#2b3238` | `Color(0.169, 0.196, 0.220)` | Belly, stern |
| Trim | `#2b3238` | `Color(0.169, 0.196, 0.220)` | Frames, cowls, bands, vents, brackets |
| Accent | `#cfd0c8` | `Color(0.812, 0.816, 0.784)` | Bumper, the window's brow, the old white band |
| Name | `#e4e3da` | `Color(0.894, 0.890, 0.855)` | Lettering |
| Bare metal | `#5d5b59` | `Color(0.365, 0.357, 0.349)` | Where the paint has chipped off |

- An old white band goes round the hull, spine and pods at z 8.7 to 10.3, with a thin stripe before it (8.1 to 8.35).
- The paint is worn (`scripts/ship/hull_paint.gdshader`): plate seams that line up from belly to roof, an access hatch on some plates, slightly different shades, a few swapped plates, streaks, soot toward the stern, and chips down to bare metal, mostly along the seams. How worn is one number, `WEAR` in `scripts/ship/jerry_rig_hull.gd`. It's 50%, where the page starts, until the owner picks another.
- JERRY-RIG is stencilled on both sides in Saira Stencil One, with "LC-01   LOOSECREW FREIGHT" small under it in Barlow Condensed. It's paint, 10.4 × 2.23 m, and flakes like the rest.
- Yellow is only on the roof rails, because you can hold them. No other color with a meaning is used outside.

## Compared with the design page

`tools/ship_shots.sh` takes a picture from each of the design page's own viewpoints, inside and out, in ship light or an alarm, on day one or fitted out. [#50](https://github.com/Seth-Ab/LooseCrew/issues/50) put all of them beside the page's views. The outside is compared with the [exterior page](./design/jerry-rig-exterior/README.md) instead, on its own views. Rooms, doorways, rails, props and plates line up. What still differs:

**On purpose:**

- **Light.** The game's lamps are real lights that cast shadows, so ceilings are a little brighter near a lamp, floors are darker and shadows are stronger than on the page. An alarm dims the strips and the room lights and pulses red over them, where the page keeps the strips white and turns everything red. Colors stay readable that way, which matters when you're looking for a green cartridge.
- **State bands, item labels and socket labels.** The page has none. The game needs every item's state to be visible.
- **The bridge console's text** is larger, so an alarm reads from the ladder platform. It's a tube screen like the contract terminal's and the star chart's (#166). The stars in the window are bigger and there are more of them.
- **Props.** The utility room has a pot and a mug with a handle where the page has plain shapes. The shell racks have a guard bar. The bunks have a folded blanket, and the lockers have handles.
- **An extra sign,** "Crew deck", hangs over the observation deck's doorway.
- **The electrical room.** The page has the observation deck's open end there, with an upright rail on the engine room's starboard wall. The crew asked for the room instead (#97), so `tools/ship_shots.sh` has its own viewpoints for it.
- **The outside** has the exterior page's shape, with five changes. The two boxes on the spine are further aft, clear of the sensor dish's mount. The cowls are 14 cm wider inside, because a heavy thruster's nozzle touched them. The headlamps are higher, because the bumper hid them. The hull's aft end is closed round the stern block, where the page leaves a gap you can see through. The dish's mount, two steel feet, isn't on the page.
- **The outside's paint** has the page's colors and wear, but the hatches, swapped plates and chips fall in other places, because the page's pattern can come out differently on another graphics card. In the game's light it looks a little bluer than on the page, and nothing outside casts a shadow.
- **Spinning rings and thruster guards cast no shadow.** A moving shadow made every light near it redraw each frame.
- **The fuel pump** is flatter and 25 cm higher than on the page, where it sits on the engine room's starboard rail and narrows the way past the stabilizer.
- **Call boxes and camera screens** have no model on the page. The game has a small bone box with a speaker, and a frame of four dark screens.
- The differences listed under each room above: the bridge's and crew hall's open bays, the corridor's end signs, and the cargo ladder's plate and slope.

**Still missing, because the thing itself isn't built:**

| What the page shows | Comes with |
| --- | --- |
| Stars and a planet round the ship from outside (black for now, the menu's view too) | M3's travel, which drives the sky from `ShipState` |
| The spare coil on the utility shelf, and controls that work on the stabilizer | [#45](https://github.com/Seth-Ab/LooseCrew/issues/45) |
| The guns, inside and out, and the sensor dish | [#47](https://github.com/Seth-Ab/LooseCrew/issues/47) |
| Rugs, made beds, posters, plants and lights in the crew rooms, and the observation deck's rug and scope | [#48](https://github.com/Seth-Ab/LooseCrew/issues/48) |

Check the fitted-out view again as each of these lands.

## Engines and fuel

Built so far: the models, inside and on the stern ([`engine_view.gd`](../scripts/ship/engine_view.gd)), and working hoses and levers ([`engine_system.gd`](../scripts/ship/engine_system.gd)). A session starts on day one, or fitted out with `--engine-preset=fitted` on the host. Only travelling uses gas.

The ship has four thruster bays and one shared gas tank.

- **Hoses.** They pull out of a rack on the tank and plug into a thruster by hand. No hose, no thrust. Each one reaches 9 m from its reel, and winds back when it's let go.
- **Levers.** Each thruster has its own socket, lamp and yellow shut-off lever, all at hand height. A thruster runs when it's fitted, its hose is in, its lever is on and there's gas.
- **The trade-off.** Shutting some off gets you further. Running more gets you there sooner.
- **Gas is used by travelling only:** gas = distance × the total use of the running thrusters. Trip time in minutes = 1 × distance ÷ their total thrust, and at least 4 for each leg ([#43](https://github.com/Seth-Ab/LooseCrew/issues/43)). Out of gas, the ship stops where it is and the crew can call a tow from the flight lever. Gas and tows cost money, and a crew without enough gives what it has ([#154](https://github.com/Seth-Ab/LooseCrew/issues/154)).

| Thruster | Gas per parsec | Thrust | Character |
| --- | --- | --- | --- |
| Scrap | 3 | 1 | Sputters. What you start with |
| Standard | 2.5 | 2 | Solid all-rounder |
| Efficient | 1.2 | 1.5 | Sips gas, takes its time |
| Heavy | 6 | 5 | Very fast, very thirsty |

From where a session starts, by the shortest route on the star map (`assets/star_map.tres`):

| Trip | Parsecs |
| --- | --- |
| Fuel depot | 6 |
| Distress beacon | 12 |
| Shipyard | 20 |
| Frontier colony | 36 |
| Deep survey | 60 |

A fuel cell holds 40 gas. **Day one** is one full cell and one scrap thruster. **Fitted out** is three full cells, two heavy thrusters and two efficient ones. All of these numbers are placeholders.

## Gravity stabilizer

Built so far: the machine, spinning while gravity is on ([`gravity_stabilizer_view.gd`](../scripts/ship/gravity_stabilizer_view.gd)). `--stabilizer-preset` shows it dry, crooked, flickering, failed or as the better model. Nothing wears yet, and its controls don't work.

A gyroscope 2 m across, off a passenger liner and much too big for this ship: three rings turning round a heavy glowing core. While it spins, there is gravity. The wall switches turn it on and off.

It needs three kinds of upkeep. It is only as good as its worst part, so its stability is the lowest of the three:

| Part | Lost per minute of travel | Day one | What you see when it's low | Upkeep |
| --- | --- | --- | --- | --- |
| Grease | 1.5 | 62 | Dry bearings turn in jerks | Pump grease: +35 |
| Alignment | 1 | 78 | The rings wobble | Turn the hand wheel: +35 |
| Coil | 0.6 | 70 | The core flickers | Fit the spare coil: back to 100 |

- It wears only while travelling with gravity on. Flying without gravity saves it. The better stabilizer wears half as fast.
- **Below 50,** gravity hiccups: every 6 seconds, for about a second.
- **At 0** it fails. Gravity goes off, the alarm sounds, and the switches can't turn it back on until someone repairs it. Then someone has to switch it on.
- One spare coil sits on the utility shelf. The fuel depot and the shipyard restock it.

These numbers are placeholders too.

## Where upgrades go

Built so far: the models of the call boxes, their switchboard, the fuel cells, the fuel pump, the battery, the better stabilizer, the winch and the camera screens. `--upgrades=all` on the host fits them, or `--upgrades=winch,battery` some of them ([`ship_upgrades.gd`](../scripts/ship/ship_upgrades.gd) lists the ids). Apart from the fuel cells, which hold gas, they don't do anything yet.

| Where | Upgrade | Place | Milestone |
| --- | --- | --- | --- |
| Outside | Port gun (twin barrels) and starboard gun (single) | Gun mounts, bare on day one | M5 |
| Outside | Sensor dish (proposal) | Roof, behind the aerial | M4 |
| Bridge | Call box switchboard | Aft wall, by the door | M4 |
| Bridge | Skip panel ([#132](https://github.com/Seth-Ab/LooseCrew/issues/132)) | A guarded switch by each launch game | M4 |
| Bridge | Flight computer ([#133](https://github.com/Seth-Ab/LooseCrew/issues/133)) | Bay under the helm | M4 |
| Artillery rooms | Call boxes | Forward wall | M4 |
| Engine room | Three more thrusters, and better ones | Four bays on the stern wall | M3 |
| Engine room | Two more fuel cells | Either side of the first tank | M3 |
| Engine room | Fuel pump (proposal) | Starboard wall | M3 |
| Engine room | Emergency battery | Port wall | M4 |
| Engine room | Better gravity stabilizer (proposal) | Replaces the first one | M4 |
| Cargo | Cargo winch | Ceiling, over open floor | M4 |
| Crew deck | Camera screens | Starboard wall | Later |
| Crew rooms | Cosmetics | Wall space, floor, bunk, locker top | M4 |
| Observation deck | Cosmetics, a spotting scope | Aft-facing seats and the wall behind them | M4 |

The artifact's upgrade list says the battery goes on the stern wall. Its room notes and its model put it on the port wall, which is what this table follows: the stern wall is full of thrusters.
