# Building the crew character

Status: built, not yet playtested. This is how [CHARACTER.md](./CHARACTER.md) works in Godot. Nothing here changes movement, collision or the camera.

There are two bodies. Everything below is about today's, except [the species' body](#the-species-body), which will replace it.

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
| `LifeSupport.breathing` says `BLACKOUT` | Limp: floating, or flat on the floor with gravity on. The species' body [really falls](#going-limp) |
| `sync_gripping` | Grip. The nearer hand locks to `sync_grip_point` |
| `sync_free` | Jetpack |
| Gravity off | Drift |
| Moving faster than 0.5 m/s | Walk |
| Otherwise | Stand |

Carrying is a layer on top: the right palm sits on the held item's side (`Item.palm_offset()`; a docket is held by its foot instead, because a fist on its side goes through the paper), and the left hand does any gripping. A blacked-out player moves to the bridge 1 s in, so crewmates see about a second of collapse where it happened and the rest on the bridge.

## The species' body

A look with a `species` (`CrewLook.SPECIES`, so far only `moss`) gets another body: grown-up proportions, a padded suit with elbows and knees, a harness, boots and gloves with fingers. Only `--look=species:moss` sets it for now. Without one, or with one nobody knows, a player has today's body.

| File | Job |
| --- | --- |
| `scripts/player/suit_rig.gd` | `SuitRig`: the suit's 28 bones, where the joints are, and which bones move which part of the cloth |
| `tools/make_crew_meshes.gd` | Models the suit and the heads as solid shapes with folds, and saves them as skinned meshes with levels of detail in `assets/crew/` |
| `scripts/player/suit_figure.gd` | `SuitFigure`: the suit in the game. Its poses, limbs, hard gear, name and number |
| `scripts/player/species_head.gd`, `moss_head.gd` | `SpeciesHead`: what every head can do. `MossHead`: the stalks, eyes and lids |
| `scripts/player/crew_grip.gd` | `CrewGrip`: how a working hand holds what it's on |
| `scripts/player/crew_hold.gd` | `CrewHold`: how the body holds on to the ship, slides along rails, climbs and pushes off |
| `scripts/player/crew_bump.gd` | `CrewBump`: how the body shows that it touched a crewmate |
| `scripts/player/suit_limp.gd` | `SuitLimp`: the body while nobody holds it up |
| `scripts/player/crew_suit.gdshader`, `crew_skin.gdshader`, `crew_worn.gdshaderinc` | Worn cloth, leather, rubber and skin, with the ship's own noise, dirt and dust |
| `scenes/player/crew_preview.tscn`, `tools/crew_shots.sh` | Every pose on a stage, and pictures of them |

`CrewBody` makes the figure and still does the leaning, so the player code sees one kind of body.

- **The meshes are committed.** After changing the shapes, `SuitRig`'s joints or a head's constants, run `godot --headless --path . -s res://tools/make_crew_meshes.gd` (about 10 s).
- **Colors** come from the look, dulled by `SuitFigure.dulled()`. The hard gear is made with `WornKit`, so it has the ship's paint.
- **Elbows and knees** are worked out from where the hand or foot is, and always bend the right way. Half-turned bones at the shoulders, elbows, hips and knees keep the cloth from pinching.
- **Working hands** end exactly on their target within 0.15 s, like today's. While sliding, that target is a point on the rail near the grip point ([below](#holding-on-and-moving-along)). For what's far away the chest turns first, then the shoulder reaches, and only then does the arm stretch: 1.13x at arm's length straight up, and never over 1.35x.
- **Fingers:** `CrewBody.holds` says how each working hand holds on. It's worked out on each peer from what's there: a fist round a rail (`along`), or a palm on a wall, an item or a control (`facing`).
- **Controls:** a hand goes to the `HandControl` its player holds, which is already replicated. A control says where with `hand_place()` and `hand_hold()`. Today's body doesn't do this.
- **Moss's eyes** turn to the look at once, the head follows, and the stalks lag on springs.
- **A new head** needs an id in `CrewLook.SPECIES`, a script that extends `SpeciesHead`, a line in `SpeciesHead.make()` and a shape in `tools/make_crew_meshes.gd`. `tools/look_test.sh` then checks it with the rest.

### Holding on and moving along

`CrewHold` (one per `Player`) does this for the species' body only. It's worked out on each peer from `sync_grip_point`, the drawn position and the rail, so **nothing is sent for it and nothing in it moves the player**.

**Reach, grab and pull (owner's decision, 2026-12-29).** The ticket (#238) asked for hand over hand. The owner chose one arm instead: "reach, grab, and pull ... no hand-over hand".

- **One arm works.** It reaches ahead along the rail, grabs, and the body is pulled up to and past the fist. Then the same arm lets go and reaches again. The steps follow the distance covered. Only the reach runs by the clock: 0.26 s at a crawl, 0.14 s at `CLIMB_SPEED`. No hand is on the rail then, unless it's the free one at rest.
- **A closed fist is on the rail and doesn't move along it.** It goes from up to 0.45 m ahead of the shoulder to as far behind it, or less on a rail that's further off.
- **A stop ends exactly on the grip point,** about half a second after the player lets go of the key.
- **Which arm:** the nearer one catches. Going sideways, the one on that side takes over at the next reach. With an item or a crewmate in the right hand, the left does all of it, in the same way.
- **A ladder's hidden middle rail is the exception.** Players who climb mostly hold that one (`Ladder...Catch`), and there's nothing to see at its grip point. The hand takes the nearest rung instead, at most 0.18 m away, or an upright above the last rung.
- **Feet** step on the rungs with gravity on, one on the even and one on the odd ones, worked out from how high the body is. That needs `rungs` on the ladder's `GripRail`, which the first ship's cargo ladder and the test room's don't have. There, and in zero-g, the legs hang or trail.
- **At rest** the body hangs by where the grip is: `SuitFigure.POSES` has `grip_over`, `grip_beside`, `grip_below` and `grip_front`, and `pose_for()` mixes them. The free hand steadies it on the same rail or ladder if it's in reach, but not overhead or on a wall.
- **Swing:** `CrewBody.swing_goal` makes the legs trail while moving, and a loose spring lets them swing on after a stop or a catch.
- **Pushing off,** the hand stays on until the arm is straight, for 0.3 s at most.

`crew_preview.tscn -- --view=moves` plays all of it in a loop.

### Bumping into each other

`CrewBump` (one per `Player`) does this for the species' body only. Each peer works it out from the drawn positions and the replicated velocities, so **nothing is sent for it, and it changes no one's movement, grip, collision, camera or aim**. `PlayerPush` is what parts two players. Nobody sees their own body, so the player's own view shows nothing of it.

- **A bump** is two bodies getting within 0.7 m, middle to middle. How strong it is follows from how fast they came together (from 0.5 m/s, and no more above 6 m/s) and from how far off the middle it is: a graze has a quarter of a head-on bump.
- **One contact is one bump.** The next needs them to have been 0.85 m apart, and 0.35 s to have passed, so late or uneven positions don't make a second one.
- **The body** hangs on one spring that's at rest again within a second. On foot the upper body rocks away about the hips, the knees give and one foot steps back, on the floor. In zero-g the middle is pushed away and the hips turn the other way, which folds the body round the contact. Free hands and feet carry on.
- **Squeezing past** on foot, the shoulders turn for as long as the two move past each other. Being pushed apart doesn't count, so two who stand close stay calm.
- **Bracing:** 0.28 s before a contact ahead, a free hand comes up between the two.
- **Free hands and feet** stay 0.27 m from the middle of a crewmate's torso.
- **Working hands** stay exactly on their target. The body gives less if a hand would otherwise lose what it's on.
- **Who doesn't react:** a blacked-out player, and two who hold each other (`CrewGrab`), to each other. A third one still bumps into them. Nobody reacts to someone who's out cold on the floor.

All the numbers are at the top of `crew_bump.gd`, and are guesses to tune in play. The views `bump`, `brush` and `bump-drift` of `crew_preview.tscn` play them, and the same with `-steps` show four moments side by side. `tools/look_test.sh` compares each bump with the same moves without one.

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

Use string ids, not indexes, so adding or reordering parts doesn't change anyone's look. An unknown id falls back to that slot's default. `species` is the exception: it's only there when it's set, so today's saved looks stay as they are, and an unknown one is dropped.

**Storage:** the player's own look lives in `user://crew_look.json`. The first launch makes up a random one. Headless runs never read or write it, and `--look=slot:id,...` plays with another look without saving it. From M3, the crew's save also keeps each member's look.

### Sending it

The host is authoritative, and a client's player gets no spawn state from the host. So looks travel the same way `has_jetpack` does.

1. The host spawns the player with a default look (in a free suit color) in the spawn data: `[peer_id, position, has_jetpack, look]`.
2. When the owner's player is ready, it sends its look to the host in a reliable RPC.
3. The host checks that the sender owns that player, calls `sanitize()`, resolves a suit color clash and sends the result to every peer in a reliable RPC.
4. When a peer joins later, the host tells it about any look that changed since spawn, as `_on_peer_connected` does for the jetpack.

`sanitize()` runs on the host and again on receipt. It drops unknown keys, checks every id, clamps the number to 0–99, strips control characters from the name and cuts it to 10. A look is only sent when it changes.

`Player.crew_name()` returns the look's name and `crew_color()` the suit color, for item labels and hints. Logs use `Player.peer_label()` ("host", "crew 123"), which never changes, so tests can rely on it.

### Going limp

When a player blacks out, `SuitFigure` gets a `SuitLimp` (`limp`, null when awake). It starts from the pose and the speed the body had, and drops, slumps and drifts from there. It's for the species' body only, and only looks: each peer works it out by itself, **nothing is sent, and the player's capsule, blackout and own view don't know about it**. So limbs lie a little differently on every screen.

- **What it is:** 19 points (waist, shoulders, hips, head, elbows, wrists, palms, knees, ankles, toes and the pack) and a few for the head's feelers, which keep their distances and stop at the ship. It isn't made of Jolt bodies. This way it starts from any pose, its limits are exact, it surely comes to rest, no ray or shape query can find it, and it fits beside the springs the figure already has. It's also cheaper ([Cost](#cost)).
- **Joint limits** are constants at the top of `suit_limp.gd`, and all apply in `_limb()` and the functions beside it. The points keep to them loosely. What's drawn is put together from the chest outward by the same limits, so it keeps to them exactly.
- **It touches only the ship** (layer 1): no players and no items, and it pushes nothing.
- **Near the player:** the waist stays within 0.4 m of the player's middle to the side, and up to 0.85 m below it. In zero-g it's drawn back softly, and turns slowly.
- **At rest:** with gravity on, what still moves after 0.8 s is slowed down, and by 2 s it lies still. It then costs nothing until gravity goes or the player is moved.
- **Moved to the bridge:** it starts again there from standing (or drifting), like for someone who's first seen while blacked out. A late joiner sees that too.
- **Waking up** takes 0.5 s (`WAKE_S`). The limbs turn about their shoulders and hips from where they lay to the normal pose, and working hands are exact again after it.
- **Worn gear** stays on the back, and the tank keeps the back off the floor.

Going limp for another reason needs only another pose name for `SuitFigure.pose()` that calls `_go_limp()`. The views `limp`, `limp-run`, `limp-wall`, `limp-crate` and `limp-drift` of `crew_preview.tscn` play it in a loop, and with `-steps` show five moments side by side. `tools/look_test.sh` blacks one out all over the Jerry-Rig.

## Cost

| Item | Measured |
| --- | --- |
| One dressed character | 33,000 (bald, no hat) to 53,000 (curls and goggles) triangles, 35 to 39 surfaces |
| Building one | About 19 ms the first time a hairstyle or hat is used, 4 to 7 ms after |
| Suit texture | One 1024 x 768 per different suit, drawn once when the look changes |

Six of each body side by side, with the stage they're on (`tools/crew_shots.sh --perf`, 1600 x 900, a Windows PC, three runs that agree within 0.04 ms):

| | Draw | Pose all six | Draw calls |
| --- | --- | --- | --- |
| Six Mosses | 2.1 ms | 0.34 ms | 52 |
| Six of today's | 1.6 ms | 0.11 ms | 352 |

Going limp (#240), on the development Mac, one run with `--views=six,six-limp,six-limp-drift`:

| | Draw | Pose all six | Draw calls |
| --- | --- | --- | --- |
| Six standing | 2.3 ms | 0.21 ms | 52 |
| Six limp on the floor, falling and at rest | 2.1 ms | 0.48 ms | 52 |
| Six limp in zero-g | 2.1 ms | 1.28 ms | 52 |

For comparison, six plain Jolt ragdolls of 11 bodies and 10 joints each took roughly 3 ms a physics tick while falling, without drawing or posing anything.

A Moss is 75,000 triangles up close in 5 surfaces, and takes about 5 ms to build (33 ms for the first).

Today's body is well over the 8,000 triangles and 8 draw calls first aimed for. One crewmate ran at about 115 fps on the development Mac. Measure a full crew on the slowest machine. If it's too much, lower `SHELL_COLUMNS` and `SHELL_ROWS`, and the ball and tube detail, in `crew_mesh.gd` first.

## The mouth and the voice

The mouth opens with the crewmate's voice (#160), as loud as this peer hears it from the talker, so nothing is sent for it. `Voice.mouth_of()` gives 0 to 1, `CrewBody.talk` passes it on, and it stays shut on a limp body. Today's body swaps the look's mouth for one round open mouth (`CrewHead.set_talk()`). A species' head reads `SpeciesHead.talk` in `pose()` and draws it its own way: Moss gets a dark gap along the line of the mouth. A new species' head needs one too.

## Not built yet

- **First-person gloves.** You still see no body of your own.
- **The other five heads (6A), species in the locker (6B) and helmets (6C).**
- **Secondary springs** on braids, the ponytail and the beanie bobble.
- **The locker in the M3 lobby**, and looks kept in the crew's save.

## Risks

| Risk | Mitigation |
| --- | --- |
| Loose limbs clip through walls | Accept it for free limbs. The capsule keeps the torso out. Limp ones are kept out by `SuitLimp`, but for up to about 3 cm of cloth |
| A limp body jitters, folds the wrong way or never lies still | Exact limits on what's drawn, joint friction, and everything is stilled by 2 s. `tools/look_test.sh` checks each frame |
| A limp body reaches through a crewmate or an item | Accept it: it touches only the ship |
| Too many part combinations to check | `tools/look_test.gd` builds every hairstyle with every hat, and every other part. Looking right still needs eyes |
| The big head blocks the view at close range | A crewmate within 0.4 m of the camera is hidden |
