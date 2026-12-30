#!/usr/bin/env bash
# Headless check of the ship's upgrades aboard the Jerry-Rig v2, or with
# --world=jerry_rig today's, with a host and two clients. The v2 has a mount for the
# winch only, so that's the only upgrade it shows; fuel cells and thrusters are its
# engines, and are checked on both. The host starts with --upgrades=battery,winch,warp_drive, and there's no
# such thing as a warp_drive.
#
#   host (--bot-upgrades-host)  fits the second fuel cell and the camera screens and
#                               removes the winch, trying some it can't in between.
#                               Later it fits the better stabilizer and the call
#                               boxes, removes the fuel cell and the battery, fits
#                               a thruster, and quits at 20 s.
#   client (--bot-upgrades)     tries to fit one itself (refused).
#   late                        joins at 12 s.
#
# Checks: the host's upgrades come in that order, both clients get exactly what the
# host sent, and every peer shows the parts that are fitted and no others. A new fuel
# cell is empty. A host with --upgrades=all starts with every one and full cells, and
# one without the flag has none. Pass --latency=MS to run it with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24640}"
LOG_DIR="$(mktemp -d)"
LATE_JOIN_AT=12
WATCHDOG_S=45

fail() { echo "FAIL: $1 (logs in $LOG_DIR)"; exit 1; }

WORLD=jerry_rig_v2
EXTRA_ARGS=()
for arg in "$@"; do
	case "$arg" in
		--world=jerry_rig|--world=jerry_rig_v2) WORLD="${arg#*=}" ;;
		*) EXTRA_ARGS+=("$arg") ;;
	esac
done
# on_show IDS: the ones of these upgrades this ship has a mount for, or "none".
on_show() {
	if [ "$WORLD" = jerry_rig ]; then
		echo "$1"
	else
		case ",$1," in *,winch,*) echo winch ;; *) echo none ;; esac
	fi
}

# Alone first: with every upgrade, and with none.
for flag in --upgrades=all --log-players; do
	"$GODOT" --headless --path . --quit-after 400 -- --port="$PORT" --world="$WORLD" --host --log-players "$flag" \
		>"$LOG_DIR/alone$flag.log" 2>&1 || fail "the host with $flag didn't run"
done
shown() { awk '/session ended/ { exit } /\[main\] upgrades/ { sub(/ t=.*/, ""); last = $0 } END { print last }' "$1"; }
MODELS="switchboard,battery,fuel_pump,winch,call_box,camera_screens"
[ "$(shown "$LOG_DIR/alone--upgrades=all.log")" = "[main] upgrades $MODELS,fuel_cell_2,fuel_cell_3,stabilizer_mk2, shown $(on_show "$MODELS") cells 3 stabilizer mk2" ] \
	|| fail "--upgrades=all shows: $(shown "$LOG_DIR/alone--upgrades=all.log")"
grep -q "^\[engine\] 120.0/120 gas" "$LOG_DIR/alone--upgrades=all.log" || fail "three cells don't start full"
[ "$(shown "$LOG_DIR/alone--log-players.log")" = "[main] upgrades none, shown none cells 1 stabilizer mk1" ] \
	|| fail "a ship without upgrades shows: $(shown "$LOG_DIR/alone--log-players.log")"

PIDS=()
run() {  # run NAME ARGS...: start one headless instance logging to NAME.log
	local name="$1"; shift
	"$GODOT" --headless --path . -- --port="$PORT" --world="$WORLD" --log-players "$@" \
		${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$name.log" 2>&1 &
	PIDS+=($!)
}
run host --host --bot-upgrades-host --upgrades=battery,winch,warp_drive
sleep 1
run client --join=127.0.0.1 --bot-upgrades --quit-on-end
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

# What the host sent, whole and in order.
cat >"$LOG_DIR/want.sent" <<EOT
[upgrades] battery,winch
[upgrades] battery,winch,fuel_cell_2
[upgrades] battery,winch,camera_screens,fuel_cell_2
[upgrades] battery,camera_screens,fuel_cell_2
[upgrades] battery,camera_screens,fuel_cell_2,stabilizer_mk2
[upgrades] battery,call_box,camera_screens,fuel_cell_2,stabilizer_mk2
[upgrades] battery,call_box,camera_screens,stabilizer_mk2
[upgrades] call_box,camera_screens,stabilizer_mk2
EOT
sent() { grep "^\[upgrades\]" "$1" || true; }
diff "$LOG_DIR/want.sent" <(sent "$H") || fail "the host's upgrades aren't the expected ones (<)"
diff "$LOG_DIR/want.sent" <(sent "$C") || fail "the client's upgrades aren't the host's (<)"
diff <(tail -n 5 "$LOG_DIR/want.sent") <(sent "$L") || fail "the late joiner's upgrades aren't the host's (<)"
grep -q "Unknown upgrade 'warp_drive'" "$H" || fail "the host didn't warn about an unknown upgrade"

# Who may fit what.
diff - <(grep "^\[bot\] [fr]" "$H") <<EOT || fail "the host could fit or remove the wrong upgrades"
[bot] fit warp_drive: false
[bot] fit fuel_cell_2: true
[bot] fit battery: false
[bot] fit camera_screens: true
[bot] remove winch: true
[bot] remove winch: false
[bot] fit stabilizer_mk2: true
[bot] fit call_box: true
[bot] remove fuel_cell_2: true
[bot] remove battery: true
EOT
[ "$(grep "^\[bot\] fit" "$C")" = "[bot] fit switchboard: false" ] || fail "a client fitted an upgrade itself"

# What each peer shows once a second: before, between and after the changes.
saw() { awk -v want="$2" '/\[main\] upgrades/ && index($0, want " t=") { found = 1 } END { exit !found }' "$LOG_DIR/$1.log" \
	|| fail "$1 never had: $2"; }
for name in host client; do
	saw "$name" "upgrades battery,winch, shown $(on_show battery,winch) cells 1 stabilizer mk1"
done
for name in host client late; do
	saw "$name" "upgrades battery,camera_screens,fuel_cell_2, shown $(on_show battery,camera_screens) cells 2 stabilizer mk1"
	[ "$(shown "$LOG_DIR/$name.log")" = "[main] upgrades call_box,camera_screens,stabilizer_mk2, shown $(on_show call_box,camera_screens) cells 1 stabilizer mk2" ] \
		|| fail "$name ended up with: $(shown "$LOG_DIR/$name.log")"
	grep -q "^\[engine\] 40.0/80 gas" "$LOG_DIR/$name.log" || fail "$name didn't get an empty second fuel cell"
	# The thruster fitted at the end, as this peer has it and draws it.
	grep -q "^\[main\] engines 40.0/40 gas;.* 2 standard no-hose" "$LOG_DIR/$name.log" || fail "$name didn't get the new thruster"
done

echo "PASS: the upgrades match on every peer:"
echo "      none without --upgrades and every one with all; fitted and removed while playing; refused an unknown one, one fitted twice, one removed twice and a client's own"
echo "      a new fuel cell came empty; the late joiner got: $(sent "$L" | sed -n 1p)"
rm -rf "$LOG_DIR"
