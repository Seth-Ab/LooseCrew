#!/usr/bin/env bash
# Headless check of the start screen (scripts/ui/main_menu.gd), aboard the Jerry-Rig v2 and
# worked by its own buttons. Two parts run at the same time (tools/start_test.gd):
#   saves  one game alone, with a folder of saves: a new crew gets a file of its own, the list
#          has everyone's names, the ship, the place, the funds and the date, cut-off, newer,
#          senseless and interrupted saves are in it and do no harm, the right one is resumed,
#          and one is deleted only after asking.
#   crew   (on PORT + 1, and nobody on PORT + 2) the Captain makes a crew. A client types the address and gets aboard,
#          and all see who the Captain is. A second one with the client's crew id is refused,
#          back on the page with the reason, and gets aboard as itself. A fourth finds nobody
#          at another port, and the address is remembered. Then the Captain leaves.
# No log may hold a crew id. Pass --latency=MS to run it with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
FIRST_PORT="${PORT:-24900}"
LOG_DIR="$(mktemp -d)"
FILES="$LOG_DIR"
if command -v cygpath >/dev/null; then FILES="$(cygpath -m "$LOG_DIR")"; fi
WATCHDOG_S=90
ROLES=(saves captain client twin lost)
PIDS=()
fail() {
	kill "${PIDS[@]}" 2>/dev/null || true
	grep -HE "^(FAIL|  FAILED)" "$LOG_DIR"/*.log | cut -c1-800 | head -30 || true
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
run() {  # run ROLE PORT ID ARGS...: one headless game, with the start screen showing
	local role="$1" port="$2" id="$3"; shift 3
	ROLE="$role" FOLDER="$FILES" "$GODOT" --headless --path . -s res://tools/start_test.gd -- --port="$port" \
		--crew-id-file="$FILES/$id.id" --settings="$FILES/$role.json" "$@" >"$LOG_DIR/$role.log" 2>&1 &
	PIDS+=($!)
}
mkdir "$LOG_DIR/saves" "$LOG_DIR/crew"
run saves "$FIRST_PORT" saves --save="$FILES/saves/crew.save" --look=name:Rook "$@"
run captain "$((FIRST_PORT + 1))" captain --save="$FILES/crew/crew.save" --look=name:Rook "$@"
run client "$((FIRST_PORT + 1))" client --look=name:Moss "$@"
run twin "$((FIRST_PORT + 1))" twin --look=name:Bo "$@"
run lost "$((FIRST_PORT + 2))" lost "$@"
for i in "${!ROLES[@]}"; do
	while kill -0 "${PIDS[$i]}" 2>/dev/null; do
		[ "$SECONDS" -lt "$WATCHDOG_S" ] || fail "${ROLES[$i]} was still running after $WATCHDOG_S s"
		sleep 0.2
	done
	wait "${PIDS[$i]}" || fail "${ROLES[$i]} failed"
	grep -q "^PASS" "$LOG_DIR/${ROLES[$i]}.log" || fail "${ROLES[$i]} didn't finish"
done
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then fail "errors in logs"; fi
for id in "$LOG_DIR"/*.id; do
	if grep -lF "$(tr -d '\r\n' <"$id")" "$LOG_DIR"/*.log; then fail "a log holds a whole crew id"; fi
done
echo "PASS: crews were made, resumed and deleted from the list, with broken saves in it that did no harm"
echo "      a client joined by address and saw who the Captain is, and a refused or unanswered one was told why"
rm -rf "$LOG_DIR"
