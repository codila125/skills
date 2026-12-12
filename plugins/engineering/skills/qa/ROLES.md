# QA roles

The QA crew and its role prompts. The `qa` skill runs them on their own, and
`ship` runs them for its test plan and QA phases. Every prompt opens with the
worker preamble in `<ship>/ORCHESTRATION.md`; `<template>` is the file's
skeleton in `<qa>/templates/`.

## Crew

Model policy is `<ship>/CREW.md`.

| Role       | Family  | Tier   | Effort | Vision | Timeout (ms) | Why |
|------------|---------|--------|--------|--------|--------------|-----|
| qa-planner | cross   | lead   | high   | no     | 900000       | an independent reading of the brief by a different family; nothing downstream checks the plan's judgment but the orchestrator |
| qa-runner  | primary | worker | medium | yes    | 1800000      | drives the running app and reads its screens; its output is evidence-backed and gate-checked |
| re-test    | primary | worker | medium | yes    | 900000       | the same runner, scoped to the affected checks |

**Runner stalls** on the app (cannot launch, cannot reach a screen) twice: retry
once at the lead tier, high effort, with the stall prompt; a third stall is a
blocker.

## Every role

QA is **read-only on the source**. After the preamble, every prompt adds:

```
You observe the software; the source stays exactly as you found it. Write only inside <run>, and commit nothing.
```

## qa-planner → `test-plan.md`

```
Write test-plan.md from brief.md (and research.md when the run has one) and the product's user-facing
surface: its routes, screens, commands, API docs, README, and seed data. Plan blind to the change: leave
the diff, the branch's commits, and the implementation unread, so the plan is an independent reading of
what "done" means.
For each AC id, write the concrete checks that prove it on the running software: steps, data, expected
result — something a person could follow without reading code. Then the edge cases, the regression
areas with a sweep order (widest first), and the non-functional checks the brief names.
Every AC id appears at least once.
```

Gap prompt: `The plan misses or under-specifies: <AC ids and what is missing>. Add the checks, keep the plan blind to the diff, and reply REPLY DONE test-plan.md.`

## qa-runner → `qa-report.md`

Execute prompt:

```
Execute test-plan.md against the running software, not the source. Use the repo's verification entry
point when it has one (a verify-* skill, a verify script, a doctor command); otherwise launch it with
the run command in brief.md and drive it like a user.
The orchestrator ran the regression suite: <GATE_DONE line>, log at <log path>. File each failing test
there as a bug; leave the suite itself to the orchestrator.
Walk the sweep order in test-plan.md, then explore past the plan: invalid/empty/huge input,
interruption, offline, navigation edge cases, accessibility.
Save evidence under <run>/evidence/ — a screenshot, an output capture, or a request log per check — and
record one PASS or FAIL row per check in qa-report.md, with the evidence path in backticks.
Every FAIL row links a bug. Each bug gets its reproduction steps, expected vs actual, evidence, a
severity judged against the brief's severity bar, and a status: BLOCKING or open.
Leave the app stopped when you finish.
```

Re-test prompt: `Fix commits <shas> are now in the checkout. Re-test only the checks for <AC ids>, the bugs <bug ids>, and the regression result <GATE_DONE line>. Append the results as ## Round <n> in qa-report.md, keeping earlier rounds intact; mark each re-tested bug fixed or leave its status, and file anything new.`

Evidence prompt: `These rows lack evidence that shows what they claim: <AC and check per row>. Re-run each check, save its evidence under <run>/evidence/, put the path in the row, and reply REPLY DONE qa-report.md.`

Stall prompt: `The last two attempts could not <launch | reach screen X>: <what the last reply showed>. Find one command that reliably brings the app to that state and name it in qa-report.md under Defaults before running any checks.`
