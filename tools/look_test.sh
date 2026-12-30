#!/usr/bin/env bash
# Headless check of crew looks (CrewLook) and bodies (CrewBody).
#
# First, in four processes (tools/look_test.gd, on PORT + 1 to PORT + 4): bad looks are cleaned up, every
# part builds, and a crewmate's palm stays within 2 cm of its grip point or the
# item it carries. The second does all of that for the body of each species, whose hands
# must also stay on a control and a crewmate, whose elbows and knees must bend the
# right way in every pose, and whose eyes must follow the look. The third holds a species'
# body still on rails overhead, beside, below and in front, and slides six of them along a
# rail, a ring and a ladder, both ways, with stops, with an item, and with late positions:
# a closed fist is on the rail and doesn't move along it, and a stop ends on the grip point.
# A fourth, with --fixed-fps, has two of them run into each other (CrewBump), on foot and in
# zero-g: both rock away, more for a faster one up to a limit, are at rest within a second
# and stay calm while they touch, working hands stay on target, and nobody moves for it.
#
# Then a host and a client that both ask for a brick suit. The client is a Moss, and
# so is the last peer to join. The host must keep
# its own and give the client the first free color, and must swap the client's
# unknown hair for the default. The client then asks to be a species there isn't,
# which the host must drop, changes suit mid-session, and
# asks for a look for the host's player, which the host must ignore. A third
# peer joins after that, wanting the client's color. All three must end up with
# the same look for every player, no two suits alike. The host bot quits at 13 s
# and the clients quit when their session ends. Nothing is killed: on Windows a
# killed Godot logs shutdown errors.
# Pass --latency=MS to run the session part with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export PORT="${PORT:-24615}"
LOG_DIR="$(mktemp -d)"
WATCHDOG_S=60
fail() { echo "FAIL: $1 (logs in $LOG_DIR)"; exit 1; }

STATUS=0
PORT=$((PORT + 1)) "$GODOT" --headless --path . -s res://tools/look_test.gd >"$LOG_DIR/bodies.log" 2>&1 &
BODIES_PID=$!
BODY=species PORT=$((PORT + 2)) "$GODOT" --headless --path . -s res://tools/look_test.gd >"$LOG_DIR/species.log" 2>&1 &
SPECIES_PID=$!
BODY=species PART=rails PORT=$((PORT + 3)) "$GODOT" --headless --path . -s res://tools/look_test.gd >"$LOG_DIR/rails.log" 2>&1 &
RAILS_PID=$!
BODY=species PART=bumps PORT=$((PORT + 4)) "$GODOT" --headless --fixed-fps 60 --path . -s res://tools/look_test.gd >"$LOG_DIR/bumps.log" 2>&1 &
BUMPS_PID=$!

run() {  # run NAME ARGS...: one headless instance logging to NAME.log
	local name="$1"; shift
	"$GODOT" --headless --path . -- --port="$PORT" --world=test_room --quit-on-end "$@" >"$LOG_DIR/$name.log" 2>&1 &
	PIDS+=($!)
}
PIDS=()
run host --host --bot-look-host --look=name:Ann,suit_color:brick "$@"
sleep 1
run client --join=127.0.0.1 --bot-look --look=name:Bo,suit_color:brick,hair:antlers,number:42,species:moss "$@"
sleep 6.5
run late --join=127.0.0.1 --look=name:Cy,suit_color:navy,species:moss "$@"

( sleep "$WATCHDOG_S"; touch "$LOG_DIR/watchdog"; kill "${PIDS[@]}" 2>/dev/null ) &
WATCHDOG_PID=$!
for pid in "${PIDS[@]}"; do wait "$pid" || true; done
kill "$WATCHDOG_PID" 2>/dev/null || true
wait "$WATCHDOG_PID" 2>/dev/null || true
wait "$BODIES_PID" || STATUS=$?
wait "$SPECIES_PID" || STATUS=$?
wait "$RAILS_PID" || STATUS=$?
wait "$BUMPS_PID" || STATUS=$?
[ ! -e "$LOG_DIR/watchdog" ] || fail "an instance was still running after ${WATCHDOG_S} s"

grep -hE "^(PASS|FAIL|  [a-z])" "$LOG_DIR/bodies.log" "$LOG_DIR/species.log" "$LOG_DIR/rails.log" "$LOG_DIR/bumps.log" || true
[ "$STATUS" -eq 0 ] || fail "look_test.gd exited with status $STATUS"
for name in bodies species rails bumps; do
	grep -q "^PASS" "$LOG_DIR/$name.log" || fail "look_test.gd didn't finish ($name.log)"
done

peer_id() { sed -n 's/.*connected as peer \([0-9]*\).*/\1/p' "$LOG_DIR/$1.log" | head -1; }
looks() {  # looks LOG PEER: every look that peer's player got, in order
	sed -n "s/^\[player\] $2 look //p" "$LOG_DIR/$1.log"
}
CLIENT="$(peer_id client)"
LATE="$(peer_id late)"
[ -n "$CLIENT" ] && [ -n "$LATE" ] || fail "a client never connected"
expect() {  # expect LOG PEER PATTERN WHAT: the last look must match
	looks "$1" "$2" | tail -1 | grep -qE "$3" || fail "$1 sees $4 as: $(looks "$1" "$2" | tail -1)"
}
grep -q "name:Bo,number:42,.*hair:curls,.*suit_color:teal" <<<"$(looks host "$CLIENT" | head -1)" \
	|| fail "host didn't fix the client's first look: $(looks host "$CLIENT" | head -1)"
for name in host client; do
	looks "$name" "$CLIENT" | sed -n 2p | grep -q "name:Bo," || fail "$name didn't get the client's second look"
	! looks "$name" "$CLIENT" | sed -n 2p | grep -q "species" || fail "$name has a species there isn't: $(looks "$name" "$CLIENT" | sed -n 2p)"
done
for name in host client late; do
	expect "$name" 1 "name:Ann,.*suit_color:brick" "the host"
	! looks "$name" 1 | grep -q "species" || fail "$name sees the host as one of a species"
	expect "$name" "$CLIENT" "name:Bo,.*suit_color:navy.*,species:moss$" "the client"
	expect "$name" "$LATE" "name:Cy,.*suit_color:teal.*,species:moss$" "the late joiner"
done
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
echo "PASS: host fixed a bad look, a bad species and a suit clash, ignored a look for someone else's player,"
echo "      and host, client and late joiner agree on all three looks."
rm -rf "$LOG_DIR"
