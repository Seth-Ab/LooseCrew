#!/usr/bin/env bash
# Headless M0 check: a host and a bot client connect, each sees both players,
# and the host sees the client's player move. Pass --latency=MS to run it
# with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24599}"
LOG_DIR="$(mktemp -d)"

"$GODOT" --headless --path . --quit-after 600 -- --host --port="$PORT" --log-players "$@" \
	>"$LOG_DIR/host.log" 2>&1 &
HOST_PID=$!
sleep 1
"$GODOT" --headless --path . --quit-after 480 -- --join=127.0.0.1 --port="$PORT" --bot "$@" \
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
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR/host.log" "$LOG_DIR/client.log"; then
	fail "errors in logs"
fi

echo "PASS: client $CLIENT_ID connected, both players spawned on both sides, host saw $POSITIONS positions."
rm -rf "$LOG_DIR"
