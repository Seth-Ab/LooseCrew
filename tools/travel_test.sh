#!/usr/bin/env bash
# Headless check of a trip aboard the Jerry-Rig v2, or with --world=jerry_rig the Jerry-Rig: leaving, travelling, stopping and
# arriving (ShipState), the lever and the docket on the pilot's desk.
#
# Bots take each step once they see what it needs, and tell each other what they've seen
# (by the name in their look), as in contract_test.sh. This script starts the late
# joiners when the host's log says that what they should find is there.
#
# The host offers seeds, inspector and goats, and trips run at 50x (--travel-scale=50).
# The inspector is 20 parsecs off, by Lantern Stop. On one scrap thruster that's
# 20 minutes, so 24 s here, at 0.8333 parsecs/s. The host starts with 25 gas, and burns
# 21 of it on the 7 parsecs to Lantern Stop, which fills the tank for the other 13.
#   client (--bot-travel)      holds E on the lever with no docket clipped, with one too
#                              far, and with no thrust (all refused). A tap does nothing.
#                              Then it leaves, is refused a second time, can't take the
#                              docket off and asks for it anyway (refused), unhooks the
#                              only thruster, connects it again, and repairs the
#                              recycler. Once there it's refused the lever, takes the
#                              docket off after docking, is refused the lever again and
#                              hands the docket in at the terminal. Then it leaves for
#                              the goats, 29 parsecs from there. (Pay is payout_test.sh's.)
#   host (--bot-travel-host)   prints the dockets, stops and starts the thruster, turns
#                              gravity off, fails the recycler on the way, and quits
#                              with the ship on its second trip.
#   late (--bot-travel-late)   joins while the ship is stopped partway.
#   after (--bot-travel-after) joins once it has docked.
#
# Checks: the host's trip and refusals come in that order, every peer gets exactly the
# trip the host sent, and the same distance and time left. The trip takes 24 s, not
# counting the stop. The console says the right thing on every peer, and the alarm
# instead during it. The window is given ShipState's speed on every peer, its stars move
# while the ship does and are still when it is. Nothing loose moves, with gravity off.
# The gas goes down by 3 a parsec, the same on every peer, and the tank fills on the way
# and on arriving. After arriving, every peer measures
# from there. Every peer's trip is reset after the session.
#
# Alongside, on PORT + 10, a ship with fitted-out engines and 120 gas runs dry. It's 12
# parsecs to Beacon 12, which has no fuel, at 15x. The least is 4 minutes, 16 s.
#   fitted (--bot-travel-fitted)     the host. It leaves on the two efficient thrusters,
#                                    shuts one off and on again, and then starts the two
#                                    heavy ones, whose 14.4 gas a parsec is too much.
#   dry (--bot-travel-dry)           is refused a tow at the start, leaves, calls the tow
#                                    once the ship is dry, leaves again, arrives, and
#                                    calls another, because the host has left it too
#                                    little gas for any job from there.
#   dry-late (--bot-travel-dry-late) joins while the ship is dry.
# The speed and the gas must follow the thrusters on every peer. Both tows end at Berth 9
# with a full tank, and the job stays taken through the first.
#
# And on PORT + 5, a trip through rocks (RockKnocks): the 6 parsecs to the depot at 7.5x,
# so 48 s. --knocks=2,12,3 warns 2 s in, hits 12 s later and warns again 3 s after that,
# so knocks hit at about 14, 29 and 44 s, and the last warning would come too late. (Aboard
# the v2 both are longer, see below.)
#   rocks-host (--bot-knocks-host)  turns gravity off, takes the job and leaves. It turns
#                                   gravity on 3 s after the first knock.
#   rocks-client (--bot-knocks)     holds on to the bridge floor for the first knock, and
#                                   checks that its view shakes and stops.
#   rocks-late (--bot-knocks-late)  joins once the second warning is out, and stalls for
#                                   2 s in the third, just after asking for a ping. That
#                                   answer waits too, and must not move its countdown.
# Every peer must get the same knocks at the same time, and count down to them on the
# console. The knock moves every loose item, and nothing in a socket nor the player who
# holds on. After arriving everything is in the same place at the same moment on every
# peer, also what still rolls. The other trips
# run with --knocks=1,1,1 and must have none, because their lanes are clear.
#
# Pass --world=jerry_rig to run it aboard today's ship (default jerry_rig_v2) and
# --latency=MS to run it with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24680}"
LOG_DIR="$(mktemp -d)"
LOG_WAIT_S=60
WATCHDOG_S=150

WORLD=jerry_rig_v2
EXTRA_ARGS=()
for arg in "$@"; do
	case "$arg" in
		--world=*) WORLD="${arg#*=}" ;;
		*) EXTRA_ARGS+=("$arg") ;;
	esac
done
[ -f "scenes/ship/${WORLD}.tscn" ] || { echo "FAIL: unknown world '$WORLD'"; exit 2; }
# The v2 takes a few times as long to load. The late joiner in the rocks has to be in
# while the second warning is still running, so there the warnings are 30 s and the trip
# 3.4x, 106 s, with knocks at about 32, 65 and 98 s.
ROCKS_SCALE=7.5
ROCKS_KNOCKS=2,12,3
if [ "$WORLD" = jerry_rig_v2 ]; then
	ROCKS_SCALE=3.4
	ROCKS_KNOCKS=2,30,3
	LOG_WAIT_S=120
	WATCHDOG_S=300
fi
PIDS=()
NAMES=()
run() {  # run NAME PORT ARGS...: start one headless instance logging to NAME.log
	local name="$1" port="$2"; shift 2
	: >"$LOG_DIR/$name.log"
	"$GODOT" --headless --path . -- --port="$port" --world="$WORLD" --log-players "$@" \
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
start_when() {  # start_when HOST PATTERN WHAT NAME PORT ARGS...: run NAME once a line of HOST's log matches
	LEFT+=("$(printf '%s\x1f' "$@")")
}
start_all() {  # starts each of them as soon as it can, in any order
	local deadline=$((SECONDS + LOG_WAIT_S)) i j pid waiting
	while [ "${#LEFT[@]}" -gt 0 ]; do
		check_bots
		for i in "${!LEFT[@]}"; do
			IFS=$'\x1f' read -r -a waiting <<<"${LEFT[$i]}"
			if [ "$(grep -cE "${waiting[1]}" "$LOG_DIR/${waiting[0]}.log" || true)" -ge 1 ]; then
				unset "LEFT[$i]"
				run "${waiting[@]:3}"
				deadline=$((SECONDS + LOG_WAIT_S))
				continue
			fi
			for j in "${!NAMES[@]}"; do [ "${NAMES[$j]}" != "${waiting[0]}" ] || pid="${PIDS[$j]}"; done
			kill -0 "$pid" 2>/dev/null || fail "${waiting[0]} ended before: ${waiting[2]}"
			[ "$SECONDS" -lt "$deadline" ] || fail "${waiting[0]} didn't get to this in $LOG_WAIT_S s: ${waiting[2]}"
		done
		sleep 0.2
	done
}
LEFT=()
run host "$PORT" --host --bot-travel-host --contracts=seeds,inspector,goats --travel-scale=50 --fuel=25 --knocks=1,1,1
run fitted "$((PORT + 10))" --host --bot-travel-fitted --contracts=beacon --travel-scale=15 --engine-preset=fitted
run rocks-host "$((PORT + 5))" --host --bot-knocks-host --contracts=recycler --no-contract-scripts --travel-scale="$ROCKS_SCALE" --knocks="$ROCKS_KNOCKS"
start_when host "^\[net\] hosting" "hosting" client "$PORT" --join=127.0.0.1 --bot-travel --quit-on-end
start_when host "^\[ship\] travelling .* speed 0\.0000" "the ship stopped on its way" late "$PORT" --join=127.0.0.1 --bot-travel-late --quit-on-end
start_when host "^\[ship\] docked" "the ship docked" after "$PORT" --join=127.0.0.1 --bot-travel-after --quit-on-end
start_when fitted "^\[net\] hosting" "hosting" dry "$((PORT + 10))" --join=127.0.0.1 --bot-travel-dry --quit-on-end
start_when fitted "^\[ship\] travelling .* speed 0\.0000" "the ship ran dry" dry-late "$((PORT + 10))" --join=127.0.0.1 --bot-travel-dry-late --quit-on-end
start_when rocks-host "^\[net\] hosting" "hosting" rocks-client "$((PORT + 5))" --join=127.0.0.1 --bot-knocks --quit-on-end
start_when rocks-host "^\[knock\] 2 in " "the second warning" rocks-late "$((PORT + 5))" --join=127.0.0.1 --bot-knocks-late --quit-on-end
start_all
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
docked inspector 0.0000
refused client: hand in the docket at the contract terminal first
parked at yard
travelling goats 0.8333
END
moves() { trips "$1" | { grep -vE "^refused|denied" || true; }; }
diff <(moves "$H") <(moves "$LOG_DIR/client.log") || fail "the client's trip isn't the host's (<)"
diff <(moves "$H" | sed 1d) <(moves "$LOG_DIR/late.log") || fail "the late joiner's trip isn't the host's (<)"
diff <(moves "$H" | sed 1,4d) <(moves "$LOG_DIR/after.log") || fail "the second late joiner's trip isn't the host's (<)"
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
	/^\[engine\]/ && going && was !~ /^40\.0/ && $2 ~ /^40\.0/ { filled++ } /^\[engine\]/ { was = $2; gas = $2 + 0 }
	/^\[main\] engines [0-9]/ { gas = $3 + 0 }
	/^\[main\] trip travelling inspector/ { split($5, at, "/"); samples++
		off = gas - (at[1] < 7 ? 25 - 3 * at[1] : 40 - 3 * (at[1] - 7))
		if (off > 0.1 || off < -0.1) { print at[1] " parsecs with " gas " gas"; bad = 1 } }
	END { exit bad || !filled || samples < 20 }' "$H" || fail "the ship didn't burn 3 gas a parsec and refuel at Lantern Stop"
# Every peer has the host's gas. It's compared like the distance below, with the host's
# samples around it. A sample may be off by what 0.6 s burn, because the rate changes with
# the thrusters. Those where the tank was filled don't count, nor those where the fitted
# bot drained it at once at the beacon: no thrusters burn anywhere near DRAIN gas a second.
gas() {  # gas HOST NAME LEAST
	awk -v least="$3" -v DRAIN=25 '
		!/^\[main\] engines [0-9]/ { next }
		{ t = $0; sub(/.*t=/, "", t); t += 0; g = $3 + 0 }
		NR == FNR { ht[++n] = t; hg[n] = g; next }
		{
			for (i = 2; i < n - 1; i++) if (ht[i] <= t && t <= ht[i + 1] && ht[i + 1] - ht[i] < 1.5) {
				if (hg[i + 1] > hg[i] || hg[i] > hg[i - 1] || hg[i + 2] > hg[i + 1]) continue
				rate = 0
				for (j = i - 1; j <= i + 1; j++) { r = (hg[j] - hg[j + 1]) / (ht[j + 1] - ht[j]); if (r > rate) rate = r }
				if (rate > DRAIN) continue
				off = g - hg[i] - (hg[i + 1] - hg[i]) * (t - ht[i]) / (ht[i + 1] - ht[i]); if (off < 0) off = -off
				if (off > 0.6 * rate + 0.11) { print "at " t ": " g " gas, " off " off the host"; bad = 1 }
				if (rate > 0) count++
			}
		}
		END { if (count < least) print count + 0 " samples"; exit bad || count < least }' \
		"$LOG_DIR/$1.log" "$LOG_DIR/$2.log" || fail "$2's gas isn't the host's"
}
gas host client 10
gas host late 5
gas host after 0
gas fitted dry 10
gas fitted dry-late 5
gas rocks-host rocks-client 10
# The routes, and where everyone measures from afterwards: the seeds are 16 parsecs from
# the yard, and were 36 from the start.
for name in host client late after; do
	awk '/^\[ship\] travelling goats .* on yard>lantern>berth>relay/ { found = 1 } END { exit !found }' "$LOG_DIR/$name.log" || fail "$name didn't see the second route"
	awk '/session ended/ { exit } /^\[main\] contracts/ { last = $0 } END { exit last !~ /showing seeds .*: 48\.0 gas 24\.0 min too far/ }' "$LOG_DIR/$name.log" \
		|| fail "$name doesn't measure from where the ship is"
done
awk '/^\[main\] contracts .* showing seeds .*: 108\.0 gas 44\.0 min too far/ { found = 1 } END { exit !found }' "$LOG_DIR/client.log" || fail "the client didn't measure from the start"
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
	console "$name" "All systems normal [|] To Morrow Yard  0:[0-2][0-9] left [|] Gas [0-9]+, range [0-9.]+ pc [|] Cabin air" "the time left and the gas"
	console "$name" "To Morrow Yard  Stopped: no thrust" "that the ship stopped"
	console "$name" "console ALARM [|] Oxygen recycler failed .* Cartridge spent [|] Cabin air" "the alarm on the way"
done
for name in host client late after; do
	[ "$name" = after ] || console "$name" "Arrived at Morrow Yard  Docking" "that the ship arrived"
	console "$name" "Docked at Morrow Yard [|] Hand in docket for pay" "that the ship docked"
	awk '/^\[main\] console/ && /ALARM/ && /Morrow/ { bad = 1 } END { exit bad }' "$LOG_DIR/$name.log" || fail "$name's console showed the trip in an alarm"
done
# The window. Each second a peer logs its trip and then what the window was last given,
# which can be a frame older than a change (a [ship] line). The stars take 2 s to
# change speed (EASE_S) and the planet 4 s to go, so the rest is checked after that.
for name in host client late after fitted dry dry-late; do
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
			if (name ~ /fitted|dry/) exit bad || lines < 4
			if (name != "after" && !(seen["travelling moving"] > 2 && seen["travelling still"])) { print "not seen moving and stopped"; bad = 1 }
			if (!seen["arrived still"] && !seen["docked still"]) { print "not seen still after arriving"; bad = 1 }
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

# 12 parsecs on thrust 3 take the least there is, 4 minutes, and so they do on 13. On 1.5
# they take 8.
D="$LOG_DIR/dry.log"
dry_trips() { sed -n -e 's/^\[ship\] \(parked at [a-z]*\) t=.*/\1/p' -e 's/^\[ship\] \([a-z]* [a-z]*\) .* speed \([0-9.]*\),.*/\1 \2/p' "$1"; }
diff - <(dry_trips "$LOG_DIR/fitted.log") <<END || fail "the speed doesn't follow the thrusters and the gas (<)"
travelling beacon 0.7500
travelling beacon 0.3750
travelling beacon 0.7500
travelling beacon 0.0000
parked at berth
travelling beacon 0.7500
arrived beacon 0.0000
docked beacon 0.0000
parked at beacon
parked at berth
END
diff <(dry_trips "$LOG_DIR/fitted.log") <(dry_trips "$D") || fail "the client's trip that ran dry isn't the host's (<)"
diff <(dry_trips "$LOG_DIR/fitted.log" | sed 1,3d) <(dry_trips "$LOG_DIR/dry-late.log") || fail "the late joiner's trip that ran dry isn't the host's (<)"
[ "$(grep -c "^\[ship\] towed to berth" "$LOG_DIR/fitted.log")" -eq 2 ] || fail "the ship wasn't towed twice"
[ "$(grep -c "^\[ship\] can't leave: the ship doesn't need a tow" "$D")" -eq 1 ] || fail "a ship that needs no tow wasn't refused one"
# Dry it stays where it is, and each tow fills the tank. The gas for 12 parsecs is 28.8.
for name in fitted dry dry-late; do
	awk '/^\[main\] engines [0-9]/ { gas = $3 }
		/^\[main\] trip travelling beacon .* speed 0\.0000/ { if (gas != "0.0/120") { print "stopped with " gas; bad = 1 }
			if (dry && $5 != dry) { print "went from " dry " to " $5; bad = 1 } dry = $5 }
		/^\[main\] trip parked at/ { if (gas != ($5 == "beacon" ? "9.6/120" : "120.0/120")) { print "at " $5 " with " gas; bad = 1 } }
		END { exit bad || !dry }' "$LOG_DIR/$name.log" || fail "$name doesn't have the gas right around a tow"
	console "$name" "To Beacon 12  Stopped: no gas [|] Gas 0  Hold lever for tow" "how to call a tow"
done
for name in fitted dry; do
	console "$name" "Job to Beacon 12  29 gas, 4 min [|] Gas 120, range 50.0 pc" "what the trip takes before leaving"
	console "$name" "To Beacon 12  .* left [|] Gas [0-9]+, range [0-9.]+ pc  Won't reach" "that the gas won't do"
done

# The rocks. Only that trip has any.
for name in host client late after; do
	! grep "^\[knock\]" "$LOG_DIR/$name.log" || fail "$name had a knock in a clear lane"
	awk '/^\[main\] console Rocks/ { bad = 1 } END { exit bad }' "$LOG_DIR/$name.log" || fail "$name was warned of rocks in a clear lane"
done
RH="$LOG_DIR/rocks-host.log"
hits() { sed -n 's/^\[knock\] \([0-9]* hit .*\) t=.*/\1/p' "$1"; }
[ "$(sed -n 's/^\[knock\] \([0-9]* [a-z]*\) .*/\1/p' "$RH" | tr '\n' ',')" = "1 in,1 hit,2 in,2 hit,3 in,3 hit," ] || fail "the rocks didn't warn and hit three times"
diff <(hits "$RH") <(hits "$LOG_DIR/rocks-client.log") || fail "the client's knocks aren't the host's (<)"
diff <(hits "$RH" | sed 1d) <(hits "$LOG_DIR/rocks-late.log") || fail "the late joiner's knocks aren't the host's (<)"
for name in rocks-client rocks-late; do
	awk '/^\[knock\] [0-9]+ (in|hit) / { t = $0; sub(/.*t=/, "", t); key = $2 $3
			if (NR == FNR) { at[key] = t; next }
			off = t - at[key]; if ($3 == "hit" && (off < -0.1 || off > 0.6)) { print key ": " off " s after the host"; bad = 1 } }
		END { exit bad }' "$RH" "$LOG_DIR/$name.log" || fail "$name's knocks hit at another time"
done
# The console counts down to each knock, on every peer, and says so nowhere else.
for name in rocks-host rocks-client rocks-late; do
	awk '
		{ t = $0; sub(/.*t=/, "", t); t += 0 }
		/^\[knock\] [0-9]+ hit/ { hit[++n] = t }
		/^\[main\] console/ { m++; when[m] = t; rocks[m] = /console Rocks in 0:[0-9][0-9]  Secure loose items/
			left[m] = 0; if (rocks[m]) { split($5, clock, ":"); left[m] = clock[2] } }
		END {
			for (i = 1; i <= m; i++) {
				next_hit = 0
				for (j = n; j >= 1; j--) if (hit[j] >= when[i]) next_hit = hit[j]
				to = next_hit ? next_hit - when[i] : 1000
				if (rocks[i]) { shown++; if (to - left[i] > 0.6 || to - left[i] < -1.6) { print "at " when[i] ": " left[i] " s, but it hit after " to; bad = 1 } }
				else if (to > 0.2 && to < 11) { if (name == "rocks-late" && i < 3) continue; print "at " when[i] ": no warning " to " s before a knock"; bad = 1 }
			}
			if (shown < 12) { print shown + 0 " warnings shown"; bad = 1 }
			exit bad
		}' name="$name" "$LOG_DIR/$name.log" || fail "$name's console doesn't count down to the knocks"
done
# Nor may the stall show in the countdown, from the first frame after it. The late joiner
# prints it at every step for 3 s, with the last answers to its pings. One of them must
# have waited, or this checks nothing.
awk '
	{ t = $0; sub(/.*t=/, "", t); t += 0 }
	/^\[bot\] countdown/ { n++; when[n] = t; left[n] = $3 + 0
		line = $0; sub(/.*\[/, "", line); sub(/\].*/, "", line); k = split(line, ms, ", ")
		for (i = 1; i <= k; i++) if (ms[i] > 1900) late = 1 }
	/^\[knock\] 3 hit/ { hit = t }
	END {
		for (i = 1; i <= n; i++) { off = hit - when[i] - left[i]; if (off < 0) off = -off
			if (off > most) most = off
			if (off > 0.6) { if (!bad) print "at " when[i] ": " left[i] " s, but it hit after " hit - when[i]; bad++ } }
		if (bad) print bad " of " n " are off, by up to " most " s"
		if (n < 60) print n + 0 " countdowns"
		if (!late) print "no answer waited out the stall"
		exit bad || n < 60 || !late
	}' "$LOG_DIR/rocks-late.log" || fail "a stall throws off rocks-late's countdown"
# With gravity off, every loose item moves in the first knock and not before. What's in a
# socket and the player holding on don't. The host logs all of them each second.
CLIMBER="$(sed -n 's/.*connected as peer \([0-9]*\).*/\1/p' "$LOG_DIR/rocks-client.log" | sed -n 1p)"
awk -v holder="$CLIMBER" '
	/^\[knock\] 1 in/ { on = 1 } /^\[knock\] 1 hit/ { hit = 1 } /^\[game\] gravity on/ { exit }
	on && /^\[main\] (item|grip|player)/ {
		if ($2 != "item" && $3 != holder) next
		if ($2 == "item" && !/\(.*(loose|secured)/) next
		key = $2 " " $3; loose[key] = $2 == "item" && /: loose/
		at = $0; sub(/^[^(]*\(/, "", at); sub(/\).*/, "", at); split(at, p, ", ")
		if (!(key in x)) { x[key] = p[1]; y[key] = p[2]; z[key] = p[3] }
		d = sqrt((p[1] - x[key]) ^ 2 + (p[2] - y[key]) ^ 2 + (p[3] - z[key]) ^ 2)
		if (d > 0.05 && !(hit && loose[key])) { print key " moved " d " m"; bad = 1 }
		if (hit && d > most[key]) most[key] = d
		seen[key] = 1 }
	END {
		for (key in seen) if (loose[key]) { items++; if (most[key] < 0.3) { print key " moved only " most[key] + 0 " m"; bad = 1 } } else still++
		if (items < 6 || still < 7 || !(("grip " holder) in seen)) { print items + 0 " loose, " still + 0 " held fast"; bad = 1 }
		exit bad }' "$RH" || fail "the first knock moved the wrong things"
# After arriving, everything is in the same places. A tank can roll for a long time, and
# each peer logs at its own moments, so each place a peer logs is compared with where the
# host had the item at that time, on the line between its two samples around it. That line
# is wrong where an item hits something, so a sample that's off is left out if the host's
# line bends by more than 5 cm there. Every item must have one that matches.
for name in rocks-client rocks-late; do
	awk '
		{ t = $0; sub(/.*t=/, "", t); t += 0 }
		/^\[ship\] arrived/ && NR != FNR { arrived = 1 }
		!/^\[main\] item .* t=/ { next }
		{ at = $0; sub(/^[^(]*\(/, "", at); sub(/\).*/, "", at); split(at, p, ", "); key = $3 }
		NR == FNR { i = ++n[key]; ht[key, i] = t; for (a = 1; a <= 3; a++) h[key, i, a] = p[a]; next }
		!arrived { next }
		!(key in n) { print key " is not on the host"; bad = 1; next }
		{
			for (i = 2; i < n[key]; i++) if (ht[key, i] <= t && t < ht[key, i + 1]) {
				span = ht[key, i + 1] - ht[key, i]; before = ht[key, i] - ht[key, i - 1]
				d = bend = 0
				for (a = 1; a <= 3; a++) {
					step = h[key, i + 1, a] - h[key, i, a]
					d += (h[key, i, a] + step * (t - ht[key, i]) / span - p[a]) ^ 2
					bend += (step - (h[key, i, a] - h[key, i - 1, a]) * span / before) ^ 2
				}
				if (sqrt(d) <= 0.05) matched[key]++
				else if (sqrt(bend) <= 0.05) { printf "%s at %.3f: %.3f m apart\n", key, t, sqrt(d); bad = 1 }
			}
		}
		END {
			for (key in n) { items++; if (!matched[key]) { print key " was never where the host has it"; bad = 1 } }
			exit bad || items < 12
		}' "$RH" "$LOG_DIR/$name.log" || fail "$name has things in other places than the host"
done

echo "PASS: a trip matches on every peer:"
echo "      left by holding the lever, refused 6 ways and told why; 20 minutes at 50x took $TOOK s and a stop"
echo "      the docket stayed locked until docking; the recycler failed and was repaired on the way; nothing loose moved"
echo "      the stars in every window moved with the ship and stopped with it"
echo "      it refuelled at Lantern Stop on the way; afterwards every peer measured from Morrow Yard, and the next trip left from there"
echo "      two late joiners found it stopped partway and arrived; every trip reset with the session; the speed and the gas follow the thrusters"
echo "      out of gas the ship stopped, and the lever called a tow to fuel; so it did from a place with no way on"
echo "      three knocks in a rocky lane, each after a warning on every console, threw the loose items and nothing else; clear lanes had none"
rm -rf "$LOG_DIR"
