# The bridge

> Part of [the ship's systems](../SYSTEMS.md), a **brainstorm, not a design**. Everything here is an idea unless it says built, looks only or planned, and every number marked \* is a placeholder. [How to read it](../SYSTEMS.md#how-to-read-it).

Choosing a job, plotting the way, leaving, and arriving. Almost all of it works. Almost none of it can go wrong, apart from the crew.

**On this page:** [Bridge console](#bridge-console) · [Star chart](#star-chart) · [Code book and course](#code-book-and-course) · [Flight lever](#flight-lever) · [Docking and tows](#docking-and-tows) · [Contract terminal, docket and shop](#contract-terminal-docket-and-shop) · [Launch games](#launch-games) · [Flying by hand](#flying-by-hand)

## Bridge console

**State:** built; faults are ideas · **Where:** Bridge, middle of the pilots' desk · **Ticket or plan:** [#32](https://github.com/Seth-Ab/LooseCrew/issues/32), [#166](https://github.com/Seth-Ab/LooseCrew/issues/166), [#221](https://github.com/Seth-Ab/LooseCrew/issues/221)

**1. What it's for.** The ship's one honest voice. It says what's down and where, how much air there is, how the trip goes, and when a rock is coming. Without it the crew has to find out by walking.

**2. Where it is, and what it needs and feeds.** In the pilots' pit. It reads every [ship system](air.md#oxygen-recycler-and-cartridges), [the gas](engines.md#gas-tanks-and-fuel-cells) and [the rocks](cargo-and-hull.md#hull-rocks-and-torn-panels). In stage 5 it needs [the bow bank](gravity-and-power.md#breaker-rooms), and it's as good as [the lines](information.md#line-frame) that reach it.

**3. Today.** Built: [`bridge_console.gd`](../../scripts/ship/bridge_console.gd) shows the failed system, its room and its fault, the cabin air with the time left, and the trip, the gas and the range when all is well. It's always right, and the same for everyone.

**4. Using it.** Read it. Read it aloud, because the person who needs it is usually at the other end of the ship. Built. **Idea:** keep its rule simple in stage 5: the console names the **room**, and [the terminal](information.md#maintenance-terminals) in that room names the **cause**.

**5. Upkeep.** The glass gathers dust and fingerprints\*. The small job is a wipe with a sleeve. It's also where the crew sticks notes.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Line loose, in the cable store | One row is frozen: it says 98% for ten minutes | Go and look at the real thing | Plug it back in or change the cord (Cables), see [the line frame](information.md#line-frame), tester (Cables) |
| Tube going, behind the glass | The picture shrinks and turns brown at the edges | Turn the brightness up | New tube (Cables), driver (Tools) |
| Fan stopped, under the desk | It's warm on the knees, and the picture swims after ten minutes | Prop the desk's hatch open | New small fan (Parts), driver (Tools) |
| Sender lies, at the machine itself | The number moves, but wrongly: gas goes up on the way | Believe the glass column | New sender (Cables), wrench (Tools) |
| Coffee in the keys, on the desk | It beeps by itself and smells better than it should | Turn it upside down. It's bolted down | Clean it: vinegar (Pantry), brush (Tools) |

**9. The game: Which one is lying.** Now and then the console and the ship disagree. Four readings, one wrong. You can check three of them from other places: the gas on the column, the air by how a candle burns in the galley, the speed by counting stars in a window. Find the one that doesn't fit, and turn its small screw until it does. **Hard because** you have to know your ship well enough to doubt it. **Done well,** the lamp by that row goes out and you trust it again. **Done badly,** you've set a good reading wrong, and now two are lying.

**10. Alone and with two.** Alone, you walk to each and remember. With two, one is at the console and one goes round, and you find out how well your friend describes a height in pink gas.

**11. Without gravity, and in an alarm.** Without gravity nothing changes but the coffee. In an alarm the picture goes to the alarm, which is built, and the one rule should be: **it may be late or blank, but it never names a wrong room by itself.** A wrong room comes only from a crossed line that a crew can find.

**12. Upgrades.** **Oxygen readers and thermal sensors** (planned, M4). **Second page** (idea): 150 cr\*, a small wheel turns to the snag list from [QUESTS.md](../QUESTS.md#between-quests). **Voice** (idea): from the tour ship's Guide, reads alarms aloud to the whole bridge, politely, and mispronounces the crew's names.

## Star chart

**State:** built; faults are ideas · **Where:** Bridge, port wing, and the projector behind it · **Ticket or plan:** [#126](https://github.com/Seth-Ab/LooseCrew/issues/126), [#181](https://github.com/Seth-Ab/LooseCrew/issues/181)

**1. What it's for.** The map the course is drawn on. Without it the ship can't leave, because the lever wants a course.

**2. Where it is, and what it needs and feeds.** On the desk's port wing, floating green over the glass, with a big copy over the projector for everybody else. It needs [the bow bank](gravity-and-power.md#breaker-rooms) and feeds [the course](#code-book-and-course) and [the lever](#flight-lever).

**3. Today.** Built: [`star_chart.gd`](../../scripts/ship/star_chart.gd) holds the course on the host, [`chart_projection.gd`](../../scripts/ship/chart_projection.gd) draws the map twice, and it goes out in an alarm. Rocky lanes, fuel and gas for each leg are on it. It never blurs. Behind it stands the ship herself as a turning hologram ([`ship_hologram.gd`](../../scripts/ship/v2/ship_hologram.gd)), which only looks, and would be a good place to show [where the trouble is](#bridge-console).

**4. Using it.** Turn the zoom dial, look for the lanes, see where the course ends. The wheels and buttons beside it belong to [the course](#code-book-and-course). Built.

**5. Upkeep.** Three lenses under the glass creep apart with every knock\*. The small job is a look at a place's name: if it has a shadow, it's time.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Lens knocked off, in the wing | The map has a ghost beside it, a hand's width off | Plot by the brighter one | Set it: lens key (Tools), felt pads (Parts) |
| Lamp weak, in the projector | Everything is dim but sharp, and the big one is dim too | Turn the room's lamps down | New lamp (Cables), driver (Tools) |
| Dust on the glass, on the wing | Stars that don't move when you zoom | Blow | Wipe it: vinegar (Pantry), brush (Tools) |
| Zoom dial's track worn, on the wing | The map jumps between two sizes | Hold the dial between two clicks | New dial (Cables), driver (Tools) |
| Old chart plate, in the slot | A lane on the map isn't there in the window. The Lantern has moved | Trust the code book | New plate, sold at the depot: chart plate (Parts store keeps the old ones), no tool |

**9. The game: Three ghosts, one map.** After a knock the map comes apart into three, one for each lens. Each has a ring you turn, and a second ring for tilt. Bring two together, then the third, and the map snaps sharp with a sound like a cork. **Hard because** turning one ring also moves its tilt a little, and from where you stand two maps can look like one until somebody at the projector says "no". **Done well,** the map also shows the rocks' drift for this trip\*: which lane is thinner. **Done badly,** you plot on a ghost and Add won't take it, so nothing worse than time is lost.

**10. Alone and with two.** Alone, walk round the wing once to check. With two, the second looks from the projector, at right angles, and sees exactly the error you can't.

**11. Without gravity, and in an alarm.** Without gravity you hold the desk's rail, which is built. In an alarm the map is out, also built, so nobody can hide in navigation while the ship burns.

**12. Upgrades.** **Amber and full-color screens** (planned, as later unlocks). **Rock forecast** (idea): with [sensors](new-systems.md#sensors-and-the-dish), shows the next two knocks as moving dots. **Table map** (idea): 300 cr\* at the yard, the projector's copy can be poked: touch a place there and it lights up on the desk, so the person behind can argue with a finger.

## Code book and course

**State:** built; faults are ideas · **Where:** Bridge, port wall and port wing · **Ticket or plan:** [#126](https://github.com/Seth-Ab/LooseCrew/issues/126)

**1. What it's for.** The headings are only in a paper book, and the ship only flies what the crew sets on three wheels. It turns leaving into something people do together. Without the book there's no heading, and without a heading no trip.

**2. Where it is, and what it needs and feeds.** The book hangs on a hook on the port wall. The wheels, Add and Undo are on the wing. They need [the chart](#star-chart) and feed [the lever](#flight-lever). [The server room](new-systems.md#server-room) can check a course, if it's in the mood.

**3. Today.** Built: [`code_book.gd`](../../scripts/systems/code_book.gd) opens by itself at the right page, and goes back to its hook after 15 s loose. Add takes a place if the line is within 2 degrees ([`star_chart.gd`](../../scripts/ship/star_chart.gd)). A bad heading is simply refused.

**4. Using it.** One reads "one, nine, seven", the other sets the wheels, the line swings, press Add, and again for each leg. Built.

**5. Upkeep.** Pages get smudged by thumbs\*, always on the lanes the crew flies most. The small job is to copy a fading number over in pencil before it's gone.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Smudged number, on the page | One digit is a gray thumb | Guess: only ten tries | Rewrite it: pencil (Tools), after working it out |
| Page torn out, from the binding | Two pages stick, and the page number jumps | Look in the galley. Somebody wrote a recipe on it | Glue: flour paste (Pantry), clip (Tools) |
| Wheel slips, on the wing | You set 7, and it settles on 8 | Hold it while someone presses Add | New detent spring (Parts), driver (Tools) |
| Add button sticks, on the wing | The leg goes on twice, or not until you've given up | Undo, and use a pencil on the button | New button (Cables), driver (Tools) |
| Old edition, the whole book | Every heading is off by the same three degrees | Subtract three, forever | New book, free with the next docket: hook it up, no tool, old one goes in [the stores](guns-tools-and-living.md#the-seven-stores) (Tools) |

**9. The game: The missing digit.** A heading reads 1_7. The map is right there, so work it out: lay the edge of the docket from place to place, compare with a lane whose number you can read, and say whether it's a 2 or a 9. Then try it: the line on the map shows how close you were. **Hard because** two answers can both look right on a small zoom. **Done well,** you write it into the book in your own hand, and it stays in this save for good. **Done badly,** Add says no and you're out one guess.

**10. Alone and with two.** Alone, you have both the book and the wheels in reach. With two, the reader can't see the map and the setter can't see the page, which is the whole joke.

**11. Without gravity, and in an alarm.** Without gravity the book drifts, opens and turns its own pages, so hold it. In an alarm the course is locked, which is built. Between alarms, a crew that plotted its way home early is glad.

**12. Upgrades.** **Pocket copy** (idea): a crew member can copy one page by hand for their cabin wall, and then plot that lane without the book. **Course memory** (idea): 200 cr\*, a paper strip punched with your last three routes. **Autograph edition** (idea): from the Guide's quest, with margin notes that are sometimes useful.

## Flight lever

**State:** built; faults are ideas; keys are planned · **Where:** Bridge, port end of the desk's middle · **Ticket or plan:** [#117](https://github.com/Seth-Ab/LooseCrew/issues/117), [#129](https://github.com/Seth-Ab/LooseCrew/issues/129)

**1. What it's for.** It leaves, and it calls the tow. Without it the ship is a building.

**2. Where it is, and what it needs and feeds.** On the pilots' desk. It needs [a docket](#contract-terminal-docket-and-shop), [a course](#code-book-and-course), thrust, gas, and [the lift](cargo-and-hull.md#cargo-lift) up. It feeds the trip itself.

**3. Today.** Built: [`flight_lever.gd`](../../scripts/ship/flight_lever.gd) takes 0.8 s of holding E, and [`ship_state.gd`](../../scripts/ship/ship_state.gd) says exactly why it won't. The ship can't turn back. Two launch keys replace it later (planned, [#129](https://github.com/Seth-Ab/LooseCrew/issues/129)).

**4. Using it.** Look round the bridge, ask "everybody in?", hold E, and watch the stars start. Built.

**5. Upkeep.** The gate it slides in fills with crumbs\*. The small job is to blow it out. The mess is one room away, so it's always crumbs.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Crumbs in the gate, on the desk | It stops halfway with a crunch | Pull harder | Clean it: brush (Tools), oil (Pantry) |
| Shear pin gone, under the desk | It moves with no weight at all, and nothing happens | A hair pin, or a fork | New pin (Parts), mallet (Tools) |
| Interlock thinks the lift is down, in the hold | It says why it won't, and the lift is up | Send the lift down and up | New limit switch (Cables), driver (Tools) |
| Rod to the engine room bent, under the deck | The lever goes forward and the engines answer two seconds late | Lean on it until they do | Straighten it in the vise, new clevis (Parts), wrench (Tools) |

**9. The game: Rock it loose.** A stuck lever won't be forced. Push and it gives a finger's width, then springs back. Push again just as it turns, and it goes a little further, like a swing. Six good pushes and it breaks free with a bang. **Hard because** the swing gets slower as it gets bigger, so your rhythm has to follow. **Done well,** the ship leaps forward and the first leg is a bit quicker\*. **Done badly,** the swing dies and you start over, with the whole crew watching.

**10. Alone and with two.** Alone it's a rhythm. With two, one is on each side of the lever and you push in turn, and QUESTS.md's "on a count of three" becomes a count of six.

**11. Without gravity, and in an alarm.** Without gravity you push yourself away instead of the lever, so brace your feet on the seat. In an alarm it works, which is built: running away is allowed.

**12. Upgrades.** **Two launch keys** (planned, [#129](https://github.com/Seth-Ab/LooseCrew/issues/129)), over 5 m apart, with a bonus for turning them together. **Skip panel** and **flight computer** (planned, [#132](https://github.com/Seth-Ab/LooseCrew/issues/132) and [#133](https://github.com/Seth-Ab/LooseCrew/issues/133)). **The handle** (idea): a crew can fit something else on it. A tap, a bone, the goat's horn. Sold nowhere, found on jobs.

## Docking and tows

**State:** built; by hand is planned · **Where:** The lever, the window, the loading bay · **Ticket or plan:** [#137](https://github.com/Seth-Ab/LooseCrew/issues/137), [#147](https://github.com/Seth-Ab/LooseCrew/issues/147), [#154](https://github.com/Seth-Ab/LooseCrew/issues/154)

**1. What it's for.** Arriving, and being fetched when you can't. The tow is the promise that no crew is ever stuck.

**2. Where it is, and what it needs and feeds.** Docking happens by itself at a place. The tow hangs on [the lever](#flight-lever). Both end where [gas](engines.md#gas-tanks-and-fuel-cells) is sold or [the docket](#contract-terminal-docket-and-shop) is paid.

**3. Today.** Built in [`ship_state.gd`](../../scripts/ship/ship_state.gd): 5 s after arriving the ship docks. An empty ship can call a tow to the nearest fuel, for 100 cr and the gas, or for whatever the crew has. It takes no time. It's a placeholder, and says so.

**4. Using it.** Today, wait. Or hold E on the lever for the tow. Planned ([#137](https://github.com/Seth-Ab/LooseCrew/issues/137)): a crosshair, the yoke, a brake lever, and a distance only the other wing can see.

**5. Upkeep.** Clamps get scraped and the tow eye rusts\*. The small job is a dab of grease on the eye, from the loading bay, looking up at the hull for once.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Docking clamp bent, under the belly | A clang, and the ship sits crooked: marbles roll to port | Shove the lift's platform against it | New clamp jaw (Parts), jack and mallet (Tools), from the bay |
| Range finder dirty, on the chin | The distance jumps from 40 to 12 | Count it by eye | Clean the lens: vinegar (Pantry), long brush (Tools) |
| Brake thruster stuck, on the nose | The ship drifts left as you brake | Steer against it | Free it: nozzle (Gas), wrench (Tools), see [flying](#flying-by-hand) |
| Tow eye cracked, at the bow | The tow is slow, and the tug's pilot sighs on the radio | Two turns of chain | New eye bolt (Parts), jack (Tools) |

**9. The game: Fishing for a ride.** A tow could be a small thing you do and not a loading screen. The tug throws a line, and somebody at the belly doors reels it in. When the line is slack, wind. When it's tight, let it run, or it snaps back and the tug throws again. **Hard because** both ships are bobbing, and the slack comes when it wants. **Done well,** the tug's pilot is impressed and it costs 80 cr instead of 100\*. **Done badly,** it takes three throws. It never fails: after that he comes over and does it himself, and says nothing, which is worse.

**10. Alone and with two.** Alone, you reel, and that's enough. With two, one reels while the other watches the line from the hold's edge and calls it.

**11. Without gravity, and in an alarm.** Without gravity you're on the end of the line too, so hold the barrier. In an alarm the tow still comes, always. That's the promise.

**12. Upgrades.** **Docking by hand** (planned, [#137](https://github.com/Seth-Ab/LooseCrew/issues/137)) and its fee when skipped. **Fenders** (idea): 150 cr\* at the depot, old tires, a hard stop costs nothing. **Tug club card** (idea): after five tows the sixth is free. You don't want to have this card.

## Contract terminal, docket and shop

**State:** built; faults are ideas · **Where:** Bridge, starboard wall, aft · **Ticket or plan:** [#71](https://github.com/Seth-Ab/LooseCrew/issues/71), [#72](https://github.com/Seth-Ab/LooseCrew/issues/72), [#73](https://github.com/Seth-Ab/LooseCrew/issues/73), [#154](https://github.com/Seth-Ab/LooseCrew/issues/154)

**1. What it's for.** Work and money. It offers jobs, prints the docket, pays, and sells gas, engines, cells and paint. Without it the crew is unemployed.

**2. Where it is, and what it needs and feeds.** It's the aft one of the bridge's two crew desks to starboard. It feeds [the lever](#flight-lever) with a job, and [the engines](engines.md#thrusters) with parts. It needs [the bow bank](gravity-and-power.md#breaker-rooms), and [the radio](new-systems.md#the-radio) if that ever carries the offers.

**3. Today.** Built: [`contract_terminal.gd`](../../scripts/ship/contract_terminal.gd) shows four or five offers, one user at a time, prints one docket and takes it back when docked. [`shop.gd`](../../scripts/systems/shop.gd) sells what the place has, and fits it at once.

**4. Using it.** E to step up, A and D to leaf, W and S to change page, hold E for the lever. Carry the docket to the desk and clip it. Bring it back when you've docked. Built.

**5. Upkeep.** Paper runs out and the roller gets inky\*. The small job is a new roll every ten jobs\*, and the first crew member who finds out there's none left writes a docket by hand.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Paper jam, behind the slot | Crunch, and a docket like an accordion | Pull. It tears. Print again | Clear it: long hook (Tools), new roller (Parts) |
| Ink dry, in the printer | A blank docket. It's still valid if you hold it to the light | Lick it | New ribbon (Cables), no tool |
| Lever chain off, in the cabinet | The lever swings and nothing prints or buys | Hold the chain and pull it yourself | Hook it back on: driver (Tools), split ring (Parts) |
| Signal weak, up at the dish | Offers with holes in them: "11 g__ts, 9 cra__s" | Ask the client by radio | Point [the dish](new-systems.md#sensors-and-the-dish): wrench (Tools), new feed line (Cables) |
| Screen line crossed, in the cable store | The terminal shows the washroom's temperature | Read the jobs in the washroom | Sort the cords: cord and tester (Cables) |

**9. The game: The paper jam.** The docket is stuck halfway. Open the side, and there are two rollers: turn them forward to pull, back to slacken. Crumpled bits need slack, tight bits need pull, and you see only the bulge in the paper moving. Too much pull and it rips. **Hard because** the two rollers don't turn at the same speed. **Done well,** the docket comes out with creases and the client adds 2%\* "for the trouble". **Done badly,** it tears, and you hand in a job made of two halves and tape, which works.

**10. Alone and with two.** Alone, one hand on each roller. With two, one feels from outside at the slot and says "more, more, stop". Everyone else leans over to read who they're working for.

**11. Without gravity, and in an alarm.** Without gravity the paper roll unwinds by itself across the bridge if the side is open. In an alarm it takes and sells nothing, which is built.

**12. Upgrades.** **Screen colors** (planned). **Physical controls** (planned, [#134](https://github.com/Seth-Ab/LooseCrew/issues/134)). **Second slot** (idea): 400 cr\* at the yard, two small jobs at once if they're on the same way. **Tip jar** (idea): a jar on the cabinet. Passengers use it, or don't, and that's how you know.

## Launch games

**State:** planned · **Where:** Bridge desk and engine room · **Ticket or plan:** [#128](https://github.com/Seth-Ab/LooseCrew/issues/128), [#129](https://github.com/Seth-Ab/LooseCrew/issues/129), [#130](https://github.com/Seth-Ab/LooseCrew/issues/130), [#131](https://github.com/Seth-Ab/LooseCrew/issues/131)

**1. What it's for.** Four short games before each trip: heading, signal, burn and keys. They turn "hold E" into a crew getting ready together. Without them a trip still starts, with penalties, once the skip panel exists.

**2. Where it is, and what it needs and feeds.** The heading is [the chart](#star-chart), which is built. The signal and the burn go in the empty mounts on the desk's starboard wing, and the burn's valve is in the engine room. The keys go at both ends of the desk.

**3. Today.** Only the heading exists today, without a score. [`desk_wing.gd`](../../scripts/ship/desk_wing.gd) has the marked, empty mounts for the rest.

**4. Using it.** Planned: match two waves with two dials ([#130](https://github.com/Seth-Ab/LooseCrew/issues/130)), hold the burn's needle in the green from the valve in the engine room ([#131](https://github.com/Seth-Ab/LooseCrew/issues/131)), and turn two keys within 1.5 s ([#129](https://github.com/Seth-Ab/LooseCrew/issues/129)). One player can do all of it.

**5. Upkeep.** Games shouldn't need upkeep, but their hardware may: dials get scratchy and keys get lost\*. The small job is to hang the keys on their hooks, not to leave them in a pocket in cabin 4.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Scope dial scratchy, on the starboard wing | The wave jumps when you touch it | Turn it fast back and forth ten times | Contact spray, or a new dial (Cables), driver (Tools) |
| Burn gauge and valve disagree, desk against engine room | The desk says green, the valve's own gauge says red | Go by the engine room | Set them: wrench (Tools), new sender (Cables) |
| Key bent, on its hook | It goes in, but won't turn past half | Use a butter knife | File a new one from a blank (Parts), vise and file (Tools) |
| Results lamp out, at the helm | Three games done, two lamps lit | Trust each other | New lamp (Cables), driver (Tools) |

**9. The game: One countdown.** The four games are planned and each has its own rule. The idea on top is to tie them together: whoever starts the first one starts a clock of 60 s\*, and it's called out loud. Everything inside the clock, and the ship leaves with a small roll of drums and a bonus on top. **Hard because** the burn is at the other end of the ship, 40 meters from the keys. **Done well,** 5% less gas\*, and the crew feels like a crew. **Done badly,** the clock runs out and nothing at all is lost but the drums.

**10. Alone and with two.** Alone, all four are possible (planned), but not inside the clock, and that's fine. With two, one runs aft. With three, somebody reads the clock and enjoys it far too much.

**11. Without gravity, and in an alarm.** Without gravity the run aft is one long push down the starboard gallery, and good crews are faster than on foot. In an alarm the launch games stop where they are and keep their results.

**12. Upgrades.** **Skip panel** (planned, [#132](https://github.com/Seth-Ab/LooseCrew/issues/132), 600 cr) and **flight computer** (planned, [#133](https://github.com/Seth-Ab/LooseCrew/issues/133), 1,500 cr). **Drum loop** (idea): a tape for the countdown, found on jobs, one for each kind of client. **Checklist board** (idea): made at the bench, sliding wooden tiles that show who's doing what.

## Flying by hand

**State:** planned · **Where:** Bridge, port seat · **Ticket or plan:** [#135](https://github.com/Seth-Ab/LooseCrew/issues/135), [#136](https://github.com/Seth-Ab/LooseCrew/issues/136), [#137](https://github.com/Seth-Ab/LooseCrew/issues/137)

**1. What it's for.** Someone at the yoke dodges rocks, steers for a smooth ride and docks. Without anyone there the ship flies itself and takes the hits.

**2. Where it is, and what it needs and feeds.** From the desk's middle, where a marked mount waits. It needs [thrusters](engines.md#thrusters) and the small manoeuvring pods on the hull, and it helps [the hull](cargo-and-hull.md#hull-rocks-and-torn-panels), [the cargo](cargo-and-hull.md#crates-and-straps) and later the gunners.

**3. Today.** Planned, last in M4. Today rocks hit whatever happens: [`rock_knocks.gd`](../../scripts/ship/rock_knocks.gd) has the one place where a dodge would answer, and it always says no. The two pods outside are only looks.

**4. Using it.** Planned: E takes the yoke, WASD moves the ship within its lane, the mouse still looks round, E lets go. A spotter at the scope calls rocks early.

**5. Upkeep.** The pods sputter when they aren't used\*. The small job is a test before leaving: left, right, up, down, and a look through the side windows to see each puff.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| One pod stuck on, outside to port or starboard | The ship drifts to one side, and a steady hiss is in that gallery wall | Steer against it all the way | Free its valve: new valve (Air), wrench (Tools), at the panel in the gallery |
| Pod's gas line iced, along the hull | It answers late, and only after a cold stop | Puff the other way to warm it | Lag the line: felt (Parts), tape (Tools) |
| Yoke chain loose, under the desk | Dead play in the middle, and it squeaks | Fold a docket and jam it in | New link (Parts), wrench (Tools) |
| Horizon ball stuck, on the desk | It says you're level. The mug says you aren't | Use the mug | Free it: driver (Tools), oil (Pantry) |

**9. The game: Lean on it.** A pod is stuck, a rocky lane is ahead, and the ship pulls left. Hold it straight with small taps: the longer you hold against it, the more the good pod heats up. Let it drift, dodge with the drift, and tap back. **Hard because** half of the rocks are on the side the ship likes. **Done well,** you use the pull to dodge and look like a genius. **Done badly,** you take a knock, as you would have anyway.

**10. Alone and with two.** Alone, fly it as it is. With two, the other one opens the panel in the gallery and works the stuck valve by hand on your call: "left... now... off, OFF."

**11. Without gravity, and in an alarm.** Without gravity the ride is the same, because the interior never moves. The pilot needs a strap ([seats](guns-tools-and-living.md#couches-arcade-jukebox-and-seats) are planned, [#179](https://github.com/Seth-Ab/LooseCrew/issues/179)). In an alarm the yoke stays in your hand (planned).

**12. Upgrades.** **Clean flight bonus** (planned, [#136](https://github.com/Seth-Ab/LooseCrew/issues/136), 10% more pay). **Bigger pods** (idea): 500 cr\* at the yard, quicker dodges, more gas. **Spotter's bell** (idea): 60 cr\*, one ding for left, two for right, which works even for a crew that doesn't talk.
