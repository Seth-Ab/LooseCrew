#!/usr/bin/env bash
# Headless check of docking and getting paid aboard the Jerry-Rig v2, or with
# --world=jerry_rig the Jerry-Rig (ShipState, CrewFunds,
# DocketSlot). tools/payout_test.gd plays every part. The offers are recycler, soup and
# goats, and trips run at 60x.
#   host    prints the first docket and plots the courses. It tries to pay before leaving,
#           on the way, before docking, for another job and a second time (all refused),
#           spends some of the funds, and saves and restores them. It fails the recycler
#           with the ship docked for the second time, and quits.
#   client  flies the recycler job to the depot, hands the docket in and asks for more at
#           the same moment, then prints soup at the terminal, flies on to Old Relay from
#           there, loses the docket and has it printed again.
#   leaver  takes the first docket off the desk once the ship has docked, and leaves the
#           game with it.
#   late    joins with the ship docked at Old Relay. It's refused the pay during the
#           alarm, and gets it after.
# Every peer must see the same phases and end with the same funds and offers. Each job
# pays once: 400 for the recycler, and 250 for soup, which only shows on the payout. The
# pump at Berth 9, on the way to Old Relay, takes 36 for the 18 gas flown.
#
# Pass --world=jerry_rig to run it aboard today's ship (default jerry_rig_v2) and
# --latency=MS to run it with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export PORT="${PORT:-24780}"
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
	# When the host quits, the others say what they were waiting for and quit too.
	local pid i
	for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
		for pid in "${PIDS[@]}"; do
			if kill -0 "$pid" 2>/dev/null; then sleep 0.2; continue 2; fi
		done
		break
	done
	kill "${PIDS[@]}" 2>/dev/null || true
	grep -HE "^(FAIL|  FAILED)" "$LOG_DIR"/*.log | head -40 || true
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
run() {  # run ROLE: one headless instance logging to ROLE.log
	: >"$LOG_DIR/$1.log"
	ROLE="$1" "$GODOT" --headless --path . -s res://tools/payout_test.gd -- --contracts=recycler,soup,goats --no-contract-scripts --world="$WORLD" \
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
wait_for "^\[net\] hosting"
run client
wait_for "^\[main\] spawned player [0-9]{2,}"
run leaver
wait_for "^CHECK start the late joiner"
run late
for i in 0 1 2 3; do
	while kill -0 "${PIDS[$i]}" 2>/dev/null; do
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "an instance was still running after $WATCHDOG_S s"
		sleep 0.5
	done
	wait "${PIDS[$i]}" || fail "instance $i (host, client, leaver, late) failed"
done
for role in host client leaver late; do
	grep -q "^PASS" "$LOG_DIR/$role.log" || fail "$role didn't finish"
done
# The phases, in order.
phases() { sed -n 's/^SEES \([a-z]* [a-z]*\).*/\1/p' "$1" | tr -d '\r' | uniq; }
diff - <(phases "$LOG_DIR/host.log") <<END || fail "the host's phases aren't the expected ones (<)"
travelling recycler
arrived recycler
docked recycler
parked 
travelling soup
arrived soup
docked soup
parked 
END
diff <(phases "$LOG_DIR/host.log") <(phases "$LOG_DIR/client.log") || fail "the client's phases aren't the host's (<)"
[ "$(grep -c "^\[funds\] paid" "$LOG_DIR/host.log")" -eq 2 ] || fail "the host didn't pay exactly twice"
money() { sed -n 's/^\(\[funds\] .*\)/\1/p' "$1" | tr -d '\r'; }
diff - <(money "$LOG_DIR/host.log") <<END || fail "the host's funds aren't the expected ones (<)"
[funds] paid 400 cr for recycler, 400 cr in all
[funds] 0 cr
[funds] 400 cr
[funds] 300 cr
[funds] 264 cr
[funds] paid 250 cr for soup, 514 cr in all
END
# Each client is told the funds once when it joins.
diff <(echo "[funds] 0 cr"; money "$LOG_DIR/host.log") <(money "$LOG_DIR/client.log") || fail "the client's funds aren't the host's (<)"
diff <(echo "[funds] 264 cr"; money "$LOG_DIR/host.log" | tail -n 1) <(money "$LOG_DIR/late.log") || fail "the late joiner's funds aren't the host's (<)"
for role in client late; do
	diff <(grep "^FINAL" "$LOG_DIR/host.log") <(grep "^FINAL" "$LOG_DIR/$role.log") || fail "$role ended with something else than the host (<)"
done
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
echo "PASS: two jobs flown and paid in one session, the second from where the first ended, the same on every peer"
echo "      each paid once, by hand, with several asking at the same moment and after a player left with the docket"
echo "      refused before docking and in an alarm; a lost docket was printed again; a late joiner handed one in"
echo "      the funds can't go below zero, come back from a save and are reset with the session"
rm -rf "$LOG_DIR"
