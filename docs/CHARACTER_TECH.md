# Building the crew character

Status: built, not yet playtested. This is how [CHARACTER.md](./CHARACTER.md) works in Godot. Nothing here changes movement, collision or the camera.

## Pieces

| File | Job |
| --- | --- |
| `scripts/player/crew_look.gd` | `CrewLook`: the slots and their ids, `sanitize()`, suit clashes, random looks, the saved look |
| `scripts/player/crew_mesh.gd` | `CrewMesh`: the head's shape, shells around it, tubes and solids, and a builder that merges them by material |
| `scripts/player/crew_head.gd` | `CrewHead`: face, facial hair, hair, headgear, breather |
| `scripts/player/crew_suit.gd` | `CrewSuit`: the torso mesh, and the texture with the suit's cut, number and name |
| `scripts/player/crew_body.gd` | `CrewBody`: builds the whole character from a look, and poses it every frame |
| `scripts/player/crew_hose.gdshader` | Bends the arms and legs |
| `scenes/ui/crew_locker.tscn`, `scripts/ui/crew_locker*.gd`, `scripts/ui/crew_thumbnails.gd` | The locker screen, its 3D stage and the button pictures |

`CrewBody` sits under the player's `Body` node, turned around because it's modelled facing +Z. The owner's own body is never built.

**All the geometry is made in code, ported from the prototype**, so the game matches it and there are no model files to keep in step. Modelled `.glb` parts can replace pieces later without changing look data.

The lettering on suits and in the locker is Rubik, as in the prototype. It's in `assets/fonts/rubik/` with its SIL Open Font License, which has to stay next to it.

## Posing

**The body adds no per-frame network state.** Each peer works out arms, legs and wobble from what the player already replicates, so limbs don't match exactly between screens. Hands on a grip point or an item do.

There's no skeleton. The torso leans as one piece, and the head, hands and feet hang off it, joined by hoses. A hose is a fixed tube mesh that the shader bends along a curve, so it has no elbow and can stretch.

- **Looseness:** each free hand and foot is on a spring in world space. `LOOSENESS` blends its stiffness and damping.
- **Working hands** skip the spring. Over 0.15 s (the catch reach) the palm moves onto its target, then stays exactly there, with the arm stretching up to 2.2x. `tools/look_test.sh` checks it's within 2 cm.
- **Lean** turns about the eyes, so the head stays where the player's camera is.
- **A jump of more than 1.5 m** in a frame (a respawn or snap) resets the springs.

### Picking the pose

First match wins (`Player._pose_crew`).

| Condition | Pose |
| --- | --- |
| `LifeSupport.breathing` says `BLACKOUT` | Limp: floating, or flat on the floor with gravity on |
| `sync_gripping` | Grip. The nearer hand locks to `sync_grip_point` |
| `sync_free` | Jetpack |
| Gravity off | Drift |
| Moving faster than 0.5 m/s | Walk |
| Otherwise | Stand |

Carrying is a layer on top: the right palm sits on the held item's side (`Item.palm_offset()`; a docket is held by its foot instead, because a fist on its side goes through the paper), and the left hand does any gripping. A blacked-out player moves to the bridge 1 s in, so crewmates see about a second of collapse where it happened and the rest on the bridge.

## Look data

A look is a plain Dictionary. This is also what the prototype's Copy look button gives:

```json
{
  "version": 1,
  "name": "Sprocket", "number": 7,
  "build": "standard", "skin": "umber",
  "eyes": "round", "brows": "flat", "mouth": "smile", "beard": "none",
  "hair": "curls", "hair_color": "black", "hat": "goggles",
  "suit": "coverall", "suit_color": "brick", "trim_color": "white"
}
```

Use string ids, not indexes, so adding or reordering parts doesn't change anyone's look. An unknown id falls back to that slot's default.

**Storage:** the player's own look lives in `user://crew_look.json`. The first launch makes up a random one. Headless runs never read or write it, and `--look=slot:id,...` plays with another look without saving it. From M3, the crew's save also keeps each member's look.

### Sending it

The host is authoritative, and a client's player gets no spawn state from the host. So looks travel the same way `has_jetpack` does.

1. The host spawns the player with a default look (in a free suit color) in the spawn data: `[peer_id, position, has_jetpack, look]`.
2. When the owner's player is ready, it sends its look to the host in a reliable RPC.
3. The host checks that the sender owns that player, calls `sanitize()`, resolves a suit color clash and sends the result to every peer in a reliable RPC.
4. When a peer joins later, the host tells it about any look that changed since spawn, as `_on_peer_connected` does for the jetpack.

`sanitize()` runs on the host and again on receipt. It drops unknown keys, checks every id, clamps the number to 0–99, strips control characters from the name and cuts it to 10. A look is only sent when it changes.

`Player.crew_name()` returns the look's name and `crew_color()` the suit color, for item labels and hints. Logs use `Player.peer_label()` ("host", "crew 123"), which never changes, so tests can rely on it.

## Cost

| Item | Measured |
| --- | --- |
| One dressed character | 33,000 (bald, no hat) to 53,000 (curls and goggles) triangles, 35 to 39 surfaces |
| Building one | About 19 ms the first time a hairstyle or hat is used, 4 to 7 ms after |
| Suit texture | One 1024 x 768 per different suit, drawn once when the look changes |

That's well over the 8,000 triangles and 8 draw calls first aimed for. One crewmate ran at about 115 fps on the development Mac. Measure a full crew on the slowest machine. If it's too much, lower `SHELL_COLUMNS` and `SHELL_ROWS`, and the ball and tube detail, in `crew_mesh.gd` first.

## Not built yet

- **First-person gloves.** You still see no body of your own.
- **Mouth moving with voice**, which waits for proximity voice (M3).
- **Secondary springs** on braids, the ponytail and the beanie bobble.
- **The locker in the M3 lobby**, and looks kept in the crew's save.

## Risks

| Risk | Mitigation |
| --- | --- |
| Loose limbs clip through walls | Accept it for free limbs. The capsule keeps the torso out |
| Too many part combinations to check | `tools/look_test.gd` builds every hairstyle with every hat, and every other part. Looking right still needs eyes |
| The big head blocks the view at close range | A crewmate within 0.4 m of the camera is hidden |
