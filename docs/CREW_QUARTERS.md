# Crew quarters design

Status: proposal. Nothing here is built. Building it is M4 work in [PLAN.md](./PLAN.md), after the M3 playtest.

Your room is yours, and it fills up with what your crew has been through. Every finished contract sends each crew member a wrapped parcel holding one piece of decor they don't have. You unwrap it, and it lives in the locker in your room until you put it up. You decorate in first person, standing in the room, and only you can rearrange it. Decor never helps or hurts the ship, never gets lost, and never stops you from running to an alarm.

**Decided:** each member has their own room to decorate, and the locker already in it stores the pieces that aren't on show. [ROOM_ITEMS.md](./ROOM_ITEMS.md) lists every piece.

Numbers marked * are placeholders to tune in play.

## The loop

1. **Finish a contract.** At the payout, the host picks one piece for each member.
2. **Unwrap it.** The parcels are waiting in the cargo room, each marked with a crew member's name. Open yours there with everyone watching, or carry it up to your room.
3. **It goes in your locker.** The locker in your room holds everything you own that isn't on show.
4. **Put it up.** In your room, press B, pick a piece and place it where you look.
5. **Someone visits.** They can look, and switch your lamp on and off. They can't rearrange anything.

Step 5 is why the rest exists. If nobody visits anybody's room, the mechanic has failed however good the editor is.

## Your ideas, one by one

| Idea | Verdict | Why |
| --- | --- | --- |
| Only the owner can modify the room | **Keep, with one exception** | It makes the room yours, and it's one simple check for the host. The exception: anyone can straighten a piece that damage knocked crooked, because that only restores what the owner chose. |
| Ship damage can affect the room | **Change** | Damage can make a mess. It can't destroy or take a piece. Losing a reward to a random asteroid would teach players to leave their best things in the locker. |
| Customize safely between quests | **Keep, and make it a rule** | Nothing goes wrong while the ship is docked or between contracts. The plan doesn't promise this anywhere yet. |
| Customize during quests too | **Keep, with no lock** | Quiet stretches of a trip need something to do. The price is your attention, and your crewmates will tell you when you're needed. A new alarm drops you out of decorating once. |
| Random items from loot boxes and chests | **Change** | Keep the surprise and the opening. Drop rarity tiers, duplicates and odds. See below. |
| Different stores on different planets | **Keep, later** | Shops need personal money, which [IDEA.md](./IDEA.md) puts later. Until then, *where you delivered to* decides what the parcel can hold, so places already feel different. |
| Extremely customizable | **Keep, but define it** | It means free placement, turning, stacking and colors. It doesn't mean scaling, building walls or uploading pictures. |
| A room editor screen | **Change** | Decorate in first person, with a small panel for picking pieces. No separate editor view. |
| Where unused items are kept | **Answer: the locker in your room** | Every room already has one. It's unlimited, and only you can open it. |

## Getting pieces

### Parcels instead of loot boxes

A loot box works by making most results disappointing so that a few feel special. That needs hundreds of openings. This game has two or three friends finishing contracts of 10–15 minutes, and a [first catalog](https://github.com/Seth-Ab/LooseCrew/issues/15) of 50 pieces. One duplicate in that setting is a wasted evening's reward.

So each parcel follows these rules:

- **One piece per member for each finished contract**, and two* for a multi-leg one. Everyone gets the same number.
- **Never one you already own.** The host also avoids giving two members the same piece at one payout, and prefers pieces nobody aboard has. That's how rooms grow apart.
- **The destination decides the pool.** A depot sends depot things, a frontier colony sends colony things. If you own that whole pool, the host draws from the general one.
- **Any finish counts**, including reduced pay. Abandoning a contract pays nothing. Decor should never be the reason a crew takes a risk.
- **No rarity** (decided for now). A piece is special because of the job it came from, not a color on its box.
- **No real money, ever.**

**Trophies aren't random.** Some events earn a set piece for *every* member: the first paycheck, the first recycler failure you survive, the customer's crate you kept. Giving a trophy only to whoever did the repair would make crewmates race each other for it.

**One thing from home.** The first time you open your locker, you choose one of three* pieces. It teaches placing before the first payout, and the bare wall marked "Your stuff here" has something to go on it.

### The opening

The excitement comes from doing it by hand, next to your friends:

- A parcel is a real item, like a tank. You can carry it, throw it, pass it, and lose hold of it in zero-g.
- Its label shows whose it is. Crewmates can bring you yours, but only you can open it.
- Hold RMB with it in hand for about 1.5 s*. The tape tears, the lid pops off and the piece rises out where everyone nearby can see it. In zero-g the wrapping drifts away.

**The parcel is only the wrapping.** The piece is saved to your locker, still wrapped, the moment the contract pays. If you never pick up the parcel, or you leave the game, it's waiting in your locker and opens from there. Nothing can be lost or taken by losing the box.

### Shops and gifts, later

- **Shops** come with personal money. The crew doesn't walk around on planets, so a shop is a stock list on a screen aboard while docked, and each place sells different things. Shops fix what parcels can't: getting the exact piece you want. Shared crew funds never buy decor, because then a rug competes with a fuel tank and someone has to say no.
- **Gifts** let you wrap a piece at your locker for a named crewmate. It leaves your locker and becomes a parcel for them. That's also the answer to "I got something I don't want". Each piece you own is a single copy, so a gift really is given away.

## Keeping pieces: your locker

**Every piece you own is either on show in your room or in your locker.** There's no third place, no size limit, and nothing to manage.

The room's locker is already built. Press E on it to see everything inside, with new and wrapped pieces first. While you decorate, the same list opens anywhere in your room.

The screen that changes your character is already called the crew locker, so two different things would share a name. Call this one **Stash** on screen, and leave "crew locker" for clothes.

| Alternative | Why not |
| --- | --- |
| Real boxes in the cargo room | Funny for a day. Then 40 loose objects drift through the room where the crew looks for a tank, and the host simulates all of them. |
| A limited number of locker slots | It makes a reward into a chore: finish a job, then choose what to throw away. |
| A menu you can open anywhere | It's easier, but the room stops mattering. Going to your own locker is the point of having one. |
| Sell or recycle what you don't want | It needs money first. Without duplicates there's little to sell, and gifts do the same job with a friend in it. |

## Decorating

### In first person

Press B in your own room, or use the locker. You keep walking, looking and talking as usual. The piece you're moving appears where you look, drawn as a see-through copy that turns solid when it fits.

A separate editor with a camera above the room would be more precise. I rejected it for four reasons:

- **You'd stop being aboard.** You couldn't see the red lights, or a friend at the door.
- **You'd design for a view nobody has.** Everyone sees the room from eye height, or upside down.
- **The room is small.** It's about 5.2 × 5 m, so every surface is a step or two away. Decorating reaches 3 m*, further than a hand (1.8 m).
- **It costs more.** The ship's lights switch by where the main camera is, so a second camera needs its own lighting answer.

If the playtest shows that placing things is fiddly, add stronger snapping before adding a second view.

### Controls

| Key | While decorating |
| --- | --- |
| B | Start or stop |
| Tab | Open the stash and pick a piece |
| E | Lift the piece you're looking at. Put it down |
| Mouse wheel | Turn it by 15°*. With Shift, by 1° |
| R | Next color |
| Alt (hold) | Place freely. Without it, pieces line up with edges, centers and their neighbors |
| RMB | Cancel: the piece goes back where it was |
| G | Put it away in the stash |
| Z | Undo, for this visit |

- **E, not a click, places things.** LMB is grip everywhere in the game. Keeping it that way means you can hold a wall in zero-g with LMB and hang a picture with E, so decorating works with gravity off at no extra cost. E already means pick up and insert, and G already means let go.
- B, R, Z, Tab, Alt and the wheel have no other use in the game today.
- **Opening the stash panel must keep your grip.** Today a screen that takes the mouse, like the crew locker, also lets go of whatever you hold on to. In zero-g that would leave you drifting while you browse.
- Your hands must be empty. If you hold something, the HUD says so.
- **A new alarm ends decorating once.** The panel closes and the piece you were moving returns to its place. Press B to carry on if you dare. Blacking out or leaving the room ends it too.

### What "extremely customizable" means

| You can | You can't | Because |
| --- | --- | --- |
| Put a piece anywhere on a surface that suits it, at any angle | Float it in the air, or tip it off its surface | Everything aboard is held down by something |
| Stand pieces on shelves and desks, and move the shelf with everything on it | Stack deeper than that* | One level covers a real shelf and keeps the checks simple |
| Pick each piece's main color from the ship's salvage colors | Pick any color | Six colors mean something aboard: yellow is a grip, orange a way through, and so on. See [SHIP.md](./SHIP.md#colors) |
| Change the bedding, and later the wall panels' color | Move walls, the bunk or the locker | All three rooms are alike on purpose, so nobody gets a worse one |
| Later: hang a photo of your crew, or a sign you wrote | Upload pictures | It needs file transfer and moderation, and would break the look |

Five kinds of surface cover everything: **wall**, **floor**, **ceiling**, **top** (any shelf, desk or locker top, and the bunk) and **bedding** (one set per bunk).

**Limits per room:** 30 pieces*, of which 5 pieces of furniture* and 3 that glow*. Only one glowing piece casts real light. The rest just look lit, because room lights were recently cut back for speed. The stash has no limit.

**Always kept clear:** the doorway, a path 1 m wide from the door to the bunk and the locker, and any rails.

**Two rules for making pieces:**

- **Decor doesn't collide. Furniture does.** This is the ship's rule already. Rugs, pictures, mugs and wall shelves are decor. Anything you'd bump into, such as a desk or an armchair, is furniture and needs a collision box, so it comes in the second version.
- **Nothing may look useful in an emergency.** No air-blue bottles or cartridge-green tubes. The mounted spent cartridge from the first catalog must be plain bare metal on a plaque, or someone will run off with it during a real failure.

## Who can do what

| | Owner | Crewmates |
| --- | --- | --- |
| Come in and look | Yes | Yes. Rooms have no doors, and a repair may need to happen inside |
| Use a piece: lamp, radio, curtain | Yes | Yes |
| Straighten a knocked piece | Yes | Yes |
| Place, move, recolor or put away | Yes | No |
| Open the stash | Yes | No |
| Carry someone's parcel | Yes | Yes |
| Open a parcel | Only their own | Only their own |

**Rejected: letting friends rearrange your room as a prank.** It's funny in a game you play for one evening. A save here lasts many evenings with the same people, and a room someone else keeps changing stops being yours. If playtesters ask for it, add an "Open house" switch the owner can turn on.

If a member is away, the crew can't resume the save anyway, so nobody's room is ever unattended for long. A member who drops out mid-session keeps their room exactly as it was.

## What happens to a room when things go wrong

| Event | What happens | What it never does |
| --- | --- | --- |
| Quiet trip | Decorate as you like | |
| Alarm | Decor lights go out with the room lights, so the red reads clearly | Lock you out of your room |
| Gravity fails | Placed pieces stay put. A few float where they are for fun: the mug lifts off the desk, the mobile spreads out | Fill the room with loose objects |
| Impact | Things rattle | Move anything |
| Breach in a crew room | Pieces near the hole are knocked crooked or over. Any piece covering the hole goes to the owner's stash, so the damage is easy to see and patch | Destroy a piece, or make the repair wait for the owner |

- **Straightening** is one press of E per piece, by anyone, or "Straighten all" at the owner's locker.
- **The patch stays on the wall** after a repair. The room gets a scar with a story, and the owner can hang something over it.

IDEA.md says unsecured objects drift when gravity fails. Placed decor counts as secured. Making it drift would mean a lot of physics objects to keep in step over the network, and tidying up after every gravity failure would stop people decorating.

## Network and saving

This follows the rules the ship already uses: the host decides, and changes go out as reliable RPCs.

- **Placed decor isn't an `Item`.** An `Item` is loose, held, secured or worn, and the host simulates it. A piece of decor is one entry in a room's list, and it can't be loose. It has no state band or label. Parcels *are* `Item`s, with their owner's name in `detail()`.
- **Requests go to the host:** place, put away, use, straighten, unwrap. You see your own change at once, and it's confirmed or undone, like picking up an item. Crewmates see a piece move when you put it down.
- **For a placement, the host checks** that it's your room, you own the piece, the surface suits it, it fits inside the edges, it doesn't overlap, the clear areas stay clear and the limits hold.
- **After a change, the host sends that whole room to everyone.** A room is at most 30 short entries, so this is simpler than sending differences and can't drift out of step. A peer that connects gets all the rooms.
- **The host rolls the parcels**, and saves the pieces before any box appears.
- **A loaded room is checked like a loaded look.** Anything invalid goes to the stash. A piece this version of the game doesn't know stays in the save, unseen.
- **Knocked** is a flag on the entry. The host picks which pieces, and each peer draws them crooked.

The save keeps this for each crew member. It must be keyed to the member and not to their network id, which changes every session. How to recognize a member is already an open question in PLAN.md.

```text
room      which of the three rooms is theirs
owned     every piece they have, and whether it's still wrapped
placed    for each piece on show:
            what it is on (a wall, the floor, the bunk, or another piece)
            position on that surface, angle, color
            switched on or off, knocked or not
```

Whatever is in `owned` and not in `placed` is in the stash, so the two can never disagree.

Pieces belong to one save, as IDEA.md says. A new crew starts with bare rooms.

## Building it

### M3: leave room for it

M3 already gives each member a room and saves the game. Add an empty `owned` and `placed` list per member to the save, and nothing else.

### M4, first version: is it fun to fill a room?

- About 12 pieces: wall pieces, rugs, bedding, small things for tops, one lamp, and a wall shelf to stand things on. No furniture.
- One piece per member per contract, no duplicates, unwrapped at the locker with a short animation. One thing from home.
- The stash, and first-person decorating with snapping, turning, colors and undo.
- Owner-only changes, checked by the host. Crewmates can use the lamp.
- Works in zero-g. Late joiners see every room. Saved with the ship.

**Playtest questions:** Do people decorate without being told to? Do they visit each other's rooms? Can they place something where they meant to on the first try? Does anyone miss an alarm because of it?

**If nobody decorates unprompted, stop here** and find out why before building more.

### M4, second version: make it an event

In this order:

1. Parcels you carry and open together in the cargo room.
2. Pools by destination, and trophies.
3. Knocked pieces and lasting patches, once hull breaches exist.
4. Furniture with collision: desk, chair, armchair, footlocker.
5. Gifts.

### Later

- Personal money and shops at each stop.
- **Crew photos.** At the end of a memorable contract, the game saves who was there, what they wore and how they stood, and draws that as a framed picture. It's a few lines of data, not an image file. I think this is the strongest idea on this list, because it's the only decor another crew could never have.
- **Small random differences, so no two copies are the same** (an idea, not decided). Two crewmates with the same mug would have slightly different ones: a shade lighter or darker, a chip, a faded corner, a crooked label. The host rolls one number when it picks the piece, the save keeps it with the piece, and every peer draws the same differences from it. Two limits: no version is better or scarcer than another, or it becomes rarity again, and shades stay clear of the six colors that mean something. The owner's color choice still works, with the small shift on top.
- Wall panel colors, chosen from the salvage colors.
- A sign with your own words, and the mirror from [CHARACTER.md](./CHARACTER.md#character-screen).
- Shared rooms: the same tools on the observation deck and in the crew-deck common space, where anyone can change things.

## Ideas I rejected

| Idea | Why not |
| --- | --- |
| Decor that gives bonuses, such as a bed that refills air | Everyone would build the same best room |
| Rarity tiers | They rank crewmates' rooms, and they need far more openings than a crew will ever do |
| Choosing one of three pieces every time | It kills the surprise, and the group waits while each person decides. It's right for the one thing from home, where nobody is waiting |
| Decorating only while docked | It takes away the best thing to do on a quiet trip |
| Damage that destroys decor, with insurance or repairs | It's a second chore on top of the real repair |
| Growing or reshaping rooms | The layout is settled, and equal rooms are a promise |

## Decisions for you

| Question | Proposal |
| --- | --- |
| Is "no rarity and no duplicates" right for the parcels? | **Decided:** no rarity for now. No duplicates stays as proposed. |
| Can damage ever destroy a piece? | No. It can only make a mess and leave a patch. |
| Is the ship always safe while docked and between contracts? | Yes. It affects the whole game, not only rooms. |
| Do rooms start with a desk and shelf, or do you earn them? | Earn them. Rooms start with the bunk and locker they have now. |
| What's the tone of the pieces? | Worn, muted and dry: salvage, souvenirs and work jokes. That fits the ship, but it means cutting or toning down the plush slug, rubber duck, lava lamp and neon sign in the first catalog. |
| Who gets which room? | Each member picks in the lobby, and the Captain settles a tie. All three are nearly the same size (Crew 2 is 0.5 m longer). |
| Can you change your wall panels' color? | Yes, later, from the salvage colors. It loosens SHIP.md's "one donor color per room". |

## What this contradicts

None of these files or issues has been changed. These are the edits I'd make if you agree.

| Where | What it says now | Change |
| --- | --- | --- |
| IDEA.md, "The ship and its rooms" | The crew can move and place items within each room | Add that only the owner can in a crew room |
| IDEA.md, "Crew and their rooms" | Members *unlock* cosmetics | Members *receive* pieces, one copy each, which makes gifts possible. Add parcels and the stash |
| IDEA.md, "Life aboard the ship" | Unsecured objects drift when gravity fails | Add that placed decor counts as secured |
| IDEA.md, "Saves" | Saves unlocked cosmetics and where items are placed | Add each piece's color and state, and unopened parcels |
| PLAN.md, M3 | Nothing about decor | Add the empty per-member lists to the save item |
| PLAN.md, M4 | Two checkboxes: cosmetic unlocks, and placing room items | Split crew room decor into the two versions above, separate from placing call boxes. Add the playtest questions |
| PLAN.md, M4 incidents | Doesn't say when incidents can happen | Only during a trip, if you agree |
| SHIP.md, "Crew rooms" | Bunk and locker, nothing else, on purpose | No change. This design agrees with it, and #14 doesn't |
| [Issue 14](https://github.com/Seth-Ab/LooseCrew/issues/14) | Rooms are empty boxes. Add a bunk, desk, chair, shelf and locker as fixed furniture | Out of date: #36 built the bunk and locker. Cut it down to the placement surfaces and rails. Desk, chair and shelf become pieces you place. Merge the `desk`, `shelf` and `bed` kinds into `top`, and add `bedding` |
| [Issue 15](https://github.com/Seth-Ab/LooseCrew/issues/15) | Every piece has a rarity tier | Replace the tier with where it comes from: home, general, a destination or a trophy. Add color choices. Mark which pieces are furniture. Recolor the spent cartridge. Review the tone |
| [Issue 16](https://github.com/Seth-Ab/LooseCrew/issues/16) | LMB places, in 90° steps. Colors, shelves with things on them, the stash and alarms aren't covered | E places, in 15° steps with free placement. Add the missing parts. Its ownership, host checks and floating pieces stay as written |
| [Issue 48](https://github.com/Seth-Ab/LooseCrew/issues/48) | A fixed set of decor in fixed colors for each room | Its pieces join the catalog, and its colors become color choices. The preset for the fitted-out look still works. The observation deck part stands |
