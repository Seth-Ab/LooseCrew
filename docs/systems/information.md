# Information

> Part of [the ship's systems](../SYSTEMS.md), a **brainstorm, not a design**. Everything here is an idea unless it says built, looks only or planned, and every number marked \* is a placeholder. [How to read it](../SYSTEMS.md#how-to-read-it).

Who knows what, and how they tell the others. In stage 5 this is what makes a repair a job for two: one reads, one does.

**On this page:** [Maintenance terminals](#maintenance-terminals) · [Patch panel](#patch-panel) · [Line frame](#line-frame) · [Call boxes and the bridge's call desk](#call-boxes-and-the-bridges-call-desk) · [Camera screens](#camera-screens)

## Maintenance terminals

**State:** looks only; planned in stage 5C · **Where:** Ten, on both decks · **Ticket or plan:** PLAN 5C

**1. What it's for.** They say what broke nearby and what it needs. The console names the room, the terminal the cause. Without them the crew still has eyes, ears and noses, which must always be enough.

**2. Where it is, and what it needs and feeds.** Suit room, fore, port, starboard and aft passages, two in the engine room, the bridge, the landing and the crew deck's aft gallery. They need [the breakers](gravity-and-power.md#breaker-rooms), [a line](#line-frame) for each, and get better with [the server room](new-systems.md#server-room).

**3. Today.** Looks only: ten of the same model from [`v2_fittings.gd`](../../scripts/ship/v2/v2_fittings.gd), with bars on the screen, a shutter over the keys and a note that says the keys jam. Two already have names in the docs: AIRLOCK LOG and ENGINE LOG.

**4. Using it.** **Idea:** walk up and it wakes. Three pages, changed with one big knob: **NOW** (what's wrong in this part of the ship), **NEEDS** (part, tool, store) and **LOG** (what happened, with times). No typing. One person reads, everybody can look.

**5. Upkeep.** Screens burn in, so an old fault stays as a ghost under the new one\*. The small job is to thump it, or to turn the knob now and then.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Shutter jammed, over the keys | It says KEYS LOCKED and means it | Read it, but only the page it's on | New spring (Parts), driver (Tools) |
| Line dead, further along | It shows the last thing it knew, with an old time in the corner | Read the next terminal along the loop | New cord or cable (Cables), tester (Cables) |
| Tube dying, in the case | It shrinks to a line when the lift runs | Read fast | New tube (Cables), driver (Tools) |
| Clock wrong, inside | Its times are ahead of everyone else's | Compare it with SHIP TIME on the landing | Set it: driver (Tools), new cell (Cables) |
| Wrong room wired to it, in the cable store | It reports a flood in the pantry, and the pantry is dry | Walk and look | Put the cord right: tester (Cables). See [the line frame](#line-frame) |

**9. The game: Who went first.** Five things failed inside one minute, and only the first one matters. Each terminal has its own part of the log, and the clocks don't agree. Find one event that two logs share (everyone felt the knock), line the clocks up by it, and read what came just before everything else. **Hard because** the loudest fault is never the first one. **Done well,** you fix one thing and four alarms go out. **Done badly,** you fix the loud one, and in a minute it's back.

**10. Alone and with two.** Alone, write the times on your arm: the HUD could keep the last line you read. With two, one stands at each terminal, reads the times aloud, and you do it by voice across the hold.

**11. Without gravity, and in an alarm.** Without gravity you read upside down, and the screen doesn't care. In an alarm they glow amber in the red, so each one is also a lamp to steer by.

**12. Upgrades.** **Printed slip** (idea): 100 cr\* a terminal, tears off a strip with the part and the store, so nobody forgets on the way. **Cause, not only symptoms** comes from [the server room](new-systems.md#server-room) and its Diagnosis module. **Handheld** (idea): 600 cr\* at the yard, one terminal the size of a book, plugs in anywhere, and gets left everywhere.

## Patch panel

**State:** looks only · **Where:** Comms room, fore wall · **Ticket or plan:** none for the panel; what it switches is PLAN M4

**1. What it's for.** It decides **who hears whom**. A voice only carries as far as you'd hear it (planned, [#160](https://github.com/Seth-Ab/LooseCrew/issues/160)), and this ship is 50 m long. The panel is where [the bridge's calls](#call-boxes-and-the-bridges-call-desk), [the radio](new-systems.md#the-radio) and later the walkie-talkies meet, and where one gets joined to another. Without it people shout, or run, which works and always will.

**2. Where it is, and what it needs and feeds.** In the comms room, off the suit room, on the wall to the left as you come in. It needs [the bow bank](gravity-and-power.md#breaker-rooms). It feeds every [call box](#call-boxes-and-the-bridges-call-desk) and [the radio](new-systems.md#the-radio) beside it. **The cable store has a second board with the same name.** That one is for machines and not for voices, and here it's called [the line frame](#line-frame), so that "go to the patch panel" means one place.

**3. Today.** Looks only: `_patch_board()` in [`comms_room.gd`](../../scripts/ship/v2/comms_room.gd). **It looks like a jumble because it is one:** 40 sockets in 8 rows with no names, and 11 cords in 5 colors that join them at random, cross each other and hang over the sockets below. Nobody can read it, because there's nothing to read. The proposal is to draw it again so that it says what it does before anyone touches it:

```text
            PATCH PANEL
  +-----------------------------------+
  | CREW DECK     [BRIDGE]            |
  |                [MESS]             |     [ROOM] = a name, a lamp over it
  |  [CABINS P]  [LANDING] [CABINS S] |              and one socket under it
  |             [LOOKOUT]             |
  |-----------------------------------|
  | MAIN DECK      [SUITS]            |     The rooms are where they are
  |              [WORKSHOP]           |     on the ship, with the bow on top
  |  [GUN P]       [HOLD]    [GUN S]  |
  |               [ENGINE]            |
  |-----------------------------------|
  |  [RADIO]  [CH. A]  [ALL]  [MUSIC] |     What isn't a room
  |   (1)(1)   (2)(2)   (3)(3)        |     Cords, two plugs each, parked
  +-----------------------------------+
```

- **It's a map of the ship.** Twelve rooms, three across, two decks. You find the hold where the hold is, and you don't read a list.
- **An empty board is a tidy board, and it works.** With no cord in it, everything does the usual thing. **A cord is always something somebody did,** so three cords at most say at a glance what's unusual today.
- **Cords live on reels** in the foot of the panel and pull themselves straight, so none hangs in a loop. Each has a number and a shape on both plugs (one ring, two rings, three), besides its color.
- **Lamps say the rest:** dark is no box there, dim is a box that's quiet, bright is someone talking now, blinking is someone calling.
- **Nothing hangs over a name.** Cords run down the gaps between the columns.

**4. Using it.** **Idea.** Tap E on a parked plug to take it, tap E on a socket to put it in, and the same for the other end. The two are now one room for the ear, until someone pulls a plug. **Things a crew can do with that:**

- **HOLD to CABINS S,** next to where [the crane's](cargo-and-hull.md#hold-crane) panel would hang: whoever works the crane hears whoever has the hook, with both hands free.
- **ENGINE to BRIDGE** for a launch, or a whole trip with a nervous engine.
- **GUN P to GUN S,** so that the gunners sort it out between themselves.
- **RADIO to MESS:** everyone hears what the client really thinks.
- **MUSIC to ALL.** Once.

**The bridge never needs the panel for an ordinary call.** It has keys of its own. The panel is for what stays joined, and for whoever likes being the operator. **How it's joined is saved** with the ship.

**5. Upkeep.** Plugs creep out with every knock, and lamps die\*. The small job is to run a thumb along the sockets, press what gives, and ask one room for a hello.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Plug shaken half out, on the panel | Its lamp flickers, and the voice cuts out whenever the ship shudders | Push it in | New plug (Cables), snips (Tools) |
| Room's amplifier burnt, behind the hatch on the aft wall | One lamp is black while its neighbors are dim, and it smells of hot dust | Join that room to its neighbor: one of the two boxes speaks for both | New module (Cables), driver (Tools) |
| Hum on every line, at the antenna feed | All rooms buzz, and louder while the lift runs | Pull the radio's plug. The hum goes with it | New ground strap (Cables), wrench (Tools) |
| Damp socket, bottom row | Two rooms hear each other, and there's no cord between them | Dry it with a sleeve | Contact brush (Tools), new socket (Cables) |
| No power, at the bow bank | The whole panel is dark, and so is the scope beside it | Shout, run, or use walkie-talkies: those have batteries | Breaker (Cables), driver (Tools). See [breakers](gravity-and-power.md#breaker-rooms) |

**9. The game: Hold, please.** Three lamps blink at once. The engine room wants the bridge, the hold wants whoever is at the crane, and cabin 3 only wants to know what's for lunch. Tap a lamp to hear who they're asking for, then join the two, before they give up and walk. You have fewer cords than callers, so listen for who's finished and take theirs back. **Hard because** everyone talks at once, and pulling the wrong cord cuts off a friend in the middle of "don't touch the". **Done well,** a big crew works like one animal, and the calls you joined stay clear of static for the rest of the leg\*. **Done badly,** the gunner is talking to the goat.

**10. Alone and with two.** Alone there's nobody to join, so the panel asks nothing of you, and all that's left of it is the radio on the loudspeaker in the room you're in. With two, one cord does it: bridge to wherever the other one is. It gets good at four and more, which is when a ship this size needs it. **No job ever needs an operator.**

**11. Without gravity, and in an alarm.** Without gravity a plug in your hand pulls you in as the cord winds up, so hold the rail by the door. In an alarm the panel sets itself aside: the bridge's ALL key goes through whatever is plugged in, and comes back to your cords when it's over. **It can't hide danger:** the red lights and the console's alarm are on a wire of their own.

**12. Upgrades.** The first, third and fourth are the steps that [IDEA.md](../IDEA.md#communications) and PLAN M4 have already set, in their order. The rest are ideas. The panel is where you see how far the crew has come: covers come off, and more of it lights up.

| Level | What the crew gets | What changes on the panel | Status |
| --- | --- | --- | --- |
| **0. Day one** | Voices, as far as they carry | Sockets under covers, lamps dark. Only the scope moves | Voice is in review ([#160](https://github.com/Seth-Ab/LooseCrew/issues/160)) |
| **1. Call boxes** | The bridge calls a room. The room only listens | A cover comes off for each box that's hung, and its lamp glows | Planned, M4 |
| **2. Outside line** | [The radio](new-systems.md#the-radio): first you hear, later you answer | RADIO opens | Idea |
| **3. Two-way** | Rooms answer, and call the bridge | Lamps blink. **The first cord,** 150 cr\*, since only now can two rooms be joined | Planned, M4; the cord is an idea |
| **4. Walkie-talkies** | One channel, one person at a time, anywhere aboard | CH. A opens: join it to a box, and the box hears the channel | Planned, M4 |
| **5. More channels** | A second and third channel | CH. B and C, and the second and third cord\* | Planned for later |

**Small ones, any time** (ideas): **splitter,** 80 cr\*, one plug into three rooms. **Recorder,** 120 cr\*, keeps the last call, so nobody has to say it again. **Better lamps,** 60 cr\*, the room's name glows as well. **Operator's headset,** 100 cr\*, it already hangs there: whoever wears it hears any lamp they look at.

**13. Building it.** In this order, so each step is worth having by itself:

1. **Draw the panel again,** as above, and the line frame with it. Only looks, needs nothing, and can be done now.
2. **One call, one way:** the bridge's keys and one kind of box. It needs voice chat to be in the game first ([#160](https://github.com/Seth-Ab/LooseCrew/issues/160)). There the host already decides who hears whom by distance. A call gives a voice a second place to come from: the host also sends it to whoever is near the box, and they hear it from there.
3. **Two-way, and cords.** What's joined to what is a short list the host owns and sends to everyone, also to a late joiner.
4. **The radio,** which can start as text and a lamp, without any voices.
5. **Walkie-talkies.** The host says who has the channel.

## Line frame

**State:** looks only · **Where:** Cable store, on the outer wall · **Ticket or plan:** [#229](https://github.com/Seth-Ab/LooseCrew/issues/229)

**1. What it's for.** Breakers decide what has **power**, and [the patch panel](#patch-panel) who hears whom. The frame decides which **machine** talks to which: what a terminal shows, which button works which door, and where alarms ring. Without it every wire goes where the yard put it, and one broken cable is the end of that machine's voice.

**2. Where it is, and what it needs and feeds.** In [the cable store](guns-tools-and-living.md#the-seven-stores), off the aft passage, over the big drums. Its sign says PATCH BAY today, the same as in the comms room. It should say LINE FRAME. It's fed by [the port bank](gravity-and-power.md#breaker-rooms), and it feeds [the console](bridge.md#bridge-console), [the terminals](#maintenance-terminals), [switches](gravity-and-power.md#gravity-switches), [doors](cargo-and-hull.md#doors) and [cameras](#camera-screens). [The computer room](new-systems.md#server-room) hangs on it too.

**3. Today.** Looks only: [`store_cables.gd`](../../scripts/ship/v2/store_cables.gd) has rows of brass jacks with colored cords and small lamps, a continuity tester on the ledge, drums of cable and a lantern. The tester is already where this idea needs it. **Its cords cross at random too,** and its sockets have no names. If it's drawn again with [the patch panel](#patch-panel), it wants the plain version: sources on the left, places on the right, and straight cords between them. The tangle is for when something has gone wrong.

**4. Using it.** **Idea.** Left side: 16 numbered **sources** (sensors, buttons, cameras). Right side: 16 numbered **places** (screens, doors, lamps, horns). Ten cords. Six things aboard always want one, so there are **four spare cords, never enough**. Hold E on a plug to pull it, walk it to another socket. What it does is instant and physical. **Things a crew can do with that:** show the engine room on the mess hall's screen. Put the gravity button in cabin 2. Hang the alarm on the jukebox. Ring the washroom when the soup is done. Lend the suit room's dead-quiet line to the recycler, whose own cable is chewed. **A crew's own wiring stays in the save,** with a paper card where they write what's what. After ten jobs no two ships work alike, and a guest is lost, which is right.

**5. Upkeep.** Plugs creep out with every knock, a hair at a time, and sockets oxidize\*. The small job is to press the flat of your hand over a whole row and hear which one clicks. A plug that clicked was next.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Plug shaken half out, in a row | Its lamp flickers in time with the engines, and the thing at the far end stutters | Push it in | New plug, tighter (Cables), snips (Tools) |
| Two cords crossed after someone's hurry, on the panel | Two things are wrong at once, and each does what the other should. It's always a pair | Swap the two **results**: use the wrong button for the right door | Trace and swap: tester (Cables), no part |
| Line burnt, between here and there | Its lamp is black, not dark, and there's a brown smell in one passage | Lend it another line | Run a new cable from the drum (Cables), snips (Tools) |
| Noisy line, near a motor | Snow on the screen, only while the lift or the crane runs | Use it when nothing's running | Shielded cable (Cables), clips (Parts), snips (Tools) |
| Chewed cable, further along | The lamp comes and goes, never in time with anything, and there are crumbs. See [pests](new-systems.md#ships-pests) | Lend it a line, set a trap | Splice it where it's chewed: wire (Cables), soldering iron (Tools) |
| Damp socket, in the bottom row | It answers for its neighbor too: press one, get both | Dry it with a breath and a sleeve | Contact brush (Tools), new socket (Cables) |

**9. The game: The tangle.** Ten cords hang in a knot, and you need the other end of the red one. Take hold and **tug**: everything it touches moves, but its own end jumps a beat before the others. Tug again somewhere lower. Follow it with your eyes through the loops, pull a loop aside, and lose it. **Hard because** there are three reds. **Done well,** you unplug the right one and nobody aboard notices. **Done badly,** the lights in the mess go purple and a door opens. **The second game is the pattern:** a new module wants a row patched in a shape, and the shape shows only on the terminal at the far end. **The third is the long line:** when a cable is dead and none can be lent, you clip a drum to your belt and **walk a new one** through the ship, over the rails, past every doorway, to the machine. It's the fuel hose's trick over forty meters. It stays there, taped to the floor, and people learn to step over it. Whoever puts it behind the panels later is a hero.

**10. Alone and with two.** Alone, tug and watch, and use the tester: clip it on one end and it chirps when you touch the other. With two it's a game about talking. One is at a terminal: "I've got a fish. Now it's a seven. Now it's the pantry." The other one plugs. And one rule for fun: the person at the panel can't see what they did. Only the ship can.

**11. Without gravity, and in an alarm.** Without gravity the tangle opens like a flower, so tracing is easier and plugging pushes you off the wall. In an alarm the panel is the quickest fix aboard for anything that has gone silent: you can't repair the machine from here, but you can hear it again. **It can't hide danger:** the red lights and the console's alarm are on their own wire, and no cord takes them away. It can only make them ring somewhere extra.

**12. Upgrades.** **Colored cords** (idea): 60 cr\* at the depot, ten different ones, and the tangle is half as hard. **More sockets** (idea): 400 cr\* at the yard, a second bay with 8 more and two cords. **Tester lamp** (idea): 150 cr\*, lights the socket at the other end. **Splitter** (idea): from a wreck, one source to three places. **The operator's chair** (idea): a stool on a rail. Whoever sits there runs the ship, and knows it.

## Call boxes and the bridge's call desk

**State:** planned; looks only on the first ship · **Where:** Bridge, the fore desk to port, and rooms the crew picks · **Ticket or plan:** PLAN M4, [#160](https://github.com/Seth-Ab/LooseCrew/issues/160)

**1. What it's for.** The bridge talks to a room. Then rooms talk back. With a voice that only carries as far as you'd hear it, a box is worth a great deal.

**2. Where it is, and what it needs and feeds.** The bridge has four crew desks. One is the contract terminal and one the maintenance terminal, and the other two do nothing yet. The proposal: **the fore one to port becomes the call desk.** The boxes go wherever the crew hangs them. Every box needs [the patch panel](#patch-panel), and with it the bow bank.

**3. Today.** The desk is there as looks, with two screens and a slope full of switches ([`bridge_deck.gd`](../../scripts/ship/v2/bridge_deck.gd)). There are no boxes aboard. The first ship had models of them in [`artillery_room.gd`](../../scripts/ship/artillery_room.gd) and [`bridge_room.gd`](../../scripts/ship/bridge_room.gd), and the landing here has a small red one, only looks.

**4. Using it.** Planned: call a box, talk, and your voice comes out there. **Idea for how:** the desk has **the same map as the patch panel, with a key for each room.** Hold E on a key and talk, and let go to hang up. The room hears a click, two notes and then you, and a lamp on the box burns while you're on. ALL is a bigger key with a cover. Later, a room answers by holding E on its box, and a box that calls makes its key on the bridge blink. **A box is an item:** carry it, press it on a wall, and it takes the name of the room it's in. **Without a microphone** a tap in place of a hold sends a bell: one ring is "come here", two are "ready", three are "help". It shows as dots on the lamp too, for whoever can't hear it.

**5. Upkeep.** Speaker cones dry and keys stick\*. The small job is to say good morning to every box, and to notice which one doesn't answer.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Key stuck down, on the desk | Its lamp stays on, and the workshop knows what you think of it | Pry it up with a fingernail | New key spring (Parts), driver (Tools) |
| Cone torn, in the box | Every voice is a wasp | Ring in place of talking | New cone (Cables), driver (Tools) |
| Button wedged, on the box | It's on all the time, and the bridge hears the galley's secrets | Enjoy it | New button (Cables), driver (Tools) |
| Wrong room answers, at the panel | You call the gun room, and the washroom answers | Pass it on | Somebody left a cord in: see [the patch panel](#patch-panel). No part |
| Box dropped by a knock, on the wall | It talks from under a shelf | Hang it on a rail with tape | Bracket (Parts), driver (Tools) |

**9. The game: Howl.** A new box has one knob, for how loud. Turn it up until the whole room hears it over the machines. A bit further and it hears itself, and starts to howl. While a friend on the bridge counts to ten, you turn, listen, and stop just under the howl. **Hard because** the machines get louder and quieter, and it only howls a second too late. **Done well,** the box carries through one shut door more\*. **Done badly,** the whole ship knows that you're hanging a box.

**10. Alone and with two.** Alone, the box plays back your own counting, half a second late, which is worse. With two, one counts and one turns. In play, with two it's a plain intercom, which is fine: one at the chart, one at the engines, and no more running.

**11. Without gravity, and in an alarm.** Without gravity a box works the same, and it's a voice from "down", which helps. In an alarm every box says the console's one line, once, so the room that has the trouble hears its own name.

**12. Upgrades.** **Three steps** (planned): one way, both ways, walkie-talkies. They're levels 1, 3 and 4 of [the patch panel](#patch-panel). **Extra boxes** (idea): 80 cr\* each at the depot. **Horn** (idea): 120 cr\*, one box is louder than everything, and choosing the room is a sign of character.

## Camera screens

**State:** looks only on the first ship; planned for later · **Where:** Bridge, fore desk to starboard proposed · **Ticket or plan:** [#49](https://github.com/Seth-Ab/LooseCrew/issues/49), PLAN Later

**1. What it's for.** Eyes in rooms where nobody is. It's for the person who stays on the bridge, and for looking at the hold before you open its door.

**2. Where it is, and what it needs and feeds.** The model hung on the first ship's crew deck, while IDEA.md has the crew look from the bridge. The proposal: use **the bridge's fore desk to starboard**, whose two screens only look. Each camera needs [a line](#line-frame).

**3. Today.** Looks only: a frame of four dark screens in [`crew_deck_room.gd`](../../scripts/ship/crew_deck_room.gd). This ship has no mount. The screens on that desk are painted on ([`bridge_deck.gd`](../../scripts/ship/v2/bridge_deck.gd)).

**4. Using it.** **Idea:** stick a camera to any wall. At the desk, a knob goes through them, and a handle by the screen turns the one you're looking through. Two pictures at most, which is a good limit for the eye and for the computer.

**5. Upkeep.** Lenses get soup on them\*. The small job is to wipe it, while making a face, because somebody is always watching.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Lens dirty, on the camera | A blurry spot that turns with the camera | Look past it | Wipe it: vinegar (Pantry), brush (Tools) |
| Turning motor stripped, on the camera | It whirrs and keeps looking at the ceiling | Turn it by hand, on the bridge's word | New gear (Parts), driver (Tools) |
| Line noisy, on the way | Snow, but only with the lift running | Wait | Shielded cable (Cables), snips (Tools) |
| Label wrong, at the desk | HOLD shows cabin 6, and cabin 6 isn't pleased | Knock on the wall and see who jumps | Swap cords or tape a new label (Tools), tester (Cables) |

**9. The game: Follow that goat.** Something is loose, and you have one camera and a crank. Keep it in the picture while a friend runs after it on your word. The camera is slow to start and slow to stop. When it leaves the picture you have two seconds to guess which way, or to switch to the next camera and be there first. **Hard because** left for you is right for the runner. **Done well,** you're an extra pair of legs. **Done badly,** you've filmed a very nice wall.

**10. Alone and with two.** Alone it's a look round before you leave the bridge. With two, one sees and one runs. With more, the one on the bridge finally has a job that isn't waiting.

**11. Without gravity, and in an alarm.** Without gravity a camera shows what drifts and where to. In an alarm the picture turns red like the rooms, and it shows who has gone limp, and where.

**12. Upgrades.** **It is an upgrade,** 250 cr\* for the first with its screen, 100 cr\* for each more. After that, **outside eye** (idea): 200 cr\*, one camera on the hull. **Freeze** (idea): a shutter button. Prints a small picture, which goes on the mess hall's board.
