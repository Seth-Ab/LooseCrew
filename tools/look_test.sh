#!/usr/bin/env bash
# Headless check of crew looks (CrewLook) and bodies (CrewBody).
#
# First, in one process (tools/look_test.gd): bad looks are cleaned up, every
# part builds, and a crewmate's palm stays within 2 cm of its grip point or the
# item it carries.
#
# Then a host and a client that both ask for a brick suit. The host must keep
# its own and give the client the first free color, and must swap the client's
# unknown hair for the default. The client then changes suit mid-session, and
# asks for a look for the host's player, which the host must ignore. A third
# peer joins after that, wanting the client's color. All three must end up with
# the same look for every player, no two suits alike.
# Pass --latency=MS to run the session part with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export PORT="${PORT:-24615}"
LOG_DIR="$(mktemp -d)"
fail() { echo "FAIL: $1 (logs in $LOG_DIR)"; exit 1; }

STATUS=0
PORT=$((PORT + 1)) "$GODOT" --headless --path . -s res://tools/look_test.gd >"$LOG_DIR/bodies.log" 2>&1 &
BODIES_PID=$!

run() {  # run NAME SECONDS ARGS...: one headless instance logging to NAME.log
	local name="$1" seconds="$2"; shift 2
	"$GODOT" --headless --path . -- --port="$PORT" --world=test_room --quit-on-end "$@" >"$LOG_DIR/$name.log" 2>&1 &
	local pid=$!
	PIDS+=("$pid")
	( sleep "$seconds"; kill "$pid" 2>/dev/null ) &
}
PIDS=()
run host 14 --host --look=name:Ann,suit_color:brick "$@"
sleep 1
run client 13 --join=127.0.0.1 --bot-look --look=name:Bo,suit_color:brick,hair:antlers,number:42 "$@"
sleep 6.5
run late 6 --join=127.0.0.1 --look=name:Cy,suit_color:navy "$@"
for pid in "${PIDS[@]}"; do wait "$pid" 2>/dev/null || true; done
wait "$BODIES_PID" || STATUS=$?

grep -E "^(PASS|FAIL|  )" "$LOG_DIR/bodies.log" || true
[ "$STATUS" -eq 0 ] || fail "look_test.gd exited with status $STATUS"
grep -q "^PASS" "$LOG_DIR/bodies.log" || fail "look_test.gd didn't finish"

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
for name in host client late; do
	expect "$name" 1 "name:Ann,.*suit_color:brick" "the host"
	expect "$name" "$CLIENT" "name:Bo,.*suit_color:navy" "the client"
	expect "$name" "$LATE" "name:Cy,.*suit_color:teal" "the late joiner"
done
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
echo "PASS: host fixed a bad look and a suit clash, ignored a look for someone else's player,"
echo "      and host, client and late joiner agree on all three looks."
rm -rf "$LOG_DIR"
