#!/usr/bin/env bash
# Remove git worktrees left over from finished /do-ticket runs.
#
# A worktree is only removed when its branch's pull request has merged and it has
# no uncommitted changes. Every other one is kept, and the output says why.
#
# When `gh` answers, its answer is final: no pull request, an open one or a closed
# one keeps the worktree. When `gh` isn't installed or its query fails, git decides.
# Pull requests here land as merge commits, so a merged branch's tip is in
# origin/main but not on its first-parent history. A new branch's tip, which is
# still a commit of main itself, is on it, and is kept. So is anything git can't
# tell.
#
# Usage:
#   tools/prune_worktrees.sh          # remove eligible worktrees
#   tools/prune_worktrees.sh --dry-run  # only report what would be removed
#
# tools/prune_test.sh tests this in a throwaway repository.

set -euo pipefail

DRY_RUN=0
if [[ "${1:-}" == "--dry-run" ]]; then
  DRY_RUN=1
fi

MAIN_WORKTREE="$(git rev-parse --show-toplevel)"
HAVE_GH=0
if command -v gh >/dev/null 2>&1; then
  HAVE_GH=1
fi

git fetch origin --prune -q || true

# The commits main itself has pointed at, one per line. Empty if git can't tell.
MAIN_COMMITS="$(git rev-list --first-parent origin/main 2>/dev/null || true)"

removed=0
kept=0

# Sets `merged` to 1 if the branch has merged, and `reason` to why it has or hasn't.
check_merged() {
  local wt_path="$1" branch="$2" state tip
  merged=0

  if [[ $HAVE_GH -eq 1 ]] && state="$(gh pr list --state all --head "$branch" --json state --jq '.[0].state // empty' 2>/dev/null)"; then
    case "$state" in
      MERGED) merged=1; reason="PR for $branch is merged" ;;
      "") reason="no merged PR for $branch" ;;
      *) reason="no merged PR for $branch: the latest is $state" ;;
    esac
    return 0
  fi

  tip="$(git -C "$wt_path" rev-parse HEAD 2>/dev/null || true)"
  if [[ -z "$tip" || -z "$MAIN_COMMITS" ]]; then
    reason="can't tell whether $branch is merged"
  elif [[ $'\n'"$MAIN_COMMITS"$'\n' == *$'\n'"$tip"$'\n'* ]]; then
    reason="$branch has no commits of its own"
  elif git merge-base --is-ancestor "$tip" origin/main 2>/dev/null; then
    merged=1
    reason="$branch is merged into origin/main"
  else
    reason="$branch is not merged into origin/main"
  fi
}

# git worktree list --porcelain emits blank-line separated records like:
#   worktree /path
#   HEAD <sha>
#   branch refs/heads/<name>
while IFS= read -r line; do
  case "$line" in
    worktree\ *) wt_path="${line#worktree }" ;;
    branch\ *)
      branch="${line#branch refs/heads/}"
      ;;
    "")
      if [[ -n "${wt_path:-}" && "$wt_path" != "$MAIN_WORKTREE" ]]; then
        if [[ -z "${branch:-}" ]]; then
          merged=0
          reason="detached HEAD, not a ticket worktree"
        else
          check_merged "$wt_path" "$branch"
          if [[ $merged -eq 1 && -n "$(git -C "$wt_path" status --porcelain 2>/dev/null)" ]]; then
            merged=0
            reason="$reason, but it has uncommitted changes"
          fi
        fi

        if [[ $merged -eq 0 ]]; then
          echo "keep: $wt_path ($reason)"
          kept=$((kept + 1))
        else
          if [[ $DRY_RUN -eq 1 ]]; then
            echo "would remove: $wt_path ($reason)"
          else
            echo "removing: $wt_path ($reason)"
            git worktree remove "$wt_path"
          fi
          removed=$((removed + 1))
        fi
      fi
      wt_path=""
      branch=""
      ;;
  esac
done < <(git worktree list --porcelain; echo)

echo "---"
if [[ $DRY_RUN -eq 1 ]]; then
  echo "$removed worktree(s) would be removed, $kept kept."
else
  echo "$removed worktree(s) removed, $kept kept."
fi
