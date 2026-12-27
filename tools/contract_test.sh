#!/usr/bin/env bash
# Headless check of the contracts on offer aboard the Jerry-Rig.
#
# First, without a session (contract_test.gd): every contract in assets/contracts/
# loads and is complete, the random offers are four or five different ones with a
# gentle one in range, and gas, reach and minutes match numbers worked out by hand.
# A host without --contracts then puts up a random four or five.
#
# Then a host and two clients. The host offers recycler, goats, beacon, inspector.
#   host (--bot-contracts-host)  tries to take a contract that isn't on offer, takes
#                                goats, tries a second one, gives goats up, takes
#                                inspector, and quits at 18 s.
#   client (--bot-contracts)     steps through the offers, twice at once and round
#                                both ends, tries to take one itself (refused), and
#                                shuts thruster 1 off, later on again.
#   late                         joins at 12 s, with inspector taken and no thrust.
#
# Checks: the host's states come in that order, both clients get exactly the states
# the host sent, and every peer works out the same gas, minutes and reach. Pass
# --latency=MS to run it with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24635}"
LOG_DIR="$(mktemp -d)"
LATE_JOIN_AT=12
WATCHDOG_S=45

fail() { echo "FAIL: $1 (logs in $LOG_DIR)"; exit 1; }

STATUS=0
"$GODOT" --headless --path . -s res://tools/contract_test.gd >"$LOG_DIR/catalog.log" 2>&1 || STATUS=$?
grep -E "^(PASS|FAIL)" "$LOG_DIR/catalog.log" || true
[ "$STATUS" -eq 0 ] || fail "contract_test.gd exited with status $STATUS"
grep -q "^PASS" "$LOG_DIR/catalog.log" || fail "contract_test.gd didn't finish"

"$GODOT" --headless --path . --quit-after 60 -- --port="$PORT" --host >"$LOG_DIR/random.log" 2>&1 \
	|| fail "the host with random offers didn't run"
OFFERS="$(sed -n 's/^\[contracts\] \([a-z,]*\) showing .*/\1/p' "$LOG_DIR/random.log")"
[[ "$OFFERS" =~ ^[a-z]+(,[a-z]+){3,4}$ ]] || fail "a host without --contracts offered: $OFFERS"

EXTRA_ARGS=("$@")
PIDS=()
run() {  # run NAME ARGS...: start one headless instance logging to NAME.log
	local name="$1"; shift
	"$GODOT" --headless --path . -- --port="$PORT" --world=jerry_rig --log-players "$@" \
		${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$name.log" 2>&1 &
	PIDS+=($!)
}
run host --host --bot-contracts-host --contracts=recycler,goats,beacon,inspector
sleep 1
run client --join=127.0.0.1 --bot-contracts --quit-on-end
sleep "$((LATE_JOIN_AT - 1))"
run late --join=127.0.0.1 --quit-on-end

( sleep "$WATCHDOG_S"; touch "$LOG_DIR/watchdog"; kill "${PIDS[@]}" 2>/dev/null ) &
WATCHDOG_PID=$!
for pid in "${PIDS[@]}"; do wait "$pid" || true; done
kill "$WATCHDOG_PID" 2>/dev/null || true
wait "$WATCHDOG_PID" 2>/dev/null || true

[ ! -e "$LOG_DIR/watchdog" ] || fail "an instance was still running after ${WATCHDOG_S} s"
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
H="$LOG_DIR/host.log"
C="$LOG_DIR/client.log"
L="$LOG_DIR/late.log"
for name in client late; do
	grep -q "connected as peer" "$LOG_DIR/$name.log" || fail "$name never connected"
done

# What the host sent, whole and in order. Thruster 1 is off from the first take on.
ALL="recycler,goats,beacon,inspector"
NEAR="18.0 gas 18.0 min in range"
FAR="60.0 gas 55.0 min in range with a fuel stop"
DEAD="0.0 gas inf min no thrust"
cat >"$LOG_DIR/want.states" <<EOF
[contracts] $ALL showing recycler taken none: $NEAR
[contracts] $ALL showing goats taken none: 27.0 gas 26.0 min in range
[contracts] $ALL showing beacon taken none: 36.0 gas 34.0 min in range
[contracts] $ALL showing inspector taken none: $FAR
[contracts] $ALL showing recycler taken none: $NEAR
[contracts] $ALL showing inspector taken none: $FAR
[contracts] $ALL showing inspector taken goats: $DEAD
[contracts] $ALL showing inspector taken none: $DEAD
[contracts] $ALL showing inspector taken inspector: $DEAD
[contracts] $ALL showing recycler taken inspector: $DEAD
EOF
states() { grep "^\[contracts\]" "$1" || true; }
diff "$LOG_DIR/want.states" <(states "$H") || fail "the host's contracts aren't the expected ones (<)"
# A joining peer can hear of the contracts before the engines, so its first line may
# have other trip numbers. The once-a-second lines below check those.
no_trip() { sed 's/: .*//'; }
diff <(states "$H" | no_trip) <(states "$C" | no_trip) || fail "the client's contracts aren't the host's (<)"
diff <(states "$H" | tail -n 2 | no_trip) <(states "$L" | no_trip) || fail "the late joiner's contracts aren't the host's (<)"

# Who may take what.
diff - <(grep "^\[bot\] take" "$H") <<EOF || fail "the host could take the wrong contracts"
[bot] take drums: false
[bot] take goats: true
[bot] take recycler: false
[bot] take inspector: true
EOF
[ "$(grep "^\[bot\] take" "$C")" = "[bot] take recycler: false" ] || fail "a client took a contract itself"

# What each peer works out once a second, before the end: the lever is on again.
last_line() { awk '/session ended/ { exit } /\[main\] contracts/ { sub(/ t=.*/, ""); last = $0 } END { print last }' "$1"; }
for name in host client late; do
	[ "$(last_line "$LOG_DIR/$name.log")" = "[main] contracts $ALL showing recycler taken inspector: $NEAR" ] \
		|| fail "$name ended up with: $(last_line "$LOG_DIR/$name.log")"
	awk -v want="$DEAD" '/\[main\] contracts/ && index($0, want) { found = 1 } END { exit !found }' "$LOG_DIR/$name.log" \
		|| fail "$name never saw the ship without thrust"
done

echo "PASS: contracts match on every peer:"
echo "      stepped through the offers, twice at once and round both ends; took goats, gave it up, took inspector; refused one not on offer, a second one and a client's own"
echo "      shutting the thruster off left no thrust on every peer; the late joiner got: $(states "$L" | sed -n 1p)"
rm -rf "$LOG_DIR"
