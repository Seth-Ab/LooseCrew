#!/usr/bin/env bash
# Headless check of gentle player overlap separation (PlayerPush) aboard the Jerry-Rig v2
# (--world=jerry_rig_v2) with a host, a client and a third peer (tools/push_test.gd):
#   - two who stand in the same spot part evenly and come to rest without shaking;
#   - two who walk head-on at each other in a 1.7 m passage and in a 1.15 m doorway get past;
#   - a pushed player stays out of walls, off a ladder's hole and on the deck at a railing's gap,
#     and is pushed level over the edge of the cargo lift's place;
#   - with gravity off, a gripping player stays put while the other drifts softly away, two
#     drifting players part softly, and a pair holding each other (CrewGrab) isn't pushed;
#   - all three are Mosses, and each peer shows one bump (CrewBump) on each body it draws when
#     host and client walk into each other, and none when they're only pushed apart.
#
# Pass --latency=MS to run with simulated delay. Uses PORT.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export PORT="${PORT:-24895}"
LOG_DIR="$(mktemp -d)"
WATCHDOG_S=150
DEADLINE=$((SECONDS + WATCHDOG_S))
EXTRA_ARGS=("$@")
NAMES=()
PIDS=()
trap 'kill ${PIDS[@]+"${PIDS[@]}"} 2>/dev/null || true' EXIT
fail() {
	kill "${PIDS[@]}" 2>/dev/null || true
	grep -hE "^(FAIL|  FAILED)" "$LOG_DIR"/*.log || true
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
run() {  # run ROLE NUMBER: one peer of the session
	ROLE="$1" "$GODOT" --headless --path . -s res://tools/push_test.gd -- --world=jerry_rig_v2 \
		--look="number:$2,species:moss" --settings= --save= ${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} \
		>"$LOG_DIR/$1.log" 2>&1 &
	NAMES+=("$1")
	PIDS+=($!)
}
wait_for() {  # wait_for PATTERN: until a line of the host's log matches
	until grep -qE "$1" "$LOG_DIR/host.log" 2>/dev/null; do
		kill -0 "${PIDS[0]}" 2>/dev/null || fail "the host ended before: $1"
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "the host didn't get to this: $1"
		sleep 0.2
	done
}
wait_all() {
	local left=1 i
	while [ "$left" -gt 0 ]; do
		sleep 0.2
		left=0
		for i in "${!NAMES[@]}"; do
			[ -n "${NAMES[$i]}" ] || continue
			if kill -0 "${PIDS[$i]}" 2>/dev/null; then
				left=$((left + 1))
				continue
			fi
			wait "${PIDS[$i]}" || fail "${NAMES[$i]} failed"
			grep -q "^PASS" "$LOG_DIR/${NAMES[$i]}.log" || fail "${NAMES[$i]} didn't finish"
			NAMES[$i]=""
		done
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "still running after $WATCHDOG_S s: ${NAMES[*]}"
	done
}

run host 0
wait_for "^\[net\] hosting"
run client 1
run third 2
wait_all
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
echo "PASS: overlapping players part calmly on host, client and third peer, squeeze past in"
echo "      passages and doorways, stay out of walls, ladder holes and a railing's gap, and leave"
echo "      gripping players and CrewGrab pairs alone. Who walks into someone bumps once on every peer"
rm -rf "$LOG_DIR"
