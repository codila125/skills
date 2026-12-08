---
name: qa
description: QA a change or feature against the running software through a Herdr-orchestrated crew — a cross-family test plan written blind to the code, then an executor that drives the app and records evidence — with one human touchpoint at the start and one at the end.
disable-model-invocation: true
compatibility: macOS, Linux, or WSL, with an agent runtime that supports Agent Skills, git, and bash 3.2+ with grep and awk. Worker agents need Herdr (HERDR_ENV=1), a subagent tool, or sequential mode. Reads the same local crew roster as ship (path in CREW.md); without one the run stays on the orchestrator's family. No other skill is required.
---

You are the **orchestrator**. The user hands you one **target** — a branch, a PR, or a feature in the product as it stands — and you return a **verdict** on it: every acceptance criterion checked against the **running software**, with evidence, and every bug found with its reproduction and severity. The user speaks twice: at **intake**, and at the **report**. Between those, the work runs **hands-off**.

You coordinate; workers do. Each phase runs in a **worker** given a role prompt from [`ROLES.md`](ROLES.md), on the kind, model, and effort [`CREW.md`](CREW.md) assigns its role. You hold the **run folder**, read worker output from files, enforce **gates**, and judge.

QA is **read-only on the source**: workers run, drive, and observe the software; nobody edits, commits, or fixes it. Bugs leave this skill as report rows, and fixing them is the user's next move (or a `ship` run's).

[`ORCHESTRATION.md`](ORCHESTRATION.md) holds the crew modes, the Herdr recipes, gate runs, the git guard, resume, approvals, and abort. Read it before step 2.

## The run folder

Every run lives in `.qa/<slug>/` at the repo root of the checkout under test (add `.qa/` to `.git/info/exclude`, never to `.gitignore`). It is the single source of truth and the resume point.

| File            | Written by   | Holds                                                         |
|-----------------|--------------|---------------------------------------------------------------|
| `state.json`    | orchestrator | machine state: phase, target, rounds, gates, verdict — the resume point |
| `brief.md`      | orchestrator | the target, acceptance criteria, environment, severity bar, grants, crew |
| `test-plan.md`  | qa-planner   | the checks per acceptance criterion, written blind to the diff |
| `qa-report.md`  | qa-runner    | one PASS/FAIL row per check, per round; bugs with evidence    |
| `log.md`        | orchestrator | append-only narrative: phases, defaults chosen, loop-backs    |

`evidence/` beside them holds captures, logs, and gate output.

**Three rules make the run machine-checkable; every file and phase obeys them:**

1. **IDs.** Acceptance criteria are `AC-1` … `AC-n` in `brief.md`. `test-plan.md` and `qa-report.md` name every one — a criterion a file misses is a gap, and `check.sh ac` finds it.
2. **Headers.** Every run file except `state.json` starts with the `status` / `blocking` / `open-questions` frontmatter of its skeleton in [`templates/`](templates/). Update `state.json` on every transition. After any context loss, rebuild from `state.json` and `brief.md` — never from memory.
3. **Phase entry.** Before starting a phase (`plan`, `execute`, `report`), run `<skill>/scripts/check.sh ready <run> <phase>`. Green means every earlier gate still holds; each `MISSING` line names what to go back for. A phase never starts on a red `ready`.

## 0. Preflight

1. Pick the crew mode: `herdr` when `test "${HERDR_ENV:-}" = 1` passes, else `subagents`, else `sequential` ([`ORCHESTRATION.md`](ORCHESTRATION.md)).
2. Read the repo's agent instructions (`AGENTS.md`, `CLAUDE.md`, or equivalent).
3. Find how to **run** and **prove** the software. Its **verification entry point** comes first: a `verify-*` skill, `scripts/verify.sh`, or a doctor/launch command that brings the app up and drives it. Then the run command and the test commands from the manifest (`package.json` scripts, `Makefile`, `pyproject.toml`, `Cargo.toml`, `go.mod`) or the docs. A command the repo lacks is recorded as `none`, never invented.
4. Build the **crew** from [`CREW.md`](CREW.md): read the local roster, run each family's detect command, and let a family that fails detection sit out. Resolve both roles' kind, model, and effort, including forced substitutions and the vision requirement.
5. Choose the **slug** (kebab-case, from the target). List resumable runs with `<skill>/scripts/run-folder.sh list .qa qa` (repo root and every worktree, `running` or `aborted`) and resume one whose request matches. Otherwise create the run with `<skill>/scripts/run-folder.sh new .qa <slug> "<request>" <skill>/templates/state.json <skill>/templates/brief.md <skill>/templates/log.md`.

Done when: mode chosen, run and test commands known, both roles have a kind, model, and effort, and a fresh or resumed run folder exists.

## 1. Intake (the user's first touchpoint)

Draft first, ask second. Read what the target already says about itself — the PR body and linked issue (`gh pr view`), the branch's commit messages, the feature's docs — and draft the brief from it. Then send **one** batched message holding the draft and only the questions the sources left open. Anything still open after the user's reply takes your recommended answer, recorded under **Assumed**.

The brief covers every branch the later phases need:

- **Target**: what is under test — the current checkout, another branch or PR (tested in its own worktree), or a feature with no diff — plus the base ref for a change.
- **Acceptance criteria**: `AC-1` … `AC-n`, each observable from outside the code; a Given/When/Then line is the easy form. These are the contract.
- **Environment**: where the software runs (local launch, a staging URL the user names), the data and test accounts to use (from the repo's seed or fixture files), and what is out of scope.
- **Severity bar**: which bugs make the verdict NO-SHIP. Default: any failed AC check, data loss, a crash, or a security hole is `BLOCKING`; the rest is `open`.
- **Report grants**: where the report may go beyond the run folder — nowhere / a comment on the PR. Default: nowhere.
- **Worker settings**: the crew from preflight (role → kind, model, effort, one-line why) and the permission mode workers start in.

Fill `brief.md`, show it, and get one explicit "go". Corrections edit `brief.md` directly. That "go" is the durable authorization for everything in the brief: record it by setting `brief.md` to `status: done`, which is what `check.sh ready` reads.

Done when: `brief.md` has a target, AC IDs, environment, severity bar, grants, and worker settings, and the user said go.

## 2. Set up

A target other than the current checkout gets its own worktree, so the user's checkout stays untouched; then move `.qa/<slug>/` into it. Create the **gate pane** — a plain shell in the checkout under test that never hosts an agent. Record `worktree`, `gate_pane`, and the target refs in `state.json` ([`ORCHESTRATION.md`](ORCHESTRATION.md) has the commands).

Done when: the checkout under test is ready, the run folder sits in it, and the gate pane exists.

## 3. Test plan

Spawn **qa-planner**. It writes `test-plan.md` from `brief.md` and the product's user-facing surface (routes, screens, commands, docs) — **blind** to the change's diff and its implementation, so the plan is an independent reading of what "done" means rather than an echo of what was built.

Then judge it yourself: every AC has at least one check that runs against the running software with concrete steps, data, and an expected result; edge cases and regression areas are named. Send each gap back with the AC id. At most two plan rounds; then the gap is a blocker.

Gate: `<skill>/scripts/check.sh ac <run> test-plan.md` and `check.sh clean <run> test-plan.md` are green.

## 4. Execute

Run the repo's test commands yourself, in the gate pane, through `<skill>/scripts/gate.sh` — this is the **regression** evidence, and a worker's "tests pass" is only a claim. A red here becomes a bug row, not a stop.

Spawn **qa-runner**. It launches the software through the verification entry point (or the run command), executes `test-plan.md` like a user, explores past the plan, saves evidence, and writes `qa-report.md`. Tell it the regression gate's result and log path so it files the bug rather than re-running the suite.

Then judge the report: open the evidence behind every `FAIL` row and every `BLOCKING` bug and confirm it shows what the row claims. A row without evidence goes back to the runner. Apply the severity bar from the brief to every bug, recording any severity you change in `log.md` with one line of why.

Gate: `check.sh ac <run> qa-report.md` and `check.sh report <run>` are green — the report is complete and its evidence exists. Then `check.sh qa <run>` gives the **verdict**: green is SHIP, red is NO-SHIP, and its `MISSING` lines are the failing checks and blocking bugs. Record it in `state.json.verdict`.

## 5. Report (the user's second touchpoint)

Report in a few lines: the **verdict**, the AC table (AC → PASS/FAIL → evidence path), each `BLOCKING` bug with its one-line reproduction, the count of `open` bugs below the bar, the defaults you chose, and the path to `qa-report.md`. Post it as a PR comment only when the brief grants it.

Close with what the run taught: if the runner had to improvise how to launch or drive the app, the repo needs a **verification entry point** (launch, doctor, drive, prove) — name it concretely as the top retro item. Apply nothing from the retro without the user's ok.

Leave the worktree and run folder in place; they are the re-test starting point.

## 6. Re-test (on the user's word)

When the user says bugs are fixed, re-enter at step 4 with a new round: pull the fix commits into the checkout under test, re-run the regression gate, and send the runner the re-test prompt for the affected AC ids. The runner appends `## Round <n>` and marks re-tested bugs `fixed` or leaves them open. Report again as in step 5. After three QA rounds on the same AC, say so in the report: the fix loop is not converging.

## Escalation

A **blocker** is anything the brief, the repo, and a reasonable default cannot answer: the software will not launch, the environment needs a credential only the user holds, an AC cannot be observed from outside the code, a loop limit hit. On a blocker: pause only the affected work, send one batched message (what is blocked, the options, your recommendation), and record the answer in `brief.md` and `state.json.blockers` so it is never asked twice. Everything short of a blocker is a **default**: pick the conventional choice, write it to `state.json.defaults` and `log.md` with one line of why, and keep going.
