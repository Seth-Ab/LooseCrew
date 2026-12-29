#!/usr/bin/env bash
# Headless check of the new ship's kit of parts (scripts/ship/worn_kit.gd), without a
# session. Every part has the size it was asked for, faces the right way and fits in three
# surfaces; only beams, railings and deep ribs collide; orange is only on doorways and
# yellow only on rails; plates keep to their wall and leave its opening free with a dozen
# seeds; the sides and ribs of a hall fit it, in the concept picture's size and the
# ship's; the preview shows every part; no other script or shader repeats a color of its
# palette; and the same seed makes the same parts, twice in one start and in two starts,
# which run at the same time.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
LOGS=("$(mktemp)" "$(mktemp)")
fail() { echo "FAIL: $1 (logs in ${LOGS[*]})"; exit 1; }

PIDS=()
for log in "${LOGS[@]}"; do
	"$GODOT" --headless --path . -s res://tools/worn_test.gd >"$log" 2>&1 &
	PIDS+=($!)
done
STATUS=0
for pid in "${PIDS[@]}"; do wait "$pid" || STATUS=$?; done
grep -E "^(PASS|FAIL|  )" "${LOGS[0]}" || true
for log in "${LOGS[@]}"; do
	if grep -E "SCRIPT ERROR|ERROR:" "$log"; then fail "errors in the log"; fi
done
[ "$STATUS" -eq 0 ] || fail "worn_test.gd exited with status $STATUS"
for log in "${LOGS[@]}"; do grep -q "^PASS" "$log" || fail "worn_test.gd didn't finish"; done
[ "$(grep hash "${LOGS[0]}")" = "$(grep hash "${LOGS[1]}")" ] || fail "two starts made different parts"
rm -f "${LOGS[@]}"
