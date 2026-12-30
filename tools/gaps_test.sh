#!/usr/bin/env bash
# Headless check of how a crewmate is drawn over a bad connection. A client (--bot-pace)
# walks the length of the test room into its far wall, over and over, and asks for a new
# suit number twice a second. The host (tools/gaps_test.gd) watches. Between them is
# tools/slow_link.gd, which loses and delays ENet's own packets. Two sessions run side by
# side, on PORT and PORT + 2, with their relays on the port after each:
#   gaps  Nothing comes for 0.3 s out of every 0.75 s. The client must not freeze and
#         jump, or be carried on into the wall. A lap takes 5.5 s, so over three of them a
#         gap comes just as the client gets to the wall.
#   slow  3% of packets are lost, and for 4 s the link carries less than what's sent, so
#         packets come up to 3 s late. The session must last, the reliable requests must
#         come, and all must be back to normal 8 s later. (It holds packets back rather
#         than drop them, because a request that's lost a few times in a row can take ENet
#         over 10 s.) Then the host's simulated delay goes up by 300 ms and back down, and
#         Network.pings_ms must show each within 6 s: that's three answers, and two lost.
# Pass --latency=MS to run both with simulated delay as well.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24671}"
LOG_DIR="$(mktemp -d)"
fail() { echo "FAIL: $1 (logs in $LOG_DIR)"; exit 1; }
EXTRA_ARGS=("$@")

session() {  # session NAME PORT LIMITS LINK...: exits with the watcher's status
	local name="$1" port="$2" limits="$3" status=0 link host client; shift 3
	"$GODOT" --headless --path . -s res://tools/slow_link.gd -- --listen="$((port + 1))" --to="$port" "$@" \
		>"$LOG_DIR/$name.link.log" 2>&1 &
	link=$!
	GAPS="$limits" "$GODOT" --headless --path . -s res://tools/gaps_test.gd -- --host --port="$port" \
		--world=test_room ${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$name.host.log" 2>&1 &
	host=$!
	sleep 1.5
	"$GODOT" --headless --max-fps 60 --path . -- --join=127.0.0.1 --port="$((port + 1))" --world=test_room \
		--bot-pace --quit-on-end ${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$name.client.log" 2>&1 &
	client=$!
	wait "$host" || status=$?
	wait "$client" || true
	wait "$link" || true  # It stops soon after the client.
	return "$status"
}
session gaps "$PORT" "watch=20,max-freeze=0.1,max-speed=13,max-wait=1.5" --delay=5 --cut=300 --every=750 &
GAPS_PID=$!
session slow "$((PORT + 2))" "watch=27,settled=17,max-freeze=0.1,max-speed=13,max-wait=1.5,max-ping-wait=6" \
	--delay=20 --loss=3 --rate=8000 --queue=60000 --slow-from=5 --slow-until=9 &
SLOW_PID=$!
STATUS=0
wait "$GAPS_PID" || STATUS=1
wait "$SLOW_PID" || STATUS=1

for name in gaps slow; do
	sed -n "s/^  \([0-9]* frames\)/      $name: \1/p;s/^  \(the ping .*\)/      $name: \1/p;s/^FAIL: /      $name: FAILED: /p" "$LOG_DIR/$name.host.log"
done
[ "$STATUS" -eq 0 ] || fail "a crewmate isn't drawn as it should be over a bad connection"
grep -q "^PASS" "$LOG_DIR/gaps.host.log" && grep -q "^PASS" "$LOG_DIR/slow.host.log" || fail "gaps_test.gd didn't finish"
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.host.log "$LOG_DIR"/*.link.log; then
	fail "errors in logs"
fi
echo "PASS: a crewmate keeps moving through gaps, a slow connection recovers, and the ping follows a lasting change"
rm -rf "$LOG_DIR"
