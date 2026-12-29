#!/usr/bin/env bash
# Headless movement regression test. Hosts a session and drives the host's
# player with scripted input (tools/movement_test.gd): ladder climb and mantle
# with gravity on (smooth in every tick and drawn frame, with an item in hand, and
# with gravity going off or a blackout partway), no push off a ladder with gravity on (nor from a charge
# started in zero-g), a zero-g floor grip that must hold still under each
# movement key and not store up speed, a tapped push at the lowest speed, a full
# charged push up the shaft with a catch at the top, a thruster pulse with
# its cooldown, the view, the grip marker and a drifting item drawn moving evenly
# in every frame at 60, 120 and 144 fps, and a slide along a rail across the view with D and then A
# (gravity on and off). With a jetpack, it thrusts along each of the body's
# six axes (turned and rolled), checks the top speed and the slowdown, rolls
# 90° with Q and thrusts along the rolled body, picks up a targeted item with
# E without rolling, rolls with E when nothing is targeted, drops with G (not
# Q), and eases back upright on a grip and when gravity comes on. Without a
# jetpack, WASD, Ctrl and Q do nothing while drifting and Space still pulses.
# Then it fires the grappling hook at a wall and reels
# in (letting go mid-reel must keep the velocity), and checks that a shot at
# nothing within range misses and that the hook does nothing with gravity on. Aboard the Jerry-Rig it also walks through every doorway off the
# halls and back, after checking that its exterior hull reaches into no room
# and that rays from around the bridge ladder find no gap in the hull. It climbs
# the bridge ladder to the crew deck and back down with gravity on, and pulls and
# pushes through there and back in zero-g. It walks and drifts into the ladder from
# both sides, and throws a tank and a cartridge at it: none may get through or stuck.
# With every upgrade fitted, the cargo winch's hook and cable get the same.
# On the observation deck it walks into the railing, checks the headroom below,
# and in zero-g goes over the railing both ways, and into the electrical room and out.
# It walks from the crew hall round the hatch to the lounge and back.
# On the bridge it walks from one wing of the pilot's desk to the other, behind the
# seats, and in zero-g drifts to each wing's rail and holds it.
# At the bridge window it holds the rail all along, slides on it, and in zero-g a player
# and thrown items stop at the opening.
# It walks past the gravity stabilizer to the starboard wall, and its controls must
# be in reach.
# Standing on the engine room floor, every thruster port and hose reel must be in
# reach. The player must stay in the room and never pass through a wall.
# It runs once in the M1 test room (12 m shaft) and once aboard the Jerry-Rig
# (the shaft from the main deck up through the hatch to the crew deck), and then
# runs the engine room and exterior phases again with every thruster and fuel cell
# fitted (--engine-preset=fitted). Last, it runs every phase aboard the Jerry-Rig with
# every upgrade fitted (--upgrades=all).
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export PORT="${PORT:-24612}"
LOG_DIR="$(mktemp -d)"

fail() { echo "FAIL: $1 (logs in $LOG_DIR)"; exit 1; }

for run in test_room jerry_rig jerry_rig:fitted jerry_rig:upgrades; do
	world="${run%%:*}"
	PRESET=()
	NAME="$world"
	if [ "$run" = jerry_rig:upgrades ]; then
		PRESET=(--upgrades=all)
		NAME="$world, all upgrades"
	elif [ "$run" != "$world" ]; then
		PRESET=(--engine-preset="${run#*:}")
		NAME="$world, ${run#*:} engines"
	fi
	LOG="$LOG_DIR/movement-${run/:/-}.log"
	STATUS=0
	"$GODOT" --headless --path . -s res://tools/movement_test.gd -- --world="$world" ${PRESET[@]+"${PRESET[@]}"} >"$LOG" 2>&1 || STATUS=$?
	grep -E "^(WORLD|PHASE|PASS|FAIL|  )" "$LOG" || true
	if grep -E "SCRIPT ERROR|ERROR:" "$LOG"; then
		fail "errors in the $NAME log"
	fi
	[ "$STATUS" -eq 0 ] || fail "movement test in $NAME exited with status $STATUS"
	grep -q "^PASS: all .* movement phases ($NAME)" "$LOG" || fail "movement test in $NAME didn't finish"
done
rm -rf "$LOG_DIR"
