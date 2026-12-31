# Cargo, hull and ways out

> Part of [the ship's systems](../SYSTEMS.md), a **brainstorm, not a design**. Everything here is an idea unless it says built, looks only or planned, and every number marked \* is a placeholder. [How to read it](../SYSTEMS.md#how-to-read-it).

What the crew is paid to carry, what keeps space outside, and the doors in between.

**On this page:** [Crates and straps](#crates-and-straps) · [Cargo lift](#cargo-lift) · [Hold crane](#hold-crane) · [Cargo winch](#cargo-winch) · [Hull, rocks and torn panels](#hull-rocks-and-torn-panels) · [Windows](#windows) · [Doors](#doors) · [Suit room, suits and airlock](#suit-room-suits-and-airlock) · [Paint](#paint)

## Crates and straps

**State:** a customer's crate is built; straps are ideas · **Where:** Hold, fore half · **Ticket or plan:** [#153](https://github.com/Seth-Ab/LooseCrew/issues/153), [#269](https://github.com/Seth-Ab/LooseCrew/issues/269), [#275](https://github.com/Seth-Ab/LooseCrew/issues/275)

**1. What it's for.** Cargo is the job. Badly stowed cargo is a second crew that hates you.

**2. Where it is, and what it needs and feeds.** In the hold, with a marked place for the customer's. It comes up by [the lift](#cargo-lift), and [rocks](#hull-rocks-and-torn-panels) are what tests it. Heavy crates, the ones that pay more, go from the lift to their place on [the crane](#hold-crane). Special cargo needs [power, cold or food](new-systems.md#cargo-clamps-and-live-cargo).

**3. Today.** Built: one kind of [`crate.gd`](../../scripts/systems/crate.gd), with a seal, one cartridge inside, and carried by one person. Rocks throw it if it isn't held. The seven strapped crates in the hold are scenery ([`hold.gd`](../../scripts/ship/v2/hold.gd)), and there's nothing to strap a real one with. The customer's crate waits in the loading bay, the crew brings it up on [the lift](#cargo-lift), and the ship doesn't leave without it ([#275](https://github.com/Seth-Ab/LooseCrew/issues/275)).

**4. Using it.** Built: pick up, carry, put down, hold E on the lid to break the seal. **Idea:** set it on the floor track, throw a strap over, pull the ratchet. A strapped crate shows the same green band as anything secured.

**5. Upkeep.** Straps fray where they cross an edge, and hooks open\*. The small job is one more click on each ratchet after the first knock, when everything has settled.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Strap worn through, at a corner | Fluff on the edge, then a twang in the night | Tie the ends, add a second strap | New strap (Cables), no tool |
| Ratchet slips, on the strap | It clicks but doesn't get tighter | Twist the strap with a prybar | New ratchet (Parts), driver (Tools) |
| Floor track full of grit, in the deck | The hook sits high and pops out at the first knock | Use the ring by the wall | Clean it: brush and prybar (Tools), new track cap (Parts) |
| Load too high, in the stack | It leans at every knock, and creaks before it goes | Take the top one off and sit on it | Stack it again: straps (Cables), jack (Tools) |
| Crate split, along a board | Something is trickling. Listen for what | Tape (Tools), and don't look inside | New board and nails (Parts), mallet (Tools) |

**9. The game: Shake test.** Six crates, a marked floor and a rule that they mustn't overhang. Heavy ones low, tall ones against the wall, THIS WAY UP the way it says. When you think you're done, somebody pulls the red handle and the deck shakes once, on purpose, while you're still parked. What moves was wrong. **Hard because** crates have odd shapes, one hums, and the lane in the middle has to stay clear. **Done well,** nothing in the hold moves for the whole trip. **Done badly,** you know now, and not in the rocks.

**10. Alone and with two.** Alone, one crate at a time, with the lift as a table. With two, a big one goes twice as fast, and one of you is always the person who says "turn it". Two people carrying one thing over a network is hard, as [QUESTS.md](../QUESTS.md#building-it) says, so start with one hauling and one steadying. What's too heavy even for that is [the crane's](#hold-crane).

**11. Without gravity, and in an alarm.** Without gravity you can throw a crate the length of the hold to a friend, which is the best thing in the game until they miss. In an alarm a loose crate in a doorway keeps the door open, which is built.

**12. Upgrades.** **Ratchet set** (idea): 80 cr\* at the depot, one pull instead of five. **Netting** (idea): 200 cr\*, one throw covers a whole stack. **Shelf rails** (idea): yard, 350 cr\*, a second layer along the port wall, and the lane stays clear.

## Cargo lift

**State:** built; faults are ideas · **Where:** Hold, aft half, and the loading bay · **Ticket or plan:** [#233](https://github.com/Seth-Ab/LooseCrew/issues/233), [#275](https://github.com/Seth-Ab/LooseCrew/issues/275)

**1. What it's for.** The big way in. It takes people and cargo down through the belly to whatever is under the ship. Without it everything goes through [the airlock](#suit-room-suits-and-airlock), one box at a time.

**2. Where it is, and what it needs and feeds.** In the hold's floor. In stage 5 it needs [the starboard bank](gravity-and-power.md#breaker-rooms). [The lever](bridge.md#flight-lever) won't leave while it's down. A heavy load on it stays there until [the crane](#hold-crane) lifts it off.

**3. Today.** Built: [`cargo_lift.gd`](../../scripts/ship/v2/cargo_lift.gd) takes 9.5 s for 6.35 m, raises a barrier, opens the belly doors, turns back if anyone is in the way, and only runs parked or docked. The loading bay under it is a gray room that stands in for everywhere. A customer's crate is fetched from there, and loose things that block the lift with nobody near are set aside, so it can never be stuck.

**4. Using it.** Press the button on the post, on the platform's side or in the bay. Ride it. Built.

**5. Upkeep.** Four chains stretch, each at its own pace\*. The small job is oil (Pantry) on the chains from below, looking up, which is how people get oil in the eye.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| One chain longer than the others, at a corner | The platform arrives with one corner low, and round things roll there | Shim that corner with a board | Crank it level: chain link (Parts), wrench (Tools) |
| Belly doors iced, below | It stops at the first meter and groans | Send it back up and down again, twice | Chip them free: prybar (Tools), salt (Pantry) |
| Button post dead, one of three | That one does nothing, the others work | Use another | New button (Cables), driver (Tools) |
| Overload cutout, in the starboard bank | It stops dead halfway and the bank's needle is in the red | Get off, one by one, and argue about who goes | Shed a load, or add a copper bar (Cables). See [breakers](gravity-and-power.md#breaker-rooms) |
| Barrier stuck up, round the hole | The lift is up, and there's a fence round nothing | Climb over | New spring (Parts), driver (Tools) |

**9. The game: The rolling mug.** To level the platform, put a mug on its side in the middle and work the four corner cranks. Tilt it and the mug rolls. Bring it to the painted dot and make it stay. **Hard because** each crank moves the whole platform about the other three, so you learn to do corners in pairs. **Done well,** the lift runs smooth and a stack of crates rides without straps. **Done badly,** the mug goes over the edge and down to the bay, and somebody has to ride down to get it.

**10. Alone and with two.** Alone, run round. With two, a corner each and the middle ones shared. With four it's instant chaos, and faster.

**11. Without gravity, and in an alarm.** Without gravity the mug floats, so level it against the floor's edge with a finger, corner by corner. You ride by holding the barrier's rail. In an alarm it finishes its run, and it doesn't work on the way anyway, which is built.

**12. Upgrades.** **Heavy motor** (idea): 450 cr\* at the yard, twice as fast, takes one more bar. **Lift lamp** (idea): 60 cr\*, a lamp that lights the bay's floor from above. **Second stop** (idea): the platform halts at waist height, as the world's biggest workbench. Comes free with a good quest for the yard.

## Hold crane

**State:** looks only · **Where:** Hold, on two runways under the ceiling; panel on the starboard gallery · **Ticket or plan:** [#250](https://github.com/Seth-Ab/LooseCrew/issues/250)

**1. What it's for.** It lifts what no two people can carry, and that's **heavy cargo, which pays more**. The whole idea is two people on two decks: one drives it from a panel upstairs, the other stands below, takes the hook in both hands and guides it on. Without it the crew takes the lighter jobs, as today, and is never stuck.

**2. Where it is, and what it needs and feeds.** The crane rolls along two runways, over the lift's place and as far as the crates. **The panel would hang on the starboard gallery's railing,** on the hold's side, between the frames at z 3.5 and 5.9. From there you look down on [the lift](#cargo-lift), just aft of you, and forward over the crates. It takes nothing from the walkway, no cabin door opens there, and the ladder down is six meters aft. The crane needs 4\* from [the starboard bank](gravity-and-power.md#breaker-rooms), only while it moves. It feeds [heavy crates](#crates-and-straps) into the hold, and [the winch](#cargo-winch) hangs on its bridge.

**3. Today.** Looks only. [`hold.gd`](../../scripts/ship/v2/hold.gd) builds the bridge, the trolley and the hoist, marked 2 T, with the hook drawn up. It would reach 1.96 m to each side of the middle, so over all of the lift's place and to the crates' inner edges. Its label says OUT OF ORDER. There's no panel and no heavy cargo.

**4. Using it.** **Idea, to unlock it:** after the crew's third paid job\*, the yard sells a crane kit for 500 cr\*: a motor, a rope and the panel. The crew fits it while parked: motor up on the bridge, panel on the railing, rope on the drum. Then one test: lift the yard's 2-ton block off the lift and set it down on a painted cross. The yard takes the OUT OF ORDER sign away, and **[the terminal](bridge.md#contract-terminal-docket-and-shop) starts to show heavy jobs,** marked 2 T, for about half as much pay again\*. **To use it:** the lift brings the load up. Upstairs, two levers roll the crane (fore and aft, port and starboard) and a third works the hook. Let go and it stops and holds. Below, hold LMB on the hook to take it, walk it over the load's ring, and it clicks on. Step back, wave, and up it goes, to the heavy place marked on the deck forward of the lift. Unhook it there and strap it down.

**5. Upkeep.** The wheels flatten if it's always parked in the same place\*, so park it somewhere else each time. The small job is to roll it end to end once, empty, and listen for the thump.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Flat wheel, on the red carriage | Thump, thump, at an even beat when it rolls | Go slowly | New wheel (Parts), jack and wrench (Tools), up on the runway |
| Brake worn, in the hoist | The load sinks by itself, a finger a second | Set it down where it is, and strap it there | New brake pad (Parts), driver (Tools) |
| Panel's cable torn, at the plug under the railing | One lever does nothing, or moves the wrong thing. The other two are fine | The hand chain on the hoist: slow, and it always works | New plug (Cables), soldering iron (Tools) |
| Rope off its drum, up on the trolley | The hook hangs crooked and jerks every half meter, and whoever holds it feels it first | Lower it all the way, while the one below keeps it tight | New rope (Cables), wrench (Tools) |
| Hook's swivel stiff, over the hook | It won't turn in your hands, and the load comes up twisted | Turn the load, not the hook | Grease (Parts), grease gun (Tools) |
| Too much load, at the breakers | The panel's needle is in the red and the crane stops dead, still holding | Switch off the lift, then try again | Another copper bar (Cables). See [breakers](gravity-and-power.md#breaker-rooms) |

**9. The game: Take the hook.** **Below,** you've got the hook in your hands and you pull it toward the ring. It only comes as far as the rope lets it. Too little rope and it tugs you back. Too much and it goes slack, tips over and won't click. **Upstairs,** you see where the crane is but not how the rope feels, so you roll the bridge toward your friend and pay out rope a little at a time. Then it's lifted, and it swings: roll after the swing, just as it gets to its end, and it hangs still, while the one below steadies it with a hand. **Hard because** one sees and the other feels, and neither has both. **Done well,** it clicks on at the first try, lands on the mark without a sound, and the client adds 5%\* for "no dents". **Done badly,** it lands crooked and has to be lifted again. The load never falls: the hook only opens when nothing hangs from it.

**10. Alone and with two.** **With two,** it's what it's made for: "Fore. Fore. Bit of rope. Stop. Got it." With three, someone clears the deck and is in the way. **Alone it always works, but slowly.** Roll the hook over the load, lower it until a white mark on the rope reaches the railing, and let go: it stays put. Climb down, pull it over the ring yourself, climb up again. If the crane is a step off, you have to go back up and correct it, so a careful look from the panel saves a trip on the ladder. At the other end the hook lets go by itself once the load is down and the rope is slack.

**11. Without gravity, and in an alarm.** Without gravity there's nothing to lift, and a hook in the air is only in the way, so it's drawn up and the panel says why. Heavy loads are moved with gravity on. If gravity goes with one on the hook, the crane stops, and the one below holds on to the load to keep it from wandering. In an alarm it stops and holds, and nobody walks under it.

**12. Upgrades.** **The crane kit** (idea) is the first one, above. **Button box** (idea): 250 cr\*, the panel's levers on a long cable, worn round the neck. One player can then walk with the load and hold the hook, so the ladder is no longer in the way of working alone. Two at the panel and the hook are still quicker. **Spreader bar** (idea): 300 cr\* at the yard, two hooks for long things, such as [thrusters](engines.md#thrusters) and [hull sheets](#hull-rocks-and-torn-panels). **Second motor** (idea): 700 cr\* at the yard, 4 T, the heaviest jobs of all, and one more bar of power. **Hook lamp** (idea): 60 cr\*, a spot of light straight under the hook, so that the one upstairs sees where it will come down.

## Cargo winch

**State:** looks only · **Where:** Hold, on the crane's bridge · **Ticket or plan:** [#46](https://github.com/Seth-Ab/LooseCrew/issues/46), PLAN M4

**1. What it's for.** One person moves a bulky crate in zero-g. That's its whole promise in IDEA.md, and a good one: today a big thing without gravity is a danger to everybody's knees. [The crane](#hold-crane) is for heavy loads, with gravity on and a friend. The winch is for bulky ones, without either.

**2. Where it is, and what it needs and feeds.** On the fore side of [the crane's](#hold-crane) bridge, where its mount already hangs. It works without the crane being unlocked, and needs 2\* from [the starboard bank](gravity-and-power.md#breaker-rooms), or a hand crank.

**3. Today.** Looks only: `--upgrades=winch` shows it, and it's one of the few upgrades with a mount aboard this ship ([`hold.gd`](../../scripts/ship/v2/hold.gd)). The shop doesn't sell it.

**4. Using it.** **Idea:** pull the cable out by hand as far as you like, hook it on a crate, and pull the cord on its side. It reels in slowly and stops when you let go. Zero-g is where it shines: straight line, no swing.

**5. Upkeep.** The cable has to lie neatly on the drum\*. The small job is to wind it in under a little pull, every time, and not to let it go slack because you're bored.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Cable bunched, on the drum | It climbs on one side and slips with a bang | Pull it all out and start again | Lay it new: gloves (Tools), fresh cable (Cables) if it's crushed |
| Clutch slipping, in the housing | The motor sings and the crate doesn't move | Pull along by hand | New clutch plate (Parts), wrench (Tools) |
| Hook's latch gone, at the end | It lets go when the cable goes slack, never under load | Tape (Tools) round the hook | New latch (Parts), pliers (Tools) |
| Cord frayed, on the side | It runs on after you let go | Pull the breaker | New cord and switch (Cables), driver (Tools) |

**9. The game: Lay the cable.** While the drum turns, guide the cable with your hand, left to right and back, so that each turn lies beside the last. The drum has a speed of its own and speeds up as it fills. Look away and it piles up. **Hard because** you're steering with your mouse while a crate the size of a cow drifts toward you, and you have to stop in time. **Done well,** a clean drum pulls a third faster\* next time. **Done badly,** it jams, and the crate arrives by itself, without brakes.

**10. Alone and with two.** Alone, that's the point of it. With two, one lays cable and the other rides the crate with a hand out to fend off the wall.

**11. Without gravity, and in an alarm.** Without gravity it's at its best. With gravity it only drags, and people will still use it for the couch. In an alarm it stops when its cord isn't held, so nobody leaves a crate moving.

**12. Upgrades.** **It is an upgrade,** 300 cr\* at the depot. After that, **snatch block** (idea): 80 cr\*, a pulley you hang on any rail, so that the cable goes round corners and into the passages. **Remote** (idea): a cord with a clicker, 120 cr\*, bring your own crate from the far end.

## Hull, rocks and torn panels

**State:** knocks are built; tears are planned · **Where:** Every outer wall · **Ticket or plan:** [#127](https://github.com/Seth-Ab/LooseCrew/issues/127), [#183](https://github.com/Seth-Ab/LooseCrew/issues/183), [#13](https://github.com/Seth-Ab/LooseCrew/issues/13)

**1. What it's for.** It keeps the air in and the rocks out. A tear is the one trouble that gets worse while you look for the tape.

**2. Where it is, and what it needs and feeds.** All round. Rocky lanes test it, [flying by hand](bridge.md#flying-by-hand) spares it, and a tear empties [the air](air.md#cabin-air-and-blackouts). Knocks also shake loose nearly everything else on this page, which makes the hull where most stories start.

**3. Today.** Built: [`rock_knocks.gd`](../../scripts/ship/rock_knocks.gd) warns 20 s ahead, then throws loose items and shakes the view. Nothing gets damaged. The outside is one closed body ([`v2_hull.gd`](../../scripts/ship/v2/v2_hull.gd)), and its plates are looks.

**4. Using it.** Planned ([#183](https://github.com/Seth-Ab/LooseCrew/issues/183)): a big rock tears a panel in one room. Patch it with foam on the way, and fix it when parked: unscrew it, carry a sheet, one holds, the other drives four screws. **Idea, from the walk on 2026-12-29:** ordinary knocks throw inside panels off the wall, and somebody puts them back.

**5. Upkeep.** Plates work loose and old patches weaken with every knock. The small job is to run a hand along last trip's patches and press the soft ones down.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Torn panel (planned), wherever the big rock hit | A loud hiss, and dust and paper streaming to the wall | Foam (Tools), or a tray held by the pressure | Hull sheet and four bolts (Parts), driver (Tools) |
| Old patch lifting, over a scar | A flutter like a playing card in spokes, on and off | A second layer, once | Do the real fix now: sheet and bolts (Parts), driver (Tools) |
| Inner panel thrown off, any wall | It's on the floor. No hiss | Lean it against the wall, face in | Four clips (Parts), mallet (Tools) |
| Rib cracked, at a frame | The wall creaks when the engines start, and a door beside it jams | Jack between floor and rib (Tools) | Splint plate and bolts (Parts), drill and wrench (Tools) |
| Rock stuck in the skin, outside | A slow scraping, and no leak: it's the cork | Don't touch it | Push it out from inside and patch at once: prybar and foam (Tools), sheet (Parts) |

**9. The game: Hold it, hold it.** The sheet wants to go two ways: space sucks it to the hole and the leak's wind pushes it off. Hold it square with the mouse while you get the first screw in. After one it swings like a gate, after two in opposite corners it's safe. **Hard because** neighboring corners first make it warp, and you feel it shudder. **Done well,** it sits flush with a scar you can point at. **Done badly,** it flaps, the hiss changes key, and you go again. This is the repair [QUESTS.md](../QUESTS.md#building-it) wants tested before any other, and it's right.

**10. Alone and with two.** Alone, a prop from the tool store holds one corner. With two, one holds and one drives. With three, somebody stands at the hole and says how it sounds.

**11. Without gravity, and in an alarm.** Without gravity the wind of the leak takes you along, gently: planned for later is being pulled out ([#13](https://github.com/Seth-Ab/LooseCrew/issues/13)). In an alarm go by ear, because a hiss is louder than red light is red.

**12. Upgrades.** **Thicker plates** (idea): 600 cr\* a side at the yard, half of the big rocks stay small. **Hull ears** (idea): 200 cr\*, four listening horns in the galleries, put your ear on and hear which wall. **Scar tags** (idea): free, small brass plates with the date and who fixed it.

## Windows

**State:** glass is built; cracks are ideas · **Where:** Bridge nose, mess, cabins and the ball turrets · **Ticket or plan:** [#221](https://github.com/Seth-Ab/LooseCrew/issues/221), [#226](https://github.com/Seth-Ab/LooseCrew/issues/226)

**1. What it's for.** To see where you're going, what's coming, and that there is something out there. A ship without a view is a cellar.

**2. Where it is, and what it needs and feeds.** The bridge's nose, two on each side of the mess, one for each cabin, and the glass of the two [ball turrets](guns-tools-and-living.md#gun-rooms). They leak [air](air.md#cabin-air-and-blackouts) if they go, and [ice](new-systems.md#heating-and-ice) forms on them first.

**3. Today.** Built: clear glass with the real outside behind it, and no longer a picture on the pane ([`v2_window.gd`](../../scripts/ship/v2/v2_window.gd) for the nose, [`v2_side_window.gd`](../../scripts/ship/v2/v2_side_window.gd) for the rest). There's one sky for the whole ship ([`v2_sky.gd`](../../scripts/ship/v2/v2_sky.gd)), which streams past on the way, and from a turret you can see into the rooms. All of it is solid, and nothing can crack it.

**4. Using it.** Look out. **Idea:** a wiper with a handle for the nose, and shutters you crank down over each pane before a rocky lane: safe, and blind.

**5. Upkeep.** Breath, soup steam and forehead prints\*. The small job is to wipe your own cabin's window, and nobody will ever do the bridge's.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Small crack, in one pane | A tick, and a line that's longer each time you look | Tape in a cross (Tools) | Stop hole, then a new pane (Parts), drill (Tools) |
| Seal shrunk, in the frame | A whistle on one note, and the pane is cold at one edge only | Chewing gum. It really works | New strip (Parts), prybar (Tools) |
| Fogged between the panes, inside the glass | A cloud no sleeve can reach | Look out of another one | Dry it: charcoal (Filters), driver (Tools) |
| Ice outside, on the nose | It's white from the edges in, and only on the way | Run the lamps hot | Clear [the heating line](new-systems.md#heating-and-ice): felt (Parts), wrench (Tools) |
| Wiper stuck, on the nose | A squeak, and half a view | Look through the other half | New wiper motor (Parts), driver (Tools) |

**9. The game: Race the crack.** A crack runs from flaw to flaw, a hand's width at a time, with a pause between. Look at the glass from the side and you see the flaws as tiny glints. Guess where it goes next, and drill a small round hole there before it arrives. A crack that reaches a hole stops. **Hard because** the drill takes three seconds and there are always two likely glints. **Done well,** the pane holds until the yard, with one neat hole in it. **Done badly,** the crack passes you, and you try the next one. If it reaches the frame, the shutter drops: no view here until it's replaced, and no harm done.

**10. Alone and with two.** Alone, guess and drill. With two, one lies with a cheek to the glass and calls the glints, and the other drills where the finger points.

**11. Without gravity, and in an alarm.** Without gravity you press yourself to the pane by holding the frame, and glass dust hangs in the air like the stars behind it. In an alarm it's dark inside, so you see more out there than ever.

**12. Upgrades.** **Shutters** (idea): 300 cr\* for the nose at the yard. **Double glass** (idea): 150 cr\* a cabin, no fog, warmer. **Tour ship's glass** (idea): from the Guide's quest, faint labels appear next to what you look at. Some are forty years out of date.

## Doors

**State:** built; faults are ideas · **Where:** 39 framed doorways · **Ticket or plan:** [#210](https://github.com/Seth-Ab/LooseCrew/issues/210), [#218](https://github.com/Seth-Ab/LooseCrew/issues/218)

**1. What it's for.** They keep rooms apart: light, noise, later air, smoke and fire. A stuck door turns the loop into a corridor.

**2. Where it is, and what it needs and feeds.** Every framed doorway, 39 of them. Eight more openings have no door. Stage 5 gives them power from [the breakers](gravity-and-power.md#breaker-rooms) and makes a tripped one leave them half open (planned).

**3. Today.** Built: [`v2_doors.gd`](../../scripts/ship/v2/v2_doors.gd) opens a door with a tap of E from either side. Since the playtest of 2026-12-30 every one closes by itself once nobody is near, also those of cabins and stores, and it never closes on anything. None opens by itself, though the switch for that is in the code, for a later upgrade.

**4. Using it.** Tap E on the door, and it closes behind you. Tap E on the plate to close it sooner. Built.

**5. Upkeep.** Rollers collect grit, and the one to the mess takes the most\*. The small job is to sweep the track with a boot.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Roller off its track, at the foot of one leaf | One leaf moves and the other scrapes and stops | Squeeze through sideways | New roller (Parts), prybar and mallet (Tools) |
| No power, at the breakers | Both leaves stop halfway, and so do its neighbors | Push them by hand, slowly | Breaker (Cables), driver (Tools). See [breakers](gravity-and-power.md#breaker-rooms) |
| Something in the track, on the floor | It opens again each time, politely, forever | Find the marble | Pick it out: long hook (Tools). Bring the marble to [the parts store](guns-tools-and-living.md#the-seven-stores) (Parts) |
| Frame bent by a knock, in the wall | It closes to a hand's width, and there's a gap at the top | Leave it open | Jack the frame (Tools), new shim (Parts) |
| Button line crossed, in the cable store | You press here and it opens over there | Ask who's laughing | Sort the cords: tester (Cables). See [the line frame](information.md#line-frame) |

**9. The game: Lift and nudge.** A leaf that's off its track weighs as much as you do. Put the prybar under it and lean: it rises while you hold. At the right height, tap the roller sideways with the mallet. Too low and it jams, too high and it jumps the other way. **Hard because** your arm sinks slowly, so you have about one good second. **Done well,** it drops in with a clunk and glides. **Done badly,** it's stuck in a new way, and the gap is still wide enough to squeeze through, always.

**10. Alone and with two.** Alone, hang your weight on the bar and tap with the other hand. With two, one lifts and one taps, from either side of a door you can only talk through.

**11. Without gravity, and in an alarm.** Without gravity the leaf weighs nothing, but neither do you, so the prybar turns you instead. In an alarm doors work as always, and that must stay true: a door may be slow, never locked against you.

**12. Upgrades.** **Doors that open by themselves** (planned as a later upgrade, the switch is built): 100 cr\* a door, and the crew decides which. **Kick plate** (idea): 40 cr\*, open it with full hands by walking into it. **Door names** (idea): every crew has one door that somebody always means. Put a plate on it.

## Suit room, suits and airlock

**State:** looks only, but for the inner door and two tank racks · **Where:** Suit room, at the bow · **Ticket or plan:** [#13](https://github.com/Seth-Ab/LooseCrew/issues/13), [#184](https://github.com/Seth-Ab/LooseCrew/issues/184), [#228](https://github.com/Seth-Ab/LooseCrew/issues/228)

**1. What it's for.** The way outside for people. Without it nobody fixes the hull from outside, visits a dock on foot or fetches what drifted off.

**2. Where it is, and what it needs and feeds.** One room across the bow, with six bays and the round outer door. It needs [air tanks](air.md#air-tanks), [the bow bank](gravity-and-power.md#breaker-rooms), and an owner's decision about going outside.

**3. Today.** Mostly looks: [`suit_room.gd`](../../scripts/ship/v2/suit_room.gd) has six empty bays, a door that says SHUT - LOCKED, a marked place for cargo, and a corner to get ready in, with a bench, helmets on a rack and a SUIT CHECK board. Built: the inner door, and two empty racks for air tanks by the outer one. The crew already wears its suits all day.

**4. Using it.** **Idea,** until [#13](https://github.com/Seth-Ab/LooseCrew/issues/13) is decided: helmet on, tank on, checked by a friend, inner door shut, pull the big handle, watch the dial sink, turn the wheel. Coming back is the same in reverse, plus whatever you've brought.

**5. Upkeep.** Seals dry, visors scratch and gloves get borrowed for the oven\*. The small job is grease on your own neck ring, and only your own.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Neck ring dry, on the suit | A tickle of cold air in the check, and the dial never quite settles | Galley oil (Pantry) | Seal grease and new ring (Air), no tool |
| Glove cuff loose, on the suit | It comes off when a friend tugs | Tape (Tools), round and round | New cuff clip (Air), driver (Tools) |
| Outer door's wheel stiff, on the door | It takes two people, and shrieks | Both pull | Grease and new bearing (Parts), wrench (Tools) |
| Pump tired, behind the bench | The dial sinks more slowly each time, and hums low | Wait longer, or lose the last bit of air outside | New pump valve (Air), wrench (Tools) |
| Inner door's interlock, over the door | The handle won't move though the door is shut | Open and shut it again, properly | New switch (Cables), driver (Tools) |

**9. The game: Buddy check.** Nobody goes out unchecked. Go round your friend and tug: neck, left cuff, right cuff, tank, boots, lamp. Six seals, and at each one you feel firm or a little give. One of them may be wrong, and it's a different one each time. **Hard because** you're both in a hurry and they won't stand still. **Done well,** full time outside\*. **Done badly,** if you say "all good" and it isn't, the suit loses air a bit quicker, and your friend will tell you which one it was for the rest of the evening.

**10. Alone and with two.** Alone there's a mirror by the bench, and it takes longer. With two it's the best twenty seconds before any trip outside, because you're holding each other's lives by the sleeve.

**11. Without gravity, and in an alarm.** Without gravity you spin your friend instead of walking round them. In an alarm the outer door doesn't open, and the room is the calmest place aboard.

**12. Upgrades.** **Tether reel** (idea, part of [#13](https://github.com/Seth-Ab/LooseCrew/issues/13)): 200 cr\*, 12 m\*, and it pulls you home. **Lamps on the helmets** (idea): 60 cr\* a pair, useful in every blackout. **Cargo gate** (idea): yard, 500 cr\*, the round door takes a full crate, so salvage comes in by the front.

## Paint

**State:** built · **Where:** Outside · **Ticket or plan:** [#234](https://github.com/Seth-Ab/LooseCrew/issues/234)

**1. What it's for.** The ship's face, and the crew's. It does nothing but make her yours, which is why people will spend their first money on it.

**2. Where it is, and what it needs and feeds.** On [the hull](#hull-rocks-and-torn-panels). Bought at [the terminal](bridge.md#contract-terminal-docket-and-shop).

**3. Today.** Built: [`hull_paint.gd`](../../scripts/systems/hull_paint.gd) keeps which of six paints are the crew's, from 150 to 300 cr, and going back to one is free. It shows only from outside, which today means only in the menu.

**4. Using it.** Shop page, hold E, painted. Built. **Idea:** it's done from the loading bay, with rollers on poles, once people can stand under the ship.

**5. Upkeep.** Paint chips, rusts and gets sooty at the stern, in the shader already. That could follow real trips\*: rocks chip the bow, heavy engines blacken the stern. The small job is a tin of touch-up.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Chipped to the metal, at the bow | Bright spots after rocky lanes, and rust under them a few trips later | Primer from a tin | Paint (Parts), brush (Tools) |
| Soot, at the stern | Black behind the nozzle that's running dirty: a hint about [that thruster](engines.md#thrusters) | None: it's honest | Vinegar (Pantry), long brush (Tools) |
| Name flaking, on the sides | JERRY-RIG loses a letter. JERRY-RI. JERRY | Chalk | Stencil set (Tools), white paint (Parts) |
| Wrong batch, on a patch | One plate is a different bone from the rest | Say it's on purpose | Mix it again: tins (Parts), stick (Tools) |

**9. The game: Mix it by eye.** The tin you need is always a bit off. Three pots, dark, light and rust: pour a little of each into the bucket, stir, dab it on the plate and step back. **Hard because** wet paint is darker than dry, so what looks right now is wrong in a minute. **Done well,** the patch disappears. **Done badly,** the ship has a story there, and a color with your name on it.

**10. Alone and with two.** Alone, dab and wait. With two, one stirs and the other stands far back and squints, and they won't agree.

**11. Without gravity, and in an alarm.** Without gravity paint stays in balls and you roll the brush through them. In an alarm nobody paints. Somebody will.

**12. Upgrades.** **More paints** (built as goods in the shop). **Nose art** (idea): each member draws one badge from simple shapes, and the crew votes. **Reward stripes** (idea): a thin ring round the hull for each expedition finished, never for sale.
