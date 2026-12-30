#!/usr/bin/env bash
# Headless check of grabbing and towing a crewmate in zero-g (CrewGrab). Two sessions run
# side by side, on PORT and PORT + 1. Nothing in them happens at a fixed time: a bot takes
# each step once it sees what the step needs, and bots tell each other what they've seen
# (see _bot_wait_tick() in scripts/player/player.gd). Whoever waits too long says for what,
# and the test fails with that.
#
# First, in the test room, a host, two clients and a late joiner:
#   client (--bot-grab)         drifts by. The host catches it, tows it with a pulse, and
#                               both stop when the host catches the wall. The host pushes
#                               them off, the client catches the ceiling, which stops both,
#                               and pushes them off again. Then the host lets go. Later it
#                               and other grab each other at once, the host catches it again,
#                               gravity comes on, and it quits while the host holds it.
#   host (--bot-grab-host)      also tries to grab with gravity on, with a full hand and
#                               from too far away.
#   other (--bot-grab-other)    watches, and asks for someone who's held (twice, each time once
#                               it sees the host hold them) and for someone who holds
#                               someone.
#   late (--bot-grab-late)      joins while the host tows the client.
#
# Checks: the host's links and refusals are the expected ones, every client hears of the
# same links, speeds are shared on the grab and the same after the release, every peer sees
# the client where the host does, and the distance between the two stays steady.
#
# Then, aboard the Jerry-Rig v2, or with --world=jerry_rig today's, with jetpacks:
#   client2 (--bot-tow)         wears a tank and has the grappling hook in hand. While it's
#                               held it moves both with a pulse and with the hook, uses the
#                               contract terminal (both stay there) and blacks out.
#   host2 (--bot-tow-host)      flies it through two doorways (today's ship: from the engine
#                               room down the corridor to the bridge; v2: up the port gallery
#                               to the landing), keeps hold of it while its input is
#                               locked, as by the settings, and lets go when it steps up to
#                               the terminal itself.
#
# Pass --latency=MS to run both with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24655}"
LOG_DIR="$(mktemp -d)"
LOG_WAIT_S=45     # for a line in the host's log. A bot gives up a step after 30 s.
WATCHDOG_S=100    # for a whole session, if a bot can't even give up

fail() { echo "FAIL: $1 (logs in $LOG_DIR)"; exit 1; }

SHIP=jerry_rig_v2
EXTRA_ARGS=()
for arg in "$@"; do
	case "$arg" in
		--world=jerry_rig|--world=jerry_rig_v2) SHIP="${arg#*=}" ;;
		*) EXTRA_ARGS+=("$arg") ;;
	esac
done
# Each session runs in a subshell of its own, with its own SESSION_PORT, WORLD and PIDS.
run() {  # run NAME ARGS...: start one headless instance logging to NAME.log
	local name="$1"; shift
	: >"$LOG_DIR/$name.log"  # So that it's there to read at once.
	"$GODOT" --headless --path . -- --port="$SESSION_PORT" --world="$WORLD" --log-players "$@" \
		${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$name.log" 2>&1 &
	PIDS+=($!)
	NAMES+=("$name")
	LOGS+=("$LOG_DIR/$name.log")
}
stop() {  # stop MESSAGE: end this session, saying why
	# Before the kill, which makes Godot log errors about shutting down.
	grep -HE "SCRIPT ERROR|ERROR:" "${LOGS[@]}" >>"$LOG_DIR/stopped" 2>/dev/null || true
	echo "$1" >>"$LOG_DIR/stopped"
	kill "${PIDS[@]}" 2>/dev/null || true
	exit 1
}
# gave_up: the steps bots in this session gave up on, for example "late: grab-late gave up ...".
gave_up() {
	local name
	for name in "${NAMES[@]}"; do
		sed -n "s/^\[bot\] \(.* gave up at step .*\)/$name: \1/p" "$LOG_DIR/$name.log"
	done
}
wait_for() {  # wait_for LOG COUNT PATTERN WHAT: until COUNT lines of a log match
	local deadline=$((SECONDS + LOG_WAIT_S))
	while [ "$(grep -cE "$3" "$LOG_DIR/$1.log" || true)" -lt "$2" ]; do
		[ -z "$(gave_up)" ] || stop "$(gave_up)"
		kill -0 "${PIDS[0]}" 2>/dev/null || stop "$1 ended before this came: $4"
		[ "$SECONDS" -lt "$deadline" ] || stop "$1 didn't get to this in $LOG_WAIT_S s: $4"
		sleep 0.2
	done
}
finish() {  # finish: wait for every instance of the session
	local deadline=$((SECONDS + WATCHDOG_S)) pid
	for pid in "${PIDS[@]}"; do
		while kill -0 "$pid" 2>/dev/null; do
			[ "$SECONDS" -lt "$deadline" ] || stop "an instance was still running after $WATCHDOG_S s"
			[ -z "$(gave_up)" ] || stop "$(gave_up)"
			sleep 0.5
		done
	done
	[ -z "$(gave_up)" ] || stop "$(gave_up)"
}
room_session() {
	WORLD=test_room
	run host --host --bot-grab-host
	wait_for host 1 "^\[net\] hosting" "hosting"
	run client --join=127.0.0.1 --bot-grab --quit-on-end
	wait_for host 2 "^\[main\] spawned player" "the client's player"
	run other --join=127.0.0.1 --bot-grab-other --quit-on-end
	wait_for host 1 "^\[grab\] 1 holds" "the host holding the client, for the late joiner to find"
	run late --join=127.0.0.1 --bot-grab-late --quit-on-end
	finish
}
ship_session() {
	WORLD="$SHIP"
	run host2 --host --bot-tow-host --jetpack
	wait_for host2 1 "^\[net\] hosting" "hosting"
	run client2 --join=127.0.0.1 --bot-tow --quit-on-end
	finish
}
START=$SECONDS
SESSIONS=()
session() {  # session PORT FUNCTION: run one in the background
	( PIDS=(); NAMES=(); LOGS=(); SESSION_PORT="$1"; "$2" ) &
	SESSIONS+=($!)
}
session "$PORT" room_session
session "$((PORT + 1))" ship_session
for pid in "${SESSIONS[@]}"; do wait "$pid" || true; done
[ ! -e "$LOG_DIR/stopped" ] || fail "$(cat "$LOG_DIR/stopped")"
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi

# --- The test room ---
H="$LOG_DIR/host.log"
peer() { sed -n 's/.*connected as peer \([0-9]*\).*/\1/p' "$LOG_DIR/$1.log" | sed -n 1p; }
CLIENT="$(peer client)"
OTHER="$(peer other)"
[ -n "$CLIENT" ] && [ -n "$OTHER" ] && [ -n "$(peer late)" ] || fail "a client never connected"
# grabs LOG: who held whom and what was refused, with names for the peers. The client and
# other ask at the same time during the first tow, so those three refusals are sorted.
grabs() {
	{ grep "^\[grab\]" "$1" || true; } | sed -e "s/$CLIENT/client/g" -e "s/$OTHER/other/g" \
		-e 's/^\[grab\] //;s/^1 /host /;s/ 1:/ host:/;s/ 1$/ host/' \
		| awk '/ denied / && held { asked[n++] = $0; if (n == 3) { sort3(); held = 0 } next }
			{ print } /^host holds client/ && !seen++ { held = 1 }
			function sort3(  i, j, t) {
				for (i = 0; i < 3; i++) for (j = i + 1; j < 3; j++)
					if (asked[j] < asked[i]) { t = asked[i]; asked[i] = asked[j]; asked[j] = t }
				for (i = 0; i < 3; i++) print asked[i]
			}'
}
# The client and other grab each other at once. Either may win.
cat >"$LOG_DIR/want.grabs" <<END
host denied client: gravity is on
host denied client: hand is full
host denied other: out of reach
host holds client
client denied other: is held
other denied client: they are held
other denied host: they hold someone
host let go of client: let go
WINNER holds LOSER
LOSER denied WINNER: is held
WINNER let go of LOSER: let go
host holds client
other denied client: they are held
host let go of client: gravity came on
host holds client
host let go of client: client left
END
WINNER="$(grabs "$H" | sed -n '9s/ holds .*//p')"
LOSER=client
[ "$WINNER" != client ] || LOSER=other
diff <(sed -e "s/WINNER/$WINNER/g;s/LOSER/$LOSER/g" "$LOG_DIR/want.grabs") <(grabs "$H") \
	|| fail "the host's grabs aren't the expected ones (<)"
# Peers hear of everything but the refusals. The client is gone before the last line.
heard() { grabs "$1" | { grep -v denied || true; }; }
diff <(heard "$H" | sed '$d') <(heard "$LOG_DIR/client.log") || fail "the client's grabs aren't the host's (<)"
for name in other late; do
	diff <(heard "$H") <(heard "$LOG_DIR/$name.log") || fail "$name's grabs aren't the host's (<)"
done

# The speeds: the client drifted at 0.6 m/s to a host at rest. After the host let go, both
# drift on with the speed they shared.
speed() { sed -n "s/^\[bot\] speed of the $2 //p" "$LOG_DIR/$1.log"; }
same_speed() {  # same_speed "x y z" "x y z": within 0.15 m/s
	awk -v a="$1" -v b="$2" 'BEGIN { n = split(a, p, " "); m = split(b, q, " ")
		exit !(n == 3 && m == 3 && (p[1]-q[1])^2 + (p[2]-q[2])^2 + (p[3]-q[3])^2 < 0.15^2) }'
}
same_speed "$(speed host grabbed)" "0.3 0 0" || fail "the grab gave the host this speed, not half of the client's: $(speed host grabbed)"
same_speed "$(speed host grabber)" "$(speed client held)" \
	|| fail "after the release the host has $(speed host grabber) and the client $(speed client held)"
awk -v v="$(speed host grabber)" 'BEGIN { exit !(v + 0 < -1) }' || fail "after the release they don't move: $(speed host grabber)"

# How far apart the two are drawn, while the host tows the client at a steady speed, and
# how far from where the host sees the client. "t gap x y z" for each sample.
FROM="$(sed -n 's/^\[bot\] steady from t=//p' "$H")"
TO="$(sed -n 's/^\[bot\] steady to t=//p' "$H")"
tows() { sed -n "s/^\[main\] tow 1 $CLIENT gap \([0-9.]*\) at (\([^)]*\)) t=\(.*\)/\3 \1 \2/p" "$1" | tr -d ','; }
tows "$H" >"$LOG_DIR/host.tows"
REPORT=()
for name in host client other late; do
	tows "$LOG_DIR/$name.log" >"$LOG_DIR/$name.tows"
	STEADY="$(awk -v from="$FROM" -v to="$TO" '
		$1 > from + 0.3 && $1 < to - 0.1 { if (!n || $2 < low) low = $2; if ($2 > high) high = $2; n++ }
		END { printf "%.3f to %.3f m", low, high; exit !(n >= 10 && low > 0.8 && high < 1.2 && high - low < 0.06) }' \
		"$LOG_DIR/$name.tows")" || fail "$name sees an unsteady tow: $STEADY"
	# From when they first get close to when the host lets go for the first time.
	WHOLE="$(awk '!close_ && $2 < 1.1 { close_ = 1 } close_ && last && $1 - last > 1 { exit }
		{ last = $1 } close_ { if (!n || $2 < low) low = $2; if ($2 > high) high = $2; n++ }
		END { printf "%.2f to %.2f m", low, high; exit !(n && low > 0.5 && high < 1.5) }' "$LOG_DIR/$name.tows")" \
		|| fail "$name sees the two come apart: $WHOLE"
	OFF="$(awk -v from="$FROM" -v to="$TO" '
		NR == FNR { t[NR] = $1; x[NR] = $3; y[NR] = $4; z[NR] = $5; count = NR; next }
		$1 > from && $1 < to {
			while (i < count && t[i + 1] < $1) i++
			if (i < 1 || i >= count) next
			f = (t[i + 1] > t[i]) ? ($1 - t[i]) / (t[i + 1] - t[i]) : 0
			d = sqrt((x[i]+(x[i+1]-x[i])*f-$3)^2 + (y[i]+(y[i+1]-y[i])*f-$4)^2 + (z[i]+(z[i+1]-z[i])*f-$5)^2)
			if (d > worst) worst = d; n++
		}
		END { printf "%.2f m", worst; exit !(n >= 10 && worst < 0.4) }' "$LOG_DIR/host.tows" "$LOG_DIR/$name.tows")" \
		|| fail "$name sees the towed client $OFF from where the host does"
	REPORT+=("$name: $STEADY apart in a steady tow, $WHOLE over the whole of it, client within $OFF of the host's view")
done

# --- The ship ---
CLIENT="$(peer client2)"
OTHER=none
[ -n "$CLIENT" ] || fail "the second client never connected"
cat >"$LOG_DIR/want.tows" <<END
host holds client
host let go of client: let go
host holds client
host let go of client: let go
host holds client
host let go of client: let go
host holds client
host let go of client: blackout
END
for name in host2 client2; do
	diff "$LOG_DIR/want.tows" <(grabs "$LOG_DIR/$name.log") || fail "$name's grabs aboard the ship aren't the expected ones (<)"
done
THROUGH="$(sed -n 's/^\[bot\] through t=//p' "$LOG_DIR/host2.log")"
for name in host2 client2; do
	DOORS="$(tows "$LOG_DIR/$name.log" | awk -v to="$THROUGH" '!close_ && $2 < 1.1 { close_ = 1 }
		close_ && $1 < to { if ($2 > high) high = $2 } END { printf "%.2f m", high; exit !(high > 0 && high < 2.2) }')" \
		|| fail "$name sees the client left behind at a doorway: $DOORS"
	REPORT+=("$name: at most $DOORS apart through both doorways")
done

echo "PASS: every peer sees the same links ($((SECONDS - START)) s):"
for line in "${REPORT[@]}"; do echo "      $line"; done
echo "      speeds: $(speed host grabbed) after the grab; host $(speed host grabber), client $(speed client held) after the release"
echo "      either one's grip stopped both; pushes, pulses, the jetpack and the hook moved both"
echo "      refused 7 ways, and one of two who grabbed each other at once; ended by letting go, gravity, a blackout, the terminal and leaving"
rm -rf "$LOG_DIR"
