#!/usr/bin/env bash
# Headless check of a full crew: a host and five clients in the test room, which has six
# start points. tools/six_test.gd plays every part. Each of the six must see the other five,
# in six suit colors though all want the same one, started in six places, walking, and
# handing the tank all the way round with E. A seventh is refused and told that the ship is
# full. Then one leaves and another joins: it finds gravity off and the tank in the host's
# hand, starts where nobody is, and the tank goes round once more. The host says what it
# sends per second meanwhile, which must fit a home upload.
# At the same time, on PORT + 1, a fifth player is refused aboard the Jerry-Rig, which has
# four start points.
# Pass --latency=MS to run it with simulated delay. FPS=N changes the frame rate (60), which
# is what most of the sending goes by.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export PORT="${PORT:-24980}"
FPS="${FPS:-60}"
LOG_DIR="$(mktemp -d)"
export REFUSED="$LOG_DIR/refused"
WATCHDOG_S=120
EXTRA_ARGS=("$@")
FULL="session ended: The ship is full"
PIDS=()
SHIP_PIDS=()
trap 'kill ${PIDS[@]+"${PIDS[@]}"} ${SHIP_PIDS[@]+"${SHIP_PIDS[@]}"} 2>/dev/null || true' EXIT
fail() {
	grep -HE "^(FAIL|  FAILED)" "$LOG_DIR"/*.log || true
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
DEADLINE=$((SECONDS + WATCHDOG_S))
wait_for() {  # wait_for NAME TEXT: until NAME.log has TEXT
	until grep -qF "$2" "$LOG_DIR/$1.log" 2>/dev/null; do
		! grep -qE "^FAIL" "$LOG_DIR"/*.log || fail "a player gave up before $1 logged '$2'"
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "$1 never logged '$2'"
		sleep 0.1
	done
}
run() {  # run ROLE: one of the crew, logging to ROLE.log
	ROLE="$1" "$GODOT" --headless --max-fps "$FPS" --path . -s res://tools/six_test.gd -- --world=test_room \
		--look="number:$1,suit_color:brick" ${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$1.log" 2>&1 &
	PIDS+=($!)
}
ship() {  # ship NAME PORT WORLD ARGS...: a player with no part to play
	local name="$1" port="$2" world="$3"; shift 3
	"$GODOT" --headless --max-fps "$FPS" --path . -- --port="$port" --world="$world" --log-players "$@" \
		${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$name.log" 2>&1 &
	SHIP_PIDS+=($!)
}
check_refused() {  # check_refused NAME: it was told that the ship is full, and never got in
	wait_for "$1" "after session end"
	grep -qF "$FULL" "$LOG_DIR/$1.log" || fail "$1 wasn't told that the ship is full"
	grep -q "after session end: 0 players, 0 items, menu shown" "$LOG_DIR/$1.log" || fail "$1 isn't back at the menu"
	! grep -qE "connected as peer|player [0-9]+ at" "$LOG_DIR/$1.log" || fail "$1 got aboard a full ship"
}

run 0
ship ship-host "$((PORT + 1))" jerry_rig --host
wait_for 0 "[net] hosting"
for role in 1 2 3 4 5; do run "$role"; done
wait_for ship-host "spawned player 1"
for name in ship-1 ship-2 ship-3; do ship "$name" "$((PORT + 1))" jerry_rig --join=127.0.0.1; done
for name in ship-1 ship-2 ship-3; do wait_for "$name" "player 1 at"; done
ship ship-fifth "$((PORT + 1))" jerry_rig --join=127.0.0.1 --quit-on-end
check_refused ship-fifth
[ "$(grep -c "refused peer .*: full" "$LOG_DIR/ship-host.log")" -eq 1 ] || fail "the Jerry-Rig's host didn't refuse the fifth once"
[ "$(grep -c "spawned player" "$LOG_DIR/ship-host.log")" -eq 4 ] || fail "the Jerry-Rig didn't take four"
# Look for errors before the kill, because an instance that's killed logs leaks.
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/ship-*.log; then
	fail "errors in the Jerry-Rig's logs"
fi
kill "${SHIP_PIDS[@]}" 2>/dev/null || true
wait "${SHIP_PIDS[@]}" 2>/dev/null || true
SHIP_PIDS=()

wait_for 0 "CHECK start the seventh"
ship seventh "$PORT" test_room --join=127.0.0.1 --quit-on-end
check_refused seventh
touch "$REFUSED"
wait_for 0 "CHECK start the sixth again"
run 6
for i in 0 1 2 3 4 5 6; do
	while kill -0 "${PIDS[$i]}" 2>/dev/null; do
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "$i was still running after $WATCHDOG_S s"
		sleep 0.2
	done
	wait "${PIDS[$i]}" || fail "player $i failed"
	grep -q "^PASS" "$LOG_DIR/$i.log" || fail "player $i didn't finish"
done
[ "$(grep -c "refused peer .*: full" "$LOG_DIR/0.log")" -eq 1 ] || fail "the host didn't refuse the seventh once"
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/[0-6].log "$LOG_DIR"/seventh.log; then
	fail "errors in logs"
fi
echo "PASS: six players in six suits and six places see each other walk and hand the tank round;"
echo "      a seventh, and a fifth aboard the Jerry-Rig, are told that the ship is full;"
echo "      one leaves, and the next finds everything as it is and takes part;"
echo "      the host $(sed -n 's/^SENT/sent/p' "$LOG_DIR/0.log" | tr -d '\r')"
rm -rf "$LOG_DIR"
