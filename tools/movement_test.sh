#!/usr/bin/env bash
# Headless movement regression test. Hosts a session and drives the host's
# player with scripted input (tools/movement_test.gd): ladder climb and mantle
# with gravity on, a zero-g floor grip that must not store up speed, a full
# charged push up the shaft with a catch at the top, and a thruster pulse with
# its cooldown. The player must stay in the room and never pass through a wall.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export PORT="${PORT:-24612}"
LOG_DIR="$(mktemp -d)"
LOG="$LOG_DIR/movement.log"

fail() { echo "FAIL: $1 (log in $LOG)"; exit 1; }

STATUS=0
"$GODOT" --headless --path . -s res://tools/movement_test.gd >"$LOG" 2>&1 || STATUS=$?

grep -E "^(PHASE|PASS|FAIL|  )" "$LOG" || true
if grep -E "SCRIPT ERROR|ERROR:" "$LOG"; then
	fail "errors in log"
fi
[ "$STATUS" -eq 0 ] || fail "movement test exited with status $STATUS"
grep -q "^PASS: all .* movement phases" "$LOG" || fail "movement test didn't finish"
rm -rf "$LOG_DIR"
