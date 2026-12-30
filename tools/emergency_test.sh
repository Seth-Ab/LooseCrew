#!/usr/bin/env bash
# Headless M2 check: one oxygen recycler emergency aboard the Jerry-Rig, with
# a host and two bot clients. Air durations run at 0.1x (--air-scale=0.1), so
# the cabin air lasts 12 s after the failure and an air tank 9 s.
#
#   host (--bot-bridge)    stays on the bridge, fails the recycler 4 s in
#                          (--fail-recycler=4) and quits after 30 s.
#   repair (--bot-repair)  joins at 1 s, puts on the bridge air tank, takes
#                          the spent cartridge out of the recycler, fetches
#                          the spare from the utility room, holds it until the
#                          cabin air is gone and its tank is in use, then fits
#                          it. Then it puts on a spare tank (which drops the
#                          one it wore) and takes that one off again.
#   late (--bot-late)      joins at 10 s, while the recycler is down, and
#                          waits in the engine room. It puts on the tank there
#                          and takes it off again, so it has none on its back
#                          when the cabin air is gone.
#
# Checks: the failure, alarm, air drain and console text replicate to the
# clients and match the host. The late joiner sees the failed recycler, the alarm, the host's
# air level and every item's state. The worn tank drains once the cabin air
# is gone. Fitting the spare repairs the recycler on every peer and the air
# recovers. The late joiner (no tank) blacks out and wakes on the bridge;
# the bot with the tank never does. A worn tank isn't drawn on its wearer's own
# screen, is on everyone else's, and is drawn again once it's off the back (into
# the hand, dropped for another tank, dropped from the hand in a blackout). When the host quits, both clients clean
# up. Pass --world=jerry_rig_v2 to run aboard the new ship (default jerry_rig)
# and --latency=MS to run it with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24620}"
LOG_DIR="$(mktemp -d)"
# Seconds after the host starts. See the "bridge", "repair" and "late" bot
# steps in scripts/player/player.gd.
JOIN_REPAIR_AT=1
JOIN_LATE_AT=10
WATCHDOG_S=60
AIR_TOLERANCE=3.0   # percentage points

WORLD=jerry_rig
EXTRA_ARGS=()
for arg in "$@"; do
	case "$arg" in
		--world=*) WORLD="${arg#*=}" ;;
		*) EXTRA_ARGS+=("$arg") ;;
	esac
done
[ -f "scenes/ship/${WORLD}.tscn" ] || { echo "FAIL: unknown world '$WORLD'"; exit 2; }
SHIP_NAME="the Jerry-Rig"
WAKE_PLACE="on the bridge"
TANK_NAMES=(AirTank1 AirTank2 AirTank3 AirTank4)
if [ "$WORLD" = "jerry_rig_v2" ]; then
	SHIP_NAME="the Jerry-Rig v2"
	WAKE_PLACE="in the mess"
	TANK_NAMES=(AirTank1 AirTank2 AirTank3 AirTank4 AirTank5 AirTank6)
fi

run() {  # run NAME ARGS...: start one headless instance logging to NAME.log
	local name="$1"; shift
	"$GODOT" --headless --path . -- --port="$PORT" --world="$WORLD" --log-players "$@" \
		${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} >"$LOG_DIR/$name.log" 2>&1 &
	PIDS+=($!)
}
PIDS=()
START=$(date +%s)
run host --host --bot-bridge --fail-recycler=4 --air-scale=0.1
sleep "$JOIN_REPAIR_AT"
run repair --join=127.0.0.1 --bot-repair --quit-on-end
sleep "$((JOIN_LATE_AT - JOIN_REPAIR_AT))"
run late --join=127.0.0.1 --bot-late --quit-on-end

( sleep "$WATCHDOG_S"; touch "$LOG_DIR/watchdog"; kill "${PIDS[@]}" 2>/dev/null ) &
WATCHDOG_PID=$!
for pid in "${PIDS[@]}"; do wait "$pid" || true; done
kill "$WATCHDOG_PID" 2>/dev/null || true
wait "$WATCHDOG_PID" 2>/dev/null || true

fail() { echo "FAIL: $1 (logs in $LOG_DIR)"; exit 1; }
[ ! -e "$LOG_DIR/watchdog" ] || fail "an instance was still running after ${WATCHDOG_S} s"
H="$LOG_DIR/host.log"
R="$LOG_DIR/repair.log"
L="$LOG_DIR/late.log"
for name in repair late; do
	grep -q "connected as peer" "$LOG_DIR/$name.log" || fail "$name client never connected"
done
# after LINE FILE TEXT: does TEXT appear on or after line LINE of FILE? (Not
# `tail | grep -q`: with pipefail, grep quitting early can fail the pipe.)
after() {
	awk -v n="$1" -v text="$3" 'NR >= n && index($0, text) { found = 1 } END { exit !found }' "$2"
}
peer_id() {  # peer_id LOG: the peer id a client connected as
	sed -n 's/.*connected as peer \([0-9]*\).*/\1/p' "$1" | sed -n 1p
}
REPAIR_ID="$(peer_id "$R")"
LATE_ID="$(peer_id "$L")"
REPAIR_NAME="crew $((REPAIR_ID % 1000))"

# Air samples as "t cabin rate alarm", from lines like
#   [main] air cabin 42.1% rate -8.33%/s alarm on, Oxygen recycler ... t=1764000000.123
air() {
	sed -n 's/.*\[main\] air cabin \([0-9.]*\)% rate \([-+0-9.]*\)%\/s alarm \([a-z]*\).* t=\([0-9.]*\)$/\4 \1 \2 \3/p' "$1"
}
# Item samples for one item as "t state...", from lines like
#   [main] item AirTank1 at (x, y, z) (Air tank: worn by crew 12, air 63%) t=...
item() {  # item LOG NAME
	sed -n "s/.*\[main\] item $2 at ([^)]*) ([^:]*: \(.*\)) t=\([0-9.]*\)$/\2 \1/p" "$1"
}
# How long the news of the failure can take to reach a client: the simulated
# delay, its jitter (DEFAULT_SIMULATED_JITTER_MS in network_manager.gd) and 50 ms
# for the few frames in which both ends send, receive and sample.
LATENCY_MS=0
for arg in "$@"; do
	case "$arg" in --latency=*) LATENCY_MS="${arg#*=}" ;; esac
done
NEWS_DELAY_S="$(awk -v ms="$LATENCY_MS" 'BEGIN { print (ms + (ms > 0 ? 30 : 0) + 50) / 1000 }')"
# compare_air HOST_AIR CLIENT_AIR: for every client sample taken while the
# host's air was running down (both neighbouring host samples alarmed and
# above 0), print the largest gap to the host's interpolated level. Exit 1 if
# it's above AIR_TOLERANCE, there are fewer than 3 such samples, or the client
# shows no alarm in one of them. --fail-recycler fires in step with the
# once-a-second samples, so the host's first alarmed one can come before the
# client can know. So one client sample may still be without the alarm, only
# within NEWS_DELAY_S of that host sample, and only if the client's next one has it.
compare_air() {
	awk -v tol="$AIR_TOLERANCE" -v news="$NEWS_DELAY_S" '
		NR == FNR { t[NR] = $1; c[NR] = $2; a[NR] = $4; n = NR; if ($4 == "on" && !first) first = NR; next }
		{ m++; ct[m] = $1; cc[m] = $2; ca[m] = $4 }
		END {
			for (k = 1; k <= m; k++) {
				for (i = 1; i < n; i++) if (t[i] <= ct[k] && ct[k] <= t[i + 1]) break
				if (i >= n || a[i] != "on" || a[i + 1] != "on" || c[i + 1] <= 0 || c[i] >= 100) continue
				if (ca[k] != "on") {
					if (!skipped && i == first && ct[k] - t[i] <= news && ca[k + 1] == "on") { skipped = 1; continue }
					printf "client shows alarm %s at t=%s while the host has it on", ca[k], ct[k]
					exit 1
				}
				h = c[i] + (c[i + 1] - c[i]) * (ct[k] - t[i]) / (t[i + 1] - t[i])
				d = h - cc[k]; if (d < 0) d = -d
				if (d > worst) worst = d
				count++
			}
			if (count < 3) { printf "only %d comparable samples", count; exit 1 }
			printf "%d samples, worst %.1f points", count, worst
			exit (worst <= tol ? 0 : 1)
		}' <(echo "$1") <(echo "$2")
}

HOST_AIR="$(air "$H")"
REPAIR_AIR="$(air "$R")"
LATE_AIR="$(air "$L")"
REPORT=()

# 1. Failure, alarm and drain on the host and the client.
grep -q "\[recycler\] failed: cartridge spent" "$H" || fail "host never failed the recycler"
grep -q "\[item\] Cartridge1 -> spent" "$R" || fail "repair client never saw the fitted cartridge spent"
grep -q "\[recycler\] failed: cartridge spent" "$R" || fail "repair client never saw the recycler fail"
grep -q "alarm on, Oxygen recycler failed in Engine room" "$R" || fail "repair client never saw the alarm name the engine room"
gap="$(compare_air "$HOST_AIR" "$REPAIR_AIR")" || fail "repair client's cabin air doesn't match the host's: $gap"
REPORT+=("failure, alarm (Engine room) and air drain replicated to the client: $gap from the host")
# The bridge console, as the client renders it: alarm, compartment, time left.
console="$(grep "\[main\] console .*ALARM | Oxygen recycler failed | Engine room .*:[0-9][0-9] left" "$R" | sed -n 1p)"
[ -n "$console" ] || fail "repair client's bridge console never showed the alarm, the engine room and the time left"
console="$(sed 's/.*\[main\] console \(.*\) t=.*/\1/' <<<"$console")"
REPORT+=("client's bridge console: $console")
# Both clients' consoles show the host's text. The air level and the clock keep
# moving, so they're compared as numbers above and masked here.
console_texts() {  # console_texts LOG: the console text of every sample
	sed -n 's/.*\[main\] console \(.*\) t=.*/\1/p' "$1"
}
console_views() {  # console_views < TEXTS: each different console text, in order
	sed 's/[0-9]*%/N%/; s/[0-9]*:[0-9][0-9] left/N left/' | uniq
}
# The failure and the air's new rate reach a client as two RPCs, about a frame
# apart. In between, its console shows the alarm with the air still at 100% and
# no time left. --fail-recycler fires in step with the once-a-second samples, so
# one often lands there on the client and not on the host. skip_failure_gap
# drops that one sample, only if the sample before it is all normal with the air
# at 100% and the one after it is the same alarm with the time left. A normal
# console may have more lines (the gas, say) between its status and the air: they
# don't matter here. Anything else is still compared.
skip_failure_gap() {  # skip_failure_gap < TEXTS
	awk '
		{ text[NR] = $0 }
		END {
			normal = "^Ship status [|] All systems normal [|] (.* [|] )?Cabin air 100%$"
			alarm = "ALARM | Oxygen recycler failed | Engine room | Cartridge spent | Cabin air "
			for (i = 1; i <= NR; i++) {
				if (!skipped && text[i] == alarm "100%" && text[i - 1] ~ normal \
						&& index(text[i + 1], alarm) == 1 && text[i + 1] ~ /[0-9]%  [0-9]+:[0-9][0-9] left$/) {
					skipped = 1
					continue
				}
				print text[i]
			}
		}'
}
HOST_VIEWS="$(console_texts "$H" | console_views)"
for log in "$R" "$L"; do
	name="$(basename "$log" .log)"
	views="$(console_texts "$log" | skip_failure_gap | console_views)"
	grep "ALARM | Oxygen recycler failed | Engine room" <<<"$views" >/dev/null \
		|| fail "$name client's console never showed the alarm"
	while IFS= read -r view; do
		grep -xF "$view" <<<"$HOST_VIEWS" >/dev/null || fail "$name client's console showed '$view', which the host's never did"
	done <<<"$views"
done
REPORT+=("both clients' consoles, the late joiner's included, show the same texts as the host's")

# 2. The worn tank drains once the cabin air is gone.
grep -q "\[item\] AirTank1 -> worn by $REPAIR_ID" "$H" || fail "host never put AirTank1 on the repair bot"
grep -q "\[air\] cabin air ran out" "$H" || fail "the cabin air never ran out on the host"
grep -q "breath $REPAIR_ID: tank" "$R" || fail "repair client never breathed from its tank"
low_host="$(item "$H" AirTank1 | sed -n "s/.*worn by $REPAIR_NAME, air \([0-9]*\)%.*/\1/p" | sort -n | sed -n 1p)"
low_repair="$(item "$R" AirTank1 | sed -n "s/.*worn by $REPAIR_NAME, air \([0-9]*\)%.*/\1/p" | sort -n | sed -n 1p)"
[ -n "$low_host" ] && [ "$low_host" -lt 100 ] || fail "host never drained the worn tank (lowest ${low_host:-none}%)"
[ -n "$low_repair" ] && [ "$low_repair" -lt 100 ] || fail "repair client never saw its worn tank drain (lowest ${low_repair:-none}%)"
[ "$low_host" -gt 0 ] || fail "the worn tank ran empty before the repair"
REPORT+=("worn tank drained after the cabin air ran out: lowest ${low_host}% on host, ${low_repair}% on client")

# 3. The repair: spent cartridge out, spare in, recycler working, air back.
grep -q "\[item\] Cartridge1 -> held by $REPAIR_ID" "$H" || fail "host never gave the spent cartridge to the repair bot"
grep -q "\[item\] Cartridge2 -> held by $REPAIR_ID" "$H" || fail "host never gave the spare cartridge to the repair bot"
FIT_LINE="$(grep -n "\[item\] Cartridge2 -> secured in RecyclerSocket" "$H" | sed -n 1p | cut -d: -f1)"
[ -n "$FIT_LINE" ] || fail "host never secured the spare in the recycler"
after "$FIT_LINE" "$H" "[recycler] working" || fail "host didn't repair the recycler when the spare went in"
after "$FIT_LINE" "$H" "[air] cabin air full" || fail "host's cabin air didn't recover to full after the repair"
for log in "$R" "$L"; do
	FAILED_LINE="$(grep -n "\[recycler\] failed" "$log" | sed -n 1p | cut -d: -f1)"
	after "${FAILED_LINE:-1}" "$log" "[recycler] working" \
		|| fail "$(basename "$log" .log) client never saw the recycler repaired"
done
recovered() {  # recovered AIR_SAMPLES: lowest cabin level, then the last one
	awk 'BEGIN { low = 101 } $2 < low { low = $2 } { last = $2 } END { print low, last }' <<<"$1"
}
read -r h_low h_last <<<"$(recovered "$HOST_AIR")"
read -r r_low r_last <<<"$(recovered "$REPAIR_AIR")"
awk -v l="$h_low" -v e="$h_last" 'BEGIN { exit !(l == 0 && e == 100) }' \
	|| fail "host's cabin air went ${h_low}% -> ${h_last}%, expected 0% -> 100%"
awk -v l="$r_low" -v e="$r_last" 'BEGIN { exit !(l <= 5 && e == 100) }' \
	|| fail "repair client's cabin air went ${r_low}% -> ${r_last}%, expected ~0% -> 100%"
[ "$(tail -1 <<<"$REPAIR_AIR" | cut -d' ' -f4)" = "off" ] || fail "repair client still shows the alarm at the end"
# The ship dims for the alarm and comes back, on every peer.
for log in "$H" "$R" "$L"; do
	views="$(sed -n 's/^\[lighting\] //p' "$log" | tr '\n' '|')"
	[ "$views" = "dimmed for an alarm|back to normal|" ] \
		|| fail "$(basename "$log" .log)'s ship lights went '$views', expected dimmed, then back to normal"
done
REPORT+=("ship lights dimmed for the alarm and came back after the repair on all three peers")
REPORT+=("spare fitted: recycler working on all three peers, cabin air ${h_low}% -> ${h_last}% on host, ${r_low}% -> ${r_last}% on client")

# 3b. Swapping tanks: wearing a second tank drops the first, and taking it off
# puts it in the hand. The client must see the same.
SWAP_LINE="$(grep -n "\[item\] AirTank2 -> worn by $REPAIR_ID" "$H" | sed -n 1p | cut -d: -f1)"
[ -n "$SWAP_LINE" ] || fail "host never put AirTank2 on the repair bot"
DROP_LINE="$(grep -n "\[item\] AirTank1 -> loose" "$H" | sed -n 1p | cut -d: -f1)"
[ -n "$DROP_LINE" ] && [ "$DROP_LINE" -lt "$SWAP_LINE" ] \
	|| fail "host didn't drop AirTank1 when the repair bot put on AirTank2"
after "$SWAP_LINE" "$H" "[item] AirTank2 -> held by $REPAIR_ID" || fail "host never let the repair bot take AirTank2 off"
last_view() {  # last_view LOG ITEM: the item's state in the last sample
	item "$1" "$2" | tail -1 | cut -d' ' -f2- | sed 's/, air [0-9]*%//'
}
for log in "$H" "$R" "$L"; do
	[ "$(last_view "$log" AirTank1)" = "loose" ] \
		|| fail "$(basename "$log" .log) ends with AirTank1 '$(last_view "$log" AirTank1)', expected loose"
	[ "$(last_view "$log" AirTank2)" = "held by $REPAIR_NAME" ] \
		|| fail "$(basename "$log" .log) ends with AirTank2 '$(last_view "$log" AirTank2)', expected held by $REPAIR_NAME"
done
REPORT+=("tank swap: wearing AirTank2 dropped AirTank1, taking it off put it in hand, on all three peers")

# 3c. A worn tank is drawn on every screen but its wearer's own, and on that one
# again once it's off the back. Samples come from lines like
#   [main] drawn AirTank1 no (Air tank: worn by crew 12, air 63%) t=...
drawn() {  # drawn LOG ITEM STATE: "yes" or "no", once each, over its samples in STATE
	awk -v item="$2" -v state=": $3," '$1 == "[main]" && $2 == "drawn" && $3 == item && index($0, state) { print $4 }' "$1" \
		| sort -u | tr '\n' ' '
}
expect_drawn() {  # expect_drawn LOG ITEM STATE yes|no
	local got
	got="$(drawn "$1" "$2" "$3")"
	[ "$got" = "$4 " ] || fail "$(basename "$1" .log) drew $2 while $3: '${got}', expected '$4' in every sample"
}
LATE_NAME="crew $((LATE_ID % 1000))"
for worn in "AirTank1 $REPAIR_NAME" "AirTank2 $REPAIR_NAME" "AirTank4 $LATE_NAME"; do
	name="${worn%% *}"
	wearer="${worn#* }"
	for log in "$H" "$R" "$L"; do
		own=yes
		if { [ "$log" = "$R" ] && [ "$wearer" = "$REPAIR_NAME" ]; } \
				|| { [ "$log" = "$L" ] && [ "$wearer" = "$LATE_NAME" ]; }; then
			own=no
		fi
		expect_drawn "$log" "$name" "worn by $wearer" "$own"
		# Aboard the v2 this one starts in its place in the workshop, and is never loose.
		rest=loose
		[ "$name" = AirTank2 ] && grep -q "\[item\] AirTank2 -> secured in WorkshopAirTank2" "$H" && rest="secured in WorkshopAirTank2"
		expect_drawn "$log" "$name" "$rest" yes
	done
done
expect_drawn "$R" AirTank2 "held by $REPAIR_NAME" yes  # taken into the hand
expect_drawn "$L" AirTank4 "held by $LATE_NAME" yes
[ "$(last_view "$L" AirTank1)" = "loose" ] && [ "$(last_view "$L" AirTank4)" = "loose" ] \
	|| fail "late joiner doesn't end with AirTank1 (swapped) and AirTank4 (blackout) loose"
BLACKOUT_LINE="$(grep -n "\[air\] blackout $LATE_ID" "$H" | sed -n 1p | cut -d: -f1)"
DROPPED_LINE="$(grep -n "\[item\] AirTank4 -> loose" "$H" | tail -1 | cut -d: -f1)"
[ -n "$BLACKOUT_LINE" ] && [ -n "$DROPPED_LINE" ] && [ "$DROPPED_LINE" -lt "$BLACKOUT_LINE" ] \
	&& [ "$((BLACKOUT_LINE - DROPPED_LINE))" -le 2 ] || fail "the late joiner's blackout didn't drop AirTank4 from its hand"
REPORT+=("worn tanks drawn for everyone but their wearer, and for the wearer again in hand, swapped and dropped in a blackout")

# 4. The late joiner's first view: failed recycler, alarm, air level, items.
first_recycler="$(grep "\[recycler\]" "$L" | sed -n 1p)"
grep -q "failed" <<<"$first_recycler" || fail "late joiner first saw the recycler as '$first_recycler'"
first_air="$(sed -n 1p <<<"$LATE_AIR")"
[ "$(cut -d' ' -f4 <<<"$first_air")" = "on" ] || fail "late joiner's first air sample has no alarm: $first_air"
gap="$(compare_air "$HOST_AIR" "$LATE_AIR")" || fail "late joiner's cabin air doesn't match the host's: $gap"
first_t="$(cut -d' ' -f1 <<<"$first_air")"
# Each item's first state on the late joiner must be what the host had at the
# nearest host sample before or after it.
items_seen=()
for name in "${TANK_NAMES[@]}" Cartridge1 Cartridge2; do
	mine="$(item "$L" "$name" | sed -n 1p)"
	[ -n "$mine" ] || fail "late joiner never saw $name"
	t="$(cut -d' ' -f1 <<<"$mine")"
	state="$(cut -d' ' -f2- <<<"$mine")"
	# Air levels change continuously; compare states without them.
	strip() { sed 's/, air [0-9]*%//'; }
	host_states="$(item "$H" "$name" | awk -v t="$t" '
		$1 <= t { before = $0 } $1 > t && after == "" { after = $0 }
		END { print before; print after }' | cut -d' ' -f2- | strip)"
	grep -qxF "$(strip <<<"$state")" <<<"$host_states" \
		|| fail "late joiner first saw $name as '$state'; host had: $(tr '\n' '|' <<<"$host_states")"
	items_seen+=("$name $state")
done
grep -q "spent$" <<<"$(item "$L" Cartridge1 | sed -n 1p)" || fail "late joiner didn't see Cartridge1 as spent"
grep -q "worn by $REPAIR_NAME" <<<"$(item "$L" AirTank1 | sed -n 1p)" || fail "late joiner didn't see AirTank1 worn by $REPAIR_NAME"
REPORT+=("late joiner: recycler '${first_recycler#\[recycler\] }', alarm on, cabin air $gap from the host")
REPORT+=("late joiner's items match the host: $(printf '%s; ' "${items_seen[@]}")")

# 5. Running out of air: the late joiner blacks out and wakes at a spawn point.
grep -q "\[air\] blackout $LATE_ID" "$H" || fail "host never blacked out the late joiner (no tank)"
grep -q "\[air\] blackout $LATE_ID" "$L" || fail "late joiner never got its blackout"
wake="$(sed -n "s/.*\[player\] $LATE_ID woke up at (\([^)]*\)).*/\1/p" "$L" | sed -n 1p | tr -d ',')"
[ -n "$wake" ] || fail "late joiner never woke up after its blackout"
# The World/SpawnPoints markers from the ship's scene.
SPAWN_POINTS="$(awk '/^\[node name="Spawn[0-9]+" / { want = 1; next } want && /^position = Vector3\(/ { gsub(/^position = Vector3\(|\)|,/, ""); printf "%s ", $0; want = 0 }' "scenes/ship/${WORLD}.tscn")"
[ -n "$SPAWN_POINTS" ] || fail "no SpawnPoints found in scenes/ship/${WORLD}.tscn"
awk -v p="$wake" -v s="$SPAWN_POINTS" 'BEGIN {
	split(p, a, " "); n = split(s, b, " ")
	for (i = 1; i <= n; i += 3)
		if ((a[1]-b[i])^2 + (a[2]-b[i+1])^2 + (a[3]-b[i+2])^2 <= 0.05^2) exit 0
	exit 1 }' || fail "late joiner woke at ($wake), not at a spawn point $WAKE_PLACE"
# The host saw the late joiner's player at that spawn point's floor after that.
last_late="$(grep "player $LATE_ID at" "$H" | tail -1)"
last_pos="$(sed -n 's/.* at (\([^)]*\)).*/\1/p' <<<"$last_late" | tr -d ',')"
awk -v p="$last_pos" -v s="$SPAWN_POINTS" 'BEGIN {
	split(p, a, " "); n = split(s, b, " ")
	for (i = 1; i <= n; i += 3)
		if ((a[1]-b[i])^2 + (a[3]-b[i+2])^2 <= 0.15^2 && (a[2]-(b[i+1]-0.1))^2 <= 0.15^2) exit 0
	exit 1 }' || fail "host's last view of the late joiner isn't $WAKE_PLACE: $last_late"
if grep -q "\[air\] blackout $REPAIR_ID" "$H"; then
	fail "the repair bot blacked out although it wore a tank"
fi
REPORT+=("late joiner (no tank) blacked out $(grep -c "\[air\] blackout $LATE_ID" "$H")x and woke $WAKE_PLACE at ($wake); the tank wearer never did")

# 6. The host quits; the clients go back to the menu with nothing left over.
for log in "$R" "$L"; do
	grep -q "session ended: The host ended the session." "$log" || fail "$(basename "$log" .log) client's session didn't end when the host quit"
	grep -q "after session end: 0 players, 0 items, menu shown" "$log" \
		|| fail "$(basename "$log" .log) client didn't clean up: $(grep "after session end" "$log" || echo "no cleanup line")"
done
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR"/*.log; then
	fail "errors in logs"
fi

echo "PASS: recycler emergency on $SHIP_NAME (repair client $REPAIR_ID, late joiner $LATE_ID):"
for line in "${REPORT[@]}"; do echo "      $line"; done
echo "      host quit; both clients back at the menu with 0 players and 0 items ($(( $(date +%s) - START )) s)."
rm -rf "$LOG_DIR"
