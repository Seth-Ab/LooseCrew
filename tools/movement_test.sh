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
# Aboard the Jerry-Rig v2 it does the same at the fore ladder, whose wall goes on above it, so
# the player turns to the side at the top. The routes there: every doorway and railing on foot,
# all three ladders up and down with the hook in hand, with gravity on, off partway and off,
# hand over hand round both loops both ways, and flying from the bridge to the engine room and
# back by either side of either deck and across the hold, with a rail in reach at every stop.
# The hook crosses the hold in one go, a pulse from anywhere in it gets to a rail, and both
# rings lead all the way round the gas column.
# Aboard it too: the engines' ports and reels and the stabilizer's controls are in reach, the
# desk's rails catch whoever drifts to them, the rail over the pilots holds all along, and
# players and thrown items stay inside every pane of the glass nose. Its hull is checked by
# tools/v2_test.sh.
# It has six parts, each on a port of its own (PORT to PORT + 5), at most four at once:
#   test_room  every phase in the M1 test room (12 m shaft)
#   jerry_rig  every phase aboard the Jerry-Rig (the shaft from the main deck up through
#              the hatch to the crew deck)
#   fitted     the engine room and exterior phases again, with every thruster and fuel
#              cell fitted (--engine-preset=fitted)
#   upgrades   every phase aboard the Jerry-Rig again, with every upgrade fitted
#              (--upgrades=all)
#   v2         every phase aboard the Jerry-Rig v2 (--world=jerry_rig_v2)
#   v2_routes  the ways round the Jerry-Rig v2 (ROUTES=1). They need no real time, so they
#              run as fast as they can (--fixed-fps)
# Name the parts to run, for example tools/movement_test.sh fitted upgrades. With none, it
# runs all six.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
FIRST_PORT="${PORT:-24612}"
ALL_PARTS=(test_room jerry_rig fitted upgrades v2 v2_routes)
SLOWEST_FIRST=(upgrades jerry_rig v2 test_room fitted v2_routes)
AT_ONCE=4
[ $# -gt 0 ] || set -- "${ALL_PARTS[@]}"
for part in "$@"; do
	case " ${ALL_PARTS[*]} " in
		*" $part "*) ;;
		*) echo "FAIL: there's no part '$part', only: ${ALL_PARTS[*]}"; exit 2 ;;
	esac
done
LOG_DIR="$(mktemp -d)"

run() {  # run PART PORT: that part in one headless instance, then what came of it
	local part="$1" world=jerry_rig name="jerry_rig" log="$LOG_DIR/movement-$1.log" status=0 args=() engine=() routes=0
	fail() { echo "FAIL: $1 (logs in $LOG_DIR)"; exit 1; }
	case "$part" in
		test_room) world=test_room; name="test_room" ;;
		fitted) args=(--engine-preset=fitted); name="jerry_rig, fitted engines" ;;
		upgrades) args=(--upgrades=all); name="jerry_rig, all upgrades" ;;
		v2) world=jerry_rig_v2; name="jerry_rig_v2" ;;
		v2_routes) world=jerry_rig_v2; name="jerry_rig_v2, routes"; routes=1; engine=(--fixed-fps 60) ;;
	esac
	ROUTES="$routes" PORT="$2" "$GODOT" --headless ${engine[@]+"${engine[@]}"} --path . -s res://tools/movement_test.gd -- --world="$world" ${args[@]+"${args[@]}"} >"$log" 2>&1 || status=$?
	grep -E "^(WORLD|PHASE|PASS|FAIL|  )" "$log" || true
	if grep -E "SCRIPT ERROR|ERROR:" "$log"; then
		fail "errors in the $name log"
	fi
	[ "$status" -eq 0 ] || fail "movement test in $name exited with status $status"
	grep -q "^PASS: all .* movement phases ($name)" "$log" || fail "movement test in $name didn't finish"
}
running() {  # how many parts are still running
	local pid n=0
	for pid in ${PIDS[@]+"${PIDS[@]}"}; do
		if kill -0 "$pid" 2>/dev/null; then n=$((n + 1)); fi
	done
	echo "$n"
}
PIDS=()
STARTED=()
for part in "${SLOWEST_FIRST[@]}"; do
	case " $* " in *" $part "*) ;; *) continue ;; esac
	while [ "$(running)" -ge "$AT_ONCE" ]; do sleep 0.2; done
	for i in "${!ALL_PARTS[@]}"; do
		if [ "${ALL_PARTS[$i]}" = "$part" ]; then
			( run "$part" "$((FIRST_PORT + i))" ) >"$LOG_DIR/$part.out" 2>&1 &
			PIDS+=($!)
			STARTED+=("$part")
		fi
	done
done
FAILED=0
for i in "${!PIDS[@]}"; do  # Each has said why it failed.
	wait "${PIDS[$i]}" || FAILED=1
	cat "$LOG_DIR/${STARTED[$i]}.out"
done
[ "$FAILED" -eq 0 ] || exit 1
rm -rf "$LOG_DIR"
