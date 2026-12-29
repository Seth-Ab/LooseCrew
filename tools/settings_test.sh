#!/usr/bin/env bash
# Headless check of the settings (Settings) and their screen (SettingsMenu), in
# the M1 test room. It never touches the player's own settings file.
#
# In one process: bad files and values become defaults, every setting is saved
# and read back, a new window mode or resolution goes back unless it's kept, each
# tab resets, and the menus, HUD and crew locker fit the screen at the smallest
# and biggest UI scale. Then a host and a client: the client opens the settings
# while walking and while gripping. Its keys must do nothing, its grip must
# hold, and the host must see it where it is.
# Pass --latency=MS to run the session part with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export PORT="${PORT:-24640}"
LOG_DIR="$(mktemp -d)"
fail() { echo "FAIL: $1 (logs in $LOG_DIR)"; exit 1; }

run() {  # run ROLE ARGS...: one headless instance logging to ROLE.log
	local role="$1"; shift
	ROLE="$role" "$GODOT" --headless --path . -s res://tools/settings_test.gd -- --world=test_room "$@" \
		>"$LOG_DIR/$role.log" 2>&1
}
run values --settings="$LOG_DIR/settings.json" & VALUES_PID=$!
run host "$@" & HOST_PID=$!
sleep 1
run client "$@" & CLIENT_PID=$!
FAILED=""
wait "$VALUES_PID" || FAILED="$FAILED values"
wait "$CLIENT_PID" || FAILED="$FAILED client"
wait "$HOST_PID" || FAILED="$FAILED host"

grep -hE "^(FAIL|  FAILED)" "$LOG_DIR"/*.log || true
[ -z "$FAILED" ] || fail "failed:$FAILED"
for role in values client; do
	grep -q "^PASS" "$LOG_DIR/$role.log" || fail "$role didn't finish"
done
for what in walk grip; do
	AT="$(sed -n "s/^CHECK \($what .*\)/\1/p" "$LOG_DIR/client.log" | tr -d '\r')"
	[ -n "$AT" ] || fail "the client never checked its $what"
	tr -d '\r' <"$LOG_DIR/host.log" | grep -qxF "SEEN $AT" || fail "the host never saw the client's $AT"
done
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
echo "PASS: settings are saved, checked and reset, an unconfirmed window mode goes back, every"
echo "      screen fits, and a client with the settings open stays put, as the host sees it."
rm -rf "$LOG_DIR"
