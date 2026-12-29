# Room items

The list of every decoration a crew member can put in their room. Add new ones here first, then file a ticket for one when it's time to make it.

The look of each item comes from the **[LooseCrew room items](https://claude.ai/artifact/3YtomHctxnhDXVxQtDva7S)** page, which has a small drawing of all 122. This list was copied from its version `1798261450-42e0`. **If the two differ, this file wins.** How rooms, parcels and placing work is in [CREW_QUARTERS.md](./CREW_QUARTERS.md).

Status: the items are ideas until they have a ticket. The ones marked "built" have a model, but nothing places them in the game yet ([#16](https://github.com/Seth-Ab/LooseCrew/issues/16)).

## Decided

- Each crew member has their own room and decorates only that one.
- The locker already in each crew room is where its owner keeps the decorations that aren't on show.
- Items are made a few at a time, not all at once.

## Using this list

**To add an item**, add a row to the table for the job that earns it. Fill in every column except Ticket. An item doesn't have to be on the page.

**To drop one**, delete its row. If it already has a ticket, close that too.

**To make one**, file a ticket for it with `/make-ticket`, and put the number in its Ticket column. When its PR lands, add "built" after the number.

| Column | Meaning |
| --- | --- |
| Goes on | **Wall**, **Floor**, **Ceiling**, **Top** (a shelf, a desk, the locker's top), **Bedding** (one set per bunk) or **Furniture** (stands on the floor, and you bump into it) |
| Color | Its main color. Names are from `ShipKit.COLORS`, except the two below |
| Does | **Used**: someone can switch or play it. **Zero-g**: it moves when gravity fails. Blank: neither |
| ★ | Proposed for the first version |

`wood` (`#80604a`) and `leaf` (`#5c7f55`) aren't in `ShipKit.COLORS` yet. The first item to need one adds it there.

## Rules for making one

1. **Make only the item the ticket names.** One item, one PR.
2. **Look at its drawing** on the page. It shows the shape and color, not the size. Pick a real-world size, and check it beside a crewmate (1.8 m tall).
3. **It's worn, not shiny.** Salvage, souvenirs and work jokes.
4. **It never looks useful in an emergency.** Don't use the colors that mean something: `door`, `grip`, `air`, `cart`, `fuel`, `lilac`. See [SHIP.md](./SHIP.md#colors).
5. **It does nothing for the ship.** Lamps light and radios hum, but no item gives a bonus.
6. **Decorations don't collide. Furniture does.**
7. **It isn't an `Item`.** `Item` is for things you carry, such as tanks. A placed decoration can't be loose, even one that floats a little when gravity fails.
8. **It draws a state and never decides one.** The host will own what's on and where things are.
9. **It casts no shadow if it moves**, and nothing sets a resting mesh's transform every frame.
10. **An item that lights up has one small light at most**: no shadow, 1.5 m of reach, and no exterior layer in its cull mask. In an alarm it goes dark, whatever `on` says. Copy `clamp_lamp.gd`.

## Adding one to the game

Each item is three files. Nothing needs registering.

1. **The model's script**, `scripts/ship/cosmetics/<id>.gd`. It extends `CosmeticModel` and builds the item with `ShipKit` in `_ready()`. The origin is where the item touches its surface, and +Z faces the room. For a wall item that's the middle of its back, for a ceiling item the middle of its top, and for anything else the middle of its base. If the item reacts to gravity, being switched on or an alarm, override `show_state()`.
2. **Its scene**, `scenes/ship/cosmetics/<id>.tscn`: one `Node3D` with that script.
3. **Its definition**, `assets/cosmetics/<id>.tres`, a `CosmeticDef`. Copy `union_poster.tres` and change every field:

| Field | What goes in it |
| --- | --- |
| `id` | The file's name, such as `union_poster` |
| `name`, `note` | From the tables below |
| `surface` | "Goes on", in lower case: `wall`, `floor`, `ceiling`, `top`, `bedding` or `furniture` |
| `pool` | The table it's in: `Home`, `General`, `Depot`, `Rescue`, `Shipyard`, `Colony`, `Deep survey` or `Story trophy` |
| `size` | Width, height and depth in meters, at rest with gravity on. The model must fit inside |
| `floats`, `usable` | On if "Does" says **Zero-g** or **Used** |
| `model` | The scene |

An item that floats moves a child of its model in `_process()`, and turns `_process()` off once it's back at rest. Its own node stays where the item was placed. `pilot_mug.gd` shows how, and `_check_pilot_mug()` in `tools/cosmetics_test.gd` how to test it.

Then look at it beside a crewmate, and run the test:

```sh
godot --path . scenes/ship/cosmetic_preview.tscn  # arrows: change item, move closer; G gravity, O on, L alarm
tools/cosmetics_test.sh
```

## The items

### Home

Brought from home. You choose one of three when you first open your locker. No job needed.

| Item | Goes on | Color | Does | Notes | Ticket |
| --- | --- | --- | --- | --- | --- |
| ★ Patchwork quilt | Bedding | plum |  | Made by someone who worried about you being cold in space. |  |
| ★ Cactus in a food tin | Top | brick |  | The only crew member that never asks for air. |  |
| ★ Mug: "World's Okayest Pilot" | Top | bone | Zero-g | Lifts off the desk when gravity goes. | #100, built |
| Family photo | Wall | wood |  | Somebody's thumb is over the corner. |  |
| House key on a nail | Wall | steel | Zero-g | Fits nothing aboard. It swings to point at nothing in zero-g. |  |
| Travel clock | Top | brass | Used | Still set to a time zone light-years behind you. |  |
| Handheld game, cracked screen | Top | slate | Used | One level still works. It beeps. |  |
| Hand-knitted blanket | Bedding | teal |  | Slightly too short, whoever you are. |  |
| Shoebox of letters | Top | bone |  | Tied with string. Nobody asks. |  |

### General

Any finished job. The general pool. It also fills in once you own everything from a destination. Contracts call this `General` in `reward_pool`.

| Item | Goes on | Color | Does | Notes | Ticket |
| --- | --- | --- | --- | --- | --- |
| ★ Poster: "Hauling Is Honest Work" | Wall | brick |  | Old union print, folded in eight for years. | #99, built |
| ★ Wall shelf from a cargo pallet | Wall | wood |  | Holds other pieces. Take it down and they come along. |  |
| ★ Woven rug | Floor | teal |  | Hides one floor tile you'd rather not think about. |  |
| ★ Clamp lamp | Top | slate | Used | Light on, light off. Off by itself in an alarm. | #101, built |
| ★ Worn paperbacks | Top | navy |  | "Recycler Repair for Beginners", spine cracked at page nine. |  |
| ★ Jar of loose bolts | Top | steel | Zero-g | From something. The bolts spread out and float in zero-g. |  |
| ★ Corkboard | Wall | brass |  | Receipts, a crew list and one unpaid fine. |  |
| Newton's cradle | Top | steel | Used, Zero-g | Clicks until gravity goes, then gives up. |  |
| Cargo-strap hammock | Ceiling | olive |  | Nobody has ever got into it gracefully. |  |
| Radio with a coat-hanger aerial | Top | brick | Used | Three stations. Two are static. |  |
| Placard: days since last hull breach | Wall | bone |  | Counts your crew's real number. |  |
| String of warm bulbs | Ceiling | bone | Used | One bulb is always out. A different one each time. |  |
| Chess set, mid-game | Top | wood |  | Every piece is magnetic, and it's always your move. |  |
| Ship-shaped cookie tin | Top | navy |  | Contains sewing supplies. |  |
| ★ Strip of instant photos | Wall | bone |  | Four tries, no good ones. |  |
| Packing-foam pillow | Bedding | slate |  | Still says "this side up". |  |
| Coat hook made from a valve | Wall | brick |  | Holds one jacket that isn't yours. |  |
| Calendar from the wrong year | Wall | navy |  | The pictures were better that year. |  |
| ★ Stack of tin cups | Top | steel |  | They rattle whenever something hits the hull. |  |
| Folding stool | Furniture | olive |  | Rated for one person. Tested with three. |  |
| Armchair with a taped arm | Furniture | plum |  | Came out of a scrapped liner's first class. |  |
| Pallet-wood desk | Furniture | wood |  | Holds other pieces. One drawer sticks. |  |
| Bunk curtain | Bedding | plum | Used | Open or shut. The only door in the room. |  |
| Pull-up bar | Furniture | steel |  | Pointless in zero-g, which is when people use it. |  |
| Footlocker with stickers | Furniture | navy |  | Stickers from places you haven't been yet. |  |

### Depot

Fuel depots. Short runs. Cheap, cheerful things from the counter by the till. Contracts call this `Depot` in `reward_pool`.

| Item | Goes on | Color | Does | Notes | Ticket |
| --- | --- | --- | --- | --- | --- |
| Depot souvenir pins | Top | brass |  | One more pin for every depot you visit. |  |
| Free calendar, signed by the attendant | Wall | teal |  | "To my favorite late payers." |  |
| Commemorative fuel glass | Top | navy |  | Collect all four. You will only ever get this one. |  |
| Pump-nozzle bookend | Top | brick |  | Holds up books. Drips once a week. |  |
| Tray of vending-machine toys | Top | plum |  | Six identical astronauts. |  |
| Air freshener, unopened | Wall | leaf |  | Pine. The bag says do not open aboard ship. |  |
| Depot loyalty card, framed | Wall | slate |  | One stamp short of a free wash. |  |
| Snow globe of the depot | Top | brick | Zero-g | It never snowed there. The flakes hang still in zero-g. |  |
| "Open" sign, half lit | Wall | teal | Used | Reads "pen". The quiet cousin of the neon sign. |  |
| Doormat | Floor | olive |  | "Wipe your mag boots." |  |
| Instant noodle tower | Top | brick |  | Decorative. Do not eat the bottom one. |  |
| Drinking bird | Top | navy | Zero-g | Bobs all day. In zero-g it slowly turns over. |  |
| Coin-operated telescope head | Furniture | steel | Used | Takes a coin that no longer exists. |  |
| Attendant's stool cushion | Furniture | brick |  | Somebody sat here for thirty years. |  |

### Rescue

Distress beacons. From people you helped. Mostly thank-yous, made by hand from what they had. Contracts call this `Rescue` in `reward_pool`.

| Item | Goes on | Color | Does | Notes | Ticket |
| --- | --- | --- | --- | --- | --- |
| Thank-you note on a ration packet | Wall | bone |  | Three signatures and a paw print. |  |
| Rescued potted fern | Top | bone |  | Was their only one. They insisted. |  |
| Quilted emergency blanket | Bedding | steel |  | Crackles when you turn over. |  |
| Dead beacon | Top | brick | Used | The light still blinks. The radio part is gone. |  |
| Whittled ship | Top | wood |  | Carved while they waited. Your ship, from memory, nearly right. |  |
| Dented helmet | Top | bone |  | The dent is why it's a good story. |  |
| Kid's drawing of your crew | Wall | teal |  | You're the tall one. Everyone has seven fingers. |  |
| Last page of their log | Wall | slate |  | "A ship. An ugly one. Thank everything." |  |
| Tin-can wind chime | Ceiling | steel | Zero-g | Silent until the hull shakes. |  |
| Knotted-cable bracelet on a stand | Top | brass |  | One knot for each day adrift. |  |
| Song on a cassette | Top | plum | Used | Plays one song, badly recorded, sung by four people. |  |
| Playing cards, 51 | Top | brick |  | The missing one is taped to the box, torn. |  |
| Spare chair from their galley | Furniture | teal |  | "You'll need somewhere to put the next lot you rescue." |  |
| Jar of soup, never opened | Top | brick |  | A thank-you and a dare. |  |

### Shipyard

Shipyards. From the workshop floor: offcuts, samples and jokes between mechanics. Contracts call this `Shipyard` in `reward_pool`.

| Item | Goes on | Color | Does | Notes | Ticket |
| --- | --- | --- | --- | --- | --- |
| Paint-chip fan | Wall | teal |  | Every hull color, with rude names in pencil. |  |
| Model of the first Jerry-Rig | Top | slate |  | How it looked before anybody improved it. | #168, built |
| Bent wrench, mounted | Wall | steel |  | "It was like that." |  |
| Rejected nameplate | Wall | bone |  | Your ship's name with one letter wrong. |  |
| Blueprint of a much better ship | Wall | navy |  | Something to argue about on quiet trips. |  |
| Offcut wall panel | Wall | olive |  | Bare metal one side, somebody's old livery on the other. |  |
| Pilot seat from a racer | Furniture | navy |  | Leans back further than it should. |  |
| Workbench | Furniture | steel |  | Holds other pieces. The burn marks came with it. |  |
| Drawer unit from a tool chest | Furniture | brick |  | Labels say 8, 10, 12, 13, 13, 13. |  |
| Gear clock | Wall | steel | Used | Runs a little fast, like the yard's invoices. |  |
| Welder's mask | Wall | slate |  | Someone painted eyebrows on it. |  |
| Exercise bike, bolted down | Furniture | steel | Used | Powers nothing. You checked. |  |
| Lampshade from an exhaust ring | Top | brass | Used | Throws stripes on the wall. |  |
| Mechanic's radio, paint-spattered | Top | navy | Used | Only gets the channel the mechanics argue on. |  |
| Rubber floor mat, "Stand here" | Floor | slate |  | Unclear why. |  |

### Colony

Frontier colonies. Long hauls. Things grown, woven, baked or brewed a long way from anywhere. Contracts call this `Colony` in `reward_pool`.

| Item | Goes on | Color | Does | Notes | Ticket |
| --- | --- | --- | --- | --- | --- |
| Colony-loomed rug | Floor | brick |  | The pattern is a map of the first settlement. |  |
| Jar of the first harvest | Top | brass |  | Eleven beans. They're very proud. |  |
| Clay cup, slightly wrong | Top | brick |  | Made from soil nobody had made cups from before. |  |
| Settlement flag | Wall | olive |  | Designed by a committee. You can tell. |  |
| Seedling in a fuel-line pot | Top | steel |  | Grows one leaf for every contract you finish. |  |
| Bottle of home brew | Top | olive |  | The label has a date and an apology. |  |
| Brick from the first wall | Top | brick |  | Someone numbered it by hand: 1. |  |
| Child's kite | Ceiling | teal | Zero-g | Drifts to the end of its string in zero-g. |  |
| Woven bunk throw | Bedding | brick |  | Smells faintly of smoke and bread. |  |
| Guitar with a mended neck | Furniture | wood | Used | Strums one chord. It's nearly in tune. |  |
| Dried-flower bundle | Ceiling | brass |  | Species not yet named. |  |
| Hand-painted street sign | Wall | leaf |  | "Main Street". There is only one street. |  |
| Rocking chair | Furniture | wood |  | Rocks a little on its own after a hit. |  |
| Beekeeper's hat on a peg | Wall | bone |  | They have no bees yet. They're ready. |  |
| Village notice: "Meeting moved to Tuesday" | Wall | bone |  | They have eleven days in a week. |  |
| Carved door knocker | Wall | brass | Used | Your room has no door. Visitors use it anyway. |  |

### Deep survey

Deep surveys. The longest trips. Quiet, strange things that earn the best stories. Contracts call this `Deep survey` in `reward_pool`.

| Item | Goes on | Color | Does | Notes | Ticket |
| --- | --- | --- | --- | --- | --- |
| Meteorite on a stand | Top | slate |  | Cold to touch, whatever the room is like. |  |
| Core sample in a tube | Top | bone |  | Forty layers, one of which nobody can explain. |  |
| Star chart, hand-marked | Wall | navy |  | Inks in the routes your crew has flown. |  |
| Chunk of ice that won't melt | Top | teal |  | Survey team says it's fine. In writing. |  |
| Long-exposure print | Wall | navy |  | A nine-hour picture of nothing, and one line across it. |  |
| Orrery of a dead system | Ceiling | brass | Used, Zero-g | Turns slowly. Spreads wide in zero-g. |  |
| Fossil that looks like a spoon | Top | bone |  | Everyone agrees it can't be a spoon. |  |
| Survey drone, retired | Ceiling | bone | Used | Hangs from a hook. Its lens follows visitors. |  |
| Sand that settles in patterns | Top | brass | Zero-g | A new shape every time gravity comes back. |  |
| Recording of a pulsar | Top | slate | Used | Plays a steady tick. Oddly good to fall asleep to. |  |
| Expedition blanket | Bedding | navy |  | A name tag for someone who isn't on the crew list. |  |
| Folding map table | Furniture | olive |  | Holds other pieces. The map underneath ends at the edge. |  |
| Plaster cast of a footprint | Wall | slate |  | Probably the surveyor's own. |  |
| Glow-paint constellations | Ceiling | teal | Used | Not the ones you know. Show up only when the light is off. |  |
| Sealed sample box | Top | steel |  | "Do not open until results are back." They never came back. |  |

### Trophies

Trophies. Never random. The event earns it, and every crew member gets one. Contracts call this `Story trophy` in `reward_pool`.

| Item | Goes on | Color | Does | Notes | Ticket |
| --- | --- | --- | --- | --- | --- |
| Framed first paycheck | Wall | brass |  | For your first finished contract. After fuel, it's tiny. |  |
| Spent recycler cartridge | Wall | steel |  | For your first recycler failure. Bare metal, so nobody grabs it as a spare. |  |
| The customer's crate | Furniture | navy |  | For fitting the customer's part to your own ship. |  |
| Hull patch, signed | Wall | steel |  | For your first sealed breach. Everyone's name in marker. |  |
| Gravity-out photo | Wall | plum |  | For your first gravity failure. Your crew, mid-tumble. |  |
| Empty fuel gauge | Top | bone |  | For docking with almost nothing left in the tank. |  |
| Snapped grapple hook | Wall | slate |  | For a catch from the far end of the line. |  |
| "Do not wake" sign | Wall | plum |  | For blacking out and living to hear about it. |  |
| Manifest of everything delivered | Wall | bone |  | Adds a line for every contract you finish. |  |
| Lost-cargo form, in triplicate | Top | bone |  | For abandoning a crate and coming home anyway. |  |
| Dead thruster nozzle | Furniture | steel |  | For replacing the scrap thruster you started with. |  |
| Four hose clips on a ring | Top | brass |  | For the first trip with all four thrusters running. |  |
| Spent shell umbrella stand | Furniture | brass |  | For your first fight. Combat comes in M5. |  |
| Crew photo | Wall | teal |  | After a memorable job: who was there and what they wore. |  |

## In the older list, but not here

[Issue 15](https://github.com/Seth-Ab/LooseCrew/issues/15) has a first catalog of about 50 pieces. Most are in the tables above, some reworded. These aren't. Add a row for any you still want:

- **Wall:** band poster, pin-up of a ship, neon sign, old-Earth landscape print, zero-g team pennant
- **Top:** lava lamp, rubber duck, ship-systems manual, bottled tiny ship, plant cuttings in a tube
- **Bedding and bunk:** plush space slug, sleeping-bag liner, stack of comics
- **Ceiling:** glow-in-the-dark star stickers (close to "Glow-paint constellations")

## Still open

- **The name.** "Room items" is the working name. The page compares Keepsakes, Trinkets, Souvenirs and others.
- **Doors.** Two items joke that your room has no door: the bunk curtain and the carved door knocker. Reword them if crew rooms get doors.
- **Differences between copies.** The page tries out small random chips and stains. It isn't decided, so don't build it into an item yet.
