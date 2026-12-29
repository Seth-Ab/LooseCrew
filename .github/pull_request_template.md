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

<!-- Results of the headless tests. Mark each one pass, fail or not run. Run them with --latency=120 too where supported. -->

| Test | No latency | `--latency=120` |
| --- | --- | --- |
| `tools/smoke_test.sh` | | |
| `tools/movement_test.sh` | | n/a |
| `tools/mantle_test.sh` | | |
| `tools/grab_test.sh` | | |
| `tools/gaps_test.sh` | | |
| `tools/session_test.sh` | | |
| `tools/emergency_test.sh` | | |
| `tools/gravity_test.sh` | | |
| `tools/engine_test.sh` | | |
| `tools/contract_test.sh` | | |
| `tools/travel_test.sh` | | |
| `tools/payout_test.sh` | | |
| `tools/first_contract_test.sh` | | |
| `tools/rinse_test.sh` | | |
| `tools/shop_test.sh` | | |
| `tools/save_test.sh` | | |
| `tools/chart_test.sh` | | |
| `tools/upgrades_test.sh` | | |
| `tools/controls_test.sh` | | |
| `tools/look_test.sh` | | |
| `tools/settings_test.sh` | | |
| `tools/rooms_test.sh` | | n/a |
| `tools/cosmetics_test.sh` | | n/a |
| New tests (name them) | | |

Manual checks done (for example `tools/run_two.sh`, two machines):

-

## Not covered / follow-ups

<!-- What's untested, known issues, and what the next playtest should look at. -->

-

## Docs

- [ ] `docs/PLAN.md` checkboxes and status notes match what works
- [ ] `docs/IDEA.md` updated if design intent changed
- [ ] `CLAUDE.md` updated if commands, flags, controls, layout or architecture rules changed
