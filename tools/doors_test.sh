#!/usr/bin/env bash
# Headless check of the Jerry-Rig v2's doors and of what the ship draws with them
# (--world=jerry_rig_v2). Its parts run at the same time:
#   view     tools/doors_test_view.gd, with every door shut, every one open and a mix: from
#            over 1000 places all over the ship, everything in sight is drawn, and every lamp
#            is on that shines on it. Shut doors leave no gap, and have a sign on both sides.
#   session  tools/doors_test_session.gd, once with gravity on and once off: going past each door
#            on the way through the ship leaves it closed, and E opens it, from both sides, also with
#            a tank in hand, while holding a rail and while towing a crewmate. It waits for
#            whoever opened it from as far away as E reaches, and closes behind them, on every
#            peer. With nobody near, every door closes by itself. No door closes on a player, a tank, a
#            hose or the hook's line in it, and closed ones stop a player and a thrown tank. A
#            hand on a door that opens doesn't stay in the air. A late joiner has the same doors
#            open from the start.
#
# Pass --latency=MS to run the sessions with simulated delay. Uses PORT and PORT + 1.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export PORT="${PORT:-24890}"
LOG_DIR="$(mktemp -d)"
WATCHDOG_S=240
DEADLINE=$((SECONDS + WATCHDOG_S))
EXTRA_ARGS=("$@")
NAMES=()
PIDS=()
fail() {
	kill "${PIDS[@]}" 2>/dev/null || true
	grep -hE "^(FAIL|  FAILED)" "$LOG_DIR"/*.log || true
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
start() {  # start NAME ARGS...: Godot with those, in the background
	"$GODOT" --headless --path . "${@:2}" >"$LOG_DIR/$1.log" 2>&1 &
	NAMES+=("$1")
	PIDS+=($!)
}
run() {  # run GRAVITY ROLE: one peer of that session
	local port="$PORT"
	[ "$1" = on ] || port=$((PORT + 1))
	GRAVITY="$1" ROLE="$2" PORT="$port" start "$1-$2" -s res://tools/doors_test_session.gd -- --world=jerry_rig_v2 --settings= --save= ${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"}
}
wait_for() {  # wait_for GRAVITY PATTERN: until a line of that session's host matches
	local i=0
	[ "$1" = on ] || i=1
	until grep -qE "$2" "$LOG_DIR/$1-host.log"; do
		kill -0 "${PIDS[$i]}" 2>/dev/null || fail "the host ended before: $2"
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "the host didn't get to this: $2"
		sleep 0.2
	done
}
# wait_all: until everything started so far has ended. One that fails ends the test at once.
wait_all() {
	local left=1 i
	while [ "$left" -gt 0 ]; do
		sleep 0.2
		left=0
		for i in "${!NAMES[@]}"; do
			[ -n "${NAMES[$i]}" ] || continue
			if kill -0 "${PIDS[$i]}" 2>/dev/null; then
				left=$((left + 1))
				continue
			fi
			wait "${PIDS[$i]}" || fail "${NAMES[$i]} failed"
			grep -q "^PASS" "$LOG_DIR/${NAMES[$i]}.log" || fail "${NAMES[$i]} didn't finish"
			NAMES[$i]=""
		done
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "still running after $WATCHDOG_S s: ${NAMES[*]}"
	done
}

# The pictures of the ship take no time from the sessions.
for doors in shut open 7; do
	DOORS="$doors" start "view-$doors" -s res://tools/doors_test_view.gd
done
wait_all
NAMES=()
PIDS=()
run on host
run off host
wait_for off "^CHECK start the client"
run off client
wait_for on "^CHECK start the client"
run on client
wait_for on "^CHECK start the late joiner"
run on late
wait_all
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
grep -hE "^  [^ ]" "$LOG_DIR"/view-*.log || true
grep -h "^PASS" "$LOG_DIR"/view-*.log
echo "PASS: the doors open and close for a host, a client and a late joiner, with gravity on and off, and never on anyone or anything"
rm -rf "$LOG_DIR"
