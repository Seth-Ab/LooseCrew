#!/usr/bin/env bash
# Headless check: a host and a bot client connect, each sees both players,
# and the host sees the client's player move (M0). The client bot then picks
# up the tank, releases it, picks it up again, puts it in the socket, asks
# the host to turn gravity off, then takes the tank out, lets it drift and catches a rail. The
# host must confirm each step and the client must see the result (M1 network
# paths). It runs in the M1 test room (--world=test_room). Pass --latency=MS
# to run it with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24599}"
LOG_DIR="$(mktemp -d)"

"$GODOT" --headless --path . --quit-after 2600 -- --host --port="$PORT" --world=test_room --log-players "$@" \
	>"$LOG_DIR/host.log" 2>&1 &
HOST_PID=$!
sleep 1
"$GODOT" --headless --path . --quit-after 2000 -- --join=127.0.0.1 --port="$PORT" --world=test_room --bot-items --log-players "$@" \
	>"$LOG_DIR/client.log" 2>&1 &
CLIENT_PID=$!
wait "$CLIENT_PID" "$HOST_PID" || true

fail() { echo "FAIL: $1 (logs in $LOG_DIR)"; exit 1; }

grep -q "connected as peer" "$LOG_DIR/client.log" || fail "client never connected"
CLIENT_ID="$(sed -n 's/.*connected as peer \([0-9]*\).*/\1/p' "$LOG_DIR/client.log" | head -1)"
grep -q "\[player\] ready 1 (local=false)" "$LOG_DIR/client.log" || fail "client never saw the host's player"
grep -q "\[player\] ready $CLIENT_ID (local=true)" "$LOG_DIR/client.log" || fail "client's own player never spawned"
grep -q "\[player\] ready $CLIENT_ID (local=false)" "$LOG_DIR/host.log" || fail "host never saw the client's player"
POSITIONS="$(grep "player $CLIENT_ID at" "$LOG_DIR/host.log" | sed 's/.* at //' | sort -u | wc -l | tr -d ' ')"
[ "$POSITIONS" -ge 3 ] || fail "host didn't see the client's player move (only $POSITIONS distinct positions)"
grep -q "\[item\] Tank1 -> held by $CLIENT_ID" "$LOG_DIR/host.log" || fail "host never gave the tank to the client"
[ "$(grep -c "\[item\] Tank1 -> loose" "$LOG_DIR/host.log")" -ge 2 ] || fail "host didn't see both releases"
grep -q "\[item\] Tank1 -> secured in TankSocket" "$LOG_DIR/host.log" || fail "host never secured the tank"
grep -q "item Tank1 at .*secured in TankSocket" "$LOG_DIR/client.log" || fail "client never saw the tank secured"
grep -q "\[game\] gravity off" "$LOG_DIR/host.log" || fail "host never turned gravity off"
grep -q "\[game\] gravity off" "$LOG_DIR/client.log" || fail "client never saw gravity turn off"
grep -q "\[player\] $CLIENT_ID gripped rail" "$LOG_DIR/client.log" || fail "client bot never caught the rail"
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR/host.log" "$LOG_DIR/client.log"; then
	fail "errors in logs"
fi

echo "PASS: client $CLIENT_ID connected, both players spawned on both sides, host saw $POSITIONS positions,"
echo "      tank picked up, released, secured and drifting, gravity off on both, rail caught."
rm -rf "$LOG_DIR"
