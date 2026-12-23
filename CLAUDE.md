# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project state

LooseCrew is a first-person 3D co-op spaceship game. M0 (project setup) is done. M1 (two-player movement room) and M2 (one emergency: an oxygen recycler failure) are built, but neither playtest has been run yet. The M1 playtest is also the engine go/no-go.

The game runs aboard the Jerry-Rig (`scenes/ship/jerry_rig.tscn`), a small ship for 2–3 players (see `docs/IDEA.md`). Its main deck runs from the bridge at the bow, down a corridor, to the two-deck-tall engine room at the stern. Off the corridor are two artillery rooms (empty until M5), the utility room with the spares shelf, and the cargo room, where a ladder shaft goes up through a hatch to the crew deck with three crew rooms (empty until M3). A second ladder joins the bridge to the fore end of the crew-deck hall. The bridge console shows ship alarms and the cabin air. The oxygen recycler in the engine room takes a typed cartridge. The M1 test room (`scenes/ship/test_room.tscn`: a bay, a corridor, a 12 m shaft with a ladder and a hatch, and an upper deck) is still there as `--world=test_room`, and the M1 tests run in it. There is no linter or unit-test framework yet. The automated checks are the headless shell tests below.

- `docs/IDEA.md` is the game concept. It is the source of truth for design intent.
- `docs/CHARACTER.md` is the crew character design and `docs/CHARACTER_TECH.md` is how it's built.
- `docs/SHIP.md` is the Jerry-Rig's ship design (rooms, kit of parts, colors, engines, gravity stabilizer). The kit of parts is built, the rooms aren't dressed yet. `docs/design/jerry-rig/` is a pinned copy of the interactive page it comes from: don't edit it.
- `docs/PLAN.md` is the implementation plan, with milestones M0–M5. Each milestone ends with a playtest that must pass before the next one starts. Keep its checkboxes up to date as work lands.

## Engine and commands

The engine is Godot 4.7 (installed with Homebrew: `brew install --cask godot`) with GDScript and Jolt physics. It was chosen after comparing it with Unity, Unreal and s&box. M1 in `docs/PLAN.md` is the go/no-go test for the engine, and the fallback is Unity 6 + Photon.

```sh
godot --path . --editor             # open the editor
godot --path .                      # run the game (main scene: scenes/main.tscn)
godot --headless --path . --import  # import assets / surface script errors
tools/run_two.sh [--latency=120] [--world=test_room] # host + client windows side by side
tools/smoke_test.sh [--latency=120] # headless, test room: connect, spawn, movement sync, item hand-offs, gravity, rail catch, LMB grab, grappling-hook line (client and late joiner), host's jetpack by RPC and its roll seen by the client and late joiner
tools/movement_test.sh              # headless, test room then Jerry-Rig: ladder climb + mantle, zero-g grip, push + catch, thruster, A/D rail slide, jetpack thrust/roll/E/G and back upright, no-jetpack pulse, grappling hook reel-in and miss, room bounds, exterior hull clear of the rooms; Jerry-Rig doorways, bridge ladder up and down and through in zero-g, no gaps in the hull seen from inside
tools/session_test.sh [--latency=120] # headless, test room: late joins (tank held/secured/drifting, gravity off, jetpacks in the spawn data), holder quits mid-carry, host quits
tools/emergency_test.sh [--latency=120] # headless, Jerry-Rig: recycler failure, alarm and air replicate, worn tank, repair, tank swap, late joiner, blackout
tools/look_test.sh [--latency=120]  # headless: look cleanup, every character part builds, working hands stay on target; host fixes a bad look and a suit clash, late joiner sees current looks
tools/rooms_test.sh                 # headless: every Jerry-Rig room scene loads and is in the ship, every ship kit piece builds, and the palette isn't repeated in other scripts
tools/prune_worktrees.sh [--dry-run]  # remove worktrees whose ticket PR has merged and that have no uncommitted changes
```

Game flags go after `--` (parsed in `scripts/main.gd`): `--host`, `--join[=ADDRESS]`, `--port=N`, `--latency=MS`, `--world=NAME` (`jerry_rig`, the default, or `test_room`; every peer must use the same one), `--bot` (the local player walks in a circle), `--bot-NAME` (a scripted bot sequence: `items` (client) and `items-host` (host) for the smoke test, `host` and `holder` for the session test, `bridge`, `repair` and `late` for the emergency test, `look` for the look test), `--log-players` (prints player positions and view roll, item positions, pings, the air state and the bridge console each second, and what's left after a session ends), `--quit-on-end` (exit shortly after the session ends), `--fail-recycler[=SECONDS]` (host: fail the oxygen recycler that long after the session starts), `--air-scale=X` (host: multiply the air durations, for tests), `--jetpack` (host: give every player a jetpack, until the shipyard sells it as a suit upgrade), `--look=SLOT:ID,...` (play with this look instead of the saved one, for example `--look=name:Moss,suit_color:teal`), `--locker` (open the crew locker at start). The bot sequences are at the end of `scripts/player/player.gd`, keyed by `bot_script`. In game, F3 toggles the debug overlay, F4 toggles simulated latency, C opens the crew locker and F6 (host only) fails the oxygen recycler.

Controls: WASD and mouse to move and look. Space jumps (gravity on), charges and releases a push while gripping, or fires a thruster pulse while drifting (without a jetpack). Hold LMB to grip. With an empty hand, holding LMB on a loose item grabs it, and letting go of LMB releases it with your velocity. E while grabbing turns the grab into a normal carry. While gripping a rail, A/D slide along a rail across your view and W/S along a ladder or a rail that runs away from you. E picks up, inserts, hands over or uses a switch. G releases the held item (hold G to throw). With an air tank in hand and nothing targeted, E puts it on your back (dropping the tank you wore). With empty hands and nothing targeted, E takes the worn tank back into your hand. RMB (`use_item`) uses the held tool: with the grappling hook in hand and gravity off, press RMB to fire its line (15 m), hold it to reel in to about 1 m from the anchor, and let go to detach. With a jetpack (`has_jetpack` on the player, decided by the host), gravity off and not gripping, you fly: WASD thrust along the body's axes, Space (`jet_up`) up and Ctrl (`jet_down`) down, Q (`roll_left`) and E (`roll_right`) roll, and the mouse turns freely with no level horizon. E still interacts when aimed at something in reach, and otherwise rolls. Gripping or gravity coming on eases the body back upright over 0.5 s. The full list is in the header of `scripts/player/player.gd`.

`tools/movement_test.sh` runs `tools/movement_test.gd`, a SceneTree script that hosts a session and drives the host's player with `Input.action_press`, once per world (`WORLDS` in the script holds each world's start points and limits). It reads its thresholds from `Player` and `GrapplingHook` constants, so retuning movement may need its tolerances checked. It doesn't use class names such as `Player` as static types, because a `-s` script compiles before the autoloads exist. Changing the Jerry-Rig's shaft, ladder, hatch or doorways may need its `jerry_rig` entry updated. Moving the bridge ladder, its platform or the raised ceiling over it may need `bridge_climb`, `zero_g_route` and `sealed_from` updated. Aboard a world with an `exterior` entry it first checks that the exterior hull reaches into no room region and that a ray from outside hits it.

In the headless tests, use `awk` rather than `tail | grep -q` to search part of a log. With `pipefail`, `grep -q` exits early and the pipe fails.

Godot generates the `.godot/` cache, which is gitignored. Commit the settings it writes into `project.godot`.

## Architecture rules (from PLAN.md)

These are design commitments that span many files. Follow them in new code:

- **The interior stays still.** The playable ship interior never moves and lives in its own physics space. Ship heading, speed and route position live in a separate ship state, which only drives the view through the windows. Impacts apply impulses to loose `RigidBody3D` items. They never move the interior.
- **The host is authoritative.** In a player-hosted ENet session, the host owns gravity state, air supply, system health, item ownership, socket contents and contract outcomes. Clients predict only their own look and reach.
- **Ship systems** live in the world scene and join the `ship_systems` group with `system_name`, `compartment`, `fault` and `is_failed()`. The bridge console and alarm lights read that group. The host decides each system's status and sends changes as reliable RPCs, plus the current status to a peer when it connects (see `scripts/ship/oxygen_recycler.gd`). `LifeSupport` (`scripts/ship/life_support.gd`) owns the cabin air and each player's breathing. It sends reliable updates on every change and once a second, and clients extrapolate between them. Don't send state players act on as unreliable RPCs, because ENet's throttle can drop them for seconds after a connection.
- **Session flow:** the `Network` autoload (`scripts/network/network_manager.gd`) starts and ends sessions. On the host it emits `player_joined` and `player_left`. `scripts/main.gd` then calls `PlayerSpawner.spawn([peer_id, spawn position])`, whose spawn function builds a player node named after the peer id under `Players` on every peer, or frees that node. The player sets its own multiplayer authority from its name. That means the host sends no spawn-synced state for a client's player, so anything a player needs at spawn must travel in the spawn data. The world scene is always loaded before connecting, so spawns never arrive before their parent exists.
- **Simulated latency:** every transport is wrapped in `SimulatedLatencyPeer`, which delays incoming packets in order. A peer added later (for example GodotSteam's) must be wrapped the same way so latency tests keep working. Connect its signals with method callables, not lambdas, because a lambda creates a reference cycle that leaks the peer.
- **Networking stack:** use ENet for local/LAN testing and GodotSteam for internet invites and relay. netfox is an option for client prediction and rollback.
- **Replication:** use `MultiplayerSpawner` for players and items and `MultiplayerSynchronizer` for replicated state. Test movement features with simulated latency.
- **Item model:** tools, tanks, cargo, parts and ammo all share the same few actions: pick up, carry, pass, release to drift, and fit into a matching typed socket. Each item's state (loose, held or secured) must be visible to players. A `wearable` item (the air tank) can also be worn on the back, which leaves the hand free. New items extend `Item` (`scripts/systems/item.gd`). Item-specific state, like an air tank's level, a spent cartridge or the grappling hook's line, shows through `detail()`. The host simulates loose items and owns every state change, which goes out as a reliable RPC. Clients keep items frozen and place them: at the holder's hand, at the socket mount, or at the host's sample extrapolated by its age plus one-way latency. The local player's own actions are predicted and then confirmed or denied. Read that file's header before changing item networking.
- **Crew looks and bodies:** a look (`CrewLook`) is a Dictionary of string ids. The owner sends it to the host, which runs `sanitize()`, resolves suit color clashes and sends it to every peer by reliable RPC. Looks from a file or a peer always go through `sanitize()`. `CrewBody` builds the visible body in code and poses it on each peer from state that's already replicated, so don't add network state for limbs. Working hands must stay exactly on their target. Log with `Player.peer_label()`, not `crew_name()`, which is whatever the player typed. New player input must respect `input_locked` (use `_pressed` and `_just_pressed`).
- **Collision layers:** 1 is the ship (walls, rails, sockets, switches), 2 is players, 3 (bit value 4) is items and 4 (bit value 8) is rails that only hands touch (`GripRail` with `blocks_bodies` off): only the grip query looks for those, so players and items pass through them. Players collide only with the ship. CSG collision is a hollow triangle shell, so a shape query inside a wall doesn't report an overlap. Ray-check the line to a point before trusting a query there.

## Layout conventions

- `scripts/player/`: movement, grip and hands, and the crew character (`crew_*.gd`).
- `scripts/ship/`: ship systems (recycler, gravity, hull, power) and the bridge console.
- `scripts/systems/`: items, sockets, contracts and routes, economy, save/load.
- `scripts/network/`: host/join, spawning, latency simulation.
- `scripts/ui/`: menus, the crew locker and the debug overlay. `scripts/main.gd` is the root script.
- `scenes/{ship,player,ui,items}`: the scenes for each of those areas. `scenes/main.tscn` is the main scene. Its `World` is the Jerry-Rig. `load_world()` in `scripts/main.gd` swaps in another scene from `WORLDS` before a session starts. A world needs `SpawnPoints` and `ItemSpawns`, and can have an `ExteriorView` marker (the ship from outside) or a `MenuView` marker for the menu camera, tried in that order. Item scenes are registered in `ITEM_SCENES` in `scripts/main.gd` and in `ItemSpawner`, and are spawned by the host from `World/ItemSpawns` markers (`Tank1` spawns a `Tank`, `AirTank2` an `AirTank`, `Cartridge1` a `RecyclerCartridge`, `GrapplingHook1` a `GrapplingHook`). A marker with `socket` metadata starts its item secured in that socket.
- `scenes/ship/jerry_rig.tscn` is gray-boxed from CSG. Walls are 0.3 m thick and centered on room boundaries, the main deck is y 0–3, and the crew deck is y 3.5–6.5. Bow is −z and port is −x. The rooms are boxes. The main corridor and the crew-deck hall are octagonal: each is a `CSGCombiner3D` (`Hull/Corridor`, `Hull/CrewHall`) made of a shell box minus a `CSGPolygon3D` bore and one box per doorway. Subtracting shapes need the wall material, because CSG gives cut faces the material of the shape that cut them. The hatch opening, rim and lid under `Hatch` are octagonal `CSGPolygon3D`s. The bridge ceiling opens (x ±3.2, z −7.15 to −11.45) into a raised part under a sloped roof (`Hull/BridgeRaised*`), where a doorway in `CrewDeckFore1`–`3` leads from the crew hall onto a platform with a ladder down to the bridge. `scripts/ship/bridge_ladder.gd` in the bridge's room scene builds the platform. The ladder's uprights and the guard rails are under `Rails`.
- `scenes/ship/rooms/` has one scene per Jerry-Rig room, instanced at the origin under `Rooms` in `jerry_rig.tscn`, so positions in them are ship coordinates. A room's furniture, signs, lights and alarm lights go in its own scene. `Hull`, `Hatch`, `Rails`, `ItemSpawns`, `SpawnPoints` and the ship systems stay in `jerry_rig.tscn`, because tests and scripts find them by path. A new room goes in `ROOMS` in `tools/rooms_test.gd`.
- `ShipKit` (`scripts/ship/ship_kit.gd`) builds everything rooms are dressed with, in code, merged into one mesh with a surface per material (`assets/materials/ship/`). It also holds the ship's palette (`ShipKit.COLORS`): use `ShipKit.color("teal")`, never a repeated hex value. `scenes/ship/kit_preview.tscn` shows every piece. Panels, ribs, strips, tiles, cornices, doorways, signs and mounts have no collision, so dressing a room doesn't change where players walk, drift or grip. Anything a player would bump into gets a box on layer 1 (`shelf()`, `crate()`, `solid()`). Crewmates see a hand on a wall lifted by `ShipKit.PANEL_DEPTH` (`_write_sync()` in `player.gd`), so it doesn't sink into a panel.
- `scenes/ship/jerry_rig_exterior.tscn` is the Jerry-Rig's outside, instanced as `Exterior`. It's one `CSGCombiner3D` (`Hull`, collision on layer 1) of hull shapes minus `InteriorCavity`, `BridgeCavity`, `BridgeRaisedCavity` and `WindowOpening`, rendered on visual layer 2 and lit by its own `Sun` (`light_cull_mask` 2), so it doesn't light the interior. It must stay out of every room: `tools/movement_test.sh` checks it against the `jerry_rig` room regions, so moving an outer wall means moving the cavities too. The `ExteriorView` marker in `jerry_rig.tscn` frames it for the menu camera.
- `tools/`: launch and test shell scripts.
- `assets/`: art and audio.

## Branches and pull requests

- Work on a branch, not `main`. Name it after the work, for example `m2-emergency` or `docs-pr-format`. A branch for a ticket is `issue-<n>-<short-slug>`.
- Commit messages and PR titles use `<Area>: <what changed>`. Area is a milestone (`M2`) or one of `Docs`, `Tools`, `Fix`, `Net`, `Refactor`.
- Every PR body follows `.github/pull_request_template.md`: summary, milestone and checkboxes, changes, design decisions, a test table (each headless test with and without `--latency=120`), what's not covered, and a docs checklist. Delete sections that don't apply. Docs-only PRs need only the summary, changes and docs sections.
- Report test results as they are. Mark a test as failed or not run rather than leaving it out.

## Tickets

Work is tracked as GitHub issues on `Seth-Ab/LooseCrew`, through three skills in `.claude/skills/`:

- `/make-ticket <description>` files a ticket in the house format (classification, roadmap link into `docs/PLAN.md`, evidence, scope, acceptance criteria, dependencies, out of scope), after checking for duplicates.
- `/do-ticket <n>` takes one ticket to a review-ready PR: validate, branch, implement, run the headless tests, commit, push, open the PR with `Closes #<n>`. It never merges.
- `/do-next-ticket` picks the next ready ticket that won't conflict with work in flight (open PRs, `issue-*` branches and worktrees, Herdr agents) and runs `/do-ticket` on it.

Labels: one type (`bug`, `enhancement`, `documentation`, `accessibility`, `question`), one or more areas (`area:player`, `area:items`, `area:ship`, `area:networking`, `area:ui`, `area:voyage`, `area:voice`, `area:tooling`, `area:documentation`), and the status labels `agent-ready` (can be done without asking), `needs-owner-decision` (needs a design call first, never with `agent-ready`) and `needs-playtest` (acceptance needs a human playtest). Planned work for a milestone isn't ready until the previous milestone's playtest has passed in `docs/PLAN.md`; fixes, test gaps, tooling and docs aren't gated.

Tickets done in parallel use separate worktrees (`../LooseCrew-issue-<n>`). A new worktree needs `godot --headless --path . --import` before its first run, and parallel test runs need their own port: every `tools/*_test.sh` reads `PORT`.

## Scope decisions

- No VR, now or later.
- Desktop with mouse and keyboard. 2–3 online players per crew (the Jerry-Rig holds 3), networking tested up to 4.
- A save is locked to the crew that started it: only the same players can resume it.
- Browser play is out of scope for now.
