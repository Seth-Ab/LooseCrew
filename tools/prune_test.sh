#!/usr/bin/env bash
# Test of tools/prune_worktrees.sh. It doesn't need Godot or the network.
# Each scenario builds a throwaway repository in a temporary folder, with a local
# remote and one worktree per case, and runs the script there with --dry-run and
# then for real: with a stand-in `gh` that answers, without `gh`, with a `gh` that
# fails, and with neither `gh` nor a main branch to compare with. It never touches
# this repository's own worktrees.
set -euo pipefail
cd "$(dirname "$0")/.."
SCRIPT="$PWD/tools/prune_worktrees.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# Only the throwaway repositories, and none of the user's git settings (signing,
# hooks). A git hook that runs this test would set GIT_DIR.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$TMP/gitconfig"
git config --file "$GIT_CONFIG_GLOBAL" user.name Test
git config --file "$GIT_CONFIG_GLOBAL" user.email test@example.invalid

FAILED=0
fail() { echo "FAIL: $1"; FAILED=1; }

# The PATHs to run the script with. Folders that hold a real gh are left out, and
# git, which may live in one of them (Homebrew), is reached through a wrapper.
mkdir "$TMP/git-only" "$TMP/gh-answers" "$TMP/gh-fails"
printf '#!/bin/sh\nexec "%s" "$@"\n' "$(command -v git)" >"$TMP/git-only/git"
cat >"$TMP/gh-answers/gh" <<'GH'
#!/bin/sh
# Stands in for: gh pr list --state all --head BRANCH --json state --jq ...
[ "$1 $2" = "pr list" ] || exit 2
while [ $# -gt 0 ]; do
	[ "$1" = "--head" ] && branch="$2"
	shift
done
case "$branch" in
	open-pr) echo OPEN ;;
	closed-pr) echo CLOSED ;;
	merged-pr | merged-dirty) echo MERGED ;;
esac
GH
printf '#!/bin/sh\necho "gh: not logged in" >&2\nexit 4\n' >"$TMP/gh-fails/gh"
chmod +x "$TMP"/*/g*
NO_GH_PATH="$TMP/git-only"
IFS=: read -r -a DIRS <<<"$PATH"
for dir in "${DIRS[@]}"; do
	if [ -n "$dir" ] && [ ! -e "$dir/gh" ] && [ ! -e "$dir/gh.exe" ]; then
		NO_GH_PATH="$NO_GH_PATH:$dir"
	fi
done
if (PATH="$NO_GH_PATH"; hash -r; command -v gh >/dev/null); then
	echo "FAIL: couldn't take gh off the PATH"
	exit 1
fi

# worktree NAME: a new branch in a worktree beside the repository, from origin/main.
worktree() { git worktree add -q --no-track -b "$1" "../$1" origin/main; }
# own_commit NAME: a commit on that worktree's branch.
own_commit() {
	echo "$1" >"../$1/$1.txt"
	git -C "../$1" add .
	git -C "../$1" commit -q -m "$1"
}
# land NAME...: merges the branches into main with merge commits, as GitHub does.
land() {
	local name
	for name in "$@"; do
		git merge -q --no-ff -m "Merge $name" "$name"
	done
	git push -q origin main
}
# make_repo DIR: the repository, its remote and the worktrees every scenario has.
make_repo() {
	mkdir "$1"
	git init -q --bare -b main "$1/origin.git"
	git init -q -b main "$1/repo"
	cd "$1/repo"
	git remote add origin ../origin.git
	git commit -q --allow-empty -m "First"
	git push -q origin main
	worktree new-behind-main
	worktree landed
	worktree landed-dirty
	own_commit landed
	own_commit landed-dirty
	land landed landed-dirty
	echo change >../landed-dirty/uncommitted.txt
	worktree new
	git worktree add -q --detach ../detached origin/main
}

# listed WORD FILE: names of the worktrees on the lines that start with WORD, sorted.
listed() { sed -n "s|^$1: .*/\([^/ ]*\) (.*|\1|p" "$2" | sort | tr '\n' ' '; }
# present: names of the worktrees that exist, sorted.
present() {
	local dir
	for dir in ../*/; do
		dir="$(basename "$dir")"
		case "$dir" in repo | origin.git) ;; *) echo "$dir" ;; esac
	done | sort | tr '\n' ' '
}
expect() { # WHAT, WANTED, GOT
	[ "$2" = "$3" ] || fail "$1: expected '$2', got '$3'"
}

# check NAME PATH REMOVED KEPT: runs the script in the current folder's repository,
# with --dry-run and then for real. REMOVED and KEPT are sorted names, each followed
# by a space.
check() {
	local name="$1" path="$2" removed="$3" kept="$4" all branches count_removed count_kept
	local dry="$TMP/dry.log" real="$TMP/real.log"
	case "$(git rev-parse --show-toplevel)" in
		*/"$(basename "$TMP")"/*/repo) ;;
		*) echo "FAIL: not in the throwaway repository"; exit 1 ;;
	esac
	all="$(present)"
	branches="$(git branch --format='%(refname)')"
	count_removed="$(echo "$removed" | wc -w | tr -d ' ')"
	count_kept="$(echo "$kept" | wc -w | tr -d ' ')"

	PATH="$path" "$BASH" "$SCRIPT" --dry-run >"$dry" 2>&1 || fail "$name: --dry-run exited with status $?"
	expect "$name: --dry-run would remove" "$removed" "$(listed "would remove" "$dry")"
	expect "$name: --dry-run keeps" "$kept" "$(listed keep "$dry")"
	expect "$name: there after --dry-run" "$all" "$(present)"
	grep -q "^$count_removed worktree(s) would be removed, $count_kept kept\.$" "$dry" || fail "$name: wrong --dry-run summary"

	PATH="$path" "$BASH" "$SCRIPT" >"$real" 2>&1 || fail "$name: exited with status $?"
	expect "$name: removes" "$removed" "$(listed removing "$real")"
	expect "$name: keeps" "$kept" "$(listed keep "$real")"
	expect "$name: there afterwards" "$kept" "$(present)"
	expect "$name: branches afterwards" "$branches" "$(git branch --format='%(refname)')"
	grep -q "^$count_removed worktree(s) removed, $count_kept kept\.$" "$real" || fail "$name: wrong summary"
	echo "checked: $name"
}

# gh answers. Its answer wins over git's: merged-pr isn't in main here, and landed
# is but has no PR.
make_repo "$TMP/answers"
for name in open-pr closed-pr merged-pr merged-dirty; do
	worktree "$name"
	own_commit "$name"
done
echo change >>../merged-dirty/merged-dirty.txt
check "gh answers" "$TMP/gh-answers:$NO_GH_PATH" "merged-pr " \
	"closed-pr detached landed landed-dirty merged-dirty new new-behind-main open-pr "
grep -q "/new (no merged PR for new)$" "$TMP/real.log" || fail "gh answers: no reason for keeping a new branch"
grep -q "/merged-dirty (.*uncommitted changes)$" "$TMP/real.log" || fail "gh answers: no reason for keeping uncommitted changes"

# git alone.
for mode in missing fails; do
	make_repo "$TMP/$mode"
	worktree unmerged
	own_commit unmerged
	path="$NO_GH_PATH"
	[ "$mode" = missing ] || path="$TMP/gh-fails:$NO_GH_PATH"
	check "gh $mode" "$path" "landed " "detached landed-dirty new new-behind-main unmerged "
	grep -q "/new (new has no commits of its own)$" "$TMP/real.log" || fail "gh $mode: no reason for keeping a new branch"
done

# git can't tell: the remote has no main.
make_repo "$TMP/no-main"
git -C ../origin.git update-ref -d refs/heads/main
check "no origin/main" "$NO_GH_PATH" "" "detached landed landed-dirty new new-behind-main "

cd "$TMP"
[ "$FAILED" -eq 0 ] || exit 1
echo "PASS: prune_worktrees.sh removes only merged worktrees without uncommitted changes"
