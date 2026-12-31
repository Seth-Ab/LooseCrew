#!/usr/bin/env bash
# Test of tools/run_tests.sh and its list, tools/run_tests.conf. It doesn't need Godot or
# the network.
#
# The list: at least one file of each row picks what it should, several at once pick all
# of theirs, an unknown file picks everything and docs nothing. Every tools/*_test.sh is
# in it, with the ports and the --latency its script uses, and no two runs share a port.
# Every pattern still matches a file, every script picks rooms, and every script or scene
# that a suite's own test script names picks that suite.
#
# The runner, in throwaway repositories with stand-in suites: what git says has changed,
# the exit codes, a suite that only passes on its rerun, how many run at once, a port
# that's in use, a second runner at the same time, and nothing left running after a pass
# or an interruption.
#
# And tools/movement_test.sh with a stand-in Godot: it runs all six parts, or those named,
# each on its own port, and fails when one of them does.
set -euo pipefail
cd "$(dirname "$0")/.."
REPO="$PWD"
TMP="$(mktemp -d)"
RUNNER=""  # One to interrupt. It stops what it started, so ask it to when this ends early.
trap '[ -z "$RUNNER" ] || kill -TERM "$RUNNER" 2>/dev/null || true; rm -rf "$TMP"' EXIT
export TMPDIR="$TMP"  # The runner's claims on ports go there too.
unset PORT GODOT
# Only the throwaway repositories, and none of the user's git settings. A git hook that
# runs this test would set GIT_DIR.
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$TMP/gitconfig"
ALL_FILES="$(git ls-files --cached --others --exclude-standard)"
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR
git config --file "$GIT_CONFIG_GLOBAL" user.name Test
git config --file "$GIT_CONFIG_GLOBAL" user.email test@example.invalid

FAILED=0
fail() { echo "FAIL: $1"; FAILED=1; }
same() {  # same WHAT GOT WANTED
	[ "$2" = "$3" ] || fail "$1: got '$2', not '$3'"
}
has() {  # has WHAT FILE PATTERN
	grep -qE -- "$3" "$2" || { fail "$1 (no '$3')"; sed 's/^/    /' "$2"; }
}

# --- The list -----------------------------------------------------------------------
# picked: the suites in a --list, sorted, with a suite's parts as in movement:fitted
picked() {
	sed -n 's/^run \(.*[^ ]\)  *ports .*/\1/p' | grep -v -- --latency \
		| awk '{ line = $1; for (i = 2; i <= NF; i++) line = line (i == 2 ? ":" : ",") $i; print line }' | sort | paste -sd' ' -
}
picks() {  # picks FILE...: what those pick, from the real list
	local file args=()
	for file in "$@"; do args+=("--changed=$file"); done
	tools/run_tests.sh --list "${args[@]}" | picked
}
SHIP=movement:jerry_rig,fitted,upgrades
EVERYTHING="$(tools/run_tests.sh --all --list | picked)"

same "docs" "$(picks docs/PLAN.md README.md CLAUDE.md .github/pull_request_template.md .claude/skills/do-ticket/SKILL.md)" ""
same "the hull" "$(picks scripts/ship/jerry_rig_hull.gd)" "cosmetics $SHIP rooms smoke"
same "the hull's lettering" "$(picks assets/fonts/saira_stencil_one/SairaStencilOne-Regular.ttf.import)" "cosmetics rooms worn"
same "the bridge window" "$(picks scripts/ship/wheelhouse.gd)" "cosmetics $SHIP rooms smoke travel"
same "a room" "$(picks scripts/ship/artillery_room.gd)" "cosmetics $SHIP rooms smoke"
same "the kit" "$(picks scripts/ship/ship_kit.gd)" "controls cosmetics doors items look movement rooms smoke upgrades v2 worn"
same "the new ship's kit" "$(picks scripts/ship/worn_kit.gd assets/worn/worn_paint.png)" "doors item_looks items movement:v2,v2_routes rooms v2 worn"
same "a room item" "$(picks assets/cosmetics/pilot_mug.tres)" "cosmetics rooms"
same "a contract" "$(picks assets/contracts/soup.tres)" "chart contract cosmetics first_contract payout rooms save shop travel v2_job"
same "the shop" "$(picks scripts/systems/shop.gd)" "contract first_contract payout rooms save shop travel v2_job"
same "the star chart" "$(picks scripts/ship/star_chart.gd)" "chart contract doors first_contract lift movement:v2,v2_routes payout rooms save shop travel v2 v2_job"
same "the console's screen" "$(picks scripts/ship/console_screen.gd)" "chart contract emergency emergency_v2 rooms travel v2_job"
same "the chart's projection" "$(picks scripts/ship/chart_projection.gdshader)" "chart contract emergency emergency_v2 rooms travel v2_job"
same "the engines" "$(picks scripts/ship/engine_view.gd)" "cosmetics doors emergency emergency_v2 engine engine_v2 movement:v2,v2_routes,${SHIP#movement:} rooms save shop travel upgrades v2 v2_job"
same "the stabilizer" "$(picks scenes/ship/gravity_stabilizer.tscn)" "emergency emergency_v2 gravity $SHIP rooms save travel upgrades"
same "the air" "$(picks scripts/ship/life_support.gd)" "chart contract controls emergency emergency_v2 extinguisher fill first_contract grab movement payout rinse rinse_v2 rooms save travel turret v2_job voice"
same "a hand control" "$(picks scripts/ship/turn_key.gd)" "chart controls first_contract rinse rinse_v2 rooms"
same "the rinse pump's hose" "$(picks scripts/ship/rinse_hose.gd)" "contract doors emergency emergency_v2 first_contract movement:v2,v2_routes,${SHIP#movement:} rinse rinse_v2 rooms save travel v2 v2_job"
same "the settings menu" "$(picks scripts/ui/settings_menu.gd)" "rooms settings"
same "a crew body" "$(picks scripts/player/crew_body.gd)" "cosmetics emergency emergency_v2 grab items look mantle push rooms settings smoke turret voice"
same "the looks, which bots talk through" "$(picks scripts/player/crew_look.gd)" "chart contract controls cosmetics emergency emergency_v2 first_contract gaps grab items look mantle payout push rinse rinse_v2 rooms save session settings shop six smoke travel turret v2_job"
same "grabbing" "$(picks scripts/player/crew_grab.gd | tr ' ' '\n' | grep -E '^(movement|mantle|grab|smoke|controls)$' | paste -sd' ' -)" "controls grab mantle movement smoke"
same "a suite's own script" "$(picks tools/travel_test.sh)" "travel"
same "a suite's own .gd and what's beside it" "$(picks tools/look_test.gd.uid)" "look"
for file in project.godot scripts/main.gd scripts/network/crew_id.gd scripts/systems/item.gd scripts/systems/item_socket.gd \
	scripts/systems/game_state.gd scenes/ship/jerry_rig.tscn scripts/player/player.gd scripts/player/player.gd.uid \
	scripts/ship/something_new.gd something_new.txt tools/new_test.sh; do
	same "$file" "$(picks "$file")" "$EVERYTHING"
done
same "the Jerry-Rig v2's rails" "$(picks scripts/ship/v2/v2_rails.gd)" "chart contract doors emergency_v2 engine_v2 first_contract grab gravity lift look movement:v2,v2_routes payout push rooms save shop six travel upgrades v2 v2_job voice"
same "a room of the Jerry-Rig v2" "$(picks scenes/ship/v2/hold.tscn)" "chart contract doors emergency_v2 engine_v2 first_contract grab gravity lift look movement:v2,v2_routes payout push rooms save shop six travel upgrades v2 v2_job voice"
same "the Jerry-Rig v2's measurements" "$(picks assets/ship/jerry_rig_v2.json)" "chart contract doors emergency_v2 engine_v2 first_contract grab gravity lift look movement:v2,v2_routes payout push rooms save shop six travel upgrades v2 v2_job voice"
same "several rows, and docs" "$(picks docs/PLAN.md assets/cosmetics/pilot_mug.tres scripts/ship/turn_key.gd)" "chart controls cosmetics first_contract rinse rinse_v2 rooms"
same "parts of movement from two rows" "$(picks scripts/ship/artillery_room.gd scripts/ship/control_panel.gd)" "controls cosmetics $SHIP,test_room rooms smoke"
same "all of movement after some" "$(picks scripts/ship/artillery_room.gd scripts/ship/grip_rail.gd | tr ' ' '\n' | grep movement)" "movement"

# Every suite there is, with its ports and --latency.
same "the suites in the list" "$(tr ' ' '\n' <<<"$EVERYTHING")" \
	"$(for file in tools/*_test.sh; do basename "$file" _test.sh; done | sort)"
while read -r _ name ports latency; do
	[ -f "tools/${name}_test.sh" ] || continue
	for offset in $(grep -oE 'PORT \+ [0-9]+' "tools/${name}_test.sh" | sed 's/.* //' | sort -un); do
		[ "$name" = run_tests ] || case ",$ports," in *",$offset,"*) ;; *) fail "$name uses PORT + $offset, which the list doesn't have" ;; esac
	done
	if [ "$name" != run_tests ]; then
		if grep -q -- '--latency' "tools/${name}_test.sh"; then takes=latency; else takes=once; fi
		same "$name with --latency" "$latency" "$takes"
	fi
done < <(grep '^suite ' tools/run_tests.conf)
tools/run_tests.sh --all --list | sed -n 's/.* ports \([0-9,]*\) .*/\1/p' | tr ',' '\n' | sort >"$TMP/ports"
[ "$(wc -l <"$TMP/ports")" -gt 40 ] || fail "--list shows no ports"
same "ports that two runs share" "$(uniq -d "$TMP/ports")" ""

# The list against the repository.
while read -r pattern; do
	found=""
	while IFS= read -r file; do
		# shellcheck disable=SC2053  # The right side is a pattern.
		if [[ "$file" == $pattern ]]; then found=1; break; fi
	done <<<"$ALL_FILES"
	[ -n "$found" ] || fail "nothing matches '$pattern' in the list any more"
done < <(sed -n 's/^	//p' tools/run_tests.conf)
for file in $(grep -E '^scripts/.*\.gd$' <<<"$ALL_FILES"); do
	case " $(picks "$file") " in *" rooms "*) ;; *) fail "$file doesn't pick rooms, which reads every script" ;; esac
	class="$(sed -n 's/^class_name \([A-Za-z0-9]*\).*/\1/p' "$file")"
	echo "$file ${class:--}"
done >"$TMP/scripts"
CHECKED=0
for script in tools/*_test.gd; do
	name="$(basename "$script" _test.gd)"
	sed 's/#.*//' "$script" >"$TMP/code"
	{
		grep -oE 'res://(scripts|scenes|assets)/[A-Za-z0-9_/]+\.[a-z]+' "$TMP/code" | sed 's|res://||' || true
		grep -oE '[A-Z][A-Za-z0-9]+' "$TMP/code" | sort -u | awk 'NR == FNR { file[$2] = $1; next } $1 in file { print file[$1] }' "$TMP/scripts" -
	} | sort -u >"$TMP/named"
	while read -r file; do
		CHECKED=$((CHECKED + 1))
		case " $(picks "$file" | sed 's/:[a-z0-9_,]*//g') " in *" $name "*) ;; *) fail "$script names $file, which doesn't pick $name" ;; esac
	done <"$TMP/named"
done
[ "$CHECKED" -gt 40 ] || fail "only $CHECKED files named by the suites were checked"

# --- The runner, with stand-ins -------------------------------------------------------
# Every stand-in logs its port and arguments, and how many are running.
mkdir -p "$TMP/repo/tools" "$TMP/state/running" "$TMP/bin"
export STATE="$TMP/state"
cd "$TMP/repo"
cp "$REPO/tools/run_tests.sh" tools/
cat >tools/run_tests.conf <<'CONF'
suite good 0,3 latency
suite flaky 0 once
suite bad 0 once
suite stuck 0 once
suite other - once
runs nothing
	docs/*
runs good
	src/good*
runs other
	src/other*
CONF
stand_in() {  # stand_in NAME: a suite with the commands from stdin in its middle
	{
		cat <<'SUITE'
#!/usr/bin/env bash
set -euo pipefail
NAME="$(basename "$0" _test.sh)"
echo "$NAME ${PORT:-none} $*" >>"$STATE/started"
touch "$STATE/running/$$"
ls "$STATE/running" | wc -l >>"$STATE/at_once"
SUITE
		cat
		echo 'rm "$STATE/running/$$"'
	} >"tools/$1_test.sh"
	chmod +x "tools/$1_test.sh"
}
# It leaves something running, which must be stopped.
stand_in good <<<'sleep 300 & echo $! >>"$STATE/pids"; sleep 1'
stand_in flaky <<'SUITE'
if [ ! -e "$STATE/tried" ]; then touch "$STATE/tried"; rm "$STATE/running/$$"; echo "first try"; exit 1; fi
[ "$(ls "$STATE/running" | wc -l)" -eq 1 ] || echo "not alone" >>"$STATE/problems"
SUITE
stand_in bad <<<'rm "$STATE/running/$$"; echo "it is broken"; exit 1'
stand_in other <<<'sleep 1'
# One of what it starts won't stop when asked.
stand_in stuck <<'SUITE'
sleep 300 & echo $! >>"$STATE/pids"
( trap '' TERM INT; while :; do sleep 1; done ) & echo $! >>"$STATE/pids"
touch "$STATE/ready"
wait
SUITE
mkdir docs src
touch docs/a src/good src/other
git init -q . && git add -A && git commit -qm start
git update-ref refs/remotes/origin/main HEAD
reset() {
	rm -rf "$STATE" && mkdir -p "$STATE/running"
	touch "$STATE/pids" "$STATE/started"
}
clean() { git checkout -q -f -B work origin/main && git clean -qfd; }
none_left() {  # none_left WHAT: nothing the stand-ins started still runs
	local pid
	sleep 0.3
	while read -r pid; do
		if kill -0 "$pid" 2>/dev/null; then fail "$1 left $pid running"; kill -KILL "$pid"; fi
	done <"$STATE/pids"
	[ -z "$(ls -A "$TMP/loosecrew-test-ports" 2>/dev/null)" ] || fail "$1 kept its range of ports"
}
status() {  # status ARGS...: runs it, and sets STATUS and $TMP/out
	STATUS=0
	tools/run_tests.sh "$@" >"$TMP/out" 2>&1 || STATUS=$?
}

# What git says has changed.
clean
same "no change" "$(tools/run_tests.sh --list | picked)" ""
echo x >docs/a
same "a changed doc" "$(tools/run_tests.sh --list | picked)" ""
echo x >src/good
same "an uncommitted file" "$(tools/run_tests.sh --list | picked)" "good"
git add -A && git commit -qm change
same "a committed file" "$(tools/run_tests.sh --list | picked)" "good"
echo x >"src/other new"
same "and an untracked one" "$(tools/run_tests.sh --list | picked)" "good other"
clean
git mv src/good docs/good
same "a file moved away" "$(tools/run_tests.sh --list | picked)" "good"
clean
git checkout -q -b main && echo x >src/other && git commit -qam "on main" && git update-ref refs/remotes/origin/main HEAD
git checkout -q -B work HEAD~1 && echo x >src/good
same "only this branch's side" "$(tools/run_tests.sh --list | picked)" "good"
status --base=nowhere
same "an unknown base's exit code" "$STATUS" 2

# Passing.
reset
status good other
same "a pass's exit code" "$STATUS" 0
has "a pass's row" "$TMP/out" '^\| `tools/good_test.sh` \| pass \([0-9]+:[0-9]{2}\) \| pass \([0-9]+:[0-9]{2}\) \|$'
has "a row without latency" "$TMP/out" '^\| `tools/other_test.sh` \| pass \(.*\) \| n/a \|$'
has "a row that isn't run" "$TMP/out" '^\| `tools/bad_test.sh` \| not run: not affected \| n/a \|$'
same "the good suite's arguments" "$(sed -n 's/^good [0-9]* //p' "$STATE/started" | sort | paste -sd'|' -)" "|--latency=120"
none_left "a pass"

# Failing, and passing on the rerun.
reset
status good flaky
same "a rerun's exit code" "$STATUS" 0
has "a pass on rerun" "$TMP/out" '^\| `tools/flaky_test.sh` \| passed on rerun \('
[ ! -e "$STATE/problems" ] || fail "the rerun wasn't alone"
same "the flaky suite's runs" "$(grep -c '^flaky ' "$STATE/started")" 2
LOG="$(sed -n 's/^\(\/.*flaky.*\.1\.log\)$/\1/p' "$TMP/out")"
if [ -z "$LOG" ] || ! grep -q "first try" "$LOG"; then fail "the first try's log is gone"; fi
reset
status bad other
same "a failure's exit code" "$STATUS" 1
has "a failure's row" "$TMP/out" '^\| `tools/bad_test.sh` \| \*\*fail\*\* \('
has "the others still run" "$TMP/out" '^\| `tools/other_test.sh` \| pass \('
has "a failure says why" "$TMP/out" 'it is broken'
same "the bad suite's runs" "$(grep -c '^bad ' "$STATE/started")" 2

# How many at once.
reset
status --jobs=1 good other
same "the most at once with --jobs=1" "$(sort -n "$STATE/at_once" | tail -1 | tr -d ' ')" 1
reset
status --jobs=2 good other
same "the most at once with --jobs=2" "$(sort -n "$STATE/at_once" | tail -1 | tr -d ' ')" 2

# Ports: one that's in use (good also uses its PORT + 3), and PORT.
printf '#!/bin/sh\necho "udp4  0  0  *.10003  *.*"\necho "  UDP  0.0.0.0:10010  *:*"\n' >"$TMP/bin/netstat"
chmod +x "$TMP/bin/netstat"
reset
PATH="$TMP/bin:$PATH" status good
same "ports in use" "$(sed -n 's/^good \([0-9]*\) .*/\1/p' "$STATE/started" | sort | paste -sd' ' -)" "10020 10030"
reset
PORT=23000 status good
same "PORT" "$(sed -n 's/^good \([0-9]*\) .*/\1/p' "$STATE/started" | sort | paste -sd' ' -)" "23000 23010"

# Two runners at once take different ports.
reset
tools/run_tests.sh good >/dev/null 2>&1 & FIRST=$!
tools/run_tests.sh good >/dev/null 2>&1 & SECOND=$!
wait "$FIRST" || fail "the first of two runners failed"
wait "$SECOND" || fail "the second of two runners failed"
same "ports that two runners share" "$(sed -n 's/^good \([0-9]*\) .*/\1/p' "$STATE/started" | sort | uniq -d)" ""
same "the two runners' runs" "$(grep -c '^good ' "$STATE/started")" 4

# Interrupted by Ctrl+C, which the whole process group gets, and by a kill.
for signal in INT TERM; do
	reset
	set -m
	# A shell that starts this test in the background may ignore Ctrl+C for it, and bash
	# can't undo that for what it starts.
	perl -e '$SIG{INT} = "DEFAULT"; exec @ARGV' tools/run_tests.sh stuck good >"$TMP/out" 2>&1 & RUNNER=$!
	set +m
	for _ in $(seq 100); do [ ! -e "$STATE/ready" ] || break; sleep 0.1; done
	[ -e "$STATE/ready" ] || fail "the stuck suite never started"
	if [ "$signal" = INT ]; then kill -INT -- "-$RUNNER"; else kill -TERM "$RUNNER"; fi
	for _ in $(seq 100); do kill -0 "$RUNNER" 2>/dev/null || break; sleep 0.1; done
	if kill -0 "$RUNNER" 2>/dev/null; then fail "still running 10 s after $signal"; kill -TERM "$RUNNER"; fi
	STATUS=0
	wait "$RUNNER" 2>/dev/null || STATUS=$?
	RUNNER=""
	same "the exit code after $signal" "$STATUS" 130
	[ "$(wc -l <"$STATE/pids")" -ge 2 ] || fail "the stuck suite didn't start what it should"
	none_left "$signal"
done

# --- movement_test.sh's parts, with a stand-in Godot -------------------------------------
cd "$REPO"
cat >"$TMP/bin/godot" <<'GODOT'
#!/usr/bin/env bash
name=test_room
case "$*" in *jerry_rig_v2*) name=jerry_rig_v2 ;; *jerry_rig*) name=jerry_rig ;; esac
[ "${ROUTES:-0}" != 1 ] || name="$name, routes"
case "$*" in *preset=fitted*) name="$name, fitted engines" ;; *upgrades=all*) name="$name, all upgrades" ;; esac
echo "$PORT $name" >>"$STATE/parts"
echo "WORLD $name"
[ "$name" != "${BROKEN:-}" ] || { echo "FAIL: it is broken"; exit 1; }
[ "$name" != "${NOISY:-}" ] || echo "SCRIPT ERROR: something"
[ "$name" = "${SILENT:-}" ] || echo "PASS: all 3 movement phases ($name)"
GODOT
chmod +x "$TMP/bin/godot"
movement() {  # movement PARTS...: sets STATUS and $TMP/out
	STATUS=0
	rm -f "$STATE/parts"
	GODOT="$TMP/bin/godot" PORT=23000 tools/movement_test.sh "$@" >"$TMP/out" 2>&1 || STATUS=$?
}
movement
same "movement's exit code" "$STATUS" 0
same "movement's parts" "$(sort "$STATE/parts" | paste -sd'|' -)" \
	"23000 test_room|23001 jerry_rig|23002 jerry_rig, fitted engines|23003 jerry_rig, all upgrades|23004 jerry_rig_v2|23005 jerry_rig_v2, routes"
same "what movement says passed" "$(grep -c '^PASS' "$TMP/out")" 6
movement fitted test_room
same "two parts' exit code" "$STATUS" 0
same "two of movement's parts" "$(sort "$STATE/parts" | paste -sd'|' -)" "23000 test_room|23002 jerry_rig, fitted engines"
movement nonsense
same "an unknown part's exit code" "$STATUS" 2
for part in "test_room" "jerry_rig" "jerry_rig, fitted engines" "jerry_rig, all upgrades" "jerry_rig_v2" "jerry_rig_v2, routes"; do
	BROKEN="$part" movement
	same "movement's exit code with $part broken" "$STATUS" 1
	NOISY="$part" movement
	same "movement's exit code with an error in $part" "$STATUS" 1
	SILENT="$part" movement
	same "movement's exit code with $part unfinished" "$STATUS" 1
done

[ "$FAILED" -eq 0 ] || exit 1
echo "PASS: each row of the list picks its suites, every suite is in it, and $CHECKED files the suites name pick them"
echo "      failures, reruns, ports and interruptions are handled, and movement_test.sh runs and fails by its parts"
