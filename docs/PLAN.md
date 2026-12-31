# LooseCrew Implementation Plan

This plan turns the concept in [IDEA.md](./IDEA.md) into a build order. Each milestone ends with a playtest. Don't start the next milestone until that playtest passes.

## Baseline decisions

| Area | Decision for the prototype | Status |
| --- | --- | --- |
| Engine | Godot 4.7, GDScript, Jolt physics | Decided, pending the M1 go/no-go test. Fallback: Unity 6 + Photon. |
| Platform / input | Desktop, mouse and keyboard | Working choice. Gamepad is not planned yet. |
| VR | Not supported | Decided. Not planned. |
| Players | Up to 6 online per crew in the end. Tuned for 2–3 until [V2](#v2-the-new-jerry-rig) is done. The current ship holds 3, and networking is tested with up to 6 (#197). | Decided on 2026-12-29. |
| Networking | Player-hosted, host-authoritative. ENet for local/LAN, GodotSteam for invites and relay. netfox if prediction needs it. | Working choice. |
| Browser play | Not in scope | Revisit later. |
| Ships | Preset ships of different sizes, picked when starting a new save. The first and only one for now is the Jerry-Rig. Today it holds 3, and [V2](#v2-the-new-jerry-rig) rebuilds it with room for 6. | Decided. More presets come after the game works with the Jerry-Rig. |
| Start screen | Make a Crew (new save or resume), Join a Crew, Settings | Decided. |
| Crew lobby | The lobby is also the ship select. The Captain (who made the crew) picks the ship while the crew watches. | Decided. |
| Saves | When the game starts, a save is locked to its crew: the same players and number of players. Only that crew can resume it. A player can have many saves. | Decided. |
| Settings | Tabs (user, graphics, audio and so on), filled in as features need them | Decided. |
| Ship rooms | Fixed rooms: engine room, two artillery rooms (one gun each, possibly one per side), navigation room (bridge), utility rooms, and one crew room per member | Working choice. |
| Money | One shared crew fund for ship parts and upgrades | Decided for now. Personal money for cosmetics comes later. |

## Architecture

### Ship interior and ship motion

- The playable interior never moves. It lives in its own physics space, so rails and floors stay put for anyone holding on, even during a turn.
- A separate `ShipState` (heading, speed, position on the route) drives what players see through the windows: the skybox, the starfield and any nearby objects.
- An impact sends an impulse to every loose `RigidBody3D` in the interior. Players holding a grip are not affected.

### Authority and networking

- The host is authoritative for gravity state, air supply, system health, item ownership, socket contents and contract outcomes.
- Clients predict their own look and reach right away. The host confirms grabs and item ownership.
- Use `MultiplayerSpawner` for players and items and `MultiplayerSynchronizer` for replicated state.
- Test every movement feature with simulated latency (for example 100–150 ms with jitter) before calling it done.

### Core systems

| System | Responsibility | Folder |
| --- | --- | --- |
| Player controller | Walking, grip/pull/push/release in zero-g, missed-grab recovery (thruster pulse), the grappling hook reel, camera comfort | `scripts/player/` |
| Hands & items | Pick up, carry, pass, release to drift, fit to socket. Shows whether an item is loose, held or secured. | `scripts/player/`, `scripts/systems/` |
| Sockets | Typed receptacles (recycler cartridge, crate rack, gun canister) | `scripts/systems/` |
| Ship systems | Oxygen recycler, gravity stabilizer, hull integrity, power. Each one can fail and be repaired. | `scripts/ship/` |
| Bridge console | In the navigation room: alarms, affected compartment, failing systems, distance to the nearest depot. Upgradable management systems: communications, thermal sensors, oxygen readers, cameras. | `scripts/ship/`, `scenes/ui/` |
| Voice & comms | Proximity voice chat. Unlockable tiers: bridge-to-room call boxes (listen only), two-way boxes, then push-to-talk walkie-talkies with one speaker per channel and more channels later. | `scripts/network/`, `scripts/ship/` |
| Ship layout & rooms | The fixed rooms of each preset ship (the Jerry-Rig first), and moving and placing room-specific items within a room | `scripts/ship/`, `scenes/ship/` |
| Crew & quarters | The crew locked to a save, the Captain, one room per member, per-member cosmetic unlocks from missions | `scripts/systems/`, `scenes/ship/` |
| Contracts & routes | Job offers, route chart (fuel, hazards, services), scripted incidents, payouts | `scripts/systems/` |
| Economy & upgrades | Shared crew funds, shipyard and depot purchases of parts and upgrades, fitted upgrades | `scripts/systems/` |
| Save/load | Crew size, ship location, supplies, funds, upgrades, contract progress, unlocked cosmetics, unlocked comms and bridge systems, placed room items, call boxes and cameras | `scripts/systems/` |
| Networking | Host/join, lobby, player spawning, latency simulation | `scripts/network/` |
| Menus | Start screen (Make a Crew, Join a Crew, Settings), new or resume save, crew lobby with ship select, settings tabs | `scripts/ui/`, `scenes/ui/` |

Scenes live in `scenes/ship/` (rooms, ship layout), `scenes/player/` and `scenes/ui/`. Art and audio go in `assets/`.

## Milestones

### M0: Project setup

- [x] Open the project in Godot 4 and commit the generated settings.
- [x] Set up input actions: move, look, grip, push, interact, drop.
- [x] Build a host/join screen with a local loopback test and a two-instance launch.
- [x] Add a debug overlay: FPS, ping, authority owner of the held item, gravity state. The held-item line is a placeholder until M1 adds items.
- [x] Add a simulated latency toggle.

**Done when:** two local instances connect and see each other move.

**Status:** done. `tools/smoke_test.sh` passes headless, with and without `--latency=120`, and the manual two-window check on one machine passed. Not yet tested: two machines on the same network (including Mac ↔ PC).

### M1: Two-player movement room

- [x] Gray-box a test room: corridor, vertical maintenance shaft, rails, hatch.
- [x] Walking with gravity on.
- [x] A global gravity switch that the host owns and replicates.
- [x] Single-input zero-g grip: catch a surface in reach, pull along a rail, aim a push, release to drift. The push is for zero-g only (#75), and only rails and ladders can be pulled along (#76).
- [x] Missed-grab recovery: a slow suit-thruster pulse. Optional level camera horizon.
- [x] One tank item with pick up, carry, pass and release to drift.
- [x] One socket that accepts the tank.
- [x] Held/loose/secured state visible to both players.
- [x] Grappling hook (added in the movement overhaul, #11): a handheld tool. In zero-g, RMB fires a line up to 15 m that attaches to the ship, holding RMB reels in to about 1 m from the anchor, and letting go detaches.
- [x] Jetpack (added in the movement overhaul, #12): a suit upgrade, given to every player by the host's `--jetpack` flag until the shipyard sells it (M4). In zero-g, while not gripping, it thrusts in six directions and rolls on Q/E, with no level horizon. Drop and throw moved from Q to G for everyone.
- [x] Grabbing a crewmate (added in the movement overhaul, #10): in zero-g, LMB with an empty hand on a crewmate in reach grabs them, and the two move as one until LMB is let go.
- [x] Crew characters and the crew locker (added ahead of M3): crewmates are full characters with a look the player picks, instead of capsules. The design is in [CHARACTER.md](./CHARACTER.md) and the build in [CHARACTER_TECH.md](./CHARACTER_TECH.md).

**Playtest:** two friends on separate machines cross the shaft, recover after a miss and pass the tank into the socket. Both can see who is holding it. Repeat with simulated latency.

**Engine go/no-go:** this playtest also decides the engine. If a few weeks of tuning can't make grabs, catches and the tank hand-off feel good under simulated latency (no visible snapping or rubber-banding of held or drifting items), stop and move to Unity 6 + Photon before starting M2. Only the M1 prototype is lost. The design docs carry over.

**Status:** done. The owner ran the playtest with a friend and passed it on 2026-12-27, so the engine stays Godot. `tools/smoke_test.sh` passes headless with and without `--latency=120`. It covers pick up, release, re-take, socket insert, take out, zero-g drift, a client-requested gravity switch and a rail catch. The client also grips the floor and holds each of WASD, and every peer sees its hand stay in one place. It then covers the LMB grab in zero-g: the client grabs the drifting tank, lets go, grabs it again, presses E to carry it, lets go of LMB with the tank still in hand and sockets it. It can't grab the tank in the socket or in the host's hand, and a grab sent anyway is denied, leaving the tank with the host on both peers. Meanwhile the host fires the grappling hook at a wall and reels in: the client sees the line attach and detach, and a peer that joins while it's attached sees it attached from the start. Under 120 ms simulated latency each way, the client's drifting tank stayed within 2.5 cm of the host's. `tools/movement_test.sh` also passes headless. It checks the ladder climb speed and the climb onto the deck (no jump in a tick or a drawn frame, with an item in hand, and with gravity going off or a blackout partway), that Space on a ladder with gravity on neither charges nor launches a push (and that gravity coming on drops a charge started in zero-g), a zero-g floor grip that stores no speed and stays put while each of WASD is held (#76), a full push up the shaft that is caught at the top and settles, the thruster pulse with its cooldown, and a slide along a rail across the view with D and then A, with gravity on and off, at `CLIMB_SPEED` (W doesn't move the player along it). In both worlds (the bay, and the Jerry-Rig's engine room) it fires the grappling hook at a wall about 7–8 m away: the reel reaches `REEL_SPEED`, letting go of RMB detaches the line and keeps the velocity, and a second shot reels in to a stop about 1 m from the anchor. A shot with nothing within 15 m misses and doesn't pull, and RMB with gravity on does nothing. It also checks every frame that the player stays in the room and never passes through a wall. In both worlds it also flies with a jetpack (in the bay and in the Jerry-Rig's engine room): each of the six thrust keys, held from rest with the body turned and rolled, moves the player along the matching body axis at the expected speed, holding W at 5 m/s adds nothing more, and letting go slows the player down. Q rolls 90° at 90°/s, after which W, D and Space thrust along the rolled body, and E with nothing targeted rolls back. E aimed at a floating item picks it up without rolling, E with nothing targeted rolls with the item in hand, Q rolls without dropping it and G drops it. A grip on the shaft floor, and gravity coming on, ease the body back upright over 0.5 s (not at once), facing the same way, with the body following. Without a jetpack, WASD, Ctrl and Q do nothing while drifting and Space still fires the pulse. `tools/smoke_test.sh` also has the host give itself a jetpack by RPC before a third peer joins, which hears of it on connect, and then roll 90°: the client and the late joiner see the host's player rolled -90° (also under `--latency=120`). `tools/session_test.sh` runs its host with `--jetpack`, and each late joiner's spawn data gives the host and itself a jetpack. `tools/session_test.sh` passes headless with and without `--latency=120`. It runs a host and three clients with gravity off. A client that joins while the tank is held, secured or drifting sees the host's state, the tank within 5 cm of the host's position, and gravity off. When the holder quits mid-carry, the host turns the tank loose and the others see it. When the host quits, the clients return to the menu with no players or items left. That test found that clients' players spawned at the origin instead of at their spawn point, which is now fixed. `tools/mantle_test.sh` has a client climb onto the deck and checks that the host sees no jump, with and without `--latency=120`. Not covered yet: a peer that drops without a clean disconnect (ENet timeout), and a host quitting while a client holds the tank. Notes for the playtest:

- Run it aboard the Jerry-Rig, which now has its finished look and layout. The shaft to cross is the one from the cargo room up through the hatch. For a longer crossing with more to hit, float from the observation deck across the engine room to the stern rails, past the gas tank, the thrusters and the gravity stabilizer. The tank's socket is only in the plain test room (`--world=test_room`), so do that step there, or pass the spare cartridge and fit it in the oxygen recycler. The test room also helps if the clutter gets in the way of judging the movement.
- Walk, then float, through every room once before starting. Note anything you snag on, clip through or can't find a hold near, and whether the yellow rails with dark end caps stand out in every room.
- The hatch is an open frame with a fixed lid. It doesn't open or close yet.
- With gravity on, only rails can be gripped, so the shaft ladder works. At the top, holding W climbs onto the deck in 0.3 to 0.4 s: up until the feet clear the edge, then forward (`_start_mantle()`). It used to jump there, which felt clunky in the 2026-12-27 playtest (#95). It carries on by itself once started. If gravity goes off partway, it ends as soon as the body is clear of the ladder. Note whether it feels right or slow, on both ladders, and how a crewmate's climb looks. Space does nothing while gripping with gravity on: the push is for zero-g only, because pushing off a ladder and catching it again went up faster than climbing (found in the 2026-12-27 playtest, #75).
- In zero-g, moving by hand works on rails and ladders only (#76). Gripping a wall, floor or ceiling still catches you and holds you in place, but WASD does nothing there: aim a push, use the thruster or let go. It used to pull you hand over hand along any surface, which made rails, pushes and the grappling hook matter less (found in the 2026-12-27 playtest). Cross every room of the Jerry-Rig in zero-g and note any spot where you get stuck with no rail or push that helps.
- The view stuttered on a 144 Hz display in the 2026-12-27 playtest, because the camera moved only on the 60 physics ticks a second (#78). The view, the grip marker and the host's loose items are now drawn between ticks (`TickSmoother`), and `tools/movement_test.sh` checks that they move evenly at 60, 120 and 144 fps. On a display faster than 60 Hz, note whether your own view, a crewmate and a drifting item all look smooth, and whether the mouse feels as quick as before.
- A full push launches at 3.5 m/s (#93). It was 6 m/s, then 4.5 m/s (#77), and both felt a little too strong in the two 2026-12-27 playtests. A tap still gives 1.5 m/s and a full charge still takes 0.6 s. The 3.5 is a starting point: push across the corridor, the engine room and a crew room, and note whether it's right now or too weak.
- On a rail, A/D slide left and right along a rail across your view, with gravity on or off. W/S move along a ladder or a rail that runs away from you. Check that this reads naturally on the corridor's rails, the engine room's stern rail (in three pieces, with thruster bays between them) and the observation deck's railing.
- Without a jetpack the camera never rolls, so the horizon is always level. Run a second round with the host's `--jetpack` flag (`tools/run_two.sh --latency=120 --jetpack`) and compare: fly the engine room, roll with Q/E, and note any discomfort or disorientation from the roll and the free pitch, and whether the 0.5 s ease back upright on a grip feels right.
- Passing works two ways: hand over directly (E while looking at a player in reach), or release or throw (G, hold to throw harder) and let the other player catch it with E or LMB.
- LMB grabs too: with an empty hand, hold LMB on a loose item (gravity on or off) to grab it, and let go of LMB to release it with your velocity. Holding LMB before a thrown tank arrives catches it as soon as it's in reach. If the grip ray reaches a rail or surface before the item, you grip that instead. E while grabbing turns the grab into a normal carry (it does nothing else, so a second E puts the tank in a socket or on your back). With an item in hand, LMB only grips rails and surfaces. After the hand empties while LMB is down (a throw, a socket, a denied grab), let go of LMB before grabbing another item. Check that catching a tank thrown past you with LMB feels like one reflex, and that grabbing a tank on the floor with gravity on is easy to aim.
- The grappling hook sits on the test room's bay shelf and on the Jerry-Rig's spares shelf. With it in hand and gravity off, RMB fires the line (15 m) along the look direction. It attaches to the ship or misses, and the HUD says which. Hold RMB to reel in at up to 4 m/s, easing to a stop about 1 m short of the anchor. Let go to detach and coast. Gripping holds you in place: the reel pulls only while you drift, so hold LMB on arrival to catch the wall. Dropping, throwing or handing over the hook detaches it, and gravity coming on detaches it too. Check crossing the engine room with it from the observation deck, where the tank and the stabilizer can be in the way, that the reel speed and the stop feel right, and that the line looks right from the other window with F4 latency on.
- A loose tank that drifts slowly into the socket snaps in by itself.
- Players don't collide with each other or with items.
- In zero-g, LMB with an empty hand grabs a crewmate in reach (#10). Have one player push off and miss, and the other catch them and tow them back to a rail, then repeat with F4 latency on. Note whether the crewmate at your side blocks too much of the view, whether being towed and swung round is comfortable, whether it's clear who's steering, and whether your other hand catching a wall while you tow is a help or gets in the way.
- Crewmates have bodies now. Check that you can tell who is who and what they hold from across the room and upside down, that a gripping hand reads as holding on, and that loose limbs are funny rather than distracting. `tools/look_test.sh` covers the look sync and the hand placement, headless.

- **Jetpack** (decided in #12). A suit upgrade the host decides per player: `has_jetpack` travels in the spawn data, and a change goes out as a reliable RPC (and to a later joiner on connect). Until the shipyard sells it (M4's upgrades), the host's `--jetpack` flag gives everyone one. With it, gravity off and not gripping, the player flies: WASD thrust forward, back and sideways along the body's own axes, Space up and Ctrl down, at 3 m/s², adding speed up to 5 m/s in the thrust direction, with light damping (0.4/s) that slows you once you let go. There's no fuel yet. Q and E roll at 90°/s, and the mouse turns the body about its own axes with no pitch limit. Space no longer pulses while flying, and players without a jetpack keep the pulse. E still interacts when aimed at something in reach (or turns an LMB grab into a carry), and otherwise rolls while held. So E doesn't put on or take off a tank while flying: grip something first. A grip, or gravity coming back on, eases the body back upright over 0.5 s, facing where the view pointed, so walking and rail gripping keep the level horizon. The free orientation lives on the head: the collision capsule stays upright, and the visible body (with the tank on its back) turns about the eyes to follow it. The head's full rotation replicates, so other players see a rolled crewmate.

- **Grabbing a crewmate** (decided in #10). With gravity off and an empty hand, holding LMB on a crewmate in reach, or on what they hold or wear, grabs them, and letting go releases them. The host decides, and refuses with gravity on, a full hand, out of reach, a blackout, or anything that would make a chain: a player holds one crewmate at most, is held by one at most, and never both. Of two who grab each other at once, the first to reach the host wins. Their speeds average on the grab, and both keep the shared speed on the release. While linked they move as one, about 1 m apart: a grip by either stops both (and while both hold on, neither slides along a rail), and a push, a pulse or the grappling hook moves both, whoever uses it. The one who's held can't fly a jetpack, so two jetpacks don't pull against each other, but gets the pulse instead. The grabber can fly, and their other hand still catches what they aim at in reach, because LMB is already down: that's how you tow someone to a rail. The held player stays at the grabber's right, out of the middle of the view, and trails behind through a doorway. At the contract terminal a held player holds both in place, and a grabber who steps up lets go. Opening the settings or the locker keeps the hold, as it keeps a grip. The link ends when LMB is let go, when either one leaves or blacks out, and when gravity comes on. To keep the pair steady with latency, one of them leads and the other's peer follows with a spring, and every peer draws the follower beside the leader as it sees them (`scripts/player/crew_grab.gd`). `tools/grab_test.sh` checks all of this with a late joiner, with and without `--latency=120`.

**Follow-up:** once the single grip feels good, try independent left and right hands, with one-handed and two-handed items.

### M2: One emergency

- [x] Gray-box the Jerry-Rig with all its fixed rooms: navigation room (bridge), engine room, utility rooms, two artillery rooms (empty until M5) and three crew rooms. The navigation room, engine room and a utility room are close enough for two people to run.
- [x] Oxygen recycler system: cabin air that runs down, failure and repair states, a socket for a spare cartridge.
- [x] Personal air tanks with a limited supply, plus a HUD or in-world readout.
- [x] Bridge console that shows the alarm, the affected compartment and the time left on air.
- [x] Placed spares: tanks and one cartridge.

**Playtest:** two first-time players diagnose and fix a recycler failure using only the bridge alarm, the tanks and the spare cartridge.

**Decisions:**

- **Layout** (`scenes/ship/jerry_rig.tscn`). The main deck runs from the bridge at the bow, down an 11 m corridor, to the engine room at the stern. Off the corridor are the two artillery rooms (port and starboard, each with a capped gun ring and a rack of spent shells, and no gun until M5; #33), the utility room with the spares shelf (port), and the cargo room (starboard), where a 3.5 m ladder shaft goes up through a hatch to the crew deck. The crew deck holds the three crew rooms, each with a bunk, a locker and a wall marked "Your stuff here" (#36). The engine room is two decks tall, with rails for zero-g. It has no engine block any more (#37): the middle of the room and the stern wall hold four thruster bays, a glass gas tank with two spare places and a rack of four hoses (#38), and the stern handrail is split in three to make room for the bays. The gravity stabilizer stands to starboard, under the observation deck (#39), with the way past it to the starboard wall open. A second doorway, at the aft end of the crew hall, opens onto an observation deck in its top half (#29): a 10.8 × 2.35 m balcony level with the crew deck, with a railing, three seats, a crate and an empty mount, and 3.2 m of headroom below. The electrical room closes off its starboard end (#97). The main corridor and the crew-deck hall have an octagonal cross-section: a flat floor and ceiling 1.8 m wide, vertical side walls, and four 45° corner panels (0.45 m chamfers inside the 2.7 m hall). Doorways cut through the side wall and the lower corner panel down to the floor, so there's no lip, and the room signs sit on the upper corner panels. The shaft's opening through the deck is an octagon too (2.4 m across, 0.5 m chamfers), with an octagonal rim and an octagonal lid standing open beside it. The ladder is on the opening's flat port side. Below the deck the shaft is still open to the cargo room. There's a second way between decks (#28): a doorway at the fore end of the crew hall opens onto a 2.8 × 1.1 m platform high on the bridge's aft wall, with a ladder off its port end down to the bridge floor, clear of the bridge door. The bridge ceiling rises to 6.5 m there, 6.4 m wide, and slopes back down to 3 m inside the exterior's fairing, so the hull looks the same from outside. Apart from that, the rooms keep their box shape. From the bridge to the recycler is about a 4 s walk, and the utility room's door is next to the engine room's. Signs over the doors name each room. Each room has one warm light by its strips (the bridge ladder, the stabilizer and the observation deck have their own), and while a system is down the lights, strips and ambient light drop to about a quarter and a red light pulses in every room (#41). The room lights fall off gently (`omni_attenuation` 0.5) and, outside the engine room and the bridge ladder, hang about 0.7 m below the ceiling, so ceilings are lit more evenly. In the smaller rooms they reach little further than the room (#68). Each peer turns off the room lights that don't show from where its camera is (`PLACES` and `UNSEEN` in `scripts/ship/ship_lighting.gd`), because a light costs time on everything it reaches, even through walls. `STEADY` in `scripts/ship/alarm_light.gd` holds the red light steady instead, ready for a settings screen. The M1 test room stays available as `--world=test_room`, and the M1 tests still run there.
- **The bridge ladder is solid, and wide enough to pass above the platform** (#28, #96). Its uprights stand 0.95 m apart at the platform's open edge and rise 1.3 m above it, and a player is 0.7 m wide, so players fit between them: that's the way back down, and the way through in zero-g. The rungs stop at the platform and are 0.3 m apart, too close for a tank or a cartridge to pass. Something as thin as the grappling hook or a docket still fits between two rungs, as it would on a real ladder. The rungs belong to the uprights' `GripRail`s, so a hand that catches a rung holds the upright. Uprights that far apart are hard to catch from between them, so each has a hidden rail round it that only hands touch (`blocks_bodies` off), with a wider `catch_radius`. To climb down with gravity on, back off the platform's port edge and hold LMB to catch the ladder, as at the cargo hatch. The mantle also no longer takes the floor you just climbed off for a ledge when it sees it past an open ladder.
- **The observation deck's starboard end is a small electrical room** (#97). It used to stop 1.35 m short of the wall, as a way up in zero-g, with an upright rail beside it until #79. In the second playtest on 2026-12-27 the crew decided to close that drop: they'd rather use the ladders, the other entrances, or float up over the railing, and no new pole or ladder is wanted. The deck now runs to the starboard wall, and its last 2.8 m is a room with a doorway from the deck (1.1 m wide), a solid window into the engine room, a rail, and electrical panels and server racks that are only looks for now. The rest of the railing stays open. The railing (1.05 m to the top rail) stops walking, but a running jump clears it. A higher one would close the way over it in zero-g: there's only about 8 cm to spare between an upright player, the top rail and the ceiling. Its bars and posts collide one by one, so small items can drift between them.
- **Exterior hull** (`scenes/ship/jerry_rig_exterior.tscn`, instanced as `Exterior` in the Jerry-Rig). It's the Tug, which the owner picked on the [exterior page](./design/jerry-rig-exterior/README.md) (#169), in place of M2's CSG hull and its salvaged plates. `scripts/ship/jerry_rig_hull.gd` builds it in code from the page's numbers: a skin through five cross-sections, short, tall and square-shouldered, with five frames outside, a blunt chin with a bumper, a gun blister with a bare mount beside each artillery room (for the M5 guns), eight-sided engine pods, a spine with a bare mount for the sensor dish, and a dark stern block with a cowl round each of the four nozzles. The nozzles show what's in the thruster bays inside: an empty bay is capped, and only a running thruster glows and has a plume. Code rather than CSG, because the skin's shape is then in one place, and whatever sits on it asks for its surface instead of repeating it. It's painted in worn, faded slate with a stencilled name (#171, see M3), and no longer uses donor colors. Its window is the page's Wheelhouse (#170, see M3). The hull wraps the interior without entering any room, hall or shaft, so nothing of it shows from inside (the interior walls are solid, and the picture in the bridge window covers its glass). Its big shapes collide on layer 1, as one triangle mesh, so later exterior play can stand on them, but nothing lets players outside yet. Pipes, rails, frames and lamps are only looks, and the name is paint. It's one mesh on visual layer 2, lit by its own sun and a soft blue fill from the other side (`light_cull_mask` 2), which don't light the interior. It's the same on every launch, so nothing is sent. The menu camera frames the ship from outside through the `ExteriorView` marker, which the M3 ship select can reuse. `tools/movement_test.sh` checks that the hull stays out of every room region and has collision, and `tools/rooms_test.sh` the rest.
- **The engines are models that show a state** (#38). `EngineView` (`scripts/ship/engine_view.gd`) draws the bays, the tank, the hoses and the stern nozzles from one Dictionary and decides nothing. `EngineSystem` owns that state since #42 (see M3's decisions). Hoses don't collide, so they can't trip or block anyone.
- **The gravity stabilizer follows gravity, not the other way round** (#39). `GravityStabilizerView` (`scripts/ship/gravity_stabilizer_view.gd`) spins while the replicated gravity is on, and each peer turns its own copy. Its gauges show the day-one wear (62, 78, 70) until M4 adds wear, upkeep and failure, and `--stabilizer-preset` shows each kind of trouble. It's solid up to the deck, so nothing drifts in between the rings.
- **The Jerry-Rig is being rebuilt to a finished design.** [SHIP.md](./SHIP.md) is the design, and issues #27 to #50 build it. The day-one look and layout are done, and #50 compared them with the design page from every one of its viewpoints: SHIP.md lists what differs on purpose and what's still missing. The design adds four things this plan didn't have: a ladder between the crew deck and the bridge, an observation deck over the engine room, fuel hoses the crew connects to each thruster by hand, and upkeep for the gravity stabilizer (grease, alignment and coils). The look and layout are M2 work. Decoration never collides, so it can't change how the ship plays; only furniture does. The fuel system comes with M3's travel, and stabilizer wear and failure with M4.
- **Air model: one cabin pool.** The whole ship shares one air level. It runs down while the recycler is failed (full to empty in 120 s) and recovers while it works (empty to full in 30 s). The bridge still names the compartment, because the failed system reports where it is (the engine room). Per-compartment air can come with hull breaches in M4.
- **Failure and repair.** The recycler works while a fresh cartridge sits in its socket. A failure spends the fitted cartridge, so the repair is to take the spent one out (it stays visibly "spent") and fit the spare from the utility room. Pulling a fresh cartridge out stops the recycler too. Until M3's scripted incidents, the host triggers the failure with F6 or `--fail-recycler[=SECONDS]`.
- **Air tanks are worn.** E with a tank in hand puts it on your back, so your hand stays free to carry the cartridge. Once the cabin air is gone you breathe from the worn tank (90 s each). Four tanks are placed: one on the bridge, two on the spares shelf and one in the engine room. Held tanks don't supply air. The HUD shows what you're breathing, and each tank's label shows its level. Your own screen doesn't draw the tank on your back, because it doesn't draw your body either (#104). It shows again once it's off your back.
- **Running out of air.** With no cabin air and no tank (or an empty one), you hold your breath for 15 s, then black out. The screen fades, whatever was in your hand drops where you were, and you wake on the bridge a few seconds later with a fresh breath. The worn tank stays on. Nothing else is lost.
- **Bridge console.** It shows the alarm, the failed system, its compartment and fault, and the cabin air with the time left at the current rate ("Empty: use air tanks" at zero). It shows nothing about personal tanks or individual crew. That could belong to the oxygen reader upgrade. The screen is sunk into the desk (#32), so the window shows above it. One failure reads large, and two still fit with lines at least 7 cm apart. Since #166 it's a tube screen like the contract terminal's and the star chart's, with the alarm, its place and the air left the largest things on it. The lamp flashes and the screen holds still.
- **Replication.** The recycler status and every item change (including "spent") go out as reliable RPCs, and late joiners get them on connect. The cabin level and each player's breathing are sent reliably whenever the rate or a breathing source changes, plus once a second, and clients extrapolate in between. They are not sent unreliably because ENet's throttle dropped unreliable packets for up to 3 s after a connection in testing, which froze the client's air readout.

**Status:** done. The owner ran the playtest with a friend and passed it on 2026-12-27, so M3 can start. `tools/emergency_test.sh` passes headless with and without `--latency=120`. It runs a host and two bot clients aboard the Jerry-Rig with air durations at 0.1x. The host fails the recycler, and the client sees the failure, the alarm naming the engine room and the cabin air draining. Its samples stay within 0.3 points of the host's (1.2 for a late joiner's first second, before its ping is known). The client's bridge console shows the alarm, the engine room and the time left, and both clients' consoles show the same texts as the host's. One bot puts on an air tank, takes the spent cartridge out, fetches the spare and holds it until the cabin air is gone and its tank is draining (on both peers), then fits it. The recycler works again on every peer and the cabin air recovers from 0% to 100%. The bot then puts on a spare tank, which drops the one it wore, and takes it off again into its hand, and all three peers end with the same tank states. A late joiner who connects while the recycler is down sees it failed, the alarm, the host's air level and every item's state (the worn tank, the spent cartridge, the spare in hand). Having no tank, the late joiner blacks out and wakes on a bridge spawn point. The tank wearer never blacks out. `tools/movement_test.sh` now also runs its four phases aboard the Jerry-Rig: the ladder climb and mantle through the hatch onto the crew deck, a zero-g floor grip, a full push up the shaft that is caught on the crew deck, and the thruster in the engine room. `tools/smoke_test.sh` and `tools/session_test.sh` still pass in the M1 test room. Not covered yet: two players on separate machines, whether first-time players can read the alarm and find the spare without help, the tuning of the 120 s / 90 s / 15 s air timings, the HUD and the blackout fade (headless has no screen), and the E-key paths for tanks (the bots call the put-on and take-off requests directly, without aiming or pressing E). `tools/movement_test.sh` also walks through every doorway off both halls and back, with gravity on. On the bridge ladder it climbs from the bridge onto the platform, walks out of the crew hall and climbs back down, and in zero-g pulls up, pushes through to the crew hall and comes back out over the bridge. It also casts rays in every direction from the platform, the opening and the bridge, and none may reach the exterior hull or open space. The same rays start around the observation deck's doorway and below the deck. On the deck it walks into the railing in four places, and in zero-g it goes up from the engine room floor over the railing, into the electrical room and out, and back over the railing to the stern and down to the floor. The playtest runs on the octagonal halls and shaft. Notes for the playtest:

- Start the emergency with F6 on the host, ideally while the players are somewhere other than the bridge or the engine room. Don't tell them what failed or where the spare is.
- With gravity off, watch whether players find the way between the engine room and the observation deck, and whether going over the railing (a tight fit under the ceiling) feels fair or snags. The open end beside the railing is gone (#97): do people find the other ways up, and does the electrical room there feel worth having?
- Walk and float through the doorways, the hatch and the bridge ladder's opening, in normal light and in an alarm, and watch for light that jumps as you cross: room lights switch on and off by where the camera is.
- The rooms go dim in an alarm, down to about a quarter of their light. Check that players can still find their way, read the signs over the doors, and tell the green cartridge and the blue tanks apart on the spares shelf.
- Watch how the emergency runs with the engine room full: the recycler is on its port wall, past the gas tank and the hoses. Does anyone take the stabilizer, a hose or an empty mount for the thing that failed?
- Watch whether they go to the bridge when the red lights start pulsing, whether "ENGINE ROOM" and "CARTRIDGE SPENT" are enough to act on, and whether they find the spares shelf.
- Check that the bridge console reads easily from the seats and from the ladder platform (an alarm above all), that its screen, the star chart's and the contract terminal's look like they belong together (#166), and that nobody snags on the pilot seats.
- Check that one player can stay on the bridge and call out the time left while the other does the repair.
- Watch how they use the tanks: do they put them on before the cabin air runs out, and does anyone black out?
- Watch whether anyone snags on the halls' corner panels or doorways, walking or drifting in zero-g, and whether the octagonal hatch is easy to climb through.
- Try the bridge ladder both ways. Check that players find it, that backing off the platform and catching the ladder with LMB feels natural (falling 3.5 m does no damage), that drifting between its uprights in zero-g is easy (there's about 6 cm to spare on each side), and that its solid rungs and uprights don't snag anyone. Watch how much the shortcut changes the time from the crew deck to the bridge console.
- With `--upgrades=winch`, walk and drift round the cargo room. The winch's cable and hook are solid (#96), and the hook hangs at 1.37 m. If it's a nuisance, raise it.

### M3: One complete voyage

- [x] Contract terminal aboard the ship that offers several jobs (#72). The crew takes one by clipping its printed docket to the pilot's desk (#73).
- [x] Route chart with at least two routes that differ in fuel cost, hazards and services, on the pilot's desk (#126). It comes with:
  - [x] A star map that knows where the ship is, with depots that refuel it (#123).
  - [x] Buttons, dials and number wheels worked by hand (#124).
  - [x] The wraparound pilot's desk (#125).
  - [x] The map as a projection over the desk (#181).
  - [x] Rocky lanes that knock the ship and its loose items (#127).
- [x] Trips burn gas, take the new flight times and can run dry (#43).
- [x] Travel phase driven by `ShipState`, with the window view moving. (Trips run from leaving to arriving, #117. The stars stream past the bridge window, #118.)
- [x] The scripted first contract (#153): deliver the replacement recycler, then have the ship's own recycler fail halfway. The three outcomes are full pay, repair, or using the customer's part for reduced pay.
- [x] Docking, payout and funds (#147). The ship docks by itself, and the docket pays at the contract terminal.
- [x] Shipyard with at least one upgrade (#154). The contract terminal sells two fuel cells and three kinds of thruster.
- [x] Start screen with Make a Crew, Join a Crew and Settings (#157). It replaces the M0 host/join screen: Make a Crew hosts and Join a Crew joins.
- [x] Make a Crew offers a new save or resuming an old one (#157). The player who makes the crew is the Captain.
- [ ] New save opens the crew lobby, which is also the ship select. Crewmates join, and the Captain picks a preset ship while the crew watches. Only the Jerry-Rig is offered for now, for 2–3 players.
- [ ] Move the crew locker (built early, on the main menu and C) into the lobby, and keep each member's look in the save.
- [ ] Starting the game locks the save to the crew in the lobby and gives each member a crew room.
- [ ] Resuming a save checks that exactly the locked crew is present.
- [x] Settings screen with tabs (user, graphics and audio). Add options as features need them.
- [ ] Proximity voice chat, positioned at each player's head. Test it under simulated latency. Built (#160), and `tools/voice_test.sh` passes with and without latency, on a Mac and on Windows. Still to do: two people on two computers, one with Windows, hearing each other.
- [x] Save and resume aboard the ship, then pick the next job.

**Decisions so far** (the owner let #42 start before the M2 playtest):

- **Thrusters run on gas through hoses** (#42). `EngineSystem` (`scripts/ship/engine_system.gd`) holds the cells, the gas and the four bays on the host, and the table of what each thruster uses and gives. A thruster runs when it's fitted, a hose is in its port, its lever is on and there's gas. A session starts with one full cell (40 gas) and a scrap thruster running in bay 1. The numbers are placeholders.
- **Plugging a hose in starts the thruster, and taking it out stops it.** The lever only matters for shutting one off while its hose stays in. Any hose fits any port whose bay has a thruster.
- **A hose is an item that's never loose.** It's carried, handed over and fitted like any other, but it's tied to its reel: let go of it, walk more than 9 m from the reel, or leave the game, and it winds back onto the rack. So it always has one valid place and never drifts about. Its line is drawn on each peer and doesn't collide.
- **Only travelling uses gas**, which comes with the travel phase. Parked, a running thruster costs nothing (#43).
- **A stopped thruster isn't a ship failure.** No alarm, only the bay's lamp, the hose losing its color and the nozzle outside going dark.
- **Replication.** The whole engine state goes out as one reliable RPC on every change, and to a peer when it connects. Where the hoses are travels with the items. Each peer draws a hose where it sees the item, so your own hand is predicted, and a thruster starts when the host says so. `tools/engine_test.sh` covers it with a host, a client and a late joiner.
- **Contracts on offer** (#71). The owner decided on 2026-12-26: four or five contracts are offered at a time. The crew takes one by clipping a paper docket to the pilot's desk (#73). The terminal's screen is green at first, and other colors are unlocked later (#72). Its map is a picture and stays one: the route chart goes on the pilot's desk (#122).
- **How offers are picked.** The host picks them when a session starts, and one is always gentle (danger 1 or 2) and in range of the ship as it is. If nothing is, for example with no gas, the nearest gentle one is offered anyway. New offers come after each payout (#147). `ContractBoard` (`scripts/systems/contract_board.gd`) holds the offers, and `assets/contracts/` holds the first ten contracts, with placeholder text and numbers.
- **Range counts the gas aboard, not the size of the tank.** Places with fuel on the way fill the tank, if the ship can reach them (#123). Trip time follows SHIP.md's rule, in `EngineSystem.leg_minutes()`, which the terminal, the console and the trip itself share (#43).
- **The contract terminal** (#72). One player uses it at a time and everyone sees the same offer and page, because the host owns both. You stay where you were standing when you step up, and with gravity off you're held there. Your view moves in front of the screen, which then fills most of it and works as the menu (#289, asked for by the owner on 2026-12-30), and moves back to your eyes when you step away. The mouse does nothing meanwhile. Only the view moves, so crewmates see you stand and look as before, and nothing is sent for it. How long it takes and how much of the view the screen fills are constants in `TerminalView`, to tune in play. It's only for this terminal. An alarm, a blackout, leaving the game or being moved out of reach steps you away. With no thruster running, every offer says "Too far for this ship" and its gas line says the engines are off.
- **The screen's alarm is red**, not green, because green means "working" everywhere else aboard. It's part of the screen's palette, so other tube colors can have their own.
- **A job is taken by hand** (#73). Holding E at the terminal pulls its lever, which prints a paper docket into the slot. The docket is an item: anyone can take it, hand it over or lose it. Clipping it to the pilot's desk takes the contract, and taking it off gives the contract up. The host does both as part of moving the docket, so the paper and the contract always agree.
- **There's one docket at a time.** Printing another removes the one before, even out of someone's hand, so a lost docket never matters. The lever won't print while a job is taken, for one that's too far, or with no thrust, and the HUD says which. A fuel stop counts as in range.
- **The clip checks only that the job is still on offer.** If the engines changed after printing, the docket still takes a job that's now too far. Whether the ship can leave is checked at the lever (#117).
- **A trip** (#117). `ShipState` (`scripts/ship/ship_state.gd`) holds on the host whether the ship is parked, travelling or arrived, and how far it is. A lever on the pilot's desk leaves for the taken contract's place. The owner decided on 2026-12-28 that the docket is locked during a trip, that one player can start a trip alone. #43 then set the trip lengths.
- **The lever takes holding E for 0.8 s**, twice as long as the terminal's, because the ship can't turn back. The host refuses, and says why, with no docket clipped, with no thrust, when the contract is too far, and when the ship has already left or arrived. A contract that needs a fuel stop can leave. An alarm doesn't stop anyone from leaving.
- **The speed follows the thrusters**: each leg's length over `EngineSystem.leg_minutes()`, without the handling minutes. With none running the ship stops where it is and carries on when one runs again.
- **Gas and time have one rule each** (#43), both in `EngineSystem`. Gas is distance × what the running thrusters use. A leg takes 1 minute × distance ÷ thrust, and at least 4 minutes. That minimum is for each leg, so a waypoint on a short route adds time. The depot is then 18 gas and 6 minutes on day one, and 86.4 gas and 4 minutes fitted out. Beacon 12 is 36 gas and 12 minutes on day one, and out of range with all four fitted thrusters. The launch games' bonuses and penalties (#128) go into `_gas_for()` and `leg_minutes()`. The numbers are placeholders for the playtest.
- **The ship burns gas as it goes** (#43), so changing thrusters on the way changes the burn and the time left from then on. The host sends what's left with every update of the trip, at least once a second, and clients count down in between. Only the host decides that the tank is empty.
- **The bridge console shows gas and range**, and before leaving what the job on the clip takes, on the course the crew plotted (#126). Until there's a course it asks for one. On the way it turns yellow and says when the gas won't reach. That's the moment to switch to thriftier thrusters: once the tank is empty none of them run, so only a tow helps.
- **A tow, as a placeholder for the playtest** (#43): holding E on the flight lever calls one when the ship can't go on by itself. It costs money since #154, takes no time, ends at the nearest place with fuel (back or ahead) and fills the tank. The job stays taken, so the crew can leave again. If the nearest fuel is at the job's own place, the ship has arrived. Any one player can call it.
- **When there's a tow:** on the way, only with an empty tank. Parked at a place without fuel (Old Relay, Beacon 12 and The Far Survey), when not even the thriftiest fitted thruster gets the ship to fuel, or to any job on offer. On day one that's what happens after flying to Beacon 12: 4 gas are left. After arriving, the docket has to be handed in first (#147). The console says when the lever calls a tow.
- **The ship docks by itself 5 s after arriving** (#147), with a line on the bridge console. The docket is locked until then. #137 later docks by hand, by calling the same `ShipState.host_dock()`.
- **The crew gets paid by hand** (#147): once docked, take the docket off the desk and put it in the contract terminal's slot, which pays. Not at once on arriving. Anyone can carry it there, and a job pays once, whoever hands it in. The terminal takes nothing during an alarm. It shows the payout for 8 s, and the funds always.
- **A finished job can't be lost.** Taking the docket off after docking doesn't give the job up any more, and the crew can't leave or call a tow before handing it in. If the docket got lost, the terminal's lever prints it again.
- **The crew starts with nothing** (#147), not a small float.
- **The shop** (#154, decided on 2026-12-28). Where the crew can buy: at Halfway Depot, with a small choice (the second fuel cell and the standard thruster), and everything at Morrow Yard. What's for sale first is only what does something: two fuel cells and the better thrusters. Prices are placeholders: 400 cr for a fuel cell, 500 for a standard thruster, 800 for an efficient one and 1,000 for a heavy one. A part is fitted at once for now, and building it by hand (`docs/QUESTS.md`) can come later. Fuel and tows cost money, with a gentle job always on offer to a broke crew.
- **The shop is the contract terminal's third page** (#154), after the map and the list (S). A/D go through what's sold where the ship is parked, and holding E pulls the lever, which buys it. Whoever is at the terminal can buy. It won't sell on the way, before the docket is handed in, or in an alarm, and it says why. `Shop` (`scripts/systems/shop.gd`) sells on the host, and each thing is a resource in `assets/shop/`.
- **Gas is 2 cr a unit and a tow 100 cr and the gas** (#154, placeholders). Every place with fuel fills the tank as the ship passes or arrives, and the shop's first row fills it by hand, for a new fuel cell. The first delivery's gas is taken before the pay, so the first 400 cr buys a fuel cell.
- **A crew that can't pay for gas or a tow gives what it has, and gets it all** (#154). So no crew can get stuck for lack of money, and a trip's fuel stops can be counted on. A crew that spends everything on parts flies on free gas until its next pay: the playtest should say if that's too kind.
- **A thruster goes in an empty bay, or else in place of the worst one that's worse** (#154), where it takes over the hose. The ship always keeps one as thrifty as its thriftiest: with only a heavy one and one fuel cell it could never leave Morrow Yard again. Worst to best is scrap, standard, efficient, heavy, like the prices.
- **What was bought can be saved** (#154): `saved_state()` and `host_restore()` of `CrewFunds`, `ShipUpgrades` and `EngineSystem`, restored in that order (#156). `tools/shop_test.sh` covers the shop with a host, a client and a late joiner, and flies 400 random voyages to check that no crew gets stuck.
- **A job with unknown or no pay shows its amount on the payout** (#147), set per contract as `actual_pay`. It isn't paid in room items only, because those don't exist until #16. Beacon 12 pays 1,200 cr and the soup 250, both placeholders. "Plus a tip, maybe" and "drops 60 a minute" are only words so far.
- **No job is offered at the place the ship is at** (#147). After a payout the host picks new offers from there, and after a tow it swaps the ones for where the tow ended. The terminal and the lever keep refusing such a job, for example one that was taken before a tow.
- **The host owns the crew's funds** (#147). `CrewFunds` (`scripts/systems/crew_funds.gd`) holds them, and they never go below zero. Reductions and bonuses, such as #153's reduced pay and #136's clean flight, go into `payout_for()`. `tools/payout_test.sh` covers it with a host, two clients and a late joiner.
- **The first contract is scripted** (#153, decided on 2026-12-28). Halfway by distance, on either route, the ship's own recycler fails, once each time the job is taken. The crew can race on its tanks (full pay), repair (full pay), or fit the customer's cartridge (half pay, with a line from the customer on the payout). It happens every time the job is taken, not only the first. `tools/first_contract_test.sh` plays all three endings.
- **The spare turns out to be used** (#153). When the recycler fails, every cartridge of the ship's own is spent, wherever it is. Not before, so nobody can clean one ahead of time. Repairing means rinsing one by hand: put it under the tap in the utility room's galley and work the pump, 10 good strokes (#182, below). Any spent cartridge can be rinsed, in emergencies outside this contract too. The quick swap with a fresh spare still works there, but until now a crew that had used it had no way to make another repair.
- **Rinsing is a game of timing** (#182, decided on 2026-12-28). A needle swings on a gauge at the pump and a tap of E pushes: in the green it rinses once, outside it's wasted and costs a little more time. A cartridge takes about 20 s done well, and 45 s when every other push is wasted. Nobody can fail for good, and it never gets dirtier. A second player can hold the hose steady, which about doubles the time the needle is in the green. The player who pushes is judged by their own gauge, so lag doesn't cost them. The green's place, the swing and the times are placeholders at the top of `scripts/ship/rinse_pump.gd`. `tools/rinse_test.sh` covers it.
- **The customer's crate** (#153) is put in the cargo room, or aboard the Jerry-Rig v2 in the loading bay (#275), when the job is taken, and goes when it's given up or paid for. One person can carry it. Holding E on the lid for 1.5 s breaks the seal. Only fitting the cartridge in the recycler counts as using it, even if it's put back later. Opening the crate costs nothing, and neither does losing it, so nobody gets stuck.
- **The depot services the ship on docking** (#153): its own cartridges are fresh again, and one is fitted if the recycler is empty. Otherwise a crew that raced would arrive without air, and the terminal, which takes nothing in an alarm, wouldn't pay it. A customer's cartridge that was used stays aboard as the crew's.
- **The ship has a place on a star map** (#123). `assets/star_map.tres` holds the places, the lanes between them with their lengths and rocks, and which places have fuel. A session starts at Berth 9, from where every contract is as far as it was when distances were fixed. After arriving, distances count from there. Names, lanes and lengths are placeholders. It's what the star chart on the pilot's desk (#126) shows.
- **There are two ways to the depot:** 6 parsecs through rocks, or 10 clear ones by Lantern Stop, a waypoint with fuel. The rocks knock the ship (#127).
- **The ship flies the course the crew plotted** (#126), not the shortest route. The lever leaves only with a course that ends at the docket's place and that the gas lasts for, fuel stops counted. For offers, and until the course gets there, the terminal still goes by the shortest route in reach. A course never visits a place twice, so the ship won't go back for fuel. During a trip, distances still count from where it left.
- **The star chart** (#126). `StarChart` (`scripts/ship/star_chart.gd`) on the desk's port wing holds the course on the host. Three number wheels set a heading, and Add takes the place the line meets, within 2° either way. A heading is the direction on the chart, with 000 up and 90 to the right, so lanes are drawn straight there. No two lanes from one place are closer than 6°, and `tools/chart_test.sh` checks that new places keep clear of each other. The chart shows each leg's distance, gas and time, but not its heading: that's only in the code book. The course is locked on the way and during an alarm. A new one starts wherever the ship ends up. A tow back to where the trip started keeps the course, so the crew can leave again at once.
- **The star chart's map floats over the port wing as a projection** (#181). In the 2026-12-28 playtest the chart looked small and cramped, and the crew suggested a hollow 3D projection. Settled on 2026-12-28:
  - The map left the glass and floats above the wing, see-through and in the tube screens' green. A bigger flat screen was the other choice.
  - It's as wide as the wing allows without hiding anything: 1.5 m, where the old one was 0.51 m.
  - It lies like a table, seen from above at a slant, with the places at different heights on thin stalks. The heights are only looks. Headings are still measured flat, so the line the wheels swing lies on the plane and ends at the foot of a place's stalk.
  - The glass stays, for the words: the legs, gas and minutes, the heading and why Add won't do.

  Built with it: the plane tilts 50°, because at eye height a flatter one would be seen edge-on. Dark, nearly clear glass lies under it, or the pale walls would wash the green out. The names face whoever stands at the wheels and are laid out for them. Past the wing's outer end, the map is in front of the middle window pane. In an alarm the projection goes out.
- **The code book is an item on a hook on the bridge's port wall** (#126). It opens by itself at the page for where the next leg starts, so one player can plot alone without turning pages. Loose for 15 s, it goes back to its hook, so it can't stay lost.
- **Fuel fills the tank on the way.** Every place but Old Relay, Beacon 12 and The Far Survey has some. The ship doesn't stop for it. The crew pays for it since #154.
- **The lever and the terminal refuse a job at the place the ship is already at.** Such a job isn't offered either (#147).
- **Rocks knock the ship in a rocky lane** (#127). The bridge console's first line counts down the 20 s before each, in an alarm too, and its lamp flashes yellow. The host picks the times: the first warning is 10–25 s after entering the rocks, and the next 60–100 s after a knock, so even the quickest way through gets one. That's about 4 knocks on the way to the depot with one scrap thruster. All these numbers are placeholders.
- **A knock throws loose items and shakes the view a little, and moves nothing else.** What's in a socket, a hand or on a back stays put, and so do players, whether they hold on or not. The shake never turns the view, so it doesn't spoil anyone's aim.
- **A rock on its way hits even if the ship stops**, but a ship standing still gets no new ones. A warning only starts if the ship will still be in the rocks when it runs out. `tools/travel_test.sh` covers it with a host, a client and a late joiner.
- **The stars stream past the bridge window** (#118). They spread slowly out from the middle, as they would flying forward, and never move sideways together, which would look like the room turning. Each peer works it out from `ShipState`'s speed, so nothing is sent and the windows don't match star for star. A change of speed takes 2 s.
- **The bridge window is the Wheelhouse** (#170), one window seen from two sides. `scripts/ship/wheelhouse.gd` has its shape, and the hull, the bridge and the picture in it all take it from there. From inside, the glass shows the sky, and from outside it's clear, so you see the real bridge from in front of the ship. The lights of the bridge, its ladder and the corridor stay on for that. The menu's camera is to one side, where the window doesn't show.
- **The outside is painted in worn, faded slate** (#171), the owner's pick, with the name in stencil. A shader draws the plates, wear and name from the hull's own coordinates, with whole-number hashes, so they're the same on every graphics card and nothing is sent. Whatever gets smaller than a pixel fades out, so it doesn't shimmer from far away. The wear is one number (`WEAR` in `scripts/ship/jerry_rig_hull.gd`), at the design page's 50% until the owner has looked at it. The outside no longer uses donor colors. The rooms do.
- **The sky is thrown onto the angled panes from between the pilots' heads,** onto a flat picture where the old window was. So from the seats the stars are the same size and speed as before, in straight lines across the frames, with more of them to see. From beside the window it looks painted on the glass.
- **Players and items stop at the wall, not at the glass.** An invisible flat stop fills the opening, so nobody gets into the bulge. Hands and the grappling hook hold on to it too, as they did to the old window.
- **The stars have a top speed.** Fitted-out engines look up to 2.9 times as fast as one scrap thruster, and no star crosses in less than 5 s at any speed, `--travel-scale`'s included. The numbers wait for the playtest.
- **The planet in the window is wherever the ship is.** It drops out low to starboard in the first 4 s of a trip and comes back on arriving, the same planet everywhere for now. A ship stopped on its way has only still stars.
- **An alarm takes over the bridge console.** The trip's line comes back once everything works. Stopped for lack of thrust, the console is yellow, but it's still not a ship failure. `tools/travel_test.sh` covers trips with a host, a client and two late joiners.
- **A docket never clips itself.** Other sockets catch a loose item that drifts close. The desk's clip doesn't, because that would take a job nobody meant to take, or take it back as soon as it's given up.
- **Controls are worked by hand, not from menus** (#124). The crew decided on 2026-12-28 that it wants physical controls. `HandControl` (`scripts/ship/hand_control.gd`) is a button, a switch, a key with two positions, a dial or a number wheel. A tap of E works the first two, and holding E turns the key. Holding E on a dial or wheel takes hold of it, and the mouse turns it while the view stays still. The test room has a panel with one of each, and the bridge desk gets them later. The contract terminal keeps its keys for now.
- **Your own hand never waits for the host.** A control moves at once on the peer that works it, and the host's answers only count once they've all arrived, so lag doesn't pull a dial back. The host owns the value and gives a dial to one player at a time. If two take hold together, the slower one's hand comes off when the host answers.
- **An alarm ends turning a dial or a wheel, and they can't be turned during one**, like the contract terminal. Buttons, switches and keys still work, because a crew may need them in an emergency.
- **A dial clicks only to the eye so far**, because the game has no sound yet. 45 pixels of mouse movement is one step, at 100% sensitivity. Those numbers wait for the playtest. `tools/controls_test.sh` covers the controls with a host, two clients and a late joiner.

- **Upgrades are a set of ids the host owns** (#46). `ShipUpgrades` (`scripts/ship/ship_upgrades.gd`) holds which are fitted, sends the whole set reliably on every change and to a peer when it connects, and refuses unknown ids. Each fitted part takes the place of its empty mount, and gives it back when it's removed. They're only looks so far, and none offers anything to use. The shop sells the fuel cells (#154), and the host's `--upgrades=ID,...` or `--upgrades=all` fits them. `tools/upgrades_test.sh` covers it with a host, a client and a late joiner.
- **The contract terminal isn't an upgrade.** A crew can't take its first job without it, so every ship has it from the start (#72).
- **A fuel cell bought during a game comes empty.** A session starts with every fitted cell full (unless `--fuel` says otherwise). One that's taken out takes the gas that no longer fits. The shop sells the gas for it (#154).

- **A player is recognized by a crew id** (#155, decided on 2026-12-28). For now it's a random id made on the first start and kept on that computer in `user://crew_id.txt`, apart from the look and the settings. The Steam account replaces it once Steam is in. Waiting for Steam was the alternative.
- **Someone who changes computers or loses the file gets a new id, and the Captain can let them take their old place in the crew** (#155), instead of locking them out. That comes with locked saves, so nothing offers it yet.
- **Only the host learns a player's crew id** (#155), so crewmates can't copy it from each other. The player sends it before the host lets them in, and a second player with one that's already aboard is refused and told why. So someone whose connection just dropped may have to wait until the host notices before coming back. This isn't protection against cheating. `tools/session_test.sh` covers it.
- **The ship saves itself at every stop** (#156, decided on 2026-12-28): at every arrival (a tow is one too), payout and purchase, and when the Captain leaves while the ship is at a place. Quitting on the way goes back to the last save. Saving at any moment, trips and emergencies included, is a good deal more work.
- **Secured items come back where they were, and the rest where they start** (#156, decided on 2026-12-28), with their tank levels and rinses. Not exactly where they floated. A cartridge without a free place of its own goes on the spares shelf. The cabin air starts full and gravity on.
- **The Captain's computer holds the save, so only the Captain can resume it** (#156, decided on 2026-12-28). It keeps everyone who has been aboard, by crew id, each with an empty `owned` and `placed` list for M4's crew rooms. It isn't locked to them yet (#159).
- **Every crew has a save of its own** (#157), a file in `user://saves/` on the Captain's computer. Make a Crew starts a new one or lists the old ones, the newest first, with the crew's names, the ship, the place, the funds and the date. The names, ship and date are saved since #157, so an older save shows only "Captain" and the file's own date until it's saved again. `--host` still goes on with `crew.save`, which is in the list too.
- **A save that can't be resumed is in the list, and says why** (#157): broken, from a newer version, or in use by another program. It's never overwritten, and any save can be deleted, after asking. `SaveGame` (`scripts/systems/save_game.gd`) does the files, and `tools/save_test.sh` and `tools/start_test.sh` cover them.
- **The Captain is whoever made the crew** (#157), so always the host. The HUD's top right corner says who it is, and while the Captain is alone aboard, also the address on their network where the crew can join.
- **Join a Crew asks for the Captain's address** (#157), and remembers the last one in the settings file. It gives up after 10 seconds without an answer. A join that fails or is refused stays on that page with the reason. The crew locker keeps a button on the start screen until the lobby has it (#158).
- **Voice goes over the game's own connection** (#160), as Opus packets from the TwoVoIP add-on (v6.6.2, MIT, in `addons/twovoip/`), not over Steam voice. So it works the same on a home network, on the internet and later over Steam's relay, and in a test without a microphone. Only `scripts/network/voice_codec.gd` knows the add-on, so another one can take its place. It's 37 MB for Mac and Windows, kept in the repository so that a fresh checkout works. On Windows it passes the headless test on GitHub's machines, but nobody has listened to it or used a microphone with it there yet. Quitting while a voice plays could crash there, so `Voice` stops the voices first.
- **The host decides who hears whom** (#160). Everyone sends their voice to the host, which passes it on to whoever is within 16 m (`Voice.RANGE_M`), and not at all from a player who's blacked out. Voices are full strength up to 3 m and fade from there.
- **A wall, a shut door or a shut hatch muffles a voice, and doesn't silence it** (#160). Each peer checks a few lines from its own ears to the talker's head. So someone round a corner sounds muffled too, even with the door open. Sound doesn't find its way through doorways: that's more work, and the playtest should say if it's missed.
- **The microphone is open by default, and push to talk (V) is a setting** (#160). The open one sends only what's clearly louder than the room. There's no echo or noise removal, so speakers without headphones can send crewmates' voices back. The microphone opens when a session starts, which is when a Mac asks for permission, and is closed while muted. Without one the game plays on, and the HUD says why nobody hears you.
- **Settings belong to the computer, not the crew** (#80). The `Settings` autoload keeps them in `user://settings.json`, apart from the crew look, and nothing about them is sent to other players. Esc opens them in a session, where it used to only free the mouse.
- **The field of view goes from 70 to 110 degrees** (#94), 80 by default. It stopped at 100 until the crew asked for more in the second playtest on 2026-12-27.
- **UI scale grows with the window.** 100% covers the same share of any 16:9 window from 1280×720 up, so text no longer shrinks at higher resolutions. It never leaves the menus less room than 853×480, so the biggest scale does less in small windows.
- **The game never changes the desktop's resolution.** Windowed, the resolution setting is the window's size. Borderless and fullscreen cover the screen, and the setting is the resolution the ship is drawn at, with the UI still sharp.

**How a trip works** (#122). The crew decided this on 2026-12-28, after trying the [trip planning page](https://claude.ai/artifact/3r5x23BotF2bHwy81PE7YQ). The tickets named here build it, and the launch games and flying by hand are under M4.

- **The route chart goes on the pilot's desk** (#126). The contract terminal's map stays a picture.
- **The bridge keeps its size and gets a wraparound desk** (#125) in the retro look, with physical controls: the chart on the left wing, the helm in the middle, signal and burn on the right wing. A longer bridge only comes up again if the playtest finds the desk cramped.
- **The desk's wings are 1.8 × 0.8 m, centered at (±2.25, −12.25) and turned 40°** (#125), each with a grab rail along its front edge. That's about 10 cm off the mock-up, so that someone fits between the seats and each wing. The seats moved about 40 cm, inward and aft, and still leave the status screen in view from the door. The numbers are placeholders to tune in play. The scope, burn gauge, launch keys, yoke and flight computer have empty mounts. The status screen, the clip, the lever and, since #126, the chart and heading wheels work. The gap behind each wing's inner end is filled in, so nothing gets stuck there.
- **A course is plotted by hand** (#126), one leg at a time: one player reads a heading from the code book, another sets it on three number wheels. One player can do both.
- **Distances are measured from where the ship is** (#123), not from a fixed start.
- **The ship refuels at any depot on its route** (#123), and pays for it (#154).
- **Flying takes half the time per parsec it did** (#43): 1 minute × distance ÷ thrust, and at least 4 minutes a leg. The first delivery is then about 6 minutes of flying.
- **Out of gas, the ship drifts to a stop and keeps its progress** (#43). The crew switches to thriftier thrusters or calls a tow, which costs money (#154).
- **Rocky lanes knock the ship and throw loose items** (#127), after a warning on the bridge. That makes the short route a gamble before anyone can steer.
- **The desk's lever and the trips from #117 stay** until the launch keys replace the lever in M4 (#129). Until flying by hand, the ship flies itself.

**Playtest:** the contract takes about 10–15 minutes, and each of the three outcomes is reachable and makes sense to players.

**First playtest, 2026-12-28** (two players, from hosting to a bought fuel cell). It isn't M3's final one: saving, the start screen, the lobby and voice are still to come.

- The recycler job by the short route took 12 minutes, 7 of them from leaving to getting paid. The crew rinsed both cartridges, and the cabin fell to 18% air.
- Taking the job, plotting, flying, handing in the docket and the shop all went well.
- The star chart looks small and cramped: a 3D projection replaces its map (#181). The console's frame and the desk's middle are now the cream of the other screens (#180).
- Holding E at the rinse pump is dull: it's a game of timing now (#182).
- Big rocks should damage the ship (M4, #183). Later, the crew wants places to visit outside the ship, where it delivers, refuels and shops (#184, to decide).
- Not tried: a second job, so paying for gas on a trip, running dry and the tow, and the first contract's other two endings.

Still to ask:

- Give nobody instructions about the engines. Do new players work out hose, then lever? Do they expect the lever to need turning on after connecting a hose?
- Do the hoses get in the way in zero-g, or look wrong when their holder is on the far side of the tank?
- Do players find the settings on Esc? Is the text comfortable at 100%, and do the mouse sensitivity and field of view go far enough both ways?
- Do players find the contract terminal, and can they compare two offers without being told how? Can someone read it over the user's shoulder? Since #289 the view moves to the screen on E: does that feel like using a screen aboard the ship? Is the movement comfortable, also in zero-g and from the side? Do players miss looking round while they use it?
- In the test room (`--world=test_room`), try the panel of controls with `--latency=120`. Does a dial feel good with lag? Is a step the right length, and is right or up for more what people expect? Does the still view feel natural, and do they find out that they have to hold E?
- With F4 latency on, and on Wi-Fi if you can, do crewmates move evenly (#151)? A crewmate whose positions stop coming is drawn carrying on for up to 0.4 s, then eased to where they are. Does that ever look wrong, for example when they stop, catch a rail or tow someone?
- Do new players find the lever (hold E), and work out that the docket goes on the pilot's desk? Does taking a job this way feel like a moment or a chore? Can they read the paper in the hand and on the desk, in both gravity states?
- On the way, can people tell from the bridge window that they're moving, and that more thrust is faster? Does it make anyone uncomfortable, near the window or after a few minutes? Is the planet leaving and coming back clear? With the much bigger window since #170, is the moving sky still comfortable from the seats and while walking along the window? Does being stopped at the opening, short of the glass, feel right?
- Is the first trip the right length, at 6 minutes, and is 4 minutes a leg a good minimum? Do crews argue about speed against range?
- Do crews notice that the gas won't reach while they can still switch thrusters? When the ship runs dry, do they find the tow on the flight lever? Is an instant tow too kind, or does it feel odd that the ship is suddenly somewhere else? After Beacon 12 on day one, is needing a tow every time fun or a nuisance?
- Does getting paid feel like a moment? Do players find out without being told that the docket goes back into the terminal, and do others notice the payout? Is 5 s of docking too long or too short?
- The shop: do players find the terminal's third page by themselves, and do they buy something with their first pay? Is it clear that a new fuel cell comes empty, and that a new thruster needs a hose? Does fitting at once feel cheap? Do they notice paying for gas and tows, are the prices worth thinking about, and does anyone stay broke on purpose because the gas is then free?
- The first contract: does it take 10 to 15 minutes, and does the crew talk about what to do when the recycler fails? Do they see all three ways out, and is each one worth it? Is rinsing fun under pressure, and does a second player want to hold the hose (#182)? Is 20 s done well and 45 s done badly right next to half pay? Do they work out that a tap pushes and that looking away lets go, and can they read the gauge in the red light? Do they find the pump, and the crate in the cargo room? Can a crew by the straight route really race on its tanks? Blacking out costs a racing crew nothing but time: is that too kind?
- Saving: quit at a dock, after a payout and halfway through a trip, and host again. Is the ship what the crew expected each time? Is losing the trip fair, and do they know it before they quit? Air tanks keep their level now. Since #282 the air store fills them up again: do crews find that, and does 25 s feel right?
- Is 9 m of hose enough, and is it clear why a hose left your hand at the end of it?
- Once the desk and the chart are in: is plotting a course fun, and would it still be the tenth time? Does a leg take under 30 seconds once you know how, and do people talk to each other? Do they find the code book, and does it hide the controls from whoever holds it? Is the floating map (#181) easier to read than the old screen was, from the seats too, and does it look good? Is it clear that the line meets a place at the foot of its stalk? Do they compare both ways to the depot before leaving? Is there room for three at the desk, or do the seats get in the way? Do crews tie things down after a rock warning, and does anyone away from the bridge hear of it? Are 20 s enough, are the knocks too many or too weak, and is the shake comfortable?

### V2: The new Jerry-Rig

A bigger, better-built Jerry-Rig with a new layout, a gritty look and an all-alien crew. Chosen by the crew on 2026-12-29. The pictures, deck plans and the full path are on the [Jerry-Rig v2 page](https://claude.ai/artifact/Ehf7UJHF5HQpbgxG69Xkkp).

The work has six stages. A ticket is filed when its stage is about to start, and until then it's only named here.

**Stage 1: Write it down**

- [x] 1A: Record the new direction in the docs (#193).
- [x] 1B: Write the v2 layout into the docs, with measurements ([SHIP_V2.md](./SHIP_V2.md), #194).

**Stage 2: Walk it.** Plain blocks, no art.

- [x] 2A: Gray-box both decks as a second ship, `--world=jerry_rig_v2`, with a scene per room (#195).
- [x] 2B: Rails and zero-g routes, with the movement test aboard (#196).
- [x] 2C: Let six players join (#197).
- [x] 2D: Make the ship bigger after the first walk through it, most of all the hold, the cabins and the engine room (#205).
- [x] 2E: Make the observation deck smaller, clear of the gas column (#208).

**Playtest 1:** two or three players, gravity on and off. Do they get lost? Do they use both ways round? Is the hold fun to cross?

- **First part, 2026-12-29, one player alone:** the ship looks good, but the hold, the cabins and the engine room feel a little small. They were smaller than in the pictures, so 2D made the hull 1.15 times as big and gave those rooms most of the space ([the sizes](./SHIP_V2.md#bigger-after-the-first-walk)).
- **Second walk, 2026-12-29, the same player alone, on the bigger ship:** much better, more roomy, and the size is right. One change asked for: a slightly smaller observation deck, so that the gas column and the rest of the engine room fit better (2E, [why it ends where it does](./SHIP_V2.md#a-smaller-observation-deck)).
- **Go-ahead for stage 3, 2026-12-29,** from the same player, before the part with two or three players.
- **The rest of it, 2026-12-29, two players:** fine with two, and they like the mix of open rooms and narrow passages.

**Stage 3: Prove the look.** One small piece at final quality.

- [x] 3A: Worn paint and the new kit of parts ([how it looks and its limits](./SHIP_V2.md#the-kit-of-parts), #209).
- [x] 3B: Draw only what's in view: doors that close, lights off in rooms out of sight (#210). Since playtest 2 every door is opened by hand (#218). The ones on the way through the ship and into its big shared rooms still close by themselves, and those into cabins, stores and closets stay as they were left ([which is which](./SHIP_V2.md#doors)).
- [x] 3C: Finish one passage, with a breaker closet and a terminal as looks only ([the port passage](./SHIP_V2.md#the-port-passage), #212). Its speed is measured on a Windows PC and on a Mac.
- [x] 3D: The new body with one head, Moss. Working hands stay exactly on their target ([how it works](./CHARACTER_TECH.md#the-species-body), #211). Only `--look=species:moss` shows it until 6B.
- [x] 3E: How that body holds on, slides along rails and climbs: one arm reaches, grabs and pulls ([how it works](./CHARACTER_TECH.md#holding-on-and-moving-along), #238). Still to be watched in play.
- [x] 3F: Crewmates who bump into each other show it: they brace, rock away, and turn their shoulders to squeeze past ([how it works](./CHARACTER_TECH.md#bumping-into-each-other), #239). Only looks, and still to be watched in play.
- [x] 3G: A blacked-out crewmate goes limp: they crumple to the floor, or drift slack without gravity, and get up again ([how it works](./CHARACTER_TECH.md#going-limp), #240). Only looks. Still to be watched in play: is it clear they're out cold, and is it funny?

**Playtest 2,** a short one: does it look like the pictures, and does it run well on both computers? Host with `godot --path . -- --host --world=jerry_rig_v2 --look=species:moss` and join with `godot --path . -- --join=ADDRESS --world=jerry_rig_v2 --look=species:moss`. The passage is on the port side of the main deck, from the bow to the engine room.

**Notes, 2026-12-29, two players:**

- **The passage** is good, with enough space.
- **Players pass through each other,** and they noticed. Players who overlap get a gentle push apart (#219).
- **Doors that open by themselves** are annoying in the passages. Every door is opened by hand now, and the same ones still close by themselves (#218). Opening by themselves is an idea for an upgrade. Everything else about the doors is good.
- **The new body** is fine for now, but needs better animations, and maybe changes to the characters themselves. The characters are overhauled first, before stage 6 goes on.
- **Speed:** the second player's laptop lagged a little, maybe because its battery was low. To be checked again on its charger, with the last point below.

What to look at, then and next time:

- Beside `pass.jpg` and `term.jpg` in `docs/design/jerry-rig-v2/img/`: is this the ship from the pictures? Is it too dark, too brown or too dirty anywhere? Is the haze right, also in the rooms that are still gray?
- Does the passage still feel wide enough, for two people passing each other too? Does anyone notice a shoulder, a hand or an item sinking into a rib, a slope or a pipe?
- With gravity off, from across the hold: can you tell who is holding on, to what, and which way they're going? Does reach, grab and pull look right, on rails, rings and ladders?
- Walk and fly into each other, fast and slowly, head-on and shoulder to shoulder. Does it feel like touching someone, and is it funny rather than annoying? Is it calm when you stand close?
- With gravity off (a switch on the hold's wall), is every rail and the ladder easy to see and to catch?
- Does anyone try to use the terminal or the breakers, and do they see why they can't?
- Can people read the names over the doors? Do they see that every door is opened with E, and that the gray ones close by themselves? Is opening each one by hand right on a long walk, with full hands and without gravity, and does a door ever close too soon or stay open too long?
- `tools/ship_shots.sh --world=jerry_rig_v2 --light=alarm --out=alarm` takes pictures of the red light. Is it alarming, and can people still see where they're going?
- On the Mac (M4 Pro), `tools/ship_shots.sh --world=jerry_rig_v2 --perf` gave 1.8 to 2.1 ms for the passage's five views on 2026-12-29, well under the 8 ms limit ([table](./SHIP_V2.md#the-port-passage)). Those are still views with nobody else aboard, so still to do: walk the length of the passage. Does it stutter anywhere?

**Stage 4: Move in.** One ticket per room, each bringing its working parts. The current ship stays playable the whole time.

- [x] 4A, first half: every working ship system aboard, in today's looks, so that a whole job can be flown ([where they are](./SHIP_V2.md#the-working-systems), #220). A session aboard left the crew's save alone until 4J.
- [ ] 4A, second half: Bridge. Console, star chart, flight lever, contract terminal and the glass nose (#221). Finished in looks ([the bridge](./SHIP_V2.md#the-bridge)); reshaped with a pilots' pit and a glass nose after a walk on 2026-12-30.
- [x] 4B: Engine room and observation deck. Four drive bays, hoses, gas tanks and the recycler (#223). Finished in looks ([the engine room](./SHIP_V2.md#the-engine-room)), with catwalks and a deeper stern wall after a walk on 2026-12-30. `tools/engine_test.sh` and `tools/emergency_test.sh` run aboard this ship too.
- [x] 4C: Hold, with its galleries, the crew deck's aft passage, cargo and a crane that is only looks ([the hold](./SHIP_V2.md#the-hold), #222). Reworked after a walk on 2026-12-29: big, varied panels, slopes that make the upper half eight-sided, calmer paint and the crane along the hold. The crane is now a bridge on two runways, with its hoist on a trolley, so that it looks like it goes left and right too (#250). It has no pit (owner, 2026-12-29): a cargo lift goes there (#233), and the gravity stabilizer has [a room of its own](./SHIP_V2.md#the-stabilizer-room) (#232).
- [x] 4D: Workshop. Spares, bench and rinse pump (#224). Finished in looks ([the workshop](./SHIP_V2.md#the-workshop)), with places for the spares, and `tools/rinse_test.sh` runs there too.
- [ ] 4E: Six cabins from one script. The ones nobody lives in are locked (#225). Finished in looks ([the cabins](./SHIP_V2.md#the-cabins)), with the washroom; locking them waits for saves that know their crew (#159).
- [x] 4F: Mess and rec hall ([the mess hall](./SHIP_V2.md#the-mess-hall), #226).
- [ ] 4G: Two gun rooms, one each side. The guns stay cold until M5 (#227). Finished in looks ([the gun rooms](./SHIP_V2.md#the-gun-rooms)).
- [x] 4H: Suit room. Its outer door stays shut until #13 and #184 are decided (#228). Reworked after the same walk: the airlock is part of it now, one eight-sided room for suiting up and bringing things in ([the suit room](./SHIP_V2.md#the-suit-room)).
- [ ] The other passages and small rooms (#229). Finished in looks ([the passages](./SHIP_V2.md#the-other-passages), [the stores](./SHIP_V2.md#the-stores)).
- [x] 4I: The hull ([how it's built](./SHIP_V2.md#the-hull), #230) and six paints for it in the shop (#234).
- [ ] 4J: Switch over (#231). Done: v2 is the default ship, every test passes aboard it, and saves made with the first ship load (five are in `tools/saves/`). Left: removing the first ship, which waits for the owner. Until then it's `--world=jerry_rig`.

**The items,** in the new ship's worn paint ([how they're dressed](./SHIP_V2.md#the-items)). Only looks.

- [x] The air tank and the plain tank, which set the pattern, with a preview of every item in each state (#268). Still to be watched in play: is the band bright enough, or too bright, and does anyone reach for a bottle that's only scenery?
- [x] The recycler cartridge and the customer's crate, whose looks now say what state they're in (#269). Still to be watched in play: does everyone see which cartridge is spent without the label, in red light too, and is a cartridge's green band ever taken for a fresh filter?
- [x] The grappling hook, whose claw goes out with its line, the fuel hose, the docket and the code book (#270). No concept picture shows them, so their looks are a first proposal. Still to be watched in play: does the thinner line show well enough across the hold, in red light too, and are the docket and the code book as easy to read as before?

**Beside those, on 2026-12-30:** a tool of its own that the owner asked for, and a gap closed:

- [x] The air store's filling station (#282): a cradle for one air tank and a valve beside it. It fills an empty tank in 25 s, a placeholder, by itself. It's free and takes no cabin air for now, but it doesn't fill while the oxygen recycler is down, so nobody can live off tanks instead of repairing. The second cradle and its gauges are only looks, behind a locked guard. Still to be watched in play: is it clear without help how to fill a tank, and does the time feel right?
- [x] The fire extinguisher (#278): one aboard, on a bracket at the landing's fire point. Hold RMB to spray for up to 12 s, 4 m far. With gravity off it pushes whoever holds it the other way, up to 3 m/s, unless they hold on. Its bracket fills it in 20 s. All four numbers are placeholders. There's nothing to put out yet: fires are #279, in M4. Still to be watched in play: is flying with it fun and easy to understand, and does it leave a reason to use the grappling hook and to buy the jetpack?

**And loading cargo**, which the owner asked for on the same day:

- [x] The first contract's crate waits in the loading bay, and the crew fetches it with the cargo lift before leaving (#275, [the cargo lift](./SHIP_V2.md#the-cargo-lift)). One player can do it alone, with gravity on and off. Still to be watched in play: is it clear that the cargo is downstairs, and is fetching it fun or a chore?

**Walk on 2026-12-29, one player alone, through the finished rooms:** the port passage and the breaker closets look good. The hold's many small panels looked busy, repetitive and patchy, its upper half and the suit room were too square, the airlock was cramped, the crane across the hold seemed useless, and door frames flickered as the head moved. All of that is reworked. A second playtest the same day: much better. A few busy walls are welcome, so the hold got some of the passage's small plates and the passage some big sheets. Everything looked like the same drywall, so metal, plastic, paint, rubber and padding now each look their own way, and pipes have closed ends. An idea for stage 5: a rock's knock throws panels off the wall, and the crew puts them back.

**Playtest 3:** a full job on the new ship, from taking it to getting paid. What to look at:

- **The job:** print the docket, clip it, plot the course and leave from the pilots' pit, dock, and get paid at the terminal by the bridge's aft wall. Is there room there for two or three? Does the planet leave the window, with nothing odd at the edges of the glass nose?
- **An old save:** does the crew's save from the first ship come back with its money, engines, place and job, and are loose things where they should be?
- **The recycler emergency:** can everyone find the recycler, the spares and the pump, in red light too? Is it clear that people wake in the mess?
- **Spares:** take one and put it back, on foot and in zero-g.
- **Drives:** shut off and start all four, and move a hose between a lower and an upper one. Buy a thruster while someone stands where it goes.
- **The cargo lift:** ride it with two or more, jump on it, send it down onto someone. Are its buttons and barrier clear?
- **Loading the crate** (#275): take the first job. Does everyone work out that the cargo is downstairs, from the lever or before that? Is fetching it fun or a chore, alone and together, and without gravity?
- **The stabilizer room:** is its door easy to find in zero-g, and is the core too bright?
- **Zero-g:** do the steps of the pilots' pit feel odd to hold on to?
- **Cabins:** roomy enough?
- **Paint:** are the prices right, does everyone find "Hold E to paint the ship", and does it matter that it only shows from outside, which is only in the menu for now?
- **Starting the game** takes about 11 s to the menu on the Windows PC, and took 4.5 s with the first ship. Is that a bother?

**Walk on 2026-12-30, one player alone, after 4J:** nobody flew a job, so the list above is still open for playtest 3 with two or more. Everything looks fine for now, but for:

- **Lettering and wording** looked machine-made. The ship has its own typeface now, with the shipyard's script beside it, signs are plain nouns, the crew's notes are short and by hand, and contracts read like freight listings ([the lettering](./SHIP_V2.md#the-lettering)).
- **The hull** had far fewer details than the pictures. It gets a second pass.
- **The cabins** still felt small. They're longer and deeper now, without the frame that cut them in two, and the cable store and the crew breakers went down a deck to make room.
- **For later: outside.** The cargo lift and the airlock should take players outside the ship. Nobody can see the hull in the game until then, only in the menu. It belongs with #13 and #184.

**Playtest on 2026-12-30, two players, about nine minutes over the internet:** no job was flown, so the list for playtest 3 is still open. Joining worked, with a ping of about 35 ms. What came of it:

- **Every door should close by itself,** also those into cabins, stores and closets.
- **The tank racks are liked:** tanks elsewhere should stand in them too.
- **Signs on the floor go,** for now, and signs on walls should hang where they make sense.
- **Four breaker rooms are too many.** One stays (`breakers_port`), and the others become rooms for other work on the ship: `comms`, `computer` and `coolant`. They're only looks until stage 5.

**More from the same evening,** two players on foot:

- **All windows should be real:** clear glass with the outside and each other in it, instead of a picture on the pane. The glass nose should be part of the hull's shape.
- **The guns belong outside.** Each gun room gets a ball turret: a player sits down in it, it rides out through the ship's side, and they aim and fire it. Damage, ammunition and targets still wait for M5.
- **The engine room** should make people squeeze round machinery, with a floor on several levels. The lockers beside the recycler go.
- **The bridge** is empty: desks to sit at instead of terminals against the back wall, rails, more things, no switch panel on the ceiling, and a star map that looks like a hologram.
- **The suit room's** starboard lockers look out of place.
- **Loose pipes** stood in the air in the hold, in front of the workshop's door.
- The new body wasn't seen, because only `--look=species:moss` shows it.

**The first whole job on the new ship, later the same evening,** two players over the internet: the drums from the berth to the depot, a course plotted by hand, six minutes on the way with four knocks, docked, handed in and paid 1,100 cr, and 500 cr spent at the depot. No errors in the log. The owner: "everything's fine for now", so the old ship can go (#231) once this round of work is merged. Not tried: the recycler emergency, an old save, four drives, and more than two players.

**Stage 5: Make the small rooms matter.** [SYSTEMS.md](./SYSTEMS.md) has ideas for each of them, none decided.

- [ ] 5A: Decide how a fault works, for two players as well as three.
- [ ] 5B: One breaker room with a bank for each part of the ship, and repairs of their own in the comms, computer and coolant rooms.
- [ ] 5C: Ten maintenance terminals that show what broke nearby and what it needs.
- [ ] 5D: Seven small stores, each for one kind of part.
- [ ] 5E: Run the recycler repair through all three.

**Playtest 4:** once with two players and once with three. Is it teamwork, or running errands?

**Stage 6: Fill it with aliens.** 6A can start once 3D is done.

- [ ] 6A: The other five heads.
- [ ] 6B: Pick a species in the locker. Saved looks are changed over, not lost.
- [ ] 6C: Helmets and masks that fit each species.

**Decisions so far** (2026-12-29):

- **Six players in the end, tuned for 2–3 until then.** Space for all six is built from the start. After playtest 4, four to six people try a full job, and pay, faults and trip lengths for bigger crews come out of that.
- **V2 comes before M4.** M4's breaches, gravity failures and decorated cabins are all placed in rooms, so on the current ship they'd be built twice.
- **Stages 1 to 3 run beside what's left of M3,** which is menus, saves and voice and barely touches the ship. M3's own playtest stays on the current ship.
- **No room or feature of the current ship is dropped.**
- **Two loops:** each deck has a passage all the way round the hold, so there are always two ways to a problem.
- **Overlapping players drift gently apart** (#219, decided after playtest 2): players still collide only with the ship so narrow passages and doorways never jam, and each peer gently pushes its own player away from overlapping crewmates (`PlayerPush`), well below walking speed with gravity on (stopping short of ladder holes and the pit) and softer still in zero-g, leaving gripping, mantling, blacked-out, terminal/control users and `CrewGrab` pairs undisturbed. Their bodies show the bump (#239), which changes nothing about how anyone moves.
- **The hull's shape, the layout and the look are settled.** The size was too, until playtest 1 asked for a bigger ship (#205). Exact measurements may change in the gray box, and `docs/design/jerry-rig-v2/layout.py` checks that they still fit together.

**What the open tickets do:**

| Ticket | Plan |
| --- | --- |
| #157, #159, #160, #179, #188 | Carry on. They work on either ship. |
| #158 (crew lobby) | The number of places comes from the ship's cabins instead of a fixed three. It stays at three until v2 is the ship and more than three has been tried. |
| #14, #16, #48 (decorating) | Wait for 4E, then for six cabins. |
| #47 (guns and dish) | Waits for 4G and 4I. |
| #44, #45, #183 (gravity wear, torn panels) | Wait for stage 5, and become the next faults to use terminals, stores and breakers. |
| #128 to #137 (launch games, terminal, flying) | M4, after the switch. |
| #13, #184 (outside, places to visit) | Players go outside by the cargo lift and the airlock (wanted by the owner, 2026-12-30), later. How is still to decide. |
| #49 (new upgrades) | Decide after playtest 3. |

**Still open:**

- Is holding a breaker while someone else repairs fun, or a chore? (before 5A)
- Do players pick a whole species, or mix parts from all of them? (before 6B)
- Which paint? Bone and oxide unless someone objects. (before 4I)
- Can someone new join a crew whose save has already started, and take an empty cabin? Saves are locked to their crew, and today a place only opens when a member is retired (#159). (before 4E)

### M4: Repeat voyages

Built on the new ship, so it starts after [V2](#v2-the-new-jerry-rig).

- [ ] Distress beacon pickups and multi-leg contracts.
- [ ] Hull breach: a dangerous compartment, plus a patch or tool carried to the damage site.
- [ ] Gravity stabilizer failure as an incident, not just a debug switch.
- [ ] Incidents that depend on the route and vary between runs.
- [ ] More upgrades: cargo winch, emergency battery and the suit jetpack (built in M1 behind `--jetpack`, #12).
- [ ] Per-member cosmetic unlocks for crew rooms as contract rewards. Members usually get different cosmetics.
- [ ] Move and place room-specific items within each room, saved with the ship.
- [ ] Communications unlocks, in order: communication centers with placeable call boxes (the bridge calls a box and its voice plays from the box, crew can only listen), then two-way box communication, then shipwide push-to-talk walkie-talkies (one speaker per channel, starting with one channel). The host decides who holds a channel.
- [ ] Bridge management upgrades: thermal sensors and oxygen readers.
- [ ] Launch games: setting up a trip is a set of short games at the pilot's desk, building on M3's chart.
  - [ ] A result for each game, with its own bonus and penalty, starting with the heading (#128).
  - [ ] Two launch keys turned together, which replace the lever (#129).
  - [ ] Tuning the signal with two dials (#130).
  - [ ] Balancing the burn between the desk and the engine room (#131).
- [ ] Launch upgrades: the skip panel (#132), then the flight computer (#133).
- [ ] Physical controls on the contract terminal, once the desk's feel good (#134).
- [ ] Flying by hand, last in M4: steering from the yoke (#135), dodging rocks (#136) and docking (#137).

**Decisions so far** (#122, decided by the crew on 2026-12-28 along with [how a trip works](#m3-one-complete-voyage)):

- **A trip is set up with four short games:** heading, signal, burn and launch keys. Every one must be done before the ship leaves, until an upgrade allows skipping. One player can do them all.
- **Doing a game well earns a bonus, and skipping it costs something related to it.** Done but not done well changes nothing. **Every number here is a placeholder** to tune in play:

  | Game | Done well | Skipped |
  | --- | --- | --- |
  | Heading (#126, #128) | 5% less gas | The ship follows the old marked lanes, 20% further |
  | Signal (#130) | 5% less gas, and twice the warning before a knock | No warning before knocks, and a minute's wait outside the depot |
  | Burn (#131) | 5% less gas | 15% more gas |
  | Launch keys (#129) | The first leg is 10% quicker | The first leg is 10% slower, and a knock throws loose items |

- **Penalties count before leaving** (#128). The check that the ship can reach its destination includes them, so skipping never strands a crew that was allowed to leave.
- **One player can still launch alone** (#129), as decided in #117, by holding one key for longer. That earns no bonus.
- **The skip panel** (#132) lets the crew skip any game and take its penalty. Placeholder price: 600 cr.
- **The flight computer** (#133, settles #98) plays one game of the crew's choice each trip at an average level, with no bonus and no penalty. It does that game rather than recommending settings, and it doesn't fly the ship. It goes in a bay under the helm with a slot for the docket, and the desk's clip stays as a backup. It comes after the skip panel. Placeholder price: 1,500 cr.
- **The contract terminal gets physical controls** (#134) only once the playtest says the desk's feel good. Until then it keeps its keys.
- **Flying by hand comes last in M4** (#135). WASD steers and the mouse looks around. The ship stays in its lane, so steering doesn't change the route. With nobody at the yoke it holds its course, but doesn't dodge.
- **A clean flight earns extra pay** (#136): 10% more, also a placeholder, for a trip with no hits, once there are payouts.
- **Docking by hand** (#137) replaces M3's automatic docking. If nobody does it, the ship docks itself slowly. Skipping it with the skip panel costs a docking fee.

**Playtest:** two players can keep up, and three players can each find useful work.

- Play the launch games before adding flight. Which one do crews skip first? If everyone skips the same one, change it or cut it.

### M5: Combat

- [ ] One enemy encounter.
- [ ] Pilot evasion controls, building on M4's yoke (#135).
- [ ] One gun in its artillery room with physical reloading: eject the spent shell and load the next one. Swappable laser canisters are the alternative to try.
- [ ] The second gun in the other artillery room, once the first one plays well.
- [ ] Normal failures can still happen during combat.

**Playtest:** evasion, reloading and repairs make for interesting choices while the crew still cares about its contract.

## Later

- More preset ships in the ship menu, once the game works well with the Jerry-Rig.
- Personal money for each crew member, to buy the room cosmetics they want instead of only getting them from missions.
- Bridge cameras the crew installs anywhere, with views to cycle through on the bridge.
- More walkie-talkie channels.
- Play on the outside of the ship: small hull repairs done outside, and being pulled out through a breach when an asteroid holes the hull. The Jerry-Rig's exterior hull (M2) is real geometry with collision for this to grow into. It needs its own design first: how players get out and back in, air and tethers outside, and what the ship's motion means for someone on the hull.

## Open questions to settle in play

- Which grips feel natural on a mouse?
- How much information belongs on the bridge versus at the failing machine?
- Is 16 m the right range for a voice, and is a voice through a wall clear enough to know that someone is talking, and dull enough to want a call box?
- What does the base bridge console show before the sensor upgrades? The M2 console shows the recycler alarm, the affected compartment, the fault and the cabin air with the time left. Some of that may move behind the oxygen reader upgrade, and per-crew air could be what the upgrade adds.
- What happens to a locked save if a crew member stops playing? Is it stuck, or can the crew retire or replace them?
- Does GodotSteam cover internet invites, relay connections and reconnection before wider playtests, or is another service needed?

## Risks

| Risk | Mitigation |
| --- | --- |
| Zero-g grabs feel bad under network delay | Test with simulated latency from M1 and tune client prediction (try netfox) before adding content. M1 is the engine go/no-go test. |
| Players lose their bearings or feel motion sick in zero-g | Thruster recovery and a level horizon early, plus playtest feedback. The jetpack (#12) gives up the level horizon while flying and eases back upright on a grip, so the playtest checks its roll for discomfort. |
| Physics desync of loose items | The host owns item physics, and ownership hands off cleanly when an item is held. |
| Scope creep | Each milestone has to pass its playtest before the next one starts. |
