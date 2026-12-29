#!/usr/bin/env bash
# Headless check of how a crewmate's climb from a ladder onto a deck looks: a client
# bot does it three times in the test room, and the host (tools/mantle_test.gd) must
# see it move there with no jump, its hand on the ladder first and off it at the end.
# tools/movement_test.sh checks the climb itself.
# The host runs with --no-throttle: on a busy computer ENet otherwise drops position updates
# for up to a third of a second, and the climber then does jump, with nothing wrong with the
# climb.
# Pass --latency=MS to run it with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24641}"
LOG_DIR="$(mktemp -d)"
fail() { echo "FAIL: $1 (logs in $LOG_DIR)"; exit 1; }

"$GODOT" --headless --path . -s res://tools/mantle_test.gd -- --host --port="$PORT" --world=test_room --no-throttle "$@" \
	>"$LOG_DIR/host.log" 2>&1 &
HOST_PID=$!
sleep 1
"$GODOT" --headless --path . -- --join=127.0.0.1 --port="$PORT" --world=test_room --bot-mantle --quit-on-end "$@" \
	>"$LOG_DIR/client.log" 2>&1 &
CLIENT_PID=$!
STATUS=0
wait "$HOST_PID" || STATUS=$?
wait "$CLIENT_PID" || true

grep -E "^(PASS|FAIL|  climb)" "$LOG_DIR/host.log" || true
[ "$STATUS" -eq 0 ] || fail "mantle_test.gd exited with status $STATUS"
grep -q "^PASS" "$LOG_DIR/host.log" || fail "mantle_test.gd didn't finish"
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR/host.log" "$LOG_DIR/client.log"; then
	fail "errors in logs"
fi
rm -rf "$LOG_DIR"
