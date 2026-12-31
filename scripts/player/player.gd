class_name Player
extends CharacterBody3D
## First-person crew member. The owning peer simulates its own movement, look
## and reach, and the Synchronizer replicates the result. Other peers smooth
## toward the replicated samples, and carry on along the last one's velocity while
## none come (_expected_position()).
##
## Controls:
##   Gravity on:  WASD walk, Space jump. Grip (LMB) works on rails only, so
##                ladders can be climbed. Space does nothing while gripping:
##                pushing off is for zero-g only.
##   Gravity off: hold Grip to catch any surface or rail in reach (hold it
##                before you arrive and it catches as soon as one is in reach).
##                A surface only holds you in place: WASD moves you by hand
##                along rails and ladders only (see Rails).
##                Hold Space to charge a push in the look direction and
##                release Space to push off. Let go of Grip to drift.
##                Drifting free, Space fires a slow suit-thruster pulse that
##                bleeds off momentum and nudges you toward WASD (or the look
##                direction). With a jetpack you fly instead (below).
##   Jetpack:     a suit upgrade (has_jetpack, decided by the host). With
##                gravity off and not gripping: WASD thrust forward, back and
##                sideways along the body's own axes, Space (jet_up) thrusts up
##                and Ctrl (jet_down) down. Q (roll_left) and E (roll_right)
##                roll. The mouse turns the body freely, with no pitch limit
##                and no level horizon. E still interacts when it's pressed
##                while aiming at something in reach (or with an LMB grab in
##                hand). Otherwise it rolls while held, so it doesn't put on
##                or take off a tank while flying. Letting go of the keys slows
##                you. Gripping, or gravity coming back on, eases the body back
##                upright over UPRIGHT_S. Without a jetpack the pulse above is
##                unchanged and Q/E don't roll.
##   Rails:       hold Grip on a rail (gravity on or off) to slide along it.
##                A/D slide you left and right along a rail across your view.
##                W/S move you along a ladder or a rail that runs away from
##                you (W toward where you look, or up a ladder in front of
##                you). With gravity on, W at the top of a ladder climbs onto
##                the deck. That short climb (_start_mantle()) finishes by itself.
##   Items:       E picks up, puts into a socket you're looking at, hands to a
##                player you're looking at, or uses a switch. G releases the
##                held item to drift. Hold G for a harder throw.
##   Engines:     E takes a fuel hose off its reel, connects it to a thruster's
##                port (which starts the thruster), unhooks it (which stops it)
##                and puts it back. E on the lever beside the port shuts the
##                thruster off or starts it. A hose never drifts: let go of it,
##                or carry it over 9 m from its reel, and it winds back.
##   Grab:        with an empty hand, hold Grip on a loose item (gravity on or
##                off) to grab it. Holding Grip before it arrives catches it
##                as soon as it's in reach. Whichever the grip ray reaches
##                first, a rail or surface or an item, is what you grab. Let
##                go of Grip and the item leaves your hand with your velocity
##                (it drifts in zero-g and falls with gravity on). E while
##                grabbing turns the grab into a normal carry and does nothing
##                else: the item stays in hand after Grip is let go, and the
##                E actions above work from there. With an item in hand, Grip
##                only catches rails and surfaces. Items in a socket, on a
##                back or in someone's hand can't be grabbed. After the hand
##                empties while Grip is down (a throw, a socket, a denied
##                grab), let go of Grip before grabbing another item.
##   Crewmates:   with gravity off and an empty hand, hold Grip on a crewmate in
##                reach (or on what they carry) to grab them, and let go to
##                release them. While one holds the other, the two move as one
##                (CrewGrab): their speeds average on the grab, and either one's
##                grip on the ship stops both, with the other hanging on. Then
##                neither can slide along a rail if both hold on. A push, a
##                pulse and the grappling hook move both, whoever uses them. The
##                one who's held can't fly a jetpack, but has the pulse instead.
##                The grabber's other hand still catches rails and surfaces while
##                Grip is held, so tow them to a rail, aim at it and it's caught.
##                Push off to leave it again. The hand counts as full: no picking
##                up. Stepping up to the contract terminal lets go. Gravity
##                coming on, a blackout and leaving end it too.
##   Hook:        with the grappling hook in hand and gravity off, press Use
##                (RMB) to fire its line up to 15 m along the look direction.
##                It attaches to the ship or misses. Hold Use to reel in toward
##                the anchor, easing to a stop about 1 m short. Let go of Use to
##                detach and keep your velocity. Gripping a rail or surface
##                holds you in place: the reel pulls only while you drift.
##                Use does nothing with gravity on. Dropping, throwing or
##                handing over the hook detaches it.
##   Extinguisher: with the fire extinguisher in hand, hold Use (RMB) to spray
##                where you look, until it's empty. With gravity off and nothing
##                to hold on to, that pushes you the other way, up to 3 m/s, and
##                a crewmate who holds you with you. Its bracket fills it up.
##   Contracts:   E at the contract terminal on the bridge steps up to it, if
##                nobody else is using it. Then A/D show the previous or next
##                offer, W/S the map, the list or the shop, and a tap of E
##                steps away. Holding E pulls the lever, which prints the
##                offer's docket, or buys what the shop shows (Shop).
##                Clip that to the pilot's desk to take the job, and take it
##                off to give the job up (Docket). Once the ship has docked,
##                take it off and press E with it at the terminal to get paid.
##                Meanwhile the view is in front of the screen (TerminalView)
##                and the mouse does nothing. Only the view goes there: you stay
##                where you are, looking where you looked, with gravity off too,
##                and stepping away brings the view back. The host decides who
##                uses it (ContractTerminal), and an alarm or a blackout ends it.
##   Leaving:     hold E on the lever at the port end of the pilot's desk to
##                leave for the taken job's place (FlightLever), or calls a tow
##                once the ship can't go on by itself. The docket is
##                then locked on the desk until the ship has docked.
##   Controls:    tap E on a button or a switch, or hold E to turn a key
##                (HandControl). Hold E on a dial or a number wheel and move the
##                mouse to turn it (TurnControl): the view stays still meanwhile.
##                Letting go of E, moving away, an alarm or a blackout ends it.
##   Rinse pump:  tap E to take the handle, then tap E while the needle is in
##                the green (RinsePump). Looking away lets go. Hold E on its
##                hose to keep it steady for a crewmate.
##   Air tanks:   E with a tank in hand (and nothing targeted) puts it on your
##                back, dropping the one you wore. E with empty hands (and
##                nothing targeted) takes the worn tank back into your hand.
##   Locker:      C opens the crew locker (CrewLocker) to change how you look.
##                Your player stands still or keeps its grip meanwhile
##                (input_locked).
##   Settings:    Esc opens the settings (SettingsMenu), which lock the input
##                the same way. Settings holds the mouse sensitivity, invert
##                and field of view used here.
##   Debug:       F6 (host only) fails the oxygen recycler.
##
## Look: the owning peer sends its look (CrewLook) to the host, which cleans it
## up, gives it a free suit color if a crewmate already wears that one, and
## sends the result to every peer. Every peer then builds and poses the visible
## body (CrewBody) itself, from the replicated state below.
##
## Smooth view: the body moves 60 times a second, but the screen may draw more
## often. So in _process() the owning peer shifts the head, and with it the
## camera, the hand and the back, to where the body is between two ticks
## (TickSmoother). Each physics tick starts by putting the head back, so
## movement and rays work from the real eyes. The mouse, rolling and the ease
## upright turn the view every frame, with no smoothing to lag behind.
## _camera is always at the eyes, and is what everything aims with. At the contract
## terminal another camera draws the view (_terminal_view), so don't take the viewport's.
##
## Running out of air (see LifeSupport) blacks the player out: the owning peer
## fades the screen, moves the player to the bridge and fades back in.

signal look_changed

## The peer id of the Captain: whoever made the crew, which is the host.
const CAPTAIN := 1
const WALK_SPEED := 5.0
const ACCELERATION := 40.0
const JUMP_VELOCITY := 4.5
const MOUSE_SENSITIVITY := 0.0025
const MAX_PITCH := deg_to_rad(89.0)
const BOT_TURN_RATE := 1.0
const NO_LIFT := -999.0

const REACH := 1.8
const GRIP_ASSIST_RADIUS := 0.3
const INTERACT_ASSIST_RADIUS := 0.3
## Rest distance between the eyes and the gripped point.
const HOLD_DISTANCE := 0.75
const CLIMB_SPEED := 3.0
## How fast a catch soaks up momentum (1/s).
const CATCH_DAMPING := 8.0
const GRIP_SPRING := 10.0
const REGRIP_COOLDOWN_S := 0.3
const PUSH_MIN_SPEED := 1.5
const PUSH_MAX_SPEED := 3.5
const THROW_MIN_SPEED := 1.0
const THROW_MAX_SPEED := 7.0
const CHARGE_TIME_S := 0.6
const THRUSTER_SPEED := 1.5
const THRUSTER_BLEND := 0.6
const THRUSTER_COOLDOWN_S := 1.2
## Sliding friction against surfaces in zero-g (1/s).
const CONTACT_DAMPING := 1.5
## Jetpack thrust (m/s²), the speed it adds up to along the thrust direction
## (m/s), and the damping that slows you once you let go (1/s).
const JET_ACCEL := 3.0
const JET_MAX_SPEED := 5.0
const JET_DAMPING := 0.4
const ROLL_SPEED := deg_to_rad(90.0)
## How long the body takes to ease back upright after jetpacking.
const UPRIGHT_S := 0.5
## How far ahead to look for a ledge to climb onto from a rail.
const MANTLE_REACHES: Array[float] = [0.9, 1.2, 1.5]
## The climb onto that ledge: its top speed (m/s), how fast it gets there and
## slows down (m/s²), and how round the corner from up to forward is (m).
const MANTLE_SPEED := 8.4
const MANTLE_ACCEL := 80.0
const MANTLE_CORNER := 0.3
## How far above the ledge to carry the feet, the lowest that's clear: a hatch
## has a raised rim.
const MANTLE_LIFTS: Array[float] = [0.0, 0.1, 0.2]
## The hand stays where it held the ladder until it's this far from the eyes.
const MANTLE_LET_GO := 1.0
## Fade out and back in around a blackout. The move to the bridge happens
## while the screen is black.
const BLACKOUT_FADE_S := 1.0
## At the contract terminal, letting go of E this soon after pressing it steps away.
## Holding it longer pulls the lever.
const TAP_MS := 400
const REMOTE_SMOOTHING := 15.0
const REMOTE_SNAP_DISTANCE := 3.0
## When no position comes, a crewmate is drawn moving on at their last velocity for this
## long, then stops.
const REMOTE_CARRY_S := 0.4
## A new position further than this from where they're drawn is eased to, not rushed to.
const REMOTE_EASE_DISTANCE := 0.25
## How fast a crewmate eases to where they really are after a grab, a release or a gap
## in the positions (1/s).
const SLIP_EASE := 3.0
const SLIP_EASE_IN_WALL := 10.0
## Hide a crewmate whose head is closer to the camera than this, so it doesn't
## fill the view (players don't collide).
const HIDE_DISTANCE := 0.4
## The visible body walks when moving faster than this, with a stride this long.
const WALK_POSE_SPEED := 0.5
const STRIDE_LENGTH := 1.9
## Where a crewmate's palm holds on: this high above the feet, and this far from the
## middle of the chest.
const HARNESS := 1.0
const CHEST_DEPTH := 0.17
## The ends of the torso's middle line, above the feet, which crewmates' free limbs avoid.
const TORSO_LOW := 1.0
const TORSO_HIGH := 1.4

const LAYER_WORLD := 1
const LAYER_PLAYERS := 2
const LAYER_ITEMS := 4

## Where the grab test's bots stand to use the contract terminal aboard the Jerry-Rig.
const BOT_AT_TERMINAL := Vector3(3.2, 0.05, -10.4)
## How long a waiting bot step waits before the bot gives up, says so and quits. Twice as
## long aboard the Jerry-Rig v2, which takes a late joiner several times as long to load.
const BOT_WAIT_LIMIT_S := 30.0
## The "pace" bot asks for a new suit number this often (s), and walks a lap in this many.
const PACE_ASK_S := 0.5
const PACE_LAP := 11

## When true, the local player walks in a circle by itself. Set by the --bot
## flag for headless smoke tests.
var bot := false
## A scripted sequence for the local bot, picked by a --bot-* flag:
##   "items":  the item, gravity, rail and LMB grab sequence that
##             tools/smoke_test.sh checks (client).
##   "items-host": gives itself a jetpack, picks up the grappling hook, fires
##             it at a wall and reels in, then lets go of it and rolls 90° to
##             the right. Then takes the tank out of the socket and holds it,
##             so the "items" client's grab is denied (host, for
##             tools/smoke_test.sh).
##   "host":   takes the tank through held, secured and drifting with gravity
##             off while late joiners connect, then quits (host, for
##             tools/session_test.sh).
##   "holder": picks up the drifting tank, then quits while holding it
##             (client, for tools/session_test.sh).
##   "repair": puts on the bridge air tank, then takes the spent cartridge
##             out of the recycler, fetches the spare from the utility room
##             and fits it. Then swaps its tank for a spare and takes that
##             off (client, for tools/emergency_test.sh).
##   "late":   goes to the engine room and waits there with no tank (late
##             joiner, for tools/emergency_test.sh).
##   "look":   asks for a species there isn't, changes its suit color, then asks for a
##             look for the host's player, which must be ignored (client, for
##             tools/look_test.sh).
##   "look-host": quits at 13 s (host, for tools/look_test.sh).
##   "bridge": stays on the bridge, then quits (host, for
##             tools/emergency_test.sh).
##   "gravity": turns gravity off, then on again, then quits (host, for
##             tools/gravity_test.sh).
##   "contracts", "contracts-late", "contracts-host": step through the offers,
##             take one and stop a thruster.
##   "terminal", "terminal-late", "terminal-host": take turns at the contract
##             terminal.
##   "docket", "docket-host", "docket-late", "docket-watch": print, pass and clip
##             a contract's docket. The last two watch it, and "docket-late" leaves
##             when it's moved. (All of these are for tools/contract_test.sh, which
##             says who does what. They wait for each other, not for fixed times.)
##   "grab", "grab-other", "grab-late", "grab-host": hold and tow each other in the test
##             room, and let go in every way there is. "grab" is the one who's towed.
##   "tow", "tow-host": the same aboard the Jerry-Rig, with jetpacks, the grappling
##             hook, the doorways, the contract terminal and a blackout. (All of these are
##             for tools/grab_test.sh, which says who does what. They wait for each other.)
##   "engines": works a thruster's lever and the fuel hoses, then quits with a
##             hose in its hand (client, for tools/engine_test.sh).
##   "engines-host": takes the hose the "engines" client also asks for, then
##             quits (host, for tools/engine_test.sh).
##   "mantle": climbs onto the test room's upper deck three times, then quits
##             (client, for tools/mantle_test.sh).
##   "pace":   walks the length of the test room into its far wall, over and over, and
##             changes its suit number every PACE_ASK_S (client, for tools/gaps_test.sh).
##   "upgrades": tries to fit an upgrade itself, which only the host can
##             (client, for tools/upgrades_test.sh).
##   "upgrades-host": fits and removes upgrades, tries what it can't, then
##             quits (host, for tools/upgrades_test.sh).
##   "travel", "travel-host", "travel-late", "travel-after", "travel-fitted",
##   "travel-dry", "travel-dry-late": fly a contract, with everything that can stop it.
##   "knocks", "knocks-host", "knocks-late": fly through rocks. (All of these are for
##             tools/travel_test.sh, which says who does what. They wait for each other.)
## Empty means just walk in a circle.
var bot_script := ""
## Whether this player has a jetpack, a suit upgrade (see the header). The host
## decides: it travels in the spawn data, and changes go out as a reliable RPC.
## Until the shipyard exists, the host's --jetpack flag gives everyone one.
var has_jetpack := false
## What this player looks like, as the host decided it (see CrewLook). It
## travels like has_jetpack: in the spawn data, then by reliable RPC.
var look := CrewLook.DEFAULT.duplicate()
## Owning peer: ignore movement and actions while the crew locker or the settings
## are open.
var input_locked := false:
	set(value):
		input_locked = value
		_push_charge = -1.0
		_throw_charge = -1.0

# Replicated by the Synchronizer from the owning peer. Its replication_interval sends
# every frame at 60 fps and at most 83 times a second on a faster display: the host passes
# on every player's to every other, and that has to fit a home upload with six aboard.
var sync_position := Vector3.ZERO:
	set(value):
		sync_position = value
		_sample_ms = Time.get_ticks_msec()
var sync_velocity := Vector3.ZERO
var sync_yaw := 0.0
## The head's rotation relative to the body: the look pitch, or with a jetpack
## the full free orientation, roll included.
var sync_head := Quaternion.IDENTITY
## Whether the head's orientation is free (jetpacking), which the body follows.
var sync_free := false
var sync_gripping := false
var sync_grip_point := Vector3.ZERO
## Linked with a crewmate (CrewGrab): the peer id of the one this player follows, or 0,
## where this player is from them, and the rank that decides who leads.
var sync_tow := 0
var sync_tow_offset := Vector3.ZERO
var sync_tow_rank := 0
## On the cargo lift (CargoLift): how high the feet are over its platform, or NO_LIFT.
var sync_lift := NO_LIFT
## Owning peer: the crewmate this player followed in the last tick, or null.
var following: Player

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _gripping := false
var _grip_point := Vector3.ZERO
var _grip_normal := Vector3.UP
var _grip_rail: GripRail
# The item held by an LMB grab: it leaves the hand when Grip is let go.
var _grab_item: Item
# Whether Grip may grab an item. False from when the hand empties with Grip
# down until Grip is let go, so a throw isn't caught again at once.
var _grab_armed := true
var _hand_was_full := false
var _regrip_timer := 0.0
# The climb onto a deck: the path of the feet, or null, how far along it they
# are, how fast they go, and the last place on it clear of everything solid.
var _mantle: Curve3D
var _mantle_at := 0.0
var _mantle_speed := 0.0
var _mantle_safe := Vector3.ZERO
var _push_charge := -1.0
var _throw_charge := -1.0
var _thruster_timer := 0.0
var _bot_time := 0.0
var _bot_step := 0
var _bot_waited := 0.0  # Since the last step.
var _bot_step_frame := -1
var _bot_host_sees := Vector3.INF  # Where the host last said it sees this player.
var _bot_word := ""  # The docket the "docket-late" bot came for.
var _bot_grip := false
var _bot_move := Vector2.ZERO  # As _move_input() returns it: x right, y back.
var _bot_use := false
var _use_was_held := false
# Seconds the HUD still shows a hook miss, or 0.
var _hook_miss_t := 0.0
# Blackout (owning peer): seconds since it began, or -1.
var _blackout_t := -1.0
var _wake_at := Vector3.ZERO
# The jetpack the spawn data gave, so a late joiner is told only of changes.
var _spawn_jetpack := false
var _spawn_look := {}
# The visible body's hand on the grip, picked when the grip starts, or "".
var _grip_hand := &""
var _hold := CrewHold.new()  # How a species' body holds on.
var _bump := CrewBump.new()  # And how it shows that it touched a crewmate.
var _shown_velocity := Vector3.ZERO
var _grip_was_held := false
# Free orientation (jetpacking): the head holds the whole orientation.
var _free := false
# Easing back upright: seconds since it began, or -1. It slerps the head from
# _upright_from to the level look at _upright_pitch.
var _upright_t := -1.0
var _upright_from := Quaternion.IDENTITY
var _upright_pitch := 0.0
# Set when an E press interacted, so E doesn't also roll until it's let go.
var _roll_right_blocked := false
var _bot_roll := 0.0
# When E went down at the contract terminal, or -1.
var _terminal_press_ms := -1
# Owning peer: draws the view while it's away from the eyes, at the contract terminal.
var _terminal_view: TerminalView
# What E is being held on, and since when (hold_interact()).
var _hold_target: Node
# The ball turret this player is in, on their own peer, and where they got in.
var _seated: BallTurret
var _seat_exit := Vector3.ZERO
var _seat_leave_t := 0.0
var _seat_leave_armed := false
var _bot_leave := false
var _hold_ms := 0
# How far the body follows the head's orientation: 0 upright, 1 free.
var _body_follow := 0.0
var _body_rest := Vector3.ZERO
var _head_rest := Vector3.ZERO
# Where to draw our own body and the grip marker between physics ticks.
var _view := TickSmoother.new()
var _grip_view := TickSmoother.new()
# Crewmates: where they're drawn, from the player they follow (a peer id) or, with 0, in
# the ship. _slip is what's left of the jump when that changed, or after positions stopped
# coming for a while, and eases away.
var _placed := Vector3.ZERO
var _placed_by := 0
var _slip := Vector3.ZERO
var _sample_ms := 0  # When sync_position last came.
var _carrying := false  # Still moving on, as _expected_position() sees it.
# The frame update_view() last ran in.
var _view_frame := -1
# $Body/Back relative to the visible body, which faces the other way.
var _back_rest := Transform3D.IDENTITY

@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera3D
@onready var _hand: Marker3D = $Head/Hand
@onready var _back: Marker3D = $Body/Back
@onready var _body: Node3D = $Body
@onready var _crew: CrewBody = $Body/CrewBody
@onready var _grip_marker: MeshInstance3D = $GripMarker
@onready var grab: CrewGrab = $Grab


static func find(tree: SceneTree, peer_id: int) -> Player:
	if peer_id == 0:
		return null
	for player: Player in tree.get_nodes_in_group("players"):
		if player.peer_id() == peer_id:
			return player
	return null


## The color of a player's suit.
static func crew_color(id: int) -> Color:
	var player := find(Engine.get_main_loop() as SceneTree, id)
	return CrewLook.color("suit_color", player.look.suit_color) if player else Color.GRAY


## The name on a player's suit, or peer_label() if they didn't pick one.
static func crew_name(id: int) -> String:
	var player := find(Engine.get_main_loop() as SceneTree, id)
	return player.look.name if player and player.look.name != "" else peer_label(id)


## Names a player by its peer id, for logs.
static func peer_label(id: int) -> String:
	return "host" if id == 1 else "crew %d" % (id % 1000)


func _enter_tree() -> void:
	# The host names each player node after its owning peer id.
	set_multiplayer_authority(name.to_int())
	add_to_group("players")


func _ready() -> void:
	var is_local := is_multiplayer_authority()
	_camera.current = is_local
	if is_local:
		add_to_group("local_player")
		_terminal_view = TerminalView.new()
		add_child(_terminal_view)
		# Sound is heard at the head, also while the view is somewhere else.
		var ears := AudioListener3D.new()
		_camera.add_child(ears)
		ears.make_current()
		_use_field_of_view()
		Settings.changed.connect(_use_field_of_view)
		_write_sync()
	else:
		global_position = sync_position
		_placed = sync_position
	# Hide our own body so it doesn't block the first-person camera.
	_body.visible = not is_local
	collision_layer = LAYER_PLAYERS
	collision_mask = LAYER_WORLD
	_grip_marker.top_level = true
	_grip_marker.material_override = StandardMaterial3D.new()
	_body_rest = _body.position
	_head_rest = _head.position
	_spawn_jetpack = has_jetpack
	_spawn_look = look
	_crew.pivot = CrewBody.EYES
	_crew.floats = false
	_crew.bump = _bump
	_back_rest = _crew.global_transform.affine_inverse() * _back.global_transform
	_show_look()
	if multiplayer.is_server():
		multiplayer.peer_connected.connect(_on_peer_connected)
	print("[player] ready %s (local=%s)" % [name, is_local])
	if has_jetpack:
		print("[player] %s has a jetpack" % name)
	if is_local:
		request_look(CrewLook.mine)


func _use_field_of_view() -> void:
	_camera.fov = Settings.values.field_of_view


func peer_id() -> int:
	return name.to_int()


func hand_transform() -> Transform3D:
	var turret := BallTurret.of(self)
	return turret.stow() if turret else _hand.global_transform


## Where a worn item (an air tank) sits.
func back_transform() -> Transform3D:
	return _back.global_transform


## Where the eyes are and which way they look.
func eyes() -> Transform3D:
	return _head.global_transform


func held_item() -> Item:
	return _item_in(Item.State.HELD)


func worn_item() -> Item:
	return _item_in(Item.State.WORN)


func _item_in(p_state: Item.State) -> Item:
	for item: Item in get_tree().get_nodes_in_group("items"):
		if item.state() == p_state and item.holder() == peer_id():
			return item
	return null


func is_blacked_out() -> bool:
	return _blackout_t >= 0.0


## Owning peer only (LifeSupport calls it). Fade out, wake up at `wake_at`
## (on the bridge), fade back in. The host already dropped what was in hand.
func black_out(wake_at: Vector3) -> void:
	_blackout_t = 0.0
	_wake_at = wake_at
	_mantle = null
	_release_grip()
	_throw_charge = -1.0


## Owning peer: whether the push-to-talk key is held. It also works at the contract terminal
## and with a control in hand, but not in a menu.
func wants_to_talk() -> bool:
	return not input_locked and Input.is_action_pressed("talk")


## Puts a crewmate's voice where their head is.
func add_voice(speaker: VoiceSpeaker) -> void:
	_head.add_child(speaker)


## 0 (clear) to 1 (black), for the HUD.
func blackout_alpha() -> float:
	if _blackout_t < 0.0:
		return 0.0
	var fade := BLACKOUT_FADE_S
	var total := LifeSupport.BLACKOUT_S
	return clampf(minf(_blackout_t / fade, (total - _blackout_t) / fade), 0.0, 1.0)


func is_gripping() -> bool:
	return _gripping if is_multiplayer_authority() else sync_gripping


## Whether this player holds on to the ship, so a crewmate linked to them stops too.
## Owning peer only: others go by CrewGrab.is_anchored().
func holds_on() -> bool:
	return _gripping or using_terminal() != null


func current_velocity() -> Vector3:
	return velocity if is_multiplayer_authority() else sync_velocity


## Where this player holds a crewmate they grabbed: the crewmate's feet from their own.
func hold_offset() -> Vector3:
	return _head.global_basis * CrewGrab.HOLD + Vector3.UP * (CrewGrab.EYES - CrewGrab.CHEST)


## Where this player is drawn in this frame, once update_view() has run.
func drawn_position() -> Vector3:
	return global_position + global_basis * (_head.position - _head_rest)


## The view's roll in degrees: 0 upright, positive rolled left (counterclockwise).
func roll_degrees() -> float:
	return rad_to_deg(_camera.global_basis.get_euler().z)


## Faces `yaw`, upright, looking `pitch` up or down, and drops any ease back
## upright. For bots and tests.
func reset_look(yaw: float, pitch: float) -> void:
	rotation = Vector3(0.0, yaw, 0.0)
	_head.rotation = Vector3(pitch, 0.0, 0.0)
	_upright_t = -1.0
	_free = has_jetpack and not GameState.gravity_on and not _gripping


## Host only. Gives or takes this player's jetpack, on every peer.
func host_set_jetpack(on: bool) -> void:
	if multiplayer.is_server():
		_apply_jetpack.rpc(on)


@rpc("any_peer", "call_local", "reliable")
func _apply_jetpack(on: bool) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	has_jetpack = on
	print("[player] %s jetpack %s" % [name, "on" if on else "off"])


## Host: a late joiner got this player's spawn data, so tell it if the jetpack
## changed since.
func _on_peer_connected(peer: int) -> void:
	if has_jetpack != _spawn_jetpack:
		_apply_jetpack.rpc_id(peer, has_jetpack)
	if look != _spawn_look:
		_apply_look.rpc_id(peer, look)


# --- Look --------------------------------------------------------------------

## Owning peer. Asks the host for this look. Every peer, this one included,
## shows it once the host has checked it.
func request_look(wanted: Dictionary) -> void:
	if multiplayer.is_server():
		_host_set_look(wanted)
	else:
		_submit_look.rpc_id(1, wanted)


## The suit colors the rest of the crew wears.
func taken_suits() -> Array:
	var taken := []
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player != self:
			taken.append(player.look.suit_color)
	return taken


@rpc("any_peer", "reliable")
func _submit_look(wanted: Dictionary) -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == peer_id():
		_host_set_look(wanted)


func _host_set_look(wanted: Dictionary) -> void:
	_apply_look.rpc(CrewLook.with_free_suit(CrewLook.sanitize(wanted), taken_suits()))


@rpc("any_peer", "call_local", "reliable")
func _apply_look(new_look: Dictionary) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	look = CrewLook.sanitize(new_look)
	print("[player] %s look %s" % [name, CrewLook.describe(look)])
	_show_look()
	look_changed.emit()


func _show_look() -> void:
	# Our own body is never seen, so don't build it.
	if not is_multiplayer_authority():
		_crew.set_look(look)
	(_grip_marker.material_override as StandardMaterial3D).albedo_color = \
		CrewLook.color("suit_color", look.suit_color)


# --- Input -----------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority() or is_blacked_out() or input_locked:
		return
	if event.is_action_released("roll_right"):
		_roll_right_blocked = false
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mouse_moved(event.screen_relative)
	elif BallTurret.of(self):
		pass  # The turret reads its own keys (_sit_tick).
	elif using_terminal() and _drive_terminal(using_terminal(), event):
		pass
	elif event.is_action_pressed("interact"):
		_terminal_press_ms = -1
		# Jetpacking, E with nothing to act on rolls (roll_right) instead.
		if not _free or _grab_item or interact_target():
			_interact()
			if event.is_action_pressed("roll_right"):
				_roll_right_blocked = true
	elif event.is_action_released("interact"):
		_end_hold()
	elif event.is_action_pressed("drop") and held_item():
		_throw_charge = 0.0
	elif event.is_action_released("drop") and _throw_charge >= 0.0:
		_throw()


## The mouse turns the dial in hand, or else the view.
func _mouse_moved(pixels: Vector2) -> void:
	if BallTurret.of(self):
		BallTurret.of(self).turn(pixels * Settings.values.mouse_sensitivity / 100.0)
	elif turning():
		turning().turn(pixels * Settings.values.mouse_sensitivity / 100.0)
	elif using_terminal() == null:
		_turn(Settings.mouse_look(pixels) * MOUSE_SENSITIVITY)


## The dial or number wheel this player is turning, or null.
func turning() -> TurnControl:
	return _hold_target as TurnControl


## Whether this player holds a control (dial, wheel, key, lever, crate seal or rinse pump).
func holding_control() -> bool:
	return _hold_target != null or HandControl.held_by(get_tree(), peer_id()) != null


## The contract terminal, while this player is using it, or null.
func using_terminal() -> ContractTerminal:
	var terminal := ContractTerminal.find(get_tree())
	return terminal if terminal and terminal.user == peer_id() else null


## Owning peer: whether the view is in front of the contract terminal's screen, or on the
## way there or back.
func view_is_away() -> bool:
	return _terminal_view != null and _terminal_view.away > 0.0


## Turns a key into a request at the terminal. False if the key does nothing there.
func _drive_terminal(terminal: ContractTerminal, event: InputEvent) -> bool:
	if event.is_action_pressed("interact"):
		_terminal_press_ms = Time.get_ticks_msec()
		_roll_right_blocked = event.is_action_pressed("roll_right")
	elif event.is_action_released("interact"):
		# The E that stepped up was pressed before, so letting go of it does nothing.
		_pull_if_held(terminal)
		if _terminal_press_ms >= 0:
			terminal.request("leave")
		_terminal_press_ms = -1
	elif event.is_action_pressed("move_left"):
		terminal.request("previous")
	elif event.is_action_pressed("move_right"):
		terminal.request("next")
	elif event.is_action_pressed("move_forward"):
		terminal.request("up")
	elif event.is_action_pressed("move_back"):
		terminal.request("down")
	else:
		return false
	return true


## Pulls the lever, once, when E has been down for longer than a tap.
func _pull_if_held(terminal: ContractTerminal) -> void:
	if _terminal_press_ms >= 0 and Time.get_ticks_msec() - _terminal_press_ms > TAP_MS:
		_terminal_press_ms = -1
		terminal.pull()


## For something that takes holding E: calls its held() once E has been down for its
## HOLD_MS. Letting go, looking away or losing the keys before that ends it. A
## HandControl hears of the end too (let_go()), and can end it itself (keeps_hold()).
## A TurnControl has no HOLD_MS: it's held for as long as E is down, as with one of INF.
func hold_interact(target: Node) -> void:
	_hold_target = target
	_hold_ms = Time.get_ticks_msec()


func _update_hold() -> void:
	if _hold_target == null:
		return
	if _keys_taken() or is_blacked_out() or not (bot or Input.is_action_pressed("interact")) \
			or (_hold_target is HandControl and not _hold_target.keeps_hold(self)) \
			or (not turning() and interact_target() != _hold_target):
		_end_hold()
	elif not turning() and Time.get_ticks_msec() - _hold_ms >= _hold_target.HOLD_MS:
		_hold_target.held()
		_end_hold()


func _end_hold() -> void:
	var target := _hold_target
	_hold_target = null
	if target is HandControl:
		target.let_go()


# --- Simulation (owning peer) ------------------------------------------------

func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return
	_head.position = _head_rest  # _smooth_view() shifted it.
	following = null
	_regrip_timer = maxf(_regrip_timer - delta, 0.0)
	_thruster_timer = maxf(_thruster_timer - delta, 0.0)
	_hook_miss_t = maxf(_hook_miss_t - delta, 0.0)
	if _throw_charge >= 0.0:
		_throw_charge += delta
	if bot:
		_bot_tick(delta)
	_update_hold()
	var turret := BallTurret.of(self)
	if _seated and turret != _seated:
		_stand_up()
	if is_blacked_out():
		_blackout_tick(delta)
		_end_tick()
		return
	if turret:
		_sit_tick(turret, delta)
		_end_tick()
		return

	var grip_held := _bot_grip if bot else _pressed("grip")
	if input_locked:
		grip_held = _grip_was_held  # Hold on while the locker is open.
	var at_terminal := using_terminal() != null
	if at_terminal:
		grip_held = false
	if at_terminal and not input_locked:
		_pull_if_held(using_terminal())
	else:
		_terminal_press_ms = -1
	_grip_was_held = grip_held
	_update_grab(grip_held)
	if _gripping and not grip_held:
		_release_grip()
	elif grip_held and not _gripping and _mantle == null and _grab_item == null and _regrip_timer <= 0.0:
		_try_catch()
	var use_held := _bot_use if bot else _pressed("use_item")
	var spray_pushes := _update_spray(use_held)
	var reel_hook := _update_hook(use_held)
	_update_orientation()

	if _gripping and _mantle == null and GameState.gravity_on and _move_input().y < -0.5:
		_start_mantle()
	if _mantle:
		_mantle_tick(delta)
		_end_tick()
		return

	motion_mode = MOTION_MODE_GROUNDED if GameState.gravity_on else MOTION_MODE_FLOATING
	if _gripping:
		_grip_move(delta)
	elif GameState.gravity_on:
		_walk(delta)
	elif at_terminal:
		_hold_still(delta)
	elif _must_follow(reel_hook != null or spray_pushes):
		_push_charge = -1.0
		velocity = grab.follow(following, velocity, delta)
	elif reel_hook:
		_reel(delta, reel_hook)
	elif _can_fly():
		_fly(delta)
	else:
		_drift(delta)
	if spray_pushes and not _gripping and following == null:
		velocity = FireExtinguisher.push(velocity, -_camera.global_basis.z, delta)

	if not GameState.gravity_on:
		velocity = PlayerPush.drift(self, velocity, delta)
	velocity = grab.hold_back(velocity, delta)
	move_and_slide()
	if _gripping or not GameState.gravity_on:
		# Keep only the motion we actually got, so pulling or drifting into a
		# surface doesn't store up speed that comes out on release.
		velocity = get_real_velocity()
	if not GameState.gravity_on and not _gripping and get_slide_collision_count() > 0:
		velocity *= exp(-CONTACT_DAMPING * delta)
	_end_tick()


## In a ball turret: the seat carries the player, and only holding E and the turret's own
## keys do anything.
func _sit_tick(turret: BallTurret, delta: float) -> void:
	if _seated != turret:
		_sit_down(turret)
	velocity = Vector3.ZERO
	_place_in(turret)
	var asked := _bot_leave if bot else _pressed("interact")
	if not asked:
		_seat_leave_armed = true  # Not the press that got in.
	_seat_leave_t = _seat_leave_t + delta if asked and _seat_leave_armed else 0.0
	if _seat_leave_t * 1000.0 >= TAP_MS:
		_seat_leave_t = 0.0
		_seat_leave_armed = false
		turret.request("leave")


func _sit_down(turret: BallTurret) -> void:
	_seated = turret
	_seat_exit = global_position
	_seat_leave_armed = false
	_seat_leave_t = 0.0
	_end_hold()
	_release_grip()
	_grab_item = null
	_mantle = null
	_push_charge = -1.0
	_throw_charge = -1.0
	_update_hook(false)
	grab.let_go()
	_free = false
	_upright_t = -1.0
	print("[player] %s got into a ball turret" % name)


func _stand_up() -> void:
	var yaw := _seated.base_yaw()
	_seated = null
	_bot_leave = false
	global_position = _seat_exit
	velocity = Vector3.ZERO
	reset_look(yaw, 0.0)
	print("[player] %s got out of a ball turret at %s" % [name, _seat_exit.snappedf(0.01)])


## Puts the player in the seat, looking where the guns point.
func _place_in(turret: BallTurret) -> void:
	global_position = turret.feet()
	rotation = Vector3(0.0, turret.base_yaw() + turret.aim.x, 0.0)
	_head.rotation = Vector3(turret.aim.y, 0.0, 0.0)
	_head.position = _head_rest


func _end_tick() -> void:
	_view.tick(Transform3D(Basis.IDENTITY, global_position))
	if _gripping:
		_grip_view.tick(Transform3D(Basis.IDENTITY, _grip_point))
	_write_sync()


func _blackout_tick(delta: float) -> void:
	var was := _blackout_t
	_blackout_t += delta
	velocity = Vector3.ZERO
	if was < BLACKOUT_FADE_S and _blackout_t >= BLACKOUT_FADE_S:
		global_position = _wake_at
		print("[player] %s woke up at %s" % [name, _wake_at.snappedf(0.01)])
	if _blackout_t >= LifeSupport.BLACKOUT_S:
		_blackout_t = -1.0


## Whether the keys don't move the player: a menu is open, or they drive the
## contract terminal.
func _keys_taken() -> bool:
	return input_locked or using_terminal() != null


## Input that reads as nothing while the keys are taken.
func _pressed(action: StringName) -> bool:
	return not _keys_taken() and Input.is_action_pressed(action)


func _just_pressed(action: StringName) -> bool:
	return not _keys_taken() and Input.is_action_just_pressed(action)


func _move_input() -> Vector2:
	if _keys_taken():
		return Vector2.ZERO
	if bot:
		var walking := bot_script == "" or (bot_script == "items" and _bot_time < 2.0)
		return Vector2(0.0, -1.0) if walking else _bot_move
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back")


## Mouse look by `d` radians (x right, y down). Upright, it yaws the body and
## pitches the head within MAX_PITCH. Jetpacking, it turns the head about its
## own axes with no limit.
func _turn(d: Vector2) -> void:
	if _free:
		_head.basis = (_head.basis * Basis(Vector3.UP, -d.x) * Basis(Vector3.RIGHT, -d.y)).orthonormalized()
		return
	rotate_y(-d.x)
	if _upright_t >= 0.0:
		_upright_pitch = clampf(_upright_pitch - d.y, -MAX_PITCH, MAX_PITCH)
	else:
		_head.rotation.x = clampf(_head.rotation.x - d.y, -MAX_PITCH, MAX_PITCH)


## Free orientation while jetpacking (gravity off and not gripping). Leaving it starts the
## ease back upright, and entering it stops that ease where it is. Using the contract
## terminal changes nothing, so the view comes back as it was.
func _update_orientation() -> void:
	var free := has_jetpack and not GameState.gravity_on and not _gripping
	if using_terminal() and not GameState.gravity_on:
		free = _free
	if free and not _free:
		_upright_t = -1.0
	elif _free and not free:
		_start_upright()
	_free = free


## Turns the view by the roll keys while jetpacking, or along the ease back
## upright. Called every drawn frame, so it's as smooth as the mouse.
func _turn_view(delta: float) -> void:
	if _free:
		var roll := 0.0 if using_terminal() else _roll_input()
		if roll != 0.0:
			# Positive rolls left: about the view axis, toward the camera.
			_head.basis = (_head.basis * Basis(Vector3.BACK, roll * ROLL_SPEED * delta)).orthonormalized()
	elif _upright_t >= 0.0:
		_upright_t += delta
		if _upright_t >= UPRIGHT_S:
			_head.rotation = Vector3(_upright_pitch, 0.0, 0.0)
			_upright_t = -1.0
		else:
			var w := smoothstep(0.0, 1.0, _upright_t / UPRIGHT_S)
			_head.quaternion = _upright_from.slerp(Quaternion(Vector3.RIGHT, _upright_pitch), w)


## Begins easing back upright from the free orientation: the body turns to
## face where the view points (the top of the head decides when looking
## straight up or down), and the head eases to a level look at the same pitch.
func _start_upright() -> void:
	var look := _head.global_basis.orthonormalized()
	var fwd := -look.z
	var flat := Vector2(fwd.x, fwd.z)
	if flat.length() < 0.1:
		var ahead := -look.y * signf(fwd.y)
		flat = Vector2(ahead.x, ahead.z)
	rotation = Vector3(0.0, atan2(-flat.x, -flat.y), 0.0)
	_head.global_basis = look
	_upright_from = _head.quaternion
	_upright_pitch = clampf(asin(clampf(fwd.y, -1.0, 1.0)), -MAX_PITCH, MAX_PITCH)
	_upright_t = 0.0


## Roll input, positive to the left. E (roll_right) doesn't roll after a press
## that interacted, until it's let go.
func _roll_input() -> float:
	if bot:
		return _bot_roll
	if input_locked or turning():
		return 0.0
	var right := 0.0 if _roll_right_blocked else Input.get_action_strength("roll_right")
	return Input.get_action_strength("roll_left") - right


## Thrust input in the body's frame: x right, y up, z back.
func _jet_input() -> Vector3:
	var input := _move_input()
	var vertical := 0.0 if bot or input_locked else Input.get_axis("jet_down", "jet_up")
	return Vector3(input.x, vertical, input.y)


func _walk(delta: float) -> void:
	_push_charge = -1.0
	var input := _move_input()
	var target := (transform.basis * Vector3(input.x, 0.0, input.y)).normalized() * WALK_SPEED
	target += PlayerPush.ground(self)
	velocity.x = move_toward(velocity.x, target.x, ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, target.z, ACCELERATION * delta)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif _just_pressed("push"):
		velocity.y = JUMP_VELOCITY


## Zero-g at the contract terminal: soak up the momentum, as a catch does, and stay.
func _hold_still(delta: float) -> void:
	_push_charge = -1.0
	velocity *= exp(-CATCH_DAMPING * delta)


## Whether a crewmate this player is linked with leads (CrewGrab), so this player only
## follows. Doing something that moves the pair takes the lead, unless the crewmate holds
## on to the ship.
func _must_follow(pulled: bool) -> bool:
	following = grab.leader()
	if following:
		var moves := pulled or (_jet_input().length() > 0.01 if _can_fly() else _pulse_wanted())
		if moves and grab.take_lead():
			following = null
	return following != null


## A crewmate in someone's hand can't fly: they have the pulse instead.
func _can_fly() -> bool:
	return has_jetpack and grab.holder() == null


func _pulse_wanted() -> bool:
	return _just_pressed("push") and _thruster_timer <= 0.0


func _drift(_delta: float) -> void:
	_push_charge = -1.0
	if _pulse_wanted():
		var input := _move_input()
		var basis := _camera.global_basis
		var dir := basis * Vector3(input.x, 0.0, input.y)
		if dir.length_squared() < 0.01:
			dir = -basis.z
		velocity = velocity.lerp(dir.normalized() * THRUSTER_SPEED, THRUSTER_BLEND)
		_thruster_timer = THRUSTER_COOLDOWN_S


## Jetpack flight: thrust along the body's own axes at JET_ACCEL, adding speed
## up to JET_MAX_SPEED in that direction. Light damping slows you all the time,
## so letting go of the keys brings you to a stop.
func _fly(delta: float) -> void:
	_push_charge = -1.0
	velocity *= exp(-JET_DAMPING * delta)
	var dir := _camera.global_basis * _jet_input()
	var amount := minf(dir.length(), 1.0)
	if amount > 0.01:
		dir = dir.normalized()
		var room := JET_MAX_SPEED - velocity.dot(dir)
		velocity += dir * clampf(room, 0.0, JET_ACCEL * amount * delta)


## Holds the player at the grip point. On a rail or ladder, WASD moves the grip
## point along it, unless a crewmate linked to this player holds on somewhere too. On
## any other surface it stays where the hand caught.
func _grip_move(delta: float) -> void:
	var cam := _camera.global_transform
	var eyes := cam.origin
	var input := _move_input()
	var forward := -input.y
	var dir := cam.basis.x * input.x - cam.basis.z * forward
	var climb := Vector3.ZERO

	var mate := grab.partner()
	if _grip_rail and not (mate and mate.grab.is_anchored()):
		var axis := _grip_rail.axis(_grip_point)
		# A/D drive the part of the axis along the camera's right, W/S the
		# part along its forward. A ladder runs straight up across your view,
		# so there W/S use the camera's up instead.
		var along := dir.dot(axis)
		if absf(along) < 0.2 and absf(forward) > 0.0:
			var up_along := cam.basis.y.dot(axis) * forward
			if absf(up_along) > absf(along):
				along = up_along
		if absf(along) > 0.05:
			climb = axis * signf(along) * CLIMB_SPEED * minf(input.length(), 1.0)
		_grip_point = _grip_rail.closest_point(eyes + climb * delta)

	var offset := eyes - _grip_point
	var dist := offset.length()
	var spring := Vector3.ZERO
	if dist > HOLD_DISTANCE:
		spring = -offset / dist * minf((dist - HOLD_DISTANCE) * GRIP_SPRING, CLIMB_SPEED)
	elif dist < HOLD_DISTANCE * 0.5 and dist > 0.001:
		spring = offset / dist * minf((HOLD_DISTANCE * 0.5 - dist) * GRIP_SPRING, CLIMB_SPEED)
	velocity = velocity.lerp(climb + spring, 1.0 - exp(-CATCH_DAMPING * delta))

	# Aimed push, in zero-g only (or it would outrun climbing a ladder): hold
	# to charge, release to launch along the view. Gravity coming on drops the charge.
	if GameState.gravity_on:
		_push_charge = -1.0
	elif _just_pressed("push"):
		_push_charge = 0.0
	elif _push_charge >= 0.0:
		_push_charge += delta
		if not Input.is_action_pressed("push"):
			var t := clampf(_push_charge / CHARGE_TIME_S, 0.0, 1.0)
			var speed := lerpf(PUSH_MIN_SPEED, PUSH_MAX_SPEED, t)
			_release_grip()
			velocity = -cam.basis.z * speed
			_regrip_timer = REGRIP_COOLDOWN_S


## Starts and stops the fire extinguisher in hand from the Use input. Returns whether its
## spray should push the player in this frame. Comes before _update_hook(), which notes the
## input for the next frame.
func _update_spray(use_held: bool) -> bool:
	var bottle := held_item() as FireExtinguisher
	if bottle == null:
		return false
	if not use_held:
		bottle.request_spray(false)
	elif not _use_was_held:
		bottle.request_spray(true)
	return bottle.is_spraying() and not GameState.gravity_on


## Fires, holds and detaches the grappling hook in hand from the Use input.
## Returns the hook when its line should reel the player in this frame.
func _update_hook(use_held: bool) -> GrapplingHook:
	var pressed := use_held and not _use_was_held
	_use_was_held = use_held
	var hook := held_item() as GrapplingHook
	if hook == null:
		return null
	if GameState.gravity_on or not use_held:
		hook.release_line()
		return null
	if pressed and not hook.is_attached():
		if not hook.fire(_camera.global_position, -_camera.global_basis.z):
			_hook_miss_t = 1.0
	return hook if hook.is_attached() else null


## Zero-g, drifting with the hook's line attached and Use held: steer toward
## the anchor at up to REEL_SPEED, easing to a stop REEL_STOP short of it.
func _reel(delta: float, hook: GrapplingHook) -> void:
	_push_charge = -1.0
	var to := hook.anchor() - _camera.global_position
	var dist := to.length()
	var target := Vector3.ZERO
	if dist > 0.001:
		var speed := clampf((dist - GrapplingHook.REEL_STOP) * GrapplingHook.REEL_EASE,
			0.0, GrapplingHook.REEL_SPEED)
		target = to / dist * speed
	velocity = velocity.lerp(target, 1.0 - exp(-GrapplingHook.REEL_RESPONSE * delta))


## With gravity on, at the top of a ladder: if nothing is under the feet and
## there's floor just ahead, below the eyes, with room to stand and a clear way
## there, start climbing onto it (_mantle_tick() does the rest).
func _start_mantle() -> void:
	var feet := global_position
	if not _ray(feet + Vector3.UP * 0.1, feet + Vector3.DOWN * 0.3, LAYER_WORLD).is_empty():
		return  # Standing on something already: just walk.
	var ahead := -global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	var eyes := _camera.global_position
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = $CollisionShape3D.shape
	params.collision_mask = LAYER_WORLD
	for reach: float in MANTLE_REACHES:
		var probe := eyes + ahead * reach + Vector3.UP * 0.3
		# The ledge must be on our side of any wall. (CSG collision is a hollow
		# shell, so a probe inside a wall would find the floor under it.)
		if not _ray(eyes, probe, LAYER_WORLD).is_empty():
			return
		var hit := _ray(probe, probe + Vector3.DOWN * 2.5, LAYER_WORLD)
		if hit.is_empty() or hit.normal.y < 0.7 or hit.collider is GripRail:
			continue
		var floor_y: float = hit.position.y
		if floor_y < feet.y - 0.6 or floor_y >= eyes.y:
			continue
		# The floor we just climbed off, seen past an open ladder, isn't a ledge.
		if floor_y < feet.y and not _ray(feet + Vector3.UP * 0.1,
				Vector3(feet.x, floor_y - 0.1, feet.z), LAYER_WORLD).is_empty():
			continue
		var target := Vector3(probe.x, floor_y + 0.05, probe.z)
		params.transform = Transform3D(Basis.IDENTITY, target + Vector3.UP * 0.9)
		if not get_world_3d().direct_space_state.intersect_shape(params, 1).is_empty():
			continue
		_mantle = _mantle_path(feet, target)
		if _mantle:
			_mantle_at = 0.0
			_mantle_speed = clampf(velocity.y, 0.0, MANTLE_SPEED)
			_mantle_safe = feet
			_push_charge = -1.0
			return


## The way for the feet from `from` to over `to`: up, round a corner, and forward.
## Null if the ship is in the way.
func _mantle_path(from: Vector3, to: Vector3) -> Curve3D:
	for lift: float in MANTLE_LIFTS:
		var top := Vector3(from.x, maxf(from.y, to.y + lift), from.z)
		var end := Vector3(to.x, top.y, to.z)
		var ahead := (end - top).normalized()
		var corner := minf(MANTLE_CORNER, top.y - from.y)
		var path := Curve3D.new()
		path.bake_interval = 0.02
		path.add_point(from)
		if corner > 0.01:
			# Handles this long make the corner close to a quarter circle.
			var handle := corner * 0.55
			if corner < top.y - from.y - 0.001:
				path.add_point(top + Vector3.DOWN * corner, Vector3.ZERO, Vector3.UP * handle)
			else:  # The corner starts right here. A second point in one place has no direction.
				path.set_point_out(0, Vector3.UP * handle)
			path.add_point(top + ahead * corner, -ahead * handle)
		path.add_point(end)
		var length := path.get_baked_length()
		var steps := ceili(length / 0.1)
		var clear := true
		for i in range(1, steps + 1):
			if not _fits(path.sample_baked(length * i / steps), true):
				clear = false
				break
		if clear:
			return path
	return null


## One tick of the climb. It speeds up from the climbing speed and slows to a
## stop, or to a walk while W is held. The path was clear of the ship when it
## started, and the uprights of the ladder don't stop it. If gravity goes off, it
## ends as soon as the body is clear of them, and the player drifts on from there.
func _mantle_tick(delta: float) -> void:
	var left := _mantle.get_baked_length() - _mantle_at
	var walking := _move_input().y < -0.5
	var end_speed := WALK_SPEED if walking else 0.0
	_mantle_speed = minf(minf(_mantle_speed + MANTLE_ACCEL * delta, MANTLE_SPEED),
		sqrt(end_speed * end_speed + 2.0 * MANTLE_ACCEL * left))
	_mantle_at += minf(_mantle_speed * delta, left)
	var to := _mantle.sample_baked(_mantle_at)
	if not _fits(to, true):
		# Something is in the way after all.
		global_position = _mantle_safe
		velocity = Vector3.ZERO
		_end_mantle()
		return
	velocity = (to - global_position) / delta
	global_position = to
	if _fits(to, false):
		_mantle_safe = to
		if not GameState.gravity_on:
			velocity = velocity.limit_length(CLIMB_SPEED)
			_end_mantle()
			return
	if _gripping and _camera.global_position.distance_to(_grip_point) > MANTLE_LET_GO:
		_release_grip()
	if _mantle_at >= _mantle.get_baked_length() - 0.001:
		velocity = velocity.limit_length(end_speed)
		_end_mantle()


func _end_mantle() -> void:
	_mantle = null
	_release_grip()
	_regrip_timer = REGRIP_COOLDOWN_S


## Whether the body, a little slimmer so that touching a wall is fine, is clear of
## the ship with its feet at `feet`. `past_rails` ignores rails.
func _fits(feet: Vector3, past_rails: bool) -> bool:
	var body: CapsuleShape3D = $CollisionShape3D.shape
	var slim := CapsuleShape3D.new()
	slim.radius = body.radius - 0.03
	slim.height = body.height - 0.06
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = slim
	params.collision_mask = LAYER_WORLD
	params.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * body.height * 0.5)
	for hit in get_world_3d().direct_space_state.intersect_shape(params):
		if not (past_rails and hit.collider is GripRail):
			return false
	return true


func _try_catch() -> void:
	var hit := _grip_query()
	if not hit.is_empty() and GameState.gravity_on and not hit.collider is GripRail:
		hit = {}  # With gravity on, only rails can be gripped.
	if _grab_armed and held_item() == null and not grab.is_busy():
		var found := _grab_target(hit)
		if found is Item:
			_grab(found)
			return
		elif found is Player:
			_hand_was_full = true  # A denial can land before the next check.
			grab.ask(found.peer_id())
			return
	if hit.is_empty():
		return
	var rail := hit.collider as GripRail
	_gripping = true
	_grip_rail = rail
	_grip_point = rail.closest_point(hit.position) if rail else hit.position
	_grip_normal = hit.normal
	grab.take_lead(true)
	if bot:
		print("[player] %s gripped %s" % [name, "rail" if rail else "surface"])


## The loose item, or with gravity off the crewmate, that the grip ray reaches before
## `grip_hit` (the rail or surface Grip would catch, or {}), or null.
func _grab_target(grip_hit: Dictionary) -> Node3D:
	var from := _camera.global_position
	var to := from - _camera.global_basis.z * REACH
	var mask := LAYER_ITEMS if GameState.gravity_on else LAYER_ITEMS | LAYER_PLAYERS
	var found: Node3D = null
	var at := Vector3.ZERO
	var hit := _ray(from, to, LAYER_WORLD | mask)
	if not hit.is_empty():
		found = _grabbable(hit.collider)
		at = hit.position
	if found == null:
		# A near miss still grabs, unless a wall is between us and what it hit.
		var swept := _sphere_cast(from, to, INTERACT_ASSIST_RADIUS, mask)
		if not swept.is_empty() and _ray(from, swept.position, LAYER_WORLD).is_empty():
			found = _grabbable(swept.collider)
			at = swept.position
	if found == null:
		return null
	if not grip_hit.is_empty() and from.distance_to(grip_hit.position) < from.distance_to(at):
		return null
	return found


## What Grip would grab by touching `target`: a loose item, a crewmate, or the crewmate
## who holds or wears that item. Or null.
func _grabbable(target: Object) -> Node3D:
	if _is_grabbable(target):
		return target
	if GameState.gravity_on:
		return null
	var mate := target as Player
	if target is Item and target.state() in [Item.State.HELD, Item.State.WORN]:
		mate = find(get_tree(), target.holder())
	if mate == null or mate == self or mate.grab.partner() or grab.partner():
		return null
	return mate


func _is_grabbable(target: Object) -> bool:
	return target is Item and target.state() == Item.State.LOOSE


## Predicts the pickup; the host confirms or denies it (see Item).
func _grab(item: Item) -> void:
	_grab_item = item
	_hand_was_full = true  # A denial can land before the next check.
	item.request_pickup(true)
	print("[player] %s grabbed %s" % [name, item.name])


## Lets go of a grabbed item when Grip is let go, and forgets it when it left
## the hand some other way (denied, socketed, thrown, handed over). A grabbed crewmate
## goes the same way.
func _update_grab(grip_held: bool) -> void:
	if not grip_held:
		_grab_armed = true
		grab.let_go()
	if _grab_item:
		if not is_instance_valid(_grab_item) or _grab_item.state() != Item.State.HELD \
				or _grab_item.holder() != peer_id():
			_grab_item = null
		elif not grip_held:
			var item := _grab_item
			_grab_item = null
			item.request_release(hand_transform(), velocity)
			print("[player] %s let go of %s" % [name, item.name])
	var full := held_item() != null or grab.is_busy()
	if _hand_was_full and not full and grip_held:
		_grab_armed = false
	_hand_was_full = full


## Owning peer: what the hand held on to is gone, like a door that opened (V2Doors).
func lose_grip() -> void:
	if _gripping:
		_release_grip()


func _release_grip() -> void:
	_gripping = false
	_grip_rail = null
	_push_charge = -1.0


func _throw() -> void:
	var item := held_item()
	var t := clampf(_throw_charge / CHARGE_TIME_S, 0.0, 1.0)
	_throw_charge = -1.0
	if item == null:
		return
	var speed := lerpf(THROW_MIN_SPEED, THROW_MAX_SPEED, t)
	item.request_release(hand_transform(), velocity - _camera.global_basis.z * speed)


func _interact() -> void:
	if _grab_item:
		print("[player] %s carries %s" % [name, _grab_item.name])
		_grab_item = null
		return
	var target := interact_target()
	var item := held_item()
	var empty := item == null and not grab.is_busy()
	if target is ItemSocket:
		if item and target.accepts(item) and target.shown_occupant() == null:
			item.request_insert(target)
		elif empty and target.shown_occupant() and not target.is_locked():
			target.shown_occupant().request_pickup()
		elif empty and target is CrateSocket:
			target.interact(self)
	elif target is Item:
		if empty and target.state() != Item.State.HELD and not target.is_locked():
			target.request_pickup()
	elif target is Player:
		if item and target.held_item() == null and target.grab.target == 0:
			item.request_pass(target.peer_id())
	elif target and target.has_method("interact"):
		target.interact(self)
	elif target == null:
		if item and item.wearable:
			item.request_wear()
		elif empty and worn_item():
			worn_item().request_pickup()


## What E would act on right now, or null.
func interact_target() -> Object:
	var from := _camera.global_position
	var to := from - _camera.global_basis.z * REACH
	var hit := _ray(from, to, LAYER_WORLD | LAYER_PLAYERS | LAYER_ITEMS)
	if not hit.is_empty() and _is_interactable(hit.collider):
		return hit.collider
	var mask := LAYER_ITEMS | (LAYER_PLAYERS if held_item() else 0)
	# What's in our own hand is near enough to the middle to get in the way.
	hit = _sphere_cast(from, to, INTERACT_ASSIST_RADIUS, mask, held_item())
	if not hit.is_empty() and _is_interactable(hit.collider):
		return hit.collider
	return null


func _is_interactable(target: Object) -> bool:
	if target is Item:
		var carried: bool = target.state() == Item.State.HELD or target.state() == Item.State.WORN
		return not carried or target.holder() == peer_id()
	return target is ItemSocket or target is Player or target.has_method("interact")


## Ray first, then a fattened sweep so a near miss on a rail still catches.
func _grip_query() -> Dictionary:
	var from := _camera.global_position
	var to := from - _camera.global_basis.z * REACH
	var mask := LAYER_WORLD | GripRail.LAYER_HANDHOLD
	var hit := _ray(from, to, mask)
	if hit.is_empty() or (GameState.gravity_on and not hit.collider is GripRail):
		var swept := _sphere_cast(from, to, GRIP_ASSIST_RADIUS, mask)
		if not swept.is_empty() and (hit.is_empty() or swept.collider is GripRail):
			hit = swept
	return hit


func _ray(from: Vector3, to: Vector3, mask: int) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, mask, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)


## Sweeps a sphere from `from` to `to` and returns {collider, position, normal}
## for the first contact, or {}. It passes through `ignored`.
func _sphere_cast(from: Vector3, to: Vector3, radius: float, mask: int, ignored: Item = null) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = radius
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.collision_mask = mask
	params.exclude = [get_rid(), ignored.get_rid()] if ignored else [get_rid()]
	params.transform = Transform3D(Basis.IDENTITY, from)
	params.motion = to - from
	var fractions := space.cast_motion(params)
	if fractions.is_empty() or fractions[1] >= 1.0:
		return {}
	params.transform.origin = from + (to - from) * fractions[1]
	params.motion = Vector3.ZERO
	var info := space.get_rest_info(params)
	if info.is_empty():
		return {}
	var collider := instance_from_id(info.collider_id)
	return {"collider": collider, "position": info.point, "normal": info.normal}


func _write_sync() -> void:
	sync_position = global_position
	sync_velocity = velocity
	sync_yaw = rotation.y
	sync_head = _head.quaternion
	sync_free = _free
	sync_gripping = _gripping
	# Crewmates see the palm lifted off a wall, so it doesn't sink into the panels
	# there, which have no collision.
	sync_grip_point = _grip_point if _grip_rail else _grip_point + _grip_normal * ShipKit.PANEL_DEPTH
	sync_tow = following.peer_id() if following else 0
	sync_tow_offset = global_position - following.global_position if following else Vector3.ZERO
	sync_tow_rank = grab.rank()
	var lift := CargoLift.find(get_tree())
	sync_lift = global_position.y - lift.platform_y() if lift and lift.carries(global_position) else NO_LIFT


# --- Presentation (every peer) ----------------------------------------------

func _process(delta: float) -> void:
	update_view(delta)
	var mate := grab.held()
	if mate:
		mate.update_view(delta)  # The hand goes to where they are in this frame.
	# Our own body is never built, and as a session ends we briefly stop being
	# our own player's authority.
	if _crew.is_built():
		_pose_crew(delta)
	_grip_marker.visible = is_gripping()
	if _grip_marker.visible:
		_grip_marker.global_position = _shown_grip_point() if is_multiplayer_authority() \
			else sync_grip_point


## Places the head and body for this frame, once a frame: whoever is drawn from this
## player's position may need it before this player's own _process().
func update_view(delta: float) -> void:
	if _view_frame == Engine.get_process_frames():
		return
	_view_frame = Engine.get_process_frames()
	var turret := BallTurret.of(self)
	collision_layer = 0 if turret else LAYER_PLAYERS
	collision_mask = 0 if turret else LAYER_WORLD
	if turret:
		if is_multiplayer_authority() and _seated != turret:
			_sit_down(turret)  # Before it's moved: this is where it got in.
		# The seat is where the turret draws it in this frame, on every peer.
		turret.update_view(delta)
		_place_in(turret)
		_placed = global_position
		_slip = Vector3.ZERO
	elif is_multiplayer_authority():
		if not is_blacked_out():
			_turn_view(delta)
		_smooth_view()
		if _terminal_view:  # A crewmate's has none, and can come here as a session ends.
			_terminal_view.follow(_camera, using_terminal(), delta)
	else:
		var blend := 1.0 - exp(-REMOTE_SMOOTHING * delta)
		_place_remote(delta, blend)
		rotation.y = lerp_angle(rotation.y, sync_yaw, blend)
		_head.quaternion = _head.quaternion.slerp(sync_head, blend)
	var free := turret != null or (_free if is_multiplayer_authority() else sync_free)
	_body_follow = move_toward(_body_follow, 1.0 if free else 0.0, delta / UPRIGHT_S)
	_pose_body()


## Moves a crewmate toward their last replicated position, or, while they follow a
## crewmate they're linked with (CrewGrab), toward their place beside that one as drawn
## here. Neither lags behind the other then. A change between the two doesn't show as a
## jump: the difference eases away.
func _place_remote(delta: float, blend: float) -> void:
	var lead: Player = null
	if sync_tow != 0:
		lead = grab.partner()
		if lead and (lead.peer_id() != sync_tow or lead.sync_tow == peer_id()):
			lead = null
	var from := Vector3.ZERO
	var goal := _expected_position()
	# Not past where they're expected to stop.
	var speed := sync_velocity if _carrying else Vector3.ZERO
	if lead:
		lead.update_view(delta)
		from = lead.drawn_position()
		goal = sync_tow_offset
		speed = Vector3.ZERO
	var by := sync_tow if lead else 0
	if by != _placed_by:
		_placed_by = by
		_placed = goal
		_slip = global_position - from - goal
		if _slip.length() > REMOTE_SNAP_DISTANCE:
			_slip = Vector3.ZERO
	elif _placed.distance_to(goal) > REMOTE_SNAP_DISTANCE:
		_placed = goal
		_slip = Vector3.ZERO
	elif not lead and _placed.distance_to(goal) > REMOTE_EASE_DISTANCE:
		_slip += _placed - goal
		_placed = goal
	else:
		_placed = (_placed + speed * delta).lerp(goal, blend)
	# Quicker where it would draw them in a wall. Not at once: that's a jump, for example on
	# the way round a deck's edge.
	var in_wall := not lead and _free_share(_placed, _slip) < 1.0
	_slip *= exp(-(SLIP_EASE_IN_WALL if in_wall else SLIP_EASE) * delta)
	global_position = from + _placed + _slip
	if sync_lift != NO_LIFT:
		# Their place is a moment old, but the platform is where it is now on every peer.
		var lift := CargoLift.find(get_tree())
		if lift:
			global_position.y = lift.platform_y() + sync_lift


## Where a crewmate should be by now: their last replicated position, carried on along
## their velocity for as long as it's been, up to REMOTE_CARRY_S or the first wall.
## Positions are sent unreliably, so some never come, whatever the transport.
func _expected_position() -> Vector3:
	var age := (Time.get_ticks_msec() - _sample_ms) / 1000.0
	var move := sync_velocity * minf(age, REMOTE_CARRY_S)
	_carrying = age < REMOTE_CARRY_S
	var free := _free_share(sync_position, move)
	if free < 1.0:
		_carrying = false
	return sync_position + move * free


## How much of `move` a body with its feet at `from` can make before it meets the ship, 0 to 1.
func _free_share(from: Vector3, move: Vector3) -> float:
	if move.length() < 0.01:
		return 1.0
	# A bit thinner than the body, so the floor and the walls it touches don't stop it.
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.7
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.transform = Transform3D(Basis.IDENTITY, from + Vector3.UP * 0.9)
	params.motion = move
	params.collision_mask = LAYER_WORLD
	return get_world_3d().direct_space_state.cast_motion(params)[0]


## Shifts the head to where the body is between the last two physics ticks.
func _smooth_view() -> void:
	var shown := _view.shown(Transform3D(Basis.IDENTITY, global_position)).origin
	_head.position = _head_rest + global_basis.inverse() * (shown - global_position)


func _shown_grip_point() -> Vector3:
	return _grip_view.shown(Transform3D(Basis.IDENTITY, _grip_point)).origin


## Turns the body, and the tank on its back, about the eyes to follow the head
## as far as _body_follow says: upright at 0, the head's whole orientation at
## 1. Only the look is turned: the collision capsule stays upright.
func _pose_body() -> void:
	var tilt := Basis(Quaternion.IDENTITY.slerp(_head.quaternion, _body_follow))
	_body.transform = Transform3D(tilt, _head.position + tilt * (_body_rest - _head_rest))


## Poses a crewmate's visible body from what this peer knows about them. First
## match wins: blacked out, gripping, jetpacking, drifting, walking, standing.
func _pose_crew(delta: float) -> void:
	var item := held_item()
	var mate := grab.held()
	var busy := item != null or mate != null
	var air := LifeSupport.find(get_tree())
	var limp: bool = air != null and air.breathing_of(peer_id())[0] == LifeSupport.Source.BLACKOUT
	var turret := BallTurret.of(self)
	if turret:
		item = null  # It's stowed in the room.
		busy = false
	var pose := "stand"
	var speed := 0.0
	_crew.reach.clear()
	_crew.holds.clear()
	_crew.steps.clear()
	_crew.swing_goal = Vector3.ZERO
	if limp:
		pose = "collapsed" if GameState.gravity_on else "out"
	elif turret:
		pose = "sit"
	elif sync_gripping:
		pose = "grip"
	elif sync_free:
		pose = "fly"
	elif not GameState.gravity_on:
		pose = "drift"
	else:
		speed = Vector2(sync_velocity.x, sync_velocity.z).length()
	var walking := speed > WALK_POSE_SPEED
	_crew.stride = fmod(_crew.stride + speed / STRIDE_LENGTH * TAU * delta, TAU) if walking else 0.0
	_crew.stride_size = move_toward(_crew.stride_size, 0.26 if walking else 0.0, delta)
	if item and not limp:
		_crew.reach[&"hand_r"] = _palm_on(item)
		_crew.holds[&"hand_r"] = CrewGrip.on_item(item, hand_transform())
	elif mate and not limp:
		_crew.reach[&"hand_r"] = mate.harness_toward(_head.global_position + Vector3.DOWN * 0.5)
		_crew.holds[&"hand_r"] = {"along": Vector3.UP}
	if turret and not limp:
		_sit_limbs(turret)
	if _crew.figure:
		_pose_hold(pose, limp, busy, delta)
	elif pose == "grip":
		if _grip_hand == &"":
			# The nearer hand, or the free one.
			var on_right := _crew.to_local(sync_grip_point).x < 0.0
			_grip_hand = &"hand_r" if on_right and not busy else &"hand_l"
		elif busy and _grip_hand == &"hand_r":
			_grip_hand = &"hand_l"
		_crew.reach[_grip_hand] = sync_grip_point
	else:
		_grip_hand = &""
	if _crew.figure and not limp and not turret:
		_reach_control(busy)
		_feel_bumps(delta)
	else:
		_bump.clear()
	# Thrust is what the velocity gains beyond what the damping takes away.
	_shown_velocity = _shown_velocity.lerp(sync_velocity, 1.0 - exp(-8.0 * delta))
	var push := (sync_velocity - _shown_velocity) * 8.0 + sync_velocity * JET_DAMPING
	_crew.thrust = clampf(push.length() / JET_ACCEL, 0.0, 1.0) if sync_free and has_jetpack else 0.0
	_crew.look_basis = _head.global_basis * Basis(Vector3.UP, PI)
	_crew.set_gear(worn_item() is AirTank, has_jetpack)
	_crew.talk = 0.0 if limp else Voice.mouth_of(peer_id())
	_crew.tick(delta, pose)
	# What's on the back leans with the body.
	_back.global_transform = _crew.body_transform() * _back_rest
	var camera := get_viewport().get_camera_3d()
	_body.visible = camera == null \
		or camera.global_position.distance_to(_head.global_position) > HIDE_DISTANCE


## Both hands on the turret's grips and both feet on its rests.
func _sit_limbs(turret: BallTurret) -> void:
	for right: bool in [true, false]:
		var hand := &"hand_r" if right else &"hand_l"
		_crew.reach[hand] = turret.grip_place(right)
		_crew.holds[hand] = turret.grip_hold()
		var foot := &"foot_r" if right else &"foot_l"
		var rest := turret.foot_place(right)
		if _crew.figure:
			_crew.steps[foot] = {"at": rest, "facing": turret.facing()}
		else:
			_crew.reach[foot] = rest


## How a crewmate of one of the species holds on, moves along what they hold and pushes off.
func _pose_hold(pose: String, limp: bool, busy: bool, delta: float) -> void:
	if limp:
		_hold.drop()
	elif pose == "grip":
		# The grip point came with a position, and the body is drawn a bit further on.
		_hold.hold(_crew, delta, sync_grip_point, global_position - sync_position, busy, GameState.gravity_on)
	elif busy and _hold.hand == &"hand_r":
		_hold.drop()
	else:
		_hold.let_go(_crew, delta, sync_velocity, GameState.gravity_on)
	_grip_hand = _hold.hand


## Puts a free hand on the control this player holds, if there's one.
func _reach_control(busy: bool) -> void:
	var control := HandControl.held_by(get_tree(), peer_id())
	var hand := &"hand_l" if busy or _grip_hand == &"hand_r" else &"hand_r"
	if control and hand != _grip_hand:
		_crew.reach[hand] = control.hand_place()
		_crew.holds[hand] = control.hand_hold()


## Shows it when this crewmate touches another. Not whoever they hold or are held by, and not
## someone lying on the floor.
func _feel_bumps(delta: float) -> void:
	var others: Array[Dictionary] = []
	var partner := grab.partner()
	var air := LifeSupport.find(get_tree())
	for other: Player in get_tree().get_nodes_in_group("players"):
		if other == self or other == partner:
			continue
		if GameState.gravity_on and air and air.breathing_of(other.peer_id())[0] == LifeSupport.Source.BLACKOUT:
			continue
		other.update_view(delta)
		others.append({"id": other.peer_id(), "at": other.drawn_position(), "velocity": other.current_velocity(),
			"low": other._on_body(TORSO_LOW), "high": other._on_body(TORSO_HIGH)})
	_bump.tick(_crew, delta, drawn_position(), current_velocity(), others, GameState.gravity_on)


## A point in the middle of the body as it's drawn, `high` above its feet.
func _on_body(high: float) -> Vector3:
	return _body.to_global(Vector3.UP * (high - _body_rest.y))


## Where a crewmate whose shoulder is at `shoulder` takes hold of this player: the harness,
## on the near side of the chest.
func harness_toward(shoulder: Vector3) -> Vector3:
	var chest := _on_body(HARNESS)
	if _crew.figure and _crew.figure.limp:
		chest = _crew.body_transform() * Vector3(0, HARNESS, 0)  # Wherever that ended up.
	return chest + chest.direction_to(shoulder) * CHEST_DEPTH


## Whether a crewmate is drawn limp, and how far their waist is from their middle, for logs.
func describe_limp() -> String:
	if _crew.figure == null or _crew.figure.limp == null:
		return "no"
	return "yes %.2f m off" % _crew.figure.limp.points[SuitLimp.WAIST].distance_to(_crew.to_global(CrewBody.MIDDLE))


## Where the right palm goes to hold `item`.
func _palm_on(item: Item) -> Vector3:
	return hand_transform() * item.palm_offset()


## Read by the HUD for the local player.
func hud_state() -> Dictionary:
	var hint := ""
	var target := interact_target()
	var item := held_item()
	var empty := item == null and not grab.is_busy()
	var grabs := _grab_target(_grip_query()) as Player if empty and not GameState.gravity_on else null
	if target is ItemSocket:
		hint = target.interact_hint()
		if item and target.accepts(item) and target.shown_occupant() == null:
			hint = "E: %s" % target.insert_hint(item)
		elif empty and target.shown_occupant():
			hint = ("%s" if target.is_locked() else "E: %s") % target.take_hint(target.shown_occupant())
	elif target is Item and empty:
		hint = ("%s" if target.is_locked() else "E: %s") % target.pickup_hint()
		if _is_grabbable(target):
			hint += " · LMB: grab"
	elif grabs:
		hint = "LMB: grab %s" % crew_name(grabs.peer_id())
	elif target is Player and item:
		hint = "E: hand %s to %s" % [item.display_name, crew_name(target.peer_id())]
	elif turning():
		hint = turning().hold_hint()
	elif target is FlightLever or target is HandControl:
		hint = target.hold_hint()
	elif target and target.has_method("interact_hint"):
		var works: bool = not target.has_method("can_interact") or target.can_interact()
		hint = ("E: %s" if works else "%s") % target.interact_hint()
	elif target == null and item and item.wearable and not _free:
		hint = "E: put on %s" % item.display_name
	elif not _gripping and _grip_hint_available():
		hint = "LMB: grip"

	var status := PackedStringArray()
	if using_terminal():
		hint = ""
		status.append("Contract terminal · A/D browse · W/S map, list, shop · E step away")
		status.append(using_terminal().lever_hint())
	elif view_is_away():
		hint = ""
	elif _gripping:
		status.append("Gripping %s%s" % ["rail · WASD pull" if _grip_rail else "surface",
			"" if GameState.gravity_on else " · hold Space to push"])
	elif not GameState.gravity_on and _can_fly():
		status.append("Jetpack %.1f m/s · WASD Space Ctrl thrust · Q/E roll" % velocity.length())
	elif not GameState.gravity_on:
		status.append("Drifting %.1f m/s · Thruster %s" % [velocity.length(),
			"ready (Space)" if _thruster_timer <= 0.0 else "charging"])
	var hook := item as GrapplingHook
	if hook:
		if GameState.gravity_on:
			status.append("Grappling hook: works in zero-g only")
		elif hook.is_attached():
			status.append("Line attached %.1f m · hold RMB to reel in · let go to detach" % (
				hook.anchor().distance_to(_camera.global_position)))
		elif _hook_miss_t > 0.0:
			status.append("Hook missed (range %.0f m)" % GrapplingHook.RANGE)
		else:
			status.append("Grappling hook ready · RMB to fire (%.0f m)" % GrapplingHook.RANGE)
	var bottle := item as FireExtinguisher
	if bottle:
		if bottle.is_empty():
			status.append("Fire extinguisher is empty · its bracket fills it up")
		else:
			status.append("Fire extinguisher %d%% · hold RMB to spray%s" % [ceili(bottle.charge * 100.0),
				"" if GameState.gravity_on or _gripping else ", which pushes you back"])
	if item and item == _grab_item:
		status.append("Grabbing %s · let go of LMB to release · E to keep holding" % item.display_name)
	elif grab.held():
		status.append("Holding %s · let go of LMB to release" % crew_name(grab.held().peer_id()))
	elif item:
		status.append("Holding %s · %s" % [item.display_name, item.hold_hint()])
	var by := grab.holder()
	if by:
		status.append("%s has hold of you" % crew_name(by.peer_id()))
	var turret := BallTurret.of(self)
	if turret:
		hint = ""
		status = PackedStringArray(["Ball turret · mouse aims · LMB fires · hold E to get out"])
	var worn := worn_item()
	if worn:
		status.append("Wearing %s (%s)%s" % [worn.display_name, worn.detail(),
			"" if item or _free else " · E with empty hands to take it off"])
	if view_is_away():
		status = status.slice(0, 2) if using_terminal() else PackedStringArray()  # There's only room for those.
	var charge := -1.0
	if _terminal_press_ms >= 0:
		charge = clampf(float(Time.get_ticks_msec() - _terminal_press_ms) / TAP_MS, 0.0, 1.0)
	elif _hold_target and not turning() and _hold_target.HOLD_MS < INF:
		charge = clampf(float(Time.get_ticks_msec() - _hold_ms) / _hold_target.HOLD_MS, 0.0, 1.0)
	elif _push_charge >= 0.0:
		charge = clampf(_push_charge / CHARGE_TIME_S, 0.0, 1.0)
	elif _throw_charge >= 0.0:
		charge = clampf(_throw_charge / CHARGE_TIME_S, 0.0, 1.0)
	return {"hint": hint, "status": "\n".join(status), "charge": charge, "at_screen": view_is_away(),
		"blackout": blackout_alpha()}


func _grip_hint_available() -> bool:
	var hit := _grip_query()
	return not hit.is_empty() and (not GameState.gravity_on or hit.collider is GripRail)


# --- Smoke-test bot ------------------------------------------------------------

func _bot_tick(delta: float) -> void:
	if bot_script == "" or (bot_script == "items" and _bot_time < 10.0):
		rotate_y(BOT_TURN_RATE * delta)
	if bot_script == "":
		return
	_bot_time += delta
	_bot_waited += delta
	var steps := _bot_steps()
	if _bot_step < steps.size() and steps[_bot_step][0] is String:
		_bot_wait_tick(steps[_bot_step])
		return
	while _bot_step < steps.size() and not steps[_bot_step][0] is String and _bot_time >= steps[_bot_step][0]:
		print("[bot] step %d" % _bot_step)
		steps[_bot_step][1].call()
		_bot_step += 1


## Takes a waiting step once what it waits for is true. At most one a frame, so what
## each one changes is drawn and logged before the next.
func _bot_wait_tick(step: Array) -> void:
	if Network.is_in_session() and not _bot_arrived():
		_bot_ask_host.rpc_id(1, global_position)
	if Engine.get_process_frames() == _bot_step_frame:
		return
	if step[1].call():
		print("[bot] step %d: %s" % [_bot_step, step[0]])
		_bot_step_frame = Engine.get_process_frames()
		_bot_step += 1
		_bot_waited = 0.0
		step[2].call()
	elif _bot_waited > BOT_WAIT_LIMIT_S * (2.0 if CargoLift.find(get_tree()) else 1.0):
		print("[bot] %s gave up at step %d, waiting for: %s" % [bot_script, _bot_step, step[0]])
		_bot_step = 1 << 30
		get_tree().quit()


## Steps for the current bot_script, in order. Each is [time since spawn, action], or
## [what it waits for, whether that's true, action], which takes as long as it takes. A
## script with both sets _bot_time after waiting, so that its later times count from there.
func _bot_steps() -> Array:
	match bot_script:
		"host":
			# Late joiners connect during each state (timed in session_test.sh).
			return [
				[0.5, func() -> void: GameState.request_gravity(false)],
				[1.0, func() -> void: _bot_teleport(Vector3(-3.0, 0.1, -2.0))],
				[1.5, func() -> void: _bot_item().request_pickup()],               # held
				[8.0, func() -> void: _bot_teleport(Vector3(22.8, 12.1, 0.0))],
				[8.5, func() -> void: _bot_item().request_insert(ItemSocket.find(get_tree(), "TankSocket"))],
				[16.0, func() -> void: _bot_item().request_pickup()],
				[16.5, func() -> void: _bot_teleport(Vector3(-2.0, 1.0, 0.0))],
				[17.0, func() -> void: _bot_item().request_release(hand_transform(), Vector3(0.3, 0, 0))],
				[32.0, func() -> void: get_tree().quit()],                         # host quits
			]
		"mantle":
			var climb := func() -> void:
				# Low enough for the host to see the hand on the ladder for a while.
				_bot_aim(Vector3(18.2, 8.8, 0.1), -PI / 2.0)
				_bot_grip = true
				_bot_move = Vector2(0, -1)
			var stop := func() -> void:
				_bot_grip = false
				_bot_move = Vector2.ZERO
			return [
				[1.0, climb], [2.4, stop],
				[3.4, climb], [4.8, stop],
				[5.8, climb], [7.2, stop],
				[9.2, func() -> void: get_tree().quit()],
			]
		"pace":
			var steps: Array = []
			for i in CrewLook.MAX_NUMBER:
				steps.append([1.0 + i * PACE_ASK_S, func() -> void:
					if i % PACE_LAP == 0:
						_bot_aim(Vector3(-5.0, 0.05, 0.0), -PI / 2.0)
						_bot_move = Vector2(0, -1)
					# A reliable request, which tells the host how long it took to come.
					request_look(CrewLook.mine.merged({"number": i + 1}, true))])
			return steps
		"holder":
			return [
				[3.0, func() -> void: _bot_teleport(_bot_item().global_position + Vector3(0, -1.0, 1.0))],
				[3.5, func() -> void: _bot_item().request_pickup()],
				[6.0, func() -> void: get_tree().quit()],                          # leave mid-carry
			]
		# Jerry-Rig sequences for tools/emergency_test.sh, whose host fails the
		# recycler 4 s in, with --air-scale=0.1 (cabin air lasts 12 s).
		"repair":
			var socket := func() -> ItemSocket: return ItemSocket.find(get_tree(), "RecyclerSocket")
			var recycler := func() -> Node3D: return get_tree().get_first_node_in_group("ship_systems") as Node3D
			return [
				[1.0, func() -> void: _bot_teleport(_bot_by_item(_bot_named("AirTank1")))],
				[1.5, func() -> void: _bot_named("AirTank1").request_pickup()],
				[2.5, func() -> void: _bot_named("AirTank1").request_wear()],
				[6.0, func() -> void: _bot_teleport(_bot_in_front(recycler.call(), 1.8))],
				[6.5, func() -> void: _bot_named("Cartridge1").request_pickup()],  # the spent one
				[7.5, func() -> void: _bot_named("Cartridge1").request_release(hand_transform(), Vector3.ZERO)],
				[8.5, func() -> void: _bot_teleport(_bot_by_item(_bot_named("Cartridge2")))],
				[9.0, func() -> void: _bot_named("Cartridge2").request_pickup()],
				# Hold the spare until the cabin air is gone and the worn tank is in use.
				[20.0, func() -> void: _bot_teleport(_bot_in_front(recycler.call(), 1.8))],
				[20.5, func() -> void: _bot_named("Cartridge2").request_insert(socket.call())],
				# Swap tanks: wearing AirTank2 drops AirTank1, then take AirTank2 off.
				[22.0, func() -> void: _bot_teleport(_bot_by_item(_bot_named("AirTank2")))],
				[22.5, func() -> void: _bot_named("AirTank2").request_pickup()],
				[23.5, func() -> void: _bot_named("AirTank2").request_wear()],
				[25.0, func() -> void: _bot_named("AirTank2").request_pickup()],
			]
		"late":
			return [
				[1.0, func() -> void: _bot_teleport(_bot_by_item(_bot_named("AirTank4")))],
				# Wear a tank, then hold it until the blackout drops it.
				[1.5, func() -> void: _bot_named("AirTank4").request_pickup()],
				[2.5, func() -> void: _bot_named("AirTank4").request_wear()],
				[4.0, func() -> void: _bot_named("AirTank4").request_pickup()],
			]
		"look":
			return [
				[2.0, func() -> void: request_look(CrewLook.mine.merged({"species": "kraken"}, true))],
				[3.0, func() -> void: request_look(CrewLook.mine.merged({"suit_color": "navy"}, true))],
				[3.5, func() -> void: find(get_tree(), 1)._submit_look.rpc_id(1, {"name": "Hacked"})],
			]
		"look-host":
			return [
				[13.0, func() -> void: get_tree().quit()],
			]
		# For tools/turret_test.sh: the two ball turrets of the Jerry-Rig v2. The bots tell
		# each other how far they've got by their names.
		"turret":
			return _bot_turret_client()
		"turret-host":
			return _bot_turret_host()
		"turret-late":
			var port := _bot_turret(-1.0)
			return [
				["the client out and aiming, as here", func() -> bool: return port.user != 0 and port.mode == BallTurret.Mode.OUT \
					and port.aim.distance_to(BOT_AIM) < 0.02, func() -> void: _bot_tell("seen")],
			]
		"gravity":
			return [
				[5.0, func() -> void: GameState.request_gravity(false)],
				[16.0, func() -> void: GameState.request_gravity(true)],
				[22.0, func() -> void: get_tree().quit()],
			]
		# For tools/engine_test.sh, whose host starts with one thruster, in bay 1.
		# The client's times run 1.5 to 2 s behind the host's.
		"engines":
			var engines := EngineSystem.find(get_tree())
			var rack: Node3D = get_tree().get_first_node_in_group("engine_view").rack
			var port1 := ItemSocket.find(get_tree(), "ThrusterPort1")
			var at_port := _bot_in_front(port1, 1.02)
			var at_rack := _bot_in_front(rack, 1.05)
			var past_tether := Vector3(rack.global_position.x, rack.global_position.y + 0.1, rack.global_position.z - 12.0)
			var lever: Node3D = engines.get_node("Lever1")
			var hose := func(i: int) -> Item: return _bot_named("FuelHose%d" % i)
			var socket := func(s: String) -> ItemSocket: return ItemSocket.find(get_tree(), s)
			return [
				[1.0, func() -> void: _bot_look_from(at_port, lever)],
				[1.5, func() -> void: _interact()],                                 # off
				[2.5, func() -> void: _interact()],                                 # on again
				[3.0, func() -> void: _bot_look_from(at_port, hose.call(1))],
				[3.5, func() -> void: _interact()],                                 # unhook hose 1
				[4.5, func() -> void: hose.call(1).request_insert(socket.call("ThrusterPort2"))],  # no thruster
				[5.5, func() -> void: _bot_teleport(past_tether)],                  # past the tether
				[7.0, func() -> void: _bot_look_from(at_rack, hose.call(1))],
				[7.5, func() -> void: _interact()],
				[8.0, func() -> void: _bot_look_from(at_port, socket.call("ThrusterPort1"))],
				[8.5, func() -> void: _interact()],                                 # connect
				[9.0, func() -> void: _interact()],                                 # and unhook
				[9.3, func() -> void: _throw()],                                    # winds back
				[9.5, func() -> void: GameState.request_gravity(false)],
				[10.0, func() -> void: _bot_look_from(at_rack, hose.call(2))],
				[10.5, func() -> void: _interact()],
				[11.5, func() -> void: _bot_look_from(at_port, socket.call("ThrusterPort1"))],
				[12.0, func() -> void: _interact()],                                # any hose fits
				[13.0, func() -> void: _bot_look_from(at_port, lever)],
				[13.5, func() -> void: _interact()],                                # off, for the late joiner
				[14.0, func() -> void: _bot_look_from(at_rack, hose.call(4))],
				[14.5, func() -> void: _interact()],
				[15.0, func() -> void: _bot_look_from(at_rack, socket.call("HoseReel4"))],
				[15.5, func() -> void: _interact()],                                # put back
				[19.0, func() -> void: _bot_teleport(at_rack)],
				[19.5, func() -> void: hose.call(3).request_pickup()],              # the host has it
				[22.0, func() -> void: hose.call(4).request_pickup()],
				[24.0, func() -> void: get_tree().quit()],                          # leave mid-carry
			]
		"engines-host":
			var rack: Node3D = get_tree().get_first_node_in_group("engine_view").rack
			return [
				[18.0, func() -> void: _bot_teleport(_bot_in_front(rack, 1.05, 0.6))],
				[18.5, func() -> void: _bot_named("FuelHose3").request_pickup()],
				[30.0, func() -> void: get_tree().quit()],
			]
		# For tools/contract_test.sh, whose host offers recycler, goats, beacon and
		# inspector. Every step waits for what it needs, and bots tell each other what
		# they've seen (_bot_tell).
		"contracts":
			var board := ContractBoard.find(get_tree())
			var engines := EngineSystem.find(get_tree())
			var terminal := ContractTerminal.find(get_tree())
			var shows := func(id: String) -> bool: return board.state.showing == id
			var step_up := func() -> void: _bot_look_from(_bot_at_terminal(), terminal.glass)
			return [
				["the offers", shows.bind("recycler"), step_up],
				["a free terminal in reach", _bot_can_step_up, _interact],
				["its turn at the terminal", _bot_is_user, func() -> void: _bot_key("move_right")],
				["goats to show", shows.bind("goats"), func() -> void: _bot_key("move_right"); _bot_key("move_right")],
				["inspector to show, two on", shows.bind("inspector"), func() -> void: _bot_key("move_right")],
				["recycler to show, round the end", shows.bind("recycler"), func() -> void: _bot_key("move_left")],
				["inspector to show, back round the end", shows.bind("inspector"),
					func() -> void: _bot_take(board, "recycler")],                  # only the host can
				["its own try to take a contract", _bot_go, func() -> void: _bot_teleport(_bot_at_thruster())],  # out of the terminal's reach
				["the host to see it at thruster 1", _bot_arrived, func() -> void: engines.request_lever(0, false)],
				["the late joiner to see inspector taken and no thrust", _bot_told.bind("no thrust"), step_up],
				["a free terminal in reach again", _bot_can_step_up, _interact],
				["its second turn at the terminal", _bot_is_user, func() -> void: _bot_key("move_right")],
				["recycler to show, with the late joiner there", shows.bind("recycler"),
					func() -> void: _bot_teleport(_bot_at_thruster())],
				["the host to see it at thruster 1 again", _bot_arrived, func() -> void: engines.request_lever(0, true)],
				["thrust", func() -> bool: return engines.thrust() > 0.0, func() -> void: _bot_tell("thrust on")],
			]
		"contracts-late":
			var board := ContractBoard.find(get_tree())
			var engines := EngineSystem.find(get_tree())
			return [
				["inspector taken and no thrust",
					func() -> bool: return board.state.taken == "inspector" and engines.thrust() <= 0.0,
					func() -> void: _bot_tell("no thrust")],
				["recycler to show, with thrust",
					func() -> bool: return board.state.showing == "recycler" and engines.thrust() > 0.0,
					func() -> void: _bot_tell("thrust on")],
			]
		"contracts-host":
			var board := ContractBoard.find(get_tree())
			var engines := EngineSystem.find(get_tree())
			return [
				["the client to shut thruster 1 off", func() -> bool: return engines.thrust() <= 0.0,
					func() -> void: _bot_take(board, "drums")],                     # not on offer
				["its next try", _bot_go, func() -> void: _bot_take(board, "goats")],
				["goats taken", func() -> bool: return board.state.taken == "goats",
					func() -> void: _bot_take(board, "recycler")],                  # already on one
				["its try to take a second", _bot_go, func() -> void: board.host_give_up()],
				["goats given up", func() -> bool: return board.state.taken == "",
					func() -> void: _bot_take(board, "inspector")],
				["both clients to see recycler with thrust", _bot_all_told.bind("thrust on", 2),
					func() -> void: get_tree().quit()],
			]
		# Also for tools/contract_test.sh: three peers at one terminal.
		"terminal":
			var terminal := ContractTerminal.find(get_tree())
			var board := ContractBoard.find(get_tree())
			var step_up := func() -> void: _bot_look_from(_bot_at_terminal(), terminal.glass)
			return [
				["the offers", func() -> bool: return board.state.showing == "recycler", step_up],
				["a free terminal in reach", _bot_can_step_up, _interact],
				["its turn at the terminal", _bot_is_user, func() -> void: _bot_key("move_right")],
				["goats to show", func() -> bool: return board.state.showing == "goats", func() -> void: _bot_key("move_back")],
				["the list", func() -> bool: return terminal.page == "list", func() -> void: _bot_key("push")],  # nothing
				["the host to be refused", _bot_told.bind("refused"), func() -> void: _bot_key("interact")],  # step away
				# Step up while drifting.
				["gravity to go off", func() -> bool: return not GameState.gravity_on,
					func() -> void: _bot_look_from(_bot_at_terminal() + Vector3.UP * 0.3, terminal.glass); velocity = Vector3(0, 0.2, 0.3)],
				["a free terminal in reach, drifting", _bot_can_step_up, _interact],
				["its second turn at the terminal", _bot_is_user, func() -> void: pass],
				# The test checks that it doesn't drift, from positions logged once a second.
				["7 s without drifting", func() -> bool: return _bot_waited > 7.0, func() -> void: pass],
				["the late joiner to be refused", _bot_told.bind("denied"), func() -> void: _bot_key("interact")],
				["the terminal to be free", func() -> bool: return terminal.user != peer_id(),
					func() -> void: _bot_teleport(_bot_at_desk(0.0, 3.6))],
				["its screen to show beacon in the list", _bot_screen_has.bind("3 of 4", " Min | Danger | Pay "),
					func() -> void: _bot_tell("saw list")],
				["its screen to show beacon on the map", _bot_screen_has.bind("3 of 4", "Beacon 12, no reply", "Cargo"),
					func() -> void: _bot_tell("saw map")],
				["its screen to show the alarm", _bot_screen_has.bind("Oxygen recycler failed"),
					func() -> void: _bot_tell("saw alarm")],
				["its screen to show beacon again", _bot_screen_has.bind("3 of 4", "Beacon 12, no reply", "Cargo"),
					func() -> void: _bot_tell("saw repair")],
				["the late joiner to leave", func() -> bool: return get_parent().get_child_count() == 2, step_up],
				["a free terminal in reach at the end", _bot_can_step_up, _interact],
				["its last turn at the terminal", _bot_is_user, func() -> void: _bot_key("move_right")],
				["its screen to show inspector", _bot_screen_has.bind("4 of 4"), func() -> void: _bot_tell("saw last")],
			]
		"terminal-late":
			var terminal := ContractTerminal.find(get_tree())
			var step_up := func() -> void: _bot_look_from(_bot_at_terminal(0.9), terminal.glass)
			var browse := func() -> void: _bot_key("move_right"); terminal.request("next")
			return [
				["the client at the terminal", func() -> bool: return terminal.user > 1, step_up],
				["the terminal in reach", _bot_aims_at.bind(terminal), _interact],  # the hint says it's taken
				["its first E", _bot_go, func() -> void: terminal.request("use")],  # and the host does
				["its request", _bot_go, browse],
				["its try to browse", _bot_go, func() -> void: _bot_tell("denied")],
				# In zero-g it may have drifted while it waited, so it steps up again each time.
				["the client to leave the terminal", func() -> bool: return terminal.user == 0, step_up],
				["a free terminal in reach", _bot_can_step_up, _interact],
				["its turn at the terminal", _bot_is_user, func() -> void: _bot_key("move_right")],
				["its screen to show beacon in the list", _bot_screen_has.bind("3 of 4", " Min | Danger | Pay "),
					func() -> void: _bot_tell("saw list")],
				["the others to see beacon in the list", _bot_all_told.bind("saw list", 2),
					func() -> void: _bot_key("move_forward")],
				["its screen to show beacon on the map", _bot_screen_has.bind("3 of 4", "Beacon 12, no reply", "Cargo"),
					func() -> void: _bot_tell("saw map")],
				["its screen to show the alarm, away from the terminal",
					func() -> bool: return _bot_screen_has("Oxygen recycler failed") and terminal.user == 0,
					func() -> void: terminal.request("use")],
				["its request in the alarm", _bot_go, browse],
				["its try to browse in the alarm", _bot_go, func() -> void: _bot_tell("saw alarm")],
				["its screen to show beacon again", _bot_screen_has.bind("3 of 4", "Beacon 12, no reply", "Cargo"),
					func() -> void: _bot_tell("saw repair"); step_up.call()],
				["a free terminal after the repair", _bot_can_step_up, _interact],
				["the blackout", is_blacked_out, func() -> void: pass],
				["to wake up", func() -> bool: return not is_blacked_out() \
					and LifeSupport.find(get_tree()).breathing_of(peer_id())[0] != LifeSupport.Source.BLACKOUT, step_up],
				["the host to have had its turn", _bot_told.bind("had turn"), step_up],
				["a free terminal after the host's turn", _bot_can_step_up, _interact],
				["its last turn at the terminal", _bot_is_user, func() -> void: get_tree().quit()],  # leave while using it
			]
		"terminal-host":
			var terminal := ContractTerminal.find(get_tree())
			var step_up := func() -> void: _bot_look_from(_bot_at_terminal(-0.9), terminal.glass)
			var cartridge := func() -> RecyclerCartridge: return _bot_named("Cartridge1") as RecyclerCartridge
			return [
				["the client at the list", func() -> bool: return terminal.user > 1 and terminal.page == "list", step_up],
				["the terminal in reach", _bot_aims_at.bind(terminal), func() -> void: terminal.request("use")],  # taken
				["its request", _bot_go, func() -> void: _bot_tell("refused")],
				["the client to step away", func() -> bool: return terminal.user == 0,
					func() -> void: GameState.request_gravity(false)],
				["its screen to show beacon in the list", _bot_screen_has.bind("3 of 4", " Min | Danger | Pay "),
					func() -> void: _bot_tell("saw list")],
				["every screen to show beacon on the map", func() -> bool:
					return _bot_screen_has("3 of 4", "Beacon 12, no reply", "Cargo") and _bot_all_told("saw map", 2),
					func() -> void: cartridge.call().host_set_spent(true)],
				["every screen to show the alarm", func() -> bool:
					return _bot_screen_has("Oxygen recycler failed") and _bot_all_told("saw alarm", 2),
					func() -> void: cartridge.call().host_set_spent(false)],
				["every screen to show beacon again, and the late joiner back at it", func() -> bool:
					return _bot_screen_has("3 of 4", "Beacon 12, no reply", "Cargo") and _bot_all_told("saw repair", 2) \
						and terminal.user == get_parent().get_child(2).peer_id(),
					func() -> void: LifeSupport.find(get_tree())._host_black_out(get_parent().get_child(2))],
				["the blackout to free the terminal", func() -> bool: return terminal.user == 0, step_up],
				["a free terminal in reach", _bot_can_step_up, _interact],
				["its turn at the terminal", _bot_is_user, func() -> void: _bot_key("interact")],
				["the terminal to be free", func() -> bool: return terminal.user == 0, func() -> void: _bot_tell("had turn")],
				["the client's screen and its own to show inspector", func() -> bool:
					return _bot_screen_has("4 of 4") and _bot_told("saw last"), func() -> void: get_tree().quit()],
			]
		"upgrades":
			return [
				[4.0, func() -> void: _bot_upgrade("fit", "switchboard")],          # only the host can
			]
		"upgrades-host":
			return [
				[8.0, func() -> void: _bot_upgrade("fit", "warp_drive")],           # no such thing
				[8.2, func() -> void: _bot_upgrade("fit", "fuel_cell_2")],
				[8.4, func() -> void: _bot_upgrade("fit", "battery")],              # has it already
				[8.6, func() -> void: _bot_upgrade("fit", "camera_screens")],
				[9.0, func() -> void: _bot_upgrade("remove", "winch")],
				[9.2, func() -> void: _bot_upgrade("remove", "winch")],             # gone already
				[15.0, func() -> void: _bot_upgrade("fit", "stabilizer_mk2")],      # with the late joiner there
				[15.2, func() -> void: _bot_upgrade("fit", "call_box")],
				[15.4, func() -> void: _bot_upgrade("remove", "fuel_cell_2")],
				[15.6, func() -> void: _bot_upgrade("remove", "battery")],
				[16.0, func() -> void: EngineSystem.find(get_tree()).host_fit_thruster("standard")],
				[20.0, func() -> void: get_tree().quit()],
			]
		# Also for tools/contract_test.sh, with recycler, goats, beacon and seeds on
		# offer. Bots that watch tell the others each place they see the docket in, such
		# as "2 held" (_bot_docket_word), and the docket stays there until they have.
		"docket":
			var terminal := ContractTerminal.find(get_tree())
			var board := ContractBoard.find(get_tree())
			var step_up := func() -> void: _bot_look_from(_bot_at_terminal(), terminal.glass)
			var look_at_docket := func(from: Vector3) -> void: _bot_look_from(from, _bot_docket().get_node("Band"))
			var hand := func() -> void: print("[bot] hand %s" % (held_item().name if held_item() else &"empty"))
			var shows := func(id: String) -> bool: return board.state.showing == id
			var pull := func() -> void: _bot_press("interact", true)
			var let_go := func() -> void: _bot_press("interact", false)
			var pulled := func() -> bool: return _terminal_press_ms < 0
			var printed := func(word: String) -> bool: return _terminal_press_ms < 0 and _bot_docket_word() == word
			var leave := func() -> void: _bot_key("interact")
			var at_docket := func() -> bool: return _bot_arrived() and _bot_aims_at_docket()
			var has_docket := func() -> bool: return _bot_docket() != null \
				and _bot_docket().net_state == Item.State.HELD and _bot_docket().net_holder == peer_id()
			return [
				["the offers", shows.bind("recycler"), step_up],
				["the terminal in reach", _bot_can_step_up, func() -> void: terminal.request_docket("goats")],  # not at the terminal
				["its request", _bot_go, _interact],
				["its turn at the terminal", _bot_is_user, func() -> void: _bot_key("move_left")],
				["seeds to show, round the end", shows.bind("seeds"), pull],        # too far
				["the lever, for seeds", pulled, let_go],
				["its try to print seeds", _bot_go, func() -> void: terminal.request_docket("drums")],  # not on offer
				["its request for drums", _bot_go, func() -> void: _bot_key("move_right")],
				["recycler to show", shows.bind("recycler"), pull],
				["Docket1 in the slot", printed.bind("1 slot"), let_go],
				["its look at Docket1", _bot_go, func() -> void: _bot_key("move_right")],
				["goats to show", shows.bind("goats"), pull],                       # for the one in the slot
				["Docket2 in the slot", printed.bind("2 slot"), let_go],
				["to let go of the lever", _bot_go, leave],
				["a late joiner to see Docket2 in the slot", _bot_told.bind("2 slot"),
					func() -> void: look_at_docket.call(_bot_at_terminal())],
				["Docket2 in reach", at_docket, _interact],
				["Docket2 in hand, and the host at the desk", func() -> bool: return has_docket.call() \
					and find(get_tree(), 1).global_position.distance_to(_bot_at_desk(0.1, 1.0)) < 0.2,
					func() -> void: _bot_look_from(_bot_at_desk(0.1, 2.4), find(get_tree(), 1)._head)],
				["the host in reach", _bot_aims_at.bind(find(get_tree(), 1)), _interact],  # hand it to the host
				# The host clips it, so the lever won't print.
				["a late joiner to see Docket2 on the clip", _bot_told.bind("2 clip"), step_up],
				["a free terminal, with goats taken", _bot_can_step_up, _interact],
				["its turn at the terminal, with goats taken", _bot_is_user, pull],
				["the lever, with goats taken", pulled, let_go],
				["to let go of the lever again", _bot_go, leave],
				["the terminal to be free", func() -> bool: return terminal.user == 0,
					func() -> void: look_at_docket.call(_bot_at_desk(0.4))],
				["Docket2 on the clip in reach", at_docket, _interact],             # give goats up
				# Print over the docket in this hand.
				["Docket2 back in hand, and gravity off", func() -> bool: return has_docket.call() and not GameState.gravity_on \
					and _bot_told("2 held"), step_up],
				["a free terminal, with gravity off", _bot_can_step_up, _interact],
				["its turn at the terminal, with gravity off", _bot_is_user, func() -> void: _bot_key("move_right")],
				["beacon to show", shows.bind("beacon"), hand],
				["its look at its hand", _bot_go, pull],
				["Docket3 in the slot", printed.bind("3 slot"), let_go],
				["to let go of the lever for Docket3", _bot_go, hand],
				["its second look at its hand", _bot_go, leave],
				["a late joiner to see Docket3 in the slot", func() -> bool: return terminal.user == 0 and _bot_told("3 slot"),
					func() -> void: look_at_docket.call(_bot_at_terminal())],
				["Docket3 in reach", at_docket, _interact],
				["a late joiner to see Docket3 in hand", func() -> bool: return has_docket.call() and _bot_told("3 held"),
					func() -> void: _bot_docket().request_release(hand_transform(), Vector3(-0.2, 0.1, 0.1))],
				["a late joiner to see Docket3 loose", func() -> bool: return _bot_docket_word() == "3 loose" and _bot_told("3 loose"),
					step_up],
				["a free terminal, with Docket3 loose", _bot_can_step_up, _interact],
				["its last turn at the terminal", _bot_is_user, pull],              # for a loose one
				["Docket4 in the slot", printed.bind("4 slot"), let_go],
				["to let go of the lever for Docket4", _bot_go, leave],
				["a late joiner to see Docket4 in the slot", func() -> bool: return terminal.user == 0 and _bot_told("4 slot"),
					func() -> void: look_at_docket.call(_bot_at_terminal())],
				["Docket4 in reach", at_docket, _interact],
				["a late joiner to see Docket4 in hand", func() -> bool: return has_docket.call() and _bot_told("4 held"),
					func() -> void: get_tree().quit()],                             # leave with it in hand
			]
		"docket-host":
			var terminal := ContractTerminal.find(get_tree())
			var board := ContractBoard.find(get_tree())
			var clip := ItemSocket.find(get_tree(), "DocketClip")
			var to_clip := func() -> void: _bot_look_from(_bot_at_desk(0.4), clip)
			var has_docket := func() -> bool: return _bot_docket() != null and _bot_docket().net_holder == 1
			var at_loose := func() -> bool:
				# It drifts, so look again until it's in reach.
				_bot_look_from(_bot_by_item(_bot_docket()), _bot_docket().get_node("Band"))
				return _bot_aims_at_docket()
			return [
				["the session", _bot_go, func() -> void: _bot_teleport(_bot_at_desk(0.1, 1.0))],
				["the client to hand it Docket2, and a late joiner to see that",
					func() -> bool: return has_docket.call() and _bot_told("2 held"), to_clip],
				["the clip in reach", _bot_aims_at.bind(clip), _interact],          # take goats
				["goats taken", func() -> bool: return board.state.taken == "goats",
					func() -> void: _bot_teleport(_bot_at_desk(-0.6, 2.0))],
				["the client to give goats up", func() -> bool: return board.state.taken == "",
					func() -> void: GameState.request_gravity(false)],
				# With the thruster off the lever won't print, but the clip still works.
				["the client to leave, and a late joiner to see Docket4 loose", _bot_told.bind("4 loose"),
					func() -> void: _bot_teleport(_bot_at_thruster())],
				["to be at thruster 1", _bot_go, func() -> void: EngineSystem.find(get_tree()).request_lever(0, false)],
				["no thrust", func() -> bool: return EngineSystem.find(get_tree()).thrust() <= 0.0,
					func() -> void: _bot_look_from(_bot_at_terminal(), terminal.glass)],
				["a free terminal in reach", _bot_can_step_up, _interact],
				["its turn at the terminal", _bot_is_user, func() -> void: _bot_press("interact", true)],
				["the lever, without thrust", func() -> bool: return _terminal_press_ms < 0,
					func() -> void: _bot_press("interact", false)],
				["to let go of the lever", _bot_go, func() -> void: _bot_key("interact")],
				["the terminal to be free", func() -> bool: return terminal.user == 0, func() -> void: pass],
				["Docket4 in reach", at_loose, _interact],
				["a late joiner to see it hold Docket4", func() -> bool: return has_docket.call() and _bot_told("4 held"), to_clip],
				["the clip in reach again", _bot_aims_at.bind(clip), _interact],
				["a late joiner to see Docket4 on the clip", _bot_told.bind("4 clip"), func() -> void: get_tree().quit()],
			]
		"docket-late":
			return [
				["a docket", func() -> bool: return _bot_docket_word() != "",
					func() -> void: _bot_word = _bot_docket_word(); _bot_tell(_bot_word)],
				["the docket to move on from where it was", func() -> bool: return _bot_docket_word() != _bot_word,
					func() -> void: get_tree().quit()],
			]
		"docket-watch":
			return ["2 clip", "2 held", "3 slot", "3 held", "3 loose", "4 slot", "4 held", "4 loose", "4 held", "4 clip"].map(
				func(word: String) -> Array: return ["Docket" + word, func() -> bool: return _bot_docket_word() == word,
					func() -> void: print("[bot] sees %s (%s)" % [_bot_docket().name, _bot_docket().describe()]); _bot_tell(word)])
		# For tools/grab_test.sh, in the test room with gravity on. The host spawns first,
		# then "grab" and "grab-other".
		"grab":
			var host := _bot_crewmate(0)
			return [
				["the session", _bot_go, func() -> void: _bot_teleport(Vector3(-3.0, 0.05, 1.0)); _bot_tell("ready")],
				["the host to be ready to catch it", _bot_told.bind("catch"),
					func() -> void: _bot_teleport(Vector3(-5.0, 1.5, 1.0)); velocity = Vector3(0.6, 0, 0)],
				["the host to hold it", _bot_sees_tow.bind(0, 1), func() -> void: _bot_tell("held")],
				["to ask for someone while it's held", _bot_go, func() -> void: grab.ask(_bot_crewmate(2).peer_id())],
				["the answer", _bot_answered, func() -> void: _bot_tell("asked")],
				["both to stop at the host's grip", _bot_sees_stop.bind(0, 1), func() -> void: _bot_tell("stopped")],
				# Catch the ceiling while the host pushes both along.
				["the host's push", func() -> bool: return _bot_told("pushed") and velocity.x < -1.2,
					func() -> void: reset_look(PI / 2.0, deg_to_rad(80.0)); _bot_grip = true],
				["both to stop at its own grip", func() -> bool: return _gripping and _bot_sees_stop(1, 0),
					func() -> void: _bot_tell("hung")],
				["the others to see that", _bot_told.bind("push"),
					func() -> void: reset_look(PI / 2.0, 0.0); Input.action_press("push")],
				["to push both off", _bot_go, func() -> void: Input.action_release("push")],
				["to leave the ceiling", func() -> bool: return not _gripping, func() -> void: _bot_grip = false],
				["the host to let go", func() -> bool: return grab.partner() == null,
					func() -> void: _bot_say_speed("held"); _bot_tell("free")],
				# This one and "grab-other" grab each other at once.
				["to meet", _bot_told.bind("meet"),
					func() -> void: _bot_look_at_spot(Vector3(-0.6, 1.5, 0), Vector3(0.6, 1.5, 0)); _bot_tell("there")],
				["to grab at once", _bot_told.bind("both"),
					func() -> void: _bot_grip = true; grab.ask(_bot_crewmate(2).peer_id())],
				["one of them to hold the other", func() -> bool: return grab.partner() != null and _bot_answered(),
					func() -> void: _bot_tell("answered")],
				["to let go", _bot_told.bind("let go"), func() -> void: _bot_grip = false],
				["to be free again", func() -> bool: return grab.partner() == null, func() -> void: _bot_tell("free2")],
				["the host to hold it a second time", _bot_sees_tow.bind(0, 1), func() -> void: _bot_tell("held2")],
				["gravity to end that", func() -> bool: return GameState.gravity_on and grab.partner() == null,
					func() -> void: _bot_tell("fell")],
				["the host to hold it a third time", _bot_sees_tow.bind(0, 1), func() -> void: _bot_tell("held3")],
				["everyone to see that", _bot_told.bind("quit"), func() -> void: get_tree().quit()],  # while held
			]
		"grab-other", "grab-late":
			var late := bot_script == "grab-late"
			var steps := [
				["the host to hold the client", _bot_sees_tow.bind(0, 1), func() -> void: _bot_tell("held")],
				["both to stop at the host's grip", _bot_sees_stop.bind(0, 1), func() -> void: _bot_tell("stopped")],
				["both to stop at the client's grip", _bot_sees_stop.bind(1, 0), func() -> void: _bot_tell("hung")],
				["the host to let go", func() -> bool: return _bot_crewmate(0).grab.target == 0, func() -> void: _bot_tell("free")],
			]
			if not late:
				steps = [
					["the session", _bot_go, func() -> void: _bot_teleport(Vector3(4.5, 0.05, -3.5)); _bot_tell("ready")],
				] + steps.slice(0, 1) + [
					["to ask for someone who's held", _bot_go, func() -> void: grab.ask(_bot_crewmate(1).peer_id())],
					["the answer", _bot_answered, func() -> void: grab.ask(1)],         # who holds someone
					["the second answer", _bot_answered, func() -> void: _bot_tell("asked")],
				] + steps.slice(1) + [
					["to meet", _bot_told.bind("meet"),
						func() -> void: _bot_look_at_spot(Vector3(0.6, 1.5, 0), Vector3(-0.6, 1.5, 0)); _bot_tell("there")],
					["to grab at once", _bot_told.bind("both"),
						func() -> void: _bot_grip = true; grab.ask(_bot_crewmate(1).peer_id())],
					["one of them to hold the other", func() -> bool: return grab.partner() != null and _bot_answered(),
						func() -> void: _bot_tell("answered")],
					["to let go", _bot_told.bind("let go"), func() -> void: _bot_grip = false],
					["to be free again", func() -> bool: return grab.partner() == null,
						func() -> void: _bot_look_at_spot(Vector3(0.6, 1.5, 0), Vector3(-0.6, 1.5, 0)); _bot_tell("free2")],
					# Not before the host holds it, or this one may get it first.
					["to ask for the client the host holds again", _bot_sees_tow.bind(0, 1),
						func() -> void: grab.ask(_bot_crewmate(1).peer_id())],
					["the answer to that", _bot_answered, func() -> void: pass],
				]
			return steps + [
				["the host to hold the client a second time", _bot_sees_tow.bind(0, 1), func() -> void: _bot_tell("held2")],
				["gravity to end that", func() -> bool: return GameState.gravity_on and _bot_crewmate(0).grab.target == 0,
					func() -> void: _bot_tell("fell")],
				["the host to hold the client a third time", _bot_sees_tow.bind(0, 1), func() -> void: _bot_tell("held3")],
				["the client to be gone", func() -> bool: return get_parent().get_child_count() == 3 \
					and _bot_crewmate(0).grab.target == 0, func() -> void: _bot_tell("gone")],
			]
		"grab-host":
			var held := func() -> Player: return _bot_crewmate(1)
			var catch := func() -> bool:
				_bot_face(held.call())
				return grab.target != 0
			return [
				["both clients", _bot_all_told.bind("ready", 2), func() -> void: _bot_teleport(Vector3(-3.0, 0.05, 2.2))],
				["the client in reach", func() -> bool: return held.call().global_position.distance_to(Vector3(-3.0, 0.05, 1.0)) < 0.2,
					func() -> void: grab.ask(held.call().peer_id()); GameState.request_gravity(false)],  # not with gravity on
				["gravity to go off", func() -> bool: return not GameState.gravity_on,
					func() -> void: _bot_teleport(Vector3(-3.5, 1.0, -2.0)); _bot_item().request_pickup()],
				["the tank in hand", func() -> bool: return held_item() != null, func() -> void:
					grab.ask(held.call().peer_id())                                    # with a full hand
					_bot_item().request_release(hand_transform(), Vector3.ZERO)],
				["an empty hand", func() -> bool: return held_item() == null,
					func() -> void: grab.ask(_bot_crewmate(2).peer_id())],              # out of reach
				["to be ready to catch the client", _bot_go,
					func() -> void: _bot_teleport(Vector3(-3.0, 1.5, 2.2)); _bot_tell("catch")],
				["the client to drift", func() -> bool: return held.call().sync_velocity.x > 0.5 and held.call().sync_position.y > 1.0,
					func() -> void: _bot_grip = true],
				["the client to drift into reach", catch, func() -> void: _bot_say_speed("grabbed")],
				["the late joiner, and all to see it tow", _bot_have_told.bind(["asked", "asked", "held"]),
					func() -> void: reset_look(-PI / 2.0, 0.0); Input.action_press("push")],
				["its pulse", func() -> bool: return velocity.x > 0.9, func() -> void: Input.action_release("push")],
				["1.5 s of towing", func() -> bool: return _bot_waited > 1.5, func() -> void: _bot_say_time("steady from")],
				["to catch the wall", func() -> bool: return _gripping, func() -> void: _bot_say_time("steady to")],
				["all to see both stop", _bot_all_told.bind("stopped", 3),
					func() -> void: reset_look(PI / 2.0, 0.0); Input.action_press("push")],
				["to push both off", _bot_go, func() -> void: Input.action_release("push")],
				["to move off", func() -> bool: return velocity.x < -1.2, func() -> void: _bot_tell("pushed")],
				["all to see both stop at the client's grip", _bot_all_told.bind("hung", 3), func() -> void: _bot_tell("push")],
				["the client's push to carry it for a second", func() -> bool:
					if velocity.x > -1.3:
						_bot_waited = 0.0 if _bot_waited < 5.0 else _bot_waited
					return velocity.x < -1.3 and _bot_waited > 1.0, func() -> void: _bot_grip = false],
				["to let go", func() -> bool: return grab.target == 0, func() -> void: _bot_say_speed("grabber")],
				["all to see it let go", _bot_all_told.bind("free", 3), func() -> void: _bot_tell("meet")],
				["the clients to meet", _bot_have_told.bind(["there", "there", "free"]), func() -> void:
					_bot_teleport(Vector3(-0.6, 1.5, 1.2)); _bot_tell("both")],
				["one client to hold the other", _bot_have_told.bind(["answered", "answered", "free"]), func() -> void: _bot_tell("let go")],
				["the clients to let go", _bot_have_told.bind(["free2", "free2", "free"]), func() -> void: _bot_grip = true],
				["to grab the client a second time", catch, func() -> void: pass],
				["all to see that", _bot_all_told.bind("held2", 3), func() -> void: GameState.request_gravity(true)],
				["all to see gravity end it", _bot_all_told.bind("fell", 3), func() -> void:
					_bot_grip = false; GameState.request_gravity(false)],
				["to grab the client again", func() -> bool: return not GameState.gravity_on, func() -> void:
					var at: Vector3 = held.call().global_position
					_bot_teleport(Vector3(clampf(at.x, -4.0, 4.0), at.y, at.z + (1.2 if at.z < 2.0 else -1.2))); _bot_grip = true],
				["to hold the client a third time", catch, func() -> void: pass],
				["all to see that again", _bot_all_told.bind("held3", 3), func() -> void: _bot_tell("quit")],
				["all to see the client gone", _bot_all_told.bind("gone", 2), func() -> void: get_tree().quit()],
			]
		# Also for tools/grab_test.sh, aboard the Jerry-Rig, with jetpacks.
		"tow":
			var places := _bot_tow_places()
			var host := _bot_crewmate(0)
			var terminal := ContractTerminal.find(get_tree())
			var held_again := func() -> bool: return _bot_told("again") and _bot_sees_tow(0, 1)
			var apart := func() -> bool: return grab.partner() == null
			return [
				["the session", _bot_go, func() -> void: _bot_teleport(_bot_by_item(_bot_named("AirTank2")))],
				["the host to see it at the spares", _bot_arrived, func() -> void: _bot_named("AirTank2").request_pickup()],
				["a tank in hand", func() -> bool: return held_item() != null, func() -> void: held_item().request_wear()],
				["the tank on its back", func() -> bool: return worn_item() != null and held_item() == null,
					func() -> void: _bot_teleport(_bot_by_item(_bot_named("GrapplingHook1")))],
				["the host to see it at the hook", _bot_arrived, func() -> void: _bot_named("GrapplingHook1").request_pickup()],
				["the hook in hand, and gravity off", func() -> bool: return held_item() is GrapplingHook and not GameState.gravity_on,
					func() -> void: _bot_teleport(places.ready); _bot_tell("ready")],
				["the host to let go on the bridge", func() -> bool: return _bot_told("through") and apart.call(),
					func() -> void: _bot_aim(places.bridge, -PI / 2.0); _bot_tell("bridge")],
				# Held, the pulse works even with a jetpack.
				["the host to hold it on the bridge", held_again, func() -> void: Input.action_press("push")],
				["its pulse to move both", func() -> bool: return velocity.x > 0.6 and host.sync_velocity.x > 0.6,
					func() -> void: Input.action_release("push"); reset_look(PI / 2.0, 0.0); _bot_use = true],
				["its hook to reel both in", func() -> bool: return velocity.x < -2.0 and host.sync_velocity.x < -2.0,
					func() -> void: _bot_use = false; _bot_say_speed("reeled"); _bot_tell("reeled")],
				["the host to let go after that", apart, func() -> void:
					_bot_teleport(places.terminal); _bot_tell("terminal")],
				["the host to hold it at the terminal", held_again, func() -> void: pass],
				["the terminal in reach", func() -> bool:
					var to := terminal.glass.global_position - _camera.global_position
					reset_look(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))
					return interact_target() == terminal, _interact],
				["its turn, and both to stay for a second", func() -> bool:
					return using_terminal() != null and _bot_waited > 1.0 and velocity.length() < 0.05 \
						and host.sync_velocity.length() < 0.05 and _bot_sees_tow(0, 1),
					func() -> void: _bot_key("interact")],
				["the terminal to be free", func() -> bool: return terminal.user == 0, func() -> void: _bot_tell("left it")],
				["the host to let go for its own turn", func() -> bool: return apart.call() and terminal.user == 1,
					func() -> void: _bot_teleport(places.last); _bot_tell("last")],
				["the host to hold it a last time", held_again, func() -> void: _bot_tell("held")],
				["to black out", is_blacked_out, func() -> void: pass],
				["to be let go and awake", func() -> bool: return apart.call() and not is_blacked_out(), func() -> void: _bot_tell("awake")],
			]
		"tow-host":
			var places := _bot_tow_places()
			var terminal := ContractTerminal.find(get_tree())
			var held := func() -> Player: return _bot_crewmate(1)
			var catch := func() -> bool:
				_bot_face(held.call())
				return grab.target != 0
			# Waits until the client is by `spot`, next to where this goes.
			var client_at := func(word: String, spot: Vector3) -> bool:
				return _bot_told(word) and held.call().global_position.distance_to(spot) < 0.4
			var go := func(at: Vector3) -> void: _bot_teleport(at); _bot_grip = true
			var close := func() -> bool: return _bot_sees_tow(0, 1)
			var again := func() -> void: _bot_tell("again")
			return [
				["the client", func() -> bool: return held.call() != null, func() -> void: GameState.request_gravity(false)],
				["the client in the engine room", client_at.bind("ready", places.ready), go.bind(places.ready + Vector3(0, 0, 1.2))],
				["to grab the client", catch, func() -> void: reset_look(0.0, 0.0)],
				["it to be close", close, func() -> void: _bot_move = Vector2(0, -1)],
				["to fly to the middle of the corridor", func() -> bool: return global_position.z < 0.0, func() -> void: _bot_move = Vector2.ZERO],
				["to get the client through both doorways", func() -> bool: return global_position.z < -8.0 and held.call().global_position.z < -7.7,
					func() -> void: _bot_say_time("through"); _bot_move = Vector2(0, 1)],
				["to slow down", func() -> bool: return velocity.z > -0.4, func() -> void: _bot_move = Vector2.ZERO; input_locked = true; _bot_grip = false],
				# As with the settings or the locker open.
				["to hold on while the input is locked", func() -> bool: return _bot_waited > 0.5 and grab.target != 0,
					func() -> void: input_locked = false; _bot_tell("through")],
				["the client on the bridge", client_at.bind("bridge", places.bridge), go.bind(places.bridge + Vector3(0, 0, 1.2))],
				["to grab the client on the bridge", catch, func() -> void: reset_look(0.0, 0.0)],
				["it to be close on the bridge", close, again],
				["the client's pulse and hook to carry it", _bot_told.bind("reeled"), func() -> void: _bot_grip = false],
				["the client at the terminal", client_at.bind("terminal", places.terminal),
					go.bind(places.terminal + places.beside_terminal)],
				["to grab the client at the terminal", catch, func() -> void: reset_look(0.0, 0.0)],
				["it to be close at the terminal", close, again],
				["the client to have had its turn", func() -> bool: return _bot_told("left it") and terminal.user == 0, func() -> void: pass],
				["the terminal in reach", func() -> bool:
					var to := terminal.glass.global_position - _camera.global_position
					reset_look(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))
					return interact_target() == terminal, _interact],
				["its turn to end its hold", func() -> bool: return using_terminal() != null and grab.target == 0, func() -> void: _bot_grip = false],
				["the client to be there a last time", client_at.bind("last", places.last), func() -> void:
					_bot_key("interact"); go.call(places.last + Vector3(0, 0, 1.2))],
				["to be free to move", func() -> bool: return using_terminal() == null, func() -> void: pass],
				["to grab the client a last time", catch, func() -> void: reset_look(0.0, 0.0)],
				["it to be close a last time", close, again],
				["the client to see that", _bot_told.bind("held"), func() -> void: LifeSupport.find(get_tree())._host_black_out(held.call())],
				["the client to be awake", _bot_told.bind("awake"), func() -> void: get_tree().quit()],
			]
		# For tools/travel_test.sh, aboard the Jerry-Rig.
		"travel":
			var ship := ShipState.find(get_tree())
			var board := ContractBoard.find(get_tree())
			var engines := EngineSystem.find(get_tree())
			var terminal := ContractTerminal.find(get_tree())
			var clip := ItemSocket.find(get_tree(), "DocketClip")
			var lever: FlightLever = get_tree().get_first_node_in_group("flight_lever")
			var recycler: OxygenRecycler = get_tree().get_first_node_in_group("ship_systems")
			var to_lever := func() -> void: _bot_look_from(_bot_at_desk(-0.4), lever)
			var to_clip := func() -> void: _bot_look_from(_bot_at_desk(0.4), clip)
			var to_slot := func() -> void: _bot_look_from(_bot_at_terminal(), _bot_docket().get_node("Band"))
			var press := func() -> void: _bot_press("interact", true)
			var let_go := func() -> void: _bot_press("interact", false)
			var at_lever := _bot_aims_at.bind(lever)
			var at_docket := func() -> bool: return _bot_arrived() and _bot_aims_at_docket()
			var has_docket := func() -> bool: return _bot_docket() != null and _bot_docket().net_holder == peer_id()
			# The host's own answer, not only what this peer works out.
			var told_why := func(why: String) -> bool:
				return lever._reason == why and hud_state().hint == "Can't leave: " + why
			var has := func(item_name: String) -> bool: return _bot_named(item_name).net_holder == peer_id()
			return [
				["the session", _bot_go, to_lever],
				["the lever in reach", at_lever, press],
				["to be told there's no docket", told_why.bind("no docket on the clip"),
					func() -> void: let_go.call(); _bot_tell("none")],
				["the host to print seeds", func() -> bool: return _bot_docket_word() == "1 slot", to_slot],
				["Docket1 in reach", at_docket, _interact],
				["Docket1 in hand", has_docket, to_clip],
				["the clip in reach", _bot_aims_at.bind(clip), _interact],
				["seeds taken", func() -> bool: return board.state.taken == "seeds", to_lever],
				["the lever, for seeds", at_lever, press],
				["to be told it's too far", told_why.bind("too far for this ship"),
					func() -> void: let_go.call(); to_clip.call()],
				["Docket1 on the clip in reach", at_docket, _interact],
				["seeds given up", func() -> bool: return board.state.taken == "" and has_docket.call(), func() -> void: _bot_tell("far")],
				["the host to print inspector", func() -> bool: return _bot_docket_word() == "2 slot", to_slot],
				["Docket2 in reach", at_docket, _interact],
				["Docket2 in hand", has_docket, to_clip],
				["the clip in reach again", _bot_aims_at.bind(clip), _interact],
				["inspector taken", func() -> bool: return board.state.taken == "inspector",
					func() -> void: to_lever.call(); _bot_tell("clipped")],
				["the thruster to stop", func() -> bool: return engines.thrust() <= 0.0 and at_lever.call(), press],
				["to be told there's no thrust", told_why.bind("no thrust, start a thruster first"),
					func() -> void: let_go.call(); _bot_tell("dead")],
				["the thruster to run, and gravity off", func() -> bool: return _bot_told("go") and engines.thrust() > 0.0 \
					and not GameState.gravity_on and at_lever.call(), func() -> void: _bot_key("interact")],
				["a tap to do nothing", func() -> bool: return _bot_waited > 1.2 and ship.phase == ShipState.Phase.PARKED \
					and hud_state().hint == "Hold E: leave for Morrow Yard", press],
				["the ship to leave", func() -> bool: return ship.is_travelling(), let_go],
				["to try the lever again", at_lever, press],
				["to be told it's on its way", told_why.bind("the ship is already on its way"),
					func() -> void: let_go.call(); to_clip.call()],
				["the locked docket in reach", func() -> bool: return at_docket.call() and hud_state().hint == DocketClip.LOCKED, _interact],
				["E to do nothing", func() -> bool: return not _bot_docket()._pred_active,
					func() -> void: _bot_docket().request_pickup()],                # sent anyway
				["the host to refuse it", func() -> bool: return not _bot_docket()._pred_active and _bot_docket().is_clipped(),
					func() -> void: _bot_teleport(_bot_at_thruster())],
				["to be at thruster 1", _bot_arrived, func() -> void: _bot_named("FuelHose1").request_pickup()],
				["the ship to stop, and a late joiner to see it", func() -> bool: return ship.speed <= 0.0 and _bot_told("late"),
					func() -> void: _bot_named("FuelHose1").request_insert(ItemSocket.find(get_tree(), "ThrusterPort1"))],
				["the ship to carry on", func() -> bool: return ship.speed > 0.0, func() -> void: _bot_tell("on")],
				["the recycler to fail", recycler.is_failed, func() -> void: _bot_teleport(_bot_at_recycler())],
				["1.5 s of alarm", func() -> bool: return _bot_waited > 1.5 and _bot_arrived(),
					func() -> void: _bot_named("Cartridge1").request_pickup()],
				["the spent cartridge", has.bind("Cartridge1"),
					func() -> void: _bot_named("Cartridge1").request_release(hand_transform(), Vector3.ZERO)],
				["to let go of it", func() -> bool: return held_item() == null, func() -> void: _bot_teleport(_bot_by_item(_bot_named("Cartridge2")))],
				["to be at the spares", _bot_arrived, func() -> void: _bot_named("Cartridge2").request_pickup()],
				# Not where the spent one floats: the spare would knock it away, maybe into
				# the socket or a loose tank.
				["the spare", has.bind("Cartridge2"), func() -> void: _bot_teleport(_bot_at_recycler(-1.0))],
				["to be back at the recycler", _bot_arrived,
					func() -> void: _bot_named("Cartridge2").request_insert(ItemSocket.find(get_tree(), "RecyclerSocket"))],
				["the recycler to work, still on the way", func() -> bool: return not recycler.is_failed() and ship.is_travelling(), to_lever],
				["the ship to arrive", func() -> bool: return ship.phase == ShipState.Phase.ARRIVED and at_lever.call(), press],
				["to be told it has arrived", told_why.bind("the ship has already arrived"),
					func() -> void: let_go.call(); to_clip.call()],
				["the ship to dock, a second late joiner, and the docket in reach", func() -> bool:
					return ship.phase == ShipState.Phase.DOCKED and _bot_told("after") and at_docket.call(), _interact],
				["Docket2 in hand again, with the job still taken", func() -> bool:
					return has_docket.call() and board.state.taken == "inspector", to_lever],
				["the lever, before getting paid", at_lever, press],
				["to be told to hand the docket in", told_why.bind("hand in the docket at the contract terminal first"),
					func() -> void: let_go.call(); _bot_look_from(_bot_at_terminal(), terminal.glass)],
				["the terminal to take the docket", _bot_can_hand_in, _interact],
				["the ship to be parked", func() -> bool: return ship.phase == ShipState.Phase.PARKED and board.state.taken == "",
					func() -> void: _bot_tell("parked")],
				["everyone to see it parked", _bot_told.bind("leave"), func() -> void: _bot_tell("here")],
				# Leave again from there, so the host quits with the ship on its way.
				["the host to print goats", func() -> bool: return _bot_docket_word() == "3 slot", to_slot],
				["Docket3 in reach", at_docket, _interact],
				["Docket3 in hand", has_docket, to_clip],
				["the clip in reach a last time", _bot_aims_at.bind(clip), _interact],
				["goats taken", func() -> bool: return board.state.taken == "goats", to_lever],
				["the lever a last time", at_lever, press],
				["the ship to leave again", func() -> bool: return ship.is_travelling(), func() -> void: let_go.call(); _bot_tell("again")],
			]
		"travel-host":
			var engines := EngineSystem.find(get_tree())
			var terminal := ContractTerminal.find(get_tree())
			# Around the terminal's lever, which wouldn't print seeds.
			var print_docket := func(id: String) -> void: terminal.printing.emit(id, terminal.get_node("DocketSlot"))
			return [
				["the client to try without a docket", _bot_told.bind("none"), print_docket.bind("seeds")],
				["the client to try seeds", _bot_told.bind("far"),
					func() -> void: print_docket.call("inspector"); _bot_plot(["lantern", "yard"])],
				["the client to clip inspector", _bot_told.bind("clipped"), func() -> void: _bot_teleport(_bot_at_thruster())],
				["to be at thruster 1", _bot_go, func() -> void: engines.request_lever(0, false)],
				["the client to try without thrust", _bot_told.bind("dead"), func() -> void: engines.request_lever(0, true)],
				["the thruster to run", func() -> bool: return engines.thrust() > 0.0, func() -> void: GameState.request_gravity(false)],
				["gravity to go off", func() -> bool: return not GameState.gravity_on,
					func() -> void: _bot_unrack(); _bot_teleport(_bot_at_desk(0.0, 2.6) + Vector3.UP * 0.55); _bot_tell("go")],
				["the ship to carry on", _bot_told.bind("on"), func() -> void: pass],
				["the late joiner to see it move", _bot_told.bind("moving"),
					func() -> void: get_tree().get_first_node_in_group("ship_systems").host_fail()],
				["the ship to arrive", func() -> bool: return ShipState.find(get_tree()).phase == ShipState.Phase.ARRIVED, func() -> void: pass],
				["all to see it parked", _bot_all_told.bind("parked", 3), func() -> void: _bot_tell("leave")],
				["the client to be ready", _bot_told.bind("here"),
					func() -> void: print_docket.call("goats"); _bot_plot(["lantern", "berth", "relay"])],
				["all to see it leave again", _bot_all_told.bind("again", 3), func() -> void: get_tree().quit()],
			]
		"travel-late", "travel-after":
			var ship := ShipState.find(get_tree())
			# Long enough each time for the stars in the window to come to rest.
			var steps := [
				["the ship on its way, stopped", func() -> bool: return ship.is_travelling() and ship.speed <= 0.0 and _bot_waited > 3.5,
					func() -> void: _bot_tell("late")],
				["it to carry on", func() -> bool: return ship.speed > 0.0, func() -> void: pass],
				["3 s of that", func() -> bool: return _bot_waited > 3.0, func() -> void: _bot_tell("moving")],
			] if bot_script == "travel-late" else []
			return steps + [
				["the ship to arrive", func() -> bool: return ship.has_arrived() and _bot_waited > 3.5,
					func() -> void: _bot_tell("after" if steps.is_empty() else "arrived")],
				["the ship to be parked", func() -> bool: return ship.phase == ShipState.Phase.PARKED, func() -> void: _bot_tell("parked")],
				["the ship to leave again", ship.is_travelling, func() -> void: _bot_tell("again")],
			]
		"travel-fitted":
			var ship := ShipState.find(get_tree())
			var engines := EngineSystem.find(get_tree())
			var terminal := ContractTerminal.find(get_tree())
			var clip := ItemSocket.find(get_tree(), "DocketClip")
			var second := func() -> bool: return _bot_waited > 1.0
			var levers := func(bays: Array, on: bool) -> void:
				for bay: int in bays:
					engines.request_lever(bay, on)
			# Between the bays on both sides, in reach of all four levers.
			var to_levers := func() -> void: _bot_teleport(_bot_at_levers())
			return [
				["the client to be there", _bot_told.bind("here"), func() -> void:
					_bot_plot(["beacon"])
					terminal.printing.emit("beacon", terminal.get_node("DocketSlot"))
					_bot_look_from(_bot_at_terminal(), _bot_docket().get_node("Band"))],
				["the docket in reach", _bot_aims_at_docket, _interact],
				["the docket in hand", func() -> bool: return held_item() is Docket, func() -> void: _bot_look_from(_bot_at_desk(0.4), clip)],
				["the clip in reach", _bot_aims_at.bind(clip), _interact],
				["beacon taken", func() -> bool: return ContractBoard.find(get_tree()).state.taken == "beacon", to_levers],
				["all four levers in reach", _bot_go, levers.bind([0, 1], false)],
				["the efficient two", func() -> bool: return engines.thrust() == 3.0, func() -> void: _bot_tell("go")],
				["the ship to leave", func() -> bool: return ship.is_travelling(), func() -> void: pass],
				["a second with two", second, levers.bind([2], false)],
				["a second with one", second, levers.bind([2], true)],
				["a second with two again", second, levers.bind([0, 1], true)],
				["the gas to run out", func() -> bool: return ship.needs_tow(), func() -> void: pass],
				["the client's tow", _bot_told.bind("towed"), levers.bind([0, 1], false)],
				["the efficient two again", func() -> bool: return engines.thrust() == 3.0, func() -> void: _bot_tell("go again")],
				# So little that the crew can't get anywhere from there.
				["the ship to dock at the beacon", func() -> bool: return ship.phase == ShipState.Phase.DOCKED,
					func() -> void: engines.host_burn(34.0); engines.host_send_fuel()],
				["all to be towed from the beacon", _bot_all_told.bind("home", 2), func() -> void: get_tree().quit()],
			]
		"travel-dry":
			var ship := ShipState.find(get_tree())
			var clip := ItemSocket.find(get_tree(), "DocketClip")
			var terminal := ContractTerminal.find(get_tree())
			var lever: FlightLever = get_tree().get_first_node_in_group("flight_lever")
			var to_lever := func() -> void: _bot_look_from(_bot_at_desk(-0.4), lever)
			var press := func() -> void: _bot_press("interact", true)
			var let_go := func() -> void: _bot_press("interact", false)
			var at_lever := func(hint: String) -> bool: return _bot_aims_at(lever) and hud_state().hint == hint
			return [
				["the session", _bot_go, to_lever],
				["the lever in reach", _bot_aims_at.bind(lever), ship.request_tow],
				["to be told it needs no tow", func() -> bool: return lever._reason == "the ship doesn't need a tow", func() -> void: _bot_tell("here")],
				["the host to be ready", func() -> bool: return _bot_told("go") and at_lever.call("Hold E: leave for Beacon 12"), press],
				["the ship to leave", func() -> bool: return ship.is_travelling(), let_go],
				["to run dry, and a late joiner to see it", func() -> bool:
					return _bot_told("late") and at_lever.call("Hold E: call a tow to Berth 9"), press],
				["the tow", func() -> bool: return ship.phase == ShipState.Phase.PARKED and ship.place == "berth", func() -> void:
					let_go.call(); _bot_tell("towed")],
				["the host to be ready again", func() -> bool: return _bot_told("go again") and at_lever.call("Hold E: leave for Beacon 12"), press],
				["the ship to leave again", func() -> bool: return ship.is_travelling(), let_go],
				["the ship to arrive", func() -> bool: return ship.phase == ShipState.Phase.ARRIVED, func() -> void: _bot_look_from(_bot_at_desk(0.4), clip)],
				["the ship to dock, with the docket in reach", func() -> bool:
					return ship.phase == ShipState.Phase.DOCKED and _bot_aims_at_docket(), _interact],
				["the docket in hand", func() -> bool: return held_item() is Docket,
					func() -> void: _bot_look_from(_bot_at_terminal(), terminal.glass)],
				["the terminal to take the docket", _bot_can_hand_in, _interact],
				["the ship to be parked there", func() -> bool: return ship.phase == ShipState.Phase.PARKED and ship.place == "beacon", to_lever],
				["a tow on offer, for some of the pay", func() -> bool:
					return _bot_aims_at(lever) and hud_state().hint.begins_with("Hold E: call a tow to Berth 9 for "), press],
				["the second tow", func() -> bool: return ship.place == "berth", func() -> void: let_go.call(); _bot_tell("home")],
			]
		"travel-dry-late":
			var ship := ShipState.find(get_tree())
			return [
				["the ship out of gas, for a while", func() -> bool: return ship.is_travelling() and ship.needs_tow() and _bot_waited > 2.5,
					func() -> void: _bot_tell("late")],
				["the tow", func() -> bool: return ship.place == "berth", func() -> void: pass],
				["the ship to be at the beacon", func() -> bool: return ship.phase == ShipState.Phase.PARKED and ship.place == "beacon", func() -> void: pass],
				["the second tow", func() -> bool: return ship.place == "berth", func() -> void: _bot_tell("home")],
			]
		"knocks-host":
			var ship := ShipState.find(get_tree())
			var knocks := RockKnocks.find(get_tree())
			var terminal := ContractTerminal.find(get_tree())
			var clip := ItemSocket.find(get_tree(), "DocketClip")
			return [
				["the client to be there", _bot_told.bind("here"), func() -> void:
					GameState.request_gravity(false)
					_bot_unrack()
					_bot_plot(["depot"])
					terminal.printing.emit("recycler", terminal.get_node("DocketSlot"))
					_bot_look_from(_bot_at_terminal(), _bot_docket().get_node("Band"))],
				["the docket in reach", _bot_aims_at_docket, _interact],
				["the docket in hand", func() -> bool: return held_item() is Docket, func() -> void: _bot_look_from(_bot_at_desk(0.4), clip)],
				["the clip in reach", _bot_aims_at.bind(clip), _interact],
				["the client to hold on", _bot_told.bind("ready"), ship.request_leave],
				["the first knock", func() -> bool: return knocks.hits == 1, func() -> void: pass],
				["3 s of drifting", func() -> bool: return _bot_waited > 3.0, func() -> void: GameState.request_gravity(true)],
				["the second knock", func() -> bool: return knocks.hits == 2, func() -> void: pass],
				["the ship to arrive, and all to see things at rest", _bot_all_told.bind("rest", 2), func() -> void: get_tree().quit()],
			]
		"knocks", "knocks-late":
			var ship := ShipState.find(get_tree())
			var knocks := RockKnocks.find(get_tree())
			var rest := ["things at rest after arriving", func() -> bool: return ship.has_arrived() and _bot_waited > 5.0,
				func() -> void: _bot_tell("rest")]
			if bot_script == "knocks-late":
				return [
					["the second knock", func() -> bool: return knocks.hits == 2, func() -> void: pass],
					# As a slow computer does when something loads, and with a ping on its way, whose
					# answer then waits. The countdown must be right all the same.
					["the last warning", func() -> bool: return knocks.coming, func() -> void:
						Network.send_pings()
						OS.delay_msec(2000)],
					["3 s of countdown", func() -> bool:
						print("[bot] countdown %.2f, latest pings %s t=%.3f" % [knocks.seconds_left(),
							Network.ping_answers.get(1, []), Time.get_unix_time_from_system()])
						return _bot_waited > 3.0, func() -> void: pass],
					["the ship to arrive", func() -> bool: return ship.phase == ShipState.Phase.ARRIVED, func() -> void: pass],
					rest,
				]
			return [
				["the session", _bot_go, func() -> void: _bot_tell("here")],
				["gravity to go off", func() -> bool: return not GameState.gravity_on, func() -> void: _bot_grip_floor(_bot_at_desk(1.2, 2.6))],
				["a grip, at rest", func() -> bool: return is_gripping() and _bot_waited > 1.5, func() -> void: _bot_tell("ready")],
				["the first knock", func() -> bool: return knocks.hits == 1, func() -> void: pass],
				["the view to shake", func() -> bool: return _camera.h_offset != 0.0, func() -> void: pass],
				["the view to be still", func() -> bool: return _camera.h_offset == 0.0 and _camera.v_offset == 0.0, func() -> void: pass],
				["the second knock", func() -> bool: return knocks.hits == 2, func() -> void: pass],
				["the last knock", func() -> bool: return knocks.hits == 3, func() -> void: pass],
				["the ship to arrive", func() -> bool: return ship.phase == ShipState.Phase.ARRIVED, func() -> void: pass],
				rest,
			]
		"bridge":
			return [
				[30.0, func() -> void: get_tree().quit()],
			]
		"items-host":
			# Gravity is off from about 8 s (the "items" client turns it off).
			# Get a jetpack after spawning, so the peer that joins later gets spawn data
			# without it and hears of it by RPC. Fire the hook at the bay's west wall,
			# about 6 m away, and reel in until 15 s and until that peer is in. Then let go of
			# the hook and roll right 90° (ROLL_SPEED for 1 s). Then take the tank the
			# "items" client secured, so that client's later grab is denied
			# (client times run about 2 s behind the host's).
			var hook := func() -> Item: return _bot_named("GrapplingHook1")
			return [
				[9.0, func() -> void: host_set_jetpack(true)],
				[9.3, func() -> void: _bot_teleport(hook.call().global_position + Vector3(0, -1.0, 1.0))],
				[9.6, func() -> void: hook.call().request_pickup()],
				[9.9, func() -> void: _bot_aim(Vector3(0.0, 0.5, 0.0), PI / 2.0)],
				[10.2, func() -> void: _bot_use = true],
				["the late joiner", func() -> bool: return _bot_time >= 15.0 and _bot_crewmate(2) != null,
					func() -> void: _bot_use = false; _bot_time = 15.0],
				[16.0, func() -> void: hook.call().request_release(hand_transform(), Vector3.ZERO)],
				[16.5, func() -> void: _bot_roll = -1.0],
				[17.5, func() -> void: _bot_roll = 0.0],
				[18.5, func() -> void: _bot_teleport(Vector3(22.8, 12.1, 0.0))],
				[19.0, func() -> void: _bot_item().request_pickup()],
			]
	return [
		[2.0, func() -> void: _bot_teleport(Vector3(-3.0, 0.1, -2.0))],
		[2.5, func() -> void: _bot_item().request_pickup()],
		[3.5, func() -> void: _bot_item().request_release(hand_transform(), Vector3(0, 0, 1.5))],
		[4.5, func() -> void: _bot_item().request_pickup()],
		[5.0, func() -> void: _bot_teleport(Vector3(22.8, 12.1, 0.0))],
		[5.5, func() -> void: _bot_item().request_insert(ItemSocket.find(get_tree(), "TankSocket"))],
		[6.0, func() -> void: GameState.request_gravity(false)],
		[7.0, func() -> void: _bot_item().request_pickup()],
		[7.5, func() -> void: _bot_item().request_release(hand_transform(), Vector3(-1.0, 0, 0))],
		[8.0, func() -> void: _bot_aim_at_rail()],
		[9.0, func() -> void: _bot_grip = false],
		# LMB grab: grab the drifting tank, let go, grab it again, E to carry,
		# let go of LMB (it stays in hand), then socket it. Each reach moves
		# the bot next to the tank first, so the host sees it in reach.
		[10.0, func() -> void: _bot_reach_for(_bot_item(), Vector3(0, 0, 1.0), false)],
		[10.5, func() -> void: _bot_reach_for(_bot_item(), Vector3(0, 0, 1.0))],
		[11.0, func() -> void: _bot_grip = false],
		[11.5, func() -> void: _bot_reach_for(_bot_item(), Vector3(0, 0, 1.0), false)],
		[12.0, func() -> void: _bot_reach_for(_bot_item(), Vector3(0, 0, 1.0))],
		[12.5, func() -> void: _interact()],
		[13.0, func() -> void: _bot_grip = false],
		[13.5, func() -> void: _bot_teleport(Vector3(22.8, 12.1, 0.0))],
		[14.0, func() -> void: _bot_item().request_insert(ItemSocket.find(get_tree(), "TankSocket"))],
		# A secured tank can't be grabbed.
		[14.5, func() -> void: _bot_reach_for(_bot_item(), Vector3(-1.0, 0, 0))],
		[15.0, func() -> void: _bot_grip = false],
		# Grip the bay's floor and hold each movement key: the hand stays put.
		# The late joiner has to see that too. The times after this count from here.
		["the late joiner", func() -> bool: return _bot_time >= 15.5 and _bot_crewmate(2) != null,
			func() -> void: _bot_grip_floor(Vector3(2.0, 0.05, 2.0)); _bot_time = 15.5],
		[16.0, func() -> void: _bot_move = Vector2(0, -1)],
		[16.8, func() -> void: _bot_move = Vector2(1, 0)],
		[17.6, func() -> void: _bot_move = Vector2(0, 1)],
		[18.4, func() -> void: _bot_move = Vector2(-1, 0)],
		[19.2, func() -> void: _bot_move = Vector2.ZERO],
		[19.5, func() -> void: _bot_grip = false],
		# The "items-host" host takes the tank 4 s after the late joiner is in, or later.
		# Grip can't grab it from the host's hand, and a grab sent anyway (as
		# from a stale view) is denied: the host keeps it.
		["the host to hold the tank", func() -> bool: return _bot_time >= 20.0 and _bot_item().net_state == Item.State.HELD,
			func() -> void: _bot_reach_for(_bot_item(), Vector3(-1.0, 0, 0)); _bot_time = 20.0],
		[20.5, func() -> void: _bot_grip = false],
		[21.0, func() -> void: _bot_item().request_pickup(true)],
	]


## A tap of a key, through the same code as a real one.
func _bot_key(action: StringName) -> void:
	_bot_press(action, true)
	_bot_press(action, false)


func _bot_press(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	_unhandled_input(event)


## The one docket there is, or null.
func _bot_docket() -> Docket:
	for item in get_tree().get_nodes_in_group("items"):
		if item is Docket and not item.is_queued_for_deletion():
			return item
	return null


## Which docket there is and where, as the host last said: "2 held", "2 loose",
## "2 slot" (the terminal's) or "2 clip" (the desk's). "" if there's none.
func _bot_docket_word() -> String:
	var docket := _bot_docket()
	if docket == null:
		return ""
	var where: String = Item.STATE_NAMES[docket.net_state]
	if docket.net_state == Item.State.SECURED:
		where = "clip" if docket.is_clipped() else "slot"
	return "%s %s" % [docket.name.trim_prefix("Docket"), where]


# What waiting steps wait for. Each is true as soon as this peer has seen it.

## Nothing: for a step that only has to come after the one before.
func _bot_go() -> bool:
	return true


## Whether the host sees this player where it is. It checks what's in reach from there.
func _bot_arrived() -> bool:
	return multiplayer.is_server() or _bot_host_sees.distance_to(global_position) < 0.3


func _bot_aims_at(target: Object) -> bool:
	# The host measures from what's in hand to a socket, so its own bot waits for that to
	# have come along after a teleport, as _bot_arrived() does for a client's.
	return target != null and _bot_arrived() and (not multiplayer.is_server() or _bot_items_here()) \
		and interact_target() == target


## The docket, or the socket it's in.
func _bot_aims_at_docket() -> bool:
	var target := interact_target()
	return target is Docket or (target is ItemSocket and target.shown_occupant() is Docket)


func _bot_can_step_up() -> bool:
	var terminal := ContractTerminal.find(get_tree())
	return terminal.can_interact() and _bot_aims_at(terminal)


## Whether E puts the docket in this player's hand into the terminal, for the pay.
func _bot_can_hand_in() -> bool:
	return _bot_aims_at(ContractTerminal.find(get_tree())) and hud_state().hint == "E: hand in the docket to get paid"


func _bot_is_user() -> bool:
	return using_terminal() != null


## Whether this peer's contract terminal has drawn all of these.
func _bot_screen_has(...texts: Array) -> bool:
	var shown := ContractTerminal.find(get_tree()).screen.text()
	return texts.all(func(text: String) -> bool: return text in shown)


## The player who joined `i`th (0 is the host), or null.
func _bot_crewmate(i: int) -> Player:
	return get_parent().get_child(i) as Player if i < get_parent().get_child_count() else null


## Whether this peer sees player `by` hold player `who`, close together.
func _bot_sees_tow(by: int, who: int) -> bool:
	var one := _bot_crewmate(by)
	var other := _bot_crewmate(who)
	if one == null or other == null or one.grab.held() != other:
		return false
	var gap := one.drawn_position().distance_to(other.drawn_position())
	return gap > 0.6 and gap < 1.3


## Whether this peer sees linked players `anchor` and `other` at rest, the first one
## holding on to the ship.
func _bot_sees_stop(anchor: int, other: int) -> bool:
	var one := _bot_crewmate(anchor)
	var two := _bot_crewmate(other)
	return one.grab.partner() == two and one.is_gripping() and _bot_waited > 0.3 \
		and one.current_velocity().length() < 0.05 and two.current_velocity().length() < 0.05 \
		and one.drawn_position().distance_to(two.drawn_position()) < 1.4


## Whether the host has answered this player's last grab.
func _bot_answered() -> bool:
	return not grab._asking


func _bot_say_time(what: String) -> void:
	print("[bot] %s t=%.3f" % [what, Time.get_unix_time_from_system()])


func _bot_say_speed(what: String) -> void:
	print("[bot] speed of the %s %.3f %.3f %.3f" % [what, velocity.x, velocity.y, velocity.z])


## Tells every peer something, such as "saw list", as this player's name (10 letters at
## most). That's reliable and in order with everything else, and needs no message of its
## own. The others wait for it with _bot_told() or _bot_all_told().
## Where the turret test's gunner aims, in radians.
const BOT_AIM := Vector2(0.5, -0.25)


func _bot_turret(side: float) -> BallTurret:
	for turret: BallTurret in BallTurret.all(get_tree()):
		if turret.side == side:
			return turret
	return null


## In front of a turret's hatch, looking at it.
func _bot_at_hatch(side: float) -> void:
	_bot_aim(Vector3(side * 8.0, 0.05, V2Layout.data.blister.z), -side * PI / 2.0)


func _bot_turret_client() -> Array:
	var port := _bot_turret(-1.0)
	var star := _bot_turret(1.0)
	var in_port := func() -> bool: return port.user == peer_id() and port.mode == BallTurret.Mode.OUT
	return [
		["to start", func() -> bool: return _bot_time > 1.0,
			func() -> void: _bot_teleport(_bot_by_item(_bot_named("AirTank1")))],
		["the host to see it by the tank", _bot_arrived, func() -> void: _bot_named("AirTank1").request_pickup()],
		["the tank in hand", func() -> bool: return held_item() != null, func() -> void: _bot_at_hatch(-1.0)],
		["the host to see it at the hatch", _bot_arrived, func() -> void:
			print("[bot] E at %s" % [interact_target().name if interact_target() else "nothing"])
			_interact()],
		["to ride out", in_port, func() -> void: port.ask_aim(BOT_AIM)],
		["the guns on the aim", func() -> bool: return port.aim.distance_to(BOT_AIM) < 0.01,
			func() -> void: port.trigger = true],
		["ten shots", func() -> bool: return port.shots >= 10, func() -> void:
			port.trigger = false
			_bot_tell("fired")],
		["the late joiner to have seen it", func() -> bool: return _bot_told("seen"),
			func() -> void: _bot_leave = true],
		["to be back where it got in", func() -> bool: return _seated == null and held_item() != null \
				and absf(global_position.x + 8.0) < 0.3, func() -> void:
			_bot_leave = false
			_bot_tell("back")],
		["the race", func() -> bool: return _bot_told("race"), func() -> void: _bot_at_hatch(1.0)],
		["the host to see it at the other hatch", _bot_arrived, func() -> void:
			star.request("sit")
			_bot_tell("asked")],
		["its turn to quit", func() -> bool: return _bot_told("quit"), func() -> void: _bot_at_hatch(-1.0)],
		["the host to see it there again", _bot_arrived, func() -> void: port.request("sit")],
		["to ride out again, without gravity", in_port, func() -> void: get_tree().quit()],
	]


func _bot_turret_host() -> Array:
	var port := _bot_turret(-1.0)
	var star := _bot_turret(1.0)
	return [
		["the client to be back", func() -> bool: return _bot_told("back"), func() -> void:
			GameState.request_gravity(false)
			_bot_at_hatch(1.0)
			_bot_tell("race")],
		["to be at the hatch", func() -> bool: return _bot_time > 0.5, func() -> void: star.request("sit")],
		["the client to have asked too", func() -> bool: return _bot_told("asked") and star.mode == BallTurret.Mode.OUT,
			func() -> void:
				star.ask_aim(Vector2(-0.4, 0.3))
				star.trigger = true],
		["five shots", func() -> bool: return star.shots >= 5, func() -> void:
			star.trigger = false
			LifeSupport.find(get_tree())._host_black_out(self)],
		["the empty turret back in", func() -> bool: return star.user == 0 and star.mode == BallTurret.Mode.IN \
				and not is_blacked_out(), func() -> void: _bot_tell("quit")],
		["the client out again", func() -> bool: return port.user != 0 and port.mode == BallTurret.Mode.OUT,
			func() -> void: pass],
		["it back in after the client quit", func() -> bool: return port.user == 0 and port.mode == BallTurret.Mode.IN,
			func() -> void: _bot_time = 0.0],
		[2.0, func() -> void: get_tree().quit()],
	]


func _bot_tell(word: String) -> void:
	print("[bot] tells: %s" % word)
	request_look(look.merged({"name": word}, true))


## Whether any other player has told that, last.
func _bot_told(word: String) -> bool:
	return get_tree().get_nodes_in_group("players").any(
		func(player: Player) -> bool: return player != self and player.look.name == word)


## Whether all the other players have, and there are `count` of them.
func _bot_all_told(word: String, count: int) -> bool:
	var others := get_tree().get_nodes_in_group("players").filter(func(player: Player) -> bool: return player != self)
	return others.size() == count and others.all(func(player: Player) -> bool: return player.look.name == word)


## Whether the other players, in the order they joined, have told these.
func _bot_have_told(words: Array) -> bool:
	var told := get_parent().get_children().filter(func(player: Player) -> bool: return player != self) \
		.map(func(player: Player) -> String: return player.look.name)
	return told == words


## A client's waiting bot asks the host whether it sees the bot, and what it carries, where
## it says it is.
## Positions go out unreliably, so a request sent after a teleport can overtake them.
@rpc("authority", "reliable")
func _bot_ask_host(at: Vector3) -> void:
	if multiplayer.is_server() and global_position.distance_to(at) < 0.3 and _bot_items_here():
		_bot_host_answers.rpc_id(peer_id(), global_position)


## Host: whether what this player holds or wears came along when the bot teleported.
## Physics takes a tick to move it and can put it back until then, and the host refuses to
## put an item in a socket that's far from it.
func _bot_items_here() -> bool:
	for item: Item in get_tree().get_nodes_in_group("items"):
		if item.net_holder != peer_id() or item.net_state not in [Item.State.HELD, Item.State.WORN]:
			continue
		var body := PhysicsServer3D.body_get_direct_state(item.get_rid()).transform.origin
		if maxf(body.distance_to(global_position), item.global_position.distance_to(global_position)) > 3.0:
			return false
	return true


@rpc("any_peer", "reliable")
func _bot_host_answers(at: Vector3) -> void:
	if multiplayer.get_remote_sender_id() == 1:
		_bot_host_sees = at


func _bot_take(board: ContractBoard, id: String) -> void:
	print("[bot] take %s: %s" % [id, board.host_take(id)])


## Host: puts a course on the star chart, leg by leg, for the lever to fly.
func _bot_plot(places: Array) -> void:
	for place: String in places:
		print("[bot] plot %s: %s" % [place, StarChart.find(get_tree()).host_add(place)])


## Where the "tow" bots go on the ship they're on, each a place for the feet in zero-g.
## The tow starts at "ready", with the host 1.2 m behind, and flies forward through two
## doorways: from the engine room to the bridge, or aboard the Jerry-Rig v2 up the port
## gallery to the landing.
func _bot_tow_places() -> Dictionary:
	if get_node_or_null("/root/Main/World/Doors") == null:
		return {"ready": Vector3(0.0, 0.3, 5.0), "bridge": Vector3(-0.5, 0.6, -9.9),
			"terminal": BOT_AT_TERMINAL + Vector3.UP * 0.3, "beside_terminal": Vector3(0, 0, 1.2), "last": Vector3(0.0, 0.6, -10.0)}
	var crew: float = V2Layout.data.floors.crew
	var terminal := ContractTerminal.find(get_tree())
	return {"ready": Vector3(-4.65, crew + 0.3, 10.9), "bridge": Vector3(-0.5, crew + 0.6, -18.0),
		"terminal": _bot_in_front(terminal, 1.2) + Vector3.UP * 0.25, "beside_terminal": Vector3(-1.2, 0, 0),
		"last": Vector3(0.0, crew + 0.6, -18.5)}


func _bot_upgrade(action: String, id: String) -> void:
	var upgrades := ShipUpgrades.find(get_tree())
	print("[bot] %s %s: %s" % [action, id, upgrades.host_fit(id) if action == "fit" else upgrades.host_remove(id)])


func _bot_teleport(at: Vector3) -> void:
	global_position = at
	_bot_host_sees = Vector3.INF
	velocity = Vector3.ZERO


## Where the eyes are with the body where it is now. The camera itself may still be drawn a
## few cm off, on its way from the tick before (_smooth_view()), and an aim worked out from
## there ends up beside a small target.
func _bot_eyes() -> Vector3:
	_head.position = _head_rest
	return _camera.global_position


## Puts the feet at `at`, looking level along `yaw`.
func _bot_aim(at: Vector3, yaw: float) -> void:
	_bot_teleport(at)
	reset_look(yaw, 0.0)


## Puts the feet at `at`, looking straight at `target`.
func _bot_look_from(at: Vector3, target: Node3D) -> void:
	_bot_teleport(at)
	reset_look(0.0, 0.0)
	var to := target.global_position - _bot_eyes()
	reset_look(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))


## A standing spot `dist` m in front of `node` (along its +Z), on the deck floor under it.
func _bot_in_front(node: Node3D, dist: float, right := 0.0) -> Vector3:
	var at := node.global_transform * Vector3(right, 0.0, dist)
	# Aboard the Jerry-Rig v2 what's used from a floor can sit a little under its height.
	var height := node.global_position.y + (0.9 if CargoLift.find(get_tree()) else 0.0)
	return Vector3(at.x, _bot_floor(Vector3(at.x, height, at.z)) + 0.05, at.z)


## The floor under a place: a deck's, or aboard the Jerry-Rig v2 the layout's, with its
## pilots' pit.
func _bot_floor(at: Vector3) -> float:
	var room := V2Layout.room_of(at) if CargoLift.find(get_tree()) else ""
	if room != "":
		return V2Layout.floor_at(room, Vector2(at.x, at.z))
	return 3.5 if at.y > 3.5 else 0.0


## At the pilot's desk: `right` of its middle, `off` from it.
func _bot_at_desk(right: float, off := 0.85) -> Vector3:
	return _bot_in_front(get_tree().root.find_child("BridgeConsole", true, false), off, right)


## In front of the contract terminal. Two closer than PlayerPush.DISTANCE push each other
## away, and in zero-g they drift on, so a second player there stands `right` of the first.
func _bot_at_terminal(right := 0.0) -> Vector3:
	# Aboard the Jerry-Rig v2 a wall is right of it: that spot is round the other side
	# instead, past the one left of the first and nearer to the desk.
	if right > 0.0 and CargoLift.find(get_tree()):
		return _bot_in_front(ContractTerminal.find(get_tree()), 0.9, -1.45)
	return _bot_in_front(ContractTerminal.find(get_tree()), 1.65, right)


## By thruster 1's port, in reach of its lever and hose.
func _bot_at_thruster() -> Vector3:
	return _bot_in_front(ItemSocket.find(get_tree(), "ThrusterPort1"), 1.02)


## Between the four ports, in reach of all their levers.
func _bot_at_levers() -> Vector3:
	var middle := Vector3.ZERO
	for i in EngineView.BAYS:
		middle += ItemSocket.find(get_tree(), "ThrusterPort%d" % (i + 1)).global_position / EngineView.BAYS
	return Vector3(middle.x, _bot_floor(middle) + 0.05, middle.z)


## In front of the oxygen recycler, or `right` of that.
func _bot_at_recycler(right := 0.0) -> Vector3:
	return _bot_in_front(get_tree().get_first_node_in_group("ship_systems"), 1.8, right)


## A clear standing spot near `item` on the deck under it, within reach and not behind a wall.
func _bot_by_item(item: Node3D) -> Vector3:
	var origin := item.global_position
	var floor_y := _bot_floor(origin)
	for dist: float in [1.1, 0.85, 1.4]:
		for step in 16:
			var angle := step * TAU / 16.0
			var at := Vector3(origin.x + cos(angle) * dist, floor_y + 0.05, origin.z + sin(angle) * dist)
			if not _fits(at, false):
				continue
			var floor_hit := _ray(at + Vector3.UP * 0.2, at + Vector3.DOWN * 0.3, LAYER_WORLD)
			if floor_hit.is_empty() or absf(floor_hit.position.y - floor_y) > 0.15:
				continue
			if _ray(at + Vector3.UP * 1.4, origin + Vector3.UP * 0.1, LAYER_WORLD).is_empty():
				return at
	return Vector3(origin.x, floor_y + 0.05, origin.z)


## Puts the feet at `at`, looking level at what's over `spot`.
func _bot_look_at_spot(at: Vector3, spot: Vector3) -> void:
	_bot_aim(at, atan2(at.x - spot.x, at.z - spot.z))


## Turns to look at a crewmate's chest, without moving.
func _bot_face(mate: Player) -> void:
	var to := mate.global_position + Vector3.UP * CrewGrab.CHEST - _bot_eyes()
	reset_look(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))


func _bot_aim_at_rail() -> void:
	_bot_teleport(Vector3(18.0, 12.1, -3.5))
	reset_look(0.0, deg_to_rad(-20.0))
	_bot_grip = true


## Puts the feet at `at`, looking down, and holds Grip to catch the floor.
func _bot_grip_floor(at: Vector3) -> void:
	_bot_teleport(at)
	reset_look(0.0, deg_to_rad(-80.0))
	_bot_grip = true


## Puts the eyes `offset` from `item`, looking at it, and holds Grip if `grip`.
func _bot_reach_for(item: Item, offset: Vector3, grip := true) -> void:
	reset_look(atan2(offset.x, offset.z), 0.0)
	var eyes := _bot_eyes() - global_position
	_bot_teleport(item.global_position + offset - eyes)
	_bot_grip = grip


func _bot_item() -> Item:
	return get_tree().get_first_node_in_group("items")


## Host only, with gravity off: leaves the tanks that start in racks outside the workshop's two
## air tanks hanging loose in front of them, for the tests that need loose things aboard.
func _bot_unrack() -> void:
	for item: Item in get_tree().get_nodes_in_group("items"):
		var socket := ItemSocket.find(get_tree(), item.net_socket)
		if socket is SparesSocket and item.item_type in [&"tank", &"air_tank"] \
				and not item.name in [&"AirTank1", &"AirTank2"]:
			item.host_place(socket.mount_transform().translated_local(Vector3(0, 0, 0.7)))


func _bot_named(item_name: String) -> Item:
	for item: Item in get_tree().get_nodes_in_group("items"):
		if item.name == item_name:
			return item
	push_error("bot: no item %s" % item_name)
	return null
