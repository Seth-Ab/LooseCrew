#!/usr/bin/env bash
# Headless check of the contracts on offer aboard the Jerry-Rig v2, or with
# --world=jerry_rig aboard the Jerry-Rig.
#
# First, without a session (contract_test.gd): every contract in assets/contracts/
# loads and is complete, the random offers are four or five different ones with a
# gentle one in range, gas, reach and minutes match numbers worked out by hand,
# from the start and from other places, the star map (assets/star_map.tres) holds
# together with two ways to the depot, and
# every contract's text fits both pages of the terminal's screen.
# A host without --contracts then puts up a random four or five.
#
# Then three sessions, each with a host and its clients. Nothing in them happens at a
# fixed time. A bot takes each step once it sees what the step needs, and bots tell each
# other what they've seen (by the name in their look), so nobody moves on before a slow
# peer has caught up. This script starts a late joiner when the host's log says that
# what it should find is there. Whoever waits too long says for what, and the test fails
# with that.
#
# First, a host and two clients. The host offers recycler, goats, beacon, inspector.
#   client (--bot-contracts)     at the contract terminal, steps through the offers, twice at once and round
#                                both ends, tries to take one itself (refused), and
#                                goes and shuts thruster 1 off, which leaves the
#                                terminal. With late there it shows one more offer and
#                                turns the thruster on again.
#   host (--bot-contracts-host)  once the thruster is off, tries to take a contract that
#                                isn't on offer, takes goats, tries a second one, gives
#                                goats up, takes inspector, and quits at the end.
#   late (--bot-contracts-late)  joins with inspector taken and no thrust.
#
# Checks: the host's states come in that order, both clients get exactly the states
# the host sent, and every peer works out the same gas, minutes and reach.
#
# Then a second session about who uses the terminal, with the same offers:
#   client (--bot-terminal)      steps up, browses and steps away. With gravity off
#                                it steps up while drifting, stays put, and steps
#                                away again. At the end it takes over from late.
#   host (--bot-terminal-host)   is refused while the client is there, turns gravity
#                                off, fails and repairs the recycler, blacks out late
#                                and steps up in its place, and quits at the end.
#   late (--bot-terminal-late)   joins with the client at the list for the second time.
#                                It's refused and can't browse, steps up once the client
#                                has left, is sent away by the alarm, can't browse
#                                during it, steps up again after the repair and after
#                                its blackout, and quits while using the terminal.
#
# Checks: the host's states and refusals come in that order, both clients get exactly
# the states the host sent, the same text is on every peer's screen (the list, the
# alarm, then the same offer as before it), and the client doesn't drift.
#
# Then a third session about the docket, which offers recycler, goats, beacon, seeds:
#   client (--bot-docket)        asks for a docket away from the terminal, for one too
#                                far and for one not on offer (all refused), prints
#                                two, hands the second to the host, is refused another
#                                while it's clipped, and takes it off the desk. With
#                                gravity off it prints over the one in its hand and
#                                over a loose one, and quits holding the last.
#   host (--bot-docket-host)     clips the docket, turns gravity off, shuts the
#                                thruster off, is refused for lack of thrust, clips the
#                                docket the client dropped, and quits.
#   slot, hand (--bot-docket-late), clip (--bot-docket-watch)   join with the docket in
#                                the slot, in the host's hand and on the clip. The first
#                                two leave when it moves on. clip stays to the end.
#
# Checks: what the host does comes in that order, and the client and every late joiner
# see each docket, where it goes and the taken contract exactly as the host does.
#
# Then a fourth session about the user's view (tools/contract_test_view.gd plays all three):
#   client  steps up from in front, from both sides and from the edge of reach. The whole
#           glass must be in view, in the middle and upright, at 70, 80 and 110 degrees and
#           in four window shapes, with nothing in front of it. The mouse does nothing there,
#           what's in hand is hidden and the hook doesn't fire. Leaving, also partway and
#           tilted in zero-g, an alarm, a blackout, being moved away and the end of the
#           session bring the view back, and the hook fired on the way back goes from the eyes.
#   host    sees the client stand and look as before it stepped up, and is refused.
#   late    joins with the client at the shop, and sees the same.
#
# Pass --world=jerry_rig to run it all aboard today's ship (default jerry_rig_v2) and
# --latency=MS to run the four sessions with simulated delay. They run on PORT, PORT + 500
# PORT + 1000 and PORT + 1, side by side aboard today's ship and one at a time aboard the v2.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24635}"
LOG_DIR="$(mktemp -d)"
LOG_WAIT_S=45      # for a line in the host's log. A bot gives up a step after 30 s, or 60 aboard the v2.
WATCHDOG_S=150     # for a whole session, if a bot can't even give up

fail() { echo "FAIL: $1 (logs in $LOG_DIR)"; exit 1; }

WORLD=jerry_rig_v2
EXTRA_ARGS=()
for arg in "$@"; do
	case "$arg" in
		--world=*) WORLD="${arg#*=}" ;;
		*) EXTRA_ARGS+=("$arg") ;;
	esac
done
[ -f "scenes/ship/${WORLD}.tscn" ] || { echo "FAIL: unknown world '$WORLD'"; exit 2; }
# The v2 takes a few times as long to load, so everything waits longer there, and its
# sessions run one at a time: ten of it at once take 6 GB.
if [ "$WORLD" = jerry_rig_v2 ]; then
	LOG_WAIT_S=90
	WATCHDOG_S=300
fi

STATUS=0
"$GODOT" --headless --path . -s res://tools/contract_test.gd -- --world="$WORLD" >"$LOG_DIR/catalog.log" 2>&1 || STATUS=$?
grep -E "^(PASS|FAIL)" "$LOG_DIR/catalog.log" || true
[ "$STATUS" -eq 0 ] || fail "contract_test.gd exited with status $STATUS"
grep -q "^PASS" "$LOG_DIR/catalog.log" || fail "contract_test.gd didn't finish"

"$GODOT" --headless --path . --quit-after 60 -- --port="$PORT" --world="$WORLD" --host >"$LOG_DIR/random.log" 2>&1 \
	|| fail "the host with random offers didn't run"
OFFERS="$(sed -n 's/^\[contracts\] \([a-z,]*\) showing .*/\1/p' "$LOG_DIR/random.log")"
[[ "$OFFERS" =~ ^[a-z]+(,[a-z]+){3,4}$ ]] || fail "a host without --contracts offered: $OFFERS"

# Each session runs in a subshell of its own, with its own SESSION_PORT and PIDS.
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
	local name
	# Before the kill, which makes Godot log errors about shutting down.
	grep -HE "SCRIPT ERROR|ERROR:" "${LOGS[@]}" >>"$LOG_DIR/stopped" 2>/dev/null || true
	for name in "${NAMES[@]}"; do
		[ "$name" = "${NAMES[0]}" ] || grep -q "connected as peer" "$LOG_DIR/$name.log" || echo "$name never connected to port $SESSION_PORT" >>"$LOG_DIR/stopped"
	done
	echo "$1" >>"$LOG_DIR/stopped"
	kill "${PIDS[@]}" 2>/dev/null || true
	exit 1
}
# gave_up: the steps bots in this session gave up on, for example "client2: terminal gave up ...".
gave_up() {
	local name
	for name in "${NAMES[@]}"; do
		sed -n -e "s/^\[bot\] \(.* gave up at step .*\)/$name: \1/p" -e "s/^FAIL: \(.* waited too long .*\)/$name: \1/p" "$LOG_DIR/$name.log"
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
OFFER=--contracts=recycler,goats,beacon,inspector
offers_session() {
	run host --host --bot-contracts-host "$OFFER"
	wait_for host 1 "^\[net\] hosting" "hosting"
	run client --join=127.0.0.1 --bot-contracts --quit-on-end
	wait_for host 1 "^\[contracts\] .* taken inspector" "inspector taken, for the late joiner to find"
	run late --join=127.0.0.1 --bot-contracts-late --quit-on-end
	finish
}
terminal_session() {
	run host2 --host --bot-terminal-host "$OFFER"
	wait_for host2 1 "^\[net\] hosting" "hosting"
	run client2 --join=127.0.0.1 --bot-terminal --quit-on-end
	wait_for host2 2 "^\[terminal\] user [1-9][0-9]* page list" "the client at the list a second time, for the late joiner to find"
	run late2 --join=127.0.0.1 --bot-terminal-late --quit-on-end
	finish
}
docket_session() {
	run host3 --host --bot-docket-host --contracts=recycler,goats,beacon,seeds
	wait_for host3 1 "^\[net\] hosting" "hosting"
	run client3 --join=127.0.0.1 --bot-docket --quit-on-end
	wait_for host3 1 "^\[docket\] Docket2 .* secured in DocketSlot" "Docket2 in the slot, for a late joiner to find"
	run slot3 --join=127.0.0.1 --bot-docket-late --quit-on-end
	wait_for host3 1 "^\[docket\] Docket2 .* held by 1$" "Docket2 in the host's hand, for a late joiner to find"
	run hand3 --join=127.0.0.1 --bot-docket-late --quit-on-end
	wait_for host3 1 "^\[docket\] Docket2 .* secured in DocketClip" "Docket2 on the clip, for a late joiner to find"
	run clip3 --join=127.0.0.1 --bot-docket-watch --quit-on-end
	finish
}
view() {  # view ROLE: one of contract_test_view.gd's players
	: >"$LOG_DIR/$1.log"
	ROLE="${1%4}" PORT="$SESSION_PORT" "$GODOT" --headless --path . -s res://tools/contract_test_view.gd -- --world="$WORLD" \
		"$OFFER" ${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$1.log" 2>&1 &
	PIDS+=($!)
	NAMES+=("$1")
	LOGS+=("$LOG_DIR/$1.log")
}
view_session() {
	view host4
	wait_for host4 1 "^\[net\] hosting" "hosting"
	view client4
	wait_for host4 1 "^CHECK start the late joiner" "the client at the screen, for the late joiner to find"
	view late4
	finish
}
SESSIONS=()
session() {  # session PORT FUNCTION: run one in the background
	( PIDS=(); NAMES=(); LOGS=(); SESSION_PORT="$1"; "$2" ) &
	SESSIONS+=($!)
	[ "$WORLD" != jerry_rig_v2 ] || wait "$!" || true
}
session "$PORT" offers_session
session "$((PORT + 500))" terminal_session
session "$((PORT + 1000))" docket_session
session "$((PORT + 1))" view_session
for pid in "${SESSIONS[@]}"; do wait "$pid" || true; done
[ ! -e "$LOG_DIR/stopped" ] || fail "$(cat "$LOG_DIR/stopped")"
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
H="$LOG_DIR/host.log"
C="$LOG_DIR/client.log"
L="$LOG_DIR/late.log"
for name in client late; do
	grep -q "connected as peer" "$LOG_DIR/$name.log" || fail "$name never connected"
done

# What the host sent, whole and in order. Thruster 1 is off from the first take on.
ALL="recycler,goats,beacon,inspector"
NEAR="18.0 gas 12.0 min in range"
FAR="60.0 gas 35.0 min in range with a fuel stop"
DEAD="0.0 gas inf min no thrust"
cat >"$LOG_DIR/want.states" <<EOF
[contracts] $ALL showing recycler taken none: $NEAR
[contracts] $ALL showing goats taken none: 27.0 gas 17.0 min in range
[contracts] $ALL showing beacon taken none: 36.0 gas 22.0 min in range
[contracts] $ALL showing inspector taken none: $FAR
[contracts] $ALL showing recycler taken none: $NEAR
[contracts] $ALL showing inspector taken none: $FAR
[contracts] $ALL showing inspector taken goats: $DEAD
[contracts] $ALL showing inspector taken none: $DEAD
[contracts] $ALL showing inspector taken inspector: $DEAD
[contracts] $ALL showing recycler taken inspector: $DEAD
EOF
states() { grep "^\[contracts\]" "$1" || true; }
diff "$LOG_DIR/want.states" <(states "$H") || fail "the host's contracts aren't the expected ones (<)"
# A joining peer can hear of the contracts before the engines, so its first line may
# have other trip numbers. The lines below check those.
no_trip() { sed 's/: .*//'; }
diff <(states "$H" | no_trip) <(states "$C" | no_trip) || fail "the client's contracts aren't the host's (<)"
diff <(states "$H" | tail -n 2 | no_trip) <(states "$L" | no_trip) || fail "the late joiner's contracts aren't the host's (<)"

# Who may take what.
diff - <(grep "^\[bot\] take" "$H") <<EOF || fail "the host could take the wrong contracts"
[bot] take drums: false
[bot] take goats: true
[bot] take recycler: false
[bot] take inspector: true
EOF
[ "$(grep "^\[bot\] take" "$C")" = "[bot] take recycler: false" ] || fail "a client took a contract itself"

# What each peer works out, logged when it changes. At the end the lever is on again.
last_line() { awk '/session ended/ { exit } /\[main\] contracts/ { last = $0 } END { print last }' "$1"; }
for name in host client late; do
	[ "$(last_line "$LOG_DIR/$name.log")" = "[main] contracts $ALL showing recycler taken inspector: $NEAR" ] \
		|| fail "$name ended up with: $(last_line "$LOG_DIR/$name.log")"
	awk -v want="$DEAD" '/\[main\] contracts/ && index($0, want) { found = 1 } END { exit !found }' "$LOG_DIR/$name.log" \
		|| fail "$name never saw the ship without thrust"
done

LATE_GOT="$(states "$L" | sed -n 1p)"

# --- Who uses the terminal ---
H="$LOG_DIR/host2.log"
C="$LOG_DIR/client2.log"
L="$LOG_DIR/late2.log"
peer() { sed -n 's/.*connected as peer \([0-9]*\).*/\1/p' "$1" | sed -n 1p; }
CLIENT="$(peer "$C")"
LATE="$(peer "$L")"
[ -n "$CLIENT" ] && [ -n "$LATE" ] || fail "a client never connected to the second session"
# used LOG: what the terminal, the board and the recycler did, with names for the peers.
used() {
	{ grep -E "^\[(terminal|contracts|recycler)\]" "$1" || true; } | sed -e "s/$CLIENT/client/" -e "s/$LATE/late/" \
		-e 's/user 1 /user host /;s/denied 1$/denied host/;s/user 0 /user nobody /' \
		-e 's/^\[contracts\] .* showing \([a-z]*\) .*/showing \1/;s/^\[terminal\] //;s/^\[recycler\] failed.*/ALARM/;s/^\[recycler\] //'
}
cat >"$LOG_DIR/want.used" <<EOF
showing recycler
user client page map
showing goats
user client page list
denied host
user nobody page list
user client page list
denied late
user nobody page list
user late page list
showing beacon
user late page map
ALARM
user nobody page map
denied late
working
user late page map
user nobody page map
user host page map
user nobody page map
user late page map
user nobody page map
user client page map
showing inspector
EOF
diff "$LOG_DIR/want.used" <(used "$H") || fail "the terminal's users aren't the expected ones (<)"
# Peers hear of everything but the refusals, after what was true when they connected
# (in any order).
heard() { used "$1" | grep -v denied; }
from_first() { awk -v who="user $1 " 'index($0, who) == 1 { go = 1 } go'; }
diff <(heard "$H" | from_first client) <(heard "$C" | from_first client) || fail "the client's terminal isn't the host's (<)"
[ "$(heard "$L" | sed -n 1,3p | sort | tr '\n' ',')" = "showing goats,user client page list,working," ] \
	|| fail "the late joiner started with: $(heard "$L" | sed -n 1,3p)"
# The late joiner quits after its third time at the terminal.
diff <(heard "$H" | from_first late | sed '/^user nobody/{x;s/^/n/;/^n\{4\}$/{x;q;};x;}' | sed '$d') <(heard "$L" | from_first late) \
	|| fail "the late joiner's terminal isn't the host's (<)"

# What each peer's screen says, logged when it changes.
screens() { sed -n 's/^\[main\] terminal user [0-9]* page [a-z]*: //p' "$1" | uniq; }
for name in host2 client2 late2; do
	screens "$LOG_DIR/$name.log" >"$LOG_DIR/$name.screens"
	awk '!alarm && /^Contracts .* 3 of 4 .* Beacon 12, no reply/ { before = $0 }
		/^ALARM .* Oxygen recycler failed .* Engine room: cartridge spent/ { alarm = 1 }
		alarm && /^Contracts/ { after = $0; exit }
		END { exit !(alarm && before != "" && before == after) }' "$LOG_DIR/$name.screens" \
		|| fail "$name's screen didn't show the beacon, the alarm, then the beacon again"
done
LIST="$(awk '/ Min \| Danger \| Pay / { last = $0 } END { print last }' "$LOG_DIR/host2.screens")"
[ -n "$LIST" ] || fail "the host's screen never showed the list"
for name in client2 late2; do
	awk -v want="$LIST" '$0 == want { found = 1 } END { exit !found }' "$LOG_DIR/$name.screens" || fail "$name's list isn't the host's"
done
diff <(tail -n 1 "$LOG_DIR/host2.screens") <(tail -n 1 "$LOG_DIR/client2.screens") || fail "the client's last screen isn't the host's (<)"

# The client's second time at the terminal is with gravity off. Give it a second to
# stop, then it must stay where it is, within 2 cm: rounding in the physics moves it by 0.2 mm
# a second.
awk -v me="user $CLIENT " -v player="[main] player $CLIENT " '
	/^\[terminal\]/ { now = index($0, me) > 0; if (now && !using) visit++; using = now; seen = 0 }
	using && visit == 2 && index($0, player) == 1 && ++seen > 2 {
		sub(/ roll.*/, ""); at = $0; gsub(/.*\(|\)/, ""); split($0, now_at, ", ")
		for (i = 1; i <= 3; i++) {
			if (!count) first[i] = now_at[i]
			else if ((now_at[i] - first[i]) ^ 2 > 0.02 ^ 2 + 1e-9) moved = 1
		}
		count++
	}
	END { if (moved || count < 3) { print count " samples, last " at; exit 1 } }' "$C" || fail "the client drifted while using the terminal"

# --- The docket ---
H="$LOG_DIR/host3.log"
C="$LOG_DIR/client3.log"
CLIENT="$(peer "$C")"
[ -n "$CLIENT" ] || fail "the client never connected to the third session"
# dockets LOG: the dockets, the taken contract each time it changes, and the refusals.
dockets() {
	{ grep -E "^\[(docket|contracts|terminal)\]" "$1" || true; } | sed -n -e "s/$CLIENT/client/;s/by 1$/by host/" \
		-e 's/^\[terminal\] \(denied .* a docket\)/\1/p;s/^\[terminal\] \(no docket\)/\1/p;s/^\[docket\] //p;s/^\[contracts\] .* taken \([a-z]*\):.*/taken \1/p' \
		| awk '/^taken/ { if ($0 == last) next; last = $0 } { print }'
}
cat >"$LOG_DIR/want.dockets" <<EOF
taken none
denied client a docket
no docket for seeds: too far for this ship
no docket for drums: that job isn't on offer
Docket1 for recycler secured in DocketSlot
Docket1 gone
Docket2 for goats secured in DocketSlot
Docket2 for goats held by client
Docket2 for goats held by host
taken goats
Docket2 for goats secured in DocketClip
no docket for goats: take the docket off the pilot's desk first
taken none
Docket2 for goats held by client
Docket2 gone
Docket3 for beacon secured in DocketSlot
Docket3 for beacon held by client
Docket3 for beacon loose
Docket3 gone
Docket4 for beacon secured in DocketSlot
Docket4 for beacon held by client
Docket4 for beacon loose
no docket for beacon: no thrust, start a thruster first
Docket4 for beacon held by host
taken beacon
Docket4 for beacon secured in DocketClip
Docket4 gone
EOF
diff "$LOG_DIR/want.dockets" <(dockets "$H") || fail "the dockets aren't the expected ones (<)"
# A peer hears of a docket and the contract it takes in either order, so compare those apart.
where() { dockets "$1" | grep "^Docket" || true; }
takes() { dockets "$1" | grep "^taken" || true; }
from_line() { awk -v from="$1" '$0 == from { go = 1 } go'; }
# The client quits holding Docket4.
diff <(where "$H" | sed '/^Docket4 for beacon held by client/q') <(where "$C" | sed '$d') || fail "the client's dockets aren't the host's (<)"
diff <(takes "$H" | sed '$d') <(takes "$C") || fail "the client's taken contracts aren't the host's (<)"
[ "$(grep "^\[bot\] hand" "$C" | tr '\n' ',')" = "[bot] hand Docket2,[bot] hand empty," ] || fail "printing didn't empty the client's hand"
# Each late joiner starts with the docket where it is, for the right contract, and the right taken one.
for late in "slot3|Docket2 for goats secured in DocketSlot|none" "hand3|Docket2 for goats held by host|none" \
		"clip3|Docket2 for goats secured in DocketClip|goats"; do
	IFS='|' read -r name docket taken <<<"$late"
	[ "$(where "$LOG_DIR/$name.log" | sed -n 1p)" = "$docket" ] || fail "$name started with: $(where "$LOG_DIR/$name.log" | sed -n 1p)"
	[ "$(takes "$LOG_DIR/$name.log" | sed -n 1p)" = "taken $taken" ] || fail "$name started with: $(takes "$LOG_DIR/$name.log" | sed -n 1p)"
done
L="$LOG_DIR/clip3.log"
diff <(where "$H" | from_line "Docket2 for goats secured in DocketClip") <(where "$L") || fail "the late joiner's dockets aren't the host's (<)"
diff <(takes "$H" | from_line "taken goats") <(takes "$L") || fail "the late joiner's taken contracts aren't the host's (<)"
grep -q "^\[bot\] sees Docket4 .*secured in DocketClip, Beacon 12, no reply" "$L" || fail "the late joiner's docket doesn't say what it's for"

# --- The user's view ---
if grep -HE "^  FAILED" "$LOG_DIR"/{host4,client4,late4}.log; then
	fail "the view at the terminal isn't right"
fi
for name in host4 client4 late4; do
	grep -q "^PASS" "$LOG_DIR/$name.log" || fail "$name didn't finish"
done
stands() { sed -n "s/^$1 //p" "$LOG_DIR/$2.log"; }
[ "$(stands STANDS client4 | wc -l)" -eq 2 ] || fail "the client didn't say twice how it stands"
diff <(stands STANDS client4) <(stands SEES host4) || fail "the host doesn't see the client stand and look as it did (<)"
diff <(stands STANDS client4 | sed -n 1p) <(stands SEES late4) || fail "the late joiner doesn't see the client stand and look as it did (<)"

echo "PASS: contracts match on every peer:"
echo "      stepped through the offers, twice at once and round both ends; took goats, gave it up, took inspector; refused one not on offer, a second one and a client's own"
echo "      shutting the thruster off left no thrust on every peer; the late joiner got: $LATE_GOT"
echo "      the terminal: one user at a time, freed by stepping away, moving off, an alarm, a blackout and leaving; the same screen on every peer; no drifting in zero-g"
echo "      the docket: printed, handed over, clipped and taken off, with gravity on and off; refused 5 ways; a new one replaces one in the slot, in a hand or loose; 3 late joiners see it in the slot, a hand and on the clip"
echo "      the view: the whole screen from everywhere E works, in 3 fields of view and 4 windows, and back again after leaving, an alarm, a blackout, being moved and the end, partway and tilted too"
rm -rf "$LOG_DIR"
