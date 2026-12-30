#!/usr/bin/env bash
# Headless check of plotting a course by hand (StarChart, CodeBook) aboard the Jerry-Rig v2,
# or with --world=jerry_rig the Jerry-Rig. tools/chart_test.gd plays every part:
#   looks   without a session: from every place, every heading in the code book meets its
#           place on the chart, with the line on the map running to it, the page fits its
#           paper, all text fits the chart's glass, and no name on the map (ChartProjection)
#           is over another or a place as seen from the wing, at every zoom, for every course there is (parked, with the engines
#           off, without gas and on the way), and in an alarm.
#   client  alone, with real keys and mouse movement: is refused the lever without a
#           course, takes the code book, plots the short way to the depot, takes it off,
#           plots the long one (refused the lever halfway), zooms, loses the book in the
#           corridor, can't change the course in an alarm or on the way, and leaves.
#   host    has the job, turns the engines off and on, and fails and fixes the recycler.
#   late    joins once the course is plotted.
# The chart must show the same on both clients, the ship must fly the course and not the
# shortest way, and move along it on every chart and map. The lost book must come back to its hook.
#
# Pass --world=jerry_rig to run it aboard today's ship (default jerry_rig_v2) and
# --latency=MS to run it with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export PORT="${PORT:-24740}"
LOG_DIR="$(mktemp -d)"
WATCHDOG_S=150
WORLD=jerry_rig_v2
EXTRA_ARGS=()
for arg in "$@"; do
	case "$arg" in
		--world=*) WORLD="${arg#*=}" ;;
		*) EXTRA_ARGS+=("$arg") ;;
	esac
done
[ -f "scenes/ship/${WORLD}.tscn" ] || { echo "FAIL: unknown world '$WORLD'"; exit 2; }
# The v2 takes a few times as long to load.
[ "$WORLD" != jerry_rig_v2 ] || WATCHDOG_S=300
PIDS=()
fail() {
	kill "${PIDS[@]}" 2>/dev/null || true
	grep -HE "^(FAIL|  FAILED)" "$LOG_DIR"/*.log | head -40 || true
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
run() {  # run ROLE: one headless instance logging to ROLE.log
	: >"$LOG_DIR/$1.log"
	ROLE="$1" "$GODOT" --headless --path . -s res://tools/chart_test.gd -- --contracts=recycler,inspector --no-contract-scripts --world="$WORLD" \
		${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$1.log" 2>&1 &
	PIDS+=($!)
}
DEADLINE=$((SECONDS + WATCHDOG_S))
wait_for() {  # wait_for PATTERN: until a line of the host's log matches
	until grep -qE "$1" "$LOG_DIR/host.log"; do
		kill -0 "${PIDS[0]}" 2>/dev/null || fail "the host ended before: $1"
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "the host didn't get to this: $1"
		sleep 0.2
	done
}
run host
run looks
wait_for "^\[net\] hosting"
run client
wait_for "^CHECK start the late joiner"
run late
for i in 0 1 2 3; do
	while kill -0 "${PIDS[$i]}" 2>/dev/null; do
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "an instance was still running after $WATCHDOG_S s"
		sleep 0.5
	done
	wait "${PIDS[$i]}" || fail "instance $i (host, looks, client, late) failed"
done
if grep -hE "^(FAIL|  FAILED)" "$LOG_DIR"/*.log; then
	fail "failed checks"
fi
for role in host looks client late; do
	grep -q "^PASS" "$LOG_DIR/$role.log" || fail "$role didn't finish"
	[ "$role" = looks ] || [ "$(grep "^FINAL" "$LOG_DIR/$role.log" | tr -d '\r')" = "FINAL depot heading 197 zoom 1 book depot in CodeBookHook" ] \
		|| fail "$role ended with something else on its chart"
done
diff <(grep "^STATE" "$LOG_DIR/client.log") <(grep "^STATE" "$LOG_DIR/late.log") || fail "the late joiner's chart isn't the client's"
grep -q "^\[book\] lost, back to its hook" "$LOG_DIR/host.log" || fail "the host didn't bring the lost book back"
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
echo "PASS: $(sed -n 's/^CHECK \([0-9]* screens.*\)/\1/p' "$LOG_DIR/looks.log" | tr -d '\r'), all their text fits, no names on the map overlap, and the code book's pages fit"
echo "      one client plotted both ways to the depot alone, $(sed -n 's/^CHECK a leg in \(.*\)/\1/p' "$LOG_DIR/client.log" | tr -d '\r' | paste -sd, -) a leg; the ship flew the one it chose"
echo "      a late joiner's chart was the same; an alarm and a trip lock the course; the lost code book came back"
rm -rf "$LOG_DIR"
