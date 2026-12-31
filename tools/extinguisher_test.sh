#!/usr/bin/env bash
# Headless check of the fire extinguisher aboard the Jerry-Rig v2 (tools/extinguisher_test.gd):
# a client takes it off its bracket and sprays with gravity on, adrift, holding on and held by
# the host, a second client joins while it sprays, and it stops when it's let go of, handed
# over, empty or put back, in a menu, in a blackout and when its holder leaves. Its bracket
# fills it up. Every peer sees the same charge, spray and places. Pass --latency=MS for
# simulated delay. Uses PORT.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24960}"
LOG_DIR="$(mktemp -d)"
WATCHDOG_S=150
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
	ROLE="$1" GO="$LOG_DIR/go" PORT="$PORT" "$GODOT" --headless --path . -s res://tools/extinguisher_test.gd -- --world=jerry_rig_v2 \
		${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$1.log" 2>&1 &
	PIDS+=($!)
}
stuck() {  # One that gave up leaves the others waiting for it.
	grep -hE "^  FAILED: [a-z]+: waited for" "$LOG_DIR"/*.log >/dev/null
}
wait_for() {  # wait_for PATTERN FILE: until a line of that log matches
	until grep -qE "$1" "$LOG_DIR/$2.log"; do
		kill -0 "${PIDS[0]}" 2>/dev/null || fail "the host ended before: $1"
		! stuck || fail "somebody gave up before: $1"
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "didn't get to this: $1"
		sleep 0.1
	done
}
run host
wait_for "^\[net\] hosting" host
run client
run late
wait_for "^CHECK start the late joiner" host
touch "$LOG_DIR/go"
names=(host client late)
for i in 0 1 2; do
	while kill -0 "${PIDS[$i]}" 2>/dev/null; do
		! stuck || fail "somebody gave up"
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "${names[$i]} is still running"
		sleep 0.2
	done
done
for i in 0 1 2; do
	wait "${PIDS[$i]}" || fail "${names[$i]} failed"
	grep -q "^PASS" "$LOG_DIR/${names[$i]}.log" || fail "${names[$i]} didn't finish"
done
grep -q "^\[extinguisher\] FireExtinguisher1 sprays (on join)" "$LOG_DIR/late.log" || fail "the late joiner wasn't told of the spray when it joined"
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
grep -h "^  NOTE" "$LOG_DIR"/*.log || true
echo "PASS: the fire extinguisher sprays, pushes, runs out, fills up and stops as it should, the same on every peer"
rm -rf "$LOG_DIR"
