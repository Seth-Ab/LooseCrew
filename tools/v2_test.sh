#!/usr/bin/env bash
# Headless check of the Jerry-Rig v2's gray box (--world=jerry_rig_v2): the ship in
# scenes/ship/jerry_rig_v2.tscn, with a scene per room in scenes/ship/v2/, built from
# docs/design/jerry-rig-v2/layout.py's numbers. Its parts run at the same time:
#   rooms    tools/v2_test_rooms.gd: every room scene loads and is in the ship once; every
#            doorway, wall, floor and ceiling is where the layout has it, by measuring the
#            built ship; players fit through every doorway; the railings hold; the six start
#            points are clear; items start clear of everything.
#   gaps     the same script's look from all over every room for a gap to the outside.
#   overlaps tools/v2_test_overlaps.gd: no visible coplanar triangle overlaps (>1 cm^2
#            within 2 mm) in any doorway across shut, half-open and open door states, or
#            anywhere in any finished room.
#   main, crew, ways
#            tools/v2_test_walk.gd: the host's player walks through every doorway of each
#            deck and back, round both loops both ways, up and down the three ladders, and
#            across the cargo lift's place, and never leaves the ship.
#   session  tools/v2_test_session.gd: a client shuts off a thruster, takes a tank and turns
#            gravity off, and a late joiner sees it. In the end all three have the same ship,
#            and the same items in the same places.
#
# Pass --latency=MS to run the session with simulated delay (the rest has only a host). Uses
# PORT to PORT + 3.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24880}"
LOG_DIR="$(mktemp -d)"
WATCHDOG_S=360  # For all of it, with other suites running beside it.
WORLD=--world=jerry_rig_v2
EXTRA_ARGS=("$@")
PIDS=()
fail() {
	kill "${PIDS[@]}" 2>/dev/null || true
	grep -hE "^(FAIL|  FAILED)" "$LOG_DIR"/*.log || true
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
DEADLINE=$((SECONDS + WATCHDOG_S))
# wait_all NAME...: until every instance started since the last one has ended, in the order
# they were started. One that fails ends the test at once, or the others wait for it.
wait_all() {
	local names=("$@") left=$# i
	while [ "$left" -gt 0 ]; do
		sleep 0.2
		left=0
		for i in "${!names[@]}"; do
			[ -n "${names[$i]}" ] || continue
			if kill -0 "${PIDS[$i]}" 2>/dev/null; then
				left=$((left + 1))
				continue
			fi
			wait "${PIDS[$i]}" || fail "${names[$i]} failed"
			grep -q "^PASS" "$LOG_DIR/${names[$i]}.log" || fail "${names[$i]} didn't finish"
			names[$i]=""
		done
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "still running after $WATCHDOG_S s: ${names[*]}"
	done
	PIDS=()
}

# At most three at once. The walks need no real time, so they run as fast as they can.
"$GODOT" --headless --path . -s res://tools/v2_test_rooms.gd -- --no-dressing >"$LOG_DIR/rooms.log" 2>&1 &
PIDS+=($!)
"$GODOT" --headless --path . -s res://tools/v2_test_rooms.gd -- --gaps >"$LOG_DIR/gaps.log" 2>&1 &
PIDS+=($!)
PART=ways PORT="$PORT" "$GODOT" --headless --fixed-fps 60 --path . -s res://tools/v2_test_walk.gd -- "$WORLD" >"$LOG_DIR/ways.log" 2>&1 &
PIDS+=($!)
wait_all rooms gaps ways
n=1
for part in main crew; do
	PART="$part" PORT=$((PORT + n)) "$GODOT" --headless --fixed-fps 60 --path . -s res://tools/v2_test_walk.gd -- "$WORLD" >"$LOG_DIR/$part.log" 2>&1 &
	PIDS+=($!)
	n=$((n + 1))
done
"$GODOT" --headless --path . -s res://tools/v2_test_overlaps.gd -- --no-rooms >"$LOG_DIR/overlaps_doors.log" 2>&1 &
PIDS+=($!)
wait_all main crew overlaps_doors
for part in 0 1 2; do
	"$GODOT" --headless --path . -s res://tools/v2_test_overlaps.gd -- "--part=$part/3" >"$LOG_DIR/overlaps_$part.log" 2>&1 &
	PIDS+=($!)
done
wait_all overlaps_0 overlaps_1 overlaps_2
for part in 0 1 2; do
	"$GODOT" --headless --path . -s res://tools/v2_test_rooms.gd -- "--dressing=$part/3" >"$LOG_DIR/dressing_$part.log" 2>&1 &
	PIDS+=($!)
done
wait_all dressing_0 dressing_1 dressing_2

run() {  # run ROLE: one peer of the session
	ROLE="$1" PORT=$((PORT + 3)) "$GODOT" --headless --path . -s res://tools/v2_test_session.gd -- "$WORLD" \
		${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$1.log" 2>&1 &
	PIDS+=($!)
}
wait_for() {  # wait_for PATTERN: until a line of the host's log matches
	until grep -qE "$1" "$LOG_DIR/host.log"; do
		kill -0 "${PIDS[0]}" 2>/dev/null || fail "the host ended before: $1"
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "the host didn't get to this: $1"
		sleep 0.2
	done
}
run host
wait_for "^\[net\] hosting"
run client
wait_for "^CHECK start the late joiner"
run late
wait_all host client late
[ "$(grep -h "^SHIP" "$LOG_DIR"/{host,client,late}.log | tr -d '\r' | sort -u | wc -l)" -eq 1 ] || fail "not everyone has the same ship"
for name in client late; do
	awk '/^ITEM/ { gsub(/\r/, "") }
		/^ITEM/ && NR == FNR { x[$2] = $3; y[$2] = $4; z[$2] = $5; n++; next }
		/^ITEM/ { m++; if (!($2 in x) || ($3 - x[$2]) ^ 2 + ($4 - y[$2]) ^ 2 + ($5 - z[$2]) ^ 2 > 0.0025) { print "  FAILED: " $0; bad = 1 } }
		END { exit bad || n < 5 || m != n }' "$LOG_DIR/host.log" "$LOG_DIR/$name.log" || fail "the $name has other items than the host, or elsewhere"
done
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
grep -hE "^  [^ ]" "$LOG_DIR"/{rooms,gaps,overlaps_doors,overlaps_0,overlaps_1,overlaps_2,main,crew,ways}.log || true
grep -h "^PASS" "$LOG_DIR"/{rooms,gaps,overlaps_doors,overlaps_0,overlaps_1,overlaps_2,main,crew,ways}.log
echo "PASS: host, client and late joiner have the same ship and the same items in the same places,"
echo "      with a thruster shut off, a tank carried and gravity off and on in between"
rm -rf "$LOG_DIR"
