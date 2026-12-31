#!/usr/bin/env bash
# Headless check of the scripted first contract (scripts/systems/contract_scripts/recycler.gd)
# aboard the Jerry-Rig v2, or with --world=jerry_rig the first one. tools/first_contract_test.gd plays each of its three endings in a
# session of its own, with a host, a client and a late joiner who comes after the failure:
#   raced     by the straight route. The client gives the job up and takes it again first,
#             which takes the crate away and brings a new one. The late joiner picks the
#             crate up and leaves the game with it. Full pay, and air at the dock.
#   repaired  by Lantern Stop. The client opens the crate and puts the cartridge back, then
#             rinses the spare. The late joiner sees how far that is and finishes it. Full pay.
#   used      by Lantern Stop. The client fits the customer's cartridge. Half pay, with a
#             line from the customer, and the cartridge is the crew's.
# Aboard the Jerry-Rig v2 the client loads the crate from the loading bay first, alone, and the
# lever refuses until then: in the hands on the lift (raced), standing on the lift (repaired)
# and up the open shaft without gravity (used). A fourth session (bay, on PORT + 15) does what
# could leave a crew stuck: the job given up and taken again, the crate under the lift with a
# player there and after they quit, across the platform's edge, afloat in the shaft, through a
# wall, and out of the ship on the way. A client and a late joiner see it in the bay.
#
# The recycler must fail once a trip, halfway by distance on both routes, and every peer
# must end with the same funds and the same cartridges. Trips run at 60x, but for the
# time the players need after the failure. The three sessions run at the same time, on PORT,
# PORT + 5 and PORT + 10.
#
# Pass --latency=MS to run it with simulated delay, and --world=NAME for the other ship.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24840}"
LOG_DIR="$(mktemp -d)"
WATCHDOG_S=200
WORLD=jerry_rig_v2
EXTRA_ARGS=()
for arg in "$@"; do
	case "$arg" in
		--world=*) WORLD="${arg#--world=}" ;;
		*) EXTRA_ARGS+=("$arg") ;;
	esac
done
PIDS=()
fail() {
	[ "${#PIDS[@]}" -eq 0 ] || kill "${PIDS[@]}" 2>/dev/null || true
	grep -HE "^(FAIL|  FAILED)" "$LOG_DIR/${ENDING:-}"*.log | head -40 || true
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
run() {  # run ROLE: one headless instance logging to ENDING-ROLE.log
	: >"$LOG_DIR/$ENDING-$1.log"
	ROLE="$1" "$GODOT" --headless --path . -s res://tools/first_contract_test.gd -- --world="$WORLD" --contracts=recycler,soup,goats \
		${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$ENDING-$1.log" 2>&1 &
	PIDS+=($!)
}
wait_for() {  # wait_for ROLE PATTERN: until a line of that role's log matches
	until grep -qE "$2" "$LOG_DIR/$ENDING-$1.log"; do
		kill -0 "${PIDS[0]}" 2>/dev/null || fail "$ENDING: the host ended before: $2"
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "$ENDING: $1 didn't get to this: $2"
		sleep 0.2
	done
}
play() {  # play PORT ENDING ROLE PATTERN PARSECS PAY: the late joiner comes once that line is logged
	export PORT="$1" ENDING="$2"
	shift
	PIDS=()
	DEADLINE=$((SECONDS + WATCHDOG_S))
	run host
	wait_for host "^\[net\] hosting"
	run client
	wait_for "$2" "$3"
	run late
	local i role
	for i in 0 1 2; do
		while kill -0 "${PIDS[$i]}" 2>/dev/null; do
			[ "$SECONDS" -lt "$DEADLINE" ] || fail "$ENDING: an instance was still running after $WATCHDOG_S s"
			sleep 0.5
		done
		wait "${PIDS[$i]}" || fail "$ENDING: instance $i (host, client, late) failed"
	done
	for role in host client late; do
		grep -q "^PASS" "$LOG_DIR/$ENDING-$role.log" || fail "$ENDING: $role didn't finish"
	done
	local host="$LOG_DIR/$ENDING-host.log"
	[ "$(grep -c "^\[events\] the recycler fails at $4" "$host")" -eq 1 ] || fail "$ENDING: it didn't fail at $4"
	[ "$(grep -c "^\[events\] the recycler fails" "$host")" -eq 1 ] || fail "$ENDING: it didn't fail exactly once"
	[ "$(grep "^\[events\] ending" "$host" | tr -d '\r')" = "[events] ending $ENDING" ] || fail "$ENDING: another ending"
	[ "$(grep -c "^\[funds\] paid $5 cr for recycler" "$host")" -eq 1 ] || fail "$ENDING: it didn't pay $5 once"
	for role in client late; do
		[ "$ENDING-$role" != raced-late ] || continue  # It left on the way.
		diff <(grep "^FINAL" "$host") <(grep "^FINAL" "$LOG_DIR/$ENDING-$role.log") || fail "$ENDING: $role ended with something else than the host (<)"
	done
}
bay() {  # the crate in the loading bay
	export PORT="$1" ENDING=bay
	PIDS=()
	DEADLINE=$((SECONDS + WATCHDOG_S))
	local i roles=(host client late)
	run host
	wait_for host "^\[net\] hosting"
	run client
	wait_for host "^CHECK in the bay"
	run late
	for i in 0 1 2; do
		while kill -0 "${PIDS[$i]}" 2>/dev/null; do
			[ "$SECONDS" -lt "$DEADLINE" ] || fail "bay: ${roles[$i]} was still running after $WATCHDOG_S s"
			sleep 0.5
		done
		wait "${PIDS[$i]}" || fail "bay: ${roles[$i]} failed"
		grep -q "^PASS" "$LOG_DIR/bay-${roles[$i]}.log" || fail "bay: ${roles[$i]} didn't finish"
	done
}
PLAYS=()
play "$PORT" raced host "^CHECK failed" "3\.[01]" 400 &
PLAYS+=($!)
play "$((PORT + 5))" repaired client "^CHECK rinsed 4" "5\.[01]" 400 &
PLAYS+=($!)
play "$((PORT + 10))" used client "^CHECK took it" "5\.[01]" 200 &
PLAYS+=($!)
if [ "$WORLD" = jerry_rig_v2 ]; then
	bay "$((PORT + 15))" &
	PLAYS+=($!)
fi
FAILED=0
for pid in "${PLAYS[@]}"; do wait "$pid" || FAILED=1; done  # Each has said why.
[ "$FAILED" -eq 0 ] || exit 1
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
echo "PASS: the first contract raced (400 cr), repaired (400 cr) and with the customer's cartridge (200 cr and a line)"
echo "      the recycler failed once a trip, halfway on both routes, and the spare was used"
echo "      giving the job up took the crate away; a player who left with the crate dropped it"
echo "      every peer, late joiners included, ended with the same funds and cartridges"
[ "$WORLD" != jerry_rig_v2 ] || echo "      one player alone got the crate up from the loading bay each time, with gravity on and off, and nothing done with it there left a crew stuck"
rm -rf "$LOG_DIR"
