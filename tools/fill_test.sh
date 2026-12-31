#!/usr/bin/env bash
# Headless check of the air store's filling station aboard the Jerry-Rig v2
# (tools/fill_test.gd). A client puts an empty air tank in the cradle and opens the valve with
# E, a second client joins while it fills, and all three agree on the valve and the tank's
# level until it's full, FILL_S later. It's worn and breathed from. The valve is refused, with
# a reason, over an empty cradle, for a full tank and while the oxygen recycler is down.
# Shutting it, a recycler that fails and taking the tank out each stop it, and the tank keeps
# its air. Meanwhile another game (on PORT + 1) quits with a tank filling in the cradle and is
# hosted again: the tank is back with its level and the valve shut. Pass --latency=MS for
# simulated delay. Uses PORT and PORT + 1.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
FIRST_PORT="${PORT:-24980}"
LOG_DIR="$(mktemp -d)"
# Windows programs need a drive path.
FILES="$LOG_DIR"
if command -v cygpath >/dev/null; then FILES="$(cygpath -m "$LOG_DIR")"; fi
WATCHDOG_S=120
EXTRA_ARGS=("$@")
PIDS=()
fail() {
	kill "${PIDS[@]}" 2>/dev/null || true
	grep -hE "^(FAIL|  FAILED)" "$LOG_DIR"/*.log || true
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
DEADLINE=$((SECONDS + WATCHDOG_S))
run() {  # run ROLE PORT ARGS...
	local role="$1" port="$2"
	shift 2
	ROLE="$role" GO="$LOG_DIR/go" PORT="$port" "$GODOT" --headless --path . -s res://tools/fill_test.gd -- --world=jerry_rig_v2 \
		"$@" ${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$role.log" 2>&1 &
	PIDS+=($!)
}
stuck() {  # One that gave up leaves the others waiting for it.
	grep -hE "^  FAILED: [a-z]+: waited for" "$LOG_DIR"/*.log >/dev/null
}
wait_for() {  # wait_for PATTERN FILE: until a line of that log matches
	until grep -qE "$1" "$LOG_DIR/$2.log"; do
		! stuck || fail "somebody gave up before: $1"
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "didn't get to this: $1"
		sleep 0.1
	done
}
ends() {  # ends PID NAME: waits for it, and it must have passed
	while kill -0 "$1" 2>/dev/null; do
		! stuck || fail "somebody gave up"
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "$2 is still running"
		sleep 0.1
	done
	wait "$1" || fail "$2 failed"
	grep -q "^PASS" "$LOG_DIR/$2.log" || fail "$2 didn't finish"
}
run host "$FIRST_PORT"
run save "$((FIRST_PORT + 1))" --save="$FILES/crew.save" --crew-id-file="$FILES/crew.id"
wait_for "^\[net\] hosting" host
run client "$FIRST_PORT"
run late "$FIRST_PORT"
ends "${PIDS[1]}" save
run resume "$((FIRST_PORT + 1))" --save="$FILES/crew.save" --crew-id-file="$FILES/crew.id"
wait_for "^CHECK start the late joiner" host
touch "$LOG_DIR/go"
ends "${PIDS[4]}" resume
ends "${PIDS[2]}" client
ends "${PIDS[3]}" late
ends "${PIDS[0]}" host

saved="$(sed -n 's/^SAVED //p' "$LOG_DIR/save.log" | tr -d '\r')"
resumed="$(sed -n 's/^RESUMED //p' "$LOG_DIR/resume.log" | tr -d '\r')"
awk -v a="$saved" -v b="$resumed" 'BEGIN { exit !(a != "" && b != "" && b - a < 0.02 && a - b < 0.02) }' \
	|| fail "quit with ${saved:-nothing} in the tank and came back with ${resumed:-nothing}"
# The level each client showed, beside the host's at the same moment (one clock, one computer).
for role in client late; do
	awk -v who="$role" '
		$1 != "AIR" { next }
		FNR == NR { at[++n] = $2; air[n] = $3; next }
		{
			while (i < n - 1 && at[i + 1] < $2) i++
			if (i < 1 || $2 > at[n]) next
			want = air[i] + (air[i + 1] - air[i]) * ($2 - at[i]) / (at[i + 1] - at[i])
			off = $3 > want ? $3 - want : want - $3
			if (off > most) most = off
			seen++
		}
		END {
			printf "  the %s was at most %.1f points off the host, in %d looks\n", who, most * 100, seen
			exit !(seen >= 50 && most < 0.03)
		}' "$LOG_DIR/host.log" "$LOG_DIR/$role.log" || fail "the $role saw another level than the host"
done
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
echo "PASS: the filling station fills an air tank, stops as it should and says why it won't, the same on every peer and after quitting"
rm -rf "$LOG_DIR"
