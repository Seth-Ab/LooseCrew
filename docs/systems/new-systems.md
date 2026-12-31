# New systems

> Part of [the ship's systems](../SYSTEMS.md), a **brainstorm, not a design**. Everything here is an idea unless it says built, looks only or planned, and every number marked \* is a placeholder. [How to read it](../SYSTEMS.md#how-to-read-it).

None of this works yet. Fourteen proposals, in the same depth as the systems aboard. Each begins with why it would make the game better, and none of them needs a moved wall. **Three have had a finished room since the playtest of 2026-12-30:** the servers (the computer room), cooling (the coolant room) and the radio (the comms room). The rooms are only looks until stage 5, and each has a hatch marked for its repair.

**On this page:** [Server room](#server-room) · [Cooling](#cooling) · [Generator](#generator) · [Air ducts and vents](#air-ducts-and-vents) · [Water and plumbing](#water-and-plumbing) · [Heating and ice](#heating-and-ice) · [Sensors and the dish](#sensors-and-the-dish) · [The radio](#the-radio) · [Fire detection and shutoffs](#fire-detection-and-shutoffs) · [Cargo clamps and live cargo](#cargo-clamps-and-live-cargo) · [Waste chute](#waste-chute) · [Sick bay](#sick-bay) · [Ship's pests](#ships-pests) · [Repair robot](#repair-robot)

## Server room

**State:** the room is looks only; how it works is an idea · **Where:** Computer room, off the starboard passage · **Ticket or plan:** PLAN 5B

**1. What it's for.** The ship's thinking. **Why it would be good:** it gives information a body. When the ship is clever there's a warm, howling reason for it, and when she's stupid you can go and fix that. It helps with plotting, finding causes, early warnings, job offers, doors and aiming. **Without it everything can still be done by hand,** only slower or with less warning.

**2. Where it is, and what it needs and feeds.** The ship's computer room, the only tidy room aboard. It needs [the starboard bank](gravity-and-power.md#breaker-rooms), [lines](information.md#line-frame), and [cooling](#cooling). It feeds every screen aboard.

**3. Today.** Looks only ([`computer_room.gd`](../../scripts/ship/v2/computer_room.gd)): two cabinets with turning tape reels, a CORE BAY between them with its circuit boards pulled out, a MAINFRAME wall of blinking lamps, and a console with a stool. Slots along the floor already look like cooling. The CORE BAY is where the repair is marked, and the best place for the modules below.

**4. Using it.** **Three rows in the CORE BAY, two slots each: six slots.** Modules are items the size of a cartridge, and there are more of them than slots. You plug in what this trip needs. **PLOT** warns when a course is a bad idea. **DIAG** makes terminals name the cause and not only the symptoms. **ROCKS** doubles the warning. **BROKER** finds one more job. **DOORS** opens doors by themselves. **GUNNER** draws a lead on the sight. **WEAR** says what will break next. **COOK** knows what's in the pantry. **They have opinions, not answers.** Every line comes with how sure they are: "PUMP BELT. 70%." And **neighbors in one row gossip:** ROCKS beside PLOT suggests a thinner lane. DIAG beside WEAR blames the same machine for everything. DOORS beside GUNNER is something you only do once.

**5. Upkeep.** Fans swallow dust, the racks heat the room, and modules get odd with age: they repeat themselves, or grow fond of one answer\*. The small job is to brush the fans, and to restart the oldest module before a big trip, not during one.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Overheating, in a rack | A howl that climbs, hot air in the door, and everything on screens comes late | Open the door and take one module out | Clear the [cooling line](#cooling): coolant (Gas), wrench (Tools) |
| Fan stopped, on the back of a rack | **Silence** from one rack, while its lamps still run. The scariest sound here is none | A tray waved by hand, or the mess hall's fan | New fan (Parts), driver (Tools) |
| Crashed job, in one module | All of its lamps stand still, in a pattern. The other modules are fine | Do without it | Restart it, below. No part, boot key (Tools) |
| Dead module, in a slot | No lamps at all, and it's cold | Ask a person | New module (Cables), or a mended one from the bench, driver (Tools) |
| Corrupted disk, in the drawer | Nonsense with great confidence: "GOAT IN COURSE 98%" | Believe the opposite. It works surprisingly often | Sort the disks, below. New disk (Cables), no tool |
| No power, at the starboard bank | The whole room is dark, and the stabilizer is winding down | Everything by hand, as on day one | Breaker (Cables), driver (Tools). See [breakers](gravity-and-power.md#breaker-rooms) |
| Cord out, on the line frame | It's thinking, busily, and nobody hears it: one screen has its last word | Read the module's own small lamps | Plug it in: cord (Cables), tester (Cables) |

**9. The game: Wake them in order.** A cold start draws heat like a stove. Each module has a row of lamps, and before it boots it blinks a pattern that says who it waits for: two short blinks, "after slot two". Work out the order, and start them one by one. Each one that starts drives the heat up. Two vent flaps bring it down, and open flaps let in dust, which the next one will choke on. **Hard because** you're reading, waiting and airing at the same time, and the right moment to start the next is a little before it's safe. **Done well,** all six are up in half a minute, and they're "fresh": 10% surer\* for this trip. **Done badly,** it cuts out, with a sad falling whistle, and you begin again from the coolest one. **The second game is the jury:** three modules name three causes. Two of them agree, and one of them is sick. But which? Ask each something you already know ("Is gravity on?"), throw out the liar, and take what's left. **The third is the drawer:** disks jumbled by a knock, each with half a picture on its edge. Slide them until the picture is whole. It's a drawing by whoever ran this ship before, a new one each time.

**10. Alone and with two.** Alone, boot fewer: three modules never overheat, and three are plenty. With two, one starts and the other rides the flaps, or stands at a terminal in the passage and reads out what the ship believes at the moment. With three, someone fans.

**11. Without gravity, and in an alarm.** Without gravity hot air doesn't rise, so it sits round the rack like a ball, and only a fan or your own flapping moves it. In an alarm DIAG is worth its slot ten times over, if someone thought to plug it in. **The rule that must never break: it may be late, blank, unsure or silly, but it never stops anything from being done by hand, and it never strands a crew.** Fuel, reach and air are never its opinion. Those numbers come from [the console](bridge.md#bridge-console), and are right.

**12. Upgrades.** **Fourth row** (idea): 800 cr\* at the yard, two more slots, and one more copper bar's worth of heat. **Better cooling** (idea): 300 cr\*, a pipe to the radiators, so the fans only whisper. **Odd modules** (idea): from quests and wrecks. A customs computer that knows every form. A liner's butler that announces visitors. A chess program that joins the jury and is always the sick one. **A name** (idea): after twenty trips, it asks for one.

## Cooling

**State:** the room and the radiators are looks only; how it works is an idea · **Where:** Coolant room, off the aft passage, and a loop to the roof · **Ticket or plan:** PLAN 5B

**1. What it's for.** It carries heat away. **Why it would be good:** heat is the price of doing too much at once, and you can see and feel it coming. It ties engines, guns and servers together without another alarm. Without it things run hot: slower first, then off.

**2. Where it is, and what it needs and feeds.** From the coolant room, against the engine room. The pipes run along the starboard passage, where three already hang under the ceiling, and up to the louvred radiators on the roof. It takes heat from [the thrusters](engines.md#thrusters), [the stabilizer](gravity-and-power.md#gravity-stabilizer), [the guns](guns-tools-and-living.md#gun-rooms) and [the servers](#server-room), and gives some to [the heating](#heating-and-ice).

**3. Today.** Looks only. [`coolant_room.gd`](../../scripts/ship/v2/coolant_room.gd) has two tanks with sight glasses, a window of glowing coolant, a pump with a turning flywheel, a MANIFOLD with four gauges, and a filter hatch where the repair is marked. The roof has radiator bays, and the starboard passage has pipes, one of them leaking into a bucket ([`v2_hull.gd`](../../scripts/ship/v2/v2_hull.gd), [`starboard_passage.gd`](../../scripts/ship/v2/starboard_passage.gd)).

**4. Using it.** **Idea:** four valves on the MANIFOLD, one under each gauge, which goes from blue to red. Open the way from what's hot to the roof. There's only enough coolant for two hot things at a time.

**5. Upkeep.** Coolant seeps, and that bucket in the passage is how you know\*. The small job is to pour the bucket back in at the top, which has gone on for years.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Coolant low, at the tank | A gurgle in all the pipes, and every gauge creeps up together | Pour in anything wet. Tea works | Coolant (Gas), funnel (Tools) |
| Pump tired, in the coolant room | The pipe out is hot, the pipe back is cold, and nothing moves | Shake the pipe | New impeller (Parts), wrench (Tools) |
| Louver stuck shut, on the roof | One radiator pings, and its pipe comes back as hot as it went | Use the other radiator | Free it from the hatch: prybar and grease gun (Tools), new hinge (Parts) |
| Clamp leaking, in the starboard passage | It's the bucket. It fills twice as fast | A bigger bucket | New clamp (Gas), driver (Tools) |
| Air lock, at the highest bend | Knocking overhead, like someone wanting in | Knock back, with the mallet (Tools) | Bleed it: bleed key (Tools), new washer (Air) |

**9. The game: Switchyard.** Heat goes round the loop in lumps you can see: a red glow that travels along the pipe. At each of four junctions you throw a flap: left to the roof, right to where it's cold, straight on to somebody else's problem. Two lumps at one junction make a bigger one. **Hard because** you have to throw the flap for the next lump before the last has gone through. **Done well,** the hot ones reach the roof and leave with a hiss, and the cabins get a warm one on purpose. **Done badly,** the pantry's cold box is now an oven.

**10. Alone and with two.** Alone, you run the two junctions that matter and let the rest go round again. With two, one on each side of the ship, shouting colors.

**11. Without gravity, and in an alarm.** Without gravity bubbles collect in the pump, so it needs a spin now and then. In an alarm the loop goes on by itself for a minute on what's in the pipes.

**12. Upgrades.** **Second radiator** (idea): 450 cr\* at the yard, three hot things at once. **Heat store** (idea): 200 cr\*, a drum of salt that swallows one lump and gives it back when it's cold. **Glass junctions** (idea): 60 cr\*, you see the lumps coming from further off.

## Generator

**State:** looks only; how it works is an idea · **Where:** Engine room, aft to starboard · **Ticket or plan:** none

**1. What it's for.** It makes the power that [the breakers](gravity-and-power.md#breaker-rooms) hand out. **Why it would be good:** today "power" would come from nowhere. A machine for it gives the dark a cause and an address. Without it the ship has what's in [the battery](gravity-and-power.md#emergency-battery).

**2. Where it is, and what it needs and feeds.** In the engine room, aft to starboard, where a machine with a slowly turning flywheel already stands. It turns with [the thrusters](engines.md#thrusters), or by itself on a little [gas](engines.md#gas-tanks-and-fuel-cells). It feeds the four banks through five copper bars.

**3. Today.** Looks only: a generator with a flywheel that turns ([`engine_machinery_v2.gd`](../../scripts/ship/v2/engine_machinery_v2.gd)). It makes nothing, and the ship simply works.

**4. Using it.** **Idea:** a flywheel as tall as a person, a clutch pedal, a crank and one big dial. While engines run it runs. Parked, or with all of them stopped, it needs a start and sips half a gas\* a minute.

**5. Upkeep.** The belt stretches and the bearings sing\*. The small job is a drop of oil on each end and a hand on the housing, to know what "normal" feels like.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Belt slipping, on the wheel | A squeal when the lift starts, and lamps dim with it | Vinegar on the belt | New belt (Parts), wrench (Tools) |
| Brushes worn, at the back | Lamps flutter all over the ship, all together | Turn the brush holder a bit | New brushes (Cables), driver (Tools) |
| Governor sticky, on top | It hunts: the note goes up and down, and so does the light | A finger on the governor's arm | Clean it: vinegar (Pantry), brush (Tools), oil (Pantry) |
| Bearing going, on one side | A rumble low down, and a warm smell | Grease, and fewer loads | New bearing (Parts), jack and grease gun (Tools) |
| Clutch worn, at the pedal | The wheel turns, but the dial doesn't move | Press harder | New clutch plate (Parts), wrench (Tools) |

**9. The game: Drop the clutch.** To start it cold, crank the wheel until it hums, then drop the clutch at the right moment: the wheel's swing has to throw the engine over. Too early and it stalls with a kick. Too late and your arm gives out and it slows down again. **Hard because** each crank turn adds less than the last. **Done well,** it catches at once, and all the lamps in the ship breathe in. **Done badly,** the crank kicks, and you sit on the floor.

**10. Alone and with two.** Alone, crank, let go, one step, stamp. With two, one cranks while the other has a foot over the pedal, and it goes much higher. This is a good first job for a new crew member: "When I say."

**11. Without gravity, and in an alarm.** Without gravity cranking turns the cranker, so hook a foot under the bar. In an alarm its note is the ship's pulse. If it changes, everybody looks up.

**12. Upgrades.** **Heavier wheel** (idea): 400 cr\*, carries the ship through ten seconds of nothing. **Self-starter** (idea): 350 cr\*, a button. Keep the crank. **Pedal set** (idea): somebody's bicycle, from a colony. Ten minutes of pedalling makes a pot of coffee.

## Air ducts and vents

**State:** idea · **Where:** Between all rooms, in the ceilings · **Ticket or plan:** none

**1. What it's for.** They move the air about. **Why it would be good:** if air ever counts per room, ducts are how a crew plays with it: smoke out here, fresh air in there, a smell to a friend's cabin. Without them each room lives on what it has.

**2. Where it is, and what it needs and feeds.** In the ceilings and slopes, with a grille in each room and four hand flaps in the passages. They carry what [the recycler](air.md#oxygen-recycler-and-cartridges) makes, spread [smoke](#fire-detection-and-shutoffs) and warmth ([heating](#heating-and-ice)), and are the main road for [pests](#ships-pests).

**3. Today.** Nothing works. Vents and round ducts are on many walls as looks from [`v2_panels.gd`](../../scripts/ship/v2/v2_panels.gd) and [`worn_kit.gd`](../../scripts/ship/worn_kit.gd). Today all the air aboard is one pool.

**4. Using it.** **Idea:** a flap handle at each corner of the loop, and a pull chain on each room's grille. A ribbon on the grille shows which way it blows.

**5. Upkeep.** Dust, lint and one sock\*. The small job is to pull the ribbon free and shake it.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Grille blocked by lint, in a room | The ribbon hangs limp, and the room smells of its owner | Take the grille off | Brush (Tools), new mesh (Filters) |
| Flap stuck, in a passage | Its handle turns, and the ribbons next to it don't change | Bang the duct | New flap spring (Parts), driver (Tools) |
| Duct split by a knock, over a ceiling | A flutter overhead, and warm air where nobody wants it | Tape (Tools) | Sheet and clips (Parts), rivet gun (Tools) |
| Fan off its shaft, at the recycler | A rattle, then ribbons limp all over the ship | Leave the doors open | New fan (Parts), driver (Tools) |
| Something lives in there, further along | Scratching that moves. See [pests](#ships-pests) | Bang on it, and it moves on | Trap from the bench (Tools), crumbs (Pantry) |

**9. The game: Blow it through.** A room is full of smoke. Each handle turns its own flap **and** the two next to it. So opening the way for the smoke closes it somewhere else. Find the set of pulls that makes one clear road from the smoke to the airlock, and none through the cabins. **Hard because** you fix one end and spoil the other. There's always an answer in four pulls or less. **Done well,** it goes with a whoosh, and all the ribbons point one way. **Done badly,** the smoke visits the mess.

**10. Alone and with two.** Alone, watch the ribbons and think. With two, one is at the handles and one walks under the ribbons and says where it's going, or where it smells.

**11. Without gravity, and in an alarm.** Without gravity smoke doesn't rise, it hangs where it is, so the ducts are the only way to get rid of it, and the ribbons are easy to read. In an alarm all flaps can be reset with one red cord on the landing.

**12. Upgrades.** **Bigger fan** (idea): 250 cr\*. **Duct crawl** (idea): a yard job, 500 cr\*: one duct between the hold and the bridge that's wide enough for one person, no jetpack, no dignity. **Scented filter** (idea): from the pantry. Pine, supposedly.

## Water and plumbing

**State:** idea · **Where:** Washroom, galley, workshop · **Ticket or plan:** none

**1. What it's for.** Water for the shower, the galley and the rinse pump. **Why it would be good:** water is the friendliest disaster. It goes downhill to places with electricity in them, and it floats in balls when the gravity's off. Without it the crew is thirsty, dirty, and can't rinse a cartridge.

**2. Where it is, and what it needs and feeds.** The tank would be in the slope over the pantry, where it's highest. Pipes go down to the washroom, the galley, and through the deck to the workshop. The drain runs aft over the breaker room, because of course it does. It needs [heat](#heating-and-ice), or it freezes, and it troubles [the starboard breakers](gravity-and-power.md#breaker-rooms) when it leaks.

**3. Today.** Nothing works. [`washroom.gd`](../../scripts/ship/v2/washroom.gd), [`mess_hall.gd`](../../scripts/ship/v2/mess_hall.gd) and the workshop have taps, basins and pipes to look at. The rinse pump's water is only in its sound and words.

**4. Using it.** **Idea:** one tank with a sight glass, filled at any depot. Three shutoff taps, one for each place. The waste goes to a drum that somebody empties ([the chute](#waste-chute)).

**5. Upkeep.** Washers wear, pipes scale up\*. The small job is to turn off a dripping tap properly. The one in the washroom needs a special twist, and the twist is passed on by word of mouth.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Burst pipe, in a wall or ceiling | A hiss, a wet fan on the wall, and steam if it's the hot one | Tape and a hand (Tools) | New length (Gas), wrench (Tools), with its tap shut |
| Blocked trap, under a sink | It empties slowly, burps, and smells | Hot water and hope | Plunger (Tools), soda and vinegar (Pantry) |
| Frozen line, along the hull | Nothing comes, and the pipe has a white coat | A warm towel, for a while | Lag it: felt (Parts), tape (Tools). See [ice](#heating-and-ice) |
| Tank low, over the pantry | It spits air, in all three places at once | Shorter showers, no rinsing for fun | Fill it at a depot, or melt ice: bucket (Tools), ice from the hull, jugs (Pantry) |
| Leak onto a breaker, over the starboard bank | A room trips whenever somebody showers | Nobody showers | Seal the joint: seal (Parts), wrench (Tools), and dry the bank |

**9. The game: Beat the water.** A piece of the pipe is gone and there are six bits on the floor: straight ones, bends, one with a crack. Somebody opened the tap too early, and the water is on its way: you hear it coming along the wall. Lay the bits so that they join, and turn each to fit. **Hard because** the water needs ten seconds, and one bit leaks if you don't look at it first. **Done well,** it goes through with a happy gurgle. **Done badly,** you get a shower. The water stops when you shut the tap, and you can take all the time you like for the second try.

**10. Alone and with two.** Alone, shut the tap first and there's no hurry at all. That's what a sensible person does. With two, one is at the tap in the next room, and how well they listen decides who gets wet.

**11. Without gravity, and in an alarm.** Without gravity a leak becomes a ball that grows, wobbles and wanders. Push it with a tray, steer it into a bucket or a friend. It mustn't get to a breaker. In an alarm the tank's tap can be shut from the landing.

**12. Upgrades.** **Bigger tank** (idea): 200 cr\*. **Hot water** (idea): from [the cooling loop](#cooling), free heat, 150 cr\* in pipes. **Hose point in the hold** (idea): 80 cr\*, washes down goats.

## Heating and ice

**State:** idea · **Where:** Every room; ice forms at the hull · **Ticket or plan:** none

**1. What it's for.** To keep people, pipes and doors from freezing. **Why it would be good:** cold is slow, quiet trouble that you see on your breath, and it changes how rooms look. Ice is something to hit. Without heat, things get stiff and slow, and nobody dies of it.

**2. Where it is, and what it needs and feeds.** A radiator in each part of the ship, fed by [the crew bank](gravity-and-power.md#breaker-rooms) or by warm lumps from [the cooling loop](#cooling). The outer rooms get cold first: cabins, guns, the airlock.

**3. Today.** Nothing exists, and it's never cold. The suits look warm.

**4. Using it.** **Idea:** one wheel for each deck: off, low, warm. It's one of the first things to switch off to save power, and that works for about five minutes\*.

**5. Upkeep.** Radiators collect dust and socks to dry. Air gets into them, so they gurgle\*. The small job is to bleed one with its little key.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Radiator full of air, in a room | Warm at the bottom, cold on top, and it talks | Kick it | Bleed key (Tools), new washer (Air) |
| Ice on the belly doors, under the lift | The lift groans and turns back | Again, with feeling | Chip it: prybar (Tools), salt (Pantry) |
| Ice in a line, along the hull | One machine is weak after every stop in the shade | Hot water from the galley | Lag it: felt (Parts), tape (Tools) |
| Thermostat wrong, on the landing | It's tropical, and the wheel says "low" | Open a cabin door | New thermostat (Cables), driver (Tools) |
| Heater breaker shed and forgotten, in the crew bank | You can see your breath in all cabins, on both sides | Blankets | Switch it back on. No part, meter (Cables) if it won't stay |

**9. The game: Find the crack line.** Ice doesn't break where you hit it, but along lines inside it. Tap it with the bar's end and listen: a dull tap is thick, a high one is near a line. Then hit along the line, and a whole plate comes off at once. **Hard because** what's under it is a pipe. **Done well,** three blows, one big satisfying slab, and ice for the drinks. **Done badly,** you make snow, for a while. If you hit the pipe, it's [the plumber's](#water-and-plumbing) turn.

**10. Alone and with two.** Alone, tap, listen, hit. With two, one holds a warm lamp to the spot, and the lines show as white threads. The other one hits and enjoys it.

**11. Without gravity, and in an alarm.** Without gravity, slabs fly off and keep going, so tie the big ones or catch them. In an alarm heat is the first thing nobody misses. Cold after an alarm is what people forgot to switch back on.

**12. Upgrades.** **Warm floors** (idea): 200 cr\* for the crew deck. **Lagging** (idea): 100 cr\* of felt, and a quiet hour behind panels: no more frozen lines on one side. **Stove in the mess** (idea): from a colony. Burns anything, makes everyone sit in one place.

## Sensors and the dish

**State:** idea; dish is planned, its look is built · **Where:** On the roof, worked from the bridge · **Ticket or plan:** [#47](https://github.com/Seth-Ab/LooseCrew/issues/47), [#49](https://github.com/Seth-Ab/LooseCrew/issues/49), PLAN M4

**1. What it's for.** Eyes and ears for what's outside. **Why it would be good:** it gives the bridge something to find and not only something to read, and it makes the way there matter. Without it you see rocks when they're in the window.

**2. Where it is, and what it needs and feeds.** The dish is on the hull's fore hump, over the crew deck's landing. It'd be worked from [the bridge's fore desk to starboard](guns-tools-and-living.md#engine-station-and-the-bridges-second-desk), or from the scope in the comms room. It needs [the bow bank](gravity-and-power.md#breaker-rooms), and feeds [the chart](bridge.md#star-chart), [the console](bridge.md#bridge-console), [the radio](#the-radio) and job offers.

**3. Today.** The dish, two masts and a feed horn are on the hull as looks ([`v2_hull.gd`](../../scripts/ship/v2/v2_hull.gd)). [#49](https://github.com/Seth-Ab/LooseCrew/issues/49) asks what the dish is for. Thermal and oxygen readers are planned for M4.

**4. Using it.** **Idea:** two crank wheels, one for round and one for up. A small scope shows a hill of noise with a peak somewhere. Find it, and you've got rocks two minutes ahead\*, a strange signal, or the client's real voice.

**5. Upkeep.** Bearings freeze and the dish gets dented\*. The small job is to turn it all the way round once, after every rocky lane, and feel where it catches.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Dish knocked off its mark, on the roof | Everything it finds is a hand's width beside where it is | Correct in your head | Zero it on a known star: wrench (Tools), shims (Parts) |
| Bearing frozen, under the dish | One wheel won't turn, the other does | Wait for a sunny side | Grease (Parts), grease gun (Tools), at a hatch over the landing |
| Feed line wet, down the mast | A crackle when it's warm, and none when it's cold | Listen between crackles | New line (Cables), tape (Tools) |
| Scope drifting, on the desk | The hill walks slowly to the right, even with the dish locked | Follow it | New tube (Cables), driver (Tools) |
| A bird's nest, in the dish | A small, regular shadow in every picture. It isn't a bird | Leave it. It's nice to have company | Move it: gloves and long hook (Tools), crumbs (Pantry) |

**9. The game: Two wheels.** One hand turns the dish round, the other turns it up. To follow something that crosses the sky at a slant you need both at once, at different speeds, like drawing a circle on that old toy with two knobs. Keep the dot on the thread. **Hard because** your hands want to do the same thing. **Done well,** you get the whole message, or the whole rock field on the chart. **Done badly,** you get pieces, and pieces are often more interesting.

**10. Alone and with two.** Alone, W and S for one, A and D for the other. With two, a wheel each, and neither can blame the wheel.

**11. Without gravity, and in an alarm.** Without gravity it's the same, if you hold the desk. In an alarm it goes on listening, and one of the good chains begins here: the only one who knows help is close is the one at the dish.

**12. Upgrades.** **Bigger dish** (idea): 500 cr\* at the yard, sees one lane further. **Thermal eye** (planned as thermal sensors): also points inward, at hot breakers. **Recorder** (idea): 80 cr\*, plays a signal back, slower, and there are words in it.

## The radio

**State:** the room is looks only; how it works is an idea · **Where:** Comms room, off the suit room · **Ticket or plan:** PLAN 5B for the room

**1. What it's for.** To talk to anyone who isn't aboard. **Why it would be good:** the people in the contracts get voices, distress calls get urgent, and the bridge gets a job that's about people. Without it jobs are text, as now.

**2. Where it is, and what it needs and feeds.** In the comms room, beside [the patch panel](information.md#patch-panel), which can send it to any room with a box. So the bridge takes a call without leaving its seat, once somebody has joined the two. It needs [the dish](#sensors-and-the-dish) for far places and [the bow bank](gravity-and-power.md#breaker-rooms).

**3. Today.** Looks only ([`comms_room.gd`](../../scripts/ship/v2/comms_room.gd)): two receivers with tuning scales, a round scope with a moving green line, meters, a hand microphone, a headset, and an ANTENNA FEED up through the ceiling. A hatch on the aft wall marks where the repair will be. The mess has a small radio on its bookcase ([`mess_hall.gd`](../../scripts/ship/v2/mess_hall.gd)). Clients speak only in one line of text at [the terminal](bridge.md#contract-terminal-docket-and-shop).

**4. Using it.** **Idea, in two steps.** **First you only hear.** Hold E on a dial and turn it: static, a weather report for somewhere else, a tug's crew arguing, and now and then something useful, such as rocks in the next lane or what they pay at the yard. The scope shows how close you are: the line gets calm where someone is talking. **Later you answer.** A lamp blinks, somebody takes the microphone, and there are three or four short answers to pick from, or simply hang up. Clients call halfway with news. Tugs haggle. Strangers want to know if you're using that thruster. All of it is text on the scope's foot as well as sound, so it can begin before there are any voices.

**5. Upkeep.** The microphone's cord stretches until it reaches the suit room\*, and the tubes grow tired. The small job is to hang up properly, or the client hears what you think of him.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Microphone off its cradle, on the ledge | Nobody has called for ages. How nice | Enjoy the quiet | Hang it up. New hook spring (Parts), driver (Tools) |
| Off frequency, on the dial | Everyone sounds like a duck | Talk to ducks | New crystal (Cables), driver (Tools) |
| Dish pointing elsewhere, on the roof | It's fine near a port and dead a parsec out | Climb and turn it by hand | See [the dish](#sensors-and-the-dish): wrench (Tools), grease (Parts) |
| Microphone wet, on its cradle | They say "what?" and you hear them well | Shout | New capsule (Cables), driver (Tools) |
| Two calls on one line, at the patch panel | The goat farmer is talking to the inspector. It's going well | Listen | Pull the cord that joins them, at [the patch panel](information.md#patch-panel). No part |

**9. The game: Say again.** A message comes in with holes in it: "...dock at ...teen, mind the ...ates." You can ask for one word again, three times. Then write it down on the pad by picking from the words you think you heard. **Hard because** "goats" and "gates" are the same through static, and the ship is shaking. **Done well,** you dock at the right berth, and there's a tip. **Done badly,** you're at berth sixteen with a surprised stranger, and that can be the better story.

**10. Alone and with two.** Alone, listen twice. With two, one listens and one writes, and what's on the pad in the end is nobody's fault. In a crew with voice chat, the listener can only repeat what they hear.

**11. Without gravity, and in an alarm.** Without gravity the microphone floats up to your ear by itself, once. In an alarm the first thing the radio does is ring, and it's always someone selling something.

**12. Upgrades.** **Answering** (idea): 200 cr\*, the second step above, and level 2 of [the patch panel](information.md#patch-panel). **Better aerial** (idea): 200 cr\*, one lane further. **Address book** (idea): numbers of people you've helped. Some come when you call. **Second handset** (idea): 60 cr\*, for the galley, so that the cook can argue with suppliers.

## Fire detection and shutoffs

**State:** idea; fires are planned · **Where:** Every room, worked from the passages · **Ticket or plan:** [#279](https://github.com/Seth-Ab/LooseCrew/issues/279)

**1. What it's for.** To notice a fire early, and to take its air away. **Why it would be good:** it gives [doors](cargo-and-hull.md#doors) and [ducts](#air-ducts-and-vents) a reason, and gives a crew without an extinguisher a slower way that always works, which [#279](https://github.com/Seth-Ab/LooseCrew/issues/279) asks for. Without it you smell it first.

**2. Where it is, and what it needs and feeds.** A smoke eye in each room, and a shutoff handle outside each door on the passage side. It needs [the breakers](gravity-and-power.md#breaker-rooms) for the eyes, and nothing for the handles.

**3. Today.** Nothing exists. The landing has a red call box and a fire blanket's place, as looks ([`landing_v2.gd`](../../scripts/ship/v2/landing_v2.gd)). Fires are planned ([#279](https://github.com/Seth-Ab/LooseCrew/issues/279)) and wait for an owner's decision.

**4. Using it.** **Idea:** the console says "SMOKE, FILTERS" some seconds before flames. Get everyone out, shut the door, pull the handle. The fire's air is gone after about 20 s\*, and so is the room's: it needs a minute before anyone can breathe there again.

**5. Upkeep.** Eyes get dusty and see fires in steam\*. The small job is to blow on each one, and to test one a trip with a burnt slice of toast.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Dusty eye, on a ceiling | "SMOKE, WASHROOM" at every shower | Shower caps for the eye. Take it off again! | Brush (Tools), new lens (Parts) |
| Handle's cable stretched, outside a door | It pulls without weight, and you can still hear air moving inside | Stuff the grille with a wet towel | New cable (Cables), wrench (Tools) |
| Door doesn't seal, at the foot | A line of light under the door, and smoke through it | Towel along the floor | New door seal (Parts), driver (Tools) |
| Eye's line crossed, in the cable store | It says GALLEY, and the galley only smells of the gas store | Trust your nose | Sort the cords: tester (Cables) |
| Bell dead, on the landing | The lamp blinks and nobody comes | Bang a pan | New bell coil (Cables), driver (Tools) |

**9. The game: Shut it behind you.** Three things feed the fire: the door, the grille and the duct's flap in the next passage. All three have to be shut within one breath of each other, or it flares again where air still comes in. Plan the way first: the ship is a loop, so one direction is always better. Then run. **Hard because** closing the wrong one first pushes the smoke to where you have to go next. **Done well,** it's out before the extinguisher would have been empty. **Done badly,** it flares up, you've lost ten seconds, and you know a better way round now.

**10. Alone and with two.** Alone, it can be done by someone who knows the ship. With two, one goes each way round the loop and you meet at the last handle. And **count heads** before pulling: the handle asks if anyone's inside by showing how many are still breathing in there.

**11. Without gravity, and in an alarm.** Without gravity a fire starves by itself more quickly, since the smoke stays round it, and it's a good moment to wait with the door shut. In an alarm the smoke eyes are what turned it on. Nobody can be locked in: from inside, a door always opens.

**12. Upgrades.** **Better eyes** (idea): 60 cr\* a room, five more seconds. **Red cord** (idea): 300 cr\* at the yard, on the landing, shuts one deck's grilles at once. **Fire drill** (idea): costs nothing. A stopwatch, three people running, and a time chalked on the wall.

## Cargo clamps and live cargo

**State:** idea; the jobs exist as text · **Where:** Hold, along the port wall · **Ticket or plan:** PLAN M4

**1. What it's for.** Cargo that needs something: to be held, powered, cooled, vented or fed. **Why it would be good:** [the contracts](bridge.md#contract-terminal-docket-and-shop) already promise it. The seeds must stay frozen, the drums want venting, and the goats won't stay in their crates. This makes those rules real. Without it a goat is a box.

**2. Where it is, and what it needs and feeds.** Four places along the hold's port wall, each with a floor clamp, a power socket, a cold pipe and a hook for a feed bag. They need [the starboard bank](gravity-and-power.md#breaker-rooms), [cooling](#cooling) and [the pantry](guns-tools-and-living.md#pantry).

**3. Today.** Nothing works. `assets/contracts/` has goats, seeds, drums, a glass sheet, a passenger and more, with rules such as "Vent them on the way", but only the first contract's crate is ever loaded ([`contract_events.gd`](../../scripts/systems/contract_events.gd)).

**4. Using it.** **Idea:** set the crate on the clamp and step on the pedal: it bites. Then connect what the label asks for. Each crate has one big, silly dial with a green part and a face that gets less and less happy.

**5. Upkeep.** Clamps bend, sockets collect straw\*. The small job is to step on every pedal once before loading, and look at the jaws.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Clamp's jaw bent, in the floor | It bites on one side, and the crate turns on it | Lean on it. Wedge a board in | Straighten it: mallet and vise (Tools), new jaw (Parts) |
| Power socket tripped, at the starboard bank | The freezer's dial starts to climb, and its hum has stopped | Run a cord from the workshop | Breaker (Cables), driver (Tools) |
| Vent stuck, on a drum | It whistles higher and higher, and the paint blisters | Knock the valve with the mallet (Tools) | New vent valve (Air), wrench (Tools) |
| Latch chewed, on a live crate | Hay on the floor, one crate too quiet, and something in the galley | A carrot from the pantry, and patience | New latch (Parts), driver (Tools) |
| Straw in the drain, at the wall | A smell with a front edge | Open the hold's doors, both | Shovel (Tools), chute, soda (Pantry) |

**9. The game: Feeding time.** Four crates, four dials, and none of them waits. The freezer wants its door kept shut and a minute of extra cold. The drum wants venting before the red, but not so early that you waste it. The goats want feeding in the right order, because the second one gets jealous. Keep all four faces out of the red for two minutes. **Hard because** each one tells you something different, and a full round takes a bit longer than the shortest one lasts. **Done well,** "Cargo content" is on the docket, and pays 5% more\*. **Done badly,** you've got goats.

**10. Alone and with two.** Alone, choose jobs with two crates at most: the docket says how many. With two, split them. With three, one catches what got out.

**11. Without gravity, and in an alarm.** Without gravity a drum's vent pushes the drum, feed bags need a drawstring, and a goat is surprisingly good at it. In an alarm the cold holds for a while, the drums don't, and the goats are the first to know.

**12. Upgrades.** **Fifth place** (idea): 200 cr\*. **Automatic trough** (idea): 150 cr\*, feeds them all at once and too much. **Quiet blanket** (idea): from the farmer after a good trip: whatever it covers sleeps.

## Waste chute

**State:** idea · **Where:** Suit room, beside the outer door · **Ticket or plan:** [#13](https://github.com/Seth-Ab/LooseCrew/issues/13)

**1. What it's for.** To get rid of things. **Why it would be good:** patches, spent cases, broken parts, straw and soup all pile up, and throwing them out of a spaceship is a joy. It's also the first small step to the airlock. Without it rubbish drifts about.

**2. Where it is, and what it needs and feeds.** A barrel-sized hatch in the suit room's port wall, by the round door, with two lids. It needs [air](air.md#cabin-air-and-blackouts), a little each time, and somebody has to carry the bag there.

**3. Today.** Nothing exists. The suit room has its round, locked outer door ([`suit_room.gd`](../../scripts/ship/v2/suit_room.gd)).

**4. Using it.** **Idea:** open the inner lid, stuff it in, shut it, turn the handle. Thump. The two lids can't both be open, ever: a bar slides between them.

**5. Upkeep.** The seal gets sticky, and somebody always overfills it\*. The small job is to wipe the lid's rim.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Something stuck in the barrel, between the lids | The handle turns to three quarters, and it's a table leg | Push with a broom | Long hook (Tools), new liner (Parts) |
| Inner lid's seal worn, on the rim | A cold whistle round the lid, even when it's shut | Wet towel | New seal (Parts), grease (Parts), driver (Tools) |
| Spring weak, behind the barrel | A sad "puh", and the bag drifts beside the ship and looks in through the mess's windows | Give it more air | New spring (Parts), wrench (Tools) |
| Interlock bent, between the lids | Neither lid opens, and both say the other one is open | Knock the bar back | New bar (Parts), mallet (Tools) |
| The wrong thing thrown out, in the bag | The docket is gone | The terminal prints another, which is built | Go through the next bag first. Sieve (Tools), and a promise (Pantry has the biscuits) |

**9. The game: Hit the buoy.** There's a little round window in the lid. On the way, buoys go by, and beacons, and signs with other companies' names. Turn the handle at the right moment, and your bag sails out, slow and straight. **Hard because** it takes four seconds to get there, so you have to aim at nothing. **Done well,** there's a mark for each hit on the lid, and the record belongs to the crew. **Done badly,** it's litter. Someone may call about it.

**10. Alone and with two.** Alone, stuff and shoot. With two, one stands at the window and counts down, and the other turns. The score is shared and so is the blame.

**11. Without gravity, and in an alarm.** Without gravity everything wants out of the bag before you've closed it. In an alarm it's shut, but it's the right place for something that's on fire and fits.

**12. Upgrades.** **Bigger barrel** (idea): 250 cr\* at the yard, takes a whole hot drum. **Crusher** (idea): 200 cr\*, flat cubes that stack. **Return address** (idea): a stamp. Once in a while something comes back, with a reply.

## Sick bay

**State:** idea · **Where:** A corner of the washroom; the medicine box is there · **Ticket or plan:** none

**1. What it's for.** To patch up the crew. **Why it would be good:** repairs on people are funnier than on pipes, and it gives a friend something to do *for\* you. Nobody dies, and nothing gets worse than silly. Without it a bump wears off by itself after a few minutes\*.

**2. Where it is, and what it needs and feeds.** The washroom has a locked medicine box and a basin. Lay the patient on [the mess's](guns-tools-and-living.md#mess-and-galley) table or the landing's bench. It needs the box, a lamp and a steady friend.

**3. Today.** Nothing exists. [`washroom.gd`](../../scripts/ship/v2/washroom.gd) has the box, as looks. Today's only harm is a blackout, and the player wakes in the mess with nothing lost, which is built.

**4. Using it.** **Idea:** four small complaints, each with a visible sign and a cure: a **bump** (you see slightly crooked; ice), a **scald** (your one hand is slow; water, cream), **spines** (Burp, after a fright, in someone's arm; tweezers) and **gravity legs** (after a long float you walk like a sailor; ginger).

**5. Upkeep.** The box runs out of plasters\*. The small job is to put new ones in, and to take out the darts.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Box empty, in the washroom | A lid, and one plaster with a duck on it | Tape (Tools). It pulls | Refill at a depot, or: clean cloth and ginger (Pantry), snips (Tools) |
| Ice gone, in the cold box | It's a puddle | A cold wrench on the bump | More ice, from the hull or the cold box (Pantry), prybar (Tools) |
| Tweezers missing, in the box | An outline on the lid. They're in cabin 1, with the plants | Two forks | Back in the box, or file a new pair at the bench (Tools) |
| Wrong diagnosis, in the doctor | The patient gets worse, or laughs | Say it was on purpose | Read the card on the lid. New card from the bench: marker (Tools) |

**9. The game: Steady hands.** Twelve spines in an arm. Take hold of one with the tweezers, and draw it straight out along its own line, without touching the ones beside it. Touch one and the patient's view jolts, and they'll say so. **Hard because** each points somewhere else, and patients talk. **Done well,** a plaster, a biscuit, and they're quicker with that hand for a minute, out of pure relief\*. **Done badly,** "ow", and you go on. There's no way to do harm.

**10. Alone and with two.** Alone, do your own arm with the other hand, twice as shaky, or just wait. With two it's what it's for. With three, one holds the lamp, and one holds the hand.

**11. Without gravity, and in an alarm.** Without gravity the patient drifts away while you pull, so belt them to the table. In an alarm nobody gets treated, and everybody is suddenly cured.

**12. Upgrades.** **Folding stretcher** (idea): 100 cr\*, two carry a limp friend at a run, which the limp body (built) would suit well. **Better box** (idea): 60 cr\*, a cure for hiccups. **Doctor's hat** (idea): whoever wears it is the doctor. That's all it does, and it works.

## Ship's pests

**State:** idea · **Where:** In the ducts, the pantry and behind panels · **Ticket or plan:** none

**1. What it's for.** Something small lives aboard and eats cables. **Why it would be good:** it's trouble with a face. It moves, it learns, and it's a reason for faults that wander. It makes a quiet trip funny. Without it, chewed cables would need a duller reason.

**2. Where it is, and what it needs and feeds.** It comes aboard with [cargo](cargo-and-hull.md#crates-and-straps), lives near warmth ([servers](#server-room), [the starboard feed](gravity-and-power.md#breaker-rooms) with its sandwich), travels through [the ducts](#air-ducts-and-vents), and eats at [the pantry](guns-tools-and-living.md#pantry).

**3. Today.** Nothing exists. The sandwich in the starboard breaker room did, and somebody had been at it, until that room became the [computer room](../../scripts/ship/v2/computer_room.gd).

**4. Using it.** **Idea:** one creature at a time, the size of a boot, round, with too many feet. Never seen for long: a tail, two eyes in a vent, something rolling behind a crate. It's never hurt. You catch it, and then you've got to decide.

**5. Upkeep.** Crumbs bring it, and so do open sacks\*. The small job is to sweep up, and so it'll come.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Chewed cable, behind any panel | A lamp that comes and goes, tooth marks, and tiny black crumbs | Tape (Tools) | Splice it: wire (Cables), soldering iron (Tools) |
| Chewed hose or seal, near the floor | A small leak, always at boot height | Tape (Tools) | New hose or washer (Gas, Air), snips (Tools) |
| Nest in a warm place, behind a rack or a breaker | A fan that labors, wool in the grille, and very small breathing | Leave it till after the job | Move it: gloves (Tools), a box (Parts), something soft |
| Sack open, in the pantry | A trail of flour with footprints. So many | Close the door | New sack and a tin with a lid (Pantry), brush (Tools) |
| More than one, all over | Two places at the same time. Oh | Close doors, and count | Find the first one. A trap for each: bench, wire (Cables), crumbs (Pantry), pliers (Tools) |

**9. The game: Both ends.** It runs from light and loud, toward dark and crumbs, and it never stops in the open. A chase round the loop has no end, since the loop has none. So shut doors, put out lamps, and leave it one way only: to the box with the crumbs. **Hard because** each door has two sides and you've two hands. **Done well,** the lid falls, and it looks at you. **Done badly,** you've swept the ship clean of friends.

**10. Alone and with two.** Alone, build the way first, with doors and lamps, then go and make a noise at the far end. With two, come from both sides. With six, it's a parade.

**11. Without gravity, and in an alarm.** Without gravity it's better at it than you. It uses all its feet on every surface. In an alarm it sits by the nearest air tank, which is worth knowing: it's never been wrong.

**12. Upgrades.** **Humane trap** (idea): 50 cr\*, or made at the bench. **Cat, sort of** (idea): from a colony, keeps them away and is in every way worse. **Tame it** (idea): feed it in the same place on five trips and it stops chewing. It brings things. Bolts, a tooth, one time the missing wrench.

## Repair robot

**State:** idea · **Where:** Lives in the workshop, under the bench · **Ticket or plan:** none

**1. What it's for.** A small, old machine that carries out exactly what it's told. **Why it would be good:** it gives a crew of two a third pair of hands without giving them a cleverer player. It's funny when it fails, because it was you. Without it the same jobs need legs.

**2. Where it is, and what it needs and feeds.** Its box is under [the workshop's](guns-tools-and-living.md#workshop-bench-and-spares-shelf) bench. It charges from [the bow bank](gravity-and-power.md#breaker-rooms), and goes where the doors let it. [Pests](#ships-pests) ride on it.

**3. Today.** Nothing exists.

**4. Using it.** **Idea:** five punch cards fit in its back. FORWARD TO THE NEXT DOOR. LEFT. RIGHT. TAKE. GIVE. HOLD. WAIT FOR A KNOCK. Put them in in order, pull the string, and off it goes. It can carry one item, hold one thing still, or stand in a doorway.

**5. Upkeep.** Wheels collect hair, cards wear out at the corners\*. The small job is to turn it over and pull the hair off its axles, while it says thank you in beeps.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Hair in the wheels, underneath | It goes in a slow curve to port | Aim it a bit to starboard | Snips (Tools), oil (Pantry) |
| Card worn, in its back | It does the wrong thing at the same step each time | Hold the card in with a finger, and walk along | New card, punched at the bench: card (Parts), punch (Tools) |
| Battery flat, in its belly | It gets slower, and lower, then stops mid-word | Carry it. It hums | Charge it, or a new cell (Cables), driver (Tools) |
| Gripper loose, at the front | It arrives very proudly with nothing | Tape (Tools) | New spring (Parts), driver (Tools) |
| Lost, somewhere aboard | A faint beep, every ten seconds. See [the noise](guns-tools-and-living.md#cabins) | Leave it. It'll meet someone | New bell (Cables), driver (Tools), so you hear it better |

**9. The game: Five cards.** The spare belt is in the parts store, and the engine room needs it. You've got five cards. Out of the door, left, on, on, take. But who opens the door at the end? Try it in your head first, pull the string, and run along to see. **Hard because** it's five and not six, and because of the crate somebody left in the passage. **Done well,** the belt arrives while you're holding the wheel for it, and it feels like magic. **Done badly,** it's in the washroom, giving the duck a belt.

**10. Alone and with two.** Alone, it's the second person: let it hold the sheet while you drive the screws. It's not as good at it as a friend, and that's on purpose. With two, one punches cards and the other calls from the other end where it is and what it's doing.

**11. Without gravity, and in an alarm.** Without gravity it's on magnets, and goes along walls and ceilings. That gives it more ways than you've got cards. In an alarm it finishes what it began, whatever that was.

**12. Upgrades.** **Sixth card** (idea): 200 cr\*, and you'll wonder how you lived without it. **Lamp** (idea): 40 cr\*, follows you in the dark, if you punch that. **Second gripper** (idea): from the yard, 300 cr\*, takes and gives in one go. **A name** (idea): free. It answers to it.
