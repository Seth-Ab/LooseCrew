# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project state

LooseCrew is a first-person 3D co-op spaceship game. It is at the pre-code stage. The repo has the design docs, a minimal `project.godot` and empty folders (kept with `.gitkeep`). There is no gameplay code, build tooling, linter or test framework yet. Don't describe or rely on any of these until they're added.

- `docs/IDEA.md` is the game concept. It is the source of truth for design intent.
- `docs/PLAN.md` is the implementation plan, with milestones M0–M5. Each milestone ends with a playtest that must pass before the next one starts. Keep its checkboxes up to date as work lands.

## Engine and commands

The engine is Godot 4.6 with GDScript and Jolt physics. It was chosen after comparing it with Unity, Unreal and s&box. M1 in `docs/PLAN.md` is the go/no-go test for the engine, and the fallback is Unity 6 + Photon. Godot is not currently on PATH on this machine. Once it's installed:

```sh
godot --path . --editor          # open the editor
godot --path .                   # run the main scene
godot --path . --headless --quit # import assets / check the project loads
```

Godot generates the `.godot/` cache, which is gitignored. Commit the settings it writes into `project.godot`.

## Architecture rules (from PLAN.md)

These are design commitments that span many files. Follow them in new code:

- **The interior stays still.** The playable ship interior never moves and lives in its own physics space. Ship heading, speed and route position live in a separate ship state, which only drives the view through the windows. Impacts apply impulses to loose `RigidBody3D` items. They never move the interior.
- **The host is authoritative.** In a player-hosted ENet session, the host owns gravity state, air supply, system health, item ownership, socket contents and contract outcomes. Clients predict only their own look and reach.
- **Networking stack:** use ENet for local/LAN testing and GodotSteam for internet invites and relay. netfox is an option for client prediction and rollback.
- **Replication:** use `MultiplayerSpawner` for players and items and `MultiplayerSynchronizer` for replicated state. Test movement features with simulated latency.
- **Item model:** tools, tanks, cargo, parts and ammo all share the same few actions: pick up, carry, pass, release to drift, and fit into a matching typed socket. Each item's state (loose, held or secured) must be visible to players.

## Layout conventions

- `scripts/player/`: movement, grip and hands.
- `scripts/ship/`: ship systems (recycler, gravity, hull, power) and the bridge console.
- `scripts/systems/`: items, sockets, contracts and routes, economy, save/load.
- `scripts/network/`: host/join, spawning, latency simulation.
- `scenes/{ship,player,ui}`: the scenes for each of those areas.
- `assets/`: art and audio.

## Scope decisions

- No VR, now or later.
- Desktop with mouse and keyboard, 2 online players, tested up to 4.
- Browser play is out of scope for now. Shallot is the candidate engine if that changes.
