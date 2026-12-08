# ship

Takes one request from idea to delivered software. An orchestrator agent runs a crew
of worker agents through the request. You talk to it twice: at **intake**, when you
agree on the brief, and at **handoff**, when you review what it delivered. The work in
between runs without you.

| Skill | Crew | Use it when |
|---|---|---|
| [`ship`](skills/ship/SKILL.md) | intake → research → spec + test plan → plan → build → cross and primary review → QA → acceptance → delivery | The change is real product work, and someone or something should drive the running software before you accept it. |
| [`ship-mini`](skills/ship-mini/SKILL.md) | architect → builders → two reviewers → acceptance → delivery | The change is smaller. Tests and reviews are enough proof. There is no research or QA phase. |
| [`qa`](skills/qa/SKILL.md) | intake → cross-family test plan, blind to the diff → regression gate + run against the live app → verdict | The code already exists (your branch, a PR, a teammate's feature) and you want ship's QA phase on its own: a SHIP / NO-SHIP verdict with evidence, nothing edited. |

`ship-mini` uses the scripts, references, crew policy, and orchestration recipes in
`../ship`, so the two skills ship together in this plugin. `qa` is self-contained: it
carries its own trimmed copies of the crew policy, orchestration recipes, scripts, and
templates, runs in `.qa/<slug>/`, and reads the same crew roster as ship.

## Install

```sh
/plugin install codila125-engineering --marketplace codila125/skills
```

The [root README](../../README.md#install) covers Codex, other agents, and a manual install.

## How a run works

- **Run folder.** Each run lives in `.ship/<slug>/` (`.qa/<slug>/` for `qa`) at the
  root of an isolated git worktree. The folder holds `state.json`, `brief.md`, `spec.md`,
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
  suggestion. See [`references/code-review.md`](skills/ship/references/code-review.md).
- **Delivery grants.** At intake you choose which outward actions are pre-approved:
  local branch, push, open a PR, merge, release, or deploy. Anything you didn't grant
  stops at handoff. If you don't choose, it stays on a local branch.
- **Self-contained.** The procedures for grilling, TDD, code review, bug diagnosis,
  prototyping, domain modelling, and manual-step wizards are in
  [`skills/ship/references/`](skills/ship/references/README.md). The skill doesn't
  depend on any other skill being installed. Several adapt open-source work by
  others; [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) records the sources,
  licenses, and changes.

## Requirements

- macOS, Linux, or WSL, with git and bash 3.2+ (`grep`, `awk`).
- A way to run worker agents, chosen automatically in this order:
  1. Herdr panes, when `HERDR_ENV=1`
  2. the agent's subagent tool
  3. sequential mode in a single agent
- Optional: a **crew roster** that lists the model families, tiers, and effort levels
  you have. Ship reads it from `$SHIP_CREW`, then `~/.agents/crew.local.md`, then
  `~/.config/ship/crew.local.md`. Without a roster, every worker runs on the
  orchestrator's own model family. [`CREW.md`](skills/ship/CREW.md) explains the format
  and the policy.

## Usage

Both skills set `disable-model-invocation`, so the agent never starts them by itself.
You have to call them:

| Agent | Command |
|---|---|
| Claude Code (plugin) | `/codila125-engineering:ship add rate limiting to the public API` |
| Claude Code (symlinked skill) | `/ship add rate limiting to the public API` |
| Codex | `$ship add rate limiting to the public API` |

Use `ship-mini` and `qa` the same way, for example `/qa the checkout flow on this branch`.

## Files

```
skills/ship/
  SKILL.md            orchestrator instructions, phase by phase
  ORCHESTRATION.md    crew modes, Herdr recipes, worktrees, gates, resume, abort
  CREW.md             model/tier/effort policy
  ROLES.md            role prompts for each worker
  references/         procedures the phases follow
  scripts/            check.sh (gates, ready), gate.sh, guard-git.sh, run-folder.sh
  templates/          skeletons for every run file
skills/qa/
  SKILL.md            QA orchestrator: intake, test plan, execute, report, re-test
  CREW.md             QA's slice of the model/tier/effort policy
  ORCHESTRATION.md    crew modes, Herdr recipes, gates, resume, abort for QA
  ROLES.md            qa-planner and qa-runner prompts
  scripts/            check.sh (ac, clean, report, qa, ready), gate.sh,
                      guard-git.sh, run-folder.sh (the last three are copies of
                      ship's, kept identical by CI)
  templates/          brief, test-plan, qa-report, log, state.json
skills/ship-mini/
  SKILL.md            the lighter orchestrator
  ROLES.md            its smaller role table
  templates/          spec, acceptance, handoff, state.json that differ from ship's
```
