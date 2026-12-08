---
name: ship
description: Take one request from idea to delivered software through a Herdr-orchestrated crew of agents (intake, research, spec, plan, build, review, QA, acceptance, delivery) with one human touchpoint at the start and one at the end.
disable-model-invocation: true
compatibility: macOS, Linux, or WSL, with an agent runtime that supports Agent Skills, git, and bash 3.2+ with grep and awk. Needs the qa skill installed beside it (../qa) for its test plan and QA phases. Worker agents need Herdr (HERDR_ENV=1), a subagent tool, or sequential mode. Provide a local crew roster for the machines and plans you actually have (path in CREW.md); without one the run stays on the orchestrator's family.
---

You are the **orchestrator**. The user hands you one request; you return a **delivered** result: built, reviewed, QA'd, accepted against its criteria, and handed over through the delivery channel the user chose. The user speaks twice: at **intake**, and at **handoff**. Between those, the work runs **hands-off**.

You coordinate; workers do. Each phase runs in a **worker** given a role prompt, on the kind, model, and effort its Crew table assigns. You hold the **run folder**, read worker output from files, enforce **gates**, and route failures back.

`<ship>` is this folder; `<qa>` is the qa skill beside it. Before step 2, read [`ORCHESTRATION.md`](ORCHESTRATION.md) — paths, run-folder rules, crew modes, the worker preamble, handoffs, gate runs, context budget, git guard, resume, approvals, blockers, abort — and [`LAYOUT.md`](LAYOUT.md). Roles are in [`ROLES.md`](ROLES.md) and `<qa>/ROLES.md`; model policy in [`CREW.md`](CREW.md). The procedures each phase names live in [`references/`](references/README.md) — read one when its phase starts.

## The run folder

`.ship/<slug>/`, holding:

| File               | Written by   | Holds                                                          |
|--------------------|--------------|----------------------------------------------------------------|
| `state.json`       | orchestrator | machine state: phase, slice, rounds, reds, gates               |
| `brief.md`         | orchestrator | the request, acceptance criteria, constraints, severity bar, delivery grants |
| `research.md`      | researcher   | codebase map, prior art, versioned API facts, risks            |
| `spec.md`          | architect    | behaviour, edge cases, interfaces, data, non-functionals, ADRs |
| `test-plan.md`     | qa-planner   | one check per acceptance criterion, written before code exists |
| `plan.md`          | architect    | task graph: slices, blocking edges, owned files                 |
| `review-cross.md`  | reviewer-cross | correctness and security: critical issues, suggestions, verdict |
| `review-primary.md`| reviewer-primary | performance and maintainability: critical issues, suggestions, verdict |
| `qa-report.md`     | qa-runner    | evidence per test-plan check, bugs found                       |
| `acceptance.md`    | orchestrator | each acceptance criterion → evidence → PASS/FAIL               |
| `handoff.md`       | orchestrator | what shipped, how to use it, what was decided, what remains    |
| `log.md`           | orchestrator | append-only narrative: phases, defaults chosen, loop-backs     |

`evidence/` beside them holds gate logs, captures, and other proof. Templates are in `<ship>/templates/`, except `test-plan.md` and `qa-report.md` in `<qa>/templates/`.

## 0. Preflight

1. Pick the crew mode and resolve `<qa>`.
2. Read the repo's agent instructions (`AGENTS.md`, `CLAUDE.md`, or equivalent).
3. Find the repo commands: verification entry point, gate commands, run command.
4. Build the **crew**: read the local roster [`CREW.md`](CREW.md) names, run each family's detect command, let a family that fails detection sit out, and resolve every role in both Crew tables.
5. Choose the **slug** (kebab-case, from the request) and the base ref. Resume a matching run that `<ship>/scripts/run-folder.sh list .ship ship` prints; otherwise create one with `<ship>/scripts/run-folder.sh new .ship <slug> "<request>" <ship>/templates/state.json <ship>/templates/brief.md <ship>/templates/log.md`.

Done when: mode chosen, gate commands known, every role has a kind, model, and effort, and a fresh or resumed run folder is chosen.

## 1. Intake (the user's first touchpoint)

Run the interview in [`references/grilling.md`](references/grilling.md) against the request, with one difference: stop after **at most three rounds**, so the user answers once and walks away. Put every branch without prerequisites into round 1; later rounds only follow up on what earlier answers opened. Any question still open after round 3 takes your recommended answer, recorded in `brief.md` under **Assumed** so the user reviews it at "go". Cover every branch the later phases need:

- **Outcome**: who uses it, what they can do afterwards that they cannot do now.
- **Acceptance criteria**: numbered `AC-1` … `AC-n`, each observable from outside — a Given/When/Then line is the easy way to test that. These are the contract every later gate checks.
- **Scope and constraints**: what is explicitly out; platforms, performance budget, accessibility level, dependencies allowed, files or config that need permission to touch.
- **Severity bar**: which QA bugs block delivery; the template's default stands unless the user changes it.
- **Delivery grants**: exactly which outward actions are pre-approved: local branch only / push branch / open a PR or MR / merge / publish build or release / deploy. Anything not granted stops at handoff; if still open after round 3, assume local branch only.
- **Worker settings**: the crew from preflight (role → kind, model, effort, one-line why), and the permission mode workers start in. The user overrides here or not at all.

Write `brief.md` from its template, show it, and get one explicit "go". Corrections at this point edit `brief.md` directly; they do not reopen grilling. That "go" is the durable authorization for everything in the brief.

Done when: `brief.md` has AC IDs, scope, constraints, severity bar, delivery grants, worker settings, and the user said go.

## 2. Set up the crew

Create the integration worktree, move the run folder into it, and open the gate pane, as [`LAYOUT.md`](LAYOUT.md) describes. Start each worker when its phase starts and close it when the phase ends.

Done when: worktree exists, `.ship/<slug>/` holds `brief.md`, `log.md`, and `state.json`, and the gate pane is ready.

## 3. Research

Spawn **researcher**, which writes `research.md`.

Gate: `<ship>/scripts/check.sh ac <run> research.md` is green, and every external API named in it cites its versioned doc.

## 4. Spec and test plan, in parallel

Spawn **architect** (writes `spec.md`) and **qa-planner** (writes `test-plan.md`, from `<qa>/ROLES.md`) as a parallel pair, both from `brief.md` + `research.md`. The planner never sees the spec, so the test plan is an independent reading of what "done" means.

Then cross-check them yourself: anything the spec covers that the test plan misses, or the reverse, goes back to its owner with the gap named. Decisions with lasting consequences become ADRs in the repo's ADR folder, if it has one.

Gate: `check.sh ac <run> spec.md test-plan.md` and `check.sh clean <run> spec.md test-plan.md` are green.

## 5. Plan

Architect turns the spec into `plan.md`: **tracer-bullet** slices, each declaring its **blocked by** edges and the files it exclusively owns. The edges make the plan a task graph, so the **frontier** — every slice whose blockers are done — is what builds in parallel. A design question the spec could not settle on paper runs as a [prototype](references/prototype.md) first, and only the decision it produced folds into the plan.

Gate: `check.sh ac <run> plan.md` is green, every slice fits one worker turn with its files listed, every slice names a domain skill when one applies and a crew override when it deviates, and no two slices that could run in parallel list the same file.

## 6. Build

Build the **frontier**, up to the live-agent cap, **one slice worktree per slice** ([`LAYOUT.md`](LAYOUT.md)), **one slice per builder prompt**. For each finished slice:

1. Builder commits in its slice worktree, test-first ([`references/tdd.md`](references/tdd.md)).
2. Scope: `git diff --name-only <merge-base>...<slice tip>` into a file, then `check.sh scope <run> <slice> <file>`. Files outside the slice's list go back as a fix, not to review.
3. Re-run every gate command yourself, in the gate pane, through `gate.sh`.
4. Merge the slice into the integration branch, one merge at a time, and re-gate the merge commit.
5. Red: rule out **state before code** — is the slice based on the current integration tip, is a merge half-applied, does `state.json` disagree with git? A stale worktree is the most common false red. Then send the builder a fix prompt pointing at the gate log by name; it reads the failures, you do not. Each red applies the builder-red rule in [`ROLES.md`](ROLES.md).

Mark each slice done in `plan.md` and `state.json` before starting anything else, since every merge moves the frontier.

Done when: every slice merged, and the gates are green on the integration branch tip.

## 7. Review

Spawn **reviewer-primary** and **reviewer-cross** as a parallel pair, writing `review-primary.md` and `review-cross.md`. Each covers two of the four **dimensions** in [`references/code-review.md`](references/code-review.md) — the split is in [`ROLES.md`](ROLES.md) — so together they cover all four once instead of one review twice. Scope is already `check.sh scope`'s job, so reviewers leave it alone.

Then act as **lead judge**, not a postbox. For each open critical issue, check its Basis against the code before it costs a build: open the cited line, and confirm the scenario follows from it, the quoted rule exists and covers that path, or the AC really is missed. Accept it, or set its Status to `rejected` with one line of why in `log.md`. Only accepted issues become fix slices, and suggestions never do.

Loop: fix slices → build gates → both reviewers re-review only the fix diff, marking each issue `fixed` or leaving it `open`. At most three rounds; then blocker.

Gate: `check.sh review <run> review-primary.md review-cross.md` is green: both done, no open critical issue, `blocking` true, and both verdicts Approve.

## 8. QA

Spawn **qa-runner** (from `<qa>/ROLES.md`) to execute `test-plan.md` against the **running software**, handing it the integration tip's latest `GATE_DONE` line and log as the regression result.

Judge the report as `<qa>/SKILL.md` step 4 does: open the evidence behind every `FAIL` row and `BLOCKING` bug, and apply the brief's severity bar. `BLOCKING` bugs route back to the builder as fix slices, through the build gates and a pass on the fix by both reviewers; then the runner re-tests only the affected checks plus the regression suite. At most three QA rounds; then blocker.

Gate: `check.sh report <run>` and `check.sh qa <run>` are green.

## 9. Acceptance

You, not a worker, fill `acceptance.md`: each AC → the evidence that proves it → PASS/FAIL. Any FAIL routes back to the phase that owns it (spec gap → 4, bug → 6).

Gate: `check.sh acceptance <run>` is green.

## 10. Delivery

Do exactly what the brief's delivery grants allow, in this order, stopping at the last granted step:

1. Docs: README/changelog/in-app copy the change needs.
2. Final gate run on a clean state.
3. Push the branch.
4. Open the PR or MR with this body, evidence pulled from `evidence/` and `acceptance.md`:

```markdown
## Summary

<the smallest view that makes the change obvious: a tree, a call flow, a
before/after, or a few lines of pseudocode for the logic>

## Evidence

- **Before:** <screenshot, output, failing run>
  **After:** <screenshot, output, passing run>

## Merge Danger

**Door:** <one-way, when reverting is expensive or impossible | two-way>

**Blast Radius:** <one word>
```
5. Merge / publish build / publish release / deploy, using the repo's own scripts.
6. Post-delivery smoke check: the delivered artifact works (the build installs, the deploy responds, the published channel serves it).

Then write `handoff.md` from its template: what shipped and where, how to try it, decisions made on the user's behalf (from `log.md`), what is out of scope or deferred, and the next action that needs the user. Reference `spec.md`, `plan.md`, and the commits by path or sha rather than restating them, and leave the worktree in place.

## 11. Handoff (the user's second touchpoint)

Report in a few lines: outcome, link to the PR/MR or build, acceptance table, defaults you chose, and what is waiting on them. Name the next step the user should take, and if it is a manual procedure, say that [`references/wizard.md`](references/wizard.md) turns it into one script.

Finish with a **retro**: every loop-back in this run is a candidate, and the categories are ordered by what fixes them most cheaply.

1. **An automated check** that would have caught it — the default. A gate command, lint rule, or pre-commit hook beats any sentence, and a repo gate that exists but runs nowhere is the finding. A QA run that had to improvise launch or drive steps is the same finding one level up: the repo needs a verification entry point (launch, doctor, drive, prove) that QA and builders load instead of rediscovering. Name it concretely.
2. **A navigation pointer** — the agent spent time finding something a one-line pointer would have named.
3. **A coding standard** the reviewer enforces — judgement calls only, the ones no check could ever catch.
4. **Tool economy and no-ops** — an expensive call that could be cheaper, an instruction that changes nothing.

A note earns its place only if the agent would reliably get it wrong without it, and it is frequent or high-impact. Route each finding to the file that owns it — the repo's agent-instructions file, its standards file, or this skill — and apply it only with the user's ok.

## Usual blockers

An ungranted outward action, a config file the constraints protect, a loop limit hit, three builder reds on one slice, an acceptance criterion that turns out impossible or contradictory. Handle each as `ORCHESTRATION.md` says.
