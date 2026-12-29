#!/usr/bin/env bash
# Runs the headless tests that a change can affect, several at once, each with and
# without --latency=120 where it takes it.
#
#   tools/run_tests.sh                  what this branch changed since origin/main, with
#                                       uncommitted and untracked files
#   tools/run_tests.sh --all            everything (before a playtest)
#   tools/run_tests.sh travel rooms     just those (movement:fitted is one part of a suite)
#   tools/run_tests.sh --list           what would run, why and on which ports, and stop
#   --changed=FILE  as if only that had changed, as often as needed (mostly with --list)
#   --jobs=N    how many suites run at once (half the processor's cores)
#   --base=REF  compare with that instead of origin/main
#
# tools/run_tests.conf has the suites and which files affect them.
#
# A suite that fails is run again once, alone, at the end. If it passes then, it's
# "passed on rerun", which is worth a look: it isn't a plain pass. The last thing printed
# is a table for the pull request. It exits with 1 if a suite failed twice, 2 if it can't
# start and 130 if it's interrupted, which also stops everything it started.
#
# Each run has ports of its own, checked to be free. They come from one of a few ranges,
# which a run in another worktree can't take at the same time. PORT=N uses the ports from
# N on instead. The logs of a suite that failed stay, and are named.
#
# On a Mac it keeps the computer from going to sleep by itself until it's done, because the
# suites fail when it does. Closing the lid still puts it to sleep.
set -euo pipefail
cd "$(dirname "$0")/.."
CONF=tools/run_tests.conf
RANGES="10000 13000 16000 19000 26000 29000"  # Clear of the suites' own defaults, 24555-24863.
RANGE_SIZE=3000
CLAIMS="${TMPDIR:-/tmp}/loosecrew-test-ports"

die() { echo "run_tests: $1" >&2; exit 2; }

# --- Options ------------------------------------------------------------------------
ALL=""; LIST=""; JOBS=""; BASE_REF=origin/main; NAMED=(); CHANGED=()
for arg in "$@"; do
	case "$arg" in
		--all) ALL=1 ;;
		--list) LIST=1 ;;
		--changed=*) CHANGED+=("${arg#*=}") ;;
		--jobs=*) JOBS="${arg#*=}" ;;
		--base=*) BASE_REF="${arg#*=}" ;;
		-h | --help) sed -n '2,/^set -e/{/^set -e/d;s/^# \{0,1\}//;p;}' "$0"; exit 0 ;;
		-*) die "unknown option $arg (see --help)" ;;
		*) arg="${arg#tools/}"; NAMED+=("${arg%_test.sh}") ;;
	esac
done
[ -z "$ALL" ] || [ "${#NAMED[@]}" -eq 0 ] || die "--all already runs every suite"
[ "${#CHANGED[@]}" -eq 0 ] || [ -z "$ALL${NAMED[*]-}" ] || die "--changed picks the suites itself"
if [ -z "$JOBS" ]; then
	CORES="$(getconf _NPROCESSORS_ONLN 2>/dev/null || nproc 2>/dev/null || echo 4)"
	JOBS=$((CORES / 2))
	[ "$JOBS" -ge 1 ] || JOBS=1
fi
[[ "$JOBS" =~ ^[1-9][0-9]*$ ]] || die "--jobs needs a number, not '$JOBS'"

# --- The suites and the list of what affects them -----------------------------------
# PICKED[i] is what to run of SUITES[i]: "" for not at all, "all", or a part list like
# ",jerry_rig,fitted,". WHY[i] says for which file.
SUITES=(); PORTS=(); LATENCY=(); PICKED=(); WHY=()
PATTERNS=(); RUNS=()
ROW=""
while read -r first rest || [ -n "$first" ]; do
	case "$first" in
		"" | "#"*) ;;
		suite)
			read -r name ports latency <<<"$rest"
			SUITES+=("$name"); PORTS+=("$ports"); LATENCY+=("$latency"); PICKED+=(""); WHY+=("") ;;
		runs) ROW="$rest" ;;
		*)
			[ -n "$ROW" ] && [ -z "$rest" ] || die "$CONF: can't read '$first $rest'"
			PATTERNS+=("$first"); RUNS+=("$ROW") ;;
	esac
done <"$CONF"

index_of() {  # index_of SUITE: sets INDEX
	for INDEX in "${!SUITES[@]}"; do
		[ "${SUITES[$INDEX]}" != "$1" ] || return 0
	done
	return 1
}
pick() {  # pick SPEC REASON: a suite, or parts of one as in movement:fitted,upgrades
	local suite="${1%%:*}" part
	index_of "$suite" || die "there's no suite '$suite' in $CONF"
	[ -n "${WHY[$INDEX]}" ] || WHY[$INDEX]="$2"
	if [ "$suite" = "$1" ]; then
		PICKED[$INDEX]=all
	elif [ "${PICKED[$INDEX]}" != all ]; then
		for part in $(tr ',' ' ' <<<"${1#*:}"); do
			case "${PICKED[$INDEX]}" in
				*",$part,"*) ;;
				*) PICKED[$INDEX]="${PICKED[$INDEX]:-,}$part," ;;
			esac
		done
	fi
}
pick_everything() {  # pick_everything REASON
	local suite
	for suite in "${SUITES[@]}"; do pick "$suite" "$1"; done
}
pick_for() {  # pick_for FILE: the suites it affects
	local file="$1" known="" i spec
	# The files Godot writes beside another go with it.
	local of="${file%.uid}"; of="${of%.import}"
	if [[ "$of" =~ ^tools/([a-z_]+)_test\.[a-z]+$ ]] && index_of "${BASH_REMATCH[1]}"; then
		pick "${BASH_REMATCH[1]}" "$file"
		known=1
	fi
	for i in "${!PATTERNS[@]}"; do
		# shellcheck disable=SC2053  # The right side is a pattern.
		[[ "$of" == ${PATTERNS[$i]} ]] || continue
		known=1
		for spec in ${RUNS[$i]}; do
			case "$spec" in
				nothing) ;;
				everything) pick_everything "$file" ;;
				*) pick "$spec" "$file" ;;
			esac
		done
	done
	[ -n "$known" ] || pick_everything "$file, which isn't in $CONF"
}

if [ -n "$ALL" ]; then
	pick_everything "--all"
	echo "Running every suite (--all)."
elif [ "${#NAMED[@]}" -gt 0 ]; then
	for spec in "${NAMED[@]}"; do pick "$spec" "named"; done
	echo "Running the suites named."
elif [ "${#CHANGED[@]}" -gt 0 ]; then
	echo "As if ${#CHANGED[@]} files had changed."
	for file in "${CHANGED[@]}"; do pick_for "$file"; done
else
	BASE="$(git merge-base HEAD "$BASE_REF" 2>/dev/null)" \
		|| die "can't compare with $BASE_REF: fetch it, or use --base=REF or --all"
	# Both names of a file that was renamed, and what's staged, changed or new.
	while IFS= read -r -d '' file; do CHANGED+=("$file"); done \
		< <(git diff --name-only --no-renames -z "$BASE" -- && git ls-files --others --exclude-standard -z)
	echo "${#CHANGED[@]} files changed since $(git rev-parse --short "$BASE") ($BASE_REF)."
	for file in ${CHANGED[@]+"${CHANGED[@]}"}; do pick_for "$file"; done
fi

# --- The runs: each picked suite, with and without latency ---------------------------
R_SUITE=(); R_ARGS=(); R_PORT=(); R_RESULT=(); R_TIME=(); R_PID=(); R_START=()
NEXT=0  # Counts up from the start of the range.
take_ports() {  # take_ports SUITE_INDEX: sets TAKEN to room for that suite, in tens
	local last="${PORTS[$1]##*,}"
	TAKEN="-"
	[ "$last" != "-" ] || return 0
	TAKEN="$NEXT"
	NEXT=$((NEXT + last / 10 * 10 + 10))
}
for i in "${!SUITES[@]}"; do
	[ -n "${PICKED[$i]}" ] || continue
	parts=""
	[ "${PICKED[$i]}" = all ] || parts="$(tr ',' ' ' <<<"${PICKED[$i]}" | sed 's/^ *//;s/ *$//')"
	for latency in "" "--latency=120"; do
		[ -z "$latency" ] || [ "${LATENCY[$i]}" = latency ] || continue
		take_ports "$i"
		R_SUITE+=("$i"); R_ARGS+=("${parts:+$parts }$latency"); R_PORT+=("$TAKEN")
		R_RESULT+=(""); R_TIME+=(0); R_PID+=(""); R_START+=(0)
	done
done
[ "$NEXT" -le "$RANGE_SIZE" ] || die "the runs need $NEXT ports, over RANGE_SIZE"

used_ports() {  # every UDP port in use, as " 123 456 "
	{ netstat -an 2>/dev/null || ss -anu 2>/dev/null || true; } \
		| awk 'tolower($1) ~ /^udp|unconn/ { for (i = 2; i <= NF; i++) if ($i ~ /[.:][0-9]+$/) { sub(/.*[.:]/, "", $i); print $i; break } }' \
		| tr '\n' ' ' | sed 's/^/ /;s/$/ /'
}
is_free() {  # is_free SUITE_INDEX PORT USED: whether none of that suite's ports are in USED
	local offset
	for offset in $(tr ',' ' ' <<<"${PORTS[$1]}"); do
		case "$3" in *" $(($2 + offset)) "*) return 1 ;; esac
	done
}
name_of() {  # name_of RUN
	local name="${SUITES[${R_SUITE[$1]}]} ${R_ARGS[$1]}"
	echo "${name% }"
}

CLAIM=""
claim_range() {  # sets FIRST_PORT, and holds that range until the end
	local first owner
	mkdir -p "$CLAIMS"
	for first in $RANGES; do
		owner="$(cat "$CLAIMS/$first/pid" 2>/dev/null || true)"
		# One left by a run that was killed.
		if [ -n "$owner" ] && ! kill -0 "$owner" 2>/dev/null; then rm -rf "${CLAIMS:?}/$first"; fi
		if mkdir "$CLAIMS/$first" 2>/dev/null; then
			CLAIM="$CLAIMS/$first"
			echo $$ >"$CLAIM/pid"
			FIRST_PORT="$first"
			return
		fi
	done
	die "every range of ports is taken: see $CLAIMS, or set PORT"
}

STOPPING=""
AWAKE=""
stop_all() {  # Each suite is a process group of its own, with every Godot it started.
	local pid groups=()
	for pid in ${R_PID[@]+"${R_PID[@]}"}; do [ -z "$pid" ] || groups+=("-$pid"); done
	if [ "${#groups[@]}" -gt 0 ]; then
		kill -TERM -- "${groups[@]}" 2>/dev/null || true
		for _ in 1 2 3 4 5 6 7 8 9 10; do
			kill -0 -- "${groups[@]}" 2>/dev/null || break
			sleep 0.2
		done
		kill -KILL -- "${groups[@]}" 2>/dev/null || true
	fi
	[ -z "$AWAKE" ] || kill "$AWAKE" 2>/dev/null || true
	[ -z "$CLAIM" ] || rm -rf "$CLAIM"
	CLAIM=""
}
interrupted() {
	[ -z "$STOPPING" ] || return 0
	STOPPING=1
	echo "Interrupted: stopping everything it started." >&2
	exit 130  # The EXIT trap stops them.
}
trap stop_all EXIT
trap interrupted INT TERM HUP

if [ -n "${PORT:-}" ]; then FIRST_PORT="$PORT"; elif [ -z "$LIST" ]; then claim_range; else FIRST_PORT="${RANGES%% *}"; fi
for run in ${R_PORT[@]+"${!R_PORT[@]}"}; do
	[ "${R_PORT[$run]}" = "-" ] || R_PORT[$run]=$((FIRST_PORT + R_PORT[run]))
done

if [ -n "$LIST" ]; then
	for run in ${R_SUITE[@]+"${!R_SUITE[@]}"}; do
		i="${R_SUITE[$run]}"; ports=""
		if [ "${R_PORT[$run]}" != "-" ]; then
			for offset in $(tr ',' ' ' <<<"${PORTS[$i]}"); do ports="$ports,$((R_PORT[run] + offset))"; done
		fi
		printf '%-44s ports %-18s for %s\n' "run $(name_of "$run")" "${ports:+${ports#,}}" "${WHY[$i]}"
	done
	for i in "${!SUITES[@]}"; do
		[ -n "${PICKED[$i]}" ] || echo "not affected: ${SUITES[$i]}"
	done
	exit 0
fi

# --- Running them -------------------------------------------------------------------
minutes() { printf '%d:%02d' $(($1 / 60)) $(($1 % 60)); }
LOG_DIR="$(mktemp -d)"
log_of() { echo "$LOG_DIR/$(name_of "$1" | tr -c 'a-z0-9_\n' '-').${2:-1}.log"; }  # log_of RUN [TRY]
start() {  # start RUN [TRY]
	local i="${R_SUITE[$1]}" port="${R_PORT[$1]}" used
	if [ "$port" != "-" ]; then
		used="$(used_ports)"
		until is_free "$i" "$port" "$used"; do
			take_ports "$i"
			port=$((FIRST_PORT + TAKEN))
			[ "$NEXT" -le "$RANGE_SIZE" ] || die "no free ports left for $(name_of "$1")"
		done
		R_PORT[$1]="$port"
	fi
	R_START[$1]="$SECONDS"
	set -m  # For a process group of its own.
	# macOS sometimes says "child setpgid: Operation not permitted" here, though the group
	# is there. Nothing else goes to that /dev/null: the suite has its log.
	# shellcheck disable=SC2086  # Its arguments are words.
	{ PORT="${port#-}" bash "tools/${SUITES[$i]}_test.sh" ${R_ARGS[$1]} >"$(log_of "$@")" 2>&1 </dev/null & } 2>/dev/null
	R_PID[$1]=$!
	set +m
}
is_over() { ! kill -0 "${R_PID[$1]}" 2>/dev/null; }
finish() {  # finish RUN: takes its result, and stops whatever it left running
	local status=0
	wait "${R_PID[$1]}" 2>/dev/null || status=$?
	kill -TERM -- "-${R_PID[$1]}" 2>/dev/null || true
	R_PID[$1]=""
	R_TIME[$1]=$((SECONDS - R_START[$1]))
	return "$status"
}

COUNT="${#R_SUITE[@]}"
FAILED=(); DONE=0; TWICE=0
if [ "$COUNT" -gt 0 ]; then
	if command -v caffeinate >/dev/null; then
		caffeinate -i -w $$ </dev/null >/dev/null 2>&1 &
		AWAKE=$!
	fi
	echo "$COUNT runs, $JOBS at once (--jobs=N changes that). Logs in $LOG_DIR"
fi
waiting=0; running=()
while [ "$DONE" -lt "$COUNT" ]; do
	still=()
	for run in ${running[@]+"${running[@]}"}; do
		if ! is_over "$run"; then still+=("$run"); continue; fi
		DONE=$((DONE + 1))
		if finish "$run"; then
			R_RESULT[$run]=pass
			echo "[$DONE/$COUNT] pass  $(name_of "$run") ($(minutes "${R_TIME[$run]}"))"
		else
			FAILED+=("$run")
			echo "[$DONE/$COUNT] FAIL  $(name_of "$run") ($(minutes "${R_TIME[$run]}")), to be run again alone"
			tail -n 15 "$(log_of "$run")" | sed 's/^/        /'
		fi
	done
	running=(${still[@]+"${still[@]}"})
	while [ "${#running[@]}" -lt "$JOBS" ] && [ "$waiting" -lt "$COUNT" ]; do
		start "$waiting"
		running+=("$waiting")
		waiting=$((waiting + 1))
	done
	[ "$DONE" -eq "$COUNT" ] || sleep 0.2
done
for run in ${FAILED[@]+"${FAILED[@]}"}; do
	echo "Again, alone: $(name_of "$run")"
	start "$run" 2
	until is_over "$run"; do sleep 0.2; done
	if finish "$run"; then
		R_RESULT[$run]="passed on rerun"
	else
		R_RESULT[$run]="**fail**"
		TWICE=$((TWICE + 1))
		tail -n 15 "$(log_of "$run" 2)" | sed 's/^/        /'
	fi
	echo "        ${R_RESULT[$run]} ($(minutes "${R_TIME[$run]}"))"
done

# --- The table ----------------------------------------------------------------------
cell() {  # cell SUITE_INDEX ""|--latency=120
	local run
	for run in ${R_SUITE[@]+"${!R_SUITE[@]}"}; do
		[ "${R_SUITE[$run]}" -eq "$1" ] || continue
		case "${R_ARGS[$run]}" in *--latency=*) [ -n "$2" ] || continue ;; *) [ -z "$2" ] || continue ;; esac
		echo "${R_RESULT[$run]} ($(minutes "${R_TIME[$run]}"))"
		return
	done
	if [ -n "$2" ] && [ "${LATENCY[$1]}" != latency ]; then echo "n/a"; else echo "not run: not affected"; fi
}
echo
echo "| Test | No latency | \`--latency=120\` |"
echo "| --- | --- | --- |"
for i in "${!SUITES[@]}"; do
	parts=""
	case "${PICKED[$i]}" in ,*) parts=" (only $(tr ',' ' ' <<<"${PICKED[$i]}" | sed 's/^ *//;s/ *$//'))" ;; esac
	echo "| \`tools/${SUITES[$i]}_test.sh\`$parts | $(cell "$i" "") | $(cell "$i" --latency=120) |"
done
echo
echo "$COUNT runs, $JOBS at once, in $(minutes "$SECONDS"). ${#FAILED[@]} failed at first, $TWICE of them again."
if [ "${#FAILED[@]}" -gt 0 ]; then
	echo "Logs of the failures (each ends with where the suite's own logs are):"
	for run in "${FAILED[@]}"; do
		log_of "$run"
		[ "${R_RESULT[$run]}" = "passed on rerun" ] || log_of "$run" 2
	done
else
	rm -rf "$LOG_DIR"
fi
[ "$TWICE" -eq 0 ] || exit 1
