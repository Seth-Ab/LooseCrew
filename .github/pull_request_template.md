<!--
Title: "<Area>: <what changed>", matching the commit style.
Area is a milestone (M2, M3, V2, ...) or one of Docs, Tools, Fix, Net, Refactor.
Example: "M2: oxygen recycler failure and repair"
Delete any section that doesn't apply. Docs-only PRs need only Summary, Changes and Docs.
-->

## Summary

<!-- One to three sentences: what this PR does and why. For a ticket, keep the Closes line so the issue closes on merge; delete it otherwise. -->

Closes #

## Milestone

<!-- Which milestone in docs/PLAN.md this is for, and which checkboxes it ticks. Write "None" if it isn't milestone work. -->

- Milestone:
- Checkboxes ticked:

## Changes

<!-- The main changes, grouped by system (player, items, ship, network, UI, tools, docs). -->

-

## Design decisions

<!-- Choices made that aren't already settled in docs/IDEA.md or docs/PLAN.md, and why. Say where each one is now recorded. -->

-

## Testing

<!--
Run tools/run_tests.sh and paste the table it prints. It runs the suites this change can
affect, with and without --latency=120, and says which it left out. Add any suite the
ticket names: tools/run_tests.sh NAME... Leave "passed on rerun", "fail" and "not run" as
they are, and say what's known about the first two. A new suite needs a line in
tools/run_tests.conf. Docs-only PRs run nothing.
-->

| Test | No latency | `--latency=120` |
| --- | --- | --- |
| | | |

Manual checks done (for example `tools/run_two.sh`, two machines):

-

## Not covered / follow-ups

<!-- What's untested, known issues, and what the next playtest should look at. -->

-

## Docs

- [ ] `docs/PLAN.md` checkboxes and status notes match what works
- [ ] `docs/IDEA.md` updated if design intent changed
- [ ] `CLAUDE.md` updated if commands, flags, controls, layout or architecture rules changed
