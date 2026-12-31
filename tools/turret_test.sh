#!/usr/bin/env bash
# Headless check of the ball turrets of the Jerry-Rig v2 (BallTurret), with a host, a client and
# a late joiner, whose bots (--bot-turret*) tell each other how far they've got:
#   - the client takes a tank, gets into the port turret, rides out, aims and fires ten shots;
#   - the late joiner arrives then and sees the same turret, aim and gunner;
#   - the client gets out where it got in, with the tank still in hand;
#   - with gravity off, host and client ask for the starboard turret at once and one is refused;
#   - the host fires from it, blacks out, and it comes back in empty;
#   - the client gets in again and quits out there: the turret comes back in, and the tank is
#     left inside the ship;
#   - no shot ever hits the ship.
# Pass --latency=MS to run with simulated delay. Uses PORT.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24975}"
LOG_DIR="$(mktemp -d)"
WATCHDOG_S=120
DEADLINE=$((SECONDS + WATCHDOG_S))
EXTRA_ARGS=("$@")
PIDS=()
trap 'kill ${PIDS[@]+"${PIDS[@]}"} 2>/dev/null || true' EXIT
fail() {
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
run() {  # run NAME ARGS...
	local name="$1"; shift
	"$GODOT" --headless --path . -- --port="$PORT" --world=jerry_rig_v2 --log-players --settings= --save= "$@" \
		${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$name.log" 2>&1 &
	PIDS+=($!)
}
wait_for() {  # wait_for FILE PATTERN
	until grep -qE "$2" "$LOG_DIR/$1.log" 2>/dev/null; do
		kill -0 "${PIDS[0]}" 2>/dev/null || fail "the host ended before $1 had: $2"
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "$1 didn't get to: $2"
		sleep 0.2
	done
}
run host --host --bot-turret-host
wait_for host "^\[net\] hosting"
run client --join=127.0.0.1 --bot-turret --quit-on-end
wait_for client "tells: fired"
run late --join=127.0.0.1 --bot-turret-late --quit-on-end
for pid in "${PIDS[@]}"; do
	while kill -0 "$pid" 2>/dev/null; do
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "still running after $WATCHDOG_S s"
		sleep 0.2
	done
done
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
grep -h "gave up" "$LOG_DIR"/*.log && fail "a bot gave up"
has() { grep -qE "$2" "$LOG_DIR/$1.log" || fail "$1's log has no: $2"; }
for name in host client late; do
	has $name "\[turret\] port user [1-9][0-9]* out amount 1.00 aim 28.6 -14.3|\[main\] turret port user [1-9][0-9]* out amount 1.00 aim 28.6 -14.3"
	grep -h "tracer hit" "$LOG_DIR/$name.log" && fail "$name: a shot hit the ship"
done
has client "\[bot\] E at Hatch"
has host "\[main\] turret port user [1-9][0-9]* out amount 1.00 .* shots (1[0-9]|[2-9][0-9])"
has late "\[turret\] port user [1-9][0-9]* out amount 1.00 aim 28.6 -14.3"
has host "\[turret\] denied [0-9]+: .* is in it|\[turret\] denied [0-9]+: not back in yet"
has host "\[turret\] starboard user 1 out"
has host "\[air\] blackout 1 "
has host "\[turret\] starboard user 0 coming in"
has late "\[turret\] starboard user 0 in"
has host "\[turret\] port user 0 coming in"
# The tank of the client who quit out there ends up in the gun room.
awk '/\[main\] item AirTank1 at/ { split($0, a, "[(,]"); x = a[2] } END { exit !(x > -9.0 && x < -5.6) }' "$LOG_DIR/host.log" \
	|| fail "the tank of the client who quit isn't in the gun room"
echo "PASS: the ball turrets: in, out, aim, fire, a late joiner, out again, two asking at once,"
echo "      a blackout and a gunner who quits, the same on every peer, and no shot hits the ship"
rm -rf "$LOG_DIR"
