#!/usr/bin/env bash
# Headless check of the shop aboard the Jerry-Rig v2, or with --world=jerry_rig the first
# one (Shop, the contract terminal's third
# page). tools/shop_test.gd plays every part, and trips run at 60x.
#   host    flies the recycler job to the depot and gets paid, buys at the same time as the
#           client, runs a thruster it bought, stands where a new one goes, saves and
#           restores everything, pays for gas on the way to Old Relay, and is towed from
#           there twice, the second time with too little money.
#   client  works the shop with the terminal's keys: nothing to buy at Berth 9 or on the
#           way, a thruster that's too dear, then the second fuel cell, several times at
#           once, and gas for it with no money left.
#   late    joins with a fuel cell and a thruster bought.
#   paint-* aboard the Jerry-Rig v2, on PORT + 2: the host, a client at the terminal and a
#           late joiner buy paint, are refused when it's too dear, switch back for free and
#           end with the same paint on the hull.
#   soak    alone, meanwhile, on PORT + 1: 400 voyages with random jobs, purchases,
#           thrusters, leaks and empty pockets. The ship must always be able to go on.
# Every peer must end with the same funds, upgrades, engines and page.
#
# The paint is always bought aboard the v2. Pass --latency=MS to run it with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export PORT="${PORT:-24820}"
LOG_DIR="$(mktemp -d)"
WATCHDOG_S=200
WORLD=jerry_rig_v2
EXTRA_ARGS=()
for arg in "$@"; do
	case "$arg" in
		--world=*) WORLD="${arg#--world=}" ;;
		*) EXTRA_ARGS+=("$arg") ;;
	esac
done
PIDS=()
fail() {
	kill "${PIDS[@]}" 2>/dev/null || true
	grep -HE "^(FAIL|  FAILED)" "$LOG_DIR"/*.log | head -40 || true
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
run() {  # run ROLE [ARGS...]: one headless instance logging to ROLE.log
	local role="$1"; shift
	: >"$LOG_DIR/$role.log"
	ROLE="$role" "$GODOT" --headless --path . -s res://tools/shop_test.gd -- --no-contract-scripts --world="$WORLD" "$@" \
		${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$role.log" 2>&1 &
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
run host --contracts=recycler,soup,goats
PORT=$((PORT + 1)) run soak
PORT=$((PORT + 2)) run paint-host --world=jerry_rig_v2
wait_for "^\[net\] hosting"
run client
until grep -q "^\[net\] hosting" "$LOG_DIR/paint-host.log"; do
	[ "$SECONDS" -lt "$DEADLINE" ] || fail "the paint host didn't start"
	sleep 0.2
done
PORT=$((PORT + 2)) run paint-client --world=jerry_rig_v2
wait_for "^CHECK start the late joiner"
run late
until grep -q "^CHECK start the late joiner" "$LOG_DIR/paint-host.log"; do
	[ "$SECONDS" -lt "$DEADLINE" ] || fail "the paint host didn't get to its late joiner"
	sleep 0.2
done
PORT=$((PORT + 2)) run paint-late --world=jerry_rig_v2
for i in "${!PIDS[@]}"; do
	while kill -0 "${PIDS[$i]}" 2>/dev/null; do
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "an instance was still running after $WATCHDOG_S s"
		sleep 0.5
	done
	wait "${PIDS[$i]}" || fail "instance $i (host, soak, paint-host, client, paint-client, late, paint-late) failed"
done
for role in host client late soak paint-host paint-client paint-late; do
	grep -q "^PASS" "$LOG_DIR/$role.log" || fail "$role didn't finish"
done
H="$LOG_DIR/host.log"
# What the host wouldn't sell, by who asked and why, and what the client bought.
diff - <(sed -n 's/^\(\[shop\] no .*\)/\1/p' "$H" | tr -d '\r') <<END || fail "the host refused other things than expected (<)"
[shop] no fuel_cell_2: it isn't sold here
[shop] no gas: the ship is on its way
[shop] no standard: the ship is on its way
[shop] no standard: it costs 500 cr and the crew has 400
[shop] no fuel_cell_2: already fitted
[shop] no fuel_cell_2: already fitted
[shop] no fuel_cell_2: already fitted
END
[ "$(grep -c "^\[shop\] sold fuel_cell_2 for 400 cr" "$H")" -eq 1 ] || fail "the fuel cell wasn't sold exactly once"
[ "$(grep -c "^\[terminal\] denied .* a purchase" "$H")" -eq 1 ] || fail "the late joiner bought from afar"
# Each client hears of every change of the funds since it joined, and none is below zero.
money() { sed -n 's/^\(\[funds\] .*\)/\1/p' "$1" | tr -d '\r'; }
diff <(echo "[funds] 0 cr"; money "$H") <(money "$LOG_DIR/client.log") || fail "the client's funds aren't the host's (<)"
if grep -E "^\[funds\] -" "$LOG_DIR"/*.log; then fail "funds below zero"; fi
for role in client late; do
	diff <(grep "^FINAL" "$H") <(grep "^FINAL" "$LOG_DIR/$role.log") || fail "$role ended with something else than the host (<)"
done
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
echo "PASS: a crew earned money, bought a fuel cell and a thruster at the terminal, and used them, the same on every peer"
echo "      refused with a reason when too dear, already fitted, not sold there, on the way and before the pay; never sold twice for the same money"
echo "      gas and tows cost what they should, and what's left when there's less; what was bought comes back from a save"
echo "      aboard the Jerry-Rig v2 a client and the host bought paint, and a late joiner saw the same hull"
echo "      $(sed -n 's/^CHECK \([0-9]* voyages.*\)/\1/p' "$LOG_DIR/soak.log" | tr -d '\r'), and never stuck"
rm -rf "$LOG_DIR"
