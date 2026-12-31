# Guns, tools and living aboard

> Part of [the ship's systems](../SYSTEMS.md), a **brainstorm, not a design**. Everything here is an idea unless it says built, looks only or planned, and every number marked \* is a placeholder. [How to read it](../SYSTEMS.md#how-to-read-it).

What the crew shoots with, carries, eats and sleeps in, and where the parts for everything are kept.

**On this page:** [Gun rooms](#gun-rooms) · [Shell lockers and hoists](#shell-lockers-and-hoists) · [Grappling hook](#grappling-hook) · [Jetpack](#jetpack) · [Fire extinguisher](#fire-extinguisher) · [Mess and galley](#mess-and-galley) · [Pantry](#pantry) · [Washroom](#washroom) · [Cabins](#cabins) · [The seven stores](#the-seven-stores) · [Workshop: bench and spares shelf](#workshop-bench-and-spares-shelf) · [Engine station and the bridge's second desk](#engine-station-and-the-bridges-second-desk) · [Couches, arcade, jukebox and seats](#couches-arcade-jukebox-and-seats)

## Gun rooms

**State:** the ball turrets are built; shells, damage and targets are planned for M5 · **Where:** Port and starboard gun rooms, and outside them · **Ticket or plan:** [#47](https://github.com/Seth-Ab/LooseCrew/issues/47), [#227](https://github.com/Seth-Ab/LooseCrew/issues/227), PLAN M5

**1. What it's for.** To keep somebody else off the ship. One gun on each side, so there's always a side that can't shoot and a pilot who has to turn.

**2. Where it is, and what it needs and feeds.** Off the two long passages. They need [shells](#shell-lockers-and-hoists), power from the port and starboard [banks](gravity-and-power.md#breaker-rooms), and [a pilot](bridge.md#flying-by-hand). They make heat, noise and hot brass.

**3. Today.** Built, since the playtest of 2026-12-30: [`ball_turret.gd`](../../scripts/ship/v2/ball_turret.gd), a caged glass ball with a seat and two barrels, one in each room. It rides out through the ship's side in 1.5 s, aims 70 degrees to each side and 65 up and down, and fires tracers. There's no damage, no ammunition and nothing to shoot at until M5. The shells in their racks, the LIVE boxes and a tally that says SHOTS FIRED 0000 are looks ([`gun_room.gd`](../../scripts/ship/v2/gun_room.gd)).

**4. Using it.** Built: E on the hatch gets you in, the mouse aims, the left button fires, and holding E brings you back. What you held waits on an ammunition box. A blackout brings the turret in by itself. Planned (M5): somebody ejects the spent shells and loads the next by hand. **Idea** for how, now that the gunner is outside: the belts run from the two LIVE boxes through the ring, and whoever stays in the room keeps them fed. Pull the empty belt out, slide a shell into each link, and knock twice on the hatch.

**5. Upkeep.** Barrels foul and the turntable grinds\*. The small job is the brush from the shell locker, pushed down the barrel five times, with everyone making the same joke.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Case stuck, in the breech | The handle opens halfway, and it's hot | Kick the handle | Puller (Tools), new extractor claw (Parts) |
| Turntable dragging, under the seat | It turns well to port and badly to starboard | A crewmate pushes the seat | Grease and new rollers (Parts), jack (Tools) |
| Sight out of true, on the gun | You hit left of everything, always by the same amount | Aim right | Set it on a known star: driver (Tools), shims (Parts) |
| Firing line dead, at the breakers or in the cord | Click, nothing, and the red lamps at the ring are dark | Fire it by hand with the lanyard | New fuse or line (Cables), driver (Tools) |
| Barrel hot, all of it | Smoke, and the air over it shimmers. The shots start to wander | Wait, or a bucket of water | Swap the liner: liner (Parts), wrench and jack (Tools) |

**9. The game: Hot case.** The spent case is too hot to hold. You have two seconds before you drop it, and three steps to the bin. Pull, turn, throw. Then the fresh one, which must *not\* be thrown. Wrong order and there's a hot case rolling under the gunner's seat. **Hard because** it's quick, and the rhythm changes when the barrel gets hot. **Done well,** the gun fires every four seconds\* and the gunner never looks round. **Done badly,** somebody dances.

**10. Alone and with two.** Alone you ride in, fill the boxes and ride out again, so you count your shots\*. With two, it's a gun. With three, someone brings shells, and the room is full.

**11. Without gravity, and in an alarm.** Without gravity a case floats off spinning and stays hot, so throw it at the net. Firing pushes the seat, not the ship. In an alarm the guns keep whatever power they have, and that's a choice for [the bridge's rack](gravity-and-power.md#bridge-breaker-rack).

**12. Upgrades.** **Better extractor** (idea): 300 cr\* at the yard. **Laser canisters** (planned as the alternative to try in M5): no brass, but every shot takes power. **Aiming help** from [the server room](new-systems.md#server-room). **Old customs horn** (idea): from the officer's quest, makes a polite ship stop without a shot.

## Shell lockers and hoists

**State:** looks only; planned for M5 · **Where:** Fore of each gun room · **Ticket or plan:** [#227](https://github.com/Seth-Ab/LooseCrew/issues/227)

**1. What it's for.** The shells, and the way to get them to the gun without dropping one. A gun without its locker has four shots\*.

**2. Where it is, and what it needs and feeds.** A narrow closet that opens only into [its gun room](#gun-rooms). It needs nothing but arms, and a rail with a hoist.

**3. Today.** Looks only: [`shell_locker.gd`](../../scripts/ship/v2/shell_locker.gd) has LIVE SHELLS behind padded bars, a tally, a sling, a brush, and a hoist's hook on a rail that runs on into the gun room.

**4. Using it.** **Idea:** unlatch the bar, take a shell in both arms, walk three meters, put it in the ready rack. Or sling it on the hoist and push it along the rail.

**5. Upkeep.** Shells sweat and their caps loosen\*. The small job is to turn each one a quarter in its rack, and to do the tally honestly.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Bar's latch stuck, on the rack | It rattles, and won't open | Lift the bar and wiggle | New latch (Parts), driver (Tools) |
| Hoist trolley jammed, on the rail | It stops at the same place every time, over the door | Lift it over by hand | New roller (Parts), wrench (Tools) |
| Damp shells, in the bottom row | White bloom on the case, and a shot that goes "pfft" | Use them for practice | Dry them: charcoal bag (Filters), cloth (Tools) |
| Loose cap, on one shell | It ticks when you tilt it | Put it down. Slowly | Cap wrench (Tools), new cap ring (Parts) |
| Sling frayed, on its hook | Threads on the floor under it | Carry by hand | New sling (Cables), no tool |

**9. The game: Carry it like soup.** A shell has a mind of its own. A bubble in its cap shows how you hold it. Walk smoothly, take the corner wide, and keep the bubble in the ring. Run and it slides. If it leaves the ring it starts to tick, and it stops again if you stand still for two seconds. **Hard because** there's a doorway, a friend with a hot case, and a rock about to hit. **Done well,** the shell flies true: a little more damage\*. **Done badly,** it ticks louder. It never goes off in the ship. The crew doesn't need to know that.

**10. Alone and with two.** Alone, four trips before the fight fill the ready rack. With two, one passes through the door and nobody has to take the corner.

**11. Without gravity, and in an alarm.** Without gravity it's easier to hold level and much harder to stop. The hoist's rail is a rail for you, too. In an alarm the padded bars glow a little at the edges, so nobody walks into live shells in the dark.

**12. Upgrades.** **Bigger ready rack** (idea): 200 cr\* a side. **Powered hoist** (idea): yard, 350 cr\*, a shell a second from locker to breech, until the power goes. **Odd shells** (idea): flares, foam to seal your own hull, and one with confetti, for reasons, from a client who won't explain.

## Grappling hook

**State:** built; faults are ideas · **Where:** Workshop's bench, and a place on the shelf · **Ticket or plan:** [#11](https://github.com/Seth-Ab/LooseCrew/issues/11), [#270](https://github.com/Seth-Ab/LooseCrew/issues/270)

**1. What it's for.** It gets you across the hold without gravity, in a straight line, and brings a friend along. Without it you push off, aim and hope.

**2. Where it is, and what it needs and feeds.** It starts on the workshop's bench. It needs a surface and no gravity. It helps [everything that's far away](cargo-and-hull.md#hull-rocks-and-torn-panels).

**3. Today.** Built: [`grappling_hook.gd`](../../scripts/systems/grappling_hook.gd) fires 15 m, reels you in at 4 m/s while you hold the button, and lets go when you do. It's useless with gravity on. It never tangles.

**4. Using it.** With it in hand, press and hold RMB. Let go to drift on. Built.

**5. Upkeep.** The line twists a little with every shot\*. After many it comes out in curls. The small job is to let the hook spin free from a gallery for a minute.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Twisted line, on the reel | It fires short, and curls | Pull it all out and stretch it | Coil it new, or a new line (Cables), no tool |
| Tip blunt, on the hook | It bounces off with a "tink" where it used to bite | Aim at rails | File it: vise and file (Tools), new tip (Parts) |
| Spring tired, in the handle | It flies slowly, and falls short of 15 m | Fire from closer | New spring (Parts), driver (Tools) |
| Reel motor gritty, in the handle | It pulls in jerks and growls | Help with your arms | Clean it: brush (Tools), oil (Pantry) |

**9. The game: Figure of eight.** A line wound in circles twists. A line laid in eights doesn't. Hold the reel and draw eights with the mouse, even ones, while the line runs in. Each good eight lies flat with a soft slap. **Hard because** the line speeds up toward the end, and lopsided eights fall off the hand. **Done well,** 18 m\* for the next ten shots. **Done badly,** it's in circles, as always, and works as today.

**10. Alone and with two.** Alone, a quiet job on the bench. With two, one lays while the other walks the line out along the gallery and keeps it off the crates. It's also how you teach someone to throw it.

**11. Without gravity, and in an alarm.** The hook only works without gravity. For coiling, gravity helps, so do it while the floor is still the floor. In an alarm its hook is an easy thing to grab on the way: keep it in its place on the shelf.

**12. Upgrades.** **Longer line** (idea): 150 cr\* at the depot, 20 m, which reaches the length of the hold. **Soft tip** (idea): 100 cr\*, takes hold of loose items and crates, and of friends, who will object. **Second hook** (idea): one for each member, found on jobs.

## Jetpack

**State:** built, but not for sale · **Where:** On your back · **Ticket or plan:** [#12](https://github.com/Seth-Ab/LooseCrew/issues/12), PLAN M4

**1. What it's for.** Free flight without gravity. It's what the crew wants the first time they miss a rail.

**2. Where it is, and what it needs and feeds.** On the player, as a suit upgrade. [The suit room](cargo-and-hull.md#suit-room-suits-and-airlock) is where it should live, with its own bay and [a filling hose](air.md#filling-station).

**3. Today.** Built in [`player.gd`](../../scripts/player/player.gd): six directions, roll with Q and E, 5 m/s at most, and the body rights itself afterwards. It never runs out. Players only have it when the host starts with `--jetpack`. The shop doesn't sell it yet.

**4. Using it.** WASD, Space, Ctrl, Q, E with gravity off. Built. **Idea:** it runs on the air tank's bottle or on one of its own, about 40 s\* of thrust, filled in the air store.

**5. Upkeep.** Nozzles clog unevenly\*, so an old pack drifts to one side. The small job is one puff of each, held in your hand, before you put it on.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| One nozzle half blocked, on the frame | You always turn slowly to the left | Hold D a bit | Clean or change it: nozzle (Gas), wire brush (Tools) |
| Valve sticks open, on the bottle | It keeps pushing for half a second after you let go | Aim for something soft | New valve (Air), wrench (Tools) |
| Frame bent, on the harness | It pushes you up when you want to go forward | Lean | Straighten it in the vise (Tools), new strut (Parts) |
| Bottle low, on the back | Weak, then weaker, the same in all directions | Pulse and coast | Fill it at [the station](air.md#filling-station), or a new bottle (Air), no tool |

**9. The game: Trim it.** Paint a ring on the hold's wall. Hang in front of it, hands off, and watch where you drift. Then turn one of four small screws, and hang again. When you stay in the ring for five seconds, it's trimmed. **Hard because** two wrong screws can cancel out until you roll. **Done well,** it stops where you let go, for five trips\*. **Done badly,** you've learned to live with a left drift, like everyone else.

**10. Alone and with two.** Alone, it's slow and rather beautiful. With two, the friend turns the screws on your back while you hang there, and may not turn the one you asked for.

**11. Without gravity, and in an alarm.** Only without gravity, which is built. With gravity on it's a heavy rucksack that people wear to dinner. In an alarm it's the fastest way through the hold, and the easiest way into a bulkhead.

**12. Upgrades.** **It is an upgrade** (planned, M4, no price yet). After that, **second bottle** (idea): 200 cr\*. **Tow handles** (idea): 80 cr\*, a friend holds on behind you. It's already possible to be grabbed, but a pack doesn't work for whoever is held, which is built.

## Fire extinguisher

**State:** built; fires are planned, faults are ideas · **Where:** Landing, the FIRE point · **Ticket or plan:** [#278](https://github.com/Seth-Ab/LooseCrew/issues/278), [#279](https://github.com/Seth-Ab/LooseCrew/issues/279)

**1. What it's for.** It puts out fires, and with gravity off it throws you backwards, which will be used far more often.

**2. Where it is, and what it needs and feeds.** On the landing, beside the terminal. It fills up on its bracket. [Fires](new-systems.md#fire-detection-and-shutoffs) need it, and [the jetpack](#jetpack) will be jealous.

**3. Today.** Built ([#278](https://github.com/Seth-Ab/LooseCrew/issues/278)): [`fire_extinguisher.gd`](../../scripts/systems/fire_extinguisher.gd) is one real bottle on [a bracket](../../scripts/ship/v2/fire_bracket.gd) that fills it up. The ship can't burn yet, so for now it's only good for flying. The break-glass box beside it is looks only.

**4. Using it.** Built: take it, hold RMB, spray up to 4 m\* for 12 s\*. Without gravity it pushes you away from where you aim, up to 3 m/s\*, and whoever you hold or who holds you comes along. Holding on stops that. It's full again after 20 s\* on its bracket.

**5. Upkeep.** The powder cakes at the bottom\*. The small job is to turn it upside down and thump it whenever you walk past. Crews make a habit of it, and it looks like a greeting.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Powder caked, in the bottle | It feels heavy, and only gas comes out | Bang it on the floor, upside down | New powder: baking soda (Pantry), funnel (Tools) |
| Pin gone, on the handle | It goes off when you drop it | A fork through the hole | New pin (Parts), no tool |
| Horn split, on the hose | It sprays you as well as the fire | Point it round the crack | New horn (Gas), snips (Tools) |
| Bracket's filler dry, on the wall | The gauge stays where it was, even after a minute there | Fetch the filling hose | New washer (Air), wrench (Tools) |

**9. The game: Brace and sweep.** Aim at the foot of the fire, not at the flames, and sweep. Flames that you only hit on top come back. Meanwhile the push takes your aim away: with gravity it's a tug, and without it you're leaving. Hold a rail with the other hand, or put your back to the wall. **Hard because** the smoke hides the foot of it, and 12 seconds isn't long. **Done well,** out in four seconds, and enough left for the way home. **Done badly,** it's empty, and there's a blanket, a lid, or [the room's air](new-systems.md#fire-detection-and-shutoffs).

**10. Alone and with two.** Alone, always possible. With two, one is the wall: brace against your friend and they brace against the door. [#279](https://github.com/Seth-Ab/LooseCrew/issues/279) suggests that two are quicker, and here's why they would be.

**11. Without gravity, and in an alarm.** Without gravity the spray moves you (built), and flames are round balls that drift (planned). In an alarm the bracket's lamp stays lit, and the bottle's band can be found by its glow.

**12. Upgrades.** **Second one** (idea): 100 cr\* at the depot, for the engine room. **Foam filling** (idea): 80 cr\*, sticks to what it hits, and also seals a small tear, badly. **Steering horn** (idea): made at the bench, two handles. It's meant for aiming fires, and that's what everybody will say.

## Mess and galley

**State:** looks only · **Where:** Mess hall · **Ticket or plan:** [#226](https://github.com/Seth-Ab/LooseCrew/issues/226)

**1. What it's for.** Food, light, and the room where everybody wakes up. A crew that has eaten together should be a little better at everything, and a crew that hasn't should not be punished, only grumpy.

**2. Where it is, and what it needs and feeds.** Between the bridge and the cabins. It needs [the crew bank](gravity-and-power.md#breaker-rooms), [water](new-systems.md#water-and-plumbing) and [the pantry](#pantry). It heats the crew deck when the oven's on.

**3. Today.** Looks only: [`mess_hall.gd`](../../scripts/ship/v2/mess_hall.gd) has a four-burner stove, a sink, a fridge, pans, and a table that's always half set. Blacked-out players wake here, which is built.

**4. Using it.** **Idea:** take something from the pantry, put it in a pan, light the burner. Meals are items: a warm bowl can be carried to the engine room, and someone will be very glad.

**5. Upkeep.** Grease in the hood, crumbs everywhere else\*. The small job is to wash up, which on this ship is already the hardest thing to get done.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Burner blocked, on the stove | It lights on one side with a yellow flame | Use the next one | Clean it: wire brush (Tools), vinegar (Pantry) |
| Grease fire in the hood, over the stove | A crackle, orange light, and the smell of last week | A lid. Never water | [Extinguisher](#fire-extinguisher), then a new mesh (Filters), driver (Tools) |
| Sink blocked, under the window | It gurgles, and the washroom answers | A stick | See [the plumbing](new-systems.md#water-and-plumbing): plunger (Tools), new trap (Gas) |
| Fridge warm, by the pantry door | It hums higher, and the milk is a solid | Eat everything now | New compressor belt (Parts), driver (Tools) |
| Oven door's spring gone, on the oven | It falls open and hits shins | A fork in the catch. We're out of forks | New spring (Parts), driver (Tools) |

**9. The game: Flip night.** Everybody wants theirs brown on both sides. Flick the pan up with the mouse and catch what comes down, flat. A bigger flick gives a nicer flip and a worse landing. Three pans if you dare. **Hard because** the ship hiccups, and gravity is a bit different every day. **Done well,** the crew is "well fed": the first one to hold their breath today lasts 5 s longer\*. **Done badly,** there's one on the lamp. It's still there next week.

**10. Alone and with two.** Alone, cooking for yourself is allowed. With two, one flips and the other holds out plates. With six it's the evening.

**11. Without gravity, and in an alarm.** Without gravity it becomes soup: a hot, wobbling ball you herd into a bag with two ladles. Someone will get a face full, and it counts as eating. In an alarm the burners go out by themselves.

**12. Upgrades.** **Second oven tray** (idea): 60 cr\*. **The cook's pan** (idea): from the cook's own quest, nothing sticks. **Recipe cards** (idea): one from each system, each with a small different effect. None of them needed, all of them argued about.

## Pantry

**State:** looks only · **Where:** Behind the galley · **Ticket or plan:** [#229](https://github.com/Seth-Ab/LooseCrew/issues/229)

**1. What it's for.** Food, and the ship's chemistry set. Vinegar cleans contacts, oil frees valves, salt melts ice, flour makes paste. It's the seventh store, and the only one that smells good.

**2. Where it is, and what it needs and feeds.** Opens into [the mess](#mess-and-galley). It feeds the galley and half of the repairs on these pages. Its cold box needs [the crew bank](gravity-and-power.md#breaker-rooms).

**3. Today.** Looks only: [`store_pantry.gd`](../../scripts/ship/v2/store_pantry.gd) has shelves of tins, sacks, spices, nets of strange fruit and a cold box.

**4. Using it.** **Idea:** six things are real and can be taken: vinegar, oil, salt, soda, flour and clean water. Everything else is dinner. They come back at every depot for a few credits.

**5. Upkeep.** Things go off, and things get eaten\*. The small job is to put what you took back on its shelf, and to write on the list when it's finished, not when it's needed.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Cold box warm, on the starboard wall | It drips, and something in it is growing | Eat or throw out | New seal (Parts), driver (Tools) |
| Shelf rail loose, on any tier | Tins roll out one by one at each knock | A strap across it | Screws (Parts), driver (Tools) |
| Weevils in the flour, in the sack | The flour moves | Call it protein | New sack at the next depot; clean the shelf: vinegar (Pantry), brush (Tools) |
| Labels fallen off, on the floor | Twenty blank tins | Play the game below | New labels: marker (Tools), paste (Pantry) |
| Vinegar gone, on the list | An empty bottle, put back. Somebody did that | Lemon-like fruit from the net | Buy a bottle: the shop, then its shelf (Pantry), no tool |

**9. The game: What's in the tin.** After a knock the labels are on the floor. Pick up a tin and shake it: slosh, rattle, thud or nothing. Weigh it in your hand. Tilt it and count how fast it moves. Say what it is, stick the label on. **Hard because** peaches and soup are nearly the same, and coffee sounds like bolts. **Done well,** the right tin is there when somebody runs in for soda. **Done badly,** you'll find out at dinner. Six tins of bolts did come from somewhere.

**10. Alone and with two.** Alone, a calm job for the quiet part of a trip. With two, one shakes with their eyes shut and the other holds the labels, and you'll learn who has the better ears.

**11. Without gravity, and in an alarm.** Without gravity shaking is the only way, since nothing weighs anything, and thick things keep turning after you stop. In an alarm nobody is in the pantry, except when it's about salt.

**12. Upgrades.** **Nets** (idea): 40 cr\*, everything stays put. **Herb box** (idea): Fern's idea, grows one thing from the list per trip. **Bulk vinegar** (idea): a drum for 30 cr\*, ends the shortage, and the whole deck smells of it.

## Washroom

**State:** looks only · **Where:** Crew deck, off the landing · **Ticket or plan:** [#225](https://github.com/Seth-Ab/LooseCrew/issues/225)

**1. What it's for.** To get the soot off. A crew that looks like what it's been through is good. A crew that can wash it off is better.

**2. Where it is, and what it needs and feeds.** To starboard of the landing. It needs [water](new-systems.md#water-and-plumbing), [heat](new-systems.md#heating-and-ice) and [the crew bank](gravity-and-power.md#breaker-rooms). Its drain is right above other people's problems.

**3. Today.** Looks only: [`washroom.gd`](../../scripts/ship/v2/washroom.gd) has a shower with a two-minute rule, a zero-g toilet with thigh straps, a basin and a duck.

**4. Using it.** **Idea:** soot, grease and powder show on suits and stay until you wash. Two taps, one curtain, one shower at a time. The medicine box is for [the sick bay](new-systems.md#sick-bay).

**5. Upkeep.** Hair in the drain. Scale on the brass head\*. The small job is to clean the drain, and it's always somebody else's hair.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Drain blocked, in the tray | The water stands, and rises | Shorter showers | Hook it out: long hook (Tools), soda and vinegar (Pantry) |
| Hot tap's washer worn, on the wall | It drips at night, once a second, all over the crew deck | A string down to the drain, so it runs silently | New washer (Air), wrench (Tools) |
| Shower head scaled up, over the tray | It sprays everywhere but down | Stand somewhere else | Soak it: vinegar (Pantry), wrench (Tools) |
| Vacuum fan dead, in the toilet | It's quiet when it shouldn't be. Don't use it without gravity | HOLD ON | New small fan (Parts), driver (Tools), and gloves |
| Curtain rail off, on the ceiling | Everyone can see the duck | Stand on the curtain | New hooks (Parts), driver (Tools) |

**9. The game: Not too hot.** One is in the shower, one is at the two taps outside. Hot and cold each take two seconds to arrive. The one inside shouts, and the one outside turns. Every tap that somebody opens in the galley upsets it again. **Hard because** "hotter" always comes two seconds too late. **Done well,** a warm shower: clean, and humming for the rest of the trip. **Done badly,** the crew learns new words. Still clean, though.

**10. Alone and with two.** Alone, one arm out through the curtain, and you do both, badly. With two it's a trust exercise. With three, the third goes and runs the galley's tap on purpose.

**11. Without gravity, and in an alarm.** Without gravity the water wraps round you like a jelly, and you need the vacuum hose to get it off. In an alarm the water stops, and someone runs through the hold in a towel, which is why helmets have lamps.

**12. Upgrades.** **Mixer tap** (idea): 90 cr\* at the depot, ends the game and the friendship test with it. Some crews will send it back. **Warm rail** (idea): 60 cr\*, dry towels. **Second duck** (idea): earned. Nobody says how.

## Cabins

**State:** looks only; decorating and locking are planned · **Where:** Six, off the galleries · **Ticket or plan:** [#14](https://github.com/Seth-Ab/LooseCrew/issues/14), [#16](https://github.com/Seth-Ab/LooseCrew/issues/16), [#225](https://github.com/Seth-Ab/LooseCrew/issues/225)

**1. What it's for.** Your room. The one place aboard where nothing is your job. [CREW_QUARTERS.md](../CREW_QUARTERS.md) has the plan for filling it.

**2. Where it is, and what it needs and feeds.** Three on each side of the crew deck. They hang on [the crew bank](gravity-and-power.md#breaker-rooms) and [the heating](new-systems.md#heating-and-ice), and sit over the guns and the air store, so you hear everything.

**3. Today.** Looks only: [`cabin.gd`](../../scripts/ship/v2/cabin.gd) builds six, each with one big thing of its owner's, a bunk, a locker and an empty wall. The doors work. Decorating ([#16](https://github.com/Seth-Ab/LooseCrew/issues/16)) and locking the empty ones are planned.

**4. Using it.** Planned: hang up what you've earned. **Idea:** lie on your bunk while parked and hear the ship: a cabin is the best place to notice that something is wrong three rooms below.

**5. Upkeep.** Nothing in a cabin should ever make work for its owner between jobs. The small job is somebody else's: visitors straighten what a knock left crooked, which CREW_QUARTERS.md allows.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Rattle in the wall, behind a panel | It comes with the engines and stops when you get up | A sock between panel and wall | Clip (Parts), mallet (Tools) |
| Heater vent shut, at the foot of the bunk | Cold feet, and the room next door is a sauna | A blanket from the mess | New vent flap (Parts), driver (Tools). See [ducts](new-systems.md#air-ducts-and-vents) |
| Bunk's hinge loose, on the wall | It creaks once, then tips you out in the night | Sleep on the other end | New hinge (Parts), wrench (Tools) |
| Lamp's switch dead, by the bunk | It's always on, or always off | Unscrew the bulb | New switch (Cables), driver (Tools) |
| Fish are hungry, in cabin 4 | They all look at you | Crumbs | Fish food, on the list (Pantry), no tool |

**9. The game: What's that noise.** Tick. Tick. It's in the walls, and it only comes when it's quiet. Everyone freezes. Put your ear to the wall, move, and listen again: it gets sharper as you come closer, and stops for a while if you make a sound. **Hard because** the ship is full of honest noises, and one of your friends is doing it on purpose. **Done well,** you find a loose clip, a drip or a small animal, and you've caught tomorrow's trouble tonight. **Done badly,** you sleep with a pillow on your head, and tomorrow comes as it would have.

**10. Alone and with two.** Alone, step by step. With two, one listens on each side of the same wall and you knock to each other. It's the quietest game aboard, and it needs everybody to shut up.

**11. Without gravity, and in an alarm.** Without gravity things drift off shelves and tap on the ceiling, so half of the noises are your own mug. In an alarm your door never locks you in or keeps a friend out.

**12. Upgrades.** **Parcels and trophies** (planned). **Speaking tube** (idea): 50 cr\*, between two cabins of your choice. **Thick rug** (idea): the person below stops complaining. **Name on the door** (idea): free, in the crew's own lettering, on the first day.

## The seven stores

**State:** looks only, but for the air tanks and the filling station; planned in stage 5D · **Where:** Six on the main deck, the pantry above · **Ticket or plan:** [#229](https://github.com/Seth-Ab/LooseCrew/issues/229), PLAN 5D

**1. What it's for.** Where the parts are. Each store holds one kind of thing, so "it's a belt" means a place, and a repair is also a walk. Without them everything would come from one shelf and nobody would leave the workshop.

**2. Where it is, and what it needs and feeds.** Parts and Tools at the bow, Air and Filters to port, Gas to starboard, Cables aft, the Pantry upstairs. They need nothing but a tidy crew. **They feed every repair on these pages.** [The table on the first page](../SYSTEMS.md#what-is-in-which-store) says with what.

**3. Today.** Looks only, with two exceptions in the air store: the four air tanks and the plain one in its racks are real ([`store_air.gd`](../../scripts/ship/v2/store_air.gd)), and one cradle of [the filling station](air.md#filling-station) works. Everything else is scenery behind bars, so that nobody grabs it by mistake. Many shelf plates already fit this idea: O-RINGS, VALVES, COUPLINGS, CRIMPS.

**4. Using it.** **Idea:** the shelf fronts open. E on a bin gives you **one** part, and the bin shows how many are left. Tools hang on painted shadows in the tool store, and there's one of each: whoever has the wrench has the wrench. Parts are bought by the bin when parked, 10 to 40 cr\*.

**5. Upkeep.** Bins run low, and tools end up wherever they were last useful\*. The small job is to bring back what you used. An empty shadow on the wall says what's missing, and usually everyone knows who.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Bin empty, on the shelf | A bare bin with a note, if you're lucky | Take the part out of something you need less | Buy a bin at a depot, and put it on its shelf in the right store (Parts, for example), no tool |
| Tool missing, on the board | A painted shadow with nothing on it | A tool that's nearly right, at half the speed | Find it, or grind a new one at the bench (Tools) |
| Shelf bar bent by a knock, on a rack | It opens a hand's width and sticks | Fish it out with a hook | Straighten it: prybar and vise (Tools), new bar (Parts) |
| Parts mixed up, on the floor | A drawer of everything. It says VALVES | Take a handful and try them all | Sort it, below. Dividers (Parts), no tool |
| Lamp out, in a narrow store | You find the belt by feel, and it's a snake (it's a hose) | Leave the door open | New tube (Cables), no tool |

**9. The game: Back on its shadow.** A knock has emptied the tool board. Thirty seconds until the next one. Pick up, look at the outline, hang it there: the shapes are close, and a 13 isn't a 14. Whatever hangs right holds in the next knock, and the rest flies again. **Hard because** two people reach for the same shadow. **Done well,** for the rest of the trip every tool is where the wall says. **Done badly,** the wrench is under the drill press, and you'll hear about it when the pipe bursts.

**10. Alone and with two.** Alone, you save the four tools that matter. With two, one picks up and calls, "Curved, long, a hook at the end," and the other finds its shadow.

**11. Without gravity, and in an alarm.** Without gravity a store that burst open is a cloud of small parts, so shut the door, open it a crack, and catch them one by one. In an alarm each store's sign lights up if its part is what's needed: a small help from [the terminals](information.md#maintenance-terminals).

**12. Upgrades.** **Bigger bins** (idea): 100 cr\* a store. **Belt with four hooks** (idea): 120 cr\*, carry one tool besides what's in your hand. **Stock list** (idea): with [the server room](new-systems.md#server-room), every terminal shows what's left, so you know before you walk.

## Workshop: bench and spares shelf

**State:** spares shelf is built; bench is looks only · **Where:** Workshop, middle of the main deck · **Ticket or plan:** [#224](https://github.com/Seth-Ab/LooseCrew/issues/224)

**1. What it's for.** Where things are made and mended in peace. Spares hang here in sight, and the bench turns two broken things into one that works. Without it a crew can only buy.

**2. Where it is, and what it needs and feeds.** Between the bow and the hold, so everyone walks through. It takes from all of [the stores](#the-seven-stores), and holds [the rinse pump](air.md#rinse-pump). It needs [the bow bank](gravity-and-power.md#breaker-rooms) for its big lamp and the grinder.

**3. Today.** Built: six places for spares with a lamp that's green while they're full ([`spares_socket.gd`](../../scripts/ship/v2/spares_socket.gd)). Two air tanks, a plain tank and one spare cartridge start there. The hook starts on the bench, and its place on the shelf is empty. The bench, the drawers and the tool wall are looks ([`workshop.gd`](../../scripts/ship/v2/workshop.gd)).

**4. Using it.** Built: take a spare, put it back. **Idea:** clamp a broken part in the vise, and the drawing on the wall shows what it should look like. Two burnt breakers make a good one, two worn belts don't.

**5. Upkeep.** Shavings and empty mugs\*. The small job is to sweep the bench, and to put a rinsed cartridge back so that the lamp is green for the next one.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Vise's jaw loose, on the bench | The part turns while you file, and the edge comes out round | Pad it with a rag | New jaw screw (Parts), wrench (Tools) |
| Grinder's wheel chipped, at the end of the bench | It hops and spits | Use the file | New wheel (Tools), wrench (Tools) |
| Spare socket's lamp lies, on the shelf | Green, but the place is empty | Look, and don't trust lamps | New switch (Cables), driver (Tools) |
| Bench lamp dead, over the bench | You work in your own shadow | Someone holds a light, and moves it | New tube (Cables), no tool |

**9. The game: File it to fit.** A blank in the vise and the part's outline painted on a glass in front of it. Drag the file across where there's too much. You can take away and never add, so the last bit is done with long, light strokes. **Hard because** the blank warms up and grows a little, and what fits hot rattles cold. **Done well,** it's as good as a bought one and has your initials on it. **Done badly,** it's a bit loose: it works for one trip, and hums.

**10. Alone and with two.** Alone, it's twenty calm seconds. With two, one files and the other cools it with a wet rag, and tells you to stop just in time.

**11. Without gravity, and in an alarm.** Without gravity, filings hang in the air and get into everything, so the bench has a fan and a net. Strap yourself to it with one hand. In an alarm nobody files. The shelf with its lamps is what counts.

**12. Upgrades.** **Drill press** (it's already in the tool store, looks only): repair it and holes are straight. **Pattern book** (idea): each part you've made by hand once can be made without the glass. **Second spare rack** (idea): 100 cr\*, two more places, and the crew decides for what.

## Engine station and the bridge's second desk

**State:** looks only · **Where:** Catwalk, starboard platform; bridge, starboard · **Ticket or plan:** [#221](https://github.com/Seth-Ab/LooseCrew/issues/221), [#223](https://github.com/Seth-Ab/LooseCrew/issues/223)

**1. What it's for.** Two desks with screens that do nothing. The idea is one job for both: the engines run better when somebody looks after them. Without anybody there, they run as they do today.

**2. Where it is, and what it needs and feeds.** On the engine room's starboard platform, looking at all four drives, with its twin on the bridge, the fore desk to starboard. It needs [the thrusters](engines.md#thrusters), and [a line](information.md#line-frame) between the two.

**3. Today.** Looks only: [`engine_room_v2.gd`](../../scripts/ship/v2/engine_room_v2.gd) has the station with two screens. The bridge now has four crew desks ([`bridge_deck.gd`](../../scripts/ship/v2/bridge_deck.gd)). Two are in use or spoken for (the contract terminal, and the maintenance terminal), the fore one to port is proposed as [the call desk](information.md#call-boxes-and-the-bridges-call-desk), and **the fore one to starboard is this one.**

**4. Using it.** **Idea:** four sliders, one for each thruster, and four bars on the screen. Each engine has its own best place, and it wanders. Somebody at the station gets a few percent more out of them\*.

**5. Upkeep.** The sliders collect lint\*. The small job is a brush. The mug on the bridge's desk has been there since before the crew.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Slider scratchy, on the desk | The bar jumps when you touch it | Move it with tiny taps | New slider (Cables), driver (Tools) |
| Bar frozen, on the screen | One engine looks perfect, and has for an hour | Listen to that engine instead | New sensor at the drive (Cables), wrench (Tools) |
| Desk too hot, on the platform | The screens fade after a while. The gas column glows on it | Stand in between | New small fan (Parts), driver (Tools) |
| The two desks disagree, bridge against platform | One says three engines, the other four | Look out over the railing and count | Fix the line: cable and tester (Cables) |

**9. The game: Keep them in a row.** Four bars creep up and down, and the ship is happiest when they're level. Push the one that's furthest out, and the others feel it. Never two at once. **Hard because** the scrap engine lies, the heavy one is late, and the efficient one overreacts. **Done well,** 5% less gas while you're at it\* and a hum that people sleep to. **Done badly,** they shudder until you stop touching them.

**10. Alone and with two.** Alone, a nice place to spend a long leg. With two, the bridge asks for more and the platform says what the engines think of that.

**11. Without gravity, and in an alarm.** Without gravity you float over the best view of the ship, holding the railing. In an alarm it shows which engines run, so the bridge doesn't have to ask.

**12. Upgrades.** **Memory notches** (idea): 80 cr\*, mark a good setting for each engine. **Four-way link** (idea): yard, 400 cr\*, the sliders move together. **Telescope** (proposed for the first ship's observation deck, [#49](https://github.com/Seth-Ab/LooseCrew/issues/49)): here it's for reading ship names, and for looking at the rock that hit you.

## Couches, arcade, jukebox and seats

**State:** looks only; sitting is planned · **Where:** Mess hall, starboard · **Ticket or plan:** [#179](https://github.com/Seth-Ab/LooseCrew/issues/179), [#226](https://github.com/Seth-Ab/LooseCrew/issues/226)

**1. What it's for.** To do nothing together. Long trips need calm, and calm needs somewhere to sit. It's also the only system aboard whose failure everyone fixes at once.

**2. Where it is, and what it needs and feeds.** Around the low table, with the arcade machines and the jukebox by the aft wall. It takes 1\* from [the crew bank](gravity-and-power.md#breaker-rooms), and it's always the first thing somebody switches off.

**3. Today.** Looks only: [`mess_hall.gd`](../../scripts/ship/v2/mess_hall.gd) has two arcade machines marked OUT OF ORDER, a jukebox, cards and a dartboard. The game has no music yet. Sitting down is planned ([#179](https://github.com/Seth-Ab/LooseCrew/issues/179)).

**4. Using it.** Planned: E to sit, and to look round from there. **Idea:** three records, one coin slot, and an arcade game with two buttons, where the crew's best scores stay in the save.

**5. Upkeep.** Coins jam and buttons stick with jam\*. The small job is to empty the coin box, which pays for exactly one mug of tea.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Coin jammed, in the slot | It eats coins and blinks | Tilt it | Free it: long hook (Tools), oil (Pantry) |
| Needle worn, in the jukebox | Every song has rain in it | Call it atmosphere | New needle (Parts), driver (Tools) |
| Loose board, in the arcade machine | It resets when someone walks past | Nobody walks | Press it in: driver (Tools), new clip (Parts) |
| Record stuck, in the changer | The same song, for the third hour | Pull the plug, and take the blame | Untangle it: driver (Tools), new belt (Parts) |
| Couch spring through the cover, on the port side | You sit down and get up again | Offer the place to a guest | New spring and patch (Parts), snips (Tools) |

**9. The game: Thump it.** An old machine has one spot. Hit it with a flat hand in the right place, not too hard, and it comes back to life. The spot moves a bit each time it's been opened. Feel for the panel that sounds hollow. **Hard because** too soft does nothing and too hard resets the high scores. **Done well,** a free game and general respect. **Done badly,** the jukebox starts. The game inside is simple: a small ship, rocks, two buttons. It affects nothing at all, and that's a rule.

**10. Alone and with two.** Alone against the high score. With two, one button each. With a full couch, everyone else is an expert.

**11. Without gravity, and in an alarm.** Without gravity records don't stay on the plate, and darts fly straight and forever, so take them down first. In an alarm the music stops in the middle of a note, which is how the crew learns about alarms.

**12. Upgrades.** **Working machines** (idea): two parts from the yard, 60 cr\* each. **More records** (idea): one from every system. **Better seats** (idea): from a liner, 200 cr\*, and nobody wants to get up any more.
