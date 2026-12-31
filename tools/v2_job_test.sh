#!/usr/bin/env bash
# Headless check that a whole job can be flown aboard the Jerry-Rig v2
# (--world=jerry_rig_v2), with tools/v2_job_test.gd. Its parts run at the same time:
#   job    a host, a client and a late joiner fly the scripted first contract by Lantern Stop.
#          The client prints and clips the docket, plots the course with the code book and the
#          wheels, gets the crate up from the loading bay with the cargo lift, which the lever
#          asks for, leaves, rinses the spare and fits it when the recycler fails, and hands the
#          docket in once the ship has docked. The late joiner comes on the way and must see
#          the same trip, funds, course, items and air, takes the spent cartridge out and
#          holds the pump's hose. All three end with the same, and full pay.
#   reach  every control, socket and lever, with all thrusters fitted, can be used on foot,
#          and in zero-g from where there's a rail to hold. Every item can be picked up from
#          where it starts, and the customer's crate from everywhere it fits in the bay.
#   save   hosting as with a display, in a user folder of its own: the save made aboard this
#          ship is gone on from aboard the first one, and then aboard this one again.
#
# Pass --latency=MS to run the job with simulated delay. Uses PORT to PORT + 2.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24900}"
LOG_DIR="$(mktemp -d)"
OWN="$(mktemp -d)"
OWN_FOLDER="$(basename "$OWN")"
WATCHDOG_S=200
WORLD=--world=jerry_rig_v2
EXTRA_ARGS=("$@")
PIDS=()
NAMES=()
trap 'rm -rf "$OWN"' EXIT
fail() {
	kill "${PIDS[@]}" 2>/dev/null || true
	grep -HE "^(FAIL|  FAILED)" "$LOG_DIR"/*.log | head -40 || true
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
DEADLINE=$((SECONDS + WATCHDOG_S))
run() {  # run ROLE PORT ARGS...: one headless instance logging to ROLE.log
	local role="$1" port="$2"
	shift 2
	: >"$LOG_DIR/$role.log"
	ROLE="$role" PORT="$port" OWN_FOLDER="$OWN_FOLDER" "$GODOT" --headless --path . -s res://tools/v2_job_test.gd -- "$@" >"$LOG_DIR/$role.log" 2>&1 &
	PIDS+=($!)
	NAMES+=("$role")
}
wait_for() {  # wait_for PATTERN: until a line of the host's log matches
	until grep -qE "$1" "$LOG_DIR/host.log"; do
		kill -0 "${PIDS[0]}" 2>/dev/null || fail "the host ended before: $1"
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "the host didn't get to this: $1"
		sleep 0.2
	done
}
wait_all() {  # until every instance has ended, each well
	local i
	for i in "${!PIDS[@]}"; do
		while kill -0 "${PIDS[$i]}" 2>/dev/null; do
			[ "$SECONDS" -lt "$DEADLINE" ] || fail "${NAMES[$i]} was still running after $WATCHDOG_S s"
			sleep 0.2
		done
		wait "${PIDS[$i]}" || fail "${NAMES[$i]} failed"
		grep -q "^PASS" "$LOG_DIR/${NAMES[$i]}.log" || fail "${NAMES[$i]} didn't finish"
	done
	PIDS=()
	NAMES=()
}

# At most three at once.
run reach "$((PORT + 1))" "$WORLD" --engine-preset=fitted
# Where Godot keeps user:// on Windows, Linux and macOS.
APPDATA="$( (cd "$OWN" && pwd -W) 2>/dev/null || echo "$OWN")" XDG_DATA_HOME="$OWN" HOME="$OWN" run save "$((PORT + 2))"
wait_all

JOB=("$WORLD" --contracts=recycler,soup,goats ${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"})
run host "$PORT" "${JOB[@]}"
wait_for "^\[net\] hosting"
run client "$PORT" "${JOB[@]}"
wait_for "^CHECK start the late joiner"
run late "$PORT" "${JOB[@]}"
wait_all
for role in client late; do
	diff <(grep "^FINAL" "$LOG_DIR/host.log") <(grep "^FINAL" "$LOG_DIR/$role.log") || fail "$role ended with something else than the host (<)"
done
[ "$(grep -c "^\[events\] the recycler fails" "$LOG_DIR/host.log")" -eq 1 ] || fail "the recycler didn't fail exactly once"
[ "$(grep "^\[events\] ending" "$LOG_DIR/host.log" | tr -d '\r')" = "[events] ending repaired" ] || fail "another ending than repaired"
[ "$(grep -c "^\[funds\] paid 400 cr for recycler" "$LOG_DIR/host.log")" -eq 1 ] || fail "it didn't pay 400 once"
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
grep -hE "^  [^ ]" "$LOG_DIR"/{reach,save}.log || true
echo "PASS: a whole job aboard the new ship: taken, plotted, flown, the recycler repaired once, docked and paid (400 cr)"
echo "      the late joiner saw the same trip, funds, course, items and air, and all three ended with the same"
rm -rf "$LOG_DIR"
