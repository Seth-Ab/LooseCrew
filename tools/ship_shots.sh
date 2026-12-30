#!/usr/bin/env bash
# Pictures of the Jerry-Rig from the design pages' own viewpoints: every room, the
# outside from the bow, both sides, the front, the stern and above, and the menu's
# view. To compare them with the design, open docs/design/jerry-rig (rooms) or
# docs/design/jerry-rig-exterior (outside; its README has the owner's picks) on the
# same view. It opens a window, so it needs a display.
#
#   tools/ship_shots.sh [--stage=day-one|fitted] [--light=ship|alarm] [--world=NAME]
#                       [--views=bridge,corridor,...] [--out=DIR] [--crew=moss] [--paint=ID] [--perf]
#
# --stage=fitted fits what exists so far: the engines and every upgrade.
# --world=jerry_rig_v2 is the new ship: its finished rooms, "pass" and "term" from the
# concept pictures' viewpoints, each working system in its place, and a few of the plain ones. --crew=moss puts a crewmate
# of that species in each of its pictures.
# Images go to DIR, or a new temporary directory. --perf saves none: it measures the
# time to draw the engine room, the corridor and the menu's view (or --views) once at
# 1600x900. Keep other programs quiet while it runs.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export PORT="${PORT:-24630}"
STAGE=day-one
export SHOTS_LIGHT=ship SHOTS_VIEWS="" SHOTS_OUT="" SHOTS_PERF=0 SHOTS_WORLD=jerry_rig SHOTS_CREW=""
for arg in "$@"; do
	case "$arg" in
		--stage=day-one|--stage=fitted) STAGE="${arg#*=}" ;;
		--light=ship|--light=alarm) SHOTS_LIGHT="${arg#*=}" ;;
		--world=jerry_rig|--world=jerry_rig_v2) SHOTS_WORLD="${arg#*=}" ;;
		--crew=*) SHOTS_CREW="${arg#*=}" ;;
		--paint=*) export SHOTS_PAINT="${arg#*=}" ;;
		--views=*) SHOTS_VIEWS="${arg#*=}" ;;
		--out=*) SHOTS_OUT="${arg#*=}" ;;
		--perf) SHOTS_PERF=1 ;;
		*) echo "Unknown option: $arg"; sed -n '8,9s/^# *//p' "$0"; exit 2 ;;
	esac
done
FLAGS=(--engine-preset="$STAGE" --settings= --world="$SHOTS_WORLD")  # The default settings, not the player's.
[ "$STAGE" = day-one ] || FLAGS+=(--stabilizer-preset=better --upgrades=all)
if [ "$SHOTS_PERF" = 0 ]; then
	[ -n "$SHOTS_OUT" ] || SHOTS_OUT="$(mktemp -d)"
	mkdir -p "$SHOTS_OUT"
	SHOTS_OUT="$(cd "$SHOTS_OUT" && (pwd -W 2>/dev/null || pwd))"
fi
LOG="$(mktemp)"
STATUS=0
"$GODOT" --path . --resolution 1600x900 -s res://tools/ship_shots.gd -- "${FLAGS[@]}" >"$LOG" 2>&1 || STATUS=$?
grep -E "^(SHOT|PERF) |ERROR|Unknown" "$LOG" || true
[ "$STATUS" -eq 0 ] && grep -qE "^(SHOT|PERF) " "$LOG" || { echo "FAIL: no pictures (log in $LOG)"; exit 1; }
if grep -qE "SCRIPT ERROR|ERROR:" "$LOG"; then echo "FAIL: errors in $LOG"; exit 1; fi
rm -f "$LOG"
