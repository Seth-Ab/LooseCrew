#!/usr/bin/env bash
# Headless check of what items look like, in one process, without a session. Every item in
# ITEM_SCENES (scripts/main.gd) builds; its looks stay within 3 cm of its collision shape and
# fill it to within 3 cm, but for the parts named in tools/items_test.gd (valves, handles, ports); its
# band is in sight from every side round it; and none of its paint is the orange or yellow that means a
# way through or something to hold. The looks of a tank are there before its parts are
# collected for smooth drawing. Only the air tank is in air blue, with a gauge whose needle
# follows its air. The same checks catch a bad item of each kind, and the preview shows every
# item in each of its states.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
LOG="$(mktemp)"
fail() { echo "FAIL: $1 (log in $LOG)"; exit 1; }

STATUS=0
"$GODOT" --headless --path . -s res://tools/items_test.gd >"$LOG" 2>&1 || STATUS=$?
grep -E "^(PASS|FAIL|  )" "$LOG" || true
if grep -E "SCRIPT ERROR|ERROR:" "$LOG"; then
	fail "errors in the log"
fi
[ "$STATUS" -eq 0 ] || fail "items_test.gd exited with status $STATUS"
grep -q "^PASS" "$LOG" || fail "items_test.gd didn't finish"
rm -f "$LOG"
