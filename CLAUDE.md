# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project state

LooseCrew is a first-person 3D co-op spaceship game. M0 (project setup) is done. It covers host/join, a walking player that syncs across peers, a debug overlay and simulated latency in a gray-box test room. There is no linter or unit-test framework yet. The only automated check is the headless smoke test below.

- `docs/IDEA.md` is the game concept. It is the source of truth for design intent.
- `docs/PLAN.md` is the implementation plan, with milestones M0–M5. Each milestone ends with a playtest that must pass before the next one starts. Keep its checkboxes up to date as work lands.

## Engine and commands

The engine is Godot 4.7 (installed with Homebrew: `brew install --cask godot`) with GDScript and Jolt physics. It was chosen after comparing it with Unity, Unreal and s&box. M1 in `docs/PLAN.md` is the go/no-go test for the engine, and the fallback is Unity 6 + Photon.

```sh
godot --path . --editor             # open the editor
godot --path .                      # run the game (main scene: scenes/main.tscn)
godot --headless --path . --import  # import assets / surface script errors
tools/run_two.sh [--latency=120]    # host + client windows side by side
tools/smoke_test.sh [--latency=120] # headless check: connect, spawn, movement sync
```

Game flags go after `--` (parsed in `scripts/main.gd`): `--host`, `--join[=ADDRESS]`, `--port=N`, `--latency=MS`, `--bot` (the local player walks in a circle), `--log-players` (prints positions and pings each second). In game, F3 toggles the debug overlay and F4 toggles simulated latency.

Godot generates the `.godot/` cache, which is gitignored. Commit the settings it writes into `project.godot`.

## Architecture rules (from PLAN.md)

These are design commitments that span many files. Follow them in new code:

- **The interior stays still.** The playable ship interior never moves and lives in its own physics space. Ship heading, speed and route position live in a separate ship state, which only drives the view through the windows. Impacts apply impulses to loose `RigidBody3D` items. They never move the interior.
- **The host is authoritative.** In a player-hosted ENet session, the host owns gravity state, air supply, system health, item ownership, socket contents and contract outcomes. Clients predict only their own look and reach.
- **Session flow:** the `Network` autoload (`scripts/network/network_manager.gd`) starts and ends sessions. On the host it emits `player_joined` and `player_left`, and `scripts/main.gd` spawns or frees a player node named after the peer id under `Players`, where `PlayerSpawner` replicates it. The player sets its own multiplayer authority from its name. The world scene is always loaded before connecting, so spawns never arrive before their parent exists.
- **Simulated latency:** every transport is wrapped in `SimulatedLatencyPeer`, which delays incoming packets in order. A peer added later (for example GodotSteam's) must be wrapped the same way so latency tests keep working. Connect its signals with method callables, not lambdas, because a lambda creates a reference cycle that leaks the peer.
- **Networking stack:** use ENet for local/LAN testing and GodotSteam for internet invites and relay. netfox is an option for client prediction and rollback.
- **Replication:** use `MultiplayerSpawner` for players and items and `MultiplayerSynchronizer` for replicated state. Test movement features with simulated latency.
- **Item model:** tools, tanks, cargo, parts and ammo all share the same few actions: pick up, carry, pass, release to drift, and fit into a matching typed socket. Each item's state (loose, held or secured) must be visible to players.

## Layout conventions

- `scripts/player/`: movement, grip and hands.
- `scripts/ship/`: ship systems (recycler, gravity, hull, power) and the bridge console.
- `scripts/systems/`: items, sockets, contracts and routes, economy, save/load.
- `scripts/network/`: host/join, spawning, latency simulation.
- `scripts/ui/`: menus and the debug overlay. `scripts/main.gd` is the root script.
- `scenes/{ship,player,ui}`: the scenes for each of those areas. `scenes/main.tscn` is the main scene.
- `tools/`: launch and test shell scripts.
- `assets/`: art and audio.

## Scope decisions

- No VR, now or later.
- Desktop with mouse and keyboard, 2 online players, tested up to 4.
- Browser play is out of scope for now.
