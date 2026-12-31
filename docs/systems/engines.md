# Engines and fuel

> Part of [the ship's systems](../SYSTEMS.md), a **brainstorm, not a design**. Everything here is an idea unless it says built, looks only or planned, and every number marked \* is a placeholder. [How to read it](../SYSTEMS.md#how-to-read-it).

Everything between the gas aboard and the push at the stern. The four kinds of thruster, the hoses, the levers and the gas work today. Nothing about them wears out or breaks yet.

**On this page:** [Thrusters](#thrusters) · [Levers and drive bays](#levers-and-drive-bays) · [Fuel hoses and their rack](#fuel-hoses-and-their-rack) · [Gas tanks and fuel cells](#gas-tanks-and-fuel-cells) · [Engine feed manifold](#engine-feed-manifold) · [Fuel pump](#fuel-pump)

## Thrusters

**State:** built; faults are ideas · **Where:** Engine room, stern wall · **Ticket or plan:** [#42](https://github.com/Seth-Ab/LooseCrew/issues/42), [#43](https://github.com/Seth-Ab/LooseCrew/issues/43)

**1. What it's for.** They push the ship. With none running it stops where it is, and the crew can only wait, fix or call a tow. The four kinds are four tempers: scrap, standard, efficient and heavy.

**2. Where it is, and what it needs and feeds.** Four bays in the stern wall, two low and two high. Each needs [a hose](#fuel-hoses-and-their-rack), [a lever that's on](#levers-and-drive-bays) and [gas](#gas-tanks-and-fuel-cells). They feed the ship's speed, and later heat ([cooling](new-systems.md#cooling)) and power ([generator](new-systems.md#generator)).

**3. Today.** Built in [`engine_system.gd`](../../scripts/ship/engine_system.gd). Scrap burns 3 gas a parsec for 1 thrust, standard 2.5 for 2, efficient 1.2 for 1.5 and heavy 6 for 5. A thruster runs when it's fitted, its hose is in, its lever is on and there's gas. Only travelling burns gas. A bought one is fitted at once by the shop. None of them wears, sputters or fails.

**4. Using it.** Plug the hose in, and it starts. Turn the lever to stop it, and look at the core: it glows in the kind's color while it runs. Fewer running goes further, more goes faster. All of this is built. **Idea:** a hatch on the drive's side opens onto the filter, the igniter and the fan.

**5. Upkeep.** Each kind wears in its own way\*. Scrap loses bolts, about one a trip. Standard clogs a filter every three trips. Efficient hates cold starts. Heavy eats bearings if it runs flat out for a whole leg. The small job is to pull the filter while parked and bang it on the deck until the dust stops.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Clogged filter, in the hatch on the drive's side | It coughs in an even rhythm, the trip gets slower, and the exhaust turns sooty | Rev it: lever off and on twice blows some out | New mesh filter (Filters), driver (Tools) |
| Worn fan bearing, behind the front ring | A rising squeal that gets worse with thrust, and the ring is hot | Squirt grease in through the ring, with the engine off | New bearing (Parts), wrench and grease gun (Tools) |
| Burnt igniter, on top of the drive | It won't start at all: click, click, no cough. Once started it runs well | Start it from its neighbor with a jumper lead (Cables) | New igniter (Cables), wrench (Tools) |
| Cracked fuel nozzle, deep in the throat | The flame leans to one side and the core flickers in two colors | Run it at half: lever in the middle | New nozzle (Gas), long wrench (Tools) |
| Loose housing bolts, round the ring | Things on the engine room's bench walk about by themselves, and only while this one runs | Wedge a crate board under it | Bolts (Parts), wrench (Tools), see [the bays](#levers-and-drive-bays) |

**9. The game: Cold start.** An old engine wants to be asked nicely. Pull the starter cord to spin the fan (hold E and drag back), then listen. It coughs once, twice, and on the third cough you hit the igniter. The coughs come closer together the harder you pulled, and each kind has its own beat: heavy is slow and huge, efficient quick and prim. **Hard because** you go by ear, and the engine beside it is coughing too. **Done well,** it starts first time and burns 5% less\* for a minute. **Done badly,** it backfires: a bang, a face full of soot that stays until you wash, and you try again.

**10. Alone and with two.** Alone, you pull, walk one step and hit. With two, one pulls and the other has a hand on the igniter with an ear to the housing, which makes the third cough easy to hear. On a ship with four engines two people can start a pair at once and race.

**11. Without gravity, and in an alarm.** Without gravity the cord pulls you toward the engine, so hook a foot or hold the hose rack's rail with the other hand. A backfire pushes you off across the room. In an alarm the engines keep running, and the cores are the brightest thing in the dark, so a dead one is easy to spot.

**12. Upgrades.** **Better kinds** (built): standard 500 cr at the depot or the yard, efficient 800 and heavy 1,000 at the yard. **Quick igniters** (idea): bought at the yard for 300 cr\*, the engine catches on the second cough or the third. **Soot catcher** (idea): made at [the workshop's bench](guns-tools-and-living.md#workshop-bench-and-spares-shelf) from a spare filter and a tin, it doubles the time between cleanings, and has to be emptied into somebody's hands.

## Levers and drive bays

**State:** built; faults are ideas · **Where:** Engine room, stern wall · **Ticket or plan:** [#42](https://github.com/Seth-Ab/LooseCrew/issues/42), [#223](https://github.com/Seth-Ab/LooseCrew/issues/223)

**1. What it's for.** The bay holds a thruster still and the lever decides whether it runs. Without the lever you can't save gas by shutting one down. Without a sound bay the engine shakes the ship.

**2. Where it is, and what it needs and feeds.** One lever beside each port, the upper bays' levers down where people reach them. They need [a hose](#fuel-hoses-and-their-rack) in the port, and they hold [the thrusters](#thrusters). A shaking bay loosens [the feed manifold](#engine-feed-manifold) on the other side of the bulkhead.

**3. Today.** Built: [`engine_lever.gd`](../../scripts/ship/engine_lever.gd) asks the host to turn a thruster on or off, and refuses without a hose. The bays ([`engine_bay_v2.gd`](../../scripts/ship/v2/engine_bay_v2.gd)) are solid housings, and an empty one has a bolted lid with cut wires and a NO UNIT plate. The host's rule is that plugging a hose in starts the engine by itself. Nothing jams or comes loose.

**4. Using it.** Tap E on the lever: on or off. That's built. **Idea:** a third notch in the middle runs an engine at half, for half the gas and half the push. It's where a crew nurses a cracked one home.

**5. Upkeep.** Mount bolts loosen with every knock and every hour of a heavy engine\*. The small job is a walk round the ring with a wrench, a quarter turn each, while parked. A chalk line across each bolt shows which ones moved.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Mount bolts loose, on the ring | The deck hums under your feet at this bay and the chalk lines don't meet | Hammer a wedge in with the mallet (Tools) | New bolts (Parts), wrench and jack (Tools) |
| Lever linkage bent, under the lever's plate | The lever moves, but the core's glow changes a second late or not at all | Pull the rod by hand through the open plate | New rod (Parts), vise in the workshop and driver (Tools) |
| Rubber mount pads perished, under the housing | A dull knock at every start and stop, and black crumbs on the floor | Fold a mess hall towel under the foot | New pads (Parts), jack (Tools) |
| Cutoff relay stuck, in the box over the port | The lever says off, the lamp says off, and the engine runs on | Pull the hose | New relay (Cables), driver (Tools) |
| Latch of an empty bay's lid open, on the lid | A cold draft, frost on the stripes, and no shaking at all | Lean a crate on it | New latch (Parts), driver (Tools) |

**9. The game: Star round.** Six bolts hold an engine, and tightening one tips the whole thing toward it. A bubble level sits on top. Go round in a star, never neighbor to neighbor, and bring the bubble home while every bolt gets tight. **Hard because** each bolt you do moves the bubble for the ones you've done. **Done well,** the bay is silent for five trips\*. **Done badly,** nothing breaks, but the engine sits crooked, a mug on the bench slides aft on every trip, and somebody will have to do it again.

**10. Alone and with two.** Alone, you crane your neck at the bubble between bolts. With two, one tightens and the other lies on the housing calling "bow side, bit more, no, the other bow side". With three, someone holds the jack and gets blamed.

**11. Without gravity, and in an alarm.** Without gravity a bubble level is useless, so you do it with a feeler gauge at each bolt: slower, but right. Turning a tight bolt turns you, too, unless you hold the ring. In an alarm levers work as always, and shutting an engine down is a fair answer to a shaking ship.

**12. Upgrades.** **Half notch** (idea): the middle position on every lever, 250 cr\* at the depot. **Spring mounts** (idea): from a liner's scrap at the yard, 400 cr\*, bolts then stay tight three times as long. **One lever for all** (idea): a crew that has shut down all four in under ten seconds earns the bar that joins them.

## Fuel hoses and their rack

**State:** built; faults are ideas · **Where:** Engine room, aft of the gas column · **Ticket or plan:** [#42](https://github.com/Seth-Ab/LooseCrew/issues/42), [#223](https://github.com/Seth-Ab/LooseCrew/issues/223)

**1. What it's for.** Four hoses carry gas from the rack to the thrusters. No hose, no thrust. They're the ship's most honest system: you can see what's connected to what.

**2. Where it is, and what it needs and feeds.** The rack stands free at z 20.6, just behind the column. It needs [gas](#gas-tanks-and-fuel-cells) and feeds [the thrusters](#thrusters). Spares, couplings and drums are in [the gas store](guns-tools-and-living.md#the-seven-stores).

**3. Today.** Built: a [`fuel_hose.gd`](../../scripts/systems/fuel_hose.gd) is an item that's never loose. It reaches 9 m from its reel, and winds back when it's let go. Any hose fits any port with a thruster behind it. Hoses don't collide, leak or wear.

**4. Using it.** Take a hose off its reel, walk it to a port, press E. The engine starts. Take it out to stop it, and let go to have it wind home. All built.

**5. Upkeep.** Rubber cracks where it bends, and couplings dry out\*. The small job is to wipe a coupling with galley oil (Pantry) before plugging it in. Hoses left plugged in for many trips take a set and come off the reel with a kink.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Air in the line, somewhere along the hose | A bubble you can see and hear glugging, and the core pulses | Unplug, hold it up, plug it back | Purge it: bleed key (Tools), a new washer (Air) |
| Dry coupling, at the port | Pink drops under the port and a sweet smell. The drops drift in zero-g | Wrap it in tape (Tools) | New coupling (Gas), wrench (Tools) |
| Kink, near the reel | The hose is stiff and pale at one spot, and the engine is weak from the start | Straighten it and stand on it | New length of hose (Gas), snips (Tools) |
| Reel spring broken, in the rack | The hose doesn't wind back but lies there like a snake | Wind it in by hand | New spring (Parts), driver (Tools) |
| Chewed through, anywhere along it | Tooth marks, a ragged leak, crumbs. See [pests](new-systems.md#ships-pests) | Tape (Tools), and shut the lever | New hose from the drum (Gas), snips (Tools). Then find the teeth |

**9. The game: Walk the bubble.** A new hose has air in it, and air stops engines. Open the bleed valve at the port, then lift the hose at the reel and walk toward the engine, raising the loop ahead of the bubble. It only runs uphill, so every sag swallows it. **Hard because** you're drawing a hill with your arms, past a column and three other hoses. **Done well,** the bubble pops out with a burp and the engine runs smooth. **Done badly,** it splits in two and you have two bubbles.

**10. Alone and with two.** Alone, you hang the loop over the rack's rail and move it along in steps. With two, one keeps the hill moving while the other lifts what sags, and you look like people carrying a very long sleeping animal.

**11. Without gravity, and in an alarm.** Without gravity bubbles go nowhere, so you spin instead: swing the hose in a circle and the gas flies out while the air stays in the middle. In an alarm the hoses are pink and glow a little, so you can tell the live ones by feel and by light.

**12. Upgrades.** **Clear hose** (idea): 150 cr\* each at the depot, you see bubbles and flow from across the room. **Snap couplings** (idea): the yard fits them for 300 cr\*, no more dry seals. **Long reel** (idea): 14 m instead of 9, a gift from a tug crew after a Tow job, and it reaches the hold.

## Gas tanks and fuel cells

**State:** built; faults are ideas · **Where:** Engine room, the gas column · **Ticket or plan:** [#43](https://github.com/Seth-Ab/LooseCrew/issues/43), [#154](https://github.com/Seth-Ab/LooseCrew/issues/154)

**1. What it's for.** The ship's gas, in up to three glass cells you can read from the door. Empty means drifting, and a tow.

**2. Where it is, and what it needs and feeds.** In the column at the middle of the engine room, with catwalks round it. It needs depots to fill it and feeds [the hoses](#fuel-hoses-and-their-rack), through [the manifold](#engine-feed-manifold) if that ever does something. Later also [the generator](new-systems.md#generator).

**3. Today.** Built: a cell holds 40 gas, the ship starts with one full, and the gas in the glass stands as high as the ship has gas. It's drawn by [`gas_tank_v2.gd`](../../scripts/ship/v2/gas_tank_v2.gd) and counted by [`engine_system.gd`](../../scripts/ship/engine_system.gd). Every place with fuel fills it for 2 cr a unit, or for whatever the crew has. The three cells in the gas store's cage are only looks.

**4. Using it.** Look at it. That's really all, and it's good: the swirl is the gauge. The bridge console says the same in numbers and adds how far it goes. **Idea:** a valve under each cell, so the crew can shut one off and keep it as a reserve.

**5. Upkeep.** Cells don't wear, but their seals dry and their glass gathers a pink film that hides the level\*. The small job is to wipe the glass from the ring catwalk with vinegar (Pantry), which also shows hairline cracks.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Seal under a cell dried out, at its foot | A hiss low down, and the level sinks while parked | Foam round the foot (Tools) | New ring seal (Parts), wrench (Tools), with that cell empty |
| Hairline crack in the glass, at any height | A thin bright line that ends in the pink, and a tick when it grows | Drain it below the crack into the others | New cell or glass sleeve (Gas), jack (Tools) |
| Balance valve stuck, between two cells | One cell full, one empty, and the engine coughs as if dry | Knock the valve with the mallet (Tools) | Clean and refit it: vinegar (Pantry), wrench (Tools) |
| Dirty gas from a cheap depot, in all cells | Brown flecks in the swirl, and all engines cough at once | Run it off on the scrap thruster, which doesn't care | Fresh mesh filter (Filters) in the filler, driver (Tools) |
| Level float stuck, in the cap | The console and the glass disagree. The glass is right | Shout the level to the bridge | Free the float: long hook (Tools), oil (Pantry) |

**9. The game: Calm the slosh.** After a knock the gas swings from cell to cell, and each swing slams the glass. Two valves join the three cells. Close one just after the wave has gone through and it's trapped and dies. Close it too early and the wave comes back bigger. **Hard because** there are three tubes and only two valves, so you have to think one wave ahead. **Done well,** it goes flat with a sigh and the engines never notice. **Done badly,** they cough until it settles by itself, in about a minute.

**10. Alone and with two.** Alone, you stand on the ring catwalk where both valves are an arm apart. With two, one watches from the deck below, where you see the whole wave, and calls "now".

**11. Without gravity, and in an alarm.** Without gravity gas doesn't slosh, it forms one big wobbling blob per cell. You turn the stirrer by hand to pull it onto the outlet. In an alarm the pink glow makes the column a landmark, and a good place to meet.

**12. Upgrades.** **Second and third cell** (built): 400 cr each, sold empty. **Reserve cock** (idea): 100 cr\*, keeps the last 5 gas for when somebody says "how can we be empty". **Swirl vanes** (idea): the yard bends them for 250 cr\*, slosh settles in half the time.

## Engine feed manifold

**State:** looks only · **Where:** Aft passage, on the engine bulkhead · **Ticket or plan:** [#229](https://github.com/Seth-Ab/LooseCrew/issues/229)

**1. What it's for.** The big brass crossover where the gas lines go through the wall. The idea is to make it the ship's fuel junction: which cell feeds which pair of engines. Without it, one bad line takes everything down.

**2. Where it is, and what it needs and feeds.** In [the aft passage](information.md#maintenance-terminals), outside the engine room, so that you can shut the fuel off without going in. It sits between [the gas cells](#gas-tanks-and-fuel-cells) and [the hoses](#fuel-hoses-and-their-rack), and next to the hold's door.

**3. Today.** Looks only. [`cross_passage.gd`](../../scripts/ship/v2/cross_passage.gd) builds the pipes, two pressure gauges, a warning lamp, the ENGINE FEED plate and a red shutoff wheel. None of it moves.

**4. Using it.** **Idea:** four small valves and the red wheel. Port and starboard pairs each have a gauge. Turn the red wheel to cut all fuel (for a fire in the engine room). Turn the small ones to feed both pairs from one cell.

**5. Upkeep.** The gauges drift and the valves stiffen if nobody turns them\*. The small job is to turn each one shut and open again once a trip, which old hands do in passing with one finger.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| A valve leaks through, one of four | The gauge creeps up on a side that's shut | Shut its neighbor too, and live with half the engines | New valve disc (Air), wrench (Tools) |
| Flange gasket blown, at the bulkhead | Pink mist in the aft passage, and both gauges fall together | Tape and a rag, tight (Tools) | New gasket (Parts), wrench (Tools), fuel off |
| Gauge line blocked, behind the dial | One needle is dead still, even when an engine starts | Flick the glass, or trust the other one | Blow it out: air tank (Air), driver (Tools) |
| Red wheel's stem sheared, on the wheel | It spins freely with no feeling in it | Turn the stem with pliers | New stem (Parts), wrench (Tools) |
| Frozen gas in the line, on the cold side | White frost on one pipe, and one pair of engines weak. See [ice](new-systems.md#heating-and-ice) | Hot water from the galley | Lag the pipe: felt (Parts), tape (Tools) |

**9. The game: Find it by halves.** Something leaks and there are eight joints. Shut the middle valve and watch both gauges: the side that falls has the leak. Halve that side, and again. Three moves find it, if you remember what you shut. **Hard because** every valve you close also starves an engine, and whoever is at the console will tell you. **Done well,** three turns and you put a hand on it. **Done badly,** you've shut everything and the ship is drifting very peacefully.

**10. Alone and with two.** Alone, it's a short thinking game with a view of both dials. With two, one turns and one stands in the engine room saying which engine just coughed, which tells you two things at once.

**11. Without gravity, and in an alarm.** Without gravity the wheels turn you unless you hold the hold door's rail. Leaking gas hangs in pink beads that lead you to the joint, for once making it easier. In an alarm the amber lamp stays on, so you find the red wheel in the dark.

**12. Upgrades.** **Labels** (idea): free, if a crew writes them itself, right or wrong. **Quick shutoff** (idea): a cable to the bridge, 200 cr\*, one pull cuts all fuel. **Second crossover** (idea): from the yard for 500 cr\*, one burst line never stops more than one engine.

## Fuel pump

**State:** looks only · **Where:** Engine room, the pump skid proposed · **Ticket or plan:** [#49](https://github.com/Seth-Ab/LooseCrew/issues/49)

**1. What it's for.** On the first ship it's a model with no job. [#49](https://github.com/Seth-Ab/LooseCrew/issues/49) asks what it should do. The proposal here: it moves gas **by choice**, between cells, out of drums, and out of a wreck you're salvaging. Without it gas only comes from depots.

**2. Where it is, and what it needs and feeds.** A good place is the gas store, on the fore wall beside the windlass, with a hose through the door to [the column](#gas-tanks-and-fuel-cells). It needs power from [the starboard breakers](gravity-and-power.md#breaker-rooms), or an arm.

**3. Today.** Looks only, and only aboard the first Jerry-Rig: [`engine_room.gd`](../../scripts/ship/engine_room.gd) builds it and `--upgrades=fuel_pump` on the host shows it. The new ship has no mount for it and the shop doesn't sell it, but its engine room has a pump on a skid with a slowly turning shaft ([`engine_machinery_v2.gd`](../../scripts/ship/v2/engine_machinery_v2.gd)), only looks, which could be it.

**4. Using it.** **Idea:** clip the short hose to a drum, a cell or a tow line's fuel port, set the arrow to IN or OUT, prime it and switch it on. It takes 5 gas\* a stroke by hand, or runs by itself with power.

**5. Upkeep.** The leather washer dries when it isn't used\*. The small job is a spoonful of oil (Pantry) down the top once every few trips, or the first ten strokes do nothing.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Dry washer, in the pump's barrel | The handle goes up and down with no weight in it | A cup of water down the top | New washer (Air), wrench (Tools) |
| Motor brushes worn, at the back | Blue sparks and a smell, then it stops, but the hand pump still works | Work it by hand | New brushes (Cables), driver (Tools) |
| Valve stuck open, at the foot | Gas goes out and comes straight back. The hose jerks both ways | Pinch the hose at the top of each stroke | New flap valve (Air), driver (Tools) |
| Arrow plate loose, on the front | It says IN and pumps OUT. The column goes down, not up | Remember it's backwards | Bolt it straight: bolt (Parts), driver (Tools) |

**9. The game: Two-handed prime.** The pump has two handles, left and right, on A and D. Push them in turn, evenly, and the suction climbs. The faster it climbs, the quicker they want to go. Miss a beat and it slurps back halfway. **Hard because** it speeds up just as you find the rhythm. **Done well,** it catches with a gulp and draws a tenth more out of a drum\*. **Done badly,** you've done a good workout.

**10. Alone and with two.** Alone, both handles are yours. With two, each takes one, facing each other over the barrel, and whoever breaks the rhythm first says it was the other.

**11. Without gravity, and in an alarm.** Without gravity you clamp your knees round the barrel, which is a grip of its own. Drums have to be spun to press the gas to the wall. In an alarm nothing changes, but nobody should be moving gas during a fire.

**12. Upgrades.** **It is an upgrade,** 350 cr\* at the depot. After that, **siphon kit** (idea): takes 10 gas from a wreck on a Salvage job. **Meter** (idea): 100 cr\*, a clicking counter, so the crew can sell gas to a stranded stranger by the unit.
