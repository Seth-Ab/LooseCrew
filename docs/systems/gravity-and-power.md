# Gravity and power

> Part of [the ship's systems](../SYSTEMS.md), a **brainstorm, not a design**. Everything here is an idea unless it says built, looks only or planned, and every number marked \* is a placeholder. [How to read it](../SYSTEMS.md#how-to-read-it).

The machine that holds everybody to the floor, and the breakers that feed everything else. Gravity can be switched on and off today. Power is all looks.

**On this page:** [Gravity stabilizer](#gravity-stabilizer) · [Gravity switches](#gravity-switches) · [Better gravity stabilizer](#better-gravity-stabilizer) · [Breaker rooms](#breaker-rooms) · [Bridge breaker rack](#bridge-breaker-rack) · [Lights and alarm lights](#lights-and-alarm-lights) · [Emergency battery](#emergency-battery)

## Gravity stabilizer

**State:** spins today; wear is planned · **Where:** Stabilizer room, off the starboard passage · **Ticket or plan:** [#44](https://github.com/Seth-Ab/LooseCrew/issues/44), [#45](https://github.com/Seth-Ab/LooseCrew/issues/45), [#232](https://github.com/Seth-Ab/LooseCrew/issues/232)

**1. What it's for.** While it spins there's gravity. When it fails everybody floats, and so does everything they didn't strap down.

**2. Where it is, and what it needs and feeds.** In a room of its own, with a door on the loop. It needs [the starboard bank's power](#breaker-rooms) and feeds [the gravity switches](#gravity-switches). Heavy use of it warms the room: see [cooling](new-systems.md#cooling).

**3. Today.** Built: it spins up and down with gravity ([`gravity_stabilizer_v2.gd`](../../scripts/ship/v2/gravity_stabilizer_v2.gd)), and three gauges show grease, alignment and coil. They always show the same numbers. The marked plate for the pump, the wheel and the coil has nothing on it. `--stabilizer-preset` shows the trouble it could be in.

**4. Using it.** Planned ([#45](https://github.com/Seth-Ab/LooseCrew/issues/45)): pump grease, turn a hand wheel until the rings are straight, swap the coil in its socket. Afterwards someone has to switch gravity back on by hand.

**5. Upkeep.** Planned ([#44](https://github.com/Seth-Ab/LooseCrew/issues/44)): it wears only while travelling with gravity on. Grease loses 1.5 a minute, alignment 1 and the coil 0.6, and the machine is only as good as its worst part. Below 50 gravity hiccups, at 0 it's off. The small job is a few pump strokes before a rocky lane.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Dry bearings (planned), on the rings' pivots | The rings turn in jerks, with a grinding you hear in the gas store | A kick gives a minute of gravity ([the docs disagree](../SYSTEMS.md#where-the-docs-disagree)) | Grease (Parts), grease gun (Tools) |
| Rings out of line (planned), on the frame | A slow wobble, and mugs walk in circles | Lean on the frame while it runs | Turn the wheel: wrench (Tools), shims (Parts) |
| Coil burnt (planned), in the stand | The core flickers and goes dull | None: the swap is quick | Fresh coil (Parts), no tool |
| Mounting cracked, in the ceiling mount | A tick once a turn, and dust falls on your head | Jack under the frame (Tools) | New bracket and bolts (Parts), jack and wrench (Tools) |
| No power, in the starboard bank | It winds down slowly and silently, and the lift is dead too | Lend it a feed: see [the breakers](#breaker-rooms) | New breaker (Cables), driver (Tools) |

**9. The game: Put the heavy side to sleep.** Dust and dents make a ring heavier on one side, and that's the wobble. Stop the machine, let a ring swing freely, and it settles with its heavy side down. Press a lump of clay on the opposite side and let it swing again. When it stops anywhere you like, it's balanced. **Hard because** there are three rings, each inside the next, and the inner one lies to you until the outer one is right. **Done well,** alignment holds twice as long\*. **Done badly,** it wobbles the other way.

**10. Alone and with two.** Alone, one ring at a time. With two, one stops the ring and the other sticks the clay, and gravity is off the whole time, so somebody is also upside down.

**11. Without gravity, and in an alarm.** A ring needs gravity to settle, and the machine is what makes gravity. So without gravity you flick the ring and watch which side leads instead: harder, and the only way in an emergency. In an alarm the core still glows and the room is easy to find.

**12. Upgrades.** **[The better stabilizer](#better-gravity-stabilizer)** (modelled, [#49](https://github.com/Seth-Ab/LooseCrew/issues/49)). **Auto greaser** (idea): 300 cr\* at the yard, holds three trips' worth, and leaves drips somebody will slip on. **Quarter gravity** (idea): a notch between on and off, earned from the liner's heir, for loading and for dancing.

## Gravity switches

**State:** built; faults are ideas · **Where:** Bridge and hold · **Ticket or plan:** [#44](https://github.com/Seth-Ab/LooseCrew/issues/44), [#220](https://github.com/Seth-Ab/LooseCrew/issues/220)

**1. What it's for.** They turn gravity off and on for the whole ship. Without them gravity is whatever the machine happens to be doing.

**2. Where it is, and what it needs and feeds.** One on the bridge, one on the hold's wall. They command [the stabilizer](#gravity-stabilizer), and in [the line frame's](information.md#line-frame) world they are two numbered lines that somebody can cross.

**3. Today.** Built: [`gravity_switch.gd`](../../scripts/ship/gravity_switch.gd) asks the host to flip gravity, and both switches always agree. It's instant and nobody is warned. The stabilizer follows the switch, not the other way round.

**4. Using it.** Tap E: off. Tap E: on. Built. Good crews already shout first. **Idea:** the switch gets a cover you lift, and a buzzer sounds for two seconds before gravity comes back.

**5. Upkeep.** Contacts burn a little with every flip\*, so a crew that plays with gravity wears them out, and quite right. The small job is a wipe with a pencil eraser from the bridge's second desk.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Burnt contacts, inside the box | It takes two or three taps, with a blue flash each time | Hold it down for a second | New contacts (Cables), driver (Tools) |
| Lamp dead, on the front | It works, but shows nothing, so people flip it "to see" | Paper note: "it's ON" | New lamp (Cables), driver (Tools) |
| Line crossed, in the cable store | The hold's switch works the wrong thing. The jukebox, for example | Use the bridge's | Sort out [the line frame](information.md#line-frame): cord (Cables), tester (Cables) |
| Interlock stuck, at the stabilizer | It clicks, the lamp says ON, nobody comes down, and the machine is healthy | Hold the interlock closed with a spoon | New relay (Cables), driver (Tools) |

**9. The game: Ease it down.** Today gravity comes back like a dropped tray. Idea: hold E and draw the lever down slowly. Things sink, bounce and settle. A row of lamps shows how hard the ship is landing. Too slow and the machine overheats, too fast and every loose thing aboard hits the floor. **Hard because** the right speed depends on what's loose, and you can only see one room. **Done well,** a glass of water left floating lands full. **Done badly,** the galley's pans arrive first.

**10. Alone and with two.** Alone, count to five aloud and do it. With two, one is at the switch and the other in the hold with the cargo, calling "slower, slower, there's a goat".

**11. Without gravity, and in an alarm.** This is the system for that. Without gravity it's also a target: the switch in the hold is in reach of a push from either ladder. In an alarm it works, and turning gravity off on purpose is a real tactic when both passages are blocked with crates.

**12. Upgrades.** **Slow lever** (idea): 150 cr\* at the depot, makes the game above possible, and a tap still works. **Third switch** (idea): in the engine room, 100 cr\*. **Zones** (idea): from the yard for 900 cr\*, gravity for one deck at a time, which will end friendships.

## Better gravity stabilizer

**State:** looks only · **Where:** Stabilizer room, in place of the first · **Ticket or plan:** [#49](https://github.com/Seth-Ab/LooseCrew/issues/49)

**1. What it's for.** The same machine with two extra canisters that spin against each other. It should mean fewer hiccups, less upkeep and one new kind of trouble. Without it nothing is lost, and the old one keeps working.

**2. Where it is, and what it needs and feeds.** It replaces [the first one](#gravity-stabilizer) on the same plinth, and needs more power: two bars instead of one in [the starboard bank](#breaker-rooms).

**3. Today.** Looks only: [`gravity_stabilizer_view.gd`](../../scripts/ship/gravity_stabilizer_view.gd) adds the two canisters for `--upgrades=stabilizer_mk2`. The shop doesn't sell it. [SHIP.md](../SHIP.md#gravity-stabilizer) has it wear half as fast.

**4. Using it.** **Idea:** the same three jobs, plus a dial between the canisters that keeps them in step.

**5. Upkeep.** Half the wear on grease, alignment and coil (that's the design's number). The canisters drift apart by themselves\*, about once in three trips. The small job is a nudge on the dial.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Canisters out of step, on the machine's flanks | A slow throb, wow, wow, wow, and hanging lamps nod in time | Turn the fast one down until it stops | Set the dial: driver (Tools), new rubber coupling (Parts) |
| One canister seized, on either flank | The machine leans, and everyone aboard walks slightly uphill to port | Switch the other one off too | New bearing (Parts), wrench and grease gun (Tools) |
| Coolant line cold on one side, behind it | One canister hot, the other frosted | Fan it with a tray | New line (Gas), wrench (Tools), see [cooling](new-systems.md#cooling) |
| Control box reset, on the plinth | It runs, but like the old one: no throb and no benefit | Press its button and hold for a count of three | New module (Cables), driver (Tools) |

**9. The game: Kill the beat.** Two hums a little apart make a slow throb. Turn the dial and the throb gets slower and slower until the two are one note. Go past and it comes back. **Hard because** at the end it's so slow that you can't tell stopped from nearly stopped. A mug of water on the plinth shows it: when the ripples stop, you're there. **Done well,** no hiccup for a whole trip, whatever the gauges say\*. **Done badly,** you're in the same place as with the old machine.

**10. Alone and with two.** Alone, ear and mug. With two, one turns while the other lies on the floor of cabin 6, right above, and knocks when it stops being annoying.

**11. Without gravity, and in an alarm.** Without gravity the mug doesn't work, but a hand on each canister does. In an alarm the throb is drowned out, so nobody tunes it then, and it can wait.

**12. Upgrades.** **It is an upgrade:** proposed at 1,200 cr\* from the yard, or as the ending of the heir's quest in [PLOT.md](../PLOT.md). Building it by hand is "the big one" in [QUESTS.md](../QUESTS.md#upgrades). After that, **soft landing** (idea): gravity always comes back over two seconds. **Liner's purr** (idea): the hum turns into the liner's own dinner tune, only for show.

## Breaker rooms

**State:** looks only; planned in stage 5B · **Where:** One room, off the port passage · **Ticket or plan:** PLAN 5B

**1. What it's for.** Power, and who gets it. The ship makes less than it can use, so the breakers are where the crew decides what it can live without. When a bank goes, its part of the ship goes: dark rooms, doors left half open, machines winding down.

**2. Where it is, and what it needs and feeds.** One room off the port passage, with **four banks** in it, one for each part of the ship. **Bow** bank: bridge, comms room, suit room, workshop, terminals fore. **Port** bank: recycler, filling station, port gun, cable store. **Starboard** bank: stabilizer, computer room, cargo lift, crane, gas store, starboard gun. **Crew** bank: mess, washroom, cabins, heating, jukebox. They take their feed from the engines ([generator](new-systems.md#generator)) and [the battery](#emergency-battery), and everything on this page takes from them.

**3. Today.** Looks only ([`breaker_closet.gd`](../../scripts/ship/v2/breaker_closet.gd)): locked grilles on three walls, cold green light, and meters that measure nothing. There were four such rooms until the playtest of 2026-12-30. Three of them became the [comms](../../scripts/ship/v2/comms_room.gd), [computer](../../scripts/ship/v2/computer_room.gd) and [coolant](../../scripts/ship/v2/coolant_room.gd) rooms, and PLAN 5B now asks for one room with a bank for each part of the ship. Three jokes went with the old rooms and are worth having back on their banks: a breaker taped over with DO NOT FLIP, a sandwich on the STBD FEED, and a bird's nest of jumpers marked TEMP JUMPER - LEAVE. They should turn out to be true.

**4. Using it.** **Idea, in three layers.** **(a) Breakers.** Each bank has six, with a brass tag that says what it takes: lamps 1, terminals 1, recycler 2, stabilizer 3, lift 3, winch 2, crane 4\*. The lift, the winch and the crane count only while they move. The dial on the bank shows the sum against what the feed can give. **(b) Copper bars.** The feed itself is a thing you can carry. The ship has **five copper bars**, each bank has two slots, and each bar is worth 4\*. So three banks can't all run rich, and moving power means moving a bar. It's a few steps now and no longer a walk across the ship, so what costs time is the room that's dark: somebody has to go and see. Pull starboard's second bar and the lift has power or the stabilizer has it, not both. The crane lifts only with gravity on, so it always needs both bars there. **(c) Tape.** A breaker can be taped so it won't trip. It holds. Then it gets hot, and now it's a question of how long.

**5. Upkeep.** Contacts pit, dust gathers and labels fall off\*. The small job is to put the back of a hand to each breaker: warm is fine, hot is next. The labels were wrong from the start on every ship, differently for each save, and a crew can write its own on paper tags that stay.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Tripped by overload, one breaker in the row | One handle hangs halfway, its rooms are dark, and it's cool to the touch | Switch something off, then reset it | No part: shed a load for good or add a bar, meter (Cables) |
| Breaker burnt out, in the row | It won't stay up, it's hot, and it smells of fish | Bridge it with the big wrench, and don't touch the wrench | New breaker (Cables), driver (Tools) |
| Busbar loose after a knock, behind the row | The whole bank buzzes and the needle swings when somebody walks past | Wedge a wooden spoon behind it | New clamp (Parts), wrench (Tools), with the bars out |
| Short in a room, out there and not here | It resets, holds for four seconds and trips again. The same four seconds every time | Leave that breaker off and use a lamp | Find the bare wire in that room: wire (Cables), snips (Tools) |
| Wrong label, on the grille | You switch off the crane and the galley goes quiet | Say sorry to the cook | New tag from the workshop's bench, once you know what it is: marker (Tools) |
| Damp in the conduit, behind the bank | Green furred screws, a drip, and trouble only after somebody showers | Hang the towel over it | Reseal it: rubber seal (Parts), driver (Tools), and find [the pipe](new-systems.md#water-and-plumbing) that runs over it |

**9. The game: Bring back the bank.** Everything has tripped. Each breaker you close makes the needle leap to twice its tag, then sink back. The feed forgives a short leap to double what it can give, and that's where the red starts. Close the next one while it's still high and the leaps add up. In the red for a second, and the whole bank drops with a clack. So: big ones first, while there's room, and small ones in the troughs. **Hard because** motors leap high and settle slowly, lamps leap a little and at once, and the stabilizer waits two seconds before it leaps. You learn your own ship's rhythm. **Done well,** the bank comes back in 15 s and the room hums one clean note. **Done badly,** the next bank takes the load for a moment and trips too, and the dark walks round the ship clockwise. Two misses and you're chasing it. **The short is a second game:** four seconds of light, then dark again. In those four seconds somebody has to spot the spark.

**10. Alone and with two.** Alone it all works: the needle tells you everything, and for a short you can wedge the handle with tape and have as long as the tape lasts. With two, one flips and the other stands in the dark room calling "lamps, yes, terminal, yes, something's on fire, no, that's the toaster". **Nobody ever just holds a breaker.** That's the proposal for the open question in PLAN.md: whoever is at the bank rides the needle, by nursing small loads on and off to keep a taped breaker alive while the other one repairs. If they get bored, tape is enough.

**11. Without gravity, and in an alarm.** Without gravity a copper bar has no weight but all of its mass, so swinging one across the room is easy and stopping it is not. In an alarm the room is lit cold green, not red, so you can read tags. **The sandwich** is a tool: it lies on the feed's warm spot. If it's toasted, the starboard side has been overloaded for a while.

**12. Upgrades.** **Tell-tale fuses** (idea): 120 cr\* a bank at the depot. A small flag drops on the one that blew. **Sixth copper bar** (idea): 700 cr\* at the yard, or found in a wreck, and the only upgrade that makes everything else easier. **Bus tie** (idea): a big lever between the port and starboard banks, 400 cr\*, lets them share, and fail, together. **Slow-blow breakers** (idea): made at the bench from two burnt ones, forgive one leap into the red.

## Bridge breaker rack

**State:** idea · **Where:** No place on this ship; a crew desk on the bridge proposed · **Ticket or plan:** none

**1. What it's for.** A small rack where the bridge can drop a whole bank's worth of load in a hurry. It's the coarse knob, and the banks are the fine ones. Without it the bridge has to shout.

**2. Where it is, and what it needs and feeds.** On the slope of one of the bridge's crew desks, or on its aft wall. It needs [the bow bank](#breaker-rooms) itself, which is the catch, and commands the other three.

**3. Today.** Nothing exists. A locked rack of six hung by the door to the mess until the bridge was rebuilt after the playtest of 2026-12-30. The crew desks have slopes full of switches, only looks ([`bridge_deck.gd`](../../scripts/ship/v2/bridge_deck.gd)).

**4. Using it.** **Idea:** six guarded switches, one for each bank, plus GUNS and LIFT. Each has a lamp that goes amber when its bank is close to its limit. Flip one and that bank's non-essentials go off at once. To bring them back somebody has to go there.

**5. Upkeep.** The guards' springs tire and the lamps' lies grow\*. The small job is a lamp test: a button that lights all of them, pressed by every new crew member at least fifty times.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Lamp test shows a dead lamp, on the rack | One stays dark in the test | Remember which one | New lamp (Cables), driver (Tools) |
| Switch welded shut, in the rack | It flips, but nothing goes off in the breaker room | Send somebody there | New switch (Cables), soldering iron (Tools) |
| Control line broken, on the way aft | Its lamp is dark but passes the test | Borrow a line at [the line frame](information.md#line-frame) | New length of cable (Cables), snips (Tools) |
| Bow bank itself is down, in the breaker room | The whole rack is dead, and so is the console | Use the banks by hand | Reset or replace the breaker (Cables), driver (Tools) |

**9. The game: What can we live without.** A warning tone, ten seconds, and the main feed is about to go. Six switches with six numbers, and you have to lose at least 7\*. Drop too little and it all goes. Drop too much and you've put a friend in the dark on a ladder. The ship is different every time, because of who is where and doing what. **Hard because** it isn't a puzzle about numbers but about people. **Done well,** nobody notices anything. **Done badly,** everybody notices you.

**10. Alone and with two.** Alone you know where you are, so it's easy. With two or more, shout before you flip: "Lift off in three, who's on the lift?" The best answer comes from the crew and not from the rack.

**11. Without gravity, and in an alarm.** Without gravity it's the same, but dropping the starboard bank is no longer scary, so it's always first. In an alarm the lamps blink with the banks that caused it, which is a second opinion on what the console says.

**12. Upgrades.** **Numbers on the lamps** (idea): 200 cr\*, small dials in place of lamps. **Pre-set** (idea): 250 cr\* at the yard, one button drops the set of loads that the crew agreed on. Arguing about the set is the real feature.

## Lights and alarm lights

**State:** built; faults are ideas · **Where:** Every room · **Ticket or plan:** [#210](https://github.com/Seth-Ab/LooseCrew/issues/210), [#212](https://github.com/Seth-Ab/LooseCrew/issues/212)

**1. What it's for.** To see by, and to be warned by. When something is down the warm lamps dim and red ones pulse in every finished room, so nobody can miss it.

**2. Where it is, and what it needs and feeds.** Everywhere. They follow the ship's systems today, and later [the banks](#breaker-rooms), room by room.

**3. Today.** Built: [`v2_lighting.gd`](../../scripts/ship/v2/v2_lighting.gd) dims the ship to an eighth of its light in an alarm, and [`alarm_light.gd`](../../scripts/ship/alarm_light.gd) pulses. A few tubes are dead, for looks. No single lamp can fail, and there's no switch for any of them.

**4. Using it.** Nothing to work today. **Idea:** one pull cord per room, so a crew can save 1 power, sleep, or hide a surprise party.

**5. Upkeep.** Tubes flicker for a trip before they die\*. The small job is to swap a flickering tube when you pass it, from the box in the cable store. A crew that doesn't will slowly live in a cave.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Tube worn out, one lamp | Black ends, and it flickers before it goes | Give it a quarter turn | New tube (Cables), no tool, but somebody's shoulders |
| Ballast humming, over one lamp | A hum with every new tube, and each one dies in a day | Take the tube out and enjoy the quiet | New ballast (Cables), driver (Tools) |
| Loose string, in one half of a room | Three lamps in a row go out together | Push the joint with a broom | New connector (Cables), snips (Tools) |
| Alarm lamp stuck on, one room only | One room red, all others warm, and the console says all is well | A sock over it | New relay (Cables), driver (Tools) |
| Breaker down, in the breaker room | The whole part of the ship is dark, and its doors are slow too | Hand lamps from the workshop | See [breakers](#breaker-rooms): breaker (Cables), driver (Tools) |

**9. The game: Pass the good bulb.** A string of six is dark, and one bad tube does that to all six. You have one tube you know is good. Swap it into the first socket: nothing. Take out the one you removed, move on, swap it into the next. When the string lights, the last one you took out is dead. **Hard because** you carry two tubes that look the same, and you must never mix them up. **Done well,** one trip along the ceiling. **Done badly,** you've got two unknown tubes and start again, a little wiser.

**10. Alone and with two.** Alone, use the bench or the rail, and put the suspect one in your belt. With two, one hands up and one plugs. The one below owns the good tube and must not put it down.

**11. Without gravity, and in an alarm.** Without gravity it's the best time to do it, because the ceiling is as near as the floor. In an alarm the red lights are on their own line and always work, unless their relay is stuck.

**12. Upgrades.** **Daylight tubes** (idea): 90 cr\* a room, whiter and cooler, and half the crew hates them. **Emergency strips** (idea): 250 cr\* at the depot, a green line along the floor to the nearest air tank, on whenever the power isn't. **Steady alarm** (a switch for it is in the code, not in the settings): the red lights hold still for players bothered by flashing.

## Emergency battery

**State:** looks only on the first ship · **Where:** No place on this ship yet; engine room proposed · **Ticket or plan:** [#49](https://github.com/Seth-Ab/LooseCrew/issues/49), PLAN M4

**1. What it's for.** It buys time. When a bank or the engines go, it carries one bank for about 90 s\*. Without it the dark is instant.

**2. Where it is, and what it needs and feeds.** On the first ship it hangs on the engine room's port wall. Here the best place is by the gear cabinets on the port platform, and its cable runs forward to [the breaker room](#breaker-rooms). It charges from [the engines](new-systems.md#generator) and feeds one bank, whichever its cable goes to.

**3. Today.** Looks only, and only aboard the first Jerry-Rig ([`engine_room.gd`](../../scripts/ship/engine_room.gd)). IDEA.md and PLAN.md both want it as an upgrade "that buys time during a repair".

**4. Using it.** **Idea:** a big knife switch with four positions, one for each bank, and a meter. It cuts in by itself for the bank it's set to. Changing its mind takes both hands.

**5. Upkeep.** The cells need topping up with clean water (Pantry) every few trips\*, and it hates being left empty. The small job is to look at eight little windows and see which one is low.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| One cell dry, in the row of eight | Its window is empty, and the battery gives out at the same early moment every time | Skip that cell with a strap | Clean water (Pantry), then a new cell (Cables), wrench (Tools) |
| Corroded clamp, on the big terminals | White fur, and lamps dim when the lift starts | Scrape it with a coin | Baking soda (Pantry), new clamp (Cables), wrench (Tools) |
| Charger dead, on the side | The meter never rises, though the engines run | Crank it by hand | New fuse or charger board (Cables), driver (Tools) |
| Acid leak, from the bottom | A hiss on the deck and a hole in somebody's sock | Flour (Pantry). It makes a terrible dough | New case (Parts), jack (Tools), gloves from the suit room |

**9. The game: Pick six.** Eight cells, and the switch only needs six good ones in a row. Touch the meter's two pins to each cell and read it: 2.1, 1.4, 2.0, 0.3. Then lay the copper straps so that they skip the bad ones and the sum still comes out over the line. **Hard because** some cells read well until they're loaded, so measure twice, once with the lamp on. **Done well,** the battery carries a bank for the full time. **Done badly,** it gives half, or the strap sparks and welds itself to the wrench.

**10. Alone and with two.** Alone, meter, chalk the number on the case, strap. With two, one reads out numbers while the other does the sums and lays straps, which is the only mental arithmetic aboard that saves lives.

**11. Without gravity, and in an alarm.** Without gravity the liquid climbs the walls of its cells, so spin the case a quarter turn and wait. In an alarm this is what's humming: the one thing with power, and a small green lamp says for how long.

**12. Upgrades.** **It is an upgrade,** 500 cr\* at the yard, built by hand as in [QUESTS.md](../QUESTS.md#upgrades). After that, **second case** (idea): 400 cr\*, twice the time. **Hand crank** (idea): 100 cr\*, one minute of cranking gives ten seconds of light, which is a very fair price at the right moment.
