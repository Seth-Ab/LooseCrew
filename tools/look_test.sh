#!/usr/bin/env bash
# Headless check of crew looks (CrewLook) and bodies (CrewBody).
#
# First, in five processes (tools/look_test.gd, on PORT + 1 to PORT + 5): bad looks are cleaned up, every
# part builds, and a crewmate's palm stays within 2 cm of its grip point or the
# item it carries. The second does all of that for the body of each species, whose hands
# must also stay on a control and a crewmate, whose elbows and knees must bend the
# right way in every pose, and whose eyes must follow the look. The third holds a species'
# body still on rails overhead, beside, below and in front, and slides six of them along a
# rail, a ring and a ladder, both ways, with stops, with an item, and with late positions:
# a closed fist is on the rail and doesn't move along it, and a stop ends on the grip point.
# A fourth, with --fixed-fps, has two of them run into each other (CrewBump), on foot and in
# zero-g: both rock away, more for a faster one up to a limit, are at rest within a second
# and stay calm while they touch, working hands stay on target, and nobody moves for it.
# A fifth, with --fixed-fps too, blacks one out (SuitLimp) standing, running, on a rail, on a
# ladder and drifting: every joint stays within its limits, no bone gets into the ship, the
# hips stay near the player, and with gravity on it comes to rest. Moved to the bridge it
# falls again there, and it wakes up without a jump and with exact hands. Then two in a row,
# gravity changing during one, a worn tank, and one who leaves.
#
# Then a host and a client that both ask for a brick suit. The client is a Moss, and
# so is the last peer to join. The host must keep
# its own and give the client the first free color, and must swap the client's
# unknown hair for the default. The client then asks to be a species there isn't,
# which the host must drop, changes suit mid-session, and
# asks for a look for the host's player, which the host must ignore. A third
# peer joins after that, wanting the client's color. All three must end up with
# the same look for every player, no two suits alike. The host bot quits at 13 s
# and the clients quit when their session ends. Nothing is killed: on Windows a
# killed Godot logs shutdown errors.
#
# The five processes above and a second session are aboard the Jerry-Rig v2, or with
# --world=jerry_rig today's ship. In that session, on PORT + 6, there's no air, so everybody blacks
# out over and over. Someone who joins during a blackout must see the others limp, near
# where they are, and so must those who were there.
# Pass --latency=MS to run the session part with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export PORT="${PORT:-24615}"
LOG_DIR="$(mktemp -d)"
WATCHDOG_S=60
fail() { echo "FAIL: $1 (logs in $LOG_DIR)"; exit 1; }
WORLD=jerry_rig_v2
EXTRA_ARGS=()
for arg in "$@"; do
	case "$arg" in
		--world=jerry_rig|--world=jerry_rig_v2) WORLD="${arg#*=}" ;;
		*) EXTRA_ARGS+=("$arg") ;;
	esac
done
set -- ${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"}

STATUS=0
PORT=$((PORT + 1)) "$GODOT" --headless --path . -s res://tools/look_test.gd -- --world="$WORLD" >"$LOG_DIR/bodies.log" 2>&1 &
BODIES_PID=$!
BODY=species PORT=$((PORT + 2)) "$GODOT" --headless --path . -s res://tools/look_test.gd -- --world="$WORLD" >"$LOG_DIR/species.log" 2>&1 &
SPECIES_PID=$!
BODY=species PART=rails PORT=$((PORT + 3)) "$GODOT" --headless --path . -s res://tools/look_test.gd -- --world="$WORLD" >"$LOG_DIR/rails.log" 2>&1 &
RAILS_PID=$!
BODY=species PART=bumps PORT=$((PORT + 4)) "$GODOT" --headless --fixed-fps 60 --path . -s res://tools/look_test.gd -- --world="$WORLD" >"$LOG_DIR/bumps.log" 2>&1 &
BUMPS_PID=$!
BODY=species PART=limp PORT=$((PORT + 5)) "$GODOT" --headless --fixed-fps 60 --path . -s res://tools/look_test.gd -- --world="$WORLD" >"$LOG_DIR/limp.log" 2>&1 &
LIMP_PID=$!

run() {  # run NAME ARGS...: one headless instance logging to NAME.log
	local name="$1"; shift
	"$GODOT" --headless --path . -- --port="$PORT" --world=test_room --quit-on-end "$@" >"$LOG_DIR/$name.log" 2>&1 &
	PIDS+=($!)
}
run_out() {  # The same for the session without air.
	local name="$1"; shift
	"$GODOT" --headless --path . -- --port="$((PORT + 6))" --world="$WORLD" --quit-on-end --log-players "$@" >"$LOG_DIR/$name.log" 2>&1 &
	PIDS+=($!)
}
PIDS=()
run host --host --bot-look-host --look=name:Ann,suit_color:brick "$@"
run_out out_host --host --bot-look-host --fail-recycler=0.5 --air-scale=0.02 --look=name:Ann,suit_color:brick,species:moss "$@"
sleep 1
run client --join=127.0.0.1 --bot-look --look=name:Bo,suit_color:brick,hair:antlers,number:42,species:moss "$@"
run_out out_client --join=127.0.0.1 --look=name:Bo,suit_color:teal,species:moss "$@"
sleep 6.5
run_out out_late --join=127.0.0.1 --look=name:Cy,suit_color:navy,species:moss "$@"
run late --join=127.0.0.1 --look=name:Cy,suit_color:navy,species:moss "$@"

( sleep "$WATCHDOG_S"; touch "$LOG_DIR/watchdog"; kill "${PIDS[@]}" 2>/dev/null ) &
WATCHDOG_PID=$!
for pid in "${PIDS[@]}"; do wait "$pid" || true; done
kill "$WATCHDOG_PID" 2>/dev/null || true
wait "$WATCHDOG_PID" 2>/dev/null || true
wait "$BODIES_PID" || STATUS=$?
wait "$SPECIES_PID" || STATUS=$?
wait "$RAILS_PID" || STATUS=$?
wait "$BUMPS_PID" || STATUS=$?
wait "$LIMP_PID" || STATUS=$?
[ ! -e "$LOG_DIR/watchdog" ] || fail "an instance was still running after ${WATCHDOG_S} s"

grep -hE "^(PASS|FAIL|  [a-z])" "$LOG_DIR/bodies.log" "$LOG_DIR/species.log" "$LOG_DIR/rails.log" "$LOG_DIR/bumps.log" "$LOG_DIR/limp.log" || true
[ "$STATUS" -eq 0 ] || fail "look_test.gd exited with status $STATUS"
for name in bodies species rails bumps limp; do
	grep -q "^PASS" "$LOG_DIR/$name.log" || fail "look_test.gd didn't finish ($name.log)"
done

peer_id() { sed -n 's/.*connected as peer \([0-9]*\).*/\1/p' "$LOG_DIR/$1.log" | head -1; }
looks() {  # looks LOG PEER: every look that peer's player got, in order
	sed -n "s/^\[player\] $2 look //p" "$LOG_DIR/$1.log"
}
CLIENT="$(peer_id client)"
LATE="$(peer_id late)"
[ -n "$CLIENT" ] && [ -n "$LATE" ] || fail "a client never connected"
expect() {  # expect LOG PEER PATTERN WHAT: the last look must match
	looks "$1" "$2" | tail -1 | grep -qE "$3" || fail "$1 sees $4 as: $(looks "$1" "$2" | tail -1)"
}
grep -q "name:Bo,number:42,.*hair:curls,.*suit_color:teal" <<<"$(looks host "$CLIENT" | head -1)" \
	|| fail "host didn't fix the client's first look: $(looks host "$CLIENT" | head -1)"
for name in host client; do
	looks "$name" "$CLIENT" | sed -n 2p | grep -q "name:Bo," || fail "$name didn't get the client's second look"
	! looks "$name" "$CLIENT" | sed -n 2p | grep -q "species" || fail "$name has a species there isn't: $(looks "$name" "$CLIENT" | sed -n 2p)"
done
for name in host client late; do
	expect "$name" 1 "name:Ann,.*suit_color:brick" "the host"
	! looks "$name" 1 | grep -q "species" || fail "$name sees the host as one of a species"
	expect "$name" "$CLIENT" "name:Bo,.*suit_color:navy.*,species:moss$" "the client"
	expect "$name" "$LATE" "name:Cy,.*suit_color:teal.*,species:moss$" "the late joiner"
done

# The session without air. "[main] limp ID yes ..." follows "[main] breath ID: ...".
OUT_CLIENT="$(peer_id out_client)"
[ -n "$OUT_CLIENT" ] && [ -n "$(peer_id out_late)" ] || fail "a client never connected to the session without air"
for name in out_host out_client out_late; do
	awk -v name="$name" '
		/^\[main\] breath / { id = $3; sub(":", "", id); out[id] = /blacked out/ }
		/^\[main\] limp / {
			if ($4 == "yes") { yes++; if ($5 + 0 > 1.0) { print name " sees " $3 " limp " $5 " m from where they are"; bad = 1 } }
			# Who has just blacked out or woken up is drawn so in the same frame, after this line.
			wrong[$3] = (out[$3] != ($4 == "yes")) ? wrong[$3] + 1 : 0
			if (wrong[$3] > 1) { print name " sees " $3 " " ($4 == "yes" ? "limp" : "upright") " when they are not"; bad = 1 }
		}
		END { if (yes < 2) { print name " saw a limp body only " yes + 0 " times"; bad = 1 } exit bad }
	' "$LOG_DIR/$name.log" || fail "blacked-out crewmates look wrong"
done
# Those already aboard, in the first two seconds the late joiner saw.
grep -E "^\[main\] limp (1|$OUT_CLIENT) " "$LOG_DIR/out_late.log" | awk 'NR <= 4 && $4 == "yes" { n++ } END { exit !n }' \
	|| fail "the late joiner didn't see those who were blacked out as limp"

if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
echo "PASS: host fixed a bad look, a bad species and a suit clash, ignored a look for someone else's player,"
echo "      and host, client and late joiner agree on all three looks."
echo "PASS: host, client and a late joiner see blacked-out crewmates limp, near where they are."
rm -rf "$LOG_DIR"
