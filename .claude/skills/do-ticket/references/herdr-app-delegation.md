# Herdr App Delegation

Read this only when `/do-ticket` runs in the Herdr desktop app (`HC_TERMINAL_ID` is set and
`HERDR_ENV` isn't) and neither the invocation nor the environment carries the child guard
`TICKET_HERDR_CHILD=1`.

The app and the terminal version of Herdr run separate servers, with separate commands and
agents. In the app, `hc` starts, reads and messages terminals, and `herdr-app` changes the window.
The `herdr` command doesn't reach them.

The roles and rules are those of [herdr-delegation.md](herdr-delegation.md): the current agent
coordinates and Claude in the new tab is the only one that implements. Follow that file, with the
commands below in place of its own.

## 1. Verify Context

```sh
test -n "${HC_TERMINAL_ID:-}" && hc get "$HC_TERMINAL_ID" && herdr-app ls
```

If it fails, go back to the main workflow in the current agent. `hc --skill` and
`herdr-app --skill` are the installed manuals, and win over this file. Never run bare `herdr-app`,
and never stop or restart the core (`hc server stop`): it runs all the user's terminals.

In Git Bash on Windows, run `export MSYS_NO_PATHCONV=1` in every call first. Without it, a message
that starts with `/` arrives as a file path.

## 2. Check Capacity

As in herdr-delegation.md, counting the agents in `hc ls` (those whose `status` names an `app`)
together with those in `herdr agent list`, if the terminal version is running too. A terminal that
only shows the terminal version isn't an agent.

## 3. Create the Tab and Start Claude

The space is the `herdr.space` label that `hc get "$HC_TERMINAL_ID"` shows. Without one, leave
`--space` out.

```sh
herdr-app do tab.new --space <space-id> --name "ticket <n> <short title>" \
  --folder <repository's absolute directory> --argv '["claude"]' --focus false
hc label <terminal> ticket=<n>
hc wait <terminal> --timeout 60
```

`tab.new` prints the ids of the `tab` and the `terminal` (such as `t9`): keep both. The label finds
the agent again with `hc ls --label ticket=<n>`; if that already lists one, don't start another.
A tab made this way isn't a child of your terminal, so it stays when yours ends.

Don't pass the prompt with `tab.new`'s `--task` or in `--argv`: on Windows, everything from the
first quote or line break on can be lost. Go on once `hc wait` reports the status `idle`. If it
reports `blocked`, read the screen (`hc read <terminal>`): Claude may be asking whether to trust the
folder, which is for the user to answer.

## 4. Delegate with a Recursion Guard

Send the same prompt as in herdr-delegation.md, with your own `$HC_TERMINAL_ID` as `TICKET_PARENT`:

```sh
hc send <terminal> "/do-ticket <issue-url> TICKET_HERDR_CHILD=1 TICKET_PARENT=$HC_TERMINAL_ID TICKET_AUTOCLOSE=1

<the rest of the prompt>"
```

It waits until the prompt is submitted and prints `started`. If that isn't `true`, look at
`hc read <terminal>` before sending again.

## 5. Monitor Without Competing

`hc get <terminal>` shows the `status`, `hc read <terminal> --lines 100` the screen and what came
before it, and `hc wait <terminal> --timeout 170` waits until the agent stops working. The states
mean the same as in herdr-delegation.md. `error` means the agent has stopped: read why. An agent
that waits for its own background tests can report `done` before it has finished.

## 6. Verify and Report

As in herdr-delegation.md, giving the space, tab and terminal ids.

## 7. Close the Tab Only After Verification

After the same checks as in herdr-delegation.md, with `hc get <terminal>` reporting `idle` or
`done`:

```sh
herdr-app do tab.close --id <tab-id> --confirmed true
```

This ends whatever runs in the tab. Never close a tab this coordinator didn't create.
