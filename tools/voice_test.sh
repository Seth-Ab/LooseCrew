#!/usr/bin/env bash
# Headless check of the proximity voice (Voice, VoiceSpeaker, VoiceCodec) with made-up sounds,
# aboard the Jerry-Rig v2 (tools/voice_test.gd). The host talks with a tone of 440 Hz and a
# client with one of 1500 Hz. A second client joins while they talk, and what comes out of its
# speakers is measured: each tone is there without holes, from its own side and from the right
# player's head, whose mouth is open; the client's is gone out of range, muffled by a shut door
# and clear through the open one, and heard from the head while the view is somewhere else; muted, with push to talk and no key held, with a menu open or
# blacked out nothing is heard, whatever it sends; broken packets do no harm; and its positions
# keep coming while it walks and talks. Closing the window stops the voices first, and quits. Beside it, without a session: packets, lost frames
# filled in, microphones' names and rates, and what the player is told. And in the
# empty ship: each door muffles a voice when it's shut and not when it's open, a window's glass
# stops one, and a gunner outside in a ball turret is muffled.
#
# No microphone is opened. Pass --latency=MS for simulated delay. Uses PORT.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24940}"
LOG_DIR="$(mktemp -d)"
WATCHDOG_S=100
EXTRA_ARGS=("$@")
NAMES=()
PIDS=()
fail() {
	kill "${PIDS[@]}" 2>/dev/null || true
	grep -hE "^(FAIL|  FAILED)" "$LOG_DIR"/*.log || true
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
DEADLINE=$((SECONDS + WATCHDOG_S))
run() {  # run ROLE GO WORLD ARGS...
	local role="$1" go="$2" world="$3"; shift 3
	ROLE="$role" GO="$LOG_DIR/$go" PORT="$PORT" "$GODOT" --headless --max-fps 60 --path . -s res://tools/voice_test.gd -- \
		--world="$world" "$@" ${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$role.log" 2>&1 &
	NAMES+=("$role")
	PIDS+=($!)
}
wait_for() {  # wait_for ROLE PATTERN: until a line of its log matches
	until grep -qE "$2" "$LOG_DIR/$1.log"; do
		kill -0 "${PIDS[${#PIDS[@]} - 1]}" 2>/dev/null || fail "$1 ended before this: $2"
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "$1 didn't get to this: $2"
		sleep 0.2
	done
}
run units settings.json test_room
run ship none jerry_rig_v2
run host go jerry_rig_v2 --voice-tone=440
wait_for host "^\[net\] hosting"
run mate go jerry_rig_v2 --voice-tone=1500
wait_for mate "^CHECK ready"
run ear go jerry_rig_v2
for i in "${!PIDS[@]}"; do
	while kill -0 "${PIDS[$i]}" 2>/dev/null; do
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "${NAMES[$i]} is still running"
		sleep 0.2
	done
done
for i in "${!PIDS[@]}"; do
	wait "${PIDS[$i]}" || fail "${NAMES[$i]} failed"
	grep -q "^PASS" "$LOG_DIR/${NAMES[$i]}.log" || fail "${NAMES[$i]} didn't finish"
done
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
grep -E "^CHECK .*(:| steady )" "$LOG_DIR/ear.log" "$LOG_DIR/ship.log" -h | sed 's/^CHECK /      /'
echo "PASS: each voice arrives from the right player, only in range, and muffled, muted and silent when it should be"
rm -rf "$LOG_DIR"
