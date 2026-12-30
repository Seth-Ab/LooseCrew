#!/usr/bin/env bash
# Headless check of a ship's rooms and the ship kit (scripts/ship/ship_kit.gd), in one
# process, without a session. It checks the Jerry-Rig v2, or with --world=jerry_rig today's.
#
# Aboard the Jerry-Rig v2: the console's text fits its screen above the desk, in every state;
# the lever, the clip and the desk hide none of the screen or the glass nose; the window is
# one flat picture whose stars follow the speed; the star maps hide nothing on the desk; the
# contract terminal is clear of the doorways and the way to it; the engines and the
# stabilizer show every state; the gun rooms mirror each other and the cabins are alike.
# Its rooms, doorways, rails, dressing, alarm light, crane and hull are tools/v2_test.sh's
# (tools/v2_test_rooms.gd).
#
# Aboard the Jerry-Rig (scenes/ship/rooms/):
# every room scene loads and is in the ship once, at its origin; every kit piece
# builds facing the right way, with one surface per material and collision only
# on furniture; the bridge console's text fits its screen above the desk, with no line
# over another or under 7 cm, with up to two failures, with rocks coming,
# and with a trip to every place, with the middle window pane visible over it and
# every spawn point clear; the window shows one flat picture across its five panes, with
# the planet out of it on a trip and none of the hull in front of it; the lever on the desk, forward and back, hides none of the
# screen, the docket or the window, and is in reach from between the seats; the
# desk's wings hide none of the middle pane, the screen or the docket, crowd no spawn
# point, rail, doorway, the gravity switch or the contract terminal, and leave room to
# stand at them and hold their rails; the
# dressing of both halls is out of their doorways and the hatch, and off their
# rails; the cargo ladder can be gripped all the way up; the spares land on their
# shelf, in sight of the door and with a clear walk to them; the artillery
# rooms mirror each other and their gun rings' caps come off; the three crew
# rooms are alike, with their way in and middle clear; the bays, the tank,
# the hoses and the stern nozzles agree in every state; the gravity stabilizer
# shows each kind of trouble; every upgrade's model takes its empty mount's place and
# gives it back, colliding only while it shows, and covers no rail or spawn point;
# and no other script repeats a color from the ship's
# palette. Every room has a warm light, which dims in an alarm and comes back, and
# a red one. The hull's plates are one mesh that stays outside, without collision.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
LOG="$(mktemp)"
fail() { echo "FAIL: $1 (log in $LOG)"; exit 1; }

WORLD=jerry_rig_v2
for arg in "$@"; do
	case "$arg" in
		--world=jerry_rig|--world=jerry_rig_v2) WORLD="${arg#*=}" ;;
		--latency=*) ;;  # There's no session.
		*) echo "FAIL: unknown argument '$arg'"; exit 2 ;;
	esac
done
STATUS=0
"$GODOT" --headless --path . -s res://tools/rooms_test.gd -- --world="$WORLD" >"$LOG" 2>&1 || STATUS=$?
grep -E "^(PASS|FAIL|  )" "$LOG" || true
if grep -E "SCRIPT ERROR|ERROR:" "$LOG"; then
	fail "errors in the log"
fi
[ "$STATUS" -eq 0 ] || fail "rooms_test.gd exited with status $STATUS"
grep -q "^PASS" "$LOG" || fail "rooms_test.gd didn't finish"
rm -f "$LOG"
