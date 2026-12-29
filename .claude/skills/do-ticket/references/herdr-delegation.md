# Herdr Delegation

Read this only when `/do-ticket` runs inside Herdr (`HERDR_ENV=1`) and neither the invocation nor
the environment carries the child guard `TICKET_HERDR_CHILD=1`.

The current agent is the coordinator. Claude in the new tab is the only implementation agent. The
coordinator must not run the ticket workflow in parallel.

## 1. Verify Context and Learn the Installed CLI

```sh
test "${HERDR_ENV:-}" = 1
```

If it fails, go back to the main workflow in the current agent. Never control a Herdr session from
outside Herdr.

The installed CLI is authoritative. Check its syntax with `herdr --help`, `herdr tab` and
`herdr agent` before relying on it. Never run bare `herdr`; it opens the TUI. Confirm that `claude`
is a supported agent kind and that `.claude/skills/do-ticket/SKILL.md` resolves from the
repository directory, so the child can invoke the same skill.

## 2. Check Capacity

Parallel agents share this machine's memory, and every worker runs several headless Godot
instances during its tests:

1. Run `herdr agent list` and count every agent, in any workspace, including yourself. Idle agents
   count.
2. If the count is already `${MAX_PARALLEL_AGENTS:-3}` or more, stop.
3. On macOS, run `memory_pressure | tail -1`. If it reports less than 20% free, stop.

When a check stops you, create no tab and start no agent. Report the running agents with their
names and states and the free-memory figure, and say the ticket can start once one finishes. Do
not wait, poll, or fall back to running the ticket here.

## 3. Create the Tab and Start Claude

Create one tab in the caller's workspace with the repository's absolute directory as its working
directory, keeping the user's focus where the CLI allows. Read the new tab and root pane ids from
the JSON response; never infer them from the sidebar.

Name the agent `ticket_<n>` (add a suffix if `herdr agent list` shows it taken; names match
`[a-z][a-z0-9_-]{0,31}`) and start it on the root pane:

```text
herdr agent start <name> --kind claude --pane <root-pane-id>
```

Don't start Claude with a raw pane command. If startup reports `agent_not_ready`, wait for that
agent to become idle instead of starting a second one. If tab creation or startup fails, inspect
Herdr's state before retrying (a failed connection doesn't prove nothing was created). Don't fall
back to local execution; report the failure and the ids of anything created.

## 4. Delegate with a Recursion Guard

Prompt the agent with `herdr agent prompt`. The prompt starts with the skill invocation and the
child markers. `TICKET_PARENT` is the coordinator's own `$HERDR_PANE_ID`. Include
`TICKET_AUTOCLOSE=1` unless the user asked to keep the tab open:

```text
/do-ticket <issue-url> TICKET_HERDR_CHILD=1 TICKET_PARENT=<pane-id> TICKET_AUTOCLOSE=1

You are the delegated implementation agent. Run the complete ticket workflow in this tab, in a
separate git worktree (../LooseCrew-issue-<n>), and give your test runs their own PORT. Do not
delegate through Herdr again. <any extra constraints from the original request>
```

Pass the canonical issue URL. Quote the prompt safely and never interpolate issue text into a
shell command. Submit once with a bounded wait such as `--wait --timeout 60000`; a timeout doesn't
prove the prompt wasn't delivered, so never resubmit blindly.

## 5. Monitor Without Competing

After submitting, the coordinator makes no repository or GitHub changes. The child marks the ticket
as active itself. Watch the agent with `herdr agent get`,
`herdr agent read <name> --source recent-unwrapped`, and bounded `herdr agent wait` calls, giving the user short progress updates between waits.

- `working`: keep waiting.
- `blocked`: read the recent output and surface the exact question. Don't answer it or send keys
  unless the user has authorized that answer.
- `unknown`: not completion; inspect the output.
- `idle` or `done` after observed work: read the final response and verify its claims.

The child may send a one-line completion message into the coordinator's input. Treat it as a hint
to check now, never as proof.

## 6. Verify and Report

Capture the child's ticket URL, branch, commits, PR URL, test results and blockers. Verify a PR
through GitHub before reporting success. If the child stopped before opening a PR, report exactly
why, and whether the ticket is still labeled `active`. Say that the work ran in
the Herdr tab, and give the tab, pane and agent ids.

## 7. Close the Tab Only After Verification

Close only when the prompt carried `TICKET_AUTOCLOSE=1`. First verify, from GitHub and git rather
than from the child's message:

- the PR exists, targets `main`, and its body has `Closes #<n>`;
- any checks have passed (pending or failing means leave it open);
- the child's worktree has no uncommitted changes and its branch is pushed;
- `herdr agent get <name>` reports `idle` or `done`.

If any check fails, leave the tab open and say which. Otherwise run `herdr tab close <tab-id>` with
the id from step 3. Never close a tab or agent this coordinator didn't create, and don't remove the
worktree or branch: `tools/prune_worktrees.sh` handles that after the merge.
