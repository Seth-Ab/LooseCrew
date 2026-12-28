#!/usr/bin/env bash
# Headless check of the contracts on offer aboard the Jerry-Rig.
#
# First, without a session (contract_test.gd): every contract in assets/contracts/
# loads and is complete, the random offers are four or five different ones with a
# gentle one in range, gas, reach and minutes match numbers worked out by hand, and
# every contract's text fits both pages of the terminal's screen.
# A host without --contracts then puts up a random four or five.
#
# Then a host and two clients. The host offers recycler, goats, beacon, inspector.
#   host (--bot-contracts-host)  tries to take a contract that isn't on offer, takes
#                                goats, tries a second one, gives goats up, takes
#                                inspector, and quits at 20 s.
#   client (--bot-contracts)     at the contract terminal, steps through the offers, twice at once and round
#                                both ends, tries to take one itself (refused), and
#                                goes and shuts thruster 1 off, which leaves the
#                                terminal, and later turns it on again.
#   late                         joins at 12 s, with inspector taken and no thrust.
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
#                                and steps up in its place, and quits at 36 s.
#   late (--bot-terminal-late)   joins at 8 s with the client at the list. It's
#                                refused and can't browse, steps up once the client
#                                has left, is sent away by the alarm, can't browse
#                                during it, steps up again after the repair and after
#                                its blackout, and quits while using the terminal.
#
# Checks: the host's states and refusals come in that order, both clients get exactly
# the states the host sent, the same text is on every peer's screen (the alarm, then
# the same offer as before it), and the client doesn't drift. Pass --latency=MS to
# run
# both with simulated delay. The second session runs beside the first, on PORT + 500.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24635}"
LOG_DIR="$(mktemp -d)"
LATE_JOIN_AT=12
WATCHDOG_S=60

fail() { echo "FAIL: $1 (logs in $LOG_DIR)"; exit 1; }

STATUS=0
"$GODOT" --headless --path . -s res://tools/contract_test.gd >"$LOG_DIR/catalog.log" 2>&1 || STATUS=$?
grep -E "^(PASS|FAIL)" "$LOG_DIR/catalog.log" || true
[ "$STATUS" -eq 0 ] || fail "contract_test.gd exited with status $STATUS"
grep -q "^PASS" "$LOG_DIR/catalog.log" || fail "contract_test.gd didn't finish"

"$GODOT" --headless --path . --quit-after 60 -- --port="$PORT" --host >"$LOG_DIR/random.log" 2>&1 \
	|| fail "the host with random offers didn't run"
OFFERS="$(sed -n 's/^\[contracts\] \([a-z,]*\) showing .*/\1/p' "$LOG_DIR/random.log")"
[[ "$OFFERS" =~ ^[a-z]+(,[a-z]+){3,4}$ ]] || fail "a host without --contracts offered: $OFFERS"

EXTRA_ARGS=("$@")
PIDS=()
SESSION_PORT="$PORT"
run() {  # run NAME ARGS...: start one headless instance logging to NAME.log
	local name="$1"; shift
	"$GODOT" --headless --path . -- --port="$SESSION_PORT" --world=jerry_rig --log-players "$@" \
		${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$name.log" 2>&1 &
	PIDS+=($!)
}
finish() {  # finish: wait for every instance, then look for errors in the logs
	( sleep "$WATCHDOG_S"; touch "$LOG_DIR/watchdog"; kill "${PIDS[@]}" 2>/dev/null ) &
	local watchdog=$!
	for pid in "${PIDS[@]}"; do wait "$pid" || true; done
	kill "$watchdog" 2>/dev/null || true
	wait "$watchdog" 2>/dev/null || true
	PIDS=()
	[ ! -e "$LOG_DIR/watchdog" ] || fail "an instance was still running after ${WATCHDOG_S} s"
	if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
		fail "errors in logs"
	fi
}
OFFER=--contracts=recycler,goats,beacon,inspector
run host --host --bot-contracts-host "$OFFER"
sleep 1
run client --join=127.0.0.1 --bot-contracts --quit-on-end
SESSION_PORT=$((PORT + 500))
run host2 --host --bot-terminal-host "$OFFER"
sleep 1
run client2 --join=127.0.0.1 --bot-terminal --quit-on-end
sleep 7
run late2 --join=127.0.0.1 --bot-terminal-late --quit-on-end
sleep "$((LATE_JOIN_AT - 9))"
SESSION_PORT="$PORT"
run late --join=127.0.0.1 --quit-on-end
finish
H="$LOG_DIR/host.log"
C="$LOG_DIR/client.log"
L="$LOG_DIR/late.log"
for name in client late; do
	grep -q "connected as peer" "$LOG_DIR/$name.log" || fail "$name never connected"
done

# What the host sent, whole and in order. Thruster 1 is off from the first take on.
ALL="recycler,goats,beacon,inspector"
NEAR="18.0 gas 18.0 min in range"
FAR="60.0 gas 55.0 min in range with a fuel stop"
DEAD="0.0 gas inf min no thrust"
cat >"$LOG_DIR/want.states" <<EOF
[contracts] $ALL showing recycler taken none: $NEAR
[contracts] $ALL showing goats taken none: 27.0 gas 26.0 min in range
[contracts] $ALL showing beacon taken none: 36.0 gas 34.0 min in range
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
# have other trip numbers. The once-a-second lines below check those.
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

# What each peer works out once a second, before the end: the lever is on again.
last_line() { awk '/session ended/ { exit } /\[main\] contracts/ { sub(/ t=.*/, ""); last = $0 } END { print last }' "$1"; }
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

# What each peer's screen says, once a second.
screens() { sed -n 's/^\[main\] terminal user [0-9]* page [a-z]*: //p' "$1" | uniq; }
for name in host2 client2 late2; do
	screens "$LOG_DIR/$name.log" >"$LOG_DIR/$name.screens"
	awk '!alarm && /^Contracts .* 3 of 4 .* A voice on the beacon/ { before = $0 }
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
# stop, then it must stay where it is.
awk -v me="user $CLIENT " -v player="[main] player $CLIENT " '
	/^\[terminal\]/ { now = index($0, me) > 0; if (now && !using) visit++; using = now; seen = 0 }
	using && visit == 2 && index($0, player) == 1 && ++seen > 2 { sub(/ roll.*/, ""); if (count++ && $0 != at) moved = 1; at = $0 }
	END { if (moved || count < 3) { print count " samples, last " at; exit 1 } }' "$C" || fail "the client drifted while using the terminal"

echo "PASS: contracts match on every peer:"
echo "      stepped through the offers, twice at once and round both ends; took goats, gave it up, took inspector; refused one not on offer, a second one and a client's own"
echo "      shutting the thruster off left no thrust on every peer; the late joiner got: $LATE_GOT"
echo "      the terminal: one user at a time, freed by stepping away, moving off, an alarm, a blackout and leaving; the same screen on every peer; no drifting in zero-g"
rm -rf "$LOG_DIR"
