# engineering

Takes one request from idea to delivered software. An orchestrator agent runs a crew
of worker agents through the request. You talk to it twice: at **intake**, when you
agree on the brief, and at **handoff**, when you review what it delivered. The work in
between runs without you.

| Skill | Crew | Use it when |
|---|---|---|
| [`ship`](skills/ship/SKILL.md) | intake → research → spec + test plan → plan → build → cross and primary review → QA → acceptance → delivery | The change is real product work, and someone or something should drive the running software before you accept it. |
| [`ship-mini`](skills/ship-mini/SKILL.md) | architect → builders → two reviewers → acceptance → delivery | The change is smaller. Tests and reviews are enough proof. There is no research or QA phase. |
| [`code-review`](skills/code-review/SKILL.md) | intake → correctness + security on a cross family, performance + maintainability on the primary → lead judge checks each finding → verdict | You want ship's review phase on its own for a branch or PR: an APPROVE / REQUEST CHANGES verdict where every blocking finding has a checked basis, nothing edited. |
| [`qa`](skills/qa/SKILL.md) | intake → cross-family test plan, blind to the diff → regression gate + run against the live app → verdict | The code already exists (your branch, a PR, a teammate's feature) and you want ship's QA phase on its own: a SHIP / NO-SHIP verdict with evidence, nothing edited. |

Each skill runs on its own, and each job has one owner. `ship` owns the
orchestration, crew policy, worktree layout, scripts, and procedures; the others
use them from `../ship`. `qa` owns the QA roles and templates, and `code-review`
owns the reviewers, the review procedure, and its template; `ship` and
`ship-mini` use them from `../qa` and `../code-review`. Install the four together —
the plugin does.

## Install

```sh
/plugin install codila125-engineering --marketplace codila125/skills
```

The [root README](../../README.md#install) covers Codex, other agents, and a manual install.

## How a run works

- **Run folder.** Each run lives in `.ship/<slug>/` (`.qa/<slug>/` for `qa`, `.code-review/<slug>/` for `code-review`) at the
  root of an isolated git worktree; `qa` and `code-review` on the current branch
  work in place, with the run folder at the root of your checkout. The folder holds `state.json`, `brief.md`, `spec.md`,
  `plan.md`, review and QA reports, `acceptance.md`, and `handoff.md`. `state.json` is
  the resume point. [`scripts/run-folder.sh`](skills/ship/scripts/run-folder.sh)
  creates every run the same way, and finds `running` or `aborted` runs to resume
  in the repo root and in every worktree.
- **Phase gates.** No phase starts until `check.sh ready <run> <phase>` passes: it
  re-runs every earlier gate from the run files themselves, so a skipped or stale gate
  stops the run instead of carrying on from memory.
- **Acceptance criteria.** Criteria are numbered `AC-1` to `AC-n` in the brief, and
  every later file refers to them. [`scripts/check.sh`](skills/ship/scripts/check.sh)
  fails a gate when a criterion is missing from a file, the latest review or QA round
  has unresolved blockers, an acceptance result is not PASS, or a slice changes files
  outside its scope.
- **Gate runs and the git guard.** [`scripts/gate.sh`](skills/ship/scripts/gate.sh)
  runs the repo's own checks with stdin closed and a per-command time limit, so a
  prompt or a hung test fails with its name instead of stalling the run.
  [`scripts/guard-git.sh`](skills/ship/scripts/guard-git.sh), wired as a hook, stops
  workers from pushing, merging, rebasing, amending, or discarding work.
- **Review.** Two reviewers split four dimensions: correctness and security on a
  different model family from the builder, performance and maintainability on the
  primary one. A finding blocks the merge only with a basis — a failure scenario,
  a quoted repo rule, or an acceptance criterion the code misses — and the
  orchestrator checks that basis before it becomes work. Everything else is a
  suggestion. See [`references/code-review.md`](skills/code-review/references/code-review.md).
- **Delivery grants.** At intake you choose which outward actions are pre-approved:
  local branch, push, open a PR, merge, release, or deploy. Anything you didn't grant
  stops at handoff. If you don't choose, it stays on a local branch.
- **Procedures included.** The procedures for grilling, TDD, bug diagnosis,
  prototyping, domain modelling, manual-step wizards, and the retro are in
  [`skills/ship/references/`](skills/ship/references/README.md); the review
  procedure is in [`skills/code-review/references/`](skills/code-review/references/code-review.md). Nothing outside this
  plugin needs to be installed. Several adapt open-source work by
  others; [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) records the sources,
  licenses, and changes.

## Requirements

- macOS, Linux, or WSL, with git and bash 3.2+ (`grep`, `awk`).
- A way to run worker agents, chosen automatically in this order:
  1. the agent's subagent tool
  2. sequential mode in a single agent
- Optional: a **crew roster** that lists the model families, tiers, and effort levels
  you have. Ship reads it from `$SHIP_CREW`, then `~/.agents/crew.local.md`, then
  `~/.config/ship/crew.local.md`. Without a roster, every worker runs on the
  orchestrator's own model family. [`CREW.md`](skills/ship/CREW.md) explains the format
  and the policy.

## Usage

All four skills set `disable-model-invocation`, so the agent never starts them by itself.
You have to call them:

| Agent | Command |
|---|---|
| Claude Code (plugin) | `/codila125-engineering:ship add rate limiting to the public API` |
| Claude Code (symlinked skill) | `/ship add rate limiting to the public API` |
| Codex | `$ship add rate limiting to the public API` |

Use `ship-mini`, `qa`, and `code-review` the same way, for example `/qa the checkout flow on this branch` or `/code-review PR 42`.

## Files

```
skills/ship/
  SKILL.md            orchestrator instructions, phase by phase
  ORCHESTRATION.md    shared by all four: run-folder rules, crew modes, preflight,
                      worker preamble, dispatch, gate runs, git guard, resume, abort
  CREW.md             shared model/tier/effort policy
  LAYOUT.md           integration and slice worktrees, the checkout under test, the gate directory
  ROLES.md            ship's crew table and role prompts
  references/         procedures the phases follow
  scripts/            check.sh (every gate, ready for each skill), gate.sh,
                      guard-git.sh, run-folder.sh
  templates/          skeletons for ship's run files
skills/code-review/
  SKILL.md            review orchestrator: intake, review, lead judge, report, re-review
  ROLES.md            the two reviewers: crew table and prompts (ship, ship-mini use them)
  references/         code-review.md: four dimensions, the critical bar, report shape
  templates/          brief, review, state.json
skills/qa/
  SKILL.md            QA orchestrator: intake, test plan, execute, report, re-test
  ROLES.md            qa-planner, qa-runner, re-test: crew table and prompts (ship uses them too)
  templates/          brief, test-plan, qa-report, state.json
skills/ship-mini/
  SKILL.md            the lighter orchestrator
  ROLES.md            its crew table and additions to ship's prompts
  templates/          spec, acceptance, handoff, state.json that differ from ship's
```
