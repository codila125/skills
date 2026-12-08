---
name: qa
description: QA a change or feature against the running software through a Herdr-orchestrated crew — a cross-family test plan written blind to the code, then an executor that drives the app and records evidence — with one human touchpoint at the start and one at the end.
disable-model-invocation: true
compatibility: Needs the ship skill installed beside it (../ship) — orchestration, crew policy, scripts, and the log template live there. Same runtime needs as ship. Runs on its own; ship also uses its roles and templates.
---

You are the **orchestrator**. The user hands you one **target** — a branch, a PR, or a feature in the product as it stands — and you return a **verdict** on it: every acceptance criterion checked against the **running software**, with evidence, and every bug found with its reproduction and severity. The user speaks twice: at **intake**, and at the **report**. Between those, the work runs **hands-off**.

You coordinate; workers do. Each phase runs in a **worker** given a role prompt from [`ROLES.md`](ROLES.md), on the kind, model, and effort its Crew table assigns. You hold the **run folder**, read worker output from files, enforce **gates**, and judge.

Bugs leave this skill as report rows; fixing them is the user's next move, or a `ship` run's.

`<qa>` is this folder; `<ship>` is the ship skill beside it. Before step 2, read `<ship>/ORCHESTRATION.md` and [`LAYOUT.md`](LAYOUT.md).

## The run folder

`.qa/<slug>/`, holding:

| File            | Written by   | Holds                                                         |
|-----------------|--------------|---------------------------------------------------------------|
| `state.json`    | orchestrator | machine state: phase, target, rounds, gates, verdict          |
| `brief.md`      | orchestrator | the target, acceptance criteria, environment, severity bar, grants, crew |
| `test-plan.md`  | qa-planner   | the checks per acceptance criterion, written blind to the diff |
| `qa-report.md`  | qa-runner    | one PASS/FAIL row per check, per round; bugs with evidence    |
| `log.md`        | orchestrator | append-only narrative: phases, defaults chosen, loop-backs    |

`evidence/` beside them holds captures, logs, and gate output. Templates are in [`templates/`](templates/), except `log.md` in `<ship>/templates/`. Its `state.json` says `"skill": "qa"`, which gives `check.sh ready` this skill's phases: `intake plan execute report`.

## 0. Preflight

1. Pick the crew mode and resolve `<ship>`.
2. Read the repo's agent instructions (`AGENTS.md`, `CLAUDE.md`, or equivalent).
3. Find the repo commands: verification entry point, run command, and test commands — the tests are the regression gate.
4. Build the **crew**: read the local roster `<ship>/CREW.md` names, run each family's detect command, let a family that fails detection sit out, and resolve both roles.
5. Choose the **slug** (kebab-case, from the target). Resume a matching run that `<ship>/scripts/run-folder.sh list .qa qa` prints; otherwise create one with `<ship>/scripts/run-folder.sh new .qa <slug> "<request>" <qa>/templates/state.json <qa>/templates/brief.md <ship>/templates/log.md`.

Done when: mode chosen, run and test commands known, both roles have a kind, model, and effort, and a fresh or resumed run folder exists.

## 1. Intake (the user's first touchpoint)

Draft first, ask second. Read what the target already says about itself — the PR body and linked issue (`gh pr view`), the branch's commit messages, the feature's docs — and draft the brief from it. Then send **one** batched message holding the draft and only the questions the sources left open. Anything still open after the user's reply takes your recommended answer, recorded under **Assumed**.

The brief covers every branch the later phases need:

- **Target**: what is under test — the current checkout, another branch or PR (tested in its own worktree), or a feature with no diff — plus the base ref for a change.
- **Acceptance criteria**: `AC-1` … `AC-n`, each observable from outside the code; a Given/When/Then line is the easy form. These are the contract.
- **Environment**: where the software runs (local launch, a staging URL the user names), the data and test accounts to use (from the repo's seed or fixture files), and what is out of scope.
- **Severity bar**: which bugs make the verdict NO-SHIP; the template's default stands unless the user changes it.
- **Report grants**: where the report may go beyond the run folder — nowhere / a comment on the PR. Default: nowhere.
- **Worker settings**: the crew from preflight (role → kind, model, effort, one-line why) and the permission mode workers start in.

Fill `brief.md`, show it, and get one explicit "go". Corrections edit `brief.md` directly. That "go" is the durable authorization for everything in the brief.

Done when: `brief.md` has a target, AC IDs, environment, severity bar, grants, and worker settings, and the user said go.

## 2. Set up

Prepare the checkout under test, move the run folder into it, and open the gate pane, as [`LAYOUT.md`](LAYOUT.md) describes.

Done when: the checkout under test is ready, the run folder sits in it, and the gate pane exists.

## 3. Test plan

Spawn **qa-planner**. It writes `test-plan.md` **blind** to the change's diff and its implementation.

Then judge it yourself: every AC has at least one check that runs against the running software with concrete steps, data, and an expected result; edge cases and regression areas are named. Send each gap back with the gap prompt. At most two plan rounds; then the gap is a blocker.

Gate: `<ship>/scripts/check.sh ac <run> test-plan.md` and `check.sh clean <run> test-plan.md` are green.

## 4. Execute

Run the repo's test commands yourself, in the gate pane, through `gate.sh` — this is the **regression** evidence. A red here becomes a bug row, not a stop.

Spawn **qa-runner** with the regression gate's `GATE_DONE` line and log path. It writes `qa-report.md`.

Then judge the report: open the evidence behind every `FAIL` row and every `BLOCKING` bug and confirm it shows what the row claims. A row without evidence goes back to the runner. Apply the severity bar from the brief to every bug, recording any severity you change in `log.md` with one line of why.

Gate: `check.sh ac <run> qa-report.md` and `check.sh report <run>` are green — the report is complete and its evidence exists. Then `check.sh qa <run>` gives the **verdict**: green is SHIP, red is NO-SHIP, and its `MISSING` lines are the failing checks and blocking bugs. Record it in `state.json.verdict`.

## 5. Report (the user's second touchpoint)

Report in a few lines: the **verdict**, the AC table (AC → PASS/FAIL → evidence path), each `BLOCKING` bug with its one-line reproduction, the count of `open` bugs below the bar, the defaults you chose, and the path to `qa-report.md`. Post it as a PR comment only when the brief grants it.

Close with what the run taught: if the runner had to improvise how to launch or drive the app, the repo needs a **verification entry point** (launch, doctor, drive, prove) — name it concretely as the top retro item. Apply nothing from the retro without the user's ok.

Leave the worktree and run folder in place; they are the re-test starting point.

## 6. Re-test (on the user's word)

When the user says bugs are fixed, re-enter at step 4 with a new round: pull the fix commits into the checkout under test, re-run the regression gate, and send the runner the re-test prompt for the affected AC ids. Report again as in step 5. After three QA rounds on the same AC, say so in the report: the fix loop is not converging.

## Usual blockers

The software will not launch, the environment needs a credential only the user holds, an AC cannot be observed from outside the code, a loop limit hit. Handle each as `<ship>/ORCHESTRATION.md` says.
