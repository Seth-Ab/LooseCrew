#!/usr/bin/env bash
# Headless check that the gravity stabilizer follows gravity on every peer, aboard
# the Jerry-Rig and then aboard the Jerry-Rig v2 (or only in --world=NAME):
#   host (--bot-gravity)  turns gravity off at 5 s and on at 16 s, quits at 22 s
#   client                joins at the start
#   late                  joins at 6 s, while gravity is off
# On each of them the machine must stand still by the time gravity comes back, and
# be up to speed again at the end. Before gravity goes off, it must be spinning on
# the host and the client. Pass --latency=MS to run it with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ " $* " != *" --world="* ]]; then
	for world in jerry_rig jerry_rig_v2; do
		echo "== $world"
		bash tools/gravity_test.sh --world="$world" "$@"
	done
	exit
fi
GODOT="${GODOT:-godot}"
PORT="${PORT:-24605}"
LOG_DIR="$(mktemp -d)"
LATE_JOIN_AT=6
WATCHDOG_S=45

EXTRA_ARGS=("$@")
PIDS=()
run() {  # run NAME ARGS...: start one headless instance logging to NAME.log
	local name="$1"; shift
	"$GODOT" --headless --path . -- --port="$PORT" --log-players "$@" ${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} \
		>"$LOG_DIR/$name.log" 2>&1 &
	PIDS+=($!)
}
run host --host --bot-gravity
sleep 0.5
run client --join=127.0.0.1 --quit-on-end
sleep "$LATE_JOIN_AT"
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

# spins FILE: the last spin logged before gravity went off, before it came back
# on, and before the session ended.
spins() {
	awk '/\[game\] gravity off/ { off = last; last = "" }
		/\[game\] gravity on/ && off_seen == "" { on = last; last = ""; off_seen = 1 }
		/session ended/ { exit }
		/\[main\] stabilizer spin/ { last = $4 }
		END { print (off == "" ? "none" : off), (on == "" ? "none" : on), (last == "" ? "none" : last) }' "$1"
}
REPORT=()
for name in host client late; do
	read -r before stopped again <<<"$(spins "$LOG_DIR/$name.log")"
	if [ "$name" != late ]; then
		awk -v s="$before" 'BEGIN { exit !(s != "none" && s >= 0.95) }' || fail "$name: the stabilizer wasn't spinning before gravity went off (spin $before)"
	fi
	awk -v s="$stopped" 'BEGIN { exit !(s != "none" && s <= 0.02) }' || fail "$name: the stabilizer didn't stop with gravity off (spin $stopped)"
	awk -v s="$again" 'BEGIN { exit !(s != "none" && s >= 0.95) }' || fail "$name: the stabilizer didn't spin up again (spin $again)"
	REPORT+=("$name: spin $before before, $stopped with gravity off, $again after it came back")
done
echo "PASS: the gravity stabilizer follows gravity on every peer:"
for line in "${REPORT[@]}"; do echo "      $line"; done
rm -rf "$LOG_DIR"
