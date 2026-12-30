# Crew character design

Status: built in Godot, not yet playtested. [CHARACTER_TECH.md](./CHARACTER_TECH.md) says how it works and what's left.

> **This crew is being replaced.** On 2026-12-29 the crew chose an all-alien cast on new bodies: grown-up proportions, padded work suits, harnesses, boots and big gloves, with six kinds of head (Moss, Burp, Tick, Fern, Dot and Ink are working names). See the [Jerry-Rig v2 page](https://claude.ai/artifact/Ehf7UJHF5HQpbgxG69Xkkp) and [V2 in the plan](./PLAN.md#v2-the-new-jerry-rig).
>
> - **Still holds:** [what the character has to do](#what-the-character-has-to-do), one height, eye line and reach for everyone, working hands exactly on their target, [telling the crew apart](#telling-the-crew-apart) by suit color, and [worn gear as game state](#worn-gear-is-game-state).
> - **Changes:** the round head, the human faces, hair and skin, the hose arms and the proportions in [The body](#the-body).
> - **Built (3D, #211):** the new body, with Moss's head. Only `--look=species:moss` shows it so far. [How it works](./CHARACTER_TECH.md#the-species-body).
> - **Built (#239):** two who touch show it. They bring a hand up, rock away with limbs swinging on, and turn their shoulders to squeeze past. [How it works](./CHARACTER_TECH.md#bumping-into-each-other).
> - **Built (#240):** a blacked-out crewmate goes limp. They fold up from whatever they were doing and slump on the floor, against a wall or over a crate, or drift slack without gravity. [How it works](./CHARACTER_TECH.md#going-limp).
> - **Until the other heads and the locker are built (6A, 6B),** everybody else in the game stays as described here, so fix and test them by this page.

The crew are chunky, soft-edged people in work suits: big round heads, long hose arms and oversized gloves. They look like people from across the engine room and move like they're only just in charge of their limbs. Detail goes into the face, the hands and the silhouette, and nowhere else.

The [crew locker prototype](https://claude.ai/artifact/FRWP8icZegBhmdXJHy92Xi) (an interactive page) is the original of the in-game locker. Both use the measurements and ids below.

## What the character has to do

LooseCrew is first person, so you almost never see yourself. You look at your crewmates, usually from a few meters away, often upside down, sometimes under a red alarm light. The design is for that view. In order:

1. **Who is that?** Tell crewmates apart at 10 m, from behind, in any orientation.
2. **What are they doing?** Gripping, drifting, carrying, reaching for a catch or blacked out.
3. **What state are they in?** On tank air, wearing a jetpack, out cold.
4. **Is it funny?** Limbs trail, overshoot and flop.

## What we take from the references

| Game | What we take | What we leave |
| --- | --- | --- |
| Gang Beasts | Soft bodies with no hard joints. Let the physics shape the body: Boneloaf says its physics [dictated the character design](https://mcvuk.com/?p=215072). | Faceless gelatin creatures and brawler wobble. Our crew are people, and movement has to stay precise. |
| PEAK | A small set of swappable slots with large effect. Its scouts change [skin, eyes, mouth, headwear, outfit and a few accessories](https://peak.wiki.gg/wiki/Scouts). | Its faces and scout uniforms. |
| Meccha Chameleon | One plain body everyone shares, with [color doing the work](https://gizmodo.com/download/meccha-chameleon). Poses that read as shapes. | Blending in. Our colors exist to stand out from the walls. |
| YAPYAP | Clothing that [moves on its own](https://80.lv/articles/nice-cloth-simulation-made-for-co-op-retro-horror-game-with-wizards), and characters built around proximity voice. | Robes (they hide the legs, which we need in zero-g) and the retro filter. |

These are references for principles. Don't copy a character, face or outfit from any of them.

## The body

One height for everyone. Eyes, collision and reach never change with looks, so no build has an advantage.

| Measurement | Value | Why |
| --- | --- | --- |
| Total height | 1.8 m, without hair or headgear | Matches the collision capsule |
| Head | 0.51 m tall, 0.47 m wide | About 3.5 heads tall. Large enough to read a face down the corridor |
| Eye line | about 1.56 m | Close to the 1.6 m camera, so eye contact works |
| Shoulders | 1.14 m high | Low, which leaves room for the big head |
| Arm | 0.62 m from shoulder to wrist | Hose arm, no elbow. Stretches (see below) |
| Glove | about 0.2 m long | Oversized: hands are the main verb of the game |
| Leg | 0.54 m from hip to ankle | Short. Legs are mostly a tail in zero-g |

**Builds:** Standard, Stout (torso 1.2× wide) and Lanky (0.86× wide). Even Stout's torso is about 0.51 m across, inside the 0.7 m capsule. Hands, tanks and headgear can poke out of the capsule. That's visual only.

**Shape rules**

- Everything is round. No visible elbows, knees or knuckles.
- Matte surfaces. Only eyes, goggles, tanks and hard hats have a highlight.
- No texture detail smaller than the suit number, except the name patch.
- Three fingers and a thumb. The fingers open and close together.

## Face

The face shows skin, eyes, brows, nose and mouth. No helmet in normal play, because the ship has air and faces are most of the charm.

- **Eyes have whites by default.** Plain dark dots disappear on dark skin at a distance. Dots stay as an option, with a glint.
- **Brows carry the mood.** They use the hair color.
- **Mouth lines lighten on dark skin** instead of darkening, so the mouth reads on every tone.
- **The mouth moves with proximity voice** (M3), so you can see who is talking.
- Everyone blinks. A blacked-out player's eyes close.

## Telling the crew apart

Color alone fails in exactly the moment it matters. The alarm lights are almost pure red (`Color(1, 0.1, 0.05)`), and under pure red light a color shows only its red channel. Plum and olive, which look nothing alike in white light, have the same red value and turn into the same gray-red. Teal and navy both go nearly black. The locker's Alarm button shows this.

So identity comes from four cues that back each other up:

1. **Suit color.** No two crew members on a ship wear the same one.
2. **Silhouette.** Hair and headgear change the outline of the head. Check it with the Silhouette button.
3. **Number**, 0–99, on the chest and large on the back.
4. **Name patch**, up to 10 characters, across the shoulders.

Suit colors also share the ship with colored objects: rails are yellow, air tanks blue, cartridges green and door frames orange. That's why the suit list has no yellow, sky blue, bright green or orange. They're allowed as trim.

## Parts

Ids are the names used in the look data and in code.

| Slot | Options |
| --- | --- |
| `build` | `standard`, `stout`, `lanky` |
| `skin` | `porcelain` #f6d7c3, `peach` #ecbb98, `honey` #d9a074, `tan` #c08455, `umber` #a0683f, `chestnut` #7d4c2e, `cocoa` #5c3724, `espresso` #40271c |
| `eyes` | `round`, `wide`, `sleepy`, `dots`, `happy` |
| `brows` | `flat`, `worried`, `stern`, `none` |
| `mouth` | `smile`, `flat`, `grin`, `oh`, `smirk`, `wobble` |
| `beard` | `none`, `stubble`, `beard`, `moustache` |
| `hair` | `none` (bald), `buzz`, `crop`, `bob`, `curls`, `bun`, `ponytail`, `braids`, `mohawk` |
| `hair_color` | `black` #25222a, `brown` #553522, `auburn` #8c3f22, `ginger` #cc6a2b, `blond` #dcb064, `grey` #a5a6aa, `teal` #2f9a97, `pink` #db6f9a |
| `hat` | `none`, `cap`, `beanie`, `hardhat`, `headset`, `goggles`, `cone` |
| `suit` | `coverall`, `vest`, `dungarees`, `jacket` |
| `suit_color` | `brick` #c4473a, `teal` #1f8a86, `plum` #7b4b8f, `olive` #7b8440, `navy` #34518a, `bubblegum` #e48aa6, `bone` #e6dfcf, `charcoal` #4a4e57 |
| `trim_color` | `white` #f2efe8, `ink` #33363d, `yellow` #f0b92b, `orange` #e07b2c, `sky` #7db7dc, `mint` #8cc7a1, `red` #c23c34, `lilac` #b49ad0 |
| `number`, `name` | 0–99, up to 10 characters |

**Rules for combining them**

- Every option works with every other. Nothing is tied to a gender or a build.
- Cap, beanie and hard hat flatten the hair above the hat line. Hair below it stays.
- Trim colors the headgear, collar, cuffs and patches, and the sleeves on dungarees and the jacket.
- Gloves and boots are always dark, so hands read against every suit.

## Worn gear is game state

Gear isn't part of a look. It shows what the player has right now.

- **Air tank.** Sits on the back at the existing `Back` marker, on a harness. A small breather covers the mouth, with a hose to the tank, while a tank is worn. From the front, a mask means "has a tank".
- **Jetpack.** Two thruster pods on a hip belt, not a backpack. The tank already uses the back, and a player can have both. The pods flare while thrusting. Only a flying crewmate shows flames.
- **Held items** stay in the glove, unobstructed, so everyone can see who has the cartridge.

## Poses and looseness

| State | Read | Limbs |
| --- | --- | --- |
| Stand, walk | Upright, slight bounce | Arms hang and lag behind turns |
| Grip | One arm locked to the rail or surface | Body and legs trail from that hand, differently overhead, beside, below and in front |
| Slide, climb | One arm reaches ahead, grabs, and pulls the body past its fist, over and over. Not hand over hand (owner) | The other arm and the legs trail. On a ladder with gravity on, the feet step from rung to rung |
| Push off | The arm straightens | Legs trail |
| Drift | Starfish, slowly turning | All four limbs loose |
| Catch | One arm shoots out | The arm stretches and thins, then snaps back |
| Carry | Item held in front | Elbows out |
| Jetpack | Body follows the look direction | Legs trail behind the thrust |
| Blacked out | Head down, eyes shut, slowly tumbling | Fully limp |

**Hands that are doing something are exact. Everything else is loose.** A gripping glove sits on the grip point, or while sliding on a point of the rail near it, where it stays until it lets go. A carrying glove sits on the item. The free limbs run on springs. If looseness ever makes it unclear where someone is holding on, looseness loses.

**Arms stretch.** This is a rule, not a flourish. With the eyes held 0.75 m from a surface (`HOLD_DISTANCE`), the hand needs about 1.25× the arm's length to touch a point at eye height. A catch starts up to 1.8 m away (`REACH`), about 3× the arm. Cap the stretch at 2.2×. Beyond that, the glove points at the target until the body closes the gap.

The prototype has a Limb looseness slider. In the game it's `CrewBody.LOOSENESS`, 0.55 for now, to be tuned in play.

## Character screen

The in-game crew locker follows the prototype's layout.

- **Where:** the main menu, or C during a session. From M3, the crew lobby, with the crew standing together in the octagonal hall. You edit yourself and see the others change live. Later, a mirror in your crew room opens the same screen.
- **Layout:** the character fills the view and the parts sit in one panel. Tabs are Body, Face, Hair and Suit. Buttons are Randomize and Undo.
- **Suit colors a crewmate wears are struck out.** If two people pick the same one at once, the host keeps the first and moves the second to a free color.
- **Preview controls:** pose, lighting and distance. They change only the preview, and the checks below use them. In a session, Crew shows everyone aboard side by side.
- **Prototype only:** editing other crew members, looseness, gear and export.

## How to check a new part

1. **Silhouette:** can you still tell three crew members apart?
2. **Alarm:** can you still tell them apart?
3. **Distance at 10 m:** can you say who it is and what they hold?
4. **From behind,** with an air tank on.
5. With `espresso` and `porcelain` skin.
6. With every hat (for hair) or every hairstyle (for a hat).

## Decisions for you

| Question | Proposal |
| --- | --- |
| Do parts have to be unlocked? | No. All of these are free from the start. [IDEA.md](./IDEA.md) makes room cosmetics the mission rewards, and a face shouldn't be something you earn. Novelty headgear could be a reward later. |
| Can a look change after the save is locked? | Yes, clothes and face. The name stays, because the crew room belongs to it. |
| Is one player ever a different height? | No, for fairness and for one camera height. |
| Helmets for play outside the hull? | Leave until that design exists. Eyestalks, gills and feelers don't fit one bubble, so each species needs its own (V2, 6C). |
