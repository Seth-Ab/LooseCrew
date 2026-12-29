# Plot and progression

> **This is a placeholder plot, not the final one.** We will keep changing and updating it. The story, characters, names, systems, order and numbers can all be replaced, so don't treat anything here as settled, and don't build from it without a ticket that says so.

Status: first draft, nothing here is built. **Decided** marks the direction the owner asked for on 2026-12-28, and even that can change as we play. Everything else is a proposal. Numbers marked * are placeholders to tune in play. This page spoils the whole story.

The game crosses eight star systems, always in the same order. Each one is harder than the last, sells something the others don't, and holds one chapter of the main questline. To reach the next, the crew earns a jump ticket and flies to a jump station. When a system opens, its patch of the map lights up.

The [map of all eight systems](https://claude.ai/artifact/JZgHZac6NWEsccMspvt7tp) is interactive: step through the game and watch it light up.

**Decided:**

- Eight preset systems, each harder than the one before.
- A main questline that moves forward, and unlocks things, as the crew does.
- Moving between systems takes a paid jump ticket and a trip to a jump station.
- A system's area on the map lights up when it's unlocked.
- Some systems have a specialty worth going back for, such as an advanced shipyard, or a big bazaar with rare items for crew rooms.
- Some quests, main ones included, send the crew back to an earlier system to visit someone or somewhere.

## The story in short

The Jerry-Rig's bridge is the nose of a tour ship, the *Fair Prospect*. Forty years ago it was seven stops into a tour of eight when the last jump gate closed. The passengers were sent home. Five of them kept their tickets.

Each of the five later took a ship and tried to reach the last stop another way. Each came back with a wreck. Morrow Yard bought all five wrecks, cheap, and built one ship out of them and the old tour ship's nose. **It's yours.**

So every owner learned one part of how to get through, and every part of your ship is a piece of the answer. The crew finds the owners, collects what they know, and finishes the tour.

**Who's in the way:** Through Line, the company that runs the jump stations and sells you every ticket. It isn't evil. It's polite, it has forms, and it closed the last gate because only eleven people a year used it. It would rather nobody brought that up.

**The tone:** funny on top, a little sad underneath. No chosen ones, no saving the galaxy. Some people were promised a nice view.

### Who's who

| Who | Ship they lost | Where it is on yours | What they know |
| --- | --- | --- | --- |
| **The Guide**, a recording | The tour ship | Bridge | The tour, and who's missing from it |
| **The cook** | A freighter | Utility room, the old galley | **When:** the gate went dark, but it wasn't broken |
| **The sleeper** | A sleeper ship | Crew rooms | **Where:** a chart, hidden in a bunk wall |
| **The captain** | A patrol boat | Port gun room | **What:** a log that says "gate in working order" |
| **The heir** | A liner | Gravity stabilizer | **How:** the tuning that holds a ship together in a cold gate |
| **The officer** | A customs cutter | Starboard gun room | **Who says so:** an old code the gate still obeys |
| **The stationkeeper** | None. Still at work | Corridor, a station module | Everything. Nobody has asked in forty years |

They're voices, text and passengers. The crew can't walk around on planets, so people call, dock alongside or come aboard.

## The eight systems

| # | System | What it is | Specialty | What gets harder |
| --- | --- | --- | --- | --- |
| 1 | **The Shallows** | Where you start. The whole star map built so far | Morrow Yard, a small honest shipyard | One problem at a time, with plenty of warning |
| 2 | **Kettle** | A gas giant ringed by fuel works | Gas, fuel cells and thrusters | Less warning |
| 3 | **Magpie** | Three hundred barges tied together | **The Bazaar:** rare things for your rooms | Trouble at opposite ends of the ship |
| 4 | **The Snarl** | A wreck field that never settled | Salvage and parts | Repairs in the dark, floating or on tank air |
| 5 | **Grand Slip** | The shipyard the rich use | **The advanced shipyard** | Two problems at once |
| 6 | **The Narrows** | Two planets, one lane, many patrols | Bridge systems, permits | Few spares, inspections, and people who shoot |
| 7 | **Hush** | Radios don't work here | Deep surveys, the best-paid work | All of it, with no calls between rooms |
| 8 | **Last Stop** | The end of the tour | The view | Nothing. You've earned it |

The order of difficulty is the one in [QUESTS.md](./QUESTS.md#what-makes-it-harder): each system adds one new kind of hard. Repairs never get slower, and parts never break more often just because you're further out.

**Every system has** at least two places with fuel, one plain repair dock, a jump station, its own contracts, and always one gentle job on offer.

**System 1 is already there.** Its eight places, from Berth 9 to The Far Survey, are the ones in `assets/star_map.tres`. It only needs a jump station.

### What each system unlocks

Ship parts are sold where the work is done, so an unlock is a reason to come back.

| System | Ship | Rooms and crew |
| --- | --- | --- |
| The Shallows | A second thruster, one fuel cell | Things from depots and rescues |
| Kettle | Standard and efficient thrusters, the last fuel cell, the fuel pump | Call boxes, so the bridge can call a room |
| Magpie | The skip panel | The Bazaar's stock, terminal screen colors, the jetpack |
| The Snarl | Cargo winch, emergency battery | Two-way call boxes, odd things from wrecks |
| Grand Slip | Heavy thrusters, the better stabilizer, the flight computer, both guns | Fine furniture off liners |
| The Narrows | Thermal sensors, oxygen readers | Walkie-talkies, confiscated goods |
| Hush | The sensor dish | Deep survey finds |
| Last Stop | Nothing for sale | One trophy for every member, and a window seat |

What the pump, the dish and the better stabilizer do is still open ([#49](https://github.com/Seth-Ab/LooseCrew/issues/49)).

## The main questline

One chapter for each system. A chapter is two to four special contracts among the normal offers, and its last one lets the crew buy the next ticket. The crew can always leave the story alone and take ordinary jobs.

Each chapter from 1 to 7 ends with a small choice that marks the ship, and a trophy for every member.

### 1. Mind the step (The Shallows)

After the crew's first few paid jobs, the bridge starts talking. "Welcome aboard the *Fair Prospect*. We are at stop one of eight. Five guests have not yet boarded." It won't stop.

- **Do:** take the Guide's cracked voice box to Morrow Yard. The foreman remembers the bridge, and the five wrecks that came in with the same scorch marks.
- **Ends with:** the crew's first jump ticket.
- **Choice:** let the Guide talk, or turn it down to text.

### 2. One last dinner service (Kettle)

The fuel works' cook looks through your cargo door and recognizes the galley.

- **Do:** a run of hot dinners that shows off the fuel lanes. Then **go back to Old Relay** in The Shallows, with the cook aboard, to cook one last meal for the old crew. (This is the existing contract `soup`.)
- **You learn:** the gate went dark in the middle of lunch. Nothing broke.
- **Choice:** the cook's pan stays on your shelf, or goes home with its owner.

### 3. Ninety years, please (Magpie)

Someone at the Bazaar paid to sleep for ninety years, long enough to reach the last stop without a gate. The ship was scrapped after thirty-one. The bunk they slept in is now one of yours.

- **Do:** find which of the three bunks it was, take the wall panel off and get the chart out. A dealer has the other half and wants a favor **back in Kettle** for it.
- **You learn:** where the last gate is. It isn't on any map Through Line sells.
- **Choice:** the sleeper's name stays scratched in the wall, or gets a proper plate.

### 4. In working order (The Snarl)

A distress call from a retired patrol captain, who is not in distress and wants company.

- **Do:** fly into the wreck field for the patrol boat's log while the field shifts. Its lock needs a part only **the Bazaar** sells.
- **You learn:** the last inspection of the gate says "in working order", signed the day it closed.
- **Choice:** the port gun room gets its old boat's name back, or yours.

### 5. The liner would like it back (Grand Slip)

A very polite lawyer writes about your gravity stabilizer. It belongs to a liner, and the family wants it returned.

- **Do:** meet the heir, who doesn't care about the stabilizer and does care about the ticket. Prove whose it is with the liner's nameplate, which is **back in The Snarl**. Then take the heir on a test flight with gravity off the whole way.
- **You learn:** how to tune the stabilizer so a cold gate doesn't shake a ship apart.
- **Choice:** keep the old stabilizer, or trade it for the better one at a good price.

### 6. Anything to declare (The Narrows)

Your starboard gun room still answers a customs code, and a patrol thinks you're one of theirs.

- **Do:** play along for one inspection round, hide what shouldn't be aboard, and find the officer who used that code. **Go back to Grand Slip** to have the old transmitter mended. Someone else wants the code too, and they have guns.
- **You learn:** the code still works, and it opens gates.
- **Choice:** hand the crew's fake badge back, or keep it on the wall.

### 7. It got louder (Hush)

No radio, no call boxes and no walkie-talkies. But the survey dish picks up a voice, once a day: "The 8:15 to all stops is delayed. We apologize for the wait."

- **Do:** follow it, on a long and careful trip, to a dead gate. All five things you know fit it, but there's no control room to use them from. **Go back to Morrow Yard**, where the story started, and ask for the bill of sale for your corridor: "Station module, one. From the last gate."
- **You learn:** the gate's control room has been the hallway outside your kitchen all along.
- **Choice:** tell Through Line what you're about to do, or don't.

### 8. Stop eight of eight (Last Stop)

- **Do:** pick up all five guests, who are waiting together **at the Bazaar**. Five passengers, three bunks. Take them through Hush to the gate, and plug the ship in as its missing room.
- **The jump:** nobody sells a ticket for this one. The whole ship does it by hand: the chart on the bridge, the code in the starboard gun room, the tuning in the engine room, dinner in the galley, and the launch keys together at the end. Two players can do it by running.
- **You arrive:** no alarm. The stationkeeper opens the door, says the 8:15 is forty years late, and stamps five tickets. Then everyone looks out of the window.
- **Last choice:** leave the gate open for everybody, or close it behind you and keep the place quiet. An open gate brings visitors and jobs. A closed one stays yours.

**Then the game goes on.** All eight systems stay open, the hardest contracts appear everywhere, and the Guide starts the tour again from stop one.

## Moving between systems

1. **Earn it.** Finish the chapter. The jump station then sells a ticket to the next system.
2. **Buy it.** At a jump station, from the crew's shared funds. It prints on paper, like a docket.
3. **Fly to the station.** It's a place on the star chart, usually at the far side of the system, so the last leg is a real trip.
4. **Jump.** Clip the ticket to the pilot's desk, tie down what's loose and turn the launch keys. The jump takes about a minute*, uses no gas and shakes everything. The new patch of the map lights up.

| Ticket | Price* |
| --- | --- |
| First passage to a new system | 1,500 cr to Kettle, then about 1,000 more for each system after |
| Return to any lit system | 200 cr, however far |
| Last Stop, the first time | Not for sale |

For scale, today's contracts pay 400 to 2,600 cr.

**Rules that keep it fair:**

- **One jump back, always.** From any station you can go straight to any lit system. Going back should be a plan, not a commute.
- **Return tickets are cheap,** and a main quest that sends you back pays for them.
- **Nobody gets stranded.** A broke crew can always take a gentle job, and Through Line gives return passage on credit.
- **The crew chooses when to move on.** Danger goes up because you bought a ticket, never because you did well.

## Reasons to go back

| Reason | Example |
| --- | --- |
| **Specialties** | Decorate at the Bazaar, rebuild at Grand Slip, fill up in Kettle |
| **The main quest** | Chapters 2 to 8 each send you back once |
| **People** | The cook writes when there's a new recipe. The captain is lonely again |
| **Jobs across systems** | A crate from Kettle to The Narrows, tickets paid by the client |
| **It's changed** | Old Relay reopens its canteen after chapter 2. Morrow Yard hangs up a picture of your ship |
| **It's easier now** | The first rocky lane is a joke with four thrusters, and that feels good |

**The Bazaar** sells pieces for crew rooms that no parcel holds, from a stock list on a screen while docked. The stock changes after each contract*. "Rare" means that only the Bazaar has it: there are still no rarity tiers, as decided in [CREW_QUARTERS.md](./CREW_QUARTERS.md#parcels-instead-of-loot-boxes). It's paid for with personal money, so it can't open before that exists.

**Grand Slip** fits the parts no other yard can. The plain yard in each system still does repairs, so nobody has to go back just to fix something.

## The map

- **On the bridge:** the star chart gets a second view, one step further out, with all eight patches. The first is lit when the game starts, and the rest are dark shapes with no names.
- **When a system opens,** its patch lights up in its own color, with its name and what it's known for. Everybody aboard sees it at once.
- **The last patch** never shows a price, only "Closed for maintenance".
- **It's a keepsake:** a poster of the map for your room, lit as far as your crew has come.

## How long it takes

About five jobs in each of the first seven systems*, story ones included. That's 35 jobs, and at roughly 25 minutes* each with the time between them, about 15 hours, plus the finale. For a crew that plays 90 minutes a week, that's ten weeks or so.

After a break, the Guide sums up: "Previously, on your tour." It should take under a minute.

## Building it

Under the ship's rules, the host owns which systems are lit, which tickets exist and how far the questline is. All of it is saved with the ship.

| Step | What | When |
| --- | --- | --- |
| 1 | A jump station in The Shallows, a ticket, and Kettle with three places | After M3's playtest, once there are saves (the crew's funds exist since #147) |
| 2 | Chapter 1, and one return trip (chapter 2) | After five kinds of contract are fun |
| 3 | Magpie with the Bazaar, and The Snarl | After personal money, and after breaches |
| 4 | Grand Slip and The Narrows | With M5's guns |
| 5 | Hush, Last Stop and the ending | Last |

**Test one thing first:** two systems and one jump. Is buying the ticket exciting, and does going back feel like visiting or like an errand? If it's an errand, fix that before making six more.

## Decisions for you

| Question | Proposal |
| --- | --- |
| Is finishing the tour the main story? | Yes. It uses the ship you already have |
| Must a chapter be finished to buy the next ticket, or is money enough? | The chapter too, or the story falls behind the map |
| Are systems opened strictly in order? | Yes for the first visit. After that, jump anywhere |
| Can a crew carry a normal job through a jump? | Yes, but only ones made for it |
| Do Tin Harbor and The Far Survey stay in The Shallows? | For now. They're long, late-game trips, and could move to Kettle and Hush |
| Does the Bazaar wait for personal money? | Yes. Shared funds never buy decor |
| Does the story end, and does play go on after? | Yes to both |

## What this changes elsewhere

None of these has been edited.

| Where | Now | Would change to |
| --- | --- | --- |
| [QUESTS.md](./QUESTS.md#a-story-but-not-a-campaign) | Proposes a light thread, "not a campaign", with nothing locked behind it | This questline, which unlocks systems |
| QUESTS.md | The sleeper slept ninety years, and the stories come in any order | Paid for ninety, woken after thirty-one, and one story for each system |
| [IDEA.md](./IDEA.md) | Jumps and portals are options, with one ticket for each trip | Jump stations and tickets as above, and a main story |
| [PLAN.md](./PLAN.md) | No systems, jumps or story in any milestone | The steps under [Building it](#building-it) |
| [ROOM_ITEMS.md](./ROOM_ITEMS.md) | Seven pools and the trophies | A Bazaar pool, and one trophy for each chapter |
