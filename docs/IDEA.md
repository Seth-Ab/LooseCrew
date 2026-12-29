# LooseCrew (Loose Crew)

## The game

You and your friends are the crew of a working spaceship. From the bridge you can accept a delivery, pick up cargo, or answer a distress beacon. A job that looks easy on the chart can get complicated halfway there. The oxygen recycler quits. A friend leaves the bridge to find a tank. Then gravity goes, and the fastest way to engineering is to push off the ceiling and catch a rail beside the hatch.

LooseCrew is a first-person 3D co-op game. Its movement takes inspiration from *PEAK* and *GORN*, especially the feeling of reaching for something and using it to move your body. Part of getting good at the game is getting to know your own ship. You learn where the spare tanks are, which rail you can catch from the bridge, and who to call when a canister rolls out of reach.

## A working voyage

1. **Choose a contract aboard the ship.** A terminal presents several offers. Jobs include deliveries, collections, and distress calls. Some end on arrival. Others require picking something up and bringing it back or taking it to a third location.
2. **Plot a course.** The crew chooses how to reach the destination. Options could include flying directly, stopping for fuel, jumping between systems, or buying passage through a hyperjump portal. A star chart on the pilot’s desk shows the ship, fuel cost, known hazards, and depots, so the crew can weigh a shortcut against a longer route. The crew plots by hand: one reads a heading from the code book, another sets it on number wheels.
3. **Prepare and travel.** Load the cargo, secure loose equipment, and check where the tools and tanks are. Leaving is a crew job: tune the signal, balance the burn, and turn two launch keys together. These are short games on physical controls, each possible alone and quicker with two. Doing one well earns something, such as less gas or a quicker start. On the way the crew can fly the ship by hand, and with nobody at the yoke it holds its course. Quiet stretches give the crew time to move supplies, discuss a detour, or get ready for a hazard. A warning about debris matters more if someone still has time to secure the crate.
4. **Keep the ship running.** Diagnose faults, move equipment, and make repairs while underway. An incident can change what the contract is worth attempting. Continuing, diverting to a depot, and consuming a valuable spare should each be plausible crew decisions.
5. **Finish the job and collect the reward.** Deliver the cargo, complete the pickup and any subsequent leg, or fulfill the request received at the beacon. Rewards can include funds, useful items, upgrades, or unlocks.
6. **Decide where to go next.** Refuel at a depot, fly to an upgrade station, or take another job straight from the ship. Most repairs can be completed aboard. There is no central home station or mandatory trip back to a quest giver. The crew lives with its ship between contracts.

## Life aboard the ship

| Situation | What changes | What the crew does |
| --- | --- | --- |
| Oxygen recycler failure | The cabin’s breathable air starts running down. Personal tanks provide a limited air supply. | Put on tanks, tell others where spares are, and get the recycler working before the tanks run out. |
| Gravity stabilizer failure | Crew and unsecured objects drift. The former floor plan becomes a space players can cross in any direction. | Pull along rails, push across gaps, catch loose equipment, and reach the stabilizer to restore gravity. |
| Asteroid impact | The hull takes damage. A breach can make an otherwise accessible compartment dangerous. | Locate the damage, carry a patch or tool to the impact site, and repair the hull. |
| Combat | The ship needs maneuvering, the artillery needs servicing, and ordinary failures can still demand attention. | One crewmate steers or evades while others operate and reload the gun. Ejecting a spent shell and loading the next one should be a physical task. Swappable laser canisters are an alternative under consideration. |

A central control panel in the navigation room (the bridge) gives a crewmate a reason to stay there during a crisis. It can identify the affected compartment, warn of a system starting to fail, or show how far away the nearest depot is. “Aft still has air and we’re ninety seconds from the depot” gives the engineer something to act on. Anyone can leave the console, lend a hand, or take over another job. The rooms sit close enough that two people can run the ship while a larger crew can divide the work.

## Starting a game

Launching the game opens a start screen with three choices:

- **Make a Crew:** host a game. Start a new save or resume an old one. The player who makes the crew is its **Captain**.
- **Join a Crew:** join a crew someone else is hosting.
- **Settings:** split into tabs such as user, graphics and audio. Options are added as the game needs them.

Starting a new save opens the crew lobby, which is also the ship select screen. Crewmates join the lobby, and the Captain picks from the preset ships while the crew watches and gives input. The ships come in different sizes for different crew sizes.

When the game starts, the save is locked to that crew: the same players, and so the same number of players. A locked save can only be resumed with exactly those players. A player can have many save files, but each one belongs to one specific crew on its ship. Because a save always has the same crew, each member's room and cosmetics are stored on the ship in that save.

## The ship and its rooms

The first ship is **the Jerry-Rig**. For now it is the only ship in the ship select, and the game is built and tuned around it. More presets come once the game works well with it.

A crew is up to **six players** in the end, and the game is tuned for two or three until then. The ship in the game today has three crew rooms and takes at most three. It's being replaced by a bigger one with room for all six, the **[Jerry-Rig v2](https://claude.ai/artifact/Ehf7UJHF5HQpbgxG69Xkkp)** ([the plan](./PLAN.md#v2-the-new-jerry-rig)). It keeps every room below and adds:

- six cabins instead of three. The ones nobody lives in are locked;
- a mess and rec hall between the cabins and the bridge;
- a hold two decks tall in the middle, with a passage round it on each deck, so there are always two ways to a problem;
- four breaker closets, seven small stores and ten maintenance terminals, so that a repair takes the crew to different parts of the ship;
- a suit room with a door to the outside.

The Jerry-Rig has a fixed set of rooms. As it is today:

- **Engine room:** four thruster bays, the gas tank that feeds them, the gravity stabilizer and the other core ship systems. The crew connects each thruster to the tank with a hose. An observation deck looks out over it from the crew deck, with a small electrical room at one end.
- **Two artillery rooms:** one for each gun, possibly one gun on each side of the ship.
- **Navigation room:** the bridge, with the navigation chart and the system management screens. A ladder leads straight up to the crew deck.
- **Utility rooms:** storage, spares and cargo.
- **Crew rooms:** three, one for each crew member (see below). Six in v2.

It's pieced together from parts of many ships, starts almost bare, and fills up as the crew earns upgrades. [SHIP.md](./SHIP.md) is the full design of the current ship.

Within each room the crew can move and place items that belong to that room. This lets a crew arrange the ship the way it likes to work.

## Crew and their rooms

The crew are aliens of six kinds, who share one suit and one body size and differ in the head. The people with round heads in the game today are replaced in [V2](./PLAN.md#v2-the-new-jerry-rig).

The players in the lobby when a new game starts are the crew, and each member gets their own room. The crew is locked into the save, so each room stays with its owner. As the crew completes missions, each member unlocks new cosmetics for their room. Members usually get different cosmetics from each other, so the rooms grow apart over time.

At first the cosmetics come as mission rewards. Later, a personal money system will let each member buy the cosmetics they want. For now the only money is the crew's shared funds, which buy ship parts and upgrades.

## Movement, hands, and cargo

With gravity on, players walk through the ship. With gravity off, contact with the ship becomes the basis of movement. Prototype a single grip input first. Reach a surface to catch it, pull along a rail, aim a push, and release to drift until the next catch. A vertical maintenance shaft should offer a shortcut to someone who has learned the crossing. A level camera horizon and a slow suit-thruster pulse are proposed options for comfort and recovery after a missed grab. The horizon stays level except while jetpacking: a jetpack, a suit upgrade, flies in six directions and rolls, and the body eases back upright on the next grip or when gravity returns. A handheld grappling hook helps cross open space: fire a line at the ship, reel in, and let go to drift on.

Experiment with independent hands once that crossing feels good. A small tank might occupy one hand and leave the other free to climb. A bulky crate might need both hands, giving the crew a reason to send it floating ahead to someone waiting at a hatch. Design handholds and doorways around carrying and catching objects as well as moving people.

Tools, tanks, cargo, spare parts, and ammunition can share a few actions. Pick something up, carry it, pass it, let it drift, or fit it into a matching socket. A cartridge fits the recycler, a crate locks into its rack, and a canister slots into the gun. The crew should be able to see whether an item is loose, held, or secured.

## The ship as progression

The crew's shared funds pay for ship parts, upgrades, fuel and passage. Upgrades are bought where the work can be done. A bigger fuel tank lets the crew accept jobs beyond its old range. Better thrusters shorten a voyage. A hyperjump ticket makes a particular portal route affordable for one trip. Fuel depots keep the ship moving, while shipyards give the crew a destination worth saving for.

Two additional upgrade ideas are a cargo winch that lets one person move a bulky crate in zero gravity and an emergency battery that buys time during a repair. Both change what the crew can accomplish with the ship it already knows.

Two more keep setting off from becoming a chore. A skip panel lets the crew skip a launch game for a penalty that fits it, and a flight computer plays one game of the crew’s choice at an average level, with no bonus and no penalty.

### Communications

Players talk with proximity voice chat, so at first you only hear crewmates who are near you. Unlocks extend how far the crew can talk, one step at a time:

1. **Communication centers:** the bridge can call specific rooms. The crew places call boxes in rooms, and when the bridge calls a box, the bridge's voice comes out of that box. At this stage crew members can only listen.
2. **Two-way bridge communication:** crew members can answer the bridge through the boxes.
3. **Shipwide walkie-talkies:** they work like real ones. You press and hold a key to talk, and only one person can talk on a channel at a time. More channels are unlocked later.

### Bridge management systems

The bridge's management systems can also be upgraded. Communications is the first of these. Others are thermal sensors, oxygen readers and, eventually, cameras. The crew can install cameras wherever it wants and cycle through their views from the bridge.

### Saves

A proposed save records the crew size, the ship’s location, supplies, funds, fitted upgrades, contract progress, the cosmetics each member has unlocked, unlocked communications and bridge systems, where items, call boxes and cameras are placed in each room, so the crew can resume aboard.

## Proposed first contract

**Deliver a replacement oxygen recycler to a fuel depot. Halfway there, your own recycler fails. The customer’s part fits your ship.**

The crew can use personal tanks and race to the depot for full pay, repair its own recycler before the air runs out, or open the customer’s crate and install the replacement. In that last outcome the crew survives, docks with a reduced payout, and can still take another job. The contract should take about 10–15 minutes in a first playtest. Script the failure so different crews encounter the same decision. Later runs can vary failures and routes.

## Proposed development plan

The engine is Godot 4.7 with GDScript and Jolt physics (the default 3D physics engine since 4.6). It was chosen over Unity, Unreal and s&box for its cost, its open source and its plain-text project files. The prototype starts with two online desktop players using mouse and keyboard. The Jerry-Rig takes up to three, and networking is tested with up to four. The first milestone doubles as the engine go/no-go test. If networked zero-g movement and item passing can't be made to feel good under simulated latency, switch to Unity with Photon, the stack behind PEAK and R.E.P.O. Player count and input devices are open decisions. VR is not supported and is not planned.

Keep the playable interior stationary in its own physics space. Track the ship’s heading, speed, and route separately and use that state to drive the view through the windows. Apply an impact impulse to loose objects when the ship is struck. A player holding a rail then has a stable point of contact even during a turn.

Use a player-hosted session for the prototype. The host resolves gravity changes, air supply, item ownership, and contract outcomes. Let each player look and reach immediately. Test catches with simulated network delay and tune movement prediction if corrections spoil the landing. Godot’s ENet multiplayer support is the starting point for local and LAN testing. GodotSteam is the planned route to internet invites and relay connectivity, and netfox is an option if client prediction needs more than a hand-rolled solution. Reconnection needs testing ahead of wider playtests.

| Milestone | Playable test |
| --- | --- |
| Two-player movement room | Build a corridor, a shaft, rails, one tank, and a gravity switch. Two friends on separate machines can cross the shaft, recover after a miss, and pass the tank into a socket. Both see who holds it. |
| One emergency | Connect the navigation room, a utility room, and the engine room. A bridge alarm, tanks, and a spare cartridge give two first-time players enough information and equipment to diagnose and fix a recycler failure. |
| One complete voyage | Offer jobs aboard, provide a route choice, run the recycler contract, dock, pay the crew, and fit an upgrade at a shipyard. Resume the saved ship and choose the next job. |
| The new Jerry-Rig | Walk the bigger ship as plain blocks first, then do a full job aboard it, then a repair that uses its terminals, stores and breakers, with two players and with three. |
| Repeat voyages | Add distress pickups, breaches, gravity failures, route-dependent incidents, the launch games and, last, flying by hand. Check that two players can keep up and three can each find useful work. |
| Combat | Try one encounter with one reloadable gun in its artillery room, then add the second gun. Check whether evasion, reloading, and repairs create interesting choices while the crew still cares about its contract. |

The first design decisions to settle in play are which grips feel natural on a mouse and how much information belongs on the bridge versus at the failing machine. How crews handle the tank crossing and the recycler delivery should guide those decisions.
