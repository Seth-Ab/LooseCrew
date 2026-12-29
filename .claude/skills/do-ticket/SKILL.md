---
name: do-ticket
description: Complete one approved LooseCrew GitHub issue (ticket) end to end by validating the ticket, creating an isolated branch, implementing and verifying its scope with the headless Godot tests, committing, pushing, and opening a pull request. When invoked inside Herdr, hand execution to Claude in a new tab. Use when given a specific ticket number or issue URL. Do not use for filing tickets, unresolved owner decisions, or merging pull requests.
argument-hint: "<ticket number or issue URL>"
---

# Do Ticket

Complete one GitHub issue through a review-ready pull request. The ticket is the scope boundary. A
`/do-ticket` invocation with a ticket number or URL authorizes repository edits, a dedicated
branch, commits, a push, opening a PR for that ticket, and marking its issue as active (step 2). It
does not authorize merging, closing the issue before merge, any other change to the issue, changing
repository settings, or implementing separate dependency tickets.

## Optional Herdr Handoff

Check this before GitHub queries, branch creation, or other mutations:

1. If the invocation contains the exact marker `TICKET_HERDR_CHILD=1`, or that environment
   variable is exactly `1`, this is the delegated Claude worker. Do not create another tab;
   continue with step 1. Note any `TICKET_PARENT=<id>` marker for the final report.
2. Otherwise, if `HERDR_ENV` is exactly `1`, this is the terminal version of Herdr: read
   [references/herdr-delegation.md](references/herdr-delegation.md) and perform that handoff.
3. Otherwise, if `HC_TERMINAL_ID` is set, this is the Herdr desktop app: read
   [references/herdr-app-delegation.md](references/herdr-app-delegation.md) and perform that
   handoff.
4. Otherwise, continue with step 1 in the current agent.

A successful handoff transfers the whole ticket workflow to the new tab. The original agent
monitors and reports, and must not create a competing branch, edit files, or open another PR.

## 1. Validate the Ticket Before Changing Anything

Resolve the issue with `gh issue view <n> --json number,title,body,labels,state,comments,url` and
read its title, body, labels, comments, state, dependencies and acceptance criteria. Confirm that
it belongs to `Seth-Ab/LooseCrew` and is open.

Before creating a branch:

- Search open and closed PRs for the issue number and title
  (`gh pr list --state all --search "<n> in:body"` and by title). Do not create a duplicate PR.
- Stop when the ticket is already labeled `active` or assigned to someone other than the user,
  because somebody is working on it. Report who it's assigned to and any branch, worktree or PR for
  it. Go on only if the user says to take it over, or this run resumes the user's own unfinished
  branch for it.
- Stop without editing code when the ticket has `needs-owner-decision`, an unresolved design
  question, or an open dependency its acceptance criteria need. Report the exact decision or
  dependency.
- **Milestone gate.** If the ticket is planned work for milestone N, check that `docs/PLAN.md`
  records milestone N-1's playtest as passed. If it doesn't, stop and say so, unless the user's
  invocation explicitly says to go ahead anyway (for example "ignore the playtest gate"). Fixes,
  test gaps, tooling and docs are not gated.
- Treat `agent-ready` as a strong readiness signal, but still verify the ticket against the code.
- If the requested behavior already works, verify it (run the relevant test) and report the
  evidence instead of opening an empty branch or PR.
- If the ticket and the repository disagree materially, explain the mismatch and ask, rather than
  silently changing the approved scope.

## 2. Mark the Ticket as Active

Once every check in step 1 has passed, and before creating the branch, take the ticket:

```sh
gh issue edit <n> --add-label active --add-assignee @me
```

This tells other people and agents, on any machine, that the ticket is taken. Inside Herdr the
delegated worker does this, not the coordinator. If the command fails, say so in the report and
carry on. Don't create the label or change any other.

- **Leave it on once the PR is open.** Merging closes the issue, and the label means nothing on a
  closed one.
- **Take it off when the run ends without a PR** and nobody is going on with it:
  `gh issue edit <n> --remove-label active`, plus `--remove-assignee @me` if this run added it.
  Leave it on while waiting for the owner's answer to a question. Either way, say in the report
  whether the ticket is still marked.

## 3. Protect Existing Work and Create the Branch

Inspect `git status --short`, the current branch and `git worktree list`. Never discard, reset,
stash, stage or commit unrelated work.

Run `tools/prune_worktrees.sh --dry-run` and mention any worktrees from earlier tickets it would
remove, so they don't pile up. Only remove them (`tools/prune_worktrees.sh`) when the user asks or
the earlier ticket's PR is confirmed merged and its worktree clean.

`git fetch origin`, then create the branch from `origin/main` before editing files. Name it
`issue-<n>-<short-slug>`, for example `issue-12-bridge-fuel-readout`. Do not set its upstream to
`origin/main`; push it with `-u origin <branch>` later.

When the current checkout has uncommitted changes or another branch in progress, use a separate
worktree instead: `git worktree add ../LooseCrew-issue-<n> -b issue-<n>-<slug> origin/main`. A new
worktree has no `.godot/` cache, so run `godot --headless --path . --import` in it before anything
else. If a safe branch or worktree can't be made, stop and report. Never force-push or reuse an
unrelated branch. If the branch already exists, inspect it before deciding whether to resume it.

## 4. Re-establish Context

On the ticket branch, read:

- `CLAUDE.md`, especially the architecture rules and the commands;
- the ticket's milestone in `docs/PLAN.md` (checkboxes, Decisions, Status, playtest notes);
- `docs/IDEA.md` for design-adjacent work;
- the scripts, scenes and tests the ticket cites, and the header comments of any file you will
  change (`scripts/systems/item.gd` and `scripts/player/player.gd` explain their networking).

Turn every acceptance criterion into an implementation and verification checklist. Keep other
tickets out of scope unless the user explicitly authorizes them too.

## 5. Implement the Approved Scope

Make the smallest coherent change that meets every acceptance criterion and every rule in
`CLAUDE.md`. Include the work the ticket inherently needs: scripts, scenes, item registration
(`ITEM_SCENES` and `ItemSpawner`), bot sequences, tests and docs.

- The host stays authoritative. State players act on goes out as reliable RPCs, and a peer that
  connects later gets the current state.
- The interior never moves. Items extend `Item`; ship systems join `ship_systems`.
- Extend or add a headless test in `tools/` for meaningful behavior: what the host does, what a
  client and a late joiner see, and the same under `--latency=120`. A new test gets a
  `tools/<name>_test.sh` entry in `CLAUDE.md`, and a `suite` line in `tools/run_tests.conf` and its
  name in the rows of the files it covers.
- Edit `.tscn` files with care: keep the diff small and check it with
  `godot --headless --path . --import` (scene parse errors show there).
- Update `docs/PLAN.md` when a checkbox is done or its Status, Decisions or playtest notes change.
  Update `CLAUDE.md` when commands, flags, controls, layout or architecture rules change. Update
  `docs/IDEA.md` only when the ticket records an owner decision that changes design intent.
- Do not fold opportunistic refactors, engine or addon upgrades, or neighboring tickets into the
  branch.

Visible or felt changes (HUD, the bridge console, movement feel, scene layout) can't be fully
judged headless. Say in the PR exactly what a manual `tools/run_two.sh` check or the next playtest
should look at. If you capture screenshots (for example from a windowed run), publish them as
described in step 8; never commit them to the ticket branch.

## 6. Verify Before Committing

Run focused tests while developing (`tools/run_tests.sh travel rooms`), then the gate:

```sh
godot --headless --path . --import    # no script or scene errors in the output
tools/run_tests.sh --list             # what will run, and for which file
tools/run_tests.sh                    # the suites this branch can affect, several at once
```

`tools/run_tests.sh` compares the branch with `origin/main`, uncommitted and untracked files
included, and runs each suite with and without `--latency=120` where it takes it. Also run any suite
the ticket names that it didn't pick (`tools/run_tests.sh NAME...`), and `--all` when the ticket asks
for it. If a changed file affects a suite the list leaves out, add it to `tools/run_tests.conf`, and
a new suite gets a `suite` line there. It takes about five minutes when a change affects
everything, so run it in the background. It takes free ports by itself, also with another worktree
testing at the same time. A suite run by hand then needs its own: `PORT=$((30000 + <n>))`, after
checking that `lsof -nP -iUDP:$PORT` prints nothing.

It runs a failed suite again once, alone. Report "passed on rerun" as that, and look at the first
try's log for a cause.

Do not weaken, skip or delete tests to get a pass. Diagnose failures and tell regressions apart
from flaky or pre-existing failures (rerun on `origin/main` to check). A test that fails or was
not run is reported as such.

Before committing, read `git diff`, run `git diff --check` and `git status --short`. Confirm every
changed file belongs to the ticket and that no `.godot/` cache, logs or other local files are
included. Commit the settings Godot writes into `project.godot` only when the ticket caused them.

## 7. Commit and Push

Stage only the intended paths and review the staged diff. Commit messages use
`<Area>: <what changed>` from `CLAUDE.md` (Area is a milestone such as `M3`, or `Docs`, `Tools`,
`Fix`, `Net`, `Refactor`), normally at most 72 characters. Prefer one coherent commit; use more
only when they make review or rollback clearer. End each message with the attribution lines the
session gives.

Push with `git push -u origin <branch>`. Never force-push unless the user separately authorizes it
after the exact reason is explained.

## 8. Open and Validate the Pull Request

Read `.github/pull_request_template.md` and open a PR against `main` with
`gh pr create --base main --title "<Area>: <what changed>" --body-file <scratchpad file>`. Fill in
every section that applies:

- the summary, with `Closes #<n>` so GitHub closes the ticket only on merge;
- the milestone and the `docs/PLAN.md` checkboxes ticked, or "None";
- the changes, grouped by system, and the design decisions with where each is recorded;
- the test table `tools/run_tests.sh` printed, with rows added for suites run by hand;
- the manual checks done, or what still needs a manual look or a playtest;
- what's not covered and the follow-ups;
- the docs checklist, ticked honestly.

### Publishing screenshots

Upload screenshots as GitHub attachments with `gh pr create --attach` or `gh pr edit --attach`
(gh 2.99 or later; check that `gh pr edit --help` lists `--attach`). Keep the captures and the PR
body file together in one scratchpad folder, outside the repository, and reference each image in
a `## Screenshots` section of the body by a relative path with alt text that says what it shows:

```markdown
![The hook on the spares shelf, next to the spare cartridge](./hook-on-shelf.png)
```

Then pass every file with `--attach`, from that folder:

```sh
gh pr create --base main --title "<Area>: <what changed>" --body-file body.md \
  --attach ./hook-on-shelf.png --attach ./line-attached.png
```

`gh` uploads each file and rewrites its `./<file>.png` reference to the uploaded asset. To add
screenshots to a PR that is already open, read its body
(`gh pr view <pr> --json body --jq .body > body.md`), append the section, and run
`gh pr edit <pr> --body-file body.md --attach ...`.

To check the images, read the rendered body and fetch each `<img>` source; every one should
return `200 image/png`. A plain `curl` of a `github.com/user-attachments/...` link returns 403
without a login, so it proves nothing:

```sh
gh api repos/Seth-Ab/LooseCrew/pulls/<pr> -H "Accept: application/vnd.github.html+json" \
  --jq .body_html | grep -o '<img[^>]*src="[^"]*"' | sed 's/.*src="//;s/"$//' \
  | while read -r u; do curl -sL -o /dev/null -w '%{http_code} %{content_type}\n' "$u"; done
```

Capturing: a SceneTree script run with a window (`godot --path . --resolution 1600x900 -s <script>`)
can host a session, set the scene up, and save `root.get_texture().get_image()` as PNG. Set
`Input.mouse_mode = Input.MOUSE_MODE_VISIBLE` every frame, so the real mouse doesn't turn the
player's camera. Look at each capture before uploading it. Keep the capture script and images out
of the ticket branch, and delete them once the PR shows the images.

If the installed `gh` has no `--attach`, say so in the report and ask the user to upgrade it
(`brew upgrade gh`) rather than committing images anywhere.

Read the PR back (`gh pr view --json url,baseRefName,headRefName,body`) to check its base, head,
body and issue link. If the repository has checks (`gh pr checks`), watch them; when one fails
because of the change, fix it on the same branch, rerun the local tests, commit, push and check
again. Stop and report when a failure needs owner input. Do not merge the PR.

## 9. Report

Report the ticket URL, branch, commit hash or hashes, PR URL, the test results, check state, and
anything a reviewer or the next playtest should look at. Say whether the working tree is clean.

If this run used a separate worktree, leave it in place, since the PR isn't merged. Tell the user
`tools/prune_worktrees.sh` will remove it once the PR merges.

## Report Completion to the Coordinator

Only when the invocation carried `TICKET_PARENT=<id>`, and only after the PR is open, any
checks are green, and the working tree is clean and pushed, send the coordinator one line:

```sh
# An id like wB:p1 is a pane in the terminal version of Herdr:
herdr agent prompt <id> "ticket_<n> complete: <PR url>. Verify, then follow the Herdr delegation closing rule."
# An id like t7 is a terminal in the Herdr app:
hc send <id> "ticket_<n> complete: <PR url>. Verify, then follow the Herdr delegation closing rule."
```

Send it once, without `--wait`. Do not close your own tab, remove the worktree or delete the
branch. If tests or checks are failing, or you stopped for owner input, don't send it; report in
this tab instead.
