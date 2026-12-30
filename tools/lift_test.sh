#!/usr/bin/env bash
# Headless check of the Jerry-Rig v2's cargo lift (tools/lift_test.gd): the host and a client
# ride down and up with a loose crate and a held tank, a second client joins while it moves,
# something in its way turns it back and then stops it, it won't move on the way, the ship
# won't leave while it's down or anyone is below, and a blackout and leaving down there are
# survived. Pass --latency=MS for simulated delay. Uses PORT.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24920}"
LOG_DIR="$(mktemp -d)"
WATCHDOG_S=240
EXTRA_ARGS=("$@")
PIDS=()
fail() {
	kill "${PIDS[@]}" 2>/dev/null || true
	grep -hE "^(FAIL|  FAILED)" "$LOG_DIR"/*.log || true
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
DEADLINE=$((SECONDS + WATCHDOG_S))
run() {  # run ROLE
	ROLE="$1" GO="$LOG_DIR/go" PORT="$PORT" "$GODOT" --headless --path . -s res://tools/lift_test.gd -- --world=jerry_rig_v2 \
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
run late
wait_for "^CHECK start the late joiner"
touch "$LOG_DIR/go"
names=(host client late)
for i in 0 1 2; do
	while kill -0 "${PIDS[$i]}" 2>/dev/null; do
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "${names[$i]} is still running"
		sleep 0.2
	done
done
for i in 0 1 2; do
	wait "${PIDS[$i]}" || fail "${names[$i]} failed"
	grep -q "^PASS" "$LOG_DIR/${names[$i]}.log" || fail "${names[$i]} didn't finish"
done
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
grep -h " over the platform" "$LOG_DIR"/*.log || true
echo "PASS: the cargo lift carried them down and up, turned back, stopped and waited as it should"
rm -rf "$LOG_DIR"
