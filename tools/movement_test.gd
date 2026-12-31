extends SceneTree
## Headless movement regression test. Run it with tools/movement_test.sh, or
## directly: godot --headless --path . -s res://tools/movement_test.gd
##
## Hosts a session, then drives the host's player ("1") with simulated input
## through scripted phases. A world with "doorways" also walks through each of
## them and back with gravity on. Each phase has a timeout and asserts what the
## player should do. Thresholds come from Player and GrapplingHook constants.
## The jetpack phases turn the player's jetpack on with host_set_jetpack, and
## every phase starts with it off. Every frame, the player
## must stay inside the room and must not pass through a wall between frames
## (CSG collision is a hollow shell, so a shape query can't see a player that
## ended up inside one; a ray along the path can).
##
## The world comes from --world=NAME after `--` (main.gd loads it), default
## test_room. tools/movement_test.sh runs it for the M1 test room and for the
## Jerry-Rig. Each world's places and limits are in WORLDS. A world with an
## exterior hull also checks, before moving, that the hull stays out of every
## room and has collision on the ship layer.
##
## The Jerry-Rig v2's entry has only the places picked by hand. The rest, its ladders and
## doorways and which room a player is in, comes from its layout (_from_layout()). With
## ROUTES=1 it runs the phases about finding a way round that ship instead: every doorway,
## the railings, the ladders both ways, and flying round it without gravity as a player
## would, from one thing to hold to the next. Those need no real time, so
## tools/movement_test.sh runs them with --fixed-fps.
##
## Exits 0 when every phase passes, 1 on the first failure.

const DEFAULT_PORT := 24612
## How fast each push of a zero-g route launches (m/s), whatever PUSH_MAX_SPEED is.
const ROUTE_PUSH_SPEED := 3.0
const ROUTES_TIMEOUT_S := 1500.0  # In the game's time, which --fixed-fps lets run faster.
const OVERALL_TIMEOUT_S := 300.0  # The Jerry-Rig takes about 195 s with every upgrade. Each phase has its own limit too.
const ROOM_MARGIN := 0.05
const STILL_SPEED := 0.1
const PLAYER_RADIUS := 0.35
## The even-movement phase: the frame rates it draws at, how long each move settles
## and is then watched, how far a drawn frame's movement may be off (as a share of
## an average frame's), and how far a held item or the grip marker may move
## against the view in a frame (m).
const DRAWN_FPS: Array[int] = [60, 120, 144]
const EVEN_MOVES: Array[String] = ["walk", "drift", "rail", "item"]
const EVEN_SETTLE_S := 0.45
const EVEN_WATCH_S := 0.3
const EVEN_TOLERANCE := 0.1
const VIEW_TOLERANCE := 0.005
## Climbs onto a deck to watch (_phase_mantle): the frame rate, and what happens.
## "gravity off" and "black out" happen that many ticks into the climb.
const MANTLES: Array[Dictionary] = [
	{"fps": 60}, {"fps": 120, "item": true}, {"fps": 144, "let_go": true},
	{"fps": 60, "gravity off": 1}, {"fps": 60, "gravity off": 4}, {"fps": 60, "gravity off": 7},
	# Going over the edge, past the rungs and between the uprights.
	{"fps": 60, "gravity off": 9}, {"fps": 60, "gravity off": 10}, {"fps": 60, "gravity off": 11},
	{"fps": 60, "gravity off": 12}, {"fps": 60, "gravity off": 13}, {"fps": 60, "gravity off": 14},
	{"fps": 60, "gravity off": 16}, {"fps": 60, "black out": 10},
]
const MOVE_KEYS: Array[String] = ["move_forward", "move_right", "move_back", "move_left"]

## Per world: the regions the player's feet must stay in, where each phase
## starts ([feet position, yaw]), the stretch of the ladder climb that's timed
## (feet y), where the mantle must put the feet, the deck floor height, and the
## feet heights where the push up the shaft must be caught and settle.
## "rail_slide": [feet position, yaw, rail name under World/Rails] for a
## horizontal rail across the view, about a meter ahead, to slide along.
## "doorways" (optional): [name, feet position in the hall, yaw toward the
## doorway, how far to walk through it] for each doorway to walk through and back.
## "hook_reel": [feet position, yaw] facing a wall about 7-9 m away, level, to
## fire the grappling hook at and reel in to. "hook_miss": [feet position, yaw]
## facing open space with nothing within the hook's range.
## "bridge_climb" (optional): a second ladder, with the same keys as the first,
## and "descent": the way back down it. From "start" ([feet position, yaw]) walk
## forward to z "walk_to_z", face "back_yaw", back off the edge, grip the ladder
## once the feet pass x "grip_x" and climb down to "floor_y".
## "zero_g_route" (optional): "start" beside a ladder ([feet position, yaw]), the
## feet height to pull up to ("pull_to_y"), then legs of [where to push toward,
## the region the feet must end up in, whether to catch something there or just
## drift through].
## "deck_route" (optional): another such route. Without "pull_to_y" it starts by
## gripping the floor at "start", and nothing moves by hand.
## "railing" (optional): "starts" to walk into a railing from, facing "yaw",
## staying in "deck", and floor areas "under" the deck that must have "headroom"
## (m) clear of anything solid.
## "under_upgraded" is those areas when every upgrade is fitted.
## "sealed_from" (optional): eye positions that must see only the ship's inside.
## "stabilizer" (optional): the gravity stabilizer's path under Main, "stand"
## (feet) to work its controls from, and "aisle": [feet, yaw, the z to walk to],
## the way past it.
## "engine_reach" (optional): the path under Main of an EngineView, and where to
## stand (feet) to reach each bay's port and the hose rack.
## "lounge" and "desk" (optional): a deck's height "deck_y" and the places to walk to on
## it ("walk", x and z). A desk also has the "rails" to drift to.
## "solid" (optional): things nobody can pass through: [name, its two ends seen from
## above (x and z), the feet positions to move at the middle of it from, and the
## heights to throw items at it from]. "solid_upgraded" is more of them, there when
## every upgrade is fitted.
## "window" (optional): the handrail across the bridge window ("rail"), the wall "z"
## where everyone and everything stops, and the opening's "x" and "y" range.
## A ladder's "off" (optional) is the yaw to turn to at its top, when the wall goes on above
## it and the deck is to one side.
## "ladders", "v2_doorways" and "routes": for the phases of ROUTES=1, see _from_layout().
## "exterior" (optional): the exterior hull's path under Main, and
## "exterior_probe": [from, to] for a ray from outside that must hit it.
const WORLDS := {
	# scenes/ship/test_room.tscn: a 12 m shaft, ladder on its east wall.
	"test_room": {
		"rooms": [
			AABB(Vector3(-6.0, -0.2, -5.0), Vector3(12.0, 4.2, 10.0)),  # bay
			AABB(Vector3(6.0, -0.2, -1.2), Vector3(10.0, 2.8, 2.4)),    # corridor
			AABB(Vector3(16.0, -0.2, -1.5), Vector3(3.0, 12.4, 3.0)),   # shaft
			AABB(Vector3(12.0, 11.8, -5.0), Vector3(12.0, 4.2, 10.0)),  # upper deck
		],
		"ladder": [Vector3(18.2, 0.05, 0.1), -PI / 2.0],  # facing +x, at the rungs
		"climb_timed": Vector2(3.0, 8.0),
		"deck_floor_y": 12.0,
		# Past the shaft's east wall (x 19.0..19.5), short of the deck's east
		# wall (x 24), on the deck floor.
		"mantle_area": AABB(Vector3(19.5, 11.8, -5.0), Vector3(4.5, 0.4, 10.0)),
		"shaft_floor": [Vector3(17.5, 0.05, 0.0), -PI / 2.0],
		"catch_y": Vector2(12.0, 14.5),
		"settle_y": Vector2(13.0, 14.5),
		"open_space": [Vector3(-3.0, 1.0, 0.0), 0.0],  # bay, facing -z
		"rail_slide": [Vector3(0.0, 0.05, -4.0), 0.0, "BayRailNorth"],  # facing -z
		"hook_reel": [Vector3(2.0, 0.5, 0.0), PI / 2.0],  # bay, facing the west wall
		# Bay's west side, facing +x through the corridor to the shaft's far wall.
		"hook_miss": [Vector3(-5.0, 0.05, 0.0), -PI / 2.0],
	},
	# scenes/ship/jerry_rig.tscn: a 3.5 m shaft from the shaft room up through
	# the hatch to the crew deck, ladder on the corridor wall (x 1.65).
	# Regions run to the wall center lines, so they cover the doorways.
	"jerry_rig": {
		"rooms": [
			AABB(Vector3(-5.0, -0.2, -14.0), Vector3(10.0, 3.2, 7.0)),  # bridge
			# Over the bridge, in steps under the sloped ceiling.
			AABB(Vector3(-3.2, 2.8, -8.6), Vector3(6.4, 3.7, 1.6)),
			AABB(Vector3(-3.2, 2.8, -10.0), Vector3(6.4, 1.9, 1.4)),
			AABB(Vector3(-0.75, 3.3, -7.2), Vector3(1.5, 2.6, 0.4)),    # opening to the crew hall
			AABB(Vector3(-7.0, -0.2, -7.0), Vector3(14.0, 3.2, 11.0)),  # main deck mid
			AABB(Vector3(1.65, -0.2, 0.8), Vector3(2.4, 3.8, 2.4)),     # shaft
			AABB(Vector3(-7.0, 3.3, -7.0), Vector3(14.0, 3.2, 10.5)),   # crew deck
			AABB(Vector3(-0.85, 3.3, 3.4), Vector3(1.7, 2.6, 0.75)),    # opening to the observation deck
			AABB(Vector3(-7.0, -0.2, 4.0), Vector3(14.0, 6.7, 8.0)),    # engine room
		],
		"ladder": [Vector3(2.6, 0.05, 2.0), PI / 2.0],  # facing -x, at the rungs
		"climb_timed": Vector2(0.8, 1.7),
		"deck_floor_y": 3.5,
		# West of the hatch rim (x 1.45), over the corridor, on the crew deck.
		"mantle_area": AABB(Vector3(-1.5, 3.3, 0.8), Vector3(2.95, 0.4, 2.4)),
		"shaft_floor": [Vector3(2.85, 0.05, 2.0), -PI / 2.0],
		# Caught on the crew deck ceiling (y 6.5) once the head is through the
		# hatch, then held HOLD_DISTANCE below it.
		"catch_y": Vector2(2.5, 4.5),
		"settle_y": Vector2(3.6, 4.6),
		# Engine room, between the observation deck and the upper thruster bays,
		# above the gas tanks, facing port. The floor below is clear too.
		"open_space": [Vector3(3.5, 3.6, 8.05), PI / 2.0],
		# Facing +z, near the rail's starboard end: the rail is 3.2 m long, and D slides about 2.7 m to -x.
		"rail_slide": [Vector3(1.3, 0.05, 10.9), PI, "EngineRailStern"],
		# Facing starboard, so D slides aft, past the fuel pump at z 6.2, and A back.
		"rail_slide_upgraded": [Vector3(5.97, 0.05, 5.3), -PI / 2.0, "EngineRailStarboard"],
		# Engine room, under the observation deck, facing the port wall forward of the recycler.
		"hook_reel": [Vector3(0.5, 0.5, 6.0), PI / 2.0],
		# Engine room, forward of the gas tank, facing the bow down the hall to the bridge.
		"hook_miss": [Vector3(0.0, 0.05, 6.4), 0.0],
		# From the middle of each octagonal hall, 2.6 m: through the side wall
		# and the lower corner panel into the room.
		"doorways": [
			["bridge", Vector3(0.0, 0.05, -5.5), 0.0, 2.6],
			["engine room", Vector3(0.0, 0.05, 2.5), PI, 2.6],
			["artillery (port)", Vector3(0.0, 0.05, -4.5), PI / 2.0, 2.6],
			["utility", Vector3(0.0, 0.05, 1.5), PI / 2.0, 2.6],
			["artillery (starboard)", Vector3(0.0, 0.05, -4.5), -PI / 2.0, 2.6],
			["cargo", Vector3(0.0, 0.05, -0.6), -PI / 2.0, 2.6],
			["crew 1", Vector3(0.0, 3.55, -4.5), PI / 2.0, 2.6],
			["crew 2", Vector3(0.0, 3.55, -0.3), PI / 2.0, 2.6],
			["crew 3", Vector3(0.0, 3.55, -4.5), -PI / 2.0, 2.6],
			# Onto the platform, short of its guard rail.
			["bridge ladder", Vector3(0.0, 3.55, -5.5), 0.0, 2.1],
			["observation deck", Vector3(0.0, 3.55, 2.5), PI, 2.6],
			["electrical room", Vector3(3.0, 3.55, 5.3), -PI / 2.0, 2.6],
		],
		"bridge_climb": {
			"ladder": [Vector3(-2.05, 0.05, -7.7), -PI / 2.0],  # facing +x, at the rungs
			"climb_timed": Vector2(0.8, 1.7),
			"deck_floor_y": 3.5,
			"mantle_area": AABB(Vector3(-1.5, 3.3, -8.25), Vector3(2.8, 0.4, 1.1)),  # the platform
			"descent": {"start": [Vector3(0.0, 3.55, -5.5), 0.0], "walk_to_z": -7.5,
				"back_yaw": -PI / 2.0, "grip_x": -1.6, "floor_y": 0.0},
		},
		# Up the ladder, between its uprights to the platform's guard rail, into
		# the crew hall, and back the same way out over the bridge.
		"zero_g_route": {
			"start": [Vector3(-2.05, 0.05, -7.7), -PI / 2.0],
			"pull_to_y": 3.75,
			"legs": [
				# Right through, past the uprights: the push to the crew hall needs the run.
				[Vector3(-0.1, 4.5, -8.2), AABB(Vector3(-1.1, 3.4, -8.3), Vector3(2.4, 1.4, 1.2)), true],
				[Vector3(0.0, 5.4, -5.0), AABB(Vector3(-1.4, 3.4, -6.6), Vector3(2.8, 1.4, 4.0)), true],
				[Vector3(-0.1, 4.9, -8.2), AABB(Vector3(-1.5, 3.4, -8.3), Vector3(2.8, 1.4, 1.2)), true],
				[Vector3(-3.0, 4.9, -7.7), AABB(Vector3(-3.2, 2.8, -8.6), Vector3(1.2, 2.0, 1.6)), false],
			],
		},
		# The observation deck: walk into the railing at each x, facing the
		# stern. Over "under", nothing solid is lower than "headroom".
		"railing": {
			"starts": [Vector3(-6.3, 3.55, 5.6), Vector3(-1.0, 3.55, 5.0), Vector3(1.0, 3.55, 5.0), Vector3(3.3, 3.55, 5.0)],
			"yaw": PI,
			"deck": AABB(Vector3(-6.85, 3.4, 4.15), Vector3(10.8, 1.5, 2.27)),
			# To the stabilizer, and past it to the starboard wall, under the electrical room.
			"under": [AABB(Vector3(-6.7, 0.0, 4.9), Vector3(9.6, 0.0, 1.5)), AABB(Vector3(5.6, 0.0, 4.4), Vector3(1.0, 0.0, 2.0))],
			# Clear of the battery and the fuel pump.
			"under_upgraded": [AABB(Vector3(-6.1, 0.0, 4.9), Vector3(9.0, 0.0, 1.5)), AABB(Vector3(5.6, 0.0, 4.4), Vector3(0.85, 0.0, 2.0))],
			"headroom": 3.2,
		},
		# Push off the engine room floor at the stern to the ceiling, in over the
		# railing, and along it. In through the electrical room's doorway and
		# out again, along the deck, and back over the railing and the gas tank to the
		# stern, between the thruster bays, and down to the floor.
		"deck_route": {
			"start": [Vector3(-1.2, 0.05, 10.3), 0.0],
			"legs": [
				[Vector3(-1.2, 6.5, 9.6), AABB(Vector3(-2.45, 3.8, 8.0), Vector3(4.9, 1.4, 3.0)), true],
				[Vector3(-1.6, 6.3, 4.15), AABB(Vector3(-6.85, 3.4, 4.15), Vector3(5.85, 1.8, 2.0)), true],
				[Vector3(3.2, 4.6, 6.42), AABB(Vector3(2.2, 3.4, 4.8), Vector3(1.7, 1.8, 1.62)), true],
				[Vector3(5.5, 5.3, 4.6), AABB(Vector3(4.6, 3.4, 4.4), Vector3(1.9, 0.9, 2.0)), true],
				[Vector3(2.5, 5.1, 6.0), AABB(Vector3(-6.85, 3.4, 4.15), Vector3(10.6, 1.8, 2.27)), true],  # It slides a long way.
				[Vector3(-2.6, 6.5, 5.9), AABB(Vector3(-6.85, 3.9, 4.15), Vector3(5.85, 1.3, 2.27)), true],
				[Vector3(-0.8, 6.5, 5.6), AABB(Vector3(-2.4, 3.9, 4.15), Vector3(2.4, 1.3, 2.27)), true],
				[Vector3(-1.2, 6.3, 11.85), AABB(Vector3(-2.45, 3.0, 9.5), Vector3(4.9, 2.2, 2.35)), true],
				[Vector3(-1.2, 0.0, 10.3), AABB(Vector3(-2.45, -0.1, 9.06), Vector3(4.9, 1.2, 2.8)), true],
			],
		},
		"sealed_from": [
			Vector3(-1.0, 5.1, -7.7), Vector3(1.0, 5.1, -7.7), Vector3(0.0, 6.2, -8.0), Vector3(0.0, 3.8, -7.0),
			Vector3(0.0, 5.1, -6.0), Vector3(-3.0, 6.3, -7.3), Vector3(3.0, 6.3, -7.3), Vector3(-3.0, 4.5, -9.5),
			Vector3(3.0, 4.5, -9.5), Vector3(-2.35, 1.6, -7.7), Vector3(0.0, 1.6, -11.0),
			# Round the observation deck's doorway, in it, and under the deck.
			Vector3(0.0, 5.1, 2.5), Vector3(0.0, 5.1, 3.75), Vector3(-0.8, 3.6, 3.75), Vector3(0.8, 5.85, 3.75),
			Vector3(0.0, 5.1, 5.2), Vector3(-6.5, 6.3, 4.4), Vector3(0.0, 1.6, 5.2),
			# At the bridge window, over its rail and in the corners beside it.
			Vector3(0.0, 1.9, -13.6), Vector3(-4.0, 2.7, -13.6), Vector3(4.0, 1.0, -13.6), Vector3(-4.6, 2.3, -13.6),
			# In the electrical room, at its window and in its corners, and under it.
			Vector3(5.2, 5.1, 5.4), Vector3(5.1, 5.1, 6.3), Vector3(6.7, 3.6, 6.3), Vector3(4.15, 6.4, 6.3), Vector3(6.7, 5.9, 4.3), Vector3(6.2, 1.6, 4.6),
		],
		"stabilizer": {
			"view": "World/Rooms/EngineRoom/GravityStabilizer",
			"stand": Vector3(2.5, 0.05, 5.45),
			"aisle": [Vector3(6.15, 0.05, 8.0), 0.0, 4.9],
		},
		"engine_reach": {
			"view": "World/Rooms/EngineRoom/Engines",
			"ports": [Vector3(-3.6, 0.05, 8.6), Vector3(3.6, 0.05, 8.6), Vector3(-1.8, 0.05, 10.6), Vector3(1.8, 0.05, 10.6)],
			"rack": Vector3(0.0, 0.05, 10.1),
		},
		# From the crew hall to the lounge, between the hatch lid and the stools,
		# and back (x and z). Then each thing in the lounge is solid: over its
		# middle, how high off the deck its top is.
		"lounge": {
			"deck_y": 3.5,
			"walk": [Vector2(0.0, -3.0), Vector2(0.6, -0.6), Vector2(5.1, -0.6), Vector2(5.1, 1.6), Vector2(5.1, -0.6), Vector2(0.6, 0.6), Vector2(0.6, 2.4)],
			"tops": [["the table", Vector2(5.85, 2.6), 0.785], ["the aft stool", Vector2(4.9, 2.9), 0.465], ["the fore stool", Vector2(5.9, 1.75), 0.465]],
		},
		# From where the chart's user stands, behind the seats, to where the signal's
		# does, and back. Then each wing's rail, and where to drift to it from (feet).
		"desk": {
			"deck_y": 0.0,
			"walk": [Vector2(-1.67, -11.5), Vector2(-1.75, -10.35), Vector2(1.75, -10.35), Vector2(1.67, -11.5), Vector2(1.75, -10.35), Vector2(-1.75, -10.35)],
			"rails": [["DeskRailPort", Vector3(-1.2, 0.5, -9.4)], ["DeskRailStarboard", Vector3(1.2, 0.5, -9.4)]],
		},
		# The bridge ladder from the bridge, from under the platform, and close to
		# the wall on both sides. A height between two rungs, and one at a rung.
		"solid": [
			["the bridge ladder", Vector2(-1.6, -8.2), Vector2(-1.6, -7.25),
				[Vector3(-2.7, 0.05, -7.7), Vector3(-0.5, 0.05, -7.7), Vector3(-2.7, 0.05, -7.5),
				Vector3(-0.5, 0.05, -7.5), Vector3(-2.7, 1.4, -8.0), Vector3(-0.5, 1.4, -8.0)], [1.19, 1.34]],
		],
		# The hook, and the cable over it.
		"solid_upgraded": [
			["the winch", Vector2(4.95, 0.6), Vector2(4.95, 0.6),
				[Vector3(3.8, 0.05, 0.6), Vector3(4.95, 0.05, 1.8), Vector3(4.95, 0.8, 1.8)], [1.37, 1.9]],
		],
		"window": {"rail": "BridgeRailFore", "z": -13.85, "x": Vector2(-4.1, 4.1), "y": Vector2(0.93, 2.87)},
		# scenes/ship/jerry_rig_exterior.tscn. The probe comes down onto the
		# spine over the crew deck.
		"exterior": "World/Exterior",
		"exterior_probe": [Vector3(0.0, 20.0, 0.0), Vector3(0.0, 7.1, 0.0)],
	},
	# scenes/ship/jerry_rig_v2.tscn. See _from_layout() for the rest.
	"jerry_rig_v2": {
		"layout": true,
		# Under the fore ladder's opening, beside the ladder. The push goes up to the landing.
		"shaft_floor": [Vector3(-4.7, 0.05, -8.35), 0.0],
		"catch_y": Vector2(2.5, 4.9),
		"settle_y": Vector2(3.4, 5.1),
		"open_space": [Vector3(-0.8, 2.4, 3.5), 0.0],  # the hold, facing the bow over the crates
		"rail_slide": [Vector3(-4.65, 0.05, -5.5), -PI / 2.0, "PortWall2"],
		"hook_reel": [Vector3(-4.8, 0.5, 4.0), PI],  # down the port passage to its aft end
		"hook_miss": [Vector3(-4.8, 0.05, 9.0), 0.0],  # down the port passage to the bow
		"even": [Vector3(-4.8, 0.05, 9.0), 0.0],  # the engine room has machinery in the way
		"stabilizer": {
			"view": "World/Rooms/Stabilizer/GravityStabilizer",
			"stand": Vector3(6.2, 0.05, 8.25),
		},
		# Where to stand is looked for round each port and reel.
		"engine_reach": {"view": "World/Rooms/Engine/Engines"},
		# Behind the pilots' seats, from one wing of the desk to the other, then each wing's rail.
		"desk": {
			"rails": [["DeskRailPort", Vector3(-1.6, 3.0, -21.3)], ["DeskRailStarboard", Vector3(1.6, 3.0, -21.3)]],
		},
		# The rail over the pilots, behind the glass nose.
		"nose": {"rail": "BridgeOverhead", "from": Vector2(3.55, -20.6)},
	},
}

## Eye heights to travel at in the Jerry-Rig v2: the head is clear of the doorways' tops.
const MAIN_EYES := 1.85
const CREW_EYES := 5.35

## The phases in the engine room, and the exterior. A run with --engine-preset=NAME
## (see scripts/main.gd) is only about the engines, so it skips the rest.
const ENGINE_PHASES: Array[StringName] = [&"_phase_exterior", &"_phase_sealed", &"_phase_stabilizer",
	&"_phase_engine_reach", &"_phase_rail_slide", &"_phase_jet_thrust", &"_phase_jet_roll",
	&"_phase_zero_g_route", &"_phase_railing", &"_phase_doorways", &"_phase_hook_reel", &"_phase_hook_miss"]

var _phases: Array = []
var _run_name := ""  # The world, and the engine preset if there's one.
var _world := "test_room"
var _preset := ""
var _upgraded := false  # --upgrades=all
var _routes := false  # ROUTES=1
var _layout: Script  # V2Layout, in a world with "layout"
var W: Dictionary  # WORLDS[_world]
var _phase := -1
var _phase_t := 0.0
var _t := 0.0
var _done := false
var _player: CharacterBody3D  # Player; untyped so this script compiles before the autoloads exist
var P: Object  # the Player script, for its constants
var H: Object  # the GrapplingHook script, for its constants
var _head: Node3D
var _camera: Camera3D
var _prev_eyes := Vector3.ZERO
var _track := false
# Per-phase scratch values, cleared when a phase starts.
var _d := {}


func _initialize() -> void:
	_routes = OS.get_environment("ROUTES") == "1"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--world="):
			_world = arg.trim_prefix("--world=")
		elif arg.begins_with("--engine-preset="):
			_preset = arg.trim_prefix("--engine-preset=")
		elif arg == "--upgrades=all":
			_upgraded = true
	if not WORLDS.has(_world):
		printerr("FAIL: no movement config for world '%s'" % _world)
		quit(1)
		return
	W = WORLDS[_world]
	if W.has("layout"):
		W = _from_layout(W)
	_run_name = _world if _preset == "" else "%s, %s engines" % [_world, _preset]
	if _upgraded:
		_run_name += ", all upgrades"
	if _routes:
		_run_name += ", routes"
	print("WORLD %s" % _run_name)
	if _routes:
		_add_routes()
		change_scene_to_file("res://scenes/main.tscn")
		return
	_phases = [
		["ladder climb and mantle (gravity on)", 8.0, _phase_ladder.bind(W)],
		["the climb onto the deck: smooth, item in hand, gravity off and a blackout partway", 30.0,
			_phase_mantle.bind(W)],
		["no push off the ladder with gravity on, nor from a charge started in zero-g", 8.0,
			_phase_no_push.bind(W)],
		["floor grip holds still under WASD and stores no speed (zero-g)", 6.0, _phase_floor_grip],
		["a tap of Space pushes off at the lowest speed (zero-g)", 4.0, _phase_push_tap],
		["charged push up the shaft and catch", 8.0, _phase_push],
		["thruster pulse and cooldown", 5.0, _phase_thruster],
		["the view and loose items move evenly at %s fps" % ", ".join(DRAWN_FPS), 20.0, _phase_even_frames],
		["slide along a rail across the view with D and A (gravity on)", 6.0,
			_phase_rail_slide.bind(true)],
		["slide along a rail across the view with D and A (zero-g)", 6.0,
			_phase_rail_slide.bind(false)],
		["jetpack: thrust along the body's six axes, capped, slowing once let go (zero-g)", 6.0,
			_phase_jet_thrust],
		["jetpack: roll 90° with Q, then W, D and Space follow the rolled body, E rolls back", 5.0,
			_phase_jet_roll],
		["jetpack: E still picks up a targeted item, G drops it and Q doesn't (zero-g)", 4.0,
			_phase_jet_interact],
		["jetpack: a grip eases the body back upright", 4.0, _phase_jet_grip_upright],
		["jetpack: gravity coming on eases the body back upright", 3.0, _phase_jet_gravity_upright],
		["no jetpack: WASD, Ctrl and Q do nothing while drifting, Space still pulses", 3.0,
			_phase_no_jetpack],
	]
	if _upgraded:
		_phases.append(["slide along the rail under the fuel pump (zero-g)", 6.0, _phase_rail_slide.bind(false, "rail_slide_upgraded")])
	if W.has("engine_reach"):
		_phases.append(["engines: every port and the hose rack are in reach, standing (gravity on)", 8.0, _phase_engine_reach])
	if W.has("stabilizer"):
		_phases.append(["stabilizer: walk past it, and its controls are in reach, standing (gravity on)", 6.0, _phase_stabilizer])
	if W.has("exterior"):
		_phases.push_front(["exterior hull stays outside every room", 1.0, _phase_exterior])
	if W.has("sealed_from"):
		_phases.push_front(["no gaps in the hull seen from inside", 1.0, _phase_sealed])
	if W.has("bridge_climb"):
		_phases.append(["bridge ladder: climb and mantle onto the platform (gravity on)", 8.0,
			_phase_ladder.bind(W.bridge_climb)])
		_phases.append(["bridge ladder: the climb onto the platform: smooth, item in hand, gravity off and a blackout partway", 30.0,
			_phase_mantle.bind(W.bridge_climb)])
		_phases.append(["bridge ladder: no push off it with gravity on", 8.0, _phase_no_push.bind(W.bridge_climb)])
		_phases.append(["bridge ladder: from the crew hall back down (gravity on)", 10.0, _phase_descent])
	if W.has("zero_g_route"):
		_phases.append(["bridge ladder: pull up, through to the crew hall and back (zero-g)", 20.0,
			_phase_zero_g_route.bind(W.zero_g_route)])
	if W.has("solid"):
		var solid: Array = W.solid + (W.solid_upgraded if _upgraded else [])
		for gravity: bool in [true, false]:
			_phases.append(["nobody passes through %s (%s)" % [" or ".join(solid.map(func(thing: Array) -> String: return thing[0])),
				"gravity on" if gravity else "zero-g"], 25.0, _phase_solid.bind(gravity, solid)])
	if W.has("deck_route"):
		_phases.append(["observation deck: over the railing, into the electrical room and back (zero-g)", 35.0,
			_phase_zero_g_route.bind(W.deck_route)])
	if W.has("railing"):
		_phases.append(["observation deck: the railing holds, with headroom below (gravity on)", 20.0, _phase_railing])
	if W.has("lounge"):
		_phases.append(["crew deck: walk round the hatch to the lounge and back (gravity on)", 15.0, _phase_walk.bind(W.lounge)])
	if W.has("desk"):
		if W.desk.has("walk"):
			_phases.append(["pilot's desk: from one wing to the other, behind the seats (gravity on)", 10.0, _phase_walk.bind(W.desk)])
		_phases.append(["pilot's desk: drift to each wing's rail and hold it (zero-g)", 12.0, _phase_desk_rails])
	if W.has("window"):
		_phases.append(["bridge window: its rail can be held all along (zero-g)", 20.0, _phase_window_rail])
		_phases.append(["bridge window: players and thrown items stop at the opening (zero-g)", 30.0, _phase_window_stop])
	if W.has("nose"):
		_phases.append(["bridge glass: the rail over the pilots can be held all along (zero-g)", 20.0, _phase_nose_rail])
		_phases.append(["bridge glass: players and thrown items stop at every pane of it (zero-g)", 90.0, _phase_nose_stop])
	if W.has("doorways"):
		_phases.append(["walk through every doorway and back (gravity on)", 30.0, _phase_doorways])
	_phases.append(["a loose item that got out of the ship is back where it started", 3.0, _phase_outside])
	_phases.append(["grappling hook: fire at a wall, coast, fire again and reel in (zero-g)", 10.0,
		_phase_hook_reel])
	_phases.append(["grappling hook: a miss doesn't pull, and Use does nothing with gravity on", 3.0,
		_phase_hook_miss])
	if _preset != "":
		_phases = _phases.filter(func(phase: Array) -> bool: return phase[2].get_method() in ENGINE_PHASES)
	change_scene_to_file("res://scenes/main.tscn")


func _physics_process(delta: float) -> bool:
	if _done:
		return false
	_t += delta
	var limit := ROUTES_TIMEOUT_S if _routes else OVERALL_TIMEOUT_S
	if _t > limit:
		_fail("test ran longer than %.0f s" % limit)
		return false
	if _phase == -1:
		_start_session()
		return false
	if _player == null:
		return false
	_check_room()
	if _done:
		return false
	_phase_t += delta
	var phase: Array = _phases[_phase]
	if _phase_t > phase[1]:
		_fail("timed out after %.1f s (%s)" % [phase[1], _d.get("waiting", "?")])
		return false
	if phase[2].call(delta):
		print("PASS: %s" % phase[0])
		_next_phase()
	return false


func _start_session() -> void:
	if root.get_node_or_null("Main/Players") == null:
		return
	var port := OS.get_environment("PORT").to_int()
	var err: Error = root.get_node("Network").host(port if port > 0 else DEFAULT_PORT)
	if err != OK:
		_fail("couldn't host: %s" % error_string(err))
		return
	_player = root.get_node_or_null("Main/Players/1")
	if _player == null:
		_fail("host player didn't spawn")
		return
	P = _player.get_script()
	_head = _player.get_node("Head")
	_camera = _player.get_node("Head/Camera3D")
	_phase = -1
	_next_phase()


func _next_phase() -> void:
	_release_all()
	if _player and _player.has_jetpack:
		_player.host_set_jetpack(false)
	_phase += 1
	_phase_t = 0.0
	_d = {}
	if _phase >= _phases.size():
		print("PASS: all %d movement phases (%s)" % [_phases.size(), _run_name])
		_done = true
		quit(0)
		return
	print("PHASE %s" % _phases[_phase][0])


# --- Phases. Each is called once per physics frame and returns true when done.
# The first call has _d empty, which is where setup happens.

## Gravity on: grip the shaft ladder with W held, climb at CLIMB_SPEED, then
## climb onto the upper deck at the top.
func _phase_ladder(_delta: float, climb: Dictionary) -> bool:
	if _d.is_empty():
		_set_gravity(true)
		_teleport(climb.ladder[0], climb.ladder[1], 0.0)
		Input.action_press("grip")
		Input.action_press("move_forward")
		_d.waiting = "a rail grip"
		_d.stage = "catch"
	var pos := _player.global_position
	match _d.stage:
		"catch":
			if _player.is_gripping():
				if _player._grip_rail == null:
					return _fail("gripped a surface instead of the ladder rail")
				_d.stage = "climb"
				_d.waiting = "the climb to reach y=%.1f" % climb.climb_timed.y
		"climb":
			if _player._mantle:
				if not _d.has("t8"):
					return _fail("mantled at y=%.2f before the climb was measured" % pos.y)
				_d.stage = "mantle"
				_d.mantle_t = _phase_t
				_d.last = pos
				_d.waiting = "the end of the climb onto the deck"
				return false
			if not _player.is_gripping():
				return _fail("let go of the ladder at y=%.2f" % pos.y)
			if pos.y >= climb.climb_timed.x and not _d.has("t3"):
				_d.t3 = _phase_t
			if pos.y >= climb.climb_timed.y and not _d.has("t8"):
				var speed: float = (climb.climb_timed.y - climb.climb_timed.x) / (_phase_t - _d.t3)
				if absf(speed - P.CLIMB_SPEED) > P.CLIMB_SPEED * 0.1:
					return _fail("climbed at %.2f m/s, expected ~%.1f" % [speed, P.CLIMB_SPEED])
				print("  climb speed %.2f m/s (CLIMB_SPEED %.1f)" % [speed, P.CLIMB_SPEED])
				_d.t8 = _phase_t
				_d.waiting = "the mantle at the top"
			if _d.has("t8"):
				_turn_off(climb)
		"mantle":
			if not _check_mantle_tick(pos):
				return false
			if _player._mantle == null:
				return _check_mantle(pos, climb)
		"standing":
			if pos.y < climb.deck_floor_y - 0.15:
				return _fail("fell back off the deck to y=%.2f" % pos.y)
			if _phase_t - _d.mantle_t > 0.5:
				if not _player.is_on_floor():
					return _fail("not standing on the deck 0.5 s after the mantle (at %s)" % _fmt(pos))
				return true
	return false


## Near the top of a ladder with the wall going on above it, turns to where the deck is.
func _turn_off(climb: Dictionary) -> void:
	if climb.has("off") and _player.global_position.y > climb.deck_floor_y - 0.5:
		_player.reset_look(climb.off, 0.0)


## No tick of the climb may move the feet further than its top speed allows.
func _check_mantle_tick(pos: Vector3) -> bool:
	var moved: float = pos.distance_to(_d.last)
	_d.last = pos
	_d.fastest = maxf(_d.get("fastest", 0.0), moved)
	if moved > P.MANTLE_SPEED / Engine.physics_ticks_per_second + 0.001:
		return _fail("moved %.2f m in one tick of the climb onto the deck" % moved)
	return true


func _check_mantle(pos: Vector3, climb: Dictionary) -> bool:
	if absf(pos.y - climb.deck_floor_y) > 0.2:
		return _fail("mantle put the feet at y=%.2f, expected ~%.1f" % [pos.y, climb.deck_floor_y])
	if not climb.mantle_area.has_point(pos):
		return _fail("mantle put the feet at %s, inside a wall or off the deck (expected in %s)" % [
			_fmt(pos), climb.mantle_area])
	var took: float = _phase_t - _d.mantle_t
	print("  mantled onto the deck at %s in %.2f s, at most %.3f m a tick" % [_fmt(pos), took, _d.fastest])
	# Turning to the side starts it higher up, so there's less of it.
	var least := 0.12 if climb.has("off") else 0.25
	if took < least or took > 0.45:
		return _fail("the climb onto the deck took %.2f s, expected %.2f to 0.45" % [took, least])
	Input.action_release("move_forward")
	Input.action_release("grip")
	_d.stage = "standing"
	_d.mantle_t = _phase_t
	_d.waiting = "the player to settle on the deck"
	return false


## Climb onto the deck again and again, once per entry of MANTLES, looking around
## meanwhile. The drawn view must keep moving, by no more than the climb's top speed
## in any frame. The player must end up standing on the deck, or drifting clear of
## everything solid if gravity went off, or where a blackout wakes them.
func _phase_mantle(_delta: float, climb: Dictionary) -> bool:
	if _d.is_empty():
		_d.watcher = FrameWatcher.new()
		_d.watcher.watch = _watch_mantle
		_d.watcher.process_priority = 10000
		root.add_child(_d.watcher)
		_d.i = 0
		_d.stage = "start"
	var pos := _player.global_position
	var case: Dictionary = MANTLES[_d.i]
	match _d.stage:
		"start":
			_release_all()
			Engine.max_fps = case.fps
			if case.has("item"):
				if _take_hook() == null:
					return false
			elif _player.held_item():
				_player.held_item().request_release(_player.hand_transform(), Vector3.ZERO)
			_set_gravity(true)
			var foot: Vector3 = climb.ladder[0]
			_teleport(Vector3(foot.x, climb.deck_floor_y - 2.2, foot.z), climb.ladder[1], 0.0)
			Input.action_press("grip")
			Input.action_press("move_forward")
			_d.ticks = 0
			_d.frames = 0
			_d.erase("seen")
			_d.stage = "climb"
			_d.waiting = "the climb with %s" % case
		"climb":
			_turn_off(climb)
			if _player._mantle:
				_d.stage = "mantle"
				_d.last = pos
		"mantle":
			_d.ticks += 1
			if case.has("black out") and _d.ticks == _cut_at(case["black out"], climb):
				_player.black_out(climb.ladder[0])
				_release_all()
			if _player.is_blacked_out():
				_d.stage = "after"
				_d.stage_t = _phase_t
				return false
			if not _check_mantle_tick(pos):
				return false
			_player.rotate_y(0.02)  # Looking around doesn't bend the climb.
			if case.has("let_go") and _d.ticks == 3:
				_release_all()
			if case.has("gravity off") and _d.ticks == _cut_at(case["gravity off"], climb):
				_set_gravity(false)
			if _player._mantle == null:
				# Not for a climb cut short, which draws only a few.
				if _d.ticks > 15 and _d.frames < _d.ticks * case.fps / 60 * 0.5:
					return _fail("drew only %d frames in %d ticks at %d fps" % [_d.frames, _d.ticks, case.fps])
				if case.has("gravity off"):
					if _player.velocity.length() > P.CLIMB_SPEED + 0.01:
						return _fail("drifts off at %.2f m/s with %s" % [_player.velocity.length(), case])
				elif not climb.mantle_area.has_point(pos):
					return _fail("ended at %s with %s" % [_fmt(pos), case])
				_release_all()
				_d.stage = "after"
				_d.stage_t = _phase_t
		"after":
			if case.has("gravity off") and not _player._fits(pos, false):
				return _fail("in something solid at %s with %s" % [_fmt(pos), case])
			var wait := 0.5 + (_blackout_s() if case.has("black out") else 0.0)
			if _phase_t - _d.stage_t < wait:
				return false
			if case.has("black out"):
				if _player.is_blacked_out() or pos.distance_to(climb.ladder[0]) > 0.1:
					return _fail("woke up at %s, expected %s" % [_fmt(pos), _fmt(climb.ladder[0])])
			elif case.has("gravity off"):
				if _player.is_gripping() or _player._mantle:
					return _fail("still holding on with %s" % case)
				var ahead := Vector3.FORWARD.rotated(Vector3.UP, climb.get("off", climb.ladder[1])) * 0.3
				if _player.test_move(_player.global_transform, ahead) and _player.test_move(_player.global_transform, -ahead):
					return _fail("stuck at %s with %s" % [_fmt(pos), case])
			elif not _player.is_on_floor() or absf(pos.y - climb.deck_floor_y) > 0.1:
				return _fail("not standing on the deck, at %s, with %s" % [_fmt(pos), case])
			print("  %s: ended at %s" % [case, _fmt(pos)])
			_d.i += 1
			_d.stage = "start"
			if _d.i == MANTLES.size():
				Engine.max_fps = 0
				_d.watcher.queue_free()
				return true
	return false


## Turning to the side at the top (climb.off) makes the climb about half as long.
func _cut_at(ticks: int, climb: Dictionary) -> int:
	return ceili(ticks / 2.0) if climb.has("off") else ticks


func _blackout_s() -> float:
	return load("res://scripts/ship/life_support.gd").BLACKOUT_S


func _watch_mantle(delta: float) -> void:
	if _done or _d.get("stage", "") != "mantle" or _player._mantle == null:
		return
	var at := _camera.global_position
	if _d.has("seen"):
		var speed := at.distance_to(_d.seen) / delta
		_d.frames += 1
		if speed > P.MANTLE_SPEED * (1.0 + EVEN_TOLERANCE) or speed < 1.0:
			_fail("the view moved at %.1f m/s in a frame of the climb with %s" % [speed, MANTLES[_d.i]])
	_d.seen = at


## Holding on partway up a ladder, looking up: Space held for a full charge and
## let go must neither charge nor launch with gravity on. Then a charge started
## in zero-g must be gone once gravity comes on, both when Space is let go right
## then and when it's held until gravity is off again.
func _phase_no_push(_delta: float, climb: Dictionary) -> bool:
	if _d.is_empty():
		_set_gravity(true)
		_teleport(climb.ladder[0], climb.ladder[1], 0.0)
		Input.action_press("grip")
		Input.action_press("move_forward")
		_d.stage = "climb"
		_d.waiting = "the climb to y=%.1f" % climb.climb_timed.x
	var pos := _player.global_position
	var t: float = _phase_t - _d.get("stage_t", 0.0)
	if _d.stage == "climb":
		if pos.y >= climb.climb_timed.x:
			Input.action_release("move_forward")
			_head.rotation.x = deg_to_rad(80.0)  # up the ladder
			_no_push_stage("settle", "the grip to settle")
		return false
	if not _player.is_gripping() or _player._grip_rail == null:
		return _fail("let go of the ladder during '%s'" % _d.stage)
	if _d.has("from"):
		if pos.distance_to(_d.from) > 0.05:
			return _fail("moved %.2f m up the ladder during '%s'" % [pos.y - _d.from.y, _d.stage])
		if _player.velocity.length() > STILL_SPEED:
			return _fail("velocity %.2f m/s during '%s'" % [_player.velocity.length(), _d.stage])
	var hud: Dictionary = _player.hud_state()
	var charging: bool = hud.charge >= 0.0
	var offered: bool = hud.status.contains("Space to push")
	# Gravity and input changes take a frame to reach the player.
	if t > 0.1:
		var zero_g: bool = _d.stage in ["charge in zero-g", "charge again", "gravity off again", "let go in zero-g"]
		if offered != zero_g:
			return _fail("the HUD %s the push during '%s'" % ["offers" if offered else "doesn't offer", _d.stage])
		if charging != (_d.stage in ["charge in zero-g", "charge again"]):
			return _fail("the push is %s during '%s'" % ["charging" if charging else "not charging", _d.stage])
	match _d.stage:
		"settle":
			if t > 0.5:
				_d.from = pos
				Input.action_press("push")
				_no_push_stage("hold Space", "Space held with gravity on")
		"hold Space":
			if t > P.CHARGE_TIME_S + 0.15:
				Input.action_release("push")
				_no_push_stage("let go", "Space let go with gravity on")
		"let go":
			if t > 0.4:
				_set_gravity(false)
				_no_push_stage("zero-g", "gravity off")
		"zero-g":
			if t > 0.05:
				Input.action_press("push")
				_no_push_stage("charge in zero-g", "a charge in zero-g")
		"charge in zero-g":
			if t > 0.3:
				_set_gravity(true)
				_no_push_stage("gravity on", "gravity to drop the charge")
		"gravity on":
			if t > 0.2:
				Input.action_release("push")
				_no_push_stage("let go after the charge", "Space let go after gravity came on")
		"let go after the charge":
			if t > 0.4:
				_set_gravity(false)
				_no_push_stage("zero-g again", "gravity off")
		"zero-g again":
			if t > 0.05:
				Input.action_press("push")
				_no_push_stage("charge again", "a second charge in zero-g")
		"charge again":
			if t > 0.3:
				_set_gravity(true)
				_no_push_stage("gravity on again", "gravity to drop the second charge")
		"gravity on again":
			if t > 0.2:
				_set_gravity(false)
				_no_push_stage("gravity off again", "gravity off with Space still held")
		"gravity off again":
			if t > 0.2:
				Input.action_release("push")
				_no_push_stage("let go in zero-g", "Space let go in zero-g")
		"let go in zero-g":
			if t > 0.4:
				print("  held on at %s throughout" % _fmt(pos))
				return true
	return false


func _no_push_stage(stage: String, waiting: String) -> void:
	_d.stage = stage
	_d.stage_t = _phase_t
	_d.waiting = waiting


## Gravity on: from the crew hall, walk through the opening onto the platform,
## back off its edge holding on, catch the ladder and climb down it with S.
func _phase_descent(_delta: float) -> bool:
	var way: Dictionary = W.bridge_climb.descent
	if _d.is_empty():
		_set_gravity(true)
		_teleport(way.start[0], way.start[1], 0.0)
		Input.action_press("move_forward")
		_d.stage = "walk"
		_d.waiting = "the walk onto the platform"
	var pos := _player.global_position
	match _d.stage:
		"walk":
			if pos.z <= way.walk_to_z:
				Input.action_release("move_forward")
				_player.reset_look(way.back_yaw, 0.0)
				Input.action_press("move_back")
				_d.stage = "back off"
				_d.waiting = "a grip on the ladder"
		"back off":
			if pos.x <= way.grip_x:
				Input.action_press("grip")
			if _player.is_gripping():
				if not _player._grip_rail.name.begins_with("BridgeLadder"):
					return _fail("gripped %s instead of the ladder" % _player._grip_rail.name)
				print("  caught the ladder at %s" % _fmt(pos))
				_d.stage = "down"
				_d.waiting = "the climb down"
			elif pos.y < W.bridge_climb.deck_floor_y - 1.5:
				return _fail("fell to y=%.2f without catching the ladder" % pos.y)
		"down":
			if not _player.is_gripping():
				return _fail("let go of the ladder at y=%.2f" % pos.y)
			if pos.y < way.floor_y + 0.1:
				Input.action_release("grip")
				Input.action_release("move_back")
				_d.stage = "standing"
				_d.stage_t = _phase_t
				_d.waiting = "the player to stand on the floor"
		"standing":
			if _phase_t - _d.stage_t > 0.4:
				if not _player.is_on_floor():
					return _fail("not standing at the foot of the ladder (at %s)" % _fmt(pos))
				print("  back on the bridge floor at %s" % _fmt(pos))
				return true
	return false


## Gravity off: pull up the ladder with W, then follow the route's legs, each an
## aimed push. A leg that catches presses Grip on reaching its region and must
## come to rest inside it.
func _phase_zero_g_route(_delta: float, route: Dictionary) -> bool:
	if _d.is_empty():
		_set_gravity(false)
		var pull: bool = route.has("pull_to_y")
		_teleport(route.start[0], route.start[1], 0.0 if pull else deg_to_rad(-80.0))
		Input.action_press("grip")
		if pull:
			Input.action_press("move_forward")
		_d.stage = "pull" if pull else "floor"
		_d.leg = -1
		_d.waiting = "the pull up the ladder" if pull else "a floor grip"
	var pos := _player.global_position
	var t: float = _phase_t - _d.get("stage_t", 0.0)
	match _d.stage:
		"floor":
			if _player.is_gripping():
				if _player._grip_rail != null:
					return _fail("gripped a rail instead of the floor")
				_d.stage = "rest"
				_d.stage_t = _phase_t
		"pull":
			if pos.y >= route.pull_to_y:
				Input.action_release("move_forward")
				_d.stage = "rest"
				_d.stage_t = _phase_t
		"rest":
			if not _player.is_gripping():
				return _fail("lost the grip at rest after leg %d" % _d.leg)
			if t > 0.5 and _player.velocity.length() < STILL_SPEED:
				if _d.leg >= 0:
					var region: AABB = route.legs[_d.leg][1]
					if not region.has_point(pos):
						return _fail("leg %d ended at %s, expected in %s" % [_d.leg, _fmt(pos), region])
					print("  leg %d: caught at %s" % [_d.leg, _fmt(pos)])
				_d.leg += 1
				if _d.leg >= route.legs.size():
					return true
				var to: Vector3 = route.legs[_d.leg][0] - _camera.global_position
				_player.reset_look(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))
				Input.action_press("push")
				_d.stage = "charge"
				_d.stage_t = _phase_t
				_d.waiting = "the push of leg %d" % _d.leg
		"charge":
			if t > P.CHARGE_TIME_S * inverse_lerp(P.PUSH_MIN_SPEED, P.PUSH_MAX_SPEED, ROUTE_PUSH_SPEED):
				Input.action_release("push")
				_d.stage = "flight"
				_d.stage_t = _phase_t
				_d.waiting = "the end of leg %d" % _d.leg
		"flight":
			var there: bool = route.legs[_d.leg][1].has_point(pos)
			if t < 0.1:
				return false  # The push launches with Grip still held.
			if not Input.is_action_pressed("grip") and there:
				if not route.legs[_d.leg][2]:
					print("  leg %d: drifted out to %s" % [_d.leg, _fmt(pos)])
					return true
				Input.action_press("grip")
				_d.catching = true
			elif not _d.get("catching", false):
				Input.action_release("grip")
			elif _player.is_gripping():
				_d.catching = false
				_d.stage = "rest"
				_d.stage_t = _phase_t
	return false


## Move at each solid thing from each of its starts, walking or adrift, then away
## again: the body must reach it, never get into it and come away freely. Then
## items are thrown at it, end on and side on, which must stay on their side of it.
func _phase_solid(_delta: float, gravity: bool, things: Array) -> bool:
	const TOWARD_S := 0.5
	const AWAY_S := 0.35
	const THROW_S := 0.35
	const THROWN: Array[String] = ["AirTank1", "Cartridge2"]
	if _d.is_empty():
		_set_gravity(gravity)
		_d.runs = []
		for thing: Array in things:
			var middle: Vector2 = (thing[1] + thing[2]) / 2.0
			for start: Vector3 in thing[3]:
				# Straight at a ladder, at whatever part of it is in front of the start.
				var to := Geometry2D.get_closest_point_to_segment(Vector2(start.x, start.z), thing[1], thing[2])
				_d.runs.append({"thing": thing, "from": start, "to": to})
			for item_name in THROWN:
				for height: float in thing[4]:
					for end_on: bool in [false, true]:
						for side: float in [-1.0, 1.0]:
							_d.runs.append({"thing": thing, "item": item_name, "end_on": end_on, "to": middle,
								"from": Vector3(middle.x + side * 0.7, height, middle.y)})
		_d.i = -1
		_d.stage = "next"
	var t: float = _phase_t - _d.get("stage_t", 0.0)
	if _d.stage != "next":
		var run: Dictionary = _d.runs[_d.i]
		var body: Node3D = _d.item if run.has("item") else _player
		var at := Vector2(body.global_position.x, body.global_position.z)
		var from := Vector2(run.from.x, run.from.z)
		var dir: Vector2 = (run.to - from).normalized()
		var nearest := Geometry2D.get_closest_point_to_segment(at, run.thing[1], run.thing[2])
		var off := at.distance_to(nearest)
		_d.closest = minf(_d.closest, off)
		if run.has("item"):
			# Past it, within its width: it went through. Beside it is a miss.
			if (at - run.to).dot(dir) > 0.0 and absf((at - nearest).dot(dir.orthogonal())) < 0.02:
				return _fail("%s went through %s at %s" % [run.item, run.thing[0], _fmt(body.global_position)])
			if t > THROW_S:
				if _d.closest > 0.4:
					return _fail("%s never reached %s (%.2f m)" % [run.item, run.thing[0], _d.closest])
				_d.stage = "next"
		else:
			if off < 0.33:
				return _fail("the player got into %s: %.2f m from it at %s" % [run.thing[0], off, _fmt(_player.global_position)])
			if _d.stage == "toward" and t > TOWARD_S:
				if _d.closest > 0.5:
					return _fail("never reached %s from %s (%.2f m)" % [run.thing[0], _fmt(run.from), _d.closest])
				Input.action_release("move_forward")
				if gravity:
					Input.action_press("move_back")
				else:
					_player.velocity = Vector3(-dir.x, 0.0, -dir.y) * 3.0
				_d.left_from = at
				_d.stage = "away"
				_d.stage_t = _phase_t
			elif _d.stage == "away" and t > AWAY_S:
				Input.action_release("move_back")
				if (at - _d.left_from).dot(-dir) < 0.6:
					return _fail("stuck at %s, at %s" % [run.thing[0], _fmt(_player.global_position)])
				_d.stage = "next"
	if _d.stage == "next":
		_d.i += 1
		if _d.i == _d.runs.size():
			print("  %d walks or drifts and throws all stopped" % _d.runs.size())
			return true
		var run: Dictionary = _d.runs[_d.i]
		var dir: Vector2 = (run.to - Vector2(run.from.x, run.from.z)).normalized()
		_d.closest = INF
		_d.stage_t = _phase_t
		_d.waiting = "%s at %s" % [run.get("item", "the player"), run.thing[0]]
		if run.has("item"):
			_d.item = root.get_node_or_null("Main/Items/" + run.item)
			if _d.item == null:
				return _fail("no %s under Main/Items" % run.item)
			if not _throw(_d.item, run.from, Vector3(dir.x, 0.0, dir.y), run.end_on):
				return false
			_d.stage = "thrown"
		else:
			_teleport(run.from, atan2(-dir.x, -dir.y), 0.0)
			if gravity:
				Input.action_press("move_forward")
			else:
				_player.velocity = Vector3(dir.x, 0.0, dir.y) * 3.0
			_d.stage = "toward"
	return false


## The player, out of the way, takes `item` and throws it from `from`, upright or
## with its long side along the throw.
func _throw(item: Node3D, from: Vector3, dir: Vector3, end_on: bool) -> bool:
	_teleport(from - dir * 1.2 + Vector3.DOWN * from.y, atan2(-dir.x, -dir.z), 0.0)
	item.global_position = _camera.global_position - _camera.global_basis.z * 0.5
	item.request_pickup()
	if _player.held_item() != item:
		return _fail("the host didn't hand %s to the player" % item.name)
	var turn := Basis(Quaternion(Vector3.UP, dir)) if end_on else Basis.IDENTITY
	item.request_release(Transform3D(turn, from), dir * P.THROW_MAX_SPEED)
	return true


## Gravity on: from each start, walk at the railing for a while. The feet must
## reach it and stay on the deck. (A running jump does clear it.)
func _phase_railing(_delta: float) -> bool:
	var railing: Dictionary = W.railing
	if _d.is_empty():
		_set_gravity(true)
		var space := _player.get_world_3d().direct_space_state
		for under: AABB in railing.under_upgraded if _upgraded else railing.under:
			for i in 25:
				for j in 5:
					var from := under.position + under.size * Vector3(i / 24.0, 0, j / 4.0) + Vector3.UP * 1.0
					var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * 6.0, P.LAYER_WORLD))
					if up.is_empty() or up.position.y < railing.headroom or up.position.y > W.deck_floor_y:
						return _fail("over %s the deck is %s" % [_fmt(from), "missing" if up.is_empty() else "at y=%.2f" % up.position.y])
		_d.i = -1
		_d.stage_t = -INF
		_d.waiting = "the walk into the railing"
	var pos := _player.global_position
	var t: float = _phase_t - _d.stage_t
	if t > 1.8:
		if _d.i >= 0:
			if pos.z < railing.deck.end.z - 0.6:
				return _fail("stopped at %s, short of the railing" % _fmt(pos))
			print("  held at %s" % _fmt(pos))
		_d.i += 1
		if _d.i >= railing.starts.size():
			return true
		_teleport(railing.starts[_d.i], railing.yaw, 0.0)
		_d.stage_t = _phase_t
		Input.action_press("move_forward")
	elif not railing.deck.has_point(pos):
		return _fail("got off the deck at %s" % _fmt(pos))
	return false


## Gravity off: grip the floor you're pressed against. The spring pulls you
## into it, and none of that may build up as velocity. Holding each movement
## key must move neither the grip point nor the player: only rails can be
## pulled along. The HUD must not offer it either.
func _phase_floor_grip(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(false)
		_teleport(W.shaft_floor[0], W.shaft_floor[1], deg_to_rad(-80.0))  # look at the floor
		Input.action_press("grip")
		_d.stage = "catch"
		_d.waiting = "a floor grip"
	var speed := _player.velocity.length()
	match _d.stage:
		"catch":
			if _player.is_gripping():
				if _player._grip_rail != null:
					return _fail("gripped a rail instead of the floor")
				_d.stage = "hold"
				_d.grip_t = _phase_t
				_d.waiting = "the floor grip hold"
		"hold":
			if not _player.is_gripping():
				return _fail("lost the floor grip")
			var held: float = _phase_t - _d.grip_t
			var lift: float = _player.sync_grip_point.y - _player._grip_point.y
			if held > 0.1 and absf(lift - ShipKit.PANEL_DEPTH) > 0.001:
				return _fail("crewmates see the palm %.3f m off the floor, expected %.3f" % [lift, ShipKit.PANEL_DEPTH])
			if held > 0.4 and speed > STILL_SPEED:
				return _fail("velocity %.2f m/s while gripping the floor (stored-up speed)" % speed)
			if held <= 0.4:
				return false
			if not _d.has("grip_point"):
				_d.grip_point = _player._grip_point
				_d.from = _player.global_position
				_d.key = -1
				_d.key_t = -INF
				var status: String = _player.hud_state().status
				if status.contains("WASD") or not status.contains("Space to push"):
					return _fail("the HUD says '%s' on a surface, expected the push and no WASD" % status)
			var key: String = MOVE_KEYS[_d.key] if _d.key >= 0 else "no key"
			var slid: float = _player._grip_point.distance_to(_d.grip_point)
			if slid > 0.001:
				return _fail("the grip point moved %.2f m along the floor with %s held" % [slid, key])
			var dragged: float = _player.global_position.distance_to(_d.from)
			if dragged > 0.05:
				return _fail("moved %.2f m while gripping the floor with %s held" % [dragged, key])
			if _phase_t - _d.key_t > 0.4:
				if _d.key >= 0:
					Input.action_release(key)
				_d.key += 1
				_d.key_t = _phase_t
				if _d.key < MOVE_KEYS.size():
					Input.action_press(MOVE_KEYS[_d.key])
					return false
				print("  held still at %s under each movement key" % _fmt(_player.global_position))
				Input.action_release("grip")
				_d.stage = "released"
				_d.release_t = _phase_t
				_d.release_pos = _player.global_position
				_d.waiting = "drift after release"
		"released":
			if _phase_t - _d.release_t > 0.1 and speed > STILL_SPEED:
				return _fail("velocity %.2f m/s after letting go of the floor (stored-up speed)" % speed)
			if _phase_t - _d.release_t > 0.6:
				var moved: float = _player.global_position.distance_to(_d.release_pos)
				if moved > STILL_SPEED:
					return _fail("drifted %.2f m after letting go of the floor" % moved)
				return true
	return false


## Gravity off: tap Space while gripping the shaft floor, looking up. The launch
## is PUSH_MIN_SPEED plus at most the few ticks the tap charged for.
func _phase_push_tap(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(false)
		_teleport(W.shaft_floor[0], W.shaft_floor[1], deg_to_rad(-80.0))
		Input.action_press("grip")
		_d.stage = "catch"
		_d.waiting = "a floor grip"
	match _d.stage:
		"catch":
			if _player.is_gripping():
				_head.rotation.x = deg_to_rad(85.0)  # look up the shaft
				Input.action_press("push")
				_d.stage = "tap"
				_d.tap_t = _phase_t
				_d.waiting = "the launch"
		"tap":
			if _phase_t > _d.tap_t:
				Input.action_release("push")
			if not _player.is_gripping():
				var speed := _player.velocity.length()
				if speed < P.PUSH_MIN_SPEED - 0.01 or speed > P.PUSH_MIN_SPEED + 0.25:
					return _fail("a tap pushed off at %.2f m/s, expected ~%.1f" % [speed, P.PUSH_MIN_SPEED])
				print("  a tap pushed off at %.2f m/s (PUSH_MIN_SPEED %.1f)" % [speed, P.PUSH_MIN_SPEED])
				return true
	return false


## Gravity off: charge a full push off the shaft floor, looking up. Keep grip
## held so the player catches on arrival near the top and comes to rest.
func _phase_push(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(false)
		_teleport(W.shaft_floor[0], W.shaft_floor[1], deg_to_rad(-80.0))
		Input.action_press("grip")
		_d.stage = "catch"
		_d.waiting = "a floor grip"
	var pos := _player.global_position
	var speed := _player.velocity.length()
	match _d.stage:
		"catch":
			if _player.is_gripping():
				_head.rotation.x = deg_to_rad(85.0)  # look up the shaft
				Input.action_press("push")
				_d.stage = "charge"
				_d.charge_t = _phase_t
				_d.waiting = "the push charge"
		"charge":
			if _phase_t - _d.charge_t >= P.CHARGE_TIME_S + 0.15:
				Input.action_release("push")  # grip stays held to catch on arrival
				_d.stage = "launch"
				_d.launch_t = _phase_t
				_d.waiting = "the launch"
		"launch":
			if not _player.is_gripping():
				_d.stage = "flight"
				_d.peak = 0.0
				_d.waiting = "the catch near the top"
			elif _phase_t - _d.launch_t > 0.2:
				return _fail("push didn't launch within 0.2 s of releasing Space")
		"flight":
			_d.peak = maxf(_d.peak, speed)
			if _player.is_gripping():
				if absf(_d.peak - P.PUSH_MAX_SPEED) > P.PUSH_MAX_SPEED * 0.05:
					return _fail("full push peaked at %.2f m/s, expected ~%.1f" % [
						_d.peak, P.PUSH_MAX_SPEED])
				# The grip engages on the way through the hatch, then soaks up
				# the rest of the speed and settles a little higher.
				if pos.y < W.catch_y.x or pos.y > W.catch_y.y:
					return _fail("caught at y=%.2f, expected at the hatch or above (%.1f-%.1f)" % [
						pos.y, W.catch_y.x, W.catch_y.y])
				print("  push peaked at %.2f m/s (PUSH_MAX_SPEED %.1f), caught at y=%.2f" % [
					_d.peak, P.PUSH_MAX_SPEED, pos.y])
				_d.stage = "settle"
				_d.still_t = -1.0
				_d.waiting = "the catch to settle to ~0 velocity"
		"settle":
			if not _player.is_gripping():
				return _fail("lost the grip after the catch")
			if speed > STILL_SPEED:
				_d.still_t = -1.0
			elif _d.still_t < 0.0:
				_d.still_t = _phase_t
			elif _phase_t - _d.still_t > 0.3:
				if pos.y < W.settle_y.x or pos.y > W.settle_y.y:
					return _fail("settled at y=%.2f, expected %.1f-%.1f" % [pos.y, W.settle_y.x, W.settle_y.y])
				print("  settled at %s" % _fmt(pos))
				return true
	return false


## Gravity off, drifting free in open space: a thruster pulse blends velocity
## toward the look direction, a second press inside the cooldown does nothing,
## and a press after the cooldown works again.
func _phase_thruster(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(false)
		_teleport(W.open_space[0], W.open_space[1], 0.0)  # clear of everything
		_player.velocity = Vector3(1.0, 0.0, 0.0)
		_d.stage = "drift"
		_d.waiting = "free drift"
	var vel := _player.velocity
	var look := -_camera.global_basis.z
	match _d.stage:
		"drift":
			if _phase_t > 0.2:
				if vel.distance_to(Vector3(1.0, 0.0, 0.0)) > 0.01:
					return _fail("drift changed velocity to %s before any pulse" % _fmt(vel))
				_d.expected = vel.lerp(look * P.THRUSTER_SPEED, P.THRUSTER_BLEND)
				_d.before = vel
				Input.action_press("push")
				_d.stage = "pulse1"
				_d.pulse_t = _phase_t
				_d.waiting = "the first pulse"
		"pulse1":
			Input.action_release("push")
			if vel.distance_to(_d.before) > 0.01:
				if vel.distance_to(_d.expected) > 0.05:
					return _fail("pulse gave %s, expected %s" % [_fmt(vel), _fmt(_d.expected)])
				if vel.dot(look) < _d.before.dot(look) + 0.5:
					return _fail("pulse didn't push toward the look direction")
				print("  pulse: %s -> %s toward %s" % [_fmt(_d.before), _fmt(vel), _fmt(look)])
				_d.after1 = vel
				_d.stage = "cooldown"
				_d.waiting = "the cooldown check"
			elif _phase_t - _d.pulse_t > 0.2:
				return _fail("thruster pulse didn't change velocity")
		"cooldown":
			var since: float = _phase_t - _d.pulse_t
			if since > 0.4 and not _d.has("pressed2"):
				Input.action_press("push")  # inside THRUSTER_COOLDOWN_S
				_d.pressed2 = true
			elif _d.has("pressed2") and not _d.has("released2"):
				Input.action_release("push")
				_d.released2 = true
			if vel.distance_to(_d.after1) > 0.01:
				return _fail("a press %.2f s after the pulse fired again (cooldown %.1f s)" % [
					since, P.THRUSTER_COOLDOWN_S])
			if since > P.THRUSTER_COOLDOWN_S + 0.1:
				_d.expected = vel.lerp(look * P.THRUSTER_SPEED, P.THRUSTER_BLEND)
				Input.action_press("push")
				_d.stage = "pulse2"
				_d.pulse2_t = _phase_t
				_d.waiting = "the pulse after the cooldown"
		"pulse2":
			Input.action_release("push")
			if vel.distance_to(_d.after1) > 0.01:
				if vel.distance_to(_d.expected) > 0.05:
					return _fail("second pulse gave %s, expected %s" % [_fmt(vel), _fmt(_d.expected)])
				print("  cooldown held for %.1f s, then pulsed again to %s" % [
					P.THRUSTER_COOLDOWN_S, _fmt(vel)])
				return true
			if _phase_t - _d.pulse2_t > 0.2:
				return _fail("no pulse after the cooldown ended")
	return false


## Grip a horizontal rail across the view. W must not move the player along it.
## D must slide them right along it at about CLIMB_SPEED, and A left, without
## losing the rail.
func _phase_rail_slide(_delta: float, gravity: bool, place := "rail_slide") -> bool:
	var slide: Array = W[place]
	if _d.is_empty():
		_set_gravity(gravity)
		_teleport(slide[0], slide[1], 0.0)
		var rail: Node3D = root.get_node("Main/World/Rails/" + slide[2])
		var eyes := _camera.global_position
		var to_rail: Vector3 = rail.closest_point(eyes) - eyes
		_head.rotation.x = atan2(to_rail.y, Vector2(to_rail.x, to_rail.z).length())
		_d.right = _camera.global_basis.x
		Input.action_press("grip")
		_d.stage = "catch"
		_d.waiting = "a grip on %s" % slide[2]
	var pos := _player.global_position
	if _d.stage != "catch":
		if not _player.is_gripping():
			return _fail("let go of %s while %s" % [slide[2], _d.stage])
		if _player._grip_rail == null or _player._grip_rail.name != slide[2]:
			return _fail("moved off %s onto %s" % [slide[2], _player._grip_rail])
		var reach: float = _camera.global_position.distance_to(_player._grip_point)
		if reach > P.HOLD_DISTANCE + 0.3:
			return _fail("%.2f m from the gripped point while %s, hold distance %.2f" % [
				reach, _d.stage, P.HOLD_DISTANCE])
	var t: float = _phase_t - _d.get("stage_t", 0.0)
	match _d.stage:
		"catch":
			if _player.is_gripping():
				if _player._grip_rail == null or _player._grip_rail.name != slide[2]:
					return _fail("gripped %s instead of %s" % [
						_player._grip_rail.name if _player._grip_rail else "a surface", slide[2]])
				_d.stage = "settle"
				_d.stage_t = _phase_t
				_d.waiting = "the grip to settle"
		"settle":
			if t > 0.5:
				_d.from = pos
				Input.action_press("move_forward")
				_d.stage = "forward"
				_d.stage_t = _phase_t
				_d.waiting = "W held on a rail across the view"
		"forward":
			if t > 0.6:
				Input.action_release("move_forward")
				var moved: float = (pos - _d.from).dot(_d.right)
				if absf(moved) > 0.15:
					return _fail("W moved %.2f m along a rail across the view" % moved)
				_d.stage = "right"
				_d.stage_t = _phase_t
				Input.action_press("move_right")
				_d.waiting = "D held"
		"right", "left":
			# The speed is measured once the catch damping has caught up.
			var dir_sign := 1.0 if _d.stage == "right" else -1.0
			if t > 0.4 and not _d.has("from_t"):
				_d.from = pos
				_d.from_t = _phase_t
			elif _d.has("from_t") and _phase_t - _d.from_t >= 0.5:
				var speed: float = (pos - _d.from).dot(_d.right) / (_phase_t - _d.from_t) * dir_sign
				if absf(speed - P.CLIMB_SPEED) > P.CLIMB_SPEED * 0.1:
					return _fail("%s slid %.2f m/s to the %s, expected ~%.1f" % [
						"D" if dir_sign > 0.0 else "A", speed, _d.stage, P.CLIMB_SPEED])
				print("  %s slid %s along %s at %.2f m/s" % [
					"D" if dir_sign > 0.0 else "A", _d.stage, slide[2], speed])
				_d.erase("from_t")
				if _d.stage == "left":
					return true
				Input.action_release("move_right")
				Input.action_press("move_left")
				_d.stage = "left"
				_d.stage_t = _phase_t
				_d.waiting = "A held"
	return false


## Gravity off, with a jetpack, in open space with the body turned and rolled
## so its axes aren't the world's: each thrust key, held from rest, moves the
## player along the matching body axis at the speed JET_ACCEL and JET_DAMPING
## give. Then, from JET_MAX_SPEED, W adds nothing more, and letting go slows
## the player down at JET_DAMPING.
func _phase_jet_thrust(_delta: float) -> bool:
	if _d.is_empty():
		_jet_start()
		_head.basis = Basis.from_euler(Vector3(deg_to_rad(-25.0), deg_to_rad(30.0), deg_to_rad(35.0)))
		_d.keys = [["move_forward", Vector3.FORWARD], ["move_back", Vector3.BACK],
			["move_left", Vector3.LEFT], ["move_right", Vector3.RIGHT],
			["jet_up", Vector3.UP], ["jet_down", Vector3.DOWN]]
		_d.i = -1
		_d.stage = "next"
	var vel := _player.velocity
	var t: float = _phase_t - _d.get("stage_t", 0.0)
	match _d.stage:
		"next":
			_d.i += 1
			if _d.i < _d.keys.size():
				_move_to(W.open_space[0])
				Input.action_press(_d.keys[_d.i][0])
				_d.stage = "thrust"
				_d.stage_t = _phase_t
				_d.waiting = "thrust on %s" % _d.keys[_d.i][0]
			else:
				# From top speed along a level look, W adds nothing more.
				_player.reset_look(W.open_space[1], 0.0)
				_move_to(W.open_space[0])
				_player.velocity = -_camera.global_basis.z * P.JET_MAX_SPEED
				Input.action_press("move_forward")
				_d.stage = "cap"
				_d.stage_t = _phase_t
				_d.waiting = "W at top speed"
		"thrust":
			if t >= 0.4:
				var key: Array = _d.keys[_d.i]
				Input.action_release(key[0])
				var axis: Vector3 = _camera.global_basis * key[1]
				var expected: float = P.JET_ACCEL / P.JET_DAMPING * (1.0 - exp(-P.JET_DAMPING * t))
				if vel.length() < 0.01 or vel.normalized().dot(axis) < 0.98:
					return _fail("%s thrust %s, expected along the body's %s %s" % [
						key[0], _fmt(vel), _fmt(key[1]), _fmt(axis)])
				if absf(vel.length() - expected) > expected * 0.15:
					return _fail("%s reached %.2f m/s in %.2f s, expected ~%.2f" % [
						key[0], vel.length(), t, expected])
				print("  %s: %.2f m/s along the body's %s (world %s)" % [
					key[0], vel.length(), _fmt(key[1]), _fmt(axis)])
				_d.stage = "next"
		"cap":
			if vel.length() > P.JET_MAX_SPEED + 0.01:
				return _fail("W pushed the speed to %.2f m/s, over JET_MAX_SPEED %.1f" % [
					vel.length(), P.JET_MAX_SPEED])
			if t >= 0.2:
				if vel.length() < P.JET_MAX_SPEED - 0.1:
					return _fail("W held at top speed fell to %.2f m/s" % vel.length())
				Input.action_release("move_forward")
				_d.coast_from = vel.length()
				_d.stage = "coast"
				_d.stage_t = _phase_t
				_d.waiting = "the slowdown after letting go"
		"coast":
			if t >= 0.4:
				var expected: float = _d.coast_from * exp(-P.JET_DAMPING * t)
				if absf(vel.length() - expected) > 0.15:
					return _fail("let go at %.2f m/s, %.2f m/s %.2f s later, expected ~%.2f" % [
						_d.coast_from, vel.length(), t, expected])
				print("  held at %.2f m/s (JET_MAX_SPEED %.1f), let go: %.2f m/s after %.1f s" % [
					_d.coast_from, P.JET_MAX_SPEED, vel.length(), t])
				return true
	return false


## Gravity off, with a jetpack, level: Q rolls left at ROLL_SPEED. After 90°,
## W thrusts along the view, D along the body's right (now pointing at the
## floor) and Space along the body's up. Then E, with nothing targeted, rolls
## back to level.
func _phase_jet_roll(_delta: float) -> bool:
	if _d.is_empty():
		_jet_start()
		Input.action_press("roll_left")
		_d.stage = "roll"
		_d.stage_t = 0.0
		_d.keys = [["move_forward", Vector3.FORWARD], ["move_right", Vector3.RIGHT], ["jet_up", Vector3.UP]]
		_d.i = -1
		_d.waiting = "the roll left"
	var t: float = _phase_t - _d.stage_t
	var vel := _player.velocity
	match _d.stage:
		"roll":
			if t >= 1.0:
				Input.action_release("roll_left")
				var roll: float = _player.roll_degrees()
				var expected := rad_to_deg(P.ROLL_SPEED) * t
				if absf(roll - expected) > 5.0:
					return _fail("Q rolled %.1f° in %.2f s, expected ~%.0f°" % [roll, t, expected])
				if _player.velocity.length() > 0.01:
					return _fail("rolling moved the player at %s" % _fmt(_player.velocity))
				print("  Q rolled %.1f° left (camera right is now %s)" % [roll, _fmt(_camera.global_basis.x)])
				_d.stage = "next"
		"next":
			_d.i += 1
			if _d.i >= _d.keys.size():
				_d.from_roll = _player.roll_degrees()
				Input.action_press("roll_right")
				_d.stage = "unroll"
				_d.stage_t = _phase_t
				_d.waiting = "E to roll back"
			else:
				_move_to(W.open_space[0])
				Input.action_press(_d.keys[_d.i][0])
				_d.stage = "thrust"
				_d.stage_t = _phase_t
				_d.waiting = "%s after the roll" % _d.keys[_d.i][0]
		"thrust":
			if t >= 0.3:
				var key: Array = _d.keys[_d.i]
				Input.action_release(key[0])
				var axis: Vector3 = _camera.global_basis * key[1]
				if vel.length() < 0.3 or vel.normalized().dot(axis) < 0.98:
					return _fail("%s after the roll thrust %s, expected along %s" % [key[0], _fmt(vel), _fmt(axis)])
				print("  %s after the roll: %s along the body's %s" % [key[0], _fmt(vel), _fmt(key[1])])
				_player.velocity = Vector3.ZERO
				_d.stage = "next"
		"unroll":
			if t >= 1.0:
				Input.action_release("roll_right")
				var roll: float = _player.roll_degrees()
				if absf(roll) > 5.0:
					return _fail("E rolled from %.1f° to %.1f° in %.2f s, expected ~0°" % [_d.from_roll, roll, t])
				print("  E (nothing targeted) rolled back to %.1f°" % roll)
				return true
	return false


## Gravity off, with a jetpack: with GrapplingHook1 floating in reach ahead, an
## E key press picks it up and doesn't roll. With it in hand and nothing
## targeted, E rolls. Q rolls and keeps it in hand, and G drops it.
func _phase_jet_interact(_delta: float) -> bool:
	if _d.is_empty():
		_jet_start()
		_d.hook = root.get_node_or_null("Main/Items/GrapplingHook1")
		if _d.hook == null:
			return _fail("no GrapplingHook1 under Main/Items")
		if _d.hook.state() != 0:
			return _fail("GrapplingHook1 isn't loose (%s)" % _d.hook.describe())
		_d.hook.global_position = _camera.global_position - _camera.global_basis.z * 1.0
		_d.hook.linear_velocity = Vector3.ZERO
		_d.stage = "aim"
		_d.stage_t = 0.0
		_d.waiting = "the hook to be targeted"
	var t: float = _phase_t - _d.stage_t
	var hook: Node = _d.hook
	var roll: float = _player.roll_degrees()
	match _d.stage:
		"aim":
			if _player.interact_target() == hook:
				_key(KEY_E, true)
				_d.stage = "pick up"
				_d.stage_t = _phase_t
				_d.waiting = "E to pick up the hook"
			elif t > 0.5:
				return _fail("the hook 1 m ahead isn't targeted (%s)" % _player.interact_target())
		"pick up":
			if absf(roll) > 0.5:
				return _fail("E rolled %.1f° while picking up the hook" % roll)
			if t >= 0.5:
				_key(KEY_E, false)
				if _player.held_item() != hook:
					return _fail("E didn't pick up the targeted hook (%s)" % hook.describe())
				print("  E picked up the targeted hook and didn't roll")
				_head.rotation = Vector3.ZERO  # level, looking away from anything
				_key(KEY_E, true)
				_d.stage = "e roll"
				_d.stage_t = _phase_t
				_d.waiting = "E with nothing targeted to roll"
		"e roll":
			if t >= 0.5:
				_key(KEY_E, false)
				if roll > -40.0 or roll < -50.0:
					return _fail("E with nothing targeted rolled to %.1f°, expected ~-45° (target %s)" % [
						roll, _player.interact_target()])
				if _player.held_item() != hook:
					return _fail("E with nothing targeted let go of the hook")
				_key(KEY_Q, true)
				_d.from_roll = roll
				_d.stage = "q"
				_d.stage_t = _phase_t
				_d.waiting = "Q to roll and keep the hook"
		"q":
			if t >= 0.5:
				_key(KEY_Q, false)
				if _player.held_item() != hook:
					return _fail("Q dropped the hook")
				if absf(roll - _d.from_roll - 45.0) > 5.0:
					return _fail("Q rolled from %.1f° to %.1f°, expected +45°" % [_d.from_roll, roll])
				print("  E with nothing targeted rolled right to %.1f°, Q back to %.1f°, hook still in hand" % [
					_d.from_roll, roll])
				_key(KEY_G, true)
				_d.stage = "g"
				_d.stage_t = _phase_t
				_d.waiting = "G to drop the hook"
		"g":
			if t >= 0.1 and not _d.has("released"):
				_key(KEY_G, false)
				_d.released = true
			elif _d.has("released") and t >= 0.2:
				if _player.held_item() != null or hook.state() != 0:
					return _fail("G didn't drop the hook (%s)" % hook.describe())
				print("  G dropped the hook")
				return true
	return false


## Gravity off, with a jetpack, looking down at the shaft floor and rolled
## 50° left: gripping the floor eases the body back upright over UPRIGHT_S
## (not at once), keeping the view direction, and the body follows.
func _phase_jet_grip_upright(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(false)
		_player.host_set_jetpack(true)
		_teleport(W.shaft_floor[0], W.shaft_floor[1], deg_to_rad(-80.0))
		_head.basis = _head.basis * Basis(Vector3.BACK, deg_to_rad(50.0))
		Input.action_press("grip")
		_d.stage = "catch"
		_d.waiting = "a floor grip"
	return _check_upright(_player.is_gripping(), "a grip")


## Gravity off, with a jetpack, in open space, turned and rolled past upside
## down: gravity coming on eases the body back upright, facing the same way.
func _phase_jet_gravity_upright(_delta: float) -> bool:
	if _d.is_empty():
		_jet_start()
		_head.basis = Basis.from_euler(Vector3(deg_to_rad(-40.0), deg_to_rad(70.0), deg_to_rad(130.0)))
		_d.stage = "catch"
		_d.waiting = "gravity on"
	if _d.stage == "catch" and _phase_t >= 0.2:
		_set_gravity(true)
		return _check_upright(true, "gravity")
	return _check_upright(false, "gravity")


## Shared by the two upright phases. `started` is true once the grip or the
## gravity that should bring the body upright has happened.
func _check_upright(started: bool, cause: String) -> bool:
	var cam := _camera.global_basis
	var roll: float = _player.roll_degrees()
	match _d.stage:
		"catch":
			if started:
				_d.fwd = -cam.z
				_d.from_roll = roll
				_d.stage = "ease"
				_d.stage_t = _phase_t
				_d.waiting = "the ease back upright after %s" % cause
		"ease":
			var t: float = _phase_t - _d.stage_t
			if t >= 0.1 and t < 0.2 and not _d.has("mid"):
				_d.mid = roll
				if absf(cam.x.y) < 0.05:
					return _fail("upright %.2f s after %s, expected an ease over %.1f s" % [t, cause, P.UPRIGHT_S])
			if t >= P.UPRIGHT_S + 0.15:
				var body: Node3D = _player.get_node("Body")
				var flat := Vector2(-cam.z.x, -cam.z.z).normalized()
				var flat_before := Vector2(_d.fwd.x, _d.fwd.z).normalized()
				if absf(cam.x.y) > 0.01 or absf(_head.rotation.y) > 0.01 or absf(_head.rotation.z) > 0.01:
					return _fail("not upright %.2f s after %s: roll %.1f°, head %s" % [
						t, cause, roll, _fmt(_head.rotation)])
				if absf(_head.rotation.x) > P.MAX_PITCH + 0.001:
					return _fail("pitch %.1f° past MAX_PITCH after %s" % [rad_to_deg(_head.rotation.x), cause])
				if flat.dot(flat_before) < 0.99:
					return _fail("faced %s after %s, was facing %s" % [flat, cause, flat_before])
				if body.global_basis.y.dot(Vector3.UP) < 0.999:
					return _fail("the body didn't follow upright (its up is %s)" % _fmt(body.global_basis.y))
				print("  %s: roll %.1f°, %.1f° after 0.1 s, upright after %.1f s, facing the same way" % [
					cause, _d.from_roll, _d.mid, P.UPRIGHT_S])
				return true
	return false


## Gravity off, no jetpack, drifting at rest: W, Ctrl and Q do nothing, and
## Space still fires the thruster pulse.
func _phase_no_jetpack(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(false)
		_teleport(W.open_space[0], W.open_space[1], 0.0)
		for action in ["move_forward", "jet_down", "roll_left"]:
			Input.action_press(action)
		_d.stage = "keys"
		_d.waiting = "W, Ctrl and Q held"
	var vel := _player.velocity
	match _d.stage:
		"keys":
			if vel.length() > 0.01 or absf(_player.roll_degrees()) > 0.1:
				return _fail("without a jetpack, W/Ctrl/Q moved or rolled the player (%s, roll %.1f°)" % [
					_fmt(vel), _player.roll_degrees()])
			if _phase_t >= 0.5:
				_release_all()
				_d.expected = (-_camera.global_basis.z) * P.THRUSTER_SPEED * P.THRUSTER_BLEND
				Input.action_press("push")
				_d.stage = "pulse"
				_d.stage_t = _phase_t
				_d.waiting = "the thruster pulse"
		"pulse":
			Input.action_release("push")
			if vel.length() > 0.01:
				if vel.distance_to(_d.expected) > 0.05:
					return _fail("pulse gave %s, expected %s" % [_fmt(vel), _fmt(_d.expected)])
				print("  W/Ctrl/Q did nothing, Space pulsed to %s" % _fmt(vel))
				return true
			if _phase_t - _d.stage_t > 0.2:
				return _fail("no thruster pulse without a jetpack")
	return false


## Runs after every other node each drawn frame, when what's drawn is in place.
class FrameWatcher extends Node:
	var watch: Callable

	func _process(delta: float) -> void:
		watch.call(delta)


## The player and loose items move 60 times a second, but must be drawn moving by
## an even amount in every frame at any frame rate. At each of DRAWN_FPS: walk,
## drift, slide along a rail, and watch an item drift, all at a steady speed.
## Every drawn frame must move by its share of that speed (_watch_frame), and the
## teleport to each start must not slide.
func _phase_even_frames(_delta: float) -> bool:
	if _d.is_empty():
		_d.watcher = FrameWatcher.new()
		_d.watcher.watch = _watch_frame
		_d.watcher.process_priority = 10000
		root.add_child(_d.watcher)
		_d.i = -1
		_d.stage_t = -INF
	if _phase_t - _d.stage_t < EVEN_SETTLE_S + EVEN_WATCH_S:
		return false
	var count := EVEN_MOVES.size()
	if _d.i >= 0:
		var fps: int = DRAWN_FPS[_d.i / count]
		if _d.frames < fps * EVEN_WATCH_S * 0.5:
			return _fail("drew only %d frames in %.1f s at %d fps" % [_d.frames, EVEN_WATCH_S, fps])
		print("  %d fps, %s: %d frames, worst %.0f%% off" % [fps, _d.move, _d.frames, _d.worst * 100.0])
	_d.i += 1
	if _d.i == count * DRAWN_FPS.size():
		Engine.max_fps = 0
		_d.watcher.queue_free()
		return true
	_release_all()
	Engine.max_fps = DRAWN_FPS[_d.i / count]
	_d.move = EVEN_MOVES[_d.i % count]
	_d.waiting = "%s at %d fps" % [_d.move, Engine.max_fps]
	_d.stage_t = _phase_t
	_d.frames = 0
	_d.worst = 0.0
	_d.erase("last")
	var hook := _take_hook()
	if hook == null:
		return false
	_d.hook = hook
	_set_gravity(_d.move == "walk")
	var start: Array = W.rail_slide if _d.move == "rail" else W.get("even", W.hook_reel)
	_teleport(Vector3(start[0].x, 0.05, start[0].z), start[1], 0.0)
	_d.teleported = true
	match _d.move:
		"walk":
			Input.action_press("move_forward")
		"drift":
			_player.velocity = -_player.global_basis.z * 2.5
		"rail":
			var eyes := _player.global_position + Vector3.UP * _head.position.y
			var to_rail: Vector3 = root.get_node("Main/World/Rails/" + start[2]).closest_point(eyes) - eyes
			_head.rotation.x = atan2(to_rail.y, Vector2(to_rail.x, to_rail.z).length())
			Input.action_press("grip")
			Input.action_press("move_right")
		"item":
			hook.request_release(Transform3D(Basis.IDENTITY, _player.global_position + Vector3.UP),
				-_player.global_basis.z * 2.0)
	return false


func _watch_frame(delta: float) -> void:
	if _done or not _d.has("move"):
		return
	if _d.teleported:
		# The first frame after the teleport already shows the new place, give or
		# take a tick of movement.
		_d.teleported = false
		var off: float = _camera.global_position.distance_to(_player.global_position + Vector3.UP * 1.6)
		if off > 0.15:
			_fail("%s: the view is %.2f m from the body right after a teleport" % [_d.waiting, off])
			return
	if _phase_t - _d.stage_t < EVEN_SETTLE_S:
		return
	var item: bool = _d.move == "item"
	var shell: Node3D = _d.hook.get_node("Barrel")
	var now := {
		"at": shell.global_position if item else _camera.global_position,
		"hand": _camera.global_transform.affine_inverse() * shell.global_position,
		"marker": _player.get_node("GripMarker").global_position - _camera.global_position,
	}
	if _d.has("last"):
		var speed: float = _d.hook.linear_velocity.length() if item else _player.velocity.length()
		if speed < 1.0:
			_fail("%s: only moving at %.2f m/s" % [_d.waiting, speed])
			return
		var moved: float = now.at.distance_to(_d.last.at)
		var off := absf(moved - speed * delta) * Engine.max_fps / speed
		_d.worst = maxf(_d.worst, off)
		_d.frames += 1
		if off > EVEN_TOLERANCE:
			_fail("%s: a frame of %.1f ms moved %.1f mm, expected %.1f" % [
				_d.waiting, delta * 1000.0, moved * 1000.0, speed * delta * 1000.0])
			return
		if not item and now.hand.distance_to(_d.last.hand) > VIEW_TOLERANCE:
			_fail("%s: the held item moved %.1f mm against the view in a frame" % [
				_d.waiting, now.hand.distance_to(_d.last.hand) * 1000.0])
			return
		if _d.move == "rail" and now.marker.distance_to(_d.last.marker) > VIEW_TOLERANCE:
			_fail("%s: the grip marker moved %.1f mm against the view in a frame" % [
				_d.waiting, now.marker.distance_to(_d.last.marker) * 1000.0])
			return
	_d.last = now


## Gravity off, a jetpack on, at the open-space start, level and still.
func _jet_start() -> void:
	_set_gravity(false)
	_player.host_set_jetpack(true)
	_teleport(W.open_space[0], W.open_space[1], 0.0)


## Puts the feet at `at`, at rest, keeping the orientation.
func _move_to(at: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	_prev_eyes = _head.global_position


## Presses or releases a key through the input pipeline, as a player would, so
## every action bound to it (E is interact and roll_right) sees it.
func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


## Gravity off, the hook in hand, facing a wall: Use fires the line, which
## attaches. Holding Use reels in at about REEL_SPEED. Letting go detaches the
## line and the player coasts on at the same velocity. Firing again reattaches,
## and the reel eases the player to a stop about REEL_STOP from the anchor.
func _phase_hook_reel(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(false)
		_teleport(W.hook_reel[0], W.hook_reel[1], 0.0)
		_d.hook = _take_hook()
		if _d.hook == null:
			return false
		var wall := _look_ray(H.RANGE)
		if wall.is_empty():
			return _fail("nothing to hook within %.0f m of %s" % [H.RANGE, _fmt(W.hook_reel[0])])
		var dist: float = wall.position.distance_to(_camera.global_position)
		if dist < 6.5 or dist > 9.0:
			return _fail("the wall is %.2f m away, expected about 8 m (check hook_reel)" % dist)
		print("  wall %.2f m ahead at %s" % [dist, _fmt(wall.position)])
		Input.action_press("use_item")
		_d.stage = "fire"
		_d.stage_t = 0.0
		_d.peak = 0.0
		_d.waiting = "the line to attach"
	var hook: Node = _d.hook
	var vel := _player.velocity
	var speed := vel.length()
	var t: float = _phase_t - _d.stage_t
	var dist: float = _camera.global_position.distance_to(hook.anchor())
	match _d.stage:
		"fire", "refire":
			if hook.is_attached():
				if not hook.line_attached:
					return _fail("the host's copy of the line isn't attached")
				_d.stage = "reel" if _d.stage == "fire" else "reel2"
				_d.stage_t = _phase_t
				_d.waiting = "the reel"
			elif t > 0.1:
				return _fail("the line didn't attach within 0.1 s of pressing Use")
		"reel":
			_d.peak = maxf(_d.peak, speed)
			if speed > H.REEL_SPEED * 1.1:
				return _fail("reeled at %.2f m/s, more than REEL_SPEED %.1f" % [speed, H.REEL_SPEED])
			if speed >= H.REEL_SPEED * 0.9 and vel.dot(hook.anchor() - _camera.global_position) > 0.0:
				if dist < 3.0:
					return _fail("only reached %.2f m/s with %.2f m left" % [speed, dist])
				print("  reeled in at %.2f m/s, %.2f m from the anchor" % [speed, dist])
				Input.action_release("use_item")
				_d.coast_vel = vel
				_d.stage = "coast"
				_d.stage_t = _phase_t
				_d.waiting = "the detach"
		"coast":
			if hook.is_attached() or hook.line_attached:
				return _fail("the line stayed attached after letting go of Use")
			if vel.distance_to(_d.coast_vel) > 0.05:
				return _fail("velocity changed from %s to %s after letting go of Use" % [
					_fmt(_d.coast_vel), _fmt(vel)])
			if t > 0.2:
				print("  detached and coasted at %s" % _fmt(vel))
				Input.action_press("use_item")
				_d.stage = "refire"
				_d.stage_t = _phase_t
				_d.waiting = "the line to attach again"
		"reel2":
			if speed > H.REEL_SPEED * 1.1:
				return _fail("reeled at %.2f m/s, more than REEL_SPEED %.1f" % [speed, H.REEL_SPEED])
			if speed > STILL_SPEED:
				_d.erase("still_t")
			elif not _d.has("still_t"):
				_d.still_t = _phase_t
			elif _phase_t - _d.still_t > 0.3:
				if absf(dist - H.REEL_STOP) > 0.25:
					return _fail("stopped %.2f m from the anchor, expected ~%.1f" % [dist, H.REEL_STOP])
				print("  stopped %.2f m from the anchor (REEL_STOP %.1f)" % [dist, H.REEL_STOP])
				Input.action_release("use_item")
				_d.stage = "release"
				_d.stage_t = _phase_t
				_d.waiting = "the detach"
		"release":
			if t > 0.1:
				if hook.is_attached() or hook.line_attached:
					return _fail("the line stayed attached after letting go of Use")
				return true
	return false


## Gravity off, the hook in hand, facing open space: Use misses, nothing
## attaches and the player doesn't move. Then with gravity on, facing the wall
## from the reel phase, Use does nothing.
func _phase_hook_miss(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(false)
		_teleport(W.hook_miss[0], W.hook_miss[1], 0.0)
		_d.hook = _take_hook()
		if _d.hook == null:
			return false
		var hit := _look_ray(H.RANGE)
		if not hit.is_empty():
			return _fail("%s is %.2f m ahead, inside the hook's range (check hook_miss)" % [
				hit.collider.name, hit.position.distance_to(_camera.global_position)])
		_d.from = _player.global_position
		Input.action_press("use_item")
		_d.stage = "miss"
		_d.waiting = "the miss"
	var hook: Node = _d.hook
	if hook.is_attached() or hook.line_attached:
		return _fail("the line attached (%s)" % _d.stage)
	match _d.stage:
		"miss":
			var moved: float = _player.global_position.distance_to(_d.from)
			if moved > 0.01 or _player.velocity.length() > 0.01:
				return _fail("moved %.2f m after a miss" % moved)
			if _phase_t > 0.5:
				Input.action_release("use_item")
				print("  missed with nothing within %.0f m, didn't move" % H.RANGE)
				_set_gravity(true)
				_teleport(W.hook_reel[0], W.hook_reel[1], 0.0)
				_d.stage = "gravity"
				_d.stage_t = _phase_t
				_d.waiting = "Use with gravity on"
		"gravity":
			var t: float = _phase_t - _d.stage_t
			if t > 0.1 and not Input.is_action_pressed("use_item"):
				Input.action_press("use_item")
			if t > 0.6:
				print("  Use with gravity on, facing a wall in range: nothing attached")
				return true
	return false


## Hands the world's GrapplingHook1 to the player, if it isn't in hand already.
func _take_hook() -> Node:
	var hook: Node = root.get_node_or_null("Main/Items/GrapplingHook1")
	if hook == null:
		_fail("no GrapplingHook1 under Main/Items")
		return null
	H = hook.get_script()
	if _player.held_item() != hook:
		hook.global_position = _camera.global_position - _camera.global_basis.z * 0.5
		hook.request_pickup()
		if _player.held_item() != hook:
			_fail("the host didn't hand the hook to the player")
			return null
	return hook


## The ship geometry the look ray hits within `length`, or {}.
func _look_ray(length: float) -> Dictionary:
	var from := _camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - _camera.global_basis.z * length,
		P.LAYER_WORLD)
	return _player.get_world_3d().direct_space_state.intersect_ray(query)


## The exterior hull never reaches into a room region: a box query over each
## region finds none of the hull's colliders. CSG collision is a hollow shell, so
## this catches any hull surface inside a room, which is what would show or block.
## The hull also has collision on the ship layer: a ray from outside hits it.
func _phase_exterior(_delta: float) -> bool:
	var shell: Node = root.get_node_or_null("Main/" + W.exterior)
	if shell == null:
		return _fail("no exterior hull at Main/%s" % W.exterior)
	var space := _player.get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = P.LAYER_WORLD
	for region: AABB in W.rooms:
		box.size = region.size
		query.transform = Transform3D(Basis.IDENTITY, region.get_center())
		for hit: Dictionary in space.intersect_shape(query, 64):
			if shell.is_ancestor_of(hit.collider):
				return _fail("exterior %s reaches into the room region %s" % [hit.collider.name, region])
	var probe: Array = W.exterior_probe
	var ray := PhysicsRayQueryParameters3D.create(probe[0], probe[1], P.LAYER_WORLD)
	var hit := space.intersect_ray(ray)
	if hit.is_empty() or not shell.is_ancestor_of(hit.collider):
		return _fail("a ray from %s to %s didn't hit the exterior hull on layer %d" % [
			_fmt(probe[0]), _fmt(probe[1]), P.LAYER_WORLD])
	print("  exterior hull is outside all %d room regions, hit from outside at %s" % [
		W.rooms.size(), _fmt(hit.position)])
	return true


## From each place in "sealed_from", rays in every direction must end on the
## ship's inside. One that reaches the exterior hull, or nothing, found a gap.
func _phase_sealed(_delta: float) -> bool:
	const RAYS := 6000
	var shell: Node = root.get_node("Main/" + W.exterior)
	var space := _player.get_world_3d().direct_space_state
	for from: Vector3 in W.sealed_from:
		for i in RAYS:
			# Evenly spread over a sphere (a Fibonacci lattice).
			var y := 1.0 - 2.0 * (i + 0.5) / RAYS
			var turn := i * PI * (3.0 - sqrt(5.0))
			var dir := Vector3(cos(turn) * sqrt(1.0 - y * y), y, sin(turn) * sqrt(1.0 - y * y))
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * 60.0, P.LAYER_WORLD))
			if hit.is_empty() or shell.is_ancestor_of(hit.collider):
				return _fail("a gap: from %s toward %s you see %s" % [_fmt(from), _fmt(dir),
					"nothing" if hit.is_empty() else "the exterior at %s" % _fmt(hit.position)])
	print("  %d rays from each of %d places all end inside" % [RAYS, W.sealed_from.size()])
	return true


## Gravity on: for each doorway, stand in the hall, walk through it into the
## room and back again. The player must never get stuck or step up onto
## anything (a lip left by a corner panel), and the room check runs throughout.
func _phase_doorways(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(true)
		_d.door = -1
		_d.stage = "next"
	var pos := _player.global_position
	if _d.stage != "next":
		var door: Array = _doorways()[_d.door]
		var start: Vector3 = door[1]
		if _phase_t - _d.stage_t > 0.4:
			if Vector2(_player.velocity.x, _player.velocity.z).length() < P.WALK_SPEED * 0.5:
				return _fail("stuck in the %s doorway at %s (%s)" % [door[0], _fmt(pos), _d.stage])
			if absf(pos.y - _d.floor_y) > 0.1:
				return _fail("feet at y=%.2f in the %s doorway, floor at %.2f (stepped onto a lip?)" % [
					pos.y, door[0], _d.floor_y])
		var along: float = (pos - start).dot(_d.forward)
		match _d.stage:
			"settle":
				if door.size() > 4 and door[4] and _phase_t - _d.settle_t > 0.1 and not _d.used:
					_d.used = true  # A door is right ahead.
					_press_e.call_deferred()
				if _phase_t - _d.settle_t > (0.6 if _d.used else 0.3) and absf(_player.velocity.y) < 0.01:
					_d.floor_y = pos.y
					Input.action_press("move_forward")
					_d.stage = "through"
					_d.stage_t = _phase_t
					_d.waiting = "the walk through the %s doorway" % door[0]
				else:
					_d.stage_t = _phase_t  # the stuck check starts once walking
			"through":
				if along >= door[3]:
					Input.action_release("move_forward")
					Input.action_press("move_back")
					_d.stage = "back"
					_d.stage_t = _phase_t
					_d.waiting = "the walk back through the %s doorway" % door[0]
			"back":
				if along <= 0.0:
					Input.action_release("move_back")
					print("  walked through the %s doorway and back" % door[0])
					_d.stage = "next"
	if _d.stage == "next":
		_d.door += 1
		if _d.door >= _doorways().size():
			return true
		var door: Array = _doorways()[_d.door]
		_teleport(door[1], door[2], 0.0)
		_d.forward = Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, door[2])
		_d.stage = "settle"
		_d.used = false
		_d.stage_t = _phase_t
		_d.settle_t = _phase_t
		_d.waiting = "the player to land in the hall by the %s doorway" % door[0]
	return false


# --- The Jerry-Rig v2 -----------------------------------------------------------

## The world's entry with what the layout says: its three ladders (with the keys of a
## world's first one), its doorways as "v2_doorways", and "routes" from the bridge to the
## engine room. The common phases climb the fore ladder.
func _from_layout(world: Dictionary) -> Dictionary:
	_layout = load("res://scripts/ship/v2/v2_layout.gd")
	var out := world.duplicate()
	var data: Dictionary = _layout.data
	var deck: float = data.floors.crew
	out.ladders = {}
	for name: String in data.ladders:
		var ladder: Dictionary = data.ladders[name]
		var at := Vector2(ladder.x, ladder.z)
		var hole: Variant = ladder.opening
		# The fore and stern ladders are on the port wall, and the way off is aft, beside it.
		var wall := Vector2(-1, 0) if hole != null else Vector2(0, 1)
		var foot := at - wall * 0.8
		var climb := {
			"ladder": [Vector3(foot.x, 0.05, foot.y), atan2(-wall.x, -wall.y)],
			"climb_timed": Vector2(1.0, 2.2),
			"deck_floor_y": deck,
		}
		if hole != null:
			climb.off = PI
			climb.mantle_area = AABB(Vector3(hole[0], deck - 0.2, hole[3]), Vector3(hole[1] - hole[0], 0.4, 1.2))
			# Clear of the railing beside the opening, and halfway to the one at the deck's edge.
			climb.on_deck = Vector2(hole[1] - 0.5, (hole[3] + _aft_edge(ladder.to)) / 2.0)
			climb.step_to = Vector2(hole[1] - 0.5, hole[3] - 0.5)
		else:
			var gap: Dictionary = data.railing.gap
			climb.mantle_area = AABB(Vector3(gap.x0, deck - 0.2, gap.z - 0.1), Vector3(gap.x1 - gap.x0, 0.4, 1.5))
			climb.on_deck = Vector2(gap.x0 + 0.45, gap.z + 0.7)
			climb.step_to = Vector2(gap.x0 + 0.45, gap.z - 0.9)
			# The uprights are in the way at the top: without gravity, first along the railing's end.
			climb.aside = Vector3(gap.x0 + 0.45, deck + 1.8, gap.z - 0.85)
		climb.at = at
		out.ladders[name] = climb
	out.merge(out.ladders.fore)
	out.v2_doorways = []
	for door: Dictionary in data.doors:
		var at := Vector2(door.x, door.z)
		for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var on: String = _layout.deck(door.from)
			if _layout.room_at(on, at - way * 0.7) == door.from and _layout.room_at(on, at + way * 0.7) == door.to:
				var from: Vector2 = at - way * 0.7
				out.v2_doorways.append(["%s to %s" % [door.from, door.to],
					Vector3(from.x, _layout.floor_y(door.from) + 0.05, from.y), atan2(-way.x, -way.y), 1.4, door.closes != "never"])
				break
	out.routes = _v2_routes()
	return out


## Ways from the bridge to the engine room, as places for the eyes. At each there must be a
## rail in reach. {"over": place} between two is where to aim the push, when the way isn't straight.
func _v2_routes() -> Dictionary:
	# By the pilots, to one side: the hologram's stand is in the middle.
	var start: Array = [Vector3(-2.4, 5.7, -21.0), Vector3(0, CREW_EYES, -16.9), Vector3(0, CREW_EYES, -15.2), Vector3(0, CREW_EYES, -10.3)]
	var to_crew: Array = start + [Vector3(-2.7, CREW_EYES, -10.1), Vector3(-2.9, CREW_EYES, -7.5)]
	var crew := to_crew + [Vector3(-4.65, CREW_EYES, -6.1), Vector3(-4.65, CREW_EYES, 10.1), Vector3(-3.9, CREW_EYES, 11.8),
		Vector3(-3.8, CREW_EYES, 14.2), {"over": Vector3(-3.0, 6.7, _aft_edge("observation"))}, Vector3(-2.3, 5.6, 18.0)]
	var to_main := to_crew + [Vector3(-4.9, CREW_EYES, -7.3), Vector3(-4.7, 5.7, -8.5), Vector3(-4.7, MAIN_EYES, -8.5)]
	var engine_port: Array = [Vector3(-4.7, MAIN_EYES, 10.1), Vector3(-3.6, MAIN_EYES, 11.8), Vector3(-0.8, MAIN_EYES, 12.0),
		Vector3(0, MAIN_EYES, 13.7)]  # Straight in at the doorway: past it is the gas column.
	# In the workshop there's no rail at the hold's door: that one is opened while drifting.
	# The stop at the hold's aft end is by the upright beside the door, near the straight way through
	# it: further to port, whoever comes back a few centimeters off drifts past every rail.
	return {
		"the crew deck, port side": crew,
		"the crew deck, starboard side": start.slice(0, 1).map(_mirrored) + crew.slice(1).map(_mirrored),
		"the main deck, port side": to_main + engine_port,
		"the main deck, starboard side": to_main + [Vector3(-4.6, MAIN_EYES, -14.65), Vector3(4.6, MAIN_EYES, -14.85)]
			+ engine_port.map(_mirrored),
		"the workshop and the hold": to_main + [Vector3(-4.6, MAIN_EYES, -10.2), Vector3(-2.9, MAIN_EYES, -9.2),
			Vector3(-0.6, MAIN_EYES, -6.0), Vector3(-0.9, 2.0, 9.6), Vector3(0.8, MAIN_EYES, 12.0),
			Vector3(0, MAIN_EYES, 13.7), Vector3(-1.1, 1.7, 15.6)],
	}


func _aft_edge(room: String) -> float:
	var edge := -INF
	for point: Vector2 in _layout.outline(room):
		edge = maxf(edge, point.y)
	return edge


func _mirrored(stop: Variant) -> Variant:
	return {"over": _mirrored(stop.over)} if stop is Dictionary else stop * Vector3(-1, 1, 1)


## The phases of ROUTES=1.
func _add_routes() -> void:
	_phases = [
		["walk through every doorway and back (gravity on)", 120.0, _phase_doorways],
		["every railing stops who walks into it (gravity on)", 60.0, _phase_railings],
	]
	for name: String in W.ladders:
		_phases.append(["%s ladder: up and down with the hook in hand, gravity on, off partway and off" % name, 90.0,
			_phase_ladder_trips.bind(W.ladders[name])])
	for deck: String in ["main", "crew"]:
		for back: bool in [false, true]:
			_phases.append(["round the %s deck on the ceiling's rails%s (zero-g)" % [deck, ", the other way" if back else ""], 60.0,
				_phase_rail_ride.bind(deck, back)])
	for name: String in W.routes:
		_phases.append(["fly from the bridge to the engine room by %s and back (zero-g)" % name, 120.0,
			_phase_travel.bind(W.routes[name])])
	_phases.append(["across the hold on the grappling hook (zero-g)", 15.0, _phase_hold_hook])
	_phases.append(["a pulse from anywhere in the hold gets to a rail (zero-g)", 900.0, _phase_hold_reach])
	for ring: String in ["Lower", "Upper"]:
		_phases.append(["round the gas column on its %s ring (zero-g)" % ring.to_lower(), 15.0, _phase_ring.bind(ring)])


## Walk at the middle of every railing from where people stand. It must stop them.
func _phase_railings(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(true)
		_d.runs = []
		var railings := 0
		for room: Node in root.get_node("Main/World/Rooms").get_children():
			for ends: PackedVector3Array in room.railings:
				railings += 1
				var middle: Vector3 = (ends[0] + ends[1]) / 2.0 - Vector3.UP * (ends[0].y - W.deck_floor_y)
				var along: Vector3 = (ends[1] - ends[0]).normalized()
				for out: Vector3 in [along.cross(Vector3.UP), Vector3.UP.cross(along)]:
					for off: float in [1.0, 0.65]:  # A catwalk is too narrow for the first.
						var from: Vector3 = middle - out * off + Vector3.UP * 0.05
						var at := Vector2(from.x, from.z)
						var down := _player.get_world_3d().direct_space_state.intersect_ray(
							PhysicsRayQueryParameters3D.create(from + Vector3.UP, from + Vector3.DOWN * 0.3, P.LAYER_WORLD))
						if (_layout.room_at("crew", at) == room.room or _layout.on_catwalk(at)) and not down.is_empty() and _player._fits(from, false):
							_d.runs.append([room.room, from, out, off])
							break
		if railings == 0 or _d.runs.size() < railings:
			return _fail("somewhere to walk into only %d of the %d railings from" % [_d.runs.size(), railings])
		_d.i = -1
		_d.stage_t = -INF
	if _phase_t - _d.stage_t < 1.0:
		return false
	var pos := _player.global_position
	if _d.i >= 0:
		var run: Array = _d.runs[_d.i]
		var went: float = (pos - run[1]).dot(run[2])
		if went < run[3] - 0.6 or went > run[3] - 0.28 or absf(pos.y - W.deck_floor_y) > 0.1:
			return _fail("walked %.2f m at the railing of %s from %s, to %s" % [went, run[0], _fmt(run[1]), _fmt(pos)])
	_d.i += 1
	if _d.i == _d.runs.size():
		print("  %d railings held" % _d.i)
		return true
	_teleport(_d.runs[_d.i][1], atan2(-_d.runs[_d.i][2].x, -_d.runs[_d.i][2].z), 0.0)
	Input.action_press("move_forward")
	_d.stage_t = _phase_t
	_d.waiting = "the walk into the railing of %s" % _d.runs[_d.i][0]
	return false


## Up a ladder onto the deck and back down to the floor with the hook in hand: with
## gravity on, with it going off partway, and without it.
func _phase_ladder_trips(_delta: float, climb: Dictionary) -> bool:
	const TRIPS: Array[String] = ["on", "off partway", "off"]
	if _d.is_empty():
		_d.trip = 0
		_d.stage = "start"
	var gravity: String = TRIPS[_d.trip / 2]
	var up: bool = _d.trip % 2 == 0
	var pos := _player.global_position
	var t: float = _phase_t - _d.get("stage_t", 0.0)
	_d.waiting = "%s with gravity %s: %s" % ["up" if up else "down", gravity, _d.stage]
	match _d.stage:
		"start":
			_release_all()
			_set_gravity(gravity != "off")
			if up:
				_teleport(climb.ladder[0], climb.ladder[1], 0.0)
			else:
				_teleport(Vector3(climb.on_deck.x, climb.deck_floor_y + 0.05, climb.on_deck.y), 0.0, 0.0)
			if _take_hook() == null:
				return false
			if up:
				Input.action_press("grip")
				Input.action_press("move_forward")
				_stage("climb")
			elif gravity == "off":
				# A push out over the opening, to catch the ladder from there.
				_look_from_to(_camera.global_position, Vector3(climb.step_to.x, _camera.global_position.y, climb.step_to.y))
				_player.velocity = -_camera.global_basis.z * P.PUSH_MIN_SPEED
				_stage("step off")
			else:
				_look_from_to(_camera.global_position, Vector3(climb.step_to.x, _camera.global_position.y, climb.step_to.y))
				Input.action_press("move_forward")
				_stage("step off")
		"climb":
			if t > 0.4 and not _player.is_gripping() and _player._mantle == null:
				return _fail("let go of the ladder at %s, going up with gravity %s" % [_fmt(pos), gravity])
			if gravity == "off partway" and pos.y > 1.8 and _gravity_on():
				_set_gravity(false)
			if gravity == "on":
				_turn_off(climb)
				if _player._mantle:
					_stage("onto the deck")
			elif pos.y > climb.deck_floor_y - 0.4:
				# As far as the ladder goes. From here, a push over the deck.
				Input.action_release("move_forward")
				_stage("push off")
		"onto the deck":
			if _player._mantle == null:
				Input.action_release("move_forward")
				Input.action_release("grip")
				_stage("on the deck")
		"push off":
			if t > 0.4:
				var over := Vector3(climb.on_deck.x, climb.deck_floor_y + 2.7, climb.on_deck.y + 0.4)
				_look_from_to(_camera.global_position, climb.aside if climb.has("aside") and not _d.get("been_aside", false) else over)
				Input.action_press("push")
				_stage("charge")
		"charge":
			if t > 0.2:
				Input.action_release("push")
				_stage("aside" if climb.has("aside") and not _d.get("been_aside", false) else "over the deck")
		"aside":
			if t > 0.1:
				var eyes := _camera.global_position
				if eyes.distance_to(climb.aside) < 0.35 or _d.get("taking", false):
					_d.taking = true
					_look_from_to(eyes, _nearest_rail(eyes))
					Input.action_press("grip")
					if _player.is_gripping():
						_d.taking = false
						_d.been_aside = true
						_stage("push off")
				else:
					Input.action_release("grip")
		"over the deck":
			if t > 0.1:
				Input.action_release("grip")
			if _layout.room_at("crew", Vector2(pos.x, pos.z)) != "" and climb.mantle_area.grow(0.35).has_point(Vector3(pos.x, climb.deck_floor_y, pos.z)) \
					and pos.y > climb.deck_floor_y - 0.02:
				_stage("on the deck")
		"on the deck":
			if t > 0.4:
				if gravity == "on" and not (_player.is_on_floor() and climb.mantle_area.grow(0.3).has_point(pos)):
					return _fail("not standing on the deck, at %s" % _fmt(pos))
				if not _player._fits(pos, false):
					return _fail("in something solid at %s" % _fmt(pos))
				_d.top = pos
				_stage("done")
		"step off":
			if Vector2(pos.x, pos.z).distance_to(climb.step_to) < 0.25 or pos.y < climb.deck_floor_y - 0.1:
				Input.action_release("move_forward")
				_stage("catch")
			elif t > 2.0:
				return _fail("didn't get to the opening, at %s" % _fmt(pos))
		"catch":
			_look_from_to(_camera.global_position, Vector3(climb.at.x, _camera.global_position.y - 0.7, climb.at.y))
			Input.action_press("grip")
			if _player.is_gripping():
				if not _player._grip_rail or not _player._grip_rail.name.begins_with("Ladder"):
					return _fail("caught %s instead of the ladder" % _player._grip_rail)
				_look_from_to(_camera.global_position, Vector3(climb.at.x, _camera.global_position.y, climb.at.y))
				Input.action_press("move_back")
				_stage("climb down")
			elif pos.y < 1.5 or t > 1.0:
				return _fail("didn't catch the ladder, at %s" % _fmt(pos))
		"climb down":
			if not _player.is_gripping():
				return _fail("let go of the ladder at %s, going down with gravity %s" % [_fmt(pos), gravity])
			if gravity == "off partway" and pos.y < 2.2 and _gravity_on():
				_set_gravity(false)
			if pos.y < _d.get("lowest", INF) - 0.005:
				_d.lowest = pos.y
				_d.lowest_t = _phase_t
			elif _phase_t - _d.lowest_t > 0.3:
				if pos.y > 1.0:  # The stern ladder ends over the foot of a wall that leans in.
					return _fail("got no further down than %s" % _fmt(pos))
				Input.action_release("move_back")
				Input.action_release("grip")
				_d.erase("lowest")
				_stage("done")
		"done":
			if _player.held_item() == null:
				return _fail("lost the hook on the way %s" % _d.waiting)
			if t > 0.3:
				print("  %s with gravity %s: at %s" % ["up" if up else "down", gravity, _fmt(pos)])
				_d.trip += 1
				_d.been_aside = false
				_d.stage = "start"
				return _d.trip == TRIPS.size() * 2
	return false


func _gravity_on() -> bool:
	return root.get_node("GameState").gravity_on


func _stage(stage: String) -> void:
	_d.stage = stage
	_d.stage_t = _phase_t


func _look_from_to(from: Vector3, to: Vector3) -> void:
	var way := to - from
	_player.reset_look(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))


## Hand over hand round a deck: hold each of its four ceiling rails in turn, look along it
## and hold W to its end, then take the next one there.
func _phase_rail_ride(_delta: float, deck: String, back: bool) -> bool:
	if _d.is_empty():
		_set_gravity(false)
		var loop: Array = ["Fore", "Starboard", "Aft", "Port"] if deck == "main" else ["Landing", "GalleryStarboard", "CrewAft", "GalleryPort"]
		_d.rails = loop.map(func(name: String) -> Node: return root.get_node("Main/World/Rails/%sCeiling" % name))
		_d.rails.append(_d.rails[0])
		if back:
			_d.rails.reverse()
		_d.i = 0
		_teleport(_d.rails[0].global_position + Vector3.DOWN * 2.35, 0.0, 0.0)
		_stage("take")
	var rail: Node3D = _d.rails[_d.i]
	var eyes := _camera.global_position
	var t: float = _phase_t - _d.stage_t
	match _d.stage:
		"take":
			_d.waiting = "a grip on %s, at %s" % [rail.name, _fmt(_player.global_position)]
			var from: Vector3 = rail.closest_point(eyes)
			var middle: Vector3 = rail.global_position - from
			_look_from_to(eyes, from + middle.limit_length(0.4))
			Input.action_press("grip")
			if _player.is_gripping():
				if _player._grip_rail != rail:
					return _fail("took %s instead of %s" % [_player._grip_rail.name if _player._grip_rail else "a surface", rail.name])
				if _d.i == _d.rails.size() - 1:
					print("  all the way round in %.1f s" % _phase_t)
					return true
				# To the end the next one starts from.
				var next: Node3D = _d.rails[_d.i + 1]
				_d.end = rail.closest_point(next.closest_point(rail.global_position))
				Input.action_press("move_forward")
				_stage("ride")
		"ride":
			_d.waiting = "the way along %s, at %s" % [rail.name, _fmt(_player.global_position)]
			if not _player.is_gripping():
				return _fail("lost %s" % rail.name)
			_look_from_to(eyes, _d.end + Vector3.DOWN * P.HOLD_DISTANCE)
			if _player._grip_point.distance_to(_d.end) < 0.3:
				Input.action_release("move_forward")
				Input.action_release("grip")
				_d.i += 1
				_stage("let go")
		"let go":
			if t > 0.05:
				_stage("take")
	return false


## Along a route and back: hold a rail, look at the next place, push off at full charge,
## and near it hold the closest rail in sight. A pulse helps out when the push falls short.
## A closed door on the way is opened with E, from the rail or while drifting up to it, and the
## push goes through its middle. Whoever ends up too far off, or on the wrong side, tries again,
## more exactly, and then from the stop before.
func _phase_travel(_delta: float, route: Array) -> bool:
	const NEAR := 1.0
	const OFF_STOP := 1.5
	const PULSES := 2
	const TRIES := 6
	if _d.is_empty():
		_set_gravity(false)
		_d.stops = route
		_d.i = 0
		_d.back = false
		_d.pulses = 0
		_d.opened = 0
		_d.leg_pulses = 0
		_d.tries = 0
		_d.furthest = 0
		_teleport(route[0] - Vector3.UP * (_camera.global_position.y - _player.global_position.y), 0.0, 0.0)
		_stage("take")
	var eyes := _camera.global_position
	var t: float = _phase_t - _d.stage_t
	var stop: Vector3 = _d.stops[_d.i]
	_d.waiting = "%s, on the way to stop %d at %s, at %s" % [_d.stage, _d.i, _fmt(stop), _fmt(eyes)]
	match _d.stage:
		"take":
			if Input.is_action_pressed("push"):
				Input.action_release("push")  # A tick before the grip, or that would be a push off the rail.
				return false
			if _player.is_gripping():
				if _player._grip_rail == null:
					return _fail("took a surface instead of a rail at %s" % _fmt(_player._grip_point))
				_stage("rest")
				return false
			# Once through a doorway, not one that's back on the other side of it.
			var near := _nearest_rail(eyes, Vector3.INF if _doorway_between(eyes, stop) else stop)
			if near.distance_to(eyes) > P.REACH - 0.05:
				var arriving: bool = _player.velocity.length() > 0.5 and _player.velocity.dot(stop - eyes) > 0.0
				if _player._thruster_timer <= 0.0 and not arriving:
					if _d.leg_pulses == PULSES or eyes.distance_to(stop) < 0.2:
						return _fail("no rail in reach at %s, by stop %d (%s)" % [_fmt(eyes), _d.i, _fmt(stop)])
					_look_from_to(eyes, stop)
					Input.action_press("push")
					_d.leg_pulses += 1
					_d.pulses += 1
				return false
			_look_from_to(eyes, near)
			Input.action_press("grip")
			if t > 6.0:
				return _fail("couldn't take the rail at %s from %s" % [_fmt(near), _fmt(eyes)])
		"rest":
			if not _player.is_gripping():
				return _fail("lost the grip at stop %d" % _d.i)
			if t > 0.3 and _player.velocity.length() < 0.5:
				if eyes.distance_to(stop) > OFF_STOP or _doorway_between(eyes, stop):
					_d.tries += 1
					if _d.tries == TRIES:
						return _fail("only got to %s, not to stop %d (%s)" % [_fmt(eyes), _d.i, _fmt(stop)])
					if _d.tries % 2 == 0 and _d.stops[_d.i - 1] is Vector3:
						_d.i -= 1
						stop = _d.stops[_d.i]
					_look_from_to(eyes, _way_through(eyes, stop))
					Input.action_press("push")
					_stage("charge")
					return false
				if _d.i > _d.furthest:
					_d.furthest = _d.i
					_d.tries = 0
				if _d.i == _d.stops.size() - 1:
					print("  %s in %.1f s, %d stops, %d pulses, %d doors opened so far" % ["back" if _d.back else "there", _phase_t - _d.get("turned", 0.0), _d.i + 1, _d.pulses, _d.opened])
					if _d.back:
						return true
					_d.back = true
					_d.turned = _phase_t
					_d.stops = route.duplicate()
					_d.stops.reverse()
					_d.i = 0
					_d.furthest = 0
					return false
				_d.i += 1
				var aim: Variant = _d.stops[_d.i]
				if aim is Dictionary:
					_d.i += 1
					aim = aim.over
				_look_from_to(eyes, _way_through(eyes, aim))
				Input.action_press("push")
				_stage("charge")
		"charge":
			if not _open_ahead(stop) and t > P.CHARGE_TIME_S:
				Input.action_release("push")
				_d.leg_pulses = 0
				_stage("fly")
		"fly":
			_open_ahead(stop)
			if t > 0.1:
				Input.action_release("grip")
				var to := stop - eyes
				if to.length() < (NEAR if _d.tries == 0 else NEAR / 2.0) and not _doorway_between(eyes, stop) or t > 0.4 and (_player.velocity.length() < 0.5 or to.dot(_player.velocity) < 0.0):
					_stage("take")
	return false


## The doorway that leads from one place to the other, with a door in it or not: one of the
## layout's, or {}.
func _doorway_between(from: Vector3, to: Vector3) -> Dictionary:
	var best := {}
	var near := INF
	var rooms := [_layout.room_of(from), _layout.room_of(to)]
	for door: Dictionary in _layout.data.doors:
		if rooms == [door.from, door.to] or rooms == [door.to, door.from]:
			var at := Vector3(door.x, from.y, door.z)
			var off := at.distance_to(Geometry3D.get_closest_point_to_segment(at, from, to))
			if off < near:
				near = off
				best = door
	return best


## Where to push off to: the next place, or the middle of the doorway that leads there. From
## higher up that's steeper, so that the head is under its top by the time the body is at the
## wall. The feet may then slide over the floor.
func _way_through(from: Vector3, to: Vector3) -> Vector3:
	const HEAD := 0.4  # The eyes under the top of a doorway.
	const BODY := 0.5
	var door := _doorway_between(from, to)
	if door.is_empty():
		return to
	var place: Transform3D = _layout.door_place(door)
	var here := place.affine_inverse() * from
	var out := absf(here.z)
	var fall := maxf(here.y - (door.height - HEAD), 0.0) / maxf(out - BODY, 0.15) * out
	return place.origin + Vector3.UP * maxf(here.y - fall, 0.3)


## A tap of E on a closed door that's in reach, between here and `stop`. True until it's open.
func _open_ahead(stop: Vector3) -> bool:
	var target: Object = _player.interact_target()
	if _d.get("door") and _d.door.is_moving():
		return true
	if target == null or not "door" in target:
		return false
	var door: Node3D = target.door
	if door.open or door.to_local(_camera.global_position).z * door.to_local(stop).z > 0.0:
		return false
	if _phase_t - _d.get("tapped", -INF) > 0.3:
		_d.tapped = _phase_t
		_d.door = door
		_d.opened += 1
		_press_e.call_deferred()
	return true


## The closest place on a rail to `eyes` that nothing is in front of, or somewhere far off.
## Whoever drifts past a corner reaches a tick or two later, so nothing may be in front then either.
## With `beside`, no doorway may be between that and the rail.
func _nearest_rail(eyes: Vector3, beside := Vector3.INF) -> Vector3:
	var best := Vector3.INF
	var space := _player.get_world_3d().direct_space_state
	for rail: Node3D in root.get_node("Main/World/Rails").get_children():
		var at: Vector3 = rail.closest_point(eyes)
		if rail.ring_radius == 0.0:  # Not at its very end, where a moving hand just misses it.
			at += (rail.global_position - at).limit_length(0.15)
		if eyes.distance_to(at) >= eyes.distance_to(best) or beside != Vector3.INF and _doorway_between(at, beside):
			continue
		var seen := true
		for from: Vector3 in [eyes, eyes + _player.velocity * 2.0 / 60.0]:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, at, P.LAYER_WORLD))
			seen = seen and (hit.is_empty() or hit.collider == rail)
		if seen:
			best = at
	return best


## From the workshop's doorway, one shot at the gallery's railing near the hold's far end and
## hold Use: over the crates to the cargo lift's place in one go, to within reach of a rail. The wall
## at the end is further off than the line is long.
func _phase_hold_hook(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(false)
		_teleport(Vector3(0, 0.3, -6.4), PI, 0.0)
		if _take_hook() == null:
			return false
		_look_from_to(_camera.global_position, Vector3(-3.65, 4.46, 7.6))
		Input.action_press("use_item")
		_stage("reel")
		_d.waiting = "the way across"
	var hook: Node = _player.held_item()
	if _phase_t > 0.2 and not hook.is_attached():
		return _fail("the line isn't attached")
	if _phase_t > 1.0 and _player.velocity.length() < 0.2:
		var eyes := _camera.global_position
		if eyes.distance_to(hook.anchor()) > H.REEL_STOP + 0.4:
			return _fail("stuck at %s, %.1f m from the hook" % [_fmt(eyes), eyes.distance_to(hook.anchor())])
		var near := _nearest_rail(eyes).distance_to(eyes)
		if near > P.REACH:
			return _fail("no rail in reach at the far end, at %s (%.2f m)" % [_fmt(eyes), near])
		print("  across in %.1f s, with a rail %.2f m away" % [_phase_t, near])
		return true
	return false


## Adrift at rest in places all over the hold: look at the nearest rail in sight, pulse
## toward it whenever that works, and hold it.
func _phase_hold_reach(_delta: float) -> bool:
	const LIMIT_S := 5.0
	if _d.is_empty():
		_set_gravity(false)
		_d.places = []
		var low := Vector2(INF, INF)
		var high := -low
		for point: Vector2 in _layout.outline("hold"):
			low = low.min(point)
			high = high.max(point)
		for x in 5:
			for y in 4:
				for z in 8:
					var at := Vector3(lerpf(low.x + 0.6, high.x - 0.6, x / 4.0), 0.1 + y * 1.5, lerpf(low.y + 0.6, high.y - 0.6, z / 7.0))
					if _player._fits(at, false):
						_d.places.append(at)
		_d.i = -1
		_d.worst = [0.0, Vector3.ZERO]
		_d.total = 0.0
		_stage("next")
	var eyes := _camera.global_position
	if _d.stage == "drift":
		var t: float = _phase_t - _d.stage_t
		if _player.is_gripping():
			if _player._grip_rail == null:
				return _fail("took a surface, not a rail, at %s" % _fmt(eyes))
			_d.total += t
			if t > _d.worst[0]:
				_d.worst = [t, _d.places[_d.i]]
			_stage("next")
		elif t > LIMIT_S:
			return _fail("no rail after %.0f s from %s, now at %s" % [LIMIT_S, _fmt(_d.places[_d.i]), _fmt(_player.global_position)])
		else:
			var near := _nearest_rail(eyes)
			_look_from_to(eyes, near)
			if eyes.distance_to(near) < P.REACH - 0.05:
				Input.action_press("grip")
			if Input.is_action_pressed("push"):
				Input.action_release("push")
			elif _player._thruster_timer <= 0.0:
				Input.action_press("push")
	if _d.stage == "next":
		_release_all()
		_d.i += 1
		if _d.i == _d.places.size():
			print("  a rail in hand after %.1f s on average from %d places, at most %.1f s (from %s)" % [
				_d.total / _d.i, _d.i, _d.worst[0], _fmt(_d.worst[1])])
			return true
		_teleport(_d.places[_d.i], 0.0, 0.0)
		_player._thruster_timer = 0.0
		_stage("drift")
	return false


## Hold the gas column's rail and D, facing the column: all the way round it.
func _phase_ring(_delta: float, ring: String) -> bool:
	var rail: Node3D = root.get_node("Main/World/Rails/GasColumn%s" % ring)
	var eyes := _camera.global_position
	if _d.is_empty():
		_set_gravity(false)
		var feet := 0.05 if ring == "Lower" else rail.global_position.y - 1.6
		_teleport(Vector3(rail.global_position.x, feet, rail.global_position.z + rail.ring_radius + 0.7), 0.0, 0.0)
		_d.turned = 0.0
		_stage("take")
		return false
	_look_from_to(eyes, rail.closest_point(eyes))
	var at := Vector2(eyes.x - rail.global_position.x, eyes.z - rail.global_position.z)
	if _d.stage == "take":
		Input.action_press("grip")
		if _player.is_gripping():
			if _player._grip_rail != rail:
				return _fail("took %s" % _player._grip_rail)
			Input.action_press("move_right")
			_stage("round")
	elif not _player.is_gripping():
		return _fail("lost the rail at %s" % _fmt(eyes))
	else:
		_d.turned += absf(_d.last.angle_to(at))
		if eyes.distance_to(_player._grip_point) > P.HOLD_DISTANCE + 0.4:
			return _fail("%.2f m from the hand" % eyes.distance_to(_player._grip_point))
	_d.last = at
	_d.waiting = "%.0f degrees round" % rad_to_deg(_d.turned)
	if _d.turned > TAU:
		print("  all the way round in %.1f s" % _phase_t)
		return true
	return false


# --- Helpers -----------------------------------------------------------------

## A tap of E, as the player's own input: it isn't read from Input's state.
func _press_e() -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = "interact"
		event.pressed = down
		Input.parse_input_event(event)


func _doorways() -> Array:
	return W.v2_doorways if _routes else W.doorways


## Every frame: feet inside the room, and no wall between last frame's eyes and
## this frame's (catches teleports through walls, like a bad mantle).
func _check_room() -> void:
	var feet := _player.global_position
	var inside: bool = W.has("layout") and _layout.holds(feet)
	for region: AABB in W.get("rooms", []):
		if region.grow(ROOM_MARGIN).has_point(feet):
			inside = true
			break
	if not inside:
		_fail("left the room: feet at %s" % _fmt(feet))
		return
	var eyes := _head.global_position
	if _track and _prev_eyes.distance_to(eyes) > 0.001:
		var query := PhysicsRayQueryParameters3D.create(_prev_eyes, eyes, P.LAYER_WORLD,
			[_player.get_rid()])
		var hit := _player.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and not _is_rail(hit.collider):
			_fail("moved through %s between %s and %s" % [hit.collider.name, _fmt(_prev_eyes), _fmt(eyes)])
			return
	_prev_eyes = eyes
	_track = true


## Whether `at` is close enough to the eyes to use, with nothing solid in the way.
func _in_reach(what: String, at: Vector3) -> bool:
	var eyes := _camera.global_position
	var distance := eyes.distance_to(at)
	if distance > P.REACH:
		return _fail("%s is %.2f m from the eyes, out of reach" % [what, distance])
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(eyes, at, P.LAYER_WORLD))
	if not hit.is_empty() and hit.position.distance_to(at) > 0.2:
		return _fail("%s is behind %s" % [what, hit.collider.get_path()])
	print("  %s: %.2f m from the eyes" % [what, distance])
	return true


## Walk down the aisle between the stabilizer and the starboard wall, then stand at
## its controls.
func _phase_stabilizer(_delta: float) -> bool:
	var config: Dictionary = W.stabilizer
	if _d.is_empty():
		_set_gravity(true)
		if not config.has("aisle"):
			_teleport(config.stand, -PI / 2.0, 0.0)
			_d.stand_t = _phase_t
			return false
		_teleport(config.aisle[0], config.aisle[1], 0.0)
		Input.action_press("move_forward")
		_d.waiting = "the walk past the stabilizer"
		return false
	if not _d.has("stand_t"):
		if _player.global_position.z > config.aisle[2]:
			return false
		Input.action_release("move_forward")
		print("  walked past it to %s" % _fmt(_player.global_position))
		_teleport(config.stand, -PI / 2.0, 0.0)
		_d.stand_t = _phase_t
	_d.waiting = "standing at the controls"
	if _phase_t < _d.stand_t + 0.4 or not _player.is_on_floor():
		return false
	if _player.global_position.distance_to(config.stand) > 0.1:
		return _fail("no room to stand at the controls: pushed to %s" % _fmt(_player.global_position))
	var view: Node3D = root.get_node("Main/" + config.view)
	for control: Array in [["the gauges", view.GAUGES], ["the grease pump", view.PUMP],
			["the hand wheel", view.WHEEL], ["the coil", view.COIL]]:
		if not _in_reach(control[0], view.to_global(control[1])):
			return false
	return true


## Drift at the grab rail of each of the desk's wings from the middle of the bridge,
## holding Grip: the hand must catch that rail and nothing before it, and stop there.
func _phase_desk_rails(_delta: float) -> bool:
	const SPEED := 1.5
	var rails: Array = W.desk.rails
	if _d.is_empty():
		_set_gravity(false)
		_d.next = -1
	if _d.next < 0 or _d.get("done", false):
		_d.next += 1
		if _d.next == rails.size():
			return true
		_d.done = false
		_d.erase("caught_t")
		Input.action_release("grip")
		_teleport(rails[_d.next][1], 0.0, 0.0)
		_d.waiting = "a grip on %s" % rails[_d.next][0]
		return false
	var rail: Node3D = root.get_node("Main/World/Rails/" + rails[_d.next][0])
	if not _player.is_gripping():
		if _d.has("caught_t"):
			return _fail("lost the grip on %s" % rail.name)
		var to: Vector3 = rail.global_position - _camera.global_position
		_player.reset_look(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))
		if not Input.is_action_pressed("grip"):
			Input.action_press("grip")
			_player.velocity = to.normalized() * SPEED
		return false
	if _player._grip_rail != rail:
		return _fail("caught %s instead of %s" % [_player._grip_rail.name if _player._grip_rail else "a surface", rail.name])
	if not _d.has("caught_t"):
		_d.caught_t = _phase_t
	# The hand catches it from further away than it holds, and pulls the body in first.
	if _phase_t < _d.caught_t + 0.6 or _player.velocity.length() > STILL_SPEED:
		if _phase_t > _d.caught_t + 3.0:
			return _fail("still moving at %.2f m/s on %s" % [_player.velocity.length(), rail.name])
		return false
	var reach: float = _camera.global_position.distance_to(_player._grip_point)
	if reach > P.HOLD_DISTANCE + 0.3:
		return _fail("stopped %.2f m from %s, hold distance %.2f" % [reach, rail.name, P.HOLD_DISTANCE])
	print("  held %s at %s" % [rail.name, _fmt(_player.global_position)])
	_d.done = true
	return false


## Gravity off: reach for the window's rail from in front of each part of it.
func _phase_window_rail(_delta: float) -> bool:
	const PLACES := 9
	var rail: Node3D = root.get_node("Main/World/Rails/" + W.window.rail)
	if _d.is_empty():
		_set_gravity(false)
		_d.i = -1
		_d.next_t = 0.3  # The gravity takes a moment to go off.
		_d.waiting = "zero-g"
	if _phase_t < _d.next_t:
		return false
	if _d.i >= 0 and not _d.let_go:
		if not _player.is_gripping() or _player._grip_rail != rail:
			return _fail("couldn't hold %s at %s" % [rail.name, _fmt(_d.at)])
		if absf(_player._grip_point.x - _d.at.x) > 0.15:
			return _fail("held %s at %s, not at %s" % [rail.name, _fmt(_player._grip_point), _fmt(_d.at)])
		Input.action_release("grip")
		_d.let_go = true
		_d.next_t = _phase_t + 0.05
		return false
	if _d.has("slide_t"):
		var hand: Vector3 = _player._grip_point
		if not _player.is_gripping() or _player._grip_rail != rail:
			return _fail("lost %s sliding along it, at %s" % [rail.name, _fmt(hand)])
		_d.waiting = "the slide, from %s to %s" % [_fmt(_d.at), _fmt(hand)]
		if hand.x < _d.at.x + 1.0:
			return false
		print("  held %s at %d places from end to end, and slid 1 m along it in %.1f s" % [rail.name, PLACES, _phase_t - _d.slide_t])
		return true
	_d.i += 1
	_d.let_go = false
	if _d.i == PLACES:
		# From the port end, as far as the desk leaves room for an upright body.
		_d.i = 0
		_d.slide_t = _phase_t
		_d.at = Vector3(-3.5, rail.global_position.y, rail.global_position.z)
		_teleport(Vector3(_d.at.x, 1.1, -13.2), 0.0, 0.0)
		_player.reset_look(0.0, atan2(_d.at.y - _camera.global_position.y, _camera.global_position.z - _d.at.z))
		Input.action_press("grip")
		Input.action_press("move_right")
		_d.let_go = true
		_d.next_t = _phase_t + 0.1
		return false
	_d.at = rail.global_position + rail.axis() * (rail.length - 0.2) * (_d.i / (PLACES - 1.0) - 0.5)
	_d.waiting = "a grip at %s" % _fmt(_d.at)
	_teleport(Vector3(_d.at.x, 1.1, -13.2), 0.0, 0.0)  # Clear of the desk.
	var to: Vector3 = _d.at - _camera.global_position
	_player.reset_look(0.0, atan2(to.y, -to.z))
	Input.action_press("grip")
	_d.next_t = _phase_t + 0.1  # Before the grip pulls the body down to the desk, which nudges it along.
	return false


## A knock once threw a cartridge into a hollow wall, and with gravity back on it fell for ever.
func _phase_outside(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(true)
		for marker: Node3D in root.get_node("Main/World/ItemSpawns").get_children():
			var item: RigidBody3D = root.get_node("Main/Items").get_node_or_null(NodePath(marker.name))
			if item and item.net_state == 0 and not marker.has_meta("socket"):
				_d.item = item
				_d.start = marker.global_position
				break
		if not _d.has("item"):
			return _fail("there's no loose item to throw out")
		_d.item.global_position = Vector3(0, -120, 0)
		_d.item.linear_velocity = Vector3(0, -30, 0)
		return false
	_d.waiting = "%s to be back, it's at %s" % [_d.item.name, _fmt(_d.item.global_position)]
	return _phase_t > 1.0 and _d.item.global_position.distance_to(_d.start) < 1.0


## Gravity off: drift at the window upright, which the rail stops, and lying across it
## over the rail, which gets to the opening. Then throw items through the opening's
## middle and corners. Nothing may get past the wall.
func _phase_window_stop(_delta: float) -> bool:
	const DRIFT_S := 0.8
	const THROW_S := 0.35
	var window: Dictionary = W.window
	if _d.is_empty():
		_set_gravity(false)
		_player.host_set_jetpack(true)
		_d.runs = []
		for x: float in [-3.7, 3.7]:  # Beside the desk, which is in the way of the rest.
			_d.runs.append({"from": Vector3(x, 0.9, -12.7), "lying": false})
		for x: float in [-2.6, 0.0, 2.6]:
			_d.runs.append({"from": Vector3(x, 2.15, -12.9), "lying": true})
		for item_name: String in ["AirTank1", "Cartridge2"]:
			for x: float in [window.x.x + 0.35, 0.0, 1.7, window.x.y - 0.35]:
				for y: float in [1.55, window.y.y - 0.35]:
					for end_on: bool in [false, true]:
						_d.runs.append({"item": item_name, "from": Vector3(x, y, window.z + 0.9), "end_on": end_on})
		_d.i = -1
		_d.next_t = 0.3
		_d.waiting = "zero-g"
		_d.nearest = INF
	if _d.i < 0 and _phase_t < _d.next_t:
		return false
	if _d.i >= 0:
		var run: Dictionary = _d.runs[_d.i]
		var body: Node3D = _d.body
		# The player's middle, not the feet.
		var at: Vector3 = body.global_position if run.has("item") else body.global_transform * Vector3(0, 0.9, 0)
		_d.nearest = minf(_d.nearest, at.z - window.z)
		if at.z < window.z:
			return _fail("%s got through the window at %s" % [run.get("item", "the player"), _fmt(at)])
		if _phase_t < _d.next_t:
			return false
		var most: float = 0.5 if run.has("item") or run.lying else 0.65
		if _d.nearest > most:
			return _fail("%s from %s only got to %.2f m from the window" % [run.get("item", "the player"), _fmt(run.from), _d.nearest])
		if not run.has("item") and _d.nearest < PLAYER_RADIUS - 0.02:
			return _fail("the player got %.2f m from the window, into it" % _d.nearest)
	_d.i += 1
	if _d.i == _d.runs.size():
		_player.host_set_jetpack(false)
		_teleport(Vector3(0.0, 0.05, -9.0), 0.0, 0.0)
		print("  %d drifts and throws all stopped at the opening" % _d.runs.size())
		return true
	var run: Dictionary = _d.runs[_d.i]
	_d.nearest = INF
	_d.waiting = "%s at the window" % run.get("item", "the player")
	if run.has("item"):
		_d.body = root.get_node("Main/Items/" + run.item)
		if not _throw(_d.body, run.from, Vector3.FORWARD, run.end_on):
			return false
		_d.next_t = _phase_t + THROW_S
	else:
		_d.body = _player
		_teleport(run.from, 0.0, 0.0)
		if run.lying:
			# On one side, with the middle of the body at "from".
			_player.global_transform = Transform3D(Basis(Vector3.BACK, PI / 2.0), run.from + Vector3(0.9, 0, 0))
			_prev_eyes = _head.global_position
		if _player.test_move(_player.global_transform, Vector3.ZERO):
			return _fail("the player starts inside something at %s" % _fmt(run.from))
		_player.velocity = Vector3.FORWARD * 3.0
		_d.next_t = _phase_t + DRIFT_S
	return false


## Walk each leg in turn, looking where it leads.
func _phase_walk(_delta: float, config: Dictionary) -> bool:
	var walk: Array = config.walk
	if _d.is_empty():
		_set_gravity(true)
		for top: Array in config.get("tops", []):
			var over := Vector3(top[1].x, config.deck_y + 1.5, top[1].y)
			var hit := _player.get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * 2.0, P.LAYER_WORLD))
			var height: float = hit.position.y - config.deck_y if hit else 0.0
			if absf(height - top[2]) > 0.02:
				return _fail("%s is solid up to %.2f m, expected %.2f" % [top[0], height, top[2]])
		_teleport(Vector3(walk[0].x, config.deck_y + 0.05, walk[0].y), 0.0, 0.0)
		Input.action_press("move_forward")
		_d.next = 1
	var pos := _player.global_position
	var to: Vector2 = walk[_d.next] - Vector2(pos.x, pos.z)
	_d.waiting = "the walk to %s, from %s" % [walk[_d.next], _fmt(pos)]
	if pos.y < config.deck_y - 0.1:
		return _fail("fell through the floor at %s" % _fmt(pos))
	if to.length() < 0.15:
		_d.next += 1
		if _d.next == walk.size():
			Input.action_release("move_forward")
			return true
		return false
	_player.reset_look(atan2(-to.x, -to.y), 0.0)
	return false


## Stand where the config says, on the floor, and look for each port and each reel
## of the hose rack: close enough to use, with nothing solid in the way.
func _phase_engine_reach(_delta: float) -> bool:
	var reach: Dictionary = W.engine_reach
	var view: Node = root.get_node("Main/" + reach.view)
	if not _d.has("targets"):
		if _preset != "" and view.state != view.PRESETS[_preset]:
			return _fail("the engines don't show the %s preset" % _preset)
		_set_gravity(true)
		_d.targets = []
		for i in 4:
			var bay: Node3D = view.bays[i]
			var port: Vector3 = bay.to_global(bay.port)
			var reel: Vector3 = view.rack.to_global(view.rack.reel(i))
			for thing: Array in [["thruster %d's port" % (i + 1), port, reach.get("ports")], ["hose reel %d" % (i + 1), reel, reach.get("rack")]]:
				var stand: Variant = thing[2][i] if thing[2] is Array else thing[2]
				if stand == null:
					stand = _stand_by(thing[1])
					if stand == null:
						return _fail("there's nowhere to stand and reach %s at %s" % [thing[0], _fmt(thing[1])])
				_d.targets.append([thing[0], stand, thing[1]])
		_d.next = 0
		_d.t = -1.0
	var target: Array = _d.targets[_d.next]
	if _d.t < 0.0:
		var way: Vector3 = target[2] - target[1]
		_teleport(target[1], atan2(-way.x, -way.z), 0.0)
		_d.t = _phase_t
		return false
	_d.waiting = "standing at %s" % target[0]
	if _phase_t < _d.t + 0.4 or not _player.is_on_floor():
		return false
	var feet := _player.global_position
	if Vector2(feet.x - target[1].x, feet.z - target[1].z).length() > 0.05 or absf(feet.y - target[1].y) > 0.1:
		return _fail("no room to stand at %s: pushed from %s to %s" % [target[0], _fmt(target[1]), _fmt(feet)])
	if not _in_reach(target[0], target[2]):
		return false
	_d.t = -1.0
	_d.next += 1
	return _d.next == _d.targets.size()


## The nearest place on the engine room's floor where a player fits and sees `at`
## within reach, or null.
func _stand_by(at: Vector3) -> Variant:
	var space := _player.get_world_3d().direct_space_state
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = CapsuleShape3D.new()
	(body.shape as CapsuleShape3D).radius = PLAYER_RADIUS + 0.02
	(body.shape as CapsuleShape3D).height = 1.8
	body.collision_mask = P.LAYER_WORLD
	for out: float in [0.6, 0.8, 1.0, 1.2, 1.4, 1.6]:
		for turn in 16:
			var feet := Vector3(at.x, 0.05, at.z) + Vector3.FORWARD.rotated(Vector3.UP, TAU * turn / 16.0) * out
			if _layout:  # The floor aboard the v2 has several levels.
				feet.y += _layout.floor_at("engine", Vector2(feet.x, feet.z))
			body.transform.origin = feet + Vector3.UP * 0.92
			var eyes := feet + Vector3.UP * (_camera.global_position.y - _player.global_position.y)
			if eyes.distance_to(at) > P.REACH - 0.1 or not space.intersect_shape(body, 1).is_empty():
				continue
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, at, P.LAYER_WORLD))
			if hit.is_empty() or hit.position.distance_to(at) <= 0.2:
				return feet
	return null


## Gravity off: reach for the rail over the pilots from behind each part of it, then
## slide along it.
func _phase_nose_rail(_delta: float) -> bool:
	const PLACES := 5
	var nose: Dictionary = W.nose
	var rail: Node3D = root.get_node("Main/World/Rails/" + nose.rail)
	if _d.is_empty():
		_set_gravity(false)
		_d.i = -1
		_d.next_t = 0.3
		_d.waiting = "zero-g"
	if _phase_t < _d.next_t:
		return false
	if _d.has("slide_t"):
		var hand: Vector3 = _player._grip_point
		if not _player.is_gripping() or _player._grip_rail != rail:
			return _fail("lost %s sliding along it, at %s" % [rail.name, _fmt(hand)])
		_d.waiting = "the slide, from %s to %s" % [_fmt(_d.at), _fmt(hand)]
		if hand.x < _d.at.x + 1.0:
			return false
		print("  held %s at %d places from end to end, and slid 1 m along it" % [rail.name, PLACES])
		return true
	if _d.i >= 0 and not _d.let_go:
		if not _player.is_gripping() or _player._grip_rail != rail:
			return _fail("couldn't hold %s at %s" % [rail.name, _fmt(_d.at)])
		if absf(_player._grip_point.x - _d.at.x) > 0.2:
			return _fail("held %s at %s, not at %s" % [rail.name, _fmt(_player._grip_point), _fmt(_d.at)])
		Input.action_release("grip")
		_d.let_go = true
		_d.next_t = _phase_t + 0.05
		return false
	_d.i += 1
	_d.let_go = false
	var sliding: bool = _d.i == PLACES
	var along: float = -0.5 if sliding else _d.i / (PLACES - 1.0) - 0.5
	_d.at = Vector3((rail.length - 0.3) * along, rail.global_position.y, rail.global_position.z)
	_teleport(Vector3(_d.at.x, nose.from.x, nose.from.y), 0.0, 0.0)
	var to: Vector3 = _d.at - _camera.global_position
	_player.reset_look(0.0, atan2(to.y, -to.z))
	Input.action_press("grip")
	_d.waiting = "a grip at %s" % _fmt(_d.at)
	_d.next_t = _phase_t + 0.1
	if sliding:
		Input.action_press("move_right")
		_d.slide_t = _phase_t
	return false


## Gravity off: throw items at the middle of every pane of the nose from inside, and
## drift into it with the jetpack's body. Nothing may get out past the glass.
func _phase_nose_stop(_delta: float) -> bool:
	const DRIFT_S := 0.8
	const THROW_S := 0.35
	if _d.is_empty():
		_set_gravity(false)
		_player.host_set_jetpack(true)
		_d.runs = []
		var space := _player.get_world_3d().direct_space_state
		var clear := func(shape: Shape3D, at: Vector3) -> bool:
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = shape
			query.collision_mask = P.LAYER_WORLD
			query.transform.origin = at
			return space.intersect_shape(query, 1).is_empty()
		var item_room := SphereShape3D.new()
		item_room.radius = 0.25
		var body := CapsuleShape3D.new()
		body.radius = PLAYER_RADIUS + 0.02
		body.height = 1.82
		var items := 0
		var drifts := 0
		for pane: Array in load("res://scripts/ship/v2/v2_room.gd").nose_panes():
			var corners: PackedVector3Array = pane[0]
			var middle := (corners[0] + corners[1] + corners[2]) / 3.0
			var into: Vector3 = pane[1]
			if clear.call(item_room, middle + into * 0.8):
				_d.runs.append({"item": ["AirTank1", "Cartridge2"][items % 2], "middle": middle, "into": into, "end_on": items % 4 > 1})
				items += 1
			if clear.call(body, middle + into * 1.3):
				_d.runs.append({"middle": middle, "into": into})
				drifts += 1
		if items < 8 or drifts < 3:
			return _fail("only %d throws and %d drifts have room to start" % [items, drifts])
		_d.i = -1
		_d.next_t = 0.3
		_d.waiting = "zero-g"
	if _phase_t < _d.next_t:
		return false
	if _d.i >= 0:
		var run: Dictionary = _d.runs[_d.i]
		var body: Node3D = _d.body
		var at: Vector3 = body.global_position if run.has("item") else body.global_transform * Vector3(0, 0.9, 0)
		var inside: float = (at - run.middle).dot(run.into)
		if inside < 0.0:
			return _fail("%s got through the glass at %s" % [run.get("item", "the player"), _fmt(at)])
	_d.i += 1
	if _d.i == _d.runs.size():
		_player.host_set_jetpack(false)
		_teleport(Vector3(0.0, 3.55, -18.0), 0.0, 0.0)
		print("  %d drifts and throws all stayed inside the glass" % _d.runs.size())
		return true
	var run: Dictionary = _d.runs[_d.i]
	_d.waiting = "%s at the glass" % run.get("item", "the player")
	if run.has("item"):
		_d.body = root.get_node("Main/Items/" + run.item)
		var from: Vector3 = run.middle + run.into * 0.8
		# Taken and let go from the bridge's deck, then set on its way from beside the pane.
		_teleport(Vector3(0.0, 3.55, -18.0), 0.0, 0.0)
		_d.body.global_position = _camera.global_position - _camera.global_basis.z * 0.5
		_d.body.request_pickup()
		if _player.held_item() != _d.body:
			return _fail("the host didn't hand %s to the player" % run.item)
		_d.body.request_release(_player.hand_transform(), Vector3.ZERO)
		var turn := Basis(Quaternion(Vector3.UP, -run.into)) if run.end_on else Basis.IDENTITY
		_d.body.global_transform = Transform3D(turn, from)
		_d.body.linear_velocity = -run.into * P.THROW_MAX_SPEED
		_d.next_t = _phase_t + THROW_S
	else:
		_d.body = _player
		_teleport(run.middle + run.into * 1.3 + Vector3.DOWN * 0.9, 0.0, 0.0)
		_player.velocity = -run.into * 3.0
		_d.next_t = _phase_t + DRIFT_S
	return false


func _is_rail(node: Object) -> bool:
	var script: Script = node.get_script()
	return script != null and script.get_global_name() == &"GripRail"


func _teleport(at: Vector3, yaw: float, pitch: float) -> void:
	_player.global_position = at
	_player.reset_look(yaw, pitch)
	_player.velocity = Vector3.ZERO
	_prev_eyes = _head.global_position


func _set_gravity(on: bool) -> void:
	root.get_node("GameState").request_gravity(on)


func _release_all() -> void:
	for action in ["grip", "push", "use_item", "move_forward", "move_back", "move_left", "move_right",
			"jet_up", "jet_down", "roll_left", "roll_right", "interact", "drop"]:
		Input.action_release(action)


func _fail(message: String) -> bool:
	var name: String = _phases[_phase][0] if _phase >= 0 and _phase < _phases.size() else "setup"
	printerr("FAIL: %s: %s" % [name, message])
	if _player:
		printerr("      player at %s, velocity %s, gripping %s, t=%.2f s into the phase" % [
			_fmt(_player.global_position), _fmt(_player.velocity), _player.is_gripping(), _phase_t])
	_done = true
	quit(1)
	return false


func _fmt(v: Vector3) -> String:
	return "(%.2f, %.2f, %.2f)" % [v.x, v.y, v.z]
