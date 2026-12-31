#!/usr/bin/env bash
# Headless check of saving the ship and resuming aboard it (scripts/systems/save_game.gd).
# tools/save_test.gd plays every part. Each session is a new start of the game with the same
# save file, and seven plays run at the same time, on PORT to PORT + 6:
#   voyage  1 flies to the depot, gets paid, moves things about, buys a fuel cell and quits on
#             the way to the next job.
#           2 finds the ship as it was at the depot, with a client and a late joiner who see
#             the same, flies that job and quits with the ship docked.
#           3 gets paid for it, prints a docket and plots a leg. 4 clips that docket. 5 has
#             the job, and can give it up.
#   used    the first contract with the customer's cartridge: quits docked, is paid half in
#           session 2, and still has the cartridge in sessions 3 and 4.
#   raced   the game is killed right after arriving with the recycler down. In session 2 the
#           ship docks, and the crew gets air and its full pay.
#   paint   always aboard the Jerry-Rig v2: 1 buys paints and switches, 2 resumes them with a
#           client who sees the same hull.
#   bay     only aboard the Jerry-Rig v2: 1 takes the first contract and quits with the crate
#           in the loading bay, 2 finds it there, with a client who sees it too, and brings it
#           aboard, 3 finds it aboard and leaves it below, open and empty, and 4 finds it there
#           with its cartridge, gives the job up and takes it again.
#   old     every save in tools/saves/, made with the first Jerry-Rig (docked, with a job
#           taken, a docket printed, every upgrade, spent and rinsed cartridges), is loaded
#           for the host, a client and a late joiner. Everything in it must be aboard, and
#           what's saved then is version 2. Then a player with the other ship is refused.
#   files   one game alone: cut-off, changed and newer files are refused with a reason and
#           stay as they are, a save that was interrupted, a tow, unknown items, places and
#           upgrades, and 150 saves with something wrong in them.
# The crew in the file must be the ids of the players, and no log may hold one.
#
# Everything runs aboard the Jerry-Rig v2, or with --world=jerry_rig the first one. Pass
# --latency=MS to run it with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
FIRST_PORT="${PORT:-24860}"
LOG_DIR="$(mktemp -d)"
# Windows programs need a drive path.
FILES="$LOG_DIR"
if command -v cygpath >/dev/null; then FILES="$(cygpath -m "$LOG_DIR")"; fi
WATCHDOG_S=150
export WORLD=jerry_rig_v2
EXTRA_ARGS=()
for arg in "$@"; do
	case "$arg" in
		--world=*) WORLD="${arg#--world=}" ;;
		*) EXTRA_ARGS+=("$arg") ;;
	esac
done
PIDS=()
fail() {
	[ "${#PIDS[@]}" -eq 0 ] || kill "${PIDS[@]}" 2>/dev/null || true
	grep -HE "^(FAIL|  FAILED)" "$LOG_DIR/${PLAY:-}"*.log | cut -c1-1500 | head -30 || true
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
run() {  # run ROLE ARGS...: one headless instance logging to PLAY-SESSION-ROLE.log
	local role="$1"; shift
	: >"$LOG_DIR/$PLAY-$SESSION-$role.log"
	ROLE="$role" "$GODOT" --headless --path . -s res://tools/save_test.gd -- --port="$PORT" --travel-scale=120 \
		--knocks=9999,20,9999 --contracts=recycler,soup,goats --crew-id-file="$FILES/$PLAY-$role.id" --world="$WORLD" "$@" \
		${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$PLAY-$SESSION-$role.log" 2>&1 &
	PIDS+=($!)
}
wait_for() {  # wait_for PATTERN: until a line of the host's log matches
	until grep -qE "$1" "$LOG_DIR/$PLAY-$SESSION-host.log"; do
		kill -0 "${PIDS[0]}" 2>/dev/null || fail "$PLAY $SESSION: the host ended before: $1"
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "$PLAY $SESSION: the host didn't get to this: $1"
		sleep 0.1
	done
}
session() {  # session SESSION GUESTS HOST_ARGS...: starts the game, and waits until it's over
	export SESSION="$1"
	local guests="$2" role i=0
	shift 2
	PIDS=()
	run host --host --save="$SAVE" "$@"
	wait_for "^\[net\] hosting"
	[ "$guests" -lt 1 ] || run client --join=127.0.0.1
	if [ "$guests" -eq 2 ]; then
		wait_for "^CHECK start the late joiner"
		run late --join=127.0.0.1
	fi
	for role in host client late; do
		[ "$i" -lt "${#PIDS[@]}" ] || break
		while kill -0 "${PIDS[$i]}" 2>/dev/null; do
			[ "$SECONDS" -lt "$DEADLINE" ] || fail "$PLAY $SESSION: $role was still running after $WATCHDOG_S s"
			sleep 0.1
		done
		wait "${PIDS[$i]}" || [ "$PLAY$SESSION" = raced1 ] || fail "$PLAY $SESSION: $role failed"
		grep -q "^PASS" "$LOG_DIR/$PLAY-$SESSION-$role.log" || fail "$PLAY $SESSION: $role didn't finish"
		if [ "$role" != host ]; then
			diff <(line SEES "$SESSION-host") <(line SEES "$SESSION-$role") || fail "$PLAY $SESSION: $role sees something else than the host (<)"
		fi
		i=$((i + 1))
	done
}
line() { sed -n "s/^$1 //p" "$LOG_DIR/$PLAY-$2.log" | tr -d '\r' | tail -n 1; }
same() {  # same SESSION: it resumed what the one before had saved
	[ -n "$(line RESUMED "$1-host")" ] || fail "$PLAY $1: nothing resumed"
	diff <(line SAVED "$(($1 - 1))-host") <(line RESUMED "$1-host") || fail "$PLAY $1: it resumed something else than was saved (<)"
}
start() {  # start PLAY NUMBER
	export PLAY="$1" PORT="$((FIRST_PORT + $2))" SAVE="$FILES/$1.save"
	DEADLINE=$((SECONDS + WATCHDOG_S))
}
voyage() {
	start voyage 0
	session 1 0 --no-contract-scripts
	session 2 2 --no-contract-scripts
	# What was in a hand, on a back or loose went to its place. Nothing else may differ.
	same 2
	for i in 3 4 5; do
		session "$i" 0 --no-contract-scripts
		[ "$i" -eq 5 ] || same "$i"
	done
	same 5
	local ids role
	ids="$(tail -n +2 "$LOG_DIR/voyage.save" | grep -oE '"id":"[0-9a-f]{32}"' | tr -d '\r')"
	diff <(echo "$ids") <(for role in host client late; do echo "\"id\":\"$(tr -d '\r\n' <"$LOG_DIR/voyage-$role.id")\""; done) >/dev/null \
		|| fail "the crew in the save isn't the host, the client and the late joiner"
}
used() {
	start used 1
	session 1 0
	session 2 0
	session 3 1
	session 4 0
}
raced() {
	start raced 2
	session 1 0
	session 2 1
}
paint() {
	start paint 4
	export WORLD=jerry_rig_v2
	session 1 0
	session 2 1
	same 2
}
bay() {
	[ "$WORLD" = jerry_rig_v2 ] || return 0
	start bay 6
	session 1 0
	session 2 1
	same 2
	session 3 0
	same 3
	session 4 0
}
old() {
	start old 5
	local save name
	for save in tools/saves/*.save; do
		name="$(basename "$save" .save)"
		# Only made-up ids may be in them.
		! grep -oE '"id":"[^"]*"' "$save" | grep -vqE '"id":"a{31}[0-9]"' || fail "old: $name holds an id that isn't made up"
		export PLAY="old-$name" SAVE="$FILES/old-$name.save"
		DEADLINE=$((SECONDS + WATCHDOG_S))
		cp "$save" "$LOG_DIR/old-$name.save"
		ORIGINAL="res://$save" session 1 2
	done
	# A player with the other ship is told so, and never gets aboard.
	local other=jerry_rig
	[ "$WORLD" != jerry_rig ] || other=jerry_rig_v2
	export PLAY=old-stranger SESSION=1
	DEADLINE=$((SECONDS + WATCHDOG_S))
	PIDS=()
	"$GODOT" --headless --path . -- --host --port="$PORT" --save= --world="$WORLD" >"$LOG_DIR/old-stranger-1-host.log" 2>&1 &
	PIDS+=($!)
	wait_for "^\[net\] hosting"
	"$GODOT" --headless --path . -- --join=127.0.0.1 --port="$PORT" --world="$other" --quit-on-end >"$LOG_DIR/old-stranger-1-client.log" 2>&1 &
	PIDS+=($!)
	while kill -0 "${PIDS[1]}" 2>/dev/null; do
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "old: the player with the other ship was still running"
		sleep 0.2
	done
	grep -q "^\[net\] session ended: The host is aboard another ship" "$LOG_DIR/old-stranger-1-client.log" || fail "old: no reason for the other ship"
	grep -qE "^\[net\] refused peer [0-9]+: ship" "$LOG_DIR/old-stranger-1-host.log" || fail "old: the host didn't refuse the other ship"
	! grep -q "spawned player [0-9]\{2,\}" "$LOG_DIR/old-stranger-1-host.log" || fail "old: the other ship's player got aboard"
	# It has no way to leave but to be stopped, and what Godot says about that is no fault.
	if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/old-stranger-1-*.log; then fail "old: errors with the other ship's player"; fi
	kill "${PIDS[0]}" 2>/dev/null || true
	wait "${PIDS[0]}" 2>/dev/null || true
	rm "$LOG_DIR/old-stranger-1-host.log"
}
files() {
	start files 3
	export SESSION=1
	run host --save="$SAVE"
	while kill -0 "${PIDS[0]}" 2>/dev/null; do
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "files: still running after $WATCHDOG_S s"
		sleep 0.2
	done
	wait "${PIDS[0]}" || fail "files: failed"
	grep -q "^PASS" "$LOG_DIR/files-1-host.log" || fail "files: didn't finish"
}
PLAYS=()
for play in voyage used raced paint bay old files; do
	"$play" &
	PLAYS+=($!)
done
FAILED=0
for pid in "${PLAYS[@]}"; do wait "$pid" || FAILED=1; done  # Each has said why.
[ "$FAILED" -eq 0 ] || exit 1
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
for id in "$LOG_DIR"/*.id; do
	if grep -lF "$(tr -d '\r\n' <"$id")" "$LOG_DIR"/*.log; then fail "a log holds a whole crew id"; fi
done
echo "PASS: after a trip, a payout and an upgrade the same ship came back, for the host, a client and a late joiner"
echo "      quitting on the way went back to the last stop, and a job was kept while docked, printed or taken"
echo "      the first contract went on after quitting docked and after dying on arrival, and paid what it should"
echo "      the paints bought aboard the Jerry-Rig v2 came back, with the one on the hull, for the host and a client"
[ "$WORLD" != jerry_rig_v2 ] || echo "      the customer's crate came back in the loading bay or aboard, wherever it was left"
echo "      five saves of the first Jerry-Rig loaded for everyone, and a player with the other ship was refused"
echo "      cut-off, changed and newer files were refused and kept, and $(sed -n 's/^CHECK \([0-9]* broken saves\).*/\1/p' "$LOG_DIR/files-1-host.log" | tr -d '\r') did no harm"
rm -rf "$LOG_DIR"
