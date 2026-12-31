# The ship's systems

> **This is a brainstorm and a starting point, not a design.** Nothing in it is decided. Where it differs from [IDEA.md](./IDEA.md), [PLAN.md](./PLAN.md) or [SHIP_V2.md](./SHIP_V2.md), they win. Don't build from it without a ticket that says so.

Every system aboard the [Jerry-Rig v2](./SHIP_V2.md), and fourteen it doesn't have working yet, each in the same twelve parts: what it's for, how it's used and looked after, how it breaks, how to tell, how to fix it, the game in it, and how it gets better. It's a pile to choose from. If the crew likes a third of it, that's plenty.

It's long, so don't read it from top to bottom. Pick a room you like from [the table](#every-system), read its game, and argue.

**On this page:** [how to read it](#how-to-read-it) · [every system](#every-system) · [what needs what](#what-needs-what) · [five chains of trouble](#five-chains-of-trouble) · [rules for all of them](#rules-for-all-of-them) · [the stores](#what-is-in-which-store) · [what to build first](#what-to-build-first) · [where the docs disagree](#where-the-docs-disagree) · [open questions](#open-questions)

## How to read it

Four words say how real something is:

| Word | Meaning |
| --- | --- |
| **Built** | In the game, checked in the code on 2026-12-30, with a link to it |
| **Looks only** | You can see it aboard, and it does nothing |
| **Planned** | In [PLAN.md](./PLAN.md) or a ticket, which is named. Not in the game |
| **Idea** | Only on these pages |

- **Everything is an idea unless it says otherwise.** Upkeep, faults, signs, fixes, games and upgrades are ideas everywhere, except where one is marked built or planned.
- **Numbers marked \* are placeholders.** So are all prices for ideas.
- **A patch** is for on the way and holds until about the end of the trip. **A real fix** is for when the ship is parked ([why there are two](./QUESTS.md#patch-now-fix-later)).
- **(Parts), (Tools), (Air), (Filters), (Gas), (Cables), (Pantry)** after a thing is the store it comes from.
- **Seven stores, one tool in your hand.** Most fixes need one part and one tool, so one person walks twice or two people walk once.
- **The verbs** are the ones in [QUESTS.md](./QUESTS.md#the-verbs), and the rinse pump is the one hands-on repair game that's built. Each system here has a game of its own, and no two are the same.

## Every system

### [Engines and fuel](./systems/engines.md)

| System | Room | State | The game | Ticket or plan |
| --- | --- | --- | --- | --- |
| [Thrusters](./systems/engines.md#thrusters) | Engine room, stern wall | Built; faults are ideas | Cold start | [#42](https://github.com/Seth-Ab/LooseCrew/issues/42), [#43](https://github.com/Seth-Ab/LooseCrew/issues/43) |
| [Levers and drive bays](./systems/engines.md#levers-and-drive-bays) | Engine room, stern wall | Built; faults are ideas | Star round | [#42](https://github.com/Seth-Ab/LooseCrew/issues/42), [#223](https://github.com/Seth-Ab/LooseCrew/issues/223) |
| [Fuel hoses and their rack](./systems/engines.md#fuel-hoses-and-their-rack) | Engine room, aft of the gas column | Built; faults are ideas | Walk the bubble | [#42](https://github.com/Seth-Ab/LooseCrew/issues/42), [#223](https://github.com/Seth-Ab/LooseCrew/issues/223) |
| [Gas tanks and fuel cells](./systems/engines.md#gas-tanks-and-fuel-cells) | Engine room, the gas column | Built; faults are ideas | Calm the slosh | [#43](https://github.com/Seth-Ab/LooseCrew/issues/43), [#154](https://github.com/Seth-Ab/LooseCrew/issues/154) |
| [Engine feed manifold](./systems/engines.md#engine-feed-manifold) | Aft passage, on the engine bulkhead | Looks only | Find it by halves | [#229](https://github.com/Seth-Ab/LooseCrew/issues/229) |
| [Fuel pump](./systems/engines.md#fuel-pump) | Engine room, the pump skid proposed | Looks only | Two-handed prime | [#49](https://github.com/Seth-Ab/LooseCrew/issues/49) |

### [Air](./systems/air.md)

| System | Room | State | The game | Ticket or plan |
| --- | --- | --- | --- | --- |
| [Oxygen recycler and cartridges](./systems/air.md#oxygen-recycler-and-cartridges) | Engine room, starboard wall | Built; more causes are ideas | Feel for the pins | [#153](https://github.com/Seth-Ab/LooseCrew/issues/153), [#223](https://github.com/Seth-Ab/LooseCrew/issues/223) |
| [Rinse pump](./systems/air.md#rinse-pump) | Workshop, aft port corner | Built; faults are ideas | Hit the green | [#182](https://github.com/Seth-Ab/LooseCrew/issues/182), [#224](https://github.com/Seth-Ab/LooseCrew/issues/224) |
| [Cabin air and blackouts](./systems/air.md#cabin-air-and-blackouts) | The whole ship | Built; leaks are planned | Follow the feather | [#183](https://github.com/Seth-Ab/LooseCrew/issues/183), [#279](https://github.com/Seth-Ab/LooseCrew/issues/279) |
| [Air tanks](./systems/air.md#air-tanks) | Air store and workshop | Built; faults are ideas | Slow breathing | [#268](https://github.com/Seth-Ab/LooseCrew/issues/268) |
| [Filling station](./systems/air.md#filling-station) | Air store, aft wall | Built, one cradle; the game and faults are ideas | Stop on the line | [#282](https://github.com/Seth-Ab/LooseCrew/issues/282) |

### [Gravity and power](./systems/gravity-and-power.md)

| System | Room | State | The game | Ticket or plan |
| --- | --- | --- | --- | --- |
| [Gravity stabilizer](./systems/gravity-and-power.md#gravity-stabilizer) | Stabilizer room, off the starboard passage | Spins today; wear is planned | Put the heavy side to sleep | [#44](https://github.com/Seth-Ab/LooseCrew/issues/44), [#45](https://github.com/Seth-Ab/LooseCrew/issues/45), [#232](https://github.com/Seth-Ab/LooseCrew/issues/232) |
| [Gravity switches](./systems/gravity-and-power.md#gravity-switches) | Bridge and hold | Built; faults are ideas | Ease it down | [#44](https://github.com/Seth-Ab/LooseCrew/issues/44), [#220](https://github.com/Seth-Ab/LooseCrew/issues/220) |
| [Better gravity stabilizer](./systems/gravity-and-power.md#better-gravity-stabilizer) | Stabilizer room, in place of the first | Looks only | Kill the beat | [#49](https://github.com/Seth-Ab/LooseCrew/issues/49) |
| [Breaker rooms](./systems/gravity-and-power.md#breaker-rooms) | One room, off the port passage | Looks only; planned in stage 5B | Bring back the bank | PLAN 5B |
| [Bridge breaker rack](./systems/gravity-and-power.md#bridge-breaker-rack) | No place on this ship; a crew desk proposed | Idea | What can we live without | none |
| [Lights and alarm lights](./systems/gravity-and-power.md#lights-and-alarm-lights) | Every room | Built; faults are ideas | Pass the good bulb | [#210](https://github.com/Seth-Ab/LooseCrew/issues/210), [#212](https://github.com/Seth-Ab/LooseCrew/issues/212) |
| [Emergency battery](./systems/gravity-and-power.md#emergency-battery) | No place on this ship yet; engine room proposed | Looks only on the first ship | Pick six | [#49](https://github.com/Seth-Ab/LooseCrew/issues/49), PLAN M4 |

### [The bridge](./systems/bridge.md)

| System | Room | State | The game | Ticket or plan |
| --- | --- | --- | --- | --- |
| [Bridge console](./systems/bridge.md#bridge-console) | Bridge, middle of the pilots' desk | Built; faults are ideas | Which one is lying | [#32](https://github.com/Seth-Ab/LooseCrew/issues/32), [#166](https://github.com/Seth-Ab/LooseCrew/issues/166), [#221](https://github.com/Seth-Ab/LooseCrew/issues/221) |
| [Star chart](./systems/bridge.md#star-chart) | Bridge, port wing, and the projector behind it | Built; faults are ideas | Three ghosts, one map | [#126](https://github.com/Seth-Ab/LooseCrew/issues/126), [#181](https://github.com/Seth-Ab/LooseCrew/issues/181) |
| [Code book and course](./systems/bridge.md#code-book-and-course) | Bridge, port wall and port wing | Built; faults are ideas | The missing digit | [#126](https://github.com/Seth-Ab/LooseCrew/issues/126) |
| [Flight lever](./systems/bridge.md#flight-lever) | Bridge, port end of the desk's middle | Built; faults are ideas; keys are planned | Rock it loose | [#117](https://github.com/Seth-Ab/LooseCrew/issues/117), [#129](https://github.com/Seth-Ab/LooseCrew/issues/129) |
| [Docking and tows](./systems/bridge.md#docking-and-tows) | The lever, the window, the loading bay | Built; by hand is planned | Fishing for a ride | [#137](https://github.com/Seth-Ab/LooseCrew/issues/137), [#147](https://github.com/Seth-Ab/LooseCrew/issues/147), [#154](https://github.com/Seth-Ab/LooseCrew/issues/154) |
| [Contract terminal, docket and shop](./systems/bridge.md#contract-terminal-docket-and-shop) | Bridge, a crew desk to starboard | Built; faults are ideas | The paper jam | [#71](https://github.com/Seth-Ab/LooseCrew/issues/71), [#72](https://github.com/Seth-Ab/LooseCrew/issues/72), [#73](https://github.com/Seth-Ab/LooseCrew/issues/73), [#154](https://github.com/Seth-Ab/LooseCrew/issues/154) |
| [Launch games](./systems/bridge.md#launch-games) | Bridge desk and engine room | Planned | One countdown | [#128](https://github.com/Seth-Ab/LooseCrew/issues/128), [#129](https://github.com/Seth-Ab/LooseCrew/issues/129), [#130](https://github.com/Seth-Ab/LooseCrew/issues/130), [#131](https://github.com/Seth-Ab/LooseCrew/issues/131) |
| [Flying by hand](./systems/bridge.md#flying-by-hand) | Bridge, port seat | Planned | Lean on it | [#135](https://github.com/Seth-Ab/LooseCrew/issues/135), [#136](https://github.com/Seth-Ab/LooseCrew/issues/136), [#137](https://github.com/Seth-Ab/LooseCrew/issues/137) |

### [Cargo, hull and ways out](./systems/cargo-and-hull.md)

| System | Room | State | The game | Ticket or plan |
| --- | --- | --- | --- | --- |
| [Crates and straps](./systems/cargo-and-hull.md#crates-and-straps) | Hold, fore half | A customer's crate is built; straps are ideas | Shake test | [#153](https://github.com/Seth-Ab/LooseCrew/issues/153), [#269](https://github.com/Seth-Ab/LooseCrew/issues/269), [#275](https://github.com/Seth-Ab/LooseCrew/issues/275) |
| [Cargo lift](./systems/cargo-and-hull.md#cargo-lift) | Hold, aft half, and the loading bay | Built; faults are ideas | The rolling mug | [#233](https://github.com/Seth-Ab/LooseCrew/issues/233), [#275](https://github.com/Seth-Ab/LooseCrew/issues/275) |
| [Hold crane](./systems/cargo-and-hull.md#hold-crane) | Hold, on two runways under the ceiling; panel on the starboard gallery | Looks only | Take the hook | [#250](https://github.com/Seth-Ab/LooseCrew/issues/250) |
| [Cargo winch](./systems/cargo-and-hull.md#cargo-winch) | Hold, on the crane's bridge | Looks only | Lay the cable | [#46](https://github.com/Seth-Ab/LooseCrew/issues/46), PLAN M4 |
| [Hull, rocks and torn panels](./systems/cargo-and-hull.md#hull-rocks-and-torn-panels) | Every outer wall | Knocks are built; tears are planned | Hold it, hold it | [#127](https://github.com/Seth-Ab/LooseCrew/issues/127), [#183](https://github.com/Seth-Ab/LooseCrew/issues/183), [#13](https://github.com/Seth-Ab/LooseCrew/issues/13) |
| [Windows](./systems/cargo-and-hull.md#windows) | Bridge nose, mess, cabins, ball turrets | Glass and sky are built; cracks are ideas | Race the crack | [#221](https://github.com/Seth-Ab/LooseCrew/issues/221), [#226](https://github.com/Seth-Ab/LooseCrew/issues/226) |
| [Doors](./systems/cargo-and-hull.md#doors) | 39 framed doorways | Built; faults are ideas | Lift and nudge | [#210](https://github.com/Seth-Ab/LooseCrew/issues/210), [#218](https://github.com/Seth-Ab/LooseCrew/issues/218) |
| [Suit room, suits and airlock](./systems/cargo-and-hull.md#suit-room-suits-and-airlock) | Suit room, at the bow | Looks only, but for a door and two tank racks | Buddy check | [#13](https://github.com/Seth-Ab/LooseCrew/issues/13), [#184](https://github.com/Seth-Ab/LooseCrew/issues/184), [#228](https://github.com/Seth-Ab/LooseCrew/issues/228) |
| [Paint](./systems/cargo-and-hull.md#paint) | Outside | Built | Mix it by eye | [#234](https://github.com/Seth-Ab/LooseCrew/issues/234) |

### [Information](./systems/information.md)

| System | Room | State | The game | Ticket or plan |
| --- | --- | --- | --- | --- |
| [Maintenance terminals](./systems/information.md#maintenance-terminals) | Ten, on both decks | Looks only; planned in stage 5C | Who went first | PLAN 5C |
| [Patch panel](./systems/information.md#patch-panel) | Comms room, fore wall | Looks only; its calls are planned | Hold, please | PLAN M4 |
| [Line frame](./systems/information.md#line-frame) | Cable store, on the outer wall | Looks only | The tangle | [#229](https://github.com/Seth-Ab/LooseCrew/issues/229) |
| [Call boxes and the bridge's call desk](./systems/information.md#call-boxes-and-the-bridges-call-desk) | Bridge, fore desk to port, and rooms the crew picks | Planned; looks only on the first ship | Howl | PLAN M4, [#160](https://github.com/Seth-Ab/LooseCrew/issues/160) |
| [Camera screens](./systems/information.md#camera-screens) | Bridge, fore desk to starboard proposed | Looks only on the first ship; planned for later | Follow that goat | [#49](https://github.com/Seth-Ab/LooseCrew/issues/49), PLAN Later |

### [Guns, tools and living aboard](./systems/guns-tools-and-living.md)

| System | Room | State | The game | Ticket or plan |
| --- | --- | --- | --- | --- |
| [Gun rooms](./systems/guns-tools-and-living.md#gun-rooms) | Port and starboard gun rooms | Turrets are built; shells and damage are planned for M5 | Hot case | [#47](https://github.com/Seth-Ab/LooseCrew/issues/47), [#227](https://github.com/Seth-Ab/LooseCrew/issues/227), PLAN M5 |
| [Shell lockers and hoists](./systems/guns-tools-and-living.md#shell-lockers-and-hoists) | Fore of each gun room | Looks only; planned for M5 | Carry it like soup | [#227](https://github.com/Seth-Ab/LooseCrew/issues/227) |
| [Grappling hook](./systems/guns-tools-and-living.md#grappling-hook) | Workshop's bench, and a place on the shelf | Built; faults are ideas | Figure of eight | [#11](https://github.com/Seth-Ab/LooseCrew/issues/11), [#270](https://github.com/Seth-Ab/LooseCrew/issues/270) |
| [Jetpack](./systems/guns-tools-and-living.md#jetpack) | On your back | Built, but not for sale | Trim it | [#12](https://github.com/Seth-Ab/LooseCrew/issues/12), PLAN M4 |
| [Fire extinguisher](./systems/guns-tools-and-living.md#fire-extinguisher) | Landing, the FIRE point | Built; fires are planned, faults are ideas | Brace and sweep | [#278](https://github.com/Seth-Ab/LooseCrew/issues/278), [#279](https://github.com/Seth-Ab/LooseCrew/issues/279) |
| [Mess and galley](./systems/guns-tools-and-living.md#mess-and-galley) | Mess hall | Looks only | Flip night | [#226](https://github.com/Seth-Ab/LooseCrew/issues/226) |
| [Pantry](./systems/guns-tools-and-living.md#pantry) | Behind the galley | Looks only | What's in the tin | [#229](https://github.com/Seth-Ab/LooseCrew/issues/229) |
| [Washroom](./systems/guns-tools-and-living.md#washroom) | Crew deck, off the landing | Looks only | Not too hot | [#225](https://github.com/Seth-Ab/LooseCrew/issues/225) |
| [Cabins](./systems/guns-tools-and-living.md#cabins) | Six, off the galleries | Looks only; decorating and locking are planned | What's that noise | [#14](https://github.com/Seth-Ab/LooseCrew/issues/14), [#16](https://github.com/Seth-Ab/LooseCrew/issues/16), [#225](https://github.com/Seth-Ab/LooseCrew/issues/225) |
| [The seven stores](./systems/guns-tools-and-living.md#the-seven-stores) | Six on the main deck, the pantry above | Looks only, but for the air tanks and the filling station; planned in stage 5D | Back on its shadow | [#229](https://github.com/Seth-Ab/LooseCrew/issues/229), PLAN 5D |
| [Workshop: bench and spares shelf](./systems/guns-tools-and-living.md#workshop-bench-and-spares-shelf) | Workshop, middle of the main deck | Spares shelf is built; bench is looks only | File it to fit | [#224](https://github.com/Seth-Ab/LooseCrew/issues/224) |
| [Engine station and the bridge's second desk](./systems/guns-tools-and-living.md#engine-station-and-the-bridges-second-desk) | Catwalk, starboard platform; bridge, fore desk to starboard | Looks only | Keep them in a row | [#221](https://github.com/Seth-Ab/LooseCrew/issues/221), [#223](https://github.com/Seth-Ab/LooseCrew/issues/223) |
| [Couches, arcade, jukebox and seats](./systems/guns-tools-and-living.md#couches-arcade-jukebox-and-seats) | Mess hall, starboard | Looks only; sitting is planned | Thump it | [#179](https://github.com/Seth-Ab/LooseCrew/issues/179), [#226](https://github.com/Seth-Ab/LooseCrew/issues/226) |

### [New systems](./systems/new-systems.md)

| System | Room | State | The game | Ticket or plan |
| --- | --- | --- | --- | --- |
| [Server room](./systems/new-systems.md#server-room) | Computer room, off the starboard passage | The room is looks; the rest is an idea | Wake them in order | PLAN 5B |
| [Cooling](./systems/new-systems.md#cooling) | Coolant room, and a loop to the roof | The room is looks; the rest is an idea | Switchyard | PLAN 5B |
| [Generator](./systems/new-systems.md#generator) | Engine room, aft to starboard | Looks only; the rest is an idea | Drop the clutch | none |
| [Air ducts and vents](./systems/new-systems.md#air-ducts-and-vents) | Between all rooms, in the ceilings | Idea | Blow it through | none |
| [Water and plumbing](./systems/new-systems.md#water-and-plumbing) | Washroom, galley, workshop | Idea | Beat the water | none |
| [Heating and ice](./systems/new-systems.md#heating-and-ice) | Every room; ice forms at the hull | Idea | Find the crack line | none |
| [Sensors and the dish](./systems/new-systems.md#sensors-and-the-dish) | On the roof, worked from the bridge | Idea; dish is planned, its look is built | Two wheels | [#47](https://github.com/Seth-Ab/LooseCrew/issues/47), [#49](https://github.com/Seth-Ab/LooseCrew/issues/49), PLAN M4 |
| [The radio](./systems/new-systems.md#the-radio) | Comms room, beside the patch panel | The room is looks; the rest is an idea | Say again | PLAN 5B |
| [Fire detection and shutoffs](./systems/new-systems.md#fire-detection-and-shutoffs) | Every room, worked from the passages | Idea; fires are planned | Shut it behind you | [#279](https://github.com/Seth-Ab/LooseCrew/issues/279) |
| [Cargo clamps and live cargo](./systems/new-systems.md#cargo-clamps-and-live-cargo) | Hold, along the port wall | Idea; the jobs exist as text | Feeding time | PLAN M4 |
| [Waste chute](./systems/new-systems.md#waste-chute) | Suit room, beside the outer door | Idea | Hit the buoy | [#13](https://github.com/Seth-Ab/LooseCrew/issues/13) |
| [Sick bay](./systems/new-systems.md#sick-bay) | A corner of the washroom; the medicine box is there | Idea | Steady hands | none |
| [Ship's pests](./systems/new-systems.md#ships-pests) | In the ducts, the pantry and behind panels | Idea | Both ends | none |
| [Repair robot](./systems/new-systems.md#repair-robot) | Lives in the workshop, under the bench | Idea | Five cards | none |

## What needs what

Follow an arrow to see what goes down with what. **Built:** gas to hoses to thrusters to the trip, the recycler to the air, and the bridge to the trip. **Every other arrow is an idea,** or planned: today no breaker, cable or pipe feeds anything.

```mermaid
flowchart LR
  subgraph power [Power: ideas]
    GEN[Generator] --> BRK[Breaker room, four banks]
    BAT[Battery] --> BRK
  end
  subgraph fuel [Gas: built]
    GAS[Gas cells] --> HOSE[Hoses] --> THR[Thrusters]
  end
  THR --> GEN
  BRK -- port --> REC[Recycler] --> AIR[Cabin air]
  BRK -- starboard --> SRV[Servers]
  BRK -- port --> LINES[Line frame]
  BRK -- bow --> PATCH[Patch panel and radio]
  BRK -- starboard --> STAB[Stabilizer] --> GRAV[Gravity]
  BRK -- starboard --> LIFT[Lift, winch, crane]
  BRK -- crew --> CREW[Mess, washroom, cabins]
  BRK -- bow --> BRIDGE[Console, chart, terminal]
  PATCH --> CALLS[Call boxes, in every room]
  BRIDGE --> PATCH
  LINES --> TERM[Terminals, doors, cameras]
  LINES --> BRIDGE
  SRV --> TERM
  COOL[Cooling] --> THR
  COOL --> SRV
  HULL[Hull and rocks] --> AIR
  HULL -- shakes loose --> LINES
  BRIDGE --> TRIP[The trip]
  THR --> TRIP
```

| If this goes | The crew loses at once | And soon |
| --- | --- | --- |
| [Gas](./systems/engines.md#gas-tanks-and-fuel-cells) or every [thruster](./systems/engines.md#thrusters) | The way forward | Power, once [the generator](./systems/new-systems.md#generator) winds down |
| [Port bank](./systems/gravity-and-power.md#breaker-rooms) | Recycler, filling station, line frame, port gun | Air. Two minutes, today |
| [Starboard bank](./systems/gravity-and-power.md#breaker-rooms) | Gravity, servers, lift, crane, starboard gun | Everything that wasn't strapped down |
| [Bow bank](./systems/gravity-and-power.md#breaker-rooms) | Console, chart, terminal, patch panel, radio, suit room | Nothing gets worse, but nobody knows it, and nobody can call to ask |
| [Crew bank](./systems/gravity-and-power.md#breaker-rooms) | Mess, washroom, cabins, jukebox | Morale. Then frozen pipes |
| [Patch panel](./systems/information.md#patch-panel) | Calls between rooms, and the radio | Breath: everybody runs |
| [Line frame](./systems/information.md#line-frame) | Nothing at all | Trust in every screen aboard |
| [Cooling](./systems/new-systems.md#cooling) | Nothing | Servers first, then engines, then the pantry |
| [Hull](./systems/cargo-and-hull.md#hull-rocks-and-torn-panels) | Air, slowly | Whatever the knock shook loose |

## Five chains of trouble

A good evening isn't five faults. It's one, that leads somewhere. Each chain has one cause, and finding it ends the rest.

### 1. The wrong room

1. **A rock hits.** Loose things fly, which is built. At the [line frame](./systems/information.md#line-frame) a plug works itself half out, and somebody pushes it back in a hurry, one socket too far.
2. The console says **PARTS, HULL**. The parts store is fine. Two people stand in it and listen to nothing.
3. In the filter store, dust is streaming to the wall. Nobody is there.
4. **What gives it away:** the air falls, but there's no hiss where there should be one. A [feather](./systems/air.md#cabin-air-and-blackouts) drifts aft, not forward.
5. **The end:** foam on the hole, then one of you goes to the cable store and swaps two cords. **It's worth playing because** the crew has to doubt the ship, and say so aloud.

### 2. Somebody was hungry

1. The sandwich on the [starboard feed](./systems/gravity-and-power.md#breaker-rooms) draws [a guest with too many feet](./systems/new-systems.md#ships-pests).
2. It chews the cable beside it, a little every trip. The [lift](./systems/cargo-and-hull.md#cargo-lift) stutters. Someone tapes its breaker so that it won't trip.
3. The taped breaker gets hot. In a rocky lane the stabilizer pulls hard, and **the whole bank drops**. Gravity goes.
4. Now the guest, the sandwich and all the crates are in the air.
5. **What gives it away:** crumbs, and toast. **The end:** splice the cable, bring the bank back in the right order, catch it. It's worth playing because the tape was your own idea.

### 3. A hot day

1. The bucket under the leak in the starboard passage is full. The [cooling loop](./systems/new-systems.md#cooling) has been running low for three trips.
2. With all four engines on, the [server room](./systems/new-systems.md#server-room) howls and then shuts down. DIAG goes with it, so the terminals show symptoms and no causes.
3. The crew sees four small troubles in four rooms, all of them real: a fogged window, a warm cold box, a sluggish engine, a flickering screen.
4. **What gives it away:** all four are along the same pipe. **The end:** shut down one engine, pour in the bucket, then the tea.
5. It's worth playing because the bridge can end it with a decision (arrive later) and the engine room with a repair, and they have to agree.

### 4. Two minutes of shower

1. Someone showers. Water finds a tired joint and runs into the [starboard bank's](./systems/gravity-and-power.md#breaker-rooms) conduit.
2. The lift trips. Somebody resets it. It trips again, but only sometimes, and never while anybody's looking at it.
3. The crew changes the breaker, which was fine. It trips.
4. **What gives it away:** whoever is at the breakers can hear singing in the pipe each time. **The end:** knock on the washroom's door, then a new seal.
5. It's worth playing because the cause is a friend, who's happy, and can't hear you.

### 5. Everything the crane can lift

1. A heavy job, with heavy pay. At the dock, one of you is at the [crane's](./systems/cargo-and-hull.md#hold-crane) panel on the starboard gallery, the other below with both hands on the hook. Crane and gravity together need two copper bars in the starboard bank, so somebody took one from port.
2. Port now runs on one bar. The recycler and the [filling station](./systems/air.md#filling-station) together are too much for it, and **somebody just started filling tanks.**
3. The port bank trips. The recycler stops, the alarm goes, and the crane stops and holds: two tons in the air, and a friend beside them.
4. **What gives it away:** the port passage is dark and the recycler's lamp isn't red but off: no power, not a bad cartridge. **The end:** stop filling, reset the bank, set the load down, put the bar back.
5. It's worth playing because nothing broke. The crew did all of it, with good reasons, in four different rooms.

## Rules for all of them

1. **One player can always manage.** Slower, clumsier, with a bit of running, but always.
2. **Nothing leaves a crew stuck.** Every fault has a patch that needs no part, or a way round, or doesn't matter. A tow, gas and air at a dock never depend on anything on these pages.
3. **Two troubles at once for two players, three for three.** Hard limit, whatever the ship looks like ([QUESTS.md](./QUESTS.md#who-sets-the-difficulty) says the same). What a chain sets off counts as one.
4. **Every sign points to a cause.** No fault without something to see, hear, smell or read near it. If the crew guesses, the sign was too weak.
5. **Doing a game badly costs time or a laugh, not the trip.** The simple way always works. Doing it well earns something small.
6. **Never hold and wait.** Whoever helps has something to do with their hands or their voice. If a job is only "stand here", it's not finished.
7. **Nobody has to know everything.** A new player should be able to fix a first fault from the terminal, or from a friend shouting.
8. **It works floating.** In zero-g every job has a rail in reach, and each is a bit different there, not only harder.
9. **It works without voice chat, and without color.** Shapes, positions and sounds say it too.
10. **Nothing new breaks while the ship is parked,** except what you switch off yourself.
11. **The host decides, everyone sees the same.** What's broken, how far a repair is and what a sign shows come from the host, and a late joiner sees them too. Games of timing are judged by what the player saw, as the rinse pump does.
12. **Every number is a placeholder.**

## What is in which store

This is what makes a repair a walk through the ship. Today only the tanks in the air store's racks and one cradle of its filling station are real, and the rest is [looks](./systems/guns-tools-and-living.md#the-seven-stores).

| Store | What kind of thing | Parts | Repairs that send you there |
| --- | --- | --- | --- |
| **Parts,** bow, port | Anything that turns, springs, seals or bolts | Belts, bearings, springs, rollers, bolts and clips, hull sheets, rubber seals, small fans, latches, glass, felt, grease, stabilizer coils, paint | Thrusters, bays, stabilizer, doors, hull, windows, lift, crane |
| **Tools,** bow, starboard | What you bring back | Driver, wrench, prybar, mallet, jack, grease gun, brush, file, snips, drill, soldering iron, long hook. **Tape and foam** by the door | Nearly all of them. One of each |
| **Air,** port | Anything breathing air goes through | Tanks, O-rings and washers, regulators, valves, breathing hose, gauges | Tanks, filling station, suits, jetpack, taps |
| **Filters,** port | Anything that catches dirt | Recycler cartridges, mesh, dust filters, charcoal | Recycler, thrusters, filling station, galley hood |
| **Gas,** starboard | Anything gas or liquid runs through | Fuel hoses, couplings, nozzles, pipe lengths, cells, coolant, clamps | Hoses, thrusters, cooling, plumbing |
| **Cables,** aft, port | Anything with current in it | Cords, plugs, fuses, breakers, relays, switches, lamps and tubes, modules, straps. The **tester** and the **meter** | Breakers, patch panel, line frame, radio, terminals, lights, servers |
| **Pantry,** crew deck | What a cook knows | Vinegar for contacts and scale, oil for valves, salt for ice, soda for acid and drains, flour for paste, clean water | Anything stuck, dirty or frozen |

- **Copper bars** are in the breaker room itself. There are five, and you don't buy them often.
- **The spares shelf** in the [workshop](./systems/guns-tools-and-living.md#workshop-bench-and-spares-shelf) stays what it is: what you need in a hurry, in sight of the way.
- **The furthest walk** is from the engine room to the parts store and back. That's a reason to think first, and for [the robot](./systems/new-systems.md#repair-robot).

## What to build first

Stage 5 needs a kind of fault that works for two and for three ([5A](./PLAN.md#v2-the-new-jerry-rig)). These five would test the most with the least, in this order:

| | Build | Why this one, now |
| --- | --- | --- |
| 1 | **[Breaker room](./systems/gravity-and-power.md#breaker-rooms),** with one bank, one dial and the "bring back the bank" game | It's 5B. One small game makes every room aboard matter at once, and it answers whether two people like doing it better than one. Leave the copper bars for the second round |
| 2 | **[Terminals](./systems/information.md#maintenance-terminals),** with only NOW and NEEDS | It's 5C, and the cheapest: they stand there already, and `TubeScreen` draws screens. The console names the room, the terminal the cause. Then the recycler with two causes in place of one (spent cartridge, or no power) is a real diagnosis, which is 5E |
| 3 | **[Filling station](./systems/air.md#filling-station)** | The plain version is built ([#282](https://github.com/Seth-Ab/LooseCrew/issues/282)), so air tanks fill up again. What's left is the game, the first copy of the rinse pump's timing |
| 4 | **[Stabilizer upkeep and failure](./systems/gravity-and-power.md#gravity-stabilizer)** | [#44](https://github.com/Seth-Ab/LooseCrew/issues/44) and [#45](https://github.com/Seth-Ab/LooseCrew/issues/45) are written, the room is finished, and everybody notices when gravity goes. Its three gauges teach "every sign points to a cause" better than any text |
| 5 | **[Torn panels](./systems/cargo-and-hull.md#hull-rocks-and-torn-panels),** first the patch, then hold and screw | [#183](https://github.com/Seth-Ab/LooseCrew/issues/183). QUESTS.md says to test this repair before all others, because everything two-handed depends on it. It's fifth only because it needs new carrying |

**Beside all of that:** the [patch panel](./systems/information.md#patch-panel). **Drawing it again so that it can be read** needs nothing, and can be done now. The first call from the bridge to a room needs voice chat in the game ([#160](https://github.com/Seth-Ab/LooseCrew/issues/160)), and is planned for M4. After that it grows a level at a time.

**Next in line:** the [line frame](./systems/information.md#line-frame), because it's the funniest thing here, but it needs a few systems to be wrong about first. **Last:** the [server room](./systems/new-systems.md#server-room). It makes other systems smarter, so there have to be some.

**Good evenings' work for one person,** without waiting for any of it: [slow breathing](./systems/air.md#air-tanks) and [thumping the jukebox](./systems/guns-tools-and-living.md#couches-arcade-jukebox-and-seats).

## Where the docs disagree

Nothing was changed in them. Somebody should decide:

| What | One says | Another says |
| --- | --- | --- |
| A failed stabilizer | [#44](https://github.com/Seth-Ab/LooseCrew/issues/44): it won't run until it's repaired | [QUESTS.md](./QUESTS.md#repairs): a kick gives a minute of gravity. These pages follow the kick, because it's funny |
| Stabilizer upkeep | [#45](https://github.com/Seth-Ab/LooseCrew/issues/45): one press each, with a cooldown, and controls on the stand | QUESTS.md: pump strokes and a wheel you turn. In the new ship they'd go on the marked plate in [the stabilizer room](./SHIP_V2.md#the-stabilizer-room) |
| The spare coil | [#45](https://github.com/Seth-Ab/LooseCrew/issues/45) and [SHIP.md](./SHIP.md#gravity-stabilizer): on the utility room's shelf, by coordinates | The new ship has no utility room. The workshop's shelf has [six places](./SHIP_V2.md#the-workshop), none for a coil. Here it's in the parts store |
| Fuses or breakers | QUESTS.md: find the bad fuse out of six | The ship has breakers, in one room, and PLAN.md calls them that. Here fuses are only an upgrade |
| Air | [#183](https://github.com/Seth-Ab/LooseCrew/issues/183) and PLAN.md: one pool for the whole ship | [#279](https://github.com/Seth-Ab/LooseCrew/issues/279) and QUESTS.md: cut the air to one room. Both work only if a shut-off room is an exception to the pool |
| Upgrades | QUESTS.md: built by hand, over minutes, only while parked | Built: the shop fits them at once |
| Where the winch and other upgrades go | [SHIP_V2.md, "The working systems"](./SHIP_V2.md#the-working-systems): they have no places aboard yet | The same page, ["The hold"](./SHIP_V2.md#the-hold), and the code: the winch has its mount on the crane |
| Camera screens | [#49](https://github.com/Seth-Ab/LooseCrew/issues/49)'s design: on the crew deck | [IDEA.md](./IDEA.md#bridge-management-systems): from the bridge |
| What's built of the jobs | QUESTS.md's status: only the terminal and its docket | Trips, pay, the shop, the first contract and the rinse pump are built too |
| Room names | IDEA.md, QUESTS.md, SHIP.md and [PLOT.md](./PLOT.md) speak of the utility room, the cargo room and an electrical room | Aboard now they're the workshop, the hold and one breaker room |
| The cargo lift | [CLAUDE.md](../CLAUDE.md): its place is a flat floor until [#233](https://github.com/Seth-Ab/LooseCrew/issues/233) | The lift is built, and SHIP_V2.md describes it |
| Two boards called PATCH BAY | In [the comms room](./SHIP_V2.md#the-system-rooms), with a sign | In the cable store, with the same sign. Here the first is the patch panel, for voices, and the second the line frame, for machines |
| When calls come | [PLAN.md](./PLAN.md): call boxes in M4 | PLAN.md too: the comms room gets its repair in stage 5B, before M4. What would break there by then is only the radio, if that exists |
| Going outside | QUESTS.md: the crew can't leave the ship | Nearly. The cargo lift goes down to a gray loading bay (built), but not outside. The ball turrets do go outside, with the gunner behind glass |

## Open questions

For the crew, over dinner:

1. **Is riding a breaker fun, or a chore?** PLAN.md asks it before 5A. The proposal here: nobody ever only holds one. Is that enough?
2. **How often should things break?** One new fault a trip, or one every five minutes? What did it feel like when the recycler was the only one?
3. **How much should the ship tell you?** Does the terminal name the cause, or only the room and the signs, with the cause as an upgrade?
4. **May a screen be wrong?** The line frame's best jokes need it. Is that funny, or does it take away the one thing you could trust?
5. **Are parts bought by the bin, or simply there?** Counting them makes the stores matter. It also makes work.
6. **One wrench aboard, or one each?** "Who has the wrench?" is either the best line in the game or the most annoying.
7. **Do faults carry over to the next job,** as QUESTS.md wants, or does docking put the small ones right?
8. **Does eating, washing or sleeping do anything?** Or is it better if it does nothing, and people do it anyway?
9. **Should a crew's wiring, labels and tape stay forever,** so that every ship ends up different?
10. **Which three new systems would you miss,** if you'd played with them once? And which one here is one too many?
11. **Should the best-paid cargo need the crane,** and so work best with two? Or is that unfair to a crew of one?
12. **What are the games like for the person who's bad at timing?** Is there always a slow way?
13. **Do we want the creature?**
14. **Who works the patch panel?** Is it a job somebody does all evening, or something you set once and forget? Here it's the second, and the first is there for a big crew that wants it.
15. **Should the radio be there from the first day,** only for listening? The room already looks as if it works.
16. **Does joining two rooms need cords at all,** or would keys on the bridge do? Cords are more fun and need somebody to walk there.
