# Information

> Part of [the ship's systems](../SYSTEMS.md), a **brainstorm, not a design**. Everything here is an idea unless it says built, looks only or planned, and every number marked \* is a placeholder. [How to read it](../SYSTEMS.md#how-to-read-it).

Who knows what, and how they tell the others. In stage 5 this is what makes a repair a job for two: one reads, one does.

**On this page:** [Maintenance terminals](#maintenance-terminals) · [Patch panel](#patch-panel) · [Call boxes and their switchboard](#call-boxes-and-their-switchboard) · [Camera screens](#camera-screens)

## Maintenance terminals

**State:** looks only; planned in stage 5C · **Where:** Ten, on both decks · **Ticket or plan:** PLAN 5C

**1. What it's for.** They say what broke nearby and what it needs. The console names the room, the terminal the cause. Without them the crew still has eyes, ears and noses, which must always be enough.

**2. Where it is, and what it needs and feeds.** Suit room, fore, port, starboard and aft passages, two in the engine room, the bridge, the landing and the crew deck's aft gallery. They need [the closets](gravity-and-power.md#breaker-rooms), [a line](#patch-panel) for each, and get better with [the server room](new-systems.md#server-room).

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
| Wrong room wired to it, in the cable store | It reports a flood in the pantry, and the pantry is dry | Walk and look | Put the cord right: tester (Cables). See [the patch panel](#patch-panel) |

**9. The game: Who went first.** Five things failed inside one minute, and only the first one matters. Each terminal has its own part of the log, and the clocks don't agree. Find one event that two logs share (everyone felt the knock), line the clocks up by it, and read what came just before everything else. **Hard because** the loudest fault is never the first one. **Done well,** you fix one thing and four alarms go out. **Done badly,** you fix the loud one, and in a minute it's back.

**10. Alone and with two.** Alone, write the times on your arm: the HUD could keep the last line you read. With two, one stands at each terminal, reads the times aloud, and you do it by voice across the hold.

**11. Without gravity, and in an alarm.** Without gravity you read upside down, and the screen doesn't care. In an alarm they glow amber in the red, so each one is also a lamp to steer by.

**12. Upgrades.** **Printed slip** (idea): 100 cr\* a terminal, tears off a strip with the part and the store, so nobody forgets on the way. **Cause, not only symptoms** comes from [the server room](new-systems.md#server-room) and its Diagnosis module. **Handheld** (idea): 600 cr\* at the yard, one terminal the size of a book, plugs in anywhere, and gets left everywhere.

## Patch panel

**State:** looks only · **Where:** Cable store, on the outer wall · **Ticket or plan:** [#229](https://github.com/Seth-Ab/LooseCrew/issues/229)

**1. What it's for.** Breakers decide what has **power**. The panel decides what **talks to what**: which terminal shows which room, which button works which door, where alarms ring and where voices come out. Without it every wire goes where the yard put it, and one broken cable is the end of that machine's voice.

**2. Where it is, and what it needs and feeds.** In [the cable store](guns-tools-and-living.md#the-seven-stores), off the aft passage: PATCH BAY, over the big drums. It's fed by [the port closet](gravity-and-power.md#breaker-rooms), and it feeds [the console](bridge.md#bridge-console), [the terminals](#maintenance-terminals), [switches](gravity-and-power.md#gravity-switches), [doors](cargo-and-hull.md#doors), [call boxes](#call-boxes-and-their-switchboard) and [cameras](#camera-screens). [The server room](new-systems.md#server-room) would stand right beside it.

**3. Today.** Looks only: [`store_cables.gd`](../../scripts/ship/v2/store_cables.gd) has rows of brass jacks with colored cords and small lamps, a continuity tester on the ledge, drums of cable and a lantern. The label and the tester are already where this idea needs them.

**4. Using it.** **Idea.** Left side: 16 numbered **sources** (sensors, buttons, voices). Right side: 16 numbered **places** (screens, doors, lamps, horns). Ten cords. Six things aboard always want one, so there are **four spare cords, never enough**. Hold E on a plug to pull it, walk it to another socket. What it does is instant and physical. **Things a crew can do with that:** show the engine room on the mess hall's screen. Put the gravity button in cabin 2. Hang the alarm on the jukebox. Ring the washroom when the soup is done. Lend the suit room's dead-quiet line to the recycler, whose own cable is chewed. **A crew's own wiring stays in the save,** with a paper card where they write what's what. After ten jobs no two ships work alike, and a guest is lost, which is right.

**5. Upkeep.** Plugs creep out with every knock, a hair at a time, and sockets oxidize\*. The small job is to press the flat of your hand over a whole row and hear which one clicks. A plug that clicked was next.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Plug shaken half out, in a row | Its lamp flickers in time with the engines, and the thing at the far end stutters | Push it in | New plug, tighter (Cables), snips (Tools) |
| Two cords crossed after someone's hurry, on the panel | Two things are wrong at once, and each does what the other should. It's always a pair | Swap the two **results**: use the wrong button for the right door | Trace and swap: tester (Cables), no part |
| Line burnt, between here and there | Its lamp is black, not dark, and there's a brown smell in one passage | Lend it another line | Run a new cable from the drum (Cables), snips (Tools) |
| Noisy line, near a motor | Snow on the screen and a buzz in the voice, only while the lift or the crane runs | Use it when nothing's running | Shielded cable (Cables), clips (Parts), snips (Tools) |
| Chewed cable, further along | The lamp comes and goes, never in time with anything, and there are crumbs. See [pests](new-systems.md#ships-pests) | Lend it a line, set a trap | Splice it where it's chewed: wire (Cables), soldering iron (Tools) |
| Damp socket, in the bottom row | It answers for its neighbor too: press one, get both | Dry it with a breath and a sleeve | Contact brush (Tools), new socket (Cables) |

**9. The game: The tangle.** Ten cords hang in a knot, and you need the other end of the red one. Take hold and **tug**: everything it touches moves, but its own end jumps a beat before the others. Tug again somewhere lower. Follow it with your eyes through the loops, pull a loop aside, and lose it. **Hard because** there are three reds. **Done well,** you unplug the right one and nobody aboard notices. **Done badly,** the lights in the mess go purple and a door opens. **The second game is the pattern:** a new module wants a row patched in a shape, and the shape shows only on the terminal at the far end. **The third is the long line:** when a cable is dead and none can be lent, you clip a drum to your belt and **walk a new one** through the ship, over the rails, past every doorway, to the machine. It's the fuel hose's trick over forty meters. It stays there, taped to the floor, and people learn to step over it. Whoever puts it behind the panels later is a hero.

**10. Alone and with two.** Alone, tug and watch, and use the tester: clip it on one end and it chirps when you touch the other. With two it's a game about talking. One is at a terminal: "I've got a fish. Now it's a seven. Now it's the pantry." The other one plugs. And one rule for fun: the person at the panel can't see what they did. Only the ship can.

**11. Without gravity, and in an alarm.** Without gravity the tangle opens like a flower, so tracing is easier and plugging pushes you off the wall. In an alarm the panel is the quickest fix aboard for anything that has gone silent: you can't repair the machine from here, but you can hear it again. **It can't hide danger:** the red lights and the console's alarm are on their own wire, and no cord takes them away. It can only make them ring somewhere extra.

**12. Upgrades.** **Colored cords** (idea): 60 cr\* at the depot, ten different ones, and the tangle is half as hard. **More sockets** (idea): 400 cr\* at the yard, a second bay with 8 more and two cords. **Tester lamp** (idea): 150 cr\*, lights the socket at the other end. **Party line** (idea): a brass splitter from a wreck, one source to three places: the first conference call. **The operator's chair** (idea): a stool on a rail. Whoever sits there runs the ship, and knows it.

## Call boxes and their switchboard

**State:** looks only on the first ship; planned · **Where:** Bridge and rooms the crew picks · **Ticket or plan:** PLAN M4, [#160](https://github.com/Seth-Ab/LooseCrew/issues/160)

**1. What it's for.** The bridge talks to a room. Then rooms talk back. With voice that only carries as far as you'd hear it (planned, [#160](https://github.com/Seth-Ab/LooseCrew/issues/160)), a box is worth a great deal.

**2. Where it is, and what it needs and feeds.** The switchboard goes on the bridge. The boxes go wherever the crew hangs them. Each needs [a line](#patch-panel), and the bow closet. The landing already has a small red one, only looks.

**3. Today.** Looks only, on the first ship: models in [`artillery_room.gd`](../../scripts/ship/artillery_room.gd) and [`bridge_room.gd`](../../scripts/ship/bridge_room.gd). This ship has no mounts for them. The steps are set in IDEA.md: bridge to box, both ways, then walkie-talkies.

**4. Using it.** Planned: call a box, talk, and your voice comes out there. **Idea:** the switchboard is real. Each box is a flap that drops when somebody presses its button. Plug your headset under the flap to talk. Plug two flaps together and those two rooms talk, and you can listen.

**5. Upkeep.** Speaker cones dry and flaps stick\*. The small job is to say good morning to every box, and to notice which one doesn't answer.

**6, 7 and 8. What fails, how to tell, and how to fix it.**

| 6. What fails, and where | 7. How to tell | 8. Patch, on the way | 8. Real fix, parked |
| --- | --- | --- | --- |
| Flap stuck, on the switchboard | Someone's calling, you hear the buzz, but no flap has dropped | Flick them all | New flap spring (Parts), driver (Tools) |
| Cone torn, in the box | Every voice is a wasp | Shout | New cone (Cables), driver (Tools) |
| Button wedged, on the box | It's on all the time, and the bridge hears the galley's secrets | Enjoy it | New button (Cables), driver (Tools) |
| Line crossed, in the cable store | You call the gun room, and the washroom answers | Pass it on | Swap the cords: tester (Cables) |
| Box dropped by a knock, on the wall | It talks from under a shelf | Hang it on a rail with tape | Bracket (Parts), driver (Tools) |

**9. The game: Hold, please.** Three flaps drop at once. The engine room, the hold, and cabin 3, who only wants to know what's for lunch. Connect each to whoever they need, before they give up and walk, and with only three cords. Put someone on hold and they hear the jukebox. **Hard because** people say what they want all at once and in the wrong order. **Done well,** a big crew works like one animal. **Done badly,** the gunner is talking to the goat.

**10. Alone and with two.** Alone on the bridge, it's juggling. With two aboard there's nobody to connect, so it's a plain intercom, which is also fine. It gets good at four and more, and that's when a ship this size needs it.

**11. Without gravity, and in an alarm.** Without gravity cords float up and in front of your eyes. In an alarm every box repeats the console's one line, once, in the voice of whoever is at the switchboard.

**12. Upgrades.** **Three steps** (planned): one way, both ways, walkie-talkies. **Extra boxes** (idea): 80 cr\* each at the depot. **Horn** (idea): 120 cr\*, one box is louder than everything, and choosing the room is a sign of character.

## Camera screens

**State:** looks only on the first ship; planned for later · **Where:** Bridge, second desk proposed · **Ticket or plan:** [#49](https://github.com/Seth-Ab/LooseCrew/issues/49), PLAN Later

**1. What it's for.** Eyes in rooms where nobody is. It's for the person who stays on the bridge, and for looking at the hold before you open its door.

**2. Where it is, and what it needs and feeds.** The model hung on the first ship's crew deck, while IDEA.md has the crew look from the bridge. The proposal: use **the bridge's second desk**, whose two screens only look. Each camera needs [a line](#patch-panel).

**3. Today.** Looks only: a frame of four dark screens in [`crew_deck_room.gd`](../../scripts/ship/crew_deck_room.gd). This ship has no mount. The two screens on the bridge's starboard desk are painted on ([`bridge_deck.gd`](../../scripts/ship/v2/bridge_deck.gd)).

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
