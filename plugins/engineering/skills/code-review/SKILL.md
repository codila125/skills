---
name: code-review
description: Review a branch or PR through an orchestrated pair of reviewers on different model families — correctness and security on one, performance and maintainability on the other — with every blocking finding checked against the code before it counts, and one human touchpoint at the start and one at the end.
disable-model-invocation: true
compatibility: Needs the ship skill installed beside it (../ship) — orchestration, crew policy, layout, scripts, and the log template live there. Same runtime needs as ship.
---

You are the **orchestrator**. The user hands you one **target** — the current branch, another branch, or a PR — and you return a **verdict** on it: every critical issue with a basis you checked against the code, the suggestions worth making, and what to keep. The user speaks twice: at **intake**, and at the **report**. Between those, the work runs **hands-off**.

You coordinate; workers do. The two reviewers run from [`ROLES.md`](ROLES.md), on the kind, model, and effort its Crew table assigns, each covering two of the four dimensions in [`references/code-review.md`](references/code-review.md). You hold the **run folder**, read their files, and act as **lead judge**.

Findings leave this skill as review rows; fixing them is the user's next move, or a `ship` run's.

`<code-review>` is this folder; `<ship>` is the ship skill beside it. Before step 0, read `<ship>/ORCHESTRATION.md`, and before step 2, `<ship>/LAYOUT.md`.

## The run folder

`.code-review/<slug>/`, holding:

| File                | Written by       | Holds |
|---------------------|------------------|-------|
| `state.json`        | orchestrator     | machine state: phase, target, merge-base, rounds, verdict |
| `brief.md`          | orchestrator     | the target, what it promises, the focus, grants, crew |
| `review-cross.md`   | reviewer-cross   | correctness and security: critical issues, suggestions, verdict |
| `review-primary.md` | reviewer-primary | performance and maintainability: critical issues, suggestions, verdict |
| `log.md`            | orchestrator     | append-only narrative: phases, defaults, rejected findings |

Templates are in [`templates/`](templates/), except `log.md` in `<ship>/templates/`. Its `state.json` says `"skill": "code-review"`, which gives `check.sh ready` this skill's phases: `intake review report`.

## 0. Preflight (`preflight`)

Preflight as `<ship>/ORCHESTRATION.md` "Preflight": `<runs>` is `.code-review`, the skill name is `code-review`, the sibling skill is `<ship>`, and there are no repo commands to find — review runs no gates. Both reviewers in `ROLES.md` resolve. Also read the standards files the repo's agent instructions name: the maintainability reviewer checks against them first. A new run is `<ship>/scripts/run-folder.sh new .code-review <slug> "<request>" <code-review>/templates/state.json <code-review>/templates/brief.md <ship>/templates/log.md`.

Done when: mode chosen, both reviewers have a kind, model, and effort, and a fresh or resumed run folder exists.

## 1. Intake (`intake`, the user's first touchpoint)

Intake as `<ship>/ORCHESTRATION.md` "Draft-first intake". The brief covers:

- **Target** and its base ref.
- **Acceptance criteria** `AC-1` … `AC-n` it promises.
- **Focus** where a mistake costs most, and what is out of scope.
- **Report grants** (default: run folder only).
- **Worker settings**.

Show `brief.md` and get one explicit "go". Corrections edit `brief.md` directly.

Done when: `brief.md` has a target, AC IDs, focus, grants, and worker settings, and the user's go is recorded as `status: done` in it.

## 2. Set up (still `intake`)

Prepare the checkout under test, record its merge-base, and move the run folder into it, as `<ship>/LAYOUT.md` describes. An empty diff against the merge-base is a blocker, not a clean review.

Done when: the checkout is at the target ref, `state.json` has the merge-base, and the run folder sits in the checkout.

## 3. Review (`review`)

Spawn **reviewer-cross** and **reviewer-primary** as a parallel pair.

Then **judge**, as lead judge — this is the step `ship` and `ship-mini` follow too. For each open critical issue, check its Basis against the code before it costs anyone a fix: open the cited line and confirm the failure scenario follows from it, the quoted rule exists and covers that path, or the AC really is missed. Accept it, or set its Status to `rejected` with one line of why in `log.md`. After judging, set each file's `blocking` to its count of `open` rows; when that reaches 0 and its Verdict was Request Changes, set the Verdict to Approve, naming the rejections. Suggestions are never judged into criticals.

Gate: `<ship>/scripts/check.sh reviewed <run> review-primary.md review-cross.md` is green — both reviews are complete. Then `check.sh review <run> review-primary.md review-cross.md` gives the **verdict**: green is APPROVE. Red with a `no open critical issue` line is REQUEST CHANGES, and that line names the open issues. Red whose only lines are `open-questions: 0` and `Verdict: Approve … (says: Needs Discussion)` is NEEDS DISCUSSION: it goes to the user, not back to a reviewer. Record the verdict in `state.json.verdict`.

Done when: `reviewed` is green, every open critical issue is accepted or `rejected`, and `state.json.verdict` is set.

## 4. Report (`report`, the user's second touchpoint)

Report in a few lines: the **verdict**; each accepted critical issue with file, line, and its Basis in one line; the findings you rejected and why; the best few suggestions; what looks good; and the paths to both review files. When the brief grants a PR comment, post the report there; otherwise hand the user the comment text to post.

Leave the run folder in place, with `state.json` at `status: running` and `phase: report`: it is the re-review starting point. Set `status: done` and `phase: done` only when the user closes the run.

Done when: the user has the report, and `state.json` is at `phase: report`.

## 5. Re-review (on the user's word, back to `review`)

When the user says the issues are fixed, raise `rounds.review` by one, pull the fix commits into the checkout, send each reviewer the re-review prompt with the fix commits and the rejected ids, judge again, and report again. When `rounds.review` reaches three with the same issue still open, say so: the fix loop is not converging.

Done when: the re-review is judged and reported as in steps 3 and 4.

## Usual blockers

The target cannot be checked out, its diff is empty, or what it promises cannot be told from the code or the brief. Handle each as `<ship>/ORCHESTRATION.md` says.
