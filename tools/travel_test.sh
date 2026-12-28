#!/usr/bin/env bash
# Headless check of a trip aboard the Jerry-Rig: leaving, travelling, stopping and
# arriving (ShipState), the lever and the docket on the pilot's desk.
#
# Bots take each step once they see what it needs, and tell each other what they've seen
# (by the name in their look), as in contract_test.sh. This script starts the late
# joiners when the host's log says that what they should find is there.
#
# The host offers seeds, inspector and goats, and trips run at 100x (--travel-scale=100).
# The inspector is 20 parsecs off, by Lantern Stop. On one scrap thruster that's
# 40 minutes, so 24 s here, at 0.8333 parsecs/s. The host starts with 25 gas, enough
# for the 7 parsecs to Lantern Stop, which fills the tank for the other 13.
#   client (--bot-travel)      holds E on the lever with no docket clipped, with one too
#                              far, and with no thrust (all refused). A tap does nothing.
#                              Then it leaves, is refused a second time, can't take the
#                              docket off and asks for it anyway (refused), unhooks the
#                              only thruster, connects it again, and repairs the
#                              recycler. Once there it's refused the lever, takes the
#                              docket off, clips it again and is refused, because the
#                              ship is there. Then it takes it off and leaves
#                              for the goats, 29 parsecs from there.
#   host (--bot-travel-host)   prints the dockets, stops and starts the thruster, turns
#                              gravity off, fails the recycler on the way, and quits
#                              with the ship on its second trip.
#   late (--bot-travel-late)   joins while the ship is stopped partway.
#   after (--bot-travel-after) joins once it has arrived.
#
# Checks: the host's trip and refusals come in that order, every peer gets exactly the
# trip the host sent, and the same distance and time left. The trip takes 24 s, not
# counting the stop. The console says the right thing on every peer, and the alarm
# instead during it. The window is given ShipState's speed on every peer, its stars move
# while the ship does and are still when it is. Nothing loose moves, with gravity off.
# The tank fills once, on the way, on every peer. After arriving, every peer measures
# from there. Every peer's trip is reset after the session.
#
# Alongside, on PORT + 10, a host alone flies 6 parsecs with fitted-out engines
# (--bot-travel-fitted) and shuts two of them off and on again on the way. The speed
# must follow.
#
# Pass --latency=MS to run it with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24680}"
LOG_DIR="$(mktemp -d)"
LOG_WAIT_S=60
WATCHDOG_S=150

EXTRA_ARGS=("$@")
PIDS=()
NAMES=()
run() {  # run NAME PORT ARGS...: start one headless instance logging to NAME.log
	local name="$1" port="$2"; shift 2
	: >"$LOG_DIR/$name.log"
	"$GODOT" --headless --path . -- --port="$port" --world=jerry_rig --log-players "$@" \
		${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$name.log" 2>&1 &
	PIDS+=($!)
	NAMES+=("$name")
}
fail() {
	kill "${PIDS[@]}" 2>/dev/null || true
	echo "FAIL: $1 (logs in $LOG_DIR)"
	exit 1
}
check_bots() {
	local name gave_up
	for name in "${NAMES[@]}"; do
		gave_up="$(sed -n 's/^\[bot\] \(.* gave up at step .*\)/\1/p' "$LOG_DIR/$name.log")"
		[ -z "$gave_up" ] || fail "$name: $gave_up"
	done
}
wait_for() {  # wait_for PATTERN WHAT: until a line of the host's log matches
	local deadline=$((SECONDS + LOG_WAIT_S))
	while [ "$(grep -cE "$1" "$LOG_DIR/host.log" || true)" -lt 1 ]; do
		check_bots
		kill -0 "${PIDS[0]}" 2>/dev/null || fail "the host ended before: $2"
		[ "$SECONDS" -lt "$deadline" ] || fail "the host didn't get to this in $LOG_WAIT_S s: $2"
		sleep 0.2
	done
}
run host "$PORT" --host --bot-travel-host --contracts=seeds,inspector,goats --travel-scale=100 --fuel=25
run fitted "$((PORT + 10))" --host --bot-travel-fitted --contracts=recycler --travel-scale=10 --engine-preset=fitted
wait_for "^\[net\] hosting" "hosting"
run client "$PORT" --join=127.0.0.1 --bot-travel --quit-on-end
wait_for "^\[ship\] travelling .* speed 0\.0000" "the ship stopped on its way"
run late "$PORT" --join=127.0.0.1 --bot-travel-late --quit-on-end
wait_for "^\[ship\] arrived" "the ship arrived"
run after "$PORT" --join=127.0.0.1 --bot-travel-after --quit-on-end
DEADLINE=$((SECONDS + WATCHDOG_S))
for pid in "${PIDS[@]}"; do
	while kill -0 "$pid" 2>/dev/null; do
		check_bots
		[ "$SECONDS" -lt "$DEADLINE" ] || fail "an instance was still running after $WATCHDOG_S s"
		sleep 0.5
	done
done
check_bots
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi
H="$LOG_DIR/host.log"
CLIENT="$(sed -n 's/.*connected as peer \([0-9]*\).*/\1/p' "$LOG_DIR/client.log" | sed -n 1p)"
[ -n "$CLIENT" ] || fail "the client never connected"

# trips LOG: each new phase, contract and speed a peer had, and the host's refusals.
trips() {
	sed -n -e "s/$CLIENT/client/" -e 's/^\[ship\] \(refused .*\)/\1/p' -e 's/^\[ship\] \(parked at [a-z]*\) t=.*/\1/p' \
		-e 's/^\[ship\] \([a-z]* [a-z]*\) .* speed \([0-9.]*\),.*/\1 \2/p' -e 's/^\[item\] \(Docket. denied .*\)/\1/p' "$1"
}
diff - <(trips "$H") <<END || fail "the host's trip isn't the expected one (<)"
refused client: no docket on the clip
refused client: too far for this ship
refused client: no thrust, start a thruster first
travelling inspector 0.8333
refused client: the ship is already on its way
Docket2 denied a request from client (secured in DocketClip)
travelling inspector 0.0000
travelling inspector 0.8333
arrived inspector 0.0000
refused client: the ship has already arrived
parked at yard
refused client: the ship is already there
travelling goats 0.8333
END
moves() { trips "$1" | { grep -vE "^refused|denied" || true; }; }
diff <(moves "$H") <(moves "$LOG_DIR/client.log") || fail "the client's trip isn't the host's (<)"
diff <(moves "$H" | sed 1d) <(moves "$LOG_DIR/late.log") || fail "the late joiner's trip isn't the host's (<)"
diff <(moves "$H" | sed 1,3d) <(moves "$LOG_DIR/after.log") || fail "the second late joiner's trip isn't the host's (<)"
[ "$(grep -c "^\[ship\] can't leave" "$LOG_DIR/client.log")" -eq 6 ] || fail "the client wasn't told why each time"

# How long it took, without the stop.
TOOK="$(awk '/^\[ship\]/ && match($0, /t=[0-9.]+$/) {
		t = substr($0, RSTART + 2) + 0
		if (moving) sum += t - from
		moving = /travelling/ && !/speed 0\.0000/; from = t
		if (/arrived/) { printf "%.2f", sum; exit } }' "$H")"
awk -v took="$TOOK" 'BEGIN { exit !(took > 23.5 && took < 24.8) }' || fail "the trip took $TOOK s, not 24"
# It filled up on the way, once, and every peer saw that.
awk '/^\[ship\] travelling inspector/ { going = 1 } /^\[ship\] arrived/ { going = 0 }
	/^\[engine\]/ && going && was ~ /^25\./ && $2 ~ /^40\./ { filled++ } /^\[engine\]/ { was = $2 }
	/^\[main\] trip travelling inspector/ { split($5, at, "/")
		if ((at[1] < 6.9 && was !~ /^25\./) || (at[1] > 7.9 && was !~ /^40\./)) { print at[1] " parsecs with " was; bad = 1 } }
	END { exit bad || filled != 1 }' "$H" || fail "the ship didn't refuel at Lantern Stop"
for name in client late; do
	[ "$(sed -n 's/^\[engine\] \([0-9.]*\)\/40 gas.*/\1/p' "$LOG_DIR/$name.log" | uniq | tail -n 2 | tr '\n' ' ')" = "25.0 40.0 " ] || fail "$name didn't see the ship refuel"
done
# The routes, and where everyone measures from afterwards: the seeds are 16 parsecs from
# the yard, and were 36 from the start.
for name in host client late after; do
	awk '/^\[ship\] travelling goats .* on yard>lantern>berth>relay/ { found = 1 } END { exit !found }' "$LOG_DIR/$name.log" || fail "$name didn't see the second route"
	awk '/session ended/ { exit } /^\[main\] contracts/ { last = $0 } END { exit last !~ /showing seeds .*: 48\.0 gas 40\.0 min too far/ }' "$LOG_DIR/$name.log" \
		|| fail "$name doesn't measure from where the ship is"
done
awk '/^\[main\] contracts .* showing seeds .*: 108\.0 gas 80\.0 min too far/ { found = 1 } END { exit !found }' "$LOG_DIR/client.log" || fail "the client didn't measure from the start"
# It stopped and carried on at the same place.
awk '/^\[ship\] travelling/ { split($4, at, "/"); if (++n == 2) stop = at[1]; if (n == 3) { exit !(stop > 0 && at[1] - stop < 0.05 && at[1] >= stop) } }' "$H" \
	|| fail "the ship didn't carry on from where it stopped"

# Once a second each peer logs how far it is. Compare that with the host's two samples
# around it: 0.35 parsecs is 0.4 s. The second late joiner has only a second or two.
for name in client late after; do
	awk '
		!/^\[main\] trip [a-z]* inspector/ { next }
		{ split($5, a, "/"); t = $0; sub(/.*t=/, "", t); t += 0; phase = $3 }
		NR == FNR { ht[++n] = t; hc[n] = a[1]; hp[n] = phase; next }
		{
			for (i = 1; i < n; i++) if (ht[i] <= t && t <= ht[i + 1] && ht[i + 1] - ht[i] < 1.5 && hp[i] == phase && hp[i + 1] == phase) {
				want = hc[i] + (hc[i + 1] - hc[i]) * (t - ht[i]) / (ht[i + 1] - ht[i])
				if (hc[i + 1] < hc[i]) continue
				off = a[1] - want; if (off < 0) off = -off
				# A stop or a start between two samples bends the line.
				if (off > 0.35 && hc[i + 1] - hc[i] > 0.7) { print "at " t ": " a[1] ", the host " want; bad = 1 }
				if (off > 0.85) { print "at " t ": " a[1] ", the host " want; bad = 1 }
				count++
			}
		}
		END { if (count < least) print count + 0 " samples"; exit bad || count < least }' \
		least="$([ "$name" = after ] && echo 1 || echo 5)" "$H" "$LOG_DIR/$name.log" || fail "$name's distance isn't the host's"
done

# What the consoles say.
console() {  # console NAME REGEX WHAT
	awk -v want="$2" '/^\[main\] console/ && $0 ~ want { found = 1 } END { exit !found }' "$LOG_DIR/$1.log" || fail "$1's console never showed $3"
}
for name in host client late; do
	console "$name" "ALL SYSTEMS NORMAL [|] TO MORROW YARD  0:[0-2][0-9] LEFT [|] CABIN AIR" "the time left"
	console "$name" "TO MORROW YARD  STOPPED: NO THRUST" "that the ship stopped"
	console "$name" "SHIP STATUS [|] ALARM: OXYGEN RECYCLER FAILED .* CARTRIDGE SPENT [|] CABIN AIR" "the alarm on the way"
done
for name in host client late after; do
	console "$name" "ARRIVED AT MORROW YARD" "that the ship arrived"
	awk '/^\[main\] console/ && /ALARM/ && /MORROW/ { bad = 1 } END { exit bad }' "$LOG_DIR/$name.log" || fail "$name's console showed the trip in an alarm"
done
# The window. Each second a peer logs its trip and then what the window was last given,
# which can be a frame older than a change (a [ship] line). The stars take 2 s to
# change speed (EASE_S) and the planet 4 s to go, so the rest is checked after that.
for name in host client late after fitted; do
	awk -v name="$name" '
		function time(line) { sub(/.*t=/, "", line); return line + 0 }
		/^\[ship\] [a-z]+( |$).* t=/ && !/refused/ { changed = time($0); same = 0 }
		/^\[main\] trip [a-z]+ .*t=/ && !/after session/ {
			phase = $3; speed = 0
			if (match($0, /speed [0-9.]+/)) speed = substr($0, RSTART + 6, RLENGTH - 6) + 0
		}
		/^\[main\] window/ {
			t = time($0); lines++
			if ($4 + 0 != speed && t - changed > 0.1) { print "at " t ": given " $4 ", the ship does " speed; bad = 1 }
			if (t - changed > 2.3) {
				if ((speed > 0) != ($6 + 0 > 0)) { print "at " t ": flow " $6 " at speed " speed; bad = 1 }
				if (same && (speed > 0) != ($8 != at)) { print "at " t ": the stars went from " at " to " $8 " at speed " speed; bad = 1 }
				seen[phase (speed > 0 ? " moving" : " still")]++; same = 1; at = $8
			}
			if (t - changed > 4.3 && phase == "travelling" && $10 + 0 != 1) { print "at " t ": the planet is at " $10; bad = 1 }
		}
		END {
			if (name == "fitted") exit bad || lines < 4
			if (name != "after" && !(seen["travelling moving"] > 2 && seen["travelling still"])) { print "not seen moving and stopped"; bad = 1 }
			if (!seen["arrived still"]) { print "not seen still after arriving"; bad = 1 }
			exit bad
		}' "$LOG_DIR/$name.log" || fail "$name's window doesn't follow the ship"
done
# It failed and was repaired between leaving and arriving.
awk '/^\[ship\] travelling/ { going = 1 } /^\[ship\] arrived/ { going = 0 } going && /^\[recycler\] failed: cartridge spent/ { failed = 1 }
	going && failed && /^\[recycler\] working/ { fixed = 1 } END { exit !fixed }' "$H" || fail "the recycler wasn't repaired on the way"

# Nothing loose moves, from just before the ship first leaves until the host quits.
awk '/^\[game\] gravity off/ { go = 1 }
	go && /^\[main\] item (AirTank|GrapplingHook)/ && /loose/ {
		at = $0; sub(/^[^(]*\(/, "", at); sub(/\).*/, "", at); split(at, p, ", ")
		if (!($3 in n)) { x[$3] = p[1]; y[$3] = p[2]; z[$3] = p[3]; items++ }
		n[$3]++
		d = sqrt((p[1] - x[$3]) ^ 2 + (p[2] - y[$3]) ^ 2 + (p[3] - z[$3]) ^ 2)
		if (d > 0.03) { print $3 " moved " d " m"; bad = 1; exit } }
	END { if (items < 5) print items + 0 " loose items"; exit bad || items < 5 }' "$H" || fail "something loose moved during the trip"

# The host quits with the ship on its way. It logs nothing after that.
for name in client late after; do
	grep -q "^\[main\] trip after session end: parked at berth$" "$LOG_DIR/$name.log" || fail "$name's trip wasn't reset"
done

# 6 parsecs on thrust 13 take the least there is, 1 minute. On 8 they take 1.5, on 3
# they take 4.
diff - <(trips "$LOG_DIR/fitted.log") <<END || fail "the speed doesn't follow the thrusters (<)"
travelling recycler 1.0000
travelling recycler 0.6667
travelling recycler 0.2500
travelling recycler 0.6667
travelling recycler 1.0000
arrived recycler 0.0000
END

echo "PASS: a trip matches on every peer:"
echo "      left by holding the lever, refused 6 ways and told why; 40 minutes at 100x took $TOOK s and a stop"
echo "      the docket stayed locked until arriving; the recycler failed and was repaired on the way; nothing loose moved"
echo "      the stars in every window moved with the ship and stopped with it"
echo "      it refuelled at Lantern Stop on the way; afterwards every peer measured from Morrow Yard, and the next trip left from there"
echo "      two late joiners found it stopped partway and arrived; every trip reset with the session; the speed follows the thrusters"
rm -rf "$LOG_DIR"
