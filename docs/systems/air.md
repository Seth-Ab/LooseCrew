# Air

> Part of [the ship's systems](../SYSTEMS.md), a **brainstorm, not a design**. Everything here is an idea unless it says built, looks only or planned, and every number marked \* is a placeholder. [How to read it](../SYSTEMS.md#how-to-read-it).

What the crew breathes. This is the part of the ship where trouble already works: the recycler fails, the cabin's air runs down, and people put on tanks.

**On this page:** [Oxygen recycler and cartridges](#oxygen-recycler-and-cartridges) · [Rinse pump](#rinse-pump) · [Cabin air and blackouts](#cabin-air-and-blackouts) · [Air tanks](#air-tanks) · [Filling station](#filling-station)

## Oxygen recycler and cartridges

**State:** built; more causes are ideas · **Where:** Engine room, starboard wall · **Ticket or plan:** [#153](https://github.com/Seth-Ab/LooseCrew/issues/153), [#223](https://github.com/Seth-Ab/LooseCrew/issues/223)

**1. What it's for.** It keeps the cabin's air fresh. When it fails, the whole ship has two minutes of air, and after that whatever is on people's backs.

**2. Where it is, and what it needs and feeds.** On the engine room's starboard wall at z 17. It needs a fresh cartridge, and in stage 5 [power from the port bank](gravity-and-power.md#breaker-rooms). It feeds [the cabin's air](#cabin-air-and-blackouts). Spares are in [the workshop](guns-tools-and-living.md#workshop-bench-and-spares-shelf) and clean ones wait in [the filter store](guns-tools-and-living.md#the-seven-stores).

**3. Today.** Built: [`oxygen_recycler.gd`](../../scripts/ship/oxygen_recycler.gd) works while a fresh cartridge is in its socket. Its only two faults are "cartridge spent" and "no cartridge", and it only fails in the first contract's script or when the host presses F6. A spent cartridge can be [rinsed](#rinse-pump). Taking a good one out stops it too.

**4. Using it.** Take the spent cartridge out, carry a fresh one in, press E. The alarm stops and the air comes back in half a minute. All built.

**5. Upkeep.** Built: none. Idea: a cartridge lasts about six trips\*, and its rows go dark one by one, so the crew can see it coming. The small job is to swap it early and rinse the old one in peace.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Cartridge spent (built), in the socket | Its rows are black, and the lamp says so | None needed: the swap is the quick fix | Fresh cartridge (Filters, or the spares shelf), no tool |
| Intake choked with lint, at the grille underneath | It works but wheezes, and a sock-sized gray beard hangs from the grille | Pull the beard off by hand | New mesh (Filters), driver (Tools) |
| Fan belt off, behind the side plate | The motor hums, nothing blows, and the cartridge is still green | A mess hall apron string, tied tight, lasts one trip | New belt (Parts), driver (Tools) |
| No power, at the breakers | The lamp is dark, not red, and the port passage is dark too | A cord from another line: see [the line frame](information.md#line-frame) | Reset or change the breaker (Cables), driver (Tools) |
| Cracked drip tray, under the drum | A puddle, a gurgle, and the air smells of feet | Put a mug under it, and empty the mug | New tray (Parts), wrench (Tools) |

**9. The game: Feel for the pins.** A cartridge that goes in crooked works, but badly. Behind the socket are three spring pins you can't see. Hold E and turn the cartridge slowly with the mouse. Each pin gives a small click and a nudge when it drops, and going past it pops it out again. **Hard because** you work by feel and sound, and the air is going. **Done well,** all three hold and the cartridge lasts a third longer\*. **Done badly,** nothing stops: a plain swap still works, exactly as today, and just wears faster.

**10. Alone and with two.** Alone, it's a ten-second job at the end of a run across the ship. With two, one brings the spare while the other already has the old one out, and the handover at the socket is a small moment of its own.

**11. Without gravity, and in an alarm.** Without gravity you hold the rail beside it with one hand and the cartridge with the other, so taking the old one out first needs a place to let it float. In an alarm it's the usual cause, and a fresh filter glows green in the red light, which is built.

**12. Upgrades.** **Second socket** (idea): 600 cr\* at the yard. Two cartridges share the work, and one can be changed while the other runs. **Better mesh** (idea): made at the bench from two worn filters, lint takes twice as long. **Smell card** (idea): a gift from the cook, changes color a trip before the cartridge gives up.

## Rinse pump

**State:** built; faults are ideas · **Where:** Workshop, aft port corner · **Ticket or plan:** [#182](https://github.com/Seth-Ab/LooseCrew/issues/182), [#224](https://github.com/Seth-Ab/LooseCrew/issues/224)

**1. What it's for.** It makes a spent cartridge fresh by hand. It's the reason a crew without spares still has a way out.

**2. Where it is, and what it needs and feeds.** On the workshop's counter with the cradle, the tap and the hose. Today it needs nothing. Idea: it needs water from [the plumbing](new-systems.md#water-and-plumbing). It feeds [the recycler](#oxygen-recycler-and-cartridges).

**3. Today.** Built: [`rinse_pump.gd`](../../scripts/ship/rinse_pump.gd) is the ship's first game of timing. Ten good strokes clean a cartridge, in about 20 s done well and 45 s done badly. A second player on the hose widens the green. It works in an alarm, and the rinses stay on the cartridge.

**4. Using it.** Put the spent cartridge under the tap. Tap E on the pump to take the handle, then tap E again whenever the needle is in the green. Look away to let go. All built.

**5. Upkeep.** Idea: rinse water leaves scale in the pump\*. A good crew flushes it with vinegar (Pantry) every few cartridges, and it answers with a clean, fast swing.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Scale in the valve, in the pump's foot | The needle swings slower and shudders at the top | Hit the foot with the mallet (Tools) | Soak it: vinegar (Pantry), wrench (Tools) |
| Handle pin worn, at the hinge | The handle flops, and there's a click before each stroke bites | Tape it (Tools) | New pin (Parts), mallet (Tools) |
| Hose split, at the tap | It sprays whoever holds it, and the green doesn't get wider | Hold a thumb on the split, which is what the second player is for | New hose end (Air), snips (Tools) |
| No water, further up the pipe | Dry coughing, and the washroom's tap is dry too | A jug from the pantry gives four strokes | Fix [the plumbing](new-systems.md#water-and-plumbing): pipe length (Gas), wrench (Tools) |
| Gauge knocked off zero, on the dial | The needle rests above zero, and good strokes count as bad | Learn the new green | Set the needle: driver (Tools), new dial glass (Parts) if it's cracked |

**9. The game: Hit the green.** This is the built game, and the pattern for others: the needle swings, you push in the green. **Hard because** the window is short and you're usually running out of air. **Done well,** each stroke cleans a row. **Done badly,** a stroke is wasted and costs half a second. Nobody can fail for good. An idea to add: every fifth stroke the green jumps to the other side, so that experts stay awake.

**10. Alone and with two.** Built: alone it always works, and with a second player holding the hose the green is about twice as wide. It's the model for every "alone, but better with two" on this page.

**11. Without gravity, and in an alarm.** Built: with gravity off you do it while holding on to something. Idea: the dirty water leaves as black pearls, which drift across the workshop and have to be caught with a cloth, or everything smells for a trip. In an alarm it keeps working, on purpose.

**12. Upgrades.** **Second cradle** (idea): 200 cr\* at the depot, rinse two at once, with every stroke counting for both. **Warm water** (idea): once [heating](new-systems.md#heating-and-ice) exists, eight strokes do instead of ten\*. **Golden handle** (idea): earned with ten good strokes in a row, does nothing, and everyone knows whose it is.

## Cabin air and blackouts

**State:** built; leaks are planned · **Where:** The whole ship · **Ticket or plan:** [#183](https://github.com/Seth-Ab/LooseCrew/issues/183), [#279](https://github.com/Seth-Ab/LooseCrew/issues/279)

**1. What it's for.** One pool of air for everyone. When it's gone, people breathe from tanks, then hold their breath, then fall over.

**2. Where it is, and what it needs and feeds.** It isn't a place but it's in every room. [The recycler](#oxygen-recycler-and-cartridges) fills it. [Torn panels](cargo-and-hull.md#hull-rocks-and-torn-panels) (planned) and fires (planned) empty it. [The console](bridge.md#bridge-console) shows it.

**3. Today.** Built in [`life_support.gd`](../../scripts/ship/life_support.gd): full to empty in 120 s while the recycler is down, and back in 30 s. With no air and no tank you hold your breath for 15 s, black out, and wake in the mess three seconds later with nothing lost but what was in your hand. There are no leaks and no air per room.

**4. Using it.** Nothing to press. You read it on the bridge, hear it in people's voices, and decide when to put a tank on. **Idea:** a small paper streamer at every door that leans toward wherever the air is going.

**5. Upkeep.** Nothing about air itself wears, so upkeep is about where it leaks: door seals, window seals, the lift's belly doors. The small job is to go round with a wet finger. The streamers show it too.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Torn hull panel (planned, [#183](https://github.com/Seth-Ab/LooseCrew/issues/183)), any outer wall | A loud hiss, and dust streams to the hole | Patch foam (Tools) | Hull sheet and bolts (Parts), driver (Tools) |
| Perished door seal at the airlock, in the suit room | A soft whistle that stops when you lean on the door | A wet towel along the edge | New seal (Parts), driver (Tools) |
| Belly doors not quite shut, under the lift | Cold feet in the hold, and the platform rattles | Send the lift down and up again | New door seal (Parts), wrench (Tools), at a dock |
| Stale pocket behind shut doors, in the small rooms | Yawning, a candle-yellow haze, and the console still says 100% | Open the door and wave it with a tray | Clear the vent: mesh (Filters), brush (Tools), see [ducts](new-systems.md#air-ducts-and-vents) |
| Fire eating the air (planned, [#279](https://github.com/Seth-Ab/LooseCrew/issues/279)), at the fire | Smoke, and the level falls with no hiss | [Extinguisher](guns-tools-and-living.md#fire-extinguisher) | Burnt cable or part (Cables), snips (Tools) |

**9. The game: Follow the feather.** The console says air is leaking but not where. Somebody plucks a feather from a cabin pillow and lets go. It drifts toward the leak, slowly, round corners and under doors. Walk behind it without making a wind of your own: run, and it swirls. **Hard because** you're in a hurry behind something that isn't, and every door you open changes where it goes. **Done well,** it sticks flat to the hole and you foam over it. **Done badly,** it circles you, and you've found your own armpit.

**10. Alone and with two.** Alone, one feather and patience. With two, start from both ends of the ship and see where the feathers point: two lines cross at the leak.

**11. Without gravity, and in an alarm.** Without gravity the feather is perfect, because nothing else pulls on it, and you drift behind it in the same wind. In an alarm it's hard to see in the red light, so hold a lamp under it.

**12. Upgrades.** **Streamers** (idea): 80 cr\*, one per door, so any crew member can read the ship's drafts at a glance. **Air per room** (planned as a thought in PLAN.md, for breaches): the big one, with [doors and dampers](new-systems.md#fire-detection-and-shutoffs) that matter. **Oxygen readers** (planned, M4): the bridge sees who breathes from what.

## Air tanks

**State:** built; faults are ideas · **Where:** Air store and workshop · **Ticket or plan:** [#268](https://github.com/Seth-Ab/LooseCrew/issues/268)

**1. What it's for.** Ninety seconds of air on your back. Without them a failed recycler is a race against 120 seconds and one held breath.

**2. Where it is, and what it needs and feeds.** Four in [the air store](guns-tools-and-living.md#the-seven-stores) and two in the workshop, so one for each of six, each in a rack with a lamp. **Four racks are empty,** where a crew might want a tank near: two in the suit room, one in the hold and one in the engine room. They need [the filling station](#filling-station), and they're what [the suits](cargo-and-hull.md#suit-room-suits-and-airlock) will breathe outside.

**3. Today.** Built: [`air_tank.gd`](../../scripts/systems/air_tank.gd) holds 90 s. E with one in hand puts it on. You only draw on it once the cabin is empty, and its gauge shows what's left. [The filling station](#filling-station) fills one up again, and a save keeps each one's level.

**4. Using it.** E to pick it up, E again to wear it, E with empty hands to take it off. Hand it to a crewmate with E. All built.

**5. Upkeep.** Straps fray and valves weep a little in storage\*. The small job is to listen to each valve when you pass the shelf, and to put the empty ones at the left, which is the kind of rule crews invent and fight about.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Valve weeping, on the neck | The gauge falls on the shelf, with a faint hiss | Close it hard and use it first | New O-ring (Air), wrench (Tools) |
| Regulator sticks, under the valve | Breathing sounds like a duck, and the gauge drops twice as fast | Tap it on something. Everyone will tell you where | New regulator (Air), wrench (Tools) |
| Gauge lies, on the front | It says half, but the tank is light in the hand | Weigh it against another one | New gauge (Air), driver (Tools) |
| Strap torn, on the harness | It hangs off one shoulder and bangs into doorways | Tape (Tools), which pulls hairs | New strap (Air), snips (Tools) |
| Water in the bottle, at the bottom | It sloshes, and the air tastes of coins | Drain it upside down | Dry it out: charcoal bag (Filters), wrench (Tools) |

**9. The game: Slow breathing.** Panic empties a tank in 90 seconds. Calm makes it last. While you breathe from one, a soft ring grows and shrinks. Press on the in-breath and let go on the out-breath, in time, and you use a quarter less\*. Run and it speeds up. **Hard because** you're also fixing something, and the two rhythms fight. **Done well,** you have another twenty seconds. **Done badly,** nothing happens that wouldn't have anyway: ignoring it is today's game.

**10. Alone and with two.** Alone, breathe and work. With two and one tank, press E on each other to pass the mask: whoever has it breathes, whoever hasn't is holding their breath, and the pass takes a second. It's the funniest way to nearly die on this ship.

**11. Without gravity, and in an alarm.** Without gravity a tank with an open valve is also a small rocket, once. In an alarm the bands glow, which is built, and the blue is only ever used for air you can breathe.

**12. Upgrades.** **Bigger bottle** (idea): 250 cr\* at the depot, 150 s, and it doesn't fit through a crew hatch without turning sideways. **Twin mask** (idea): two people on one tank, a reward from a Distress call. **Whistle** (idea): 40 cr\*, screams at 15 s left, so your friends know before you say it.

## Filling station

**State:** built, one cradle; the game, faults and upgrades are ideas · **Where:** Air store, aft wall · **Ticket or plan:** [#282](https://github.com/Seth-Ab/LooseCrew/issues/282)

**1. What it's for.** It fills empty air tanks. Without it the ship's air tanks would be used up once and never again.

**2. Where it is, and what it needs and feeds.** On [the air store's](guns-tools-and-living.md#the-seven-stores) aft wall, opposite the bottles. It needs [the recycler](#oxygen-recycler-and-cartridges) to work (built). **Idea:** it also needs power from the port bank, and filling takes from the cabin's air. It feeds [the tanks](#air-tanks).

**3. Today.** Built, in its plain version ([#282](https://github.com/Seth-Ab/LooseCrew/issues/282)): [a cradle](../../scripts/ship/v2/fill_cradle.gd) for one air tank, with a gauge and a lamp, and [a valve](../../scripts/ship/v2/fill_valve.gd). It's free. The second cradle and three more gauges are looks behind a locked guard ([`store_air.gd`](../../scripts/ship/v2/store_air.gd)), and so are the compressor and the full bottles behind bars.

**4. Using it.** Built: E puts a tank in the cradle, and a tap of E opens the valve. An empty tank takes 25 s\*, and the valve shuts by itself when it's full. A tap shuts it sooner, and so does taking the tank out. **Idea:** clip the hose on and off by hand, and a tank takes a tenth of the cabin's air\*.

**5. Upkeep.** The compressor needs oil and a clean intake\*. The small job is to drain the water trap at its foot, with the tap that spits.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Intake filter black, on the compressor's side | It labors, runs hot, and tanks fill slowly from the start | Turn the filter round | New dust filter (Filters), no tool |
| Fill hose cracked, near the clip | Loud hiss at the clip, and it stops when you bend the hose the other way | Tape (Tools) | New breathing hose (Air), snips (Tools) |
| Drive belt slipping, behind the guard | A squeal at the start of every fill, then it catches | Vinegar on the belt. It stinks | New belt (Parts), driver (Tools) |
| Relief valve open too early, on top | A sharp pop at three quarters, every time | Hold it down with a thumb, and get told not to | New spring (Air), wrench (Tools) |
| Water trap full, at the foot | Gurgling, and tanks come out wet | Drain it on somebody's boots | Clean the trap: brush (Tools), new O-ring (Air) |

**9. The game: Stop on the line.** Open the valve and the needle climbs, but it's late: hot air reads high, then settles as it cools. Fill fast and you hit full early, then find the tank at 80% a minute later. Fill slowly and you're there all day. The best way is fast, wait, and a short top-up right onto the line. **Hard because** you have to believe the tank and not the needle. **Done well,** it holds 105%\*. **Done badly,** the relief valve pops, the crew laughs, and you start from three quarters.

**10. Alone and with two.** Alone, one tank after the other. With two, one runs the valve while the other brings, clips and carries, and four tanks take half the time.

**11. Without gravity, and in an alarm.** Without gravity the tank must be strapped in its cradle, or the filling hose dances with it. While the recycler is down it doesn't fill, and stops if it was filling (built), so topping up is a job for calm minutes.

**12. Upgrades.** **Two clips** (idea): 300 cr\* at the depot, fills two at once. **Cooling jacket** (idea): from [the cooling loop](new-systems.md#cooling), the needle tells the truth. **Station cylinder** (idea): a big bottle bought full at a depot for 60 cr\*, for three tanks without touching the cabin's air.
