#!/usr/bin/env bash
# Headless check of the room items (assets/cosmetics/, see docs/ROOM_ITEMS.md).
# In one process, without a session: every CosmeticDef has all its fields, a known
# surface and pool, a file named after its id and an id of its own; its model
# builds, fits inside its size, draws every state without an error, and collides
# only if it's furniture; the pilot mug floats near its spot without gravity and
# settles back on it exactly, then stays still; the same checks catch a bad item
# of each kind; every contract pays from a known pool; and the preview scene shows
# every item and its keys change the state.
# The clamp lamp is lit only when it's on with no alarm, and has one small light.
# The ship model uses nothing that draws the real ship, has no light and none of the
# colors that carry a meaning, and looks the same in every state.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
LOG="$(mktemp)"
fail() { echo "FAIL: $1 (log in $LOG)"; exit 1; }

STATUS=0
"$GODOT" --headless --path . -s res://tools/cosmetics_test.gd >"$LOG" 2>&1 || STATUS=$?
grep -E "^(PASS|FAIL|  )" "$LOG" || true
if grep -E "SCRIPT ERROR|ERROR:" "$LOG"; then
	fail "errors in the log"
fi
[ "$STATUS" -eq 0 ] || fail "cosmetics_test.gd exited with status $STATUS"
grep -q "^PASS" "$LOG" || fail "cosmetics_test.gd didn't finish"
rm -f "$LOG"
