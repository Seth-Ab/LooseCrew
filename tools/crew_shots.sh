#!/usr/bin/env bash
# Pictures of the species' bodies in every pose (scenes/player/crew_preview.tscn), the first
# two from the viewpoints of the concept pictures cast.jpg and face_moss.jpg in
# docs/design/jerry-rig-v2/img/. It opens a window, so it needs a display.
#
#   tools/crew_shots.sh [--scene=items] [--views=cast,face,...] [--out=DIR] [--size=1920x900] [--perf]
#
# --scene=items takes them of scenes/items/item_preview.tscn instead: every item in each of
# its states, a view for each (--views=AirTank,Tank).
# Images go to DIR, or a new temporary directory. --perf saves none: it measures the time to
# draw and to pose six of the new bodies and six of today's (or --views) at 1600x900. Keep
# other programs quiet while it runs, and run it more than once.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export SHOTS_SCENE="res://scenes/player/crew_preview.tscn" SHOTS_VIEWS="" SHOTS_OUT="" SHOTS_PERF=0
SIZE=1920x900
for arg in "$@"; do
	case "$arg" in
		--scene=items) SHOTS_SCENE="res://scenes/items/item_preview.tscn" ;;
		--views=*) SHOTS_VIEWS="${arg#*=}" ;;
		--out=*) SHOTS_OUT="${arg#*=}" ;;
		--size=*) SIZE="${arg#*=}" ;;
		--perf) SHOTS_PERF=1 ;;
		*) echo "Unknown option: $arg"; sed -n '6s/^# *//p' "$0"; exit 2 ;;
	esac
done
if [ "$SHOTS_PERF" = 1 ]; then
	SIZE=1600x900
	SHOTS_VIEWS="${SHOTS_VIEWS:-six,six-today}"
else
	[ -n "$SHOTS_OUT" ] || SHOTS_OUT="$(mktemp -d)"
	mkdir -p "$SHOTS_OUT"
	SHOTS_OUT="$(cd "$SHOTS_OUT" && (pwd -W 2>/dev/null || pwd))"
fi
LOG="$(mktemp)"
STATUS=0
"$GODOT" --path . --resolution "$SIZE" -s res://tools/worn_shots.gd -- --settings= >"$LOG" 2>&1 || STATUS=$?
grep -E "^(SHOT|PERF) |ERROR|Unknown" "$LOG" || true
[ "$STATUS" -eq 0 ] && grep -qE "^(SHOT|PERF) " "$LOG" || { echo "FAIL: no pictures (log in $LOG)"; exit 1; }
if grep -qE "SCRIPT ERROR|ERROR:" "$LOG"; then echo "FAIL: errors in $LOG"; exit 1; fi
rm -f "$LOG"
