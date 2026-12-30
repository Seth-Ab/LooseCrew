#!/usr/bin/env bash
# Headless check that every player draws the recycler cartridges and the customer's crate the
# same, aboard the Jerry-Rig v2. tools/item_looks_test.gd plays every part: the host puts them
# through four stages (cartridges fresh, spent, rinsed 1, 3, 5 and 9 times, clean again, the
# customer's, and theirs once it's the crew's; the crate sealed, open and empty), a client sees
# each change, and a late joiner comes in at each of the first three. What they draw is read
# from the meshes.
#
# Pass --latency=MS to run it with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export PORT="${PORT:-24990}"
LOG_DIR="$(mktemp -d)"
DEADLINE=$((SECONDS + 150))
PIDS=()
fail() {
	kill "${PIDS[@]}" 2>/dev/null || true
	grep -HE "^(FAIL|  FAILED)" "$LOG_DIR"/*.log || true
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
run() {  # run ROLE: one headless instance logging to ROLE.log
	: >"$LOG_DIR/$1.log"
	ROLE="$1" "$GODOT" --headless --path . -s res://tools/item_looks_test.gd -- --world=jerry_rig_v2 \
		--no-contract-scripts "${@:2}" >"$LOG_DIR/$1.log" 2>&1 &
	PIDS+=($!)
}
wait_for() {  # wait_for PATTERN: until a line of the host's log matches
	until grep -qE "$1" "$LOG_DIR/host.log"; do
		kill -0 "${PIDS[0]}" 2>/dev/null || fail "the host ended before: $1"
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "the host didn't get to this: $1"
		sleep 0.2
	done
}
ROLES=(host client late1 late2 late3)
run host "$@"
wait_for "^\[net\] hosting"
run client "$@"
for i in 1 2 3; do
	wait_for "^CHECK start late$i"
	run "late$i" "$@"
done
for i in "${!ROLES[@]}"; do
	while kill -0 "${PIDS[$i]}" 2>/dev/null; do
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "${ROLES[$i]} was still running after 150 s"
		sleep 0.2
	done
	wait "${PIDS[$i]}" || fail "${ROLES[$i]} failed"
	grep -q "^PASS" "$LOG_DIR/${ROLES[$i]}.log" || fail "${ROLES[$i]} didn't finish"
done
# Who saw how many of the four stages.
[ "$(cd "$LOG_DIR" && for role in "${ROLES[@]}"; do grep -c "^CHECK saw stage" "$role.log"; done | paste -sd' ' -)" = "4 4 4 3 2" ] \
	|| fail "somebody missed a stage"
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
echo "PASS: the host, a client and three late joiners draw the same cartridges (fresh, spent, rinsed"
echo "      in steps, the customer's) and the same crate (sealed, open, empty)"
rm -rf "$LOG_DIR"
