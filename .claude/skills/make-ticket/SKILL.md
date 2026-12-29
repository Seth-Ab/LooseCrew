---
name: make-ticket
description: Create LooseCrew GitHub issues (tickets) in the house format. Validates the request against docs/IDEA.md, docs/PLAN.md and the code, deduplicates against open and closed issues, applies existing labels, and publishes with gh. Use when asked to file, draft, or publish one or more tickets or issues. Do not use for implementing tickets; use do-ticket for that.
argument-hint: "<what the ticket is about>"
---

# Make Ticket

Turn a described problem or piece of work into a GitHub issue on `Seth-Ab/LooseCrew` that matches
the repository's other tickets. This skill owns the format, deduplication, labeling and publishing.
It never implements anything.

## Authorization

- Drafting is always allowed and read-only: show the full title, labels and body.
- `/make-ticket <description>` authorizes publishing the ticket or tickets that description clearly
  names. So does a request such as "file a ticket for X" or "create these issues". A request to
  review, audit, brainstorm or propose does not: show drafts and ask.
- If the description is vague, or would split into more than three tickets, show the drafts first
  and ask which to publish.
- Never close, edit, relabel or comment on existing issues, and never create or change repository
  labels, without separate authorization.
- Do not begin implementation. That is `do-ticket`, only when separately asked.

## 1. Gather and Validate

Read `CLAUDE.md`, the relevant milestone in `docs/PLAN.md` (its checkboxes, **Decisions**,
**Status** and playtest notes), and `docs/IDEA.md` for anything design-adjacent.

Inspect the implementation and the headless tests in `tools/` before calling anything confirmed.
Distinguish planned milestone work from a defect in behavior that is already meant to work. Do not
invent features beyond `docs/IDEA.md` and `docs/PLAN.md`; route an unresolved design choice to an
owner-decision ticket instead of deciding it. Respect the scope decisions in `CLAUDE.md` (no VR,
no browser play, mouse and keyboard, up to 6 players, tuned for 2–3).

For a bug, try to reproduce it: run the relevant headless test, or describe the exact steps
(`tools/run_two.sh`, the keys pressed, what was seen). A reproduction from an owner playtest is
stated as such.

## 2. Deduplicate

Before drafting each ticket:

```sh
gh issue list --state all --limit 200 --json number,title,state,labels
gh issue list --state all --search "<keywords>" --json number,title,state
```

Check open and closed issues, and read close matches with `gh issue view <n>`.

- Open duplicate: do not file; report the existing number.
- Closed and done: do not file, unless the problem demonstrably regressed or was only partly
  fixed. Then file a follow-up that links the closed issue.
- Related but distinct: file, and cross-reference it under Dependencies (`#N`).
- Also check that `docs/PLAN.md` does not already record the work as done.

## 3. Title

Imperative, specific, sentence case, no trailing period, no `<Area>:` prefix (the PR gets that).
Phases of a series use `<Series> Phase N: <topic>`. Examples: `Show the fuel left on the bridge
console`, `Keep a caught tank from jittering against the socket under latency`, `Decide how the
customer's part changes the contract payout`.

## 4. Body

Use these headings in this order. Omit a heading only where noted.

```markdown
## Classification

<Type>. Confidence: <high|medium|low>[ that ..., medium on ...].

## Roadmap

[<Milestone>: <item or section>](https://github.com/Seth-Ab/LooseCrew/blob/main/docs/PLAN.md#L<start>-L<end>)

## Evidence and impact

- <Finding with a [link](https://github.com/Seth-Ab/LooseCrew/blob/main/<path>#L<line>)>.
- <Impact on players, the crew's co-op loop, correctness, or later milestones.>

## Scope

<What to change, concretely: scripts, scenes, tests and docs. For umbrella tickets, list the owner
decisions and the likely follow-ups.>

## Acceptance criteria

- [ ] <Observable, testable outcome.>
- [ ] <Required automated coverage: which headless test is extended or added, and what it checks.>
- [ ] <Multiplayer check: what a client and a late joiner see, with and without `--latency=120`.>
- [ ] <Manual check with `tools/run_two.sh` when the change is visible or felt.>
- [ ] <`docs/PLAN.md` and `CLAUDE.md` updated where they describe this.>

## Dependencies

<`#N` links and why, the milestone playtest gate if it applies, or "None.">

## Out of scope

<Adjacent work that must not be folded in.>
```

Rules:

- **Classification** is one of: `Bug` (add `(follow-up to #N)` when relevant), `Planned work`
  (name the milestone, for example `Planned M3 work`), `Test gap`, `Tooling`, `Documentation
  drift`, `Owner decision`. State confidence honestly; a medium or low confidence says what is
  uncertain.
- **Roadmap** links the specific `docs/PLAN.md` milestone or line range. Verify the line numbers
  against the current file with `grep -n`. Link several sections when the ticket spans them. For
  work outside any milestone (a fix, tooling), link the section it supports, or write "None
  (tooling)".
- **Evidence** cites file paths and line numbers as links to `main`, verified against the working
  tree. For bugs, include the command and the failing output where available.
- **Owner decisions** replace `Scope` with `## Decision required` (a list of the choices to make,
  with the options seen so far). Their acceptance criteria are the recorded decision and the
  matching updates to `docs/PLAN.md` (its **Decisions** list) and, if design intent changes,
  `docs/IDEA.md`.
- **Acceptance criteria** are checkboxes, each independently verifiable. Follow `CLAUDE.md`'s
  architecture rules: host-authoritative state sent as reliable RPCs, late joiners getting the
  current state on connect, items extending `Item`, ship systems in the `ship_systems` group, and
  movement features tested under simulated latency. Name the headless test that covers it.
- **Milestone gate.** `docs/PLAN.md` says a milestone doesn't start until the previous milestone's
  playtest passes. For planned work in milestone N, check that milestone N-1's **Status** records
  its playtest as passed. If it doesn't, add a Dependencies line such as "Waits on the M2 playtest
  (`docs/PLAN.md` M2 status)". Fixes, test gaps, tooling and docs are not gated.
- Keep one coherent, independently reviewable change per ticket. Split larger work, or file an
  umbrella ticket with `needs-owner-decision` that lists the likely follow-ups. Prefer tickets that
  touch few shared scenes: two tickets editing `scenes/ship/jerry_rig.tscn` at once conflict badly.

## 5. Labels

Use only labels that already exist (`gh label list`). Pick:

- **One type label**: `bug`, `enhancement`, `documentation`, `accessibility`, or `question` (for
  owner-decision tickets, together with `needs-owner-decision`).
- **One or more area labels**, every area the change touches:
  - `area:player`: movement, grip, push, thruster, hands, camera (`scripts/player/`)
  - `area:items`: items, sockets, wearables (`scripts/systems/item.gd`, sockets, `scenes/items/`)
  - `area:ship`: ship systems, life support, bridge console, ship layout (`scripts/ship/`,
    `scenes/ship/`)
  - `area:networking`: host/join, spawning, replication, latency (`scripts/network/`)
  - `area:ui`: menus, HUD, debug overlay, settings (`scripts/ui/`, `scenes/ui/`)
  - `area:voyage`: contracts, routes, economy, upgrades, crew, save/load
  - `area:voice`: proximity voice and ship comms
  - `area:tooling`: headless tests, launch scripts, repo tooling (`tools/`, `.claude/`)
  - `area:documentation`: `docs/`, `CLAUDE.md`, templates
- **`agent-ready`** only when the ticket has no unresolved owner decision, no open blocking
  dependency (including the milestone gate), and its scope and acceptance criteria are complete
  enough to implement without asking. Never combine it with `needs-owner-decision`.
- **`needs-owner-decision`** when it needs owner design input first.
- **`needs-playtest`** when acceptance depends on a human playtest result (feel, readability,
  tuning) that a headless test can't settle. It can combine with `agent-ready`: the agent builds
  it and lists what the playtest should check.
- `good first issue` only for small, self-contained, low-risk changes. Never file a
  ticket as `active`: `do-ticket` adds that when work starts. Do not use `duplicate`,
  `invalid`, `wontfix` or `help wanted` when filing.

## 6. Publish

After authorization, write the body to a file in the scratchpad (not the repository) and create the
ticket:

```sh
gh issue create --title "<title>" --body-file <body.md> --label "<label>" --label "<label>"
```

Create tickets one at a time, in dependency order, so later ones can reference earlier numbers
(fill the number in before creating, not after). If `gh` rejects a label, stop and report; do not
create labels. Never run `gh issue create` while testing or demonstrating this skill; show the
draft instead.

Report each created ticket's URL, number, title and labels, whether it is `agent-ready` (and if
not, what blocks it), plus any candidates skipped as duplicates with the number that covers them.
