---
name: do-next-ticket
description: Pick the next ready LooseCrew GitHub ticket that won't collide with work already in flight, then complete it with the do-ticket skill. Detects in-progress work from tickets labeled active, open pull requests, ticket branches and worktrees, Herdr agents, and tickets the user mentions. Use when asked for the next ticket, to work through the backlog, or to start another ticket in parallel. Do not use when a specific ticket is named; use do-ticket for that.
argument-hint: "[tickets already in progress elsewhere]"
---

# Do Next Ticket

Choose one open ticket that is ready and can be done alongside everything already in progress,
then hand it to `do-ticket`. The goal is to avoid merge conflicts and duplicated effort, not to
rank the whole backlog.

Invoking this skill authorizes choosing a ticket and invoking `do-ticket` for it, with
`do-ticket`'s own authority (branch, commits, push, PR). It authorizes nothing beyond that one
ticket.

## 1. Collect Work Already in Flight

Build one list of in-progress tickets from every source below. A missing source is not an error.

1. **Named by the user.** Ticket numbers, URLs, branches or PRs named in the invocation are in
   flight, even if GitHub doesn't show them (work on another machine or checkout).
2. **Marked active.** Run
   `gh issue list --state open --label active --json number,title,assignees`. `do-ticket` adds that
   label when it takes a ticket, so these are in flight even when nothing else shows it. If one has
   no branch, worktree, PR or agent that you can see, still leave it alone, and mention it: it may
   be on another machine, or left over from a run that stopped.
3. **Git and GitHub.** Run `git fetch -q origin`, `git worktree list`,
   `git branch -a --list '*issue-*'` and
   `gh pr list --state open --json number,title,headRefName,files,body`. Branches and PRs naming
   `issue-<n>`, or whose body says `Closes #<n>`, are in flight. Also glance at recently merged PRs
   so finished work isn't picked again.
4. **Herdr.** If `HERDR_ENV` is exactly `1`, run `herdr agent list` and `herdr tab list`. Keep
   agents whose working directory is this repository or one of its worktrees, and map each to a
   ticket by its name (`ticket_<n>`), tab label, or `herdr agent read <name> --source
   recent-unwrapped`. `working` and `blocked` agents are in flight; an `idle` one is too if its
   branch has an unmerged PR or unpushed commits. Never send input to, focus or close any agent or
   tab, and never run bare `herdr`. Then run the capacity check from `do-ticket`'s
   [Herdr delegation](../do-ticket/references/herdr-delegation.md) (step 2). If it stops, report
   that and don't pick a ticket. In the Herdr app (`HC_TERMINAL_ID` is set and `HERDR_ENV` isn't),
   do the same with `hc ls`, `herdr-app ls`, `hc read <terminal>` and
   [Herdr app delegation](../do-ticket/references/herdr-app-delegation.md): there an agent's ticket
   is in its `ticket` label or its tab's name.

Print the in-flight list with each item's source before continuing.

## 2. Estimate Each In-Flight Item's Footprint

For each in-flight ticket, list the paths and areas it likely touches:

- Real changes win: for a branch or PR, use `git diff --name-only origin/main...<branch>` or the
  PR's `files`.
- Otherwise infer from the ticket: cited files, `area:*` labels, the milestone, and the systems it
  names.
- Note the shared hot files separately: `docs/PLAN.md`, `CLAUDE.md`,
  `.github/pull_request_template.md`. Nearly every ticket edits `docs/PLAN.md`; that alone is a
  low-weight overlap, not a conflict.

## 3. List and Filter Candidates

Run `gh issue list --state open --limit 100 --json number,title,labels,body,assignees`.

Exclude:

- the in-flight tickets, and any with an open or merged PR;
- tickets labeled `needs-owner-decision`, or with an unresolved design question;
- tickets with an open dependency their acceptance criteria need (read `Dependencies`);
- planned work for a milestone whose previous milestone's playtest `docs/PLAN.md` doesn't record
  as passed, unless the user's invocation says to ignore the playtest gate;
- tickets assigned to someone other than the user.

Prefer `agent-ready` tickets. Consider unlabeled ones only when no `agent-ready` ticket is safe, and
say so.

## 4. Score Collision Risk

Estimate each remaining candidate's footprint the same way and compare it with the union of the
in-flight footprints:

- **Conflict:** shares a script or test file, the same scene (`.tscn` merges are painful, so any
  two tickets editing `scenes/ship/jerry_rig.tscn`, `scenes/main.tscn` or the same item or player
  scene conflict), `project.godot` (input actions, autoloads), the same RPCs, or a hot script both
  would edit: `scripts/main.gd` (flags, `ITEM_SCENES`, worlds), `scripts/player/player.gd` (the
  bot sequences live at its end), `scripts/systems/item.gd`, `scripts/network/network_manager.gd`,
  `scripts/ship/life_support.gd`. Reject.
- **Coupled:** depends on behavior an in-flight ticket is adding, or the ticket warns of
  coordination with one. Reject.
- **Low overlap:** shares only the hot docs, or the same area in different files. Acceptable.
- **Disjoint:** different areas and files. Best.

Check against the current code (`grep -rn` for cited symbols) rather than trusting the ticket text
alone. When a footprint is unclear, read the code the ticket cites.

Choose by, in order: disjoint over low overlap, `agent-ready`, bugs and test gaps before new
features, the earliest milestone, smaller scope, lower ticket number. Pick exactly one.

## 5. Report, Then Do the Ticket

Before acting, say briefly:

- the in-flight items and their estimated footprints;
- the chosen ticket, why it shouldn't collide, and the one or two nearest rejected candidates with
  the reason;
- any low-weight overlap the PR will have to rebase around.

If no candidate is safe, stop and say why rather than picking the least bad one, and give the
shortest wait (for example "safe after #14 merges", or "every M3 ticket waits on the M2
playtest").

Otherwise invoke the `do-ticket` skill with the chosen ticket number, passing along any constraints
from the invocation. Since other work is in flight, tell it to use a separate worktree. Don't
implement the ticket in this skill, and don't choose a second one. Inside Herdr, `do-ticket` does
its own tab handoff; don't create the tab here.
