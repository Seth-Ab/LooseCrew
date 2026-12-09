#!/usr/bin/env bash
# Headless join-in-progress and disconnect check, with a host and three bot
# clients. The host bot turns gravity off, then holds the tank, secures it in
# the socket, and finally lets it drift. One client joins during each of those
# states and must see the host's state and position for the tank, and gravity
# off. The last joiner picks up the drifting tank and quits while holding it.
# The host must turn the tank loose and the other clients must see that.
# Then the host quits, and both remaining clients must end their sessions
# cleanly: back to the menu, players and items freed, no script errors.
# The host runs with --jetpack, so every joiner's spawn data must give the
# host's player and its own a jetpack.
# It runs in the M1 test room (--world=test_room). Pass --latency=MS to run it
# with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24601}"
LOG_DIR="$(mktemp -d)"
# Seconds after the host starts. They line up with the "host" steps in
# scripts/player/player.gd: held 1.5-16, secured 8.5-16, drifting from 17,
# host quits at 32 (all from the host player's spawn, ~0.5 s after launch).
JOIN_HELD_AT=4
JOIN_SECURED_AT=10.5
JOIN_DRIFTING_AT=19
WATCHDOG_S=60

run() {  # run NAME ARGS...: start one headless instance logging to NAME.log
	local name="$1"; shift
	"$GODOT" --headless --path . -- --port="$PORT" --world=test_room --log-players "$@" ${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} \
		>"$LOG_DIR/$name.log" 2>&1 &
	PIDS+=($!)
}
EXTRA_ARGS=("$@")
PIDS=()
START=$(date +%s)
run host --host --bot-host --jetpack
sleep "$JOIN_HELD_AT"
run held --join=127.0.0.1 --quit-on-end
sleep "$(awk "BEGIN { print $JOIN_SECURED_AT - $JOIN_HELD_AT }")"
run secured --join=127.0.0.1 --quit-on-end
sleep "$(awk "BEGIN { print $JOIN_DRIFTING_AT - $JOIN_SECURED_AT }")"
run drifting --join=127.0.0.1 --bot-holder

( sleep "$WATCHDOG_S"; touch "$LOG_DIR/watchdog"; kill "${PIDS[@]}" 2>/dev/null ) &
WATCHDOG_PID=$!
for pid in "${PIDS[@]}"; do wait "$pid" || true; done
kill "$WATCHDOG_PID" 2>/dev/null || true
wait "$WATCHDOG_PID" 2>/dev/null || true

fail() { echo "FAIL: $1 (logs in $LOG_DIR)"; exit 1; }
[ ! -e "$LOG_DIR/watchdog" ] || fail "an instance was still running after ${WATCHDOG_S} s"
H="$LOG_DIR/host.log"

# after LINE FILE TEXT: does TEXT appear on or after line LINE of FILE? (Not
# `tail | grep -q`: with pipefail, grep quitting early can fail the pipe, and
# turn a match into a miss.)
after() {
	awk -v n="$1" -v text="$3" 'NR >= n && index($0, text) { found = 1 } END { exit !found }' "$2"
}
peer_id() {  # peer_id NAME: the peer id a client connected as
	sed -n 's/.*connected as peer \([0-9]*\).*/\1/p' "$LOG_DIR/$1.log" | head -1
}
# Item log lines as "t x y z state", from lines like
#   [main] item Tank1 at (x, y, z) (Tank: held by host) t=1764000000.123
items() {
	sed -n 's/.*item Tank1 at (\([^)]*\)) (Tank: \([^)]*\)) t=\(.*\)/\3 \1 \2/p' "$1" | tr -d ','
}
# near HOST_ITEMS "t x y z" TOLERANCE: is the point within TOLERANCE metres of
# where the host had the tank at time t (interpolated between host samples)?
near() {
	awk -v line="$2" -v tol="$3" '
		BEGIN { split(line, p, " ") }
		{ t[NR] = $1; x[NR] = $2; y[NR] = $3; z[NR] = $4 }
		END {
			for (i = 1; i < NR; i++) if (t[i] <= p[1] && p[1] <= t[i + 1]) break
			if (i >= NR) { print "no host sample around t=" p[1]; exit 1 }
			f = (p[1] - t[i]) / (t[i + 1] - t[i])
			dx = x[i] + (x[i + 1] - x[i]) * f - p[2]
			dy = y[i] + (y[i + 1] - y[i]) * f - p[3]
			dz = z[i] + (z[i + 1] - z[i]) * f - p[4]
			d = sqrt(dx * dx + dy * dy + dz * dz)
			printf "%.3f m", d
			exit (d <= tol ? 0 : 1)
		}' <<<"$1"
}

HOST_ITEMS="$(items "$H")"
REPORT=()
# The World/SpawnPoints markers in scenes/ship/test_room.tscn.
SPAWN_POINTS="-2 0.1 2  2 0.1 2  -2 0.1 4  2 0.1 4"
# A late joiner's first view: its own player at a spawn point, the tank in the
# host's state and position, and gravity off.
check_join() {  # check_join NAME EXPECTED_STATE TOLERANCE
	local log="$LOG_DIR/$1.log" first state dist id own
	grep -q "connected as peer" "$log" || fail "$1 joiner never connected"
	grep -q "\[game\] gravity off" "$log" || fail "$1 joiner didn't get gravity off"
	id="$(peer_id "$1")"
	own="$(sed -n "s/.*player $id at (\([^)]*\)).*/\1/p" "$log" | head -1 | tr -d ',')"
	awk -v p="$own" -v s="$SPAWN_POINTS" 'BEGIN {
		split(p, a, " "); n = split(s, b, " ")
		for (i = 1; i <= n; i += 3)
			if ((a[1]-b[i])^2 + (a[2]-b[i+1])^2 + (a[3]-b[i+2])^2 <= 0.3^2) exit 0
		exit 1 }' || fail "$1 joiner's own player started at ($own), not at a spawn point"
	first="$(items "$log" | head -1)"
	[ -n "$first" ] || fail "$1 joiner never saw the tank"
	state="$(cut -d' ' -f5- <<<"$first")"
	[ "$state" = "$2" ] || fail "$1 joiner first saw the tank as '$state', expected '$2'"
	dist="$(near "$HOST_ITEMS" "$first" "$3")" || fail "$1 joiner saw the tank $dist from the host's position"
	grep -q "\[player\] 1 has a jetpack" "$log" || fail "$1 joiner's spawn data didn't give the host a jetpack"
	grep -q "\[player\] $id has a jetpack" "$log" || fail "$1 joiner's spawn data didn't give it a jetpack"
	REPORT+=("$1 joiner: spawned at ($own) with a jetpack, tank '$state' $dist from host, gravity off")
}
check_join held "held by host" 0.1
check_join secured "secured in TankSocket" 0.05
check_join drifting "loose" 0.15

# The drifting joiner picks the tank up and quits holding it.
HOLDER="$(peer_id drifting)"
grep -q "\[item\] Tank1 -> held by $HOLDER" "$H" || fail "host never gave the tank to the holder $HOLDER"
LEFT_LINE="$(grep -n "peer disconnected: $HOLDER" "$H" | head -1 | cut -d: -f1)"
[ -n "$LEFT_LINE" ] || fail "host never saw the holder $HOLDER disconnect"
after "$LEFT_LINE" "$H" "[item] Tank1 -> loose" || fail "host didn't turn the tank loose when its holder left"
HOLDER_NAME="crew $((HOLDER % 1000))"
for name in held secured; do
	log="$LOG_DIR/$name.log"
	HELD_LINE="$(grep -n "(Tank: held by $HOLDER_NAME)" "$log" | head -1 | cut -d: -f1)"
	[ -n "$HELD_LINE" ] || fail "$name client never saw $HOLDER_NAME holding the tank"
	# The client's last view of the tank while the host was still logging it.
	last="$(tail -n +"$HELD_LINE" "$log" | items /dev/stdin \
		| awk -v end="$(tail -1 <<<"$HOST_ITEMS" | cut -d' ' -f1)" '$1 <= end' | tail -1)"
	[ "$(cut -d' ' -f5- <<<"$last")" = "loose" ] \
		|| fail "$name client still shows the tank as '$(cut -d' ' -f5- <<<"$last")' after the holder left"
	dist="$(near "$HOST_ITEMS" "$last" 0.1)" \
		|| fail "$name client shows the dropped tank $dist from the host's position"
	LAST_BLOCK="$(grep -n "player 1 at" "$log" | tail -1 | cut -d: -f1)"
	if after "$LAST_BLOCK" "$log" "player $HOLDER at"; then
		fail "$name client still has the holder's player after it left"
	fi
	REPORT+=("$name client: tank loose $dist from host after holder left, holder's player gone")
done

# The host quits; the remaining clients go back to the menu with nothing left over.
for name in held secured; do
	log="$LOG_DIR/$name.log"
	grep -q "session ended: The host ended the session." "$log" || fail "$name client's session didn't end when the host quit"
	grep -q "after session end: 0 players, 0 items, menu shown" "$log" \
		|| fail "$name client didn't clean up: $(grep "after session end" "$log" || echo "no cleanup line")"
done
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi

echo "PASS: late joiners see the tank and gravity as the host has them:"
for line in "${REPORT[@]:0:3}"; do echo "      $line"; done
echo "      holder $HOLDER quit mid-carry; host turned the tank loose:"
for line in "${REPORT[@]:3}"; do echo "      $line"; done
echo "      host quit; both clients back at the menu with 0 players and 0 items ($(( $(date +%s) - START )) s)."
rm -rf "$LOG_DIR"
