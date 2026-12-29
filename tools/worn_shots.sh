#!/usr/bin/env bash
# Pictures of the worn kit's preview (scenes/ship/worn_preview.tscn): every part, and the
# piece of passage from the concept picture's viewpoint, docs/design/jerry-rig-v2/img/
# pass.jpg. It opens a window, so it needs a display.
#
#   tools/worn_shots.sh [--views=passage,plates,...] [--out=DIR] [--perf]
#
# Images go to DIR, or a new temporary directory. --perf saves none: it measures the time
# to draw the passage's views (or --views) once at 1600x900. Keep other programs quiet
# while it runs.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export SHOTS_SCENE="res://scenes/ship/worn_preview.tscn" SHOTS_VIEWS="" SHOTS_OUT="" SHOTS_PERF=0
for arg in "$@"; do
	case "$arg" in
		--views=*) SHOTS_VIEWS="${arg#*=}" ;;
		--out=*) SHOTS_OUT="${arg#*=}" ;;
		--perf) SHOTS_PERF=1 ;;
		*) echo "Unknown option: $arg"; sed -n '6s/^# *//p' "$0"; exit 2 ;;
	esac
done
if [ "$SHOTS_PERF" = 1 ]; then
	SHOTS_VIEWS="${SHOTS_VIEWS:-passage,passage-far,passage-back}"
else
	[ -n "$SHOTS_OUT" ] || SHOTS_OUT="$(mktemp -d)"
	mkdir -p "$SHOTS_OUT"
	SHOTS_OUT="$(cd "$SHOTS_OUT" && (pwd -W 2>/dev/null || pwd))"
fi
LOG="$(mktemp)"
STATUS=0
"$GODOT" --path . --resolution 1600x900 -s res://tools/worn_shots.gd -- --settings= >"$LOG" 2>&1 || STATUS=$?
grep -E "^(SHOT|PERF) |ERROR|Unknown" "$LOG" || true
[ "$STATUS" -eq 0 ] && grep -qE "^(SHOT|PERF) " "$LOG" || { echo "FAIL: no pictures (log in $LOG)"; exit 1; }
if grep -qE "SCRIPT ERROR|ERROR:" "$LOG"; then echo "FAIL: errors in $LOG"; exit 1; fi
rm -f "$LOG"
