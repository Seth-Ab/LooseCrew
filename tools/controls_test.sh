#!/usr/bin/env bash
# Headless check of the controls players work by hand (HandControl), on the test room's
# panel: a button, a switch, a key, a dial and a number wheel. tools/controls_test.gd
# plays every part:
#   host   checks what the clients did, raises an alarm, and turns the wheel itself.
#   one    works every control with gravity on, then in zero-g while gripping. Each
#          must follow its hand in the same frame, with the view still, and end on the
#          host's value. Holds the dial for the late joiner to see. Loses it to a locked
#          input, moving away, a blackout and an alarm. Then this script kills it
#          with the dial in its hand.
#   two    takes hold of the dial at the same moment as one: exactly one of them gets
#          it. Is refused while one holds it, and turns the wheel meanwhile. Turns the
#          dial once one is gone.
#   late   joins while one holds the dial.
# In the end the host, two and late must have the same values.
#
# Pass --latency=MS to run it with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export PORT="${PORT:-24720}"
LOG_DIR="$(mktemp -d)"
WATCHDOG_S=150
EXTRA_ARGS=("$@")
PIDS=()
fail() {
	kill "${PIDS[@]}" 2>/dev/null || true
	grep -HE "^(FAIL|  FAILED)" "$LOG_DIR"/*.log || true
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
run() {  # run ROLE: one headless instance logging to ROLE.log
	: >"$LOG_DIR/$1.log"
	ROLE="$1" "$GODOT" --headless --path . -s res://tools/controls_test.gd -- --world=test_room \
		${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$1.log" 2>&1 &
	PIDS+=($!)
}
DEADLINE=$((SECONDS + WATCHDOG_S))
wait_for() {  # wait_for PATTERN: until a line of the host's log matches
	until grep -qE "$1" "$LOG_DIR/host.log"; do
		kill -0 "${PIDS[0]}" 2>/dev/null || fail "the host ended before: $1"
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "the host didn't get to this: $1"
		sleep 0.2
	done
}
run host
wait_for "^\[net\] hosting"
run one
wait_for "^\[main\] spawned player [0-9]{2,}"
run two
wait_for "^CHECK start the late joiner"
run late
wait_for "^CHECK stop client one"
kill -9 "${PIDS[1]}" 2>/dev/null || fail "client one had gone already"
wait "${PIDS[1]}" 2>/dev/null || true
for i in 0 2 3; do
	while kill -0 "${PIDS[$i]}" 2>/dev/null; do
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "an instance was still running after $WATCHDOG_S s"
		sleep 0.5
	done
	wait "${PIDS[$i]}" || fail "instance $i (host, one, two, late) failed"
done
if grep -hE "^(FAIL|  FAILED)" "$LOG_DIR"/*.log; then
	fail "failed checks"
fi
for role in host two late; do
	grep -q "^PASS" "$LOG_DIR/$role.log" || fail "$role didn't finish"
	[ "$(grep "^FINAL" "$LOG_DIR/$role.log" | tr -d '\r')" = "FINAL [4, 0, 0, 4, 1]" ] || fail "$role ended with other values"
done
[ "$(cat "$LOG_DIR"/one.log "$LOG_DIR"/two.log | grep -cE "^CHECK race won")" -eq 1 ] || fail "the race for the dial didn't have one winner"
[ "$(cat "$LOG_DIR"/one.log "$LOG_DIR"/two.log | grep -cE "^CHECK race lost")" -eq 1 ] || fail "the race for the dial didn't have one loser"
[ "$(grep -c "^CHECK ended by" "$LOG_DIR/one.log")" -eq 4 ] || fail "not all four ways ended the hold"
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
echo "PASS: a button, a switch, a key, a dial and a number wheel work with gravity on and off, follow"
echo "      the hand at once and end on the same value on the host, a client and a late joiner; one"
echo "      player holds a dial at a time, and lets go when they leave"
rm -rf "$LOG_DIR"
