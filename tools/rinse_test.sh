#!/usr/bin/env bash
# Headless check of the game of timing at the rinse pump (scripts/ship/rinse_pump.gd)
# aboard the Jerry-Rig. tools/rinse_test.gd plays every part:
#   host   puts a spent cartridge in the cradle, and pumps last, until it's clean.
#   one    pushes in the green and outside it, alone, with the hose held, let go again and
#          held by a player who leaves, and in zero-g while gripping. Every push must have
#          the result this peer's own gauge showed, with simulated latency too. Lies to the
#          host about the green and the time. Then looks away, moves away, has its input
#          locked and blacks out, each of which ends it and keeps the rinses.
#   two    holds the hose steady, lets go, holds it again, and leaves with it in hand.
#   late   joins while one pumps and two holds the hose, sees both, and pumps later.
# The needle must swing at the same time on every peer, within the lag of the player at the
# pump, and the numbers must add up to about 20 s done well and 45 s done badly.
#
# Pass --latency=MS to run it with simulated delay, and --world=jerry_rig_v2 for the new ship
# (default is the current Jerry-Rig).
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export PORT="${PORT:-24960}"
LOG_DIR="$(mktemp -d)"
WATCHDOG_S=150
EXTRA_ARGS=("$@")
[[ " $* " == *" --world="* ]] || EXTRA_ARGS+=(--world=jerry_rig)
LAG_MS=0
for arg in "$@"; do
	case "$arg" in --latency=*) LAG_MS="${arg#--latency=}" ;; esac
done
PIDS=()
fail() {
	kill "${PIDS[@]}" 2>/dev/null || true
	grep -HE "^(FAIL|  FAILED)" "$LOG_DIR"/*.log || true
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
run() {  # run ROLE: one headless instance logging to ROLE.log
	: >"$LOG_DIR/$1.log"
	ROLE="$1" "$GODOT" --headless --path . -s res://tools/rinse_test.gd -- --no-contract-scripts \
		${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$1.log" 2>&1 &
	PIDS+=($!)
}
DEADLINE=$((SECONDS + WATCHDOG_S))
wait_for() {  # wait_for PATTERN: until a line of the host's log matches
	until grep -qE "$1" "$LOG_DIR/host.log"; do
		kill -0 "${PIDS[0]}" 2>/dev/null || fail "the host ended before: $1"
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "the host didn't get to this: $1"
		sleep 0.2
	done
}
run host
wait_for "^\[net\] hosting"
run one
run two
wait_for "^CHECK start the late joiner"
run late
for i in 0 1 2 3; do
	while kill -0 "${PIDS[$i]}" 2>/dev/null; do
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "an instance was still running after $WATCHDOG_S s"
		sleep 0.5
	done
	wait "${PIDS[$i]}" || fail "instance $i (host, one, two, late) failed"
done
for role in host one two late; do
	grep -q "^PASS" "$LOG_DIR/$role.log" || fail "$role didn't finish"
	[ "$role" = two ] || [ "$(grep "^FINAL" "$LOG_DIR/$role.log" | tr -d '\r')" = "FINAL fresh, pump 0, hose 0" ] || fail "$role ended with something else"
done
[ "$(grep -c "^CHECK ended by" "$LOG_DIR/one.log")" -eq 5 ] || fail "not everything ended the pumping"
swing() { grep "^SWING" "$LOG_DIR/$1.log" | tr -d '\r'; }
ZERO="$(swing host | awk '{ print $3 }')"
for role in one two late; do
	[ "$(swing "$role" | cut -d' ' -f4-)" = "$(swing host | cut -d' ' -f4-)" ] || fail "$role has another swing than the host: $(swing "$role")"
	OFF=$(($(swing "$role" | awk '{ print $3 }') - ZERO))
	[ "${OFF#-}" -le $((LAG_MS + 150)) ] || fail "$role's needle is $OFF ms off the host's"
done
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
echo "PASS: a push in the green rinses and one outside doesn't, as the player's own gauge showed it;"
echo "      a second player's hand on the hose widens the green until they let go or leave; looking"
echo "      away, moving away, a locked input and a blackout end it and keep the rinses; the host,"
echo "      two clients and a late joiner have the same needle, green and cartridge"
rm -rf "$LOG_DIR"
