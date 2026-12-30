#!/usr/bin/env bash
# Headless check of the engines, their hoses and their levers aboard the Jerry-Rig,
# with a host and two clients. The ship starts with a scrap thruster in bay 1 and
# 25 gas (--fuel=25, which only the host is given).
#
#   host (--bot-engines-host)  takes hose 3 at 18.5 s and quits at 30 s.
#   client (--bot-engines)     shuts thruster 1 off and starts it again, unhooks its
#                              hose and tries it on empty bay 2 (refused), walks off
#                              until the tether pulls it out of its hand, takes it
#                              again, connects it, unhooks it and lets go. With
#                              gravity off, it connects hose 2 to thruster 1, shuts
#                              the lever, and takes hose 4 and puts it back. Then it
#                              asks for hose 3, which the host is holding (denied), takes
#                              hose 4 and quits holding it.
#   late                       joins at 19 s, while thruster 1 is off on hose 2.
#
# Checks: the host's engine states come in that order, both clients get exactly the
# states the host sent, and every peer draws the same bays and hoses. Parked, the
# ship uses no gas. A hose is never loose. Then a second session with all four
# thrusters fitted (--engine-preset=fitted, tools/engine_test.gd) exercises all
# four bays' levers and hoses on foot (including swapping a lower and an upper
# bay's hoses), and a lower and an upper bay in zero-g. Pass --world=jerry_rig_v2
# to run aboard the new ship (default jerry_rig) and --latency=MS to run it with
# simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24625}"
LOG_DIR="$(mktemp -d)"
LATE_JOIN_AT=19
WATCHDOG_S=60

WORLD=jerry_rig
EXTRA_ARGS=()
for arg in "$@"; do
	case "$arg" in
		--world=*) WORLD="${arg#*=}" ;;
		*) EXTRA_ARGS+=("$arg") ;;
	esac
done
[ -f "scenes/ship/${WORLD}.tscn" ] || { echo "FAIL: unknown world '$WORLD'"; exit 2; }
SHIP_NAME="the Jerry-Rig"
[ "$WORLD" != "jerry_rig_v2" ] || SHIP_NAME="the Jerry-Rig v2"

PIDS=()
run() {  # run NAME ARGS...: start one headless instance logging to NAME.log
	local name="$1"; shift
	"$GODOT" --headless --path . -- --port="$PORT" --world="$WORLD" --log-players "$@" \
		${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$name.log" 2>&1 &
	PIDS+=($!)
}
run host --host --bot-engines-host --fuel=25
sleep 1
run client --join=127.0.0.1 --bot-engines
sleep "$((LATE_JOIN_AT - 1))"
run late --join=127.0.0.1 --quit-on-end

( sleep "$WATCHDOG_S"; touch "$LOG_DIR/watchdog"; kill "${PIDS[@]}" 2>/dev/null ) &
WATCHDOG_PID=$!
for pid in "${PIDS[@]}"; do wait "$pid" || true; done
kill "$WATCHDOG_PID" 2>/dev/null || true
wait "$WATCHDOG_PID" 2>/dev/null || true

fail() { echo "FAIL: $1 (logs in $LOG_DIR)"; exit 1; }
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
CLIENT_ID="$(sed -n 's/.*connected as peer \([0-9]*\).*/\1/p' "$C" | sed -n 1p)"

# in_order FILE TEXT...: do lines holding each TEXT come in this order? Prints the
# first one that doesn't.
in_order() {
	local file="$1"; shift
	printf '%s\n' "$@" | awk '
		NR == FNR { want[++n] = $0; next }
		BEGIN { at = 1 }
		at <= n && index($0, want[at]) { at++ }
		END { if (at <= n) { print want[at]; exit 1 } }' - "$file"
}

RUNS="use 3.0 thrust 1.0 range 8.3"
STOPPED="use 0.0 thrust 0.0 range 0.0"
MISSING="$(in_order "$H" \
	"[engine] 25.0/40 gas; 1 scrap hose on running; 2 empty; 3 empty; 4 empty; $RUNS" \
	"[engine] 25.0/40 gas; 1 scrap hose off stopped; 2 empty; 3 empty; 4 empty; $STOPPED" \
	"[engine] 25.0/40 gas; 1 scrap hose on running;" \
	"[item] FuelHose1 -> held by $CLIENT_ID" \
	"[engine] 25.0/40 gas; 1 scrap no-hose off stopped;" \
	"[item] FuelHose1 denied a request from $CLIENT_ID (held by $CLIENT_ID)" \
	"[hose] FuelHose1 pulled out of $CLIENT_ID's hand" \
	"[item] FuelHose1 -> secured in HoseReel1" \
	"[item] FuelHose1 -> held by $CLIENT_ID" \
	"[item] FuelHose1 -> secured in ThrusterPort1" \
	"[engine] 25.0/40 gas; 1 scrap hose on running;" \
	"[item] FuelHose1 -> held by $CLIENT_ID" \
	"[engine] 25.0/40 gas; 1 scrap no-hose off stopped;" \
	"[item] FuelHose1 -> secured in HoseReel1" \
	"[game] gravity off" \
	"[item] FuelHose2 -> held by $CLIENT_ID" \
	"[item] FuelHose2 -> secured in ThrusterPort1" \
	"[engine] 25.0/40 gas; 1 scrap hose on running;" \
	"[engine] 25.0/40 gas; 1 scrap hose off stopped;" \
	"[item] FuelHose4 -> held by $CLIENT_ID" \
	"[item] FuelHose4 -> secured in HoseReel4" \
	"[item] FuelHose3 -> held by 1" \
	"[item] FuelHose3 denied a request from $CLIENT_ID (held by 1)" \
	"[item] FuelHose4 -> held by $CLIENT_ID" \
	"[item] FuelHose4 -> secured in HoseReel4")" || fail "the host never got to, in order: $MISSING"
if grep -h "\[item\] FuelHose" "$LOG_DIR"/*.log | grep -q "loose"; then
	fail "a hose was loose"
fi
if grep -h "\[main\] engines [0-9]" "$LOG_DIR"/*.log | grep -vq "engines 25.0/40 gas"; then
	grep -h "\[main\] engines [0-9]" "$H" | sort -u
	fail "the gas changed with the ship parked, or a client has another amount"
fi

# The states a client was sent are the host's, in order: from the one that was
# current when it joined to the last one the host sent.
for name in client late; do
	grep "^\[engine\]" "$LOG_DIR/$name.log" >"$LOG_DIR/$name.states" || fail "$name was never sent the engines' state"
	COUNT="$(awk '/session ended/ { exit } /^\[engine\]/ { n++ } END { print n + 0 }' "$LOG_DIR/$name.log")"
	grep "^\[engine\]" "$H" | tail -n "$COUNT" >"$LOG_DIR/host.states"
	head -n "$COUNT" "$LOG_DIR/$name.states" | diff "$LOG_DIR/host.states" - || fail "$name's engine states aren't the host's"
done
[ "$(grep -c "^\[engine\]" "$C")" -ge 8 ] || fail "the client missed some of the engine states"

# What each peer draws, once a second. The client saw the hose in its hand, back on
# its reel, and the other one in port 1.
MISSING="$(in_order "$C" \
	"drawn running 1, hoses bay1 reel reel reel" \
	"drawn running none, hoses bay1 reel reel reel" \
	"drawn running none, hoses hand reel reel reel" \
	"drawn running none, hoses reel reel reel reel" \
	"drawn running none, hoses reel hand reel reel" \
	"drawn running none, hoses reel bay1 reel reel" \
	"drawn running none, hoses reel bay1 hand hand")" || fail "the client never drew, in order: $MISSING"
last_drawn() { awk '/session ended/ { exit } /engines drawn/ { sub(/ t=.*/, ""); last = $0 } END { print last }' "$1"; }
for name in host late; do
	[ "$(last_drawn "$LOG_DIR/$name.log")" = "[main] engines drawn running none, hoses reel bay1 hand reel" ] \
		|| fail "$name ended up drawing: $(last_drawn "$LOG_DIR/$name.log")"
done
# Where each peer has every hose in place agrees with the host's.
hoses() { awk '/session ended/ { exit } /\[main\] item FuelHose/ && /secured/ { sub(/ t=.*/, ""); at[$3] = $0 } END { for (h in at) print at[h] }' "$1" | sort; }
diff <(hoses "$H" | grep -v FuelHose3) <(hoses "$L" | grep -v FuelHose3) || fail "the late joiner has the hoses somewhere else"

# Second session: all four bays fitted (two lower, two upper), on foot and in zero-g.
PIDS=()
run_fitted() {  # run_fitted ROLE: start one instance of tools/engine_test.gd
	local role="$1"
	: >"$LOG_DIR/fitted-$role.log"
	ROLE="$role" PORT="$PORT" "$GODOT" --headless --path . -s res://tools/engine_test.gd -- \
		--world="$WORLD" --engine-preset=fitted --fuel=60 \
		${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/fitted-$role.log" 2>&1 &
	PIDS+=($!)
}
run_fitted host
DEADLINE=$((SECONDS + WATCHDOG_S))
until grep -q "^\[net\] hosting" "$LOG_DIR/fitted-host.log"; do
	kill -0 "${PIDS[0]}" 2>/dev/null || fail "fitted host ended before hosting"
	[ "$SECONDS" -lt "$DEADLINE" ] || fail "fitted host never started hosting"
	sleep 0.2
done
run_fitted client
( sleep "$WATCHDOG_S"; touch "$LOG_DIR/watchdog-fitted"; kill "${PIDS[@]}" 2>/dev/null ) &
WATCHDOG_PID=$!
for pid in "${PIDS[@]}"; do wait "$pid" || true; done
kill "$WATCHDOG_PID" 2>/dev/null || true
wait "$WATCHDOG_PID" 2>/dev/null || true
[ ! -e "$LOG_DIR/watchdog-fitted" ] || fail "a fitted instance was still running after ${WATCHDOG_S} s"
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/fitted-*.log; then
	fail "errors in fitted logs"
fi
for role in host client; do
	grep -q "^PASS: $role" "$LOG_DIR/fitted-$role.log" || fail "fitted $role failed: $(grep -E '^(FAIL|  FAILED)' "$LOG_DIR/fitted-$role.log" | head -3)"
done
if grep -h "\[item\] FuelHose" "$LOG_DIR"/fitted-*.log | grep -q "loose"; then
	fail "a hose was loose in the fitted run"
fi
diff <(grep "^FINAL" "$LOG_DIR/fitted-host.log") <(grep "^FINAL" "$LOG_DIR/fitted-client.log") \
	|| fail "fitted client ended with something else than the host"

echo "PASS: the engines, hoses and levers match on every peer aboard $SHIP_NAME:"
echo "      lever off and on, hose out (stopped) and refused at an empty bay, tether, connect, let go; hose 2 in port 1 and hose 4 put back with gravity off"
echo "      one hose asked for by two players stayed with the first; a holder quitting put its hose back"
echo "      all four bays (two lower, two upper) exercised with levers and hoses on foot and in zero-g"
echo "      the late joiner got: $(head -n 1 "$LOG_DIR/late.states")"
rm -rf "$LOG_DIR"
