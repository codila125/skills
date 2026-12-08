---
name: code-review
description: Review a branch or PR through a Herdr-orchestrated pair of reviewers on different model families — correctness and security on one, performance and maintainability on the other — with every blocking finding checked against the code before it counts, and one human touchpoint at the start and one at the end.
disable-model-invocation: true
compatibility: Needs the ship skill installed beside it (../ship) — orchestration, crew policy, layout, scripts, and the log template live there. Same runtime needs as ship. Runs on its own; ship and ship-mini also use its roles, procedure, and template.
---

You are the **orchestrator**. The user hands you one **target** — the current branch, another branch, or a PR — and you return a **verdict** on it: every critical issue with a basis you checked against the code, the suggestions worth making, and what to keep. The user speaks twice: at **intake**, and at the **report**. Between those, the work runs **hands-off**.

You coordinate; workers do. The two reviewers run from [`ROLES.md`](ROLES.md), on the kind, model, and effort its Crew table assigns, each covering two of the four dimensions in [`references/code-review.md`](references/code-review.md). You hold the **run folder**, read their files, and act as **lead judge**.

Findings leave this skill as review rows; fixing them is the user's next move, or a `ship` run's.

`<code-review>` is this folder; `<ship>` is the ship skill beside it. Before step 2, read `<ship>/ORCHESTRATION.md` and `<ship>/LAYOUT.md`.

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

## 0. Preflight

1. Pick the crew mode and resolve `<ship>`.
2. Read the repo's agent instructions (`AGENTS.md`, `CLAUDE.md`, or equivalent) and the standards files they name: the maintainability reviewer checks against them first.
3. Build the **crew**: read the local roster `<ship>/CREW.md` names, run each family's detect command, let a family that fails detection sit out, and resolve both reviewers.
4. Choose the **slug** (kebab-case, from the target). Resume a matching run that `<ship>/scripts/run-folder.sh list .code-review code-review` prints; otherwise create one with `<ship>/scripts/run-folder.sh new .code-review <slug> "<request>" <code-review>/templates/state.json <code-review>/templates/brief.md <ship>/templates/log.md`.

Done when: mode chosen, both reviewers have a kind, model, and effort, and a fresh or resumed run folder exists.

## 1. Intake (the user's first touchpoint)

Draft first, ask second. Read what the target says about itself — the PR body and linked issue (`gh pr view`), the branch's commit messages — and draft the brief: the **target** and its base ref, the **acceptance criteria** `AC-1` … `AC-n` it promises, the **focus** where a mistake costs most, what is out of scope, **report grants** (default: run folder only), and the **worker settings**. Send **one** message holding the draft and only the questions the sources left open; anything still open after the reply takes your recommended answer under **Assumed**.

Show `brief.md` and get one explicit "go". Corrections edit `brief.md` directly.

Done when: `brief.md` has a target, AC IDs, focus, grants, and worker settings, and the user said go.

## 2. Set up

Prepare the checkout under test, record its merge-base, and move the run folder into it, as `<ship>/LAYOUT.md` describes. An empty diff against the merge-base is a blocker, not a clean review.

Done when: the checkout is at the target ref, `state.json` has the merge-base, and the run folder sits in the checkout.

## 3. Review

Spawn **reviewer-cross** and **reviewer-primary** as a parallel pair.

Then **judge**, as lead judge — this is the step `ship` and `ship-mini` follow too. For each open critical issue, check its Basis against the code before it costs anyone a fix: open the cited line and confirm the failure scenario follows from it, the quoted rule exists and covers that path, or the AC really is missed. Accept it, or set its Status to `rejected` with one line of why in `log.md`. When judging leaves a file with no open critical issue, set its `blocking` to 0 and its Verdict to Approve, naming the rejections. Suggestions are never judged into criticals.

Gate: `<ship>/scripts/check.sh reviewed <run> review-primary.md review-cross.md` is green — both reviews are complete. Then `check.sh review <run> review-primary.md review-cross.md` gives the **verdict**: green is APPROVE, red is REQUEST CHANGES, and its `MISSING` lines are the open critical issues. A Needs Discussion verdict shows up as open questions; it goes to the user, not back to a reviewer. Record the verdict in `state.json.verdict`.

## 4. Report (the user's second touchpoint)

Report in a few lines: the **verdict**; each accepted critical issue with file, line, and its Basis in one line; the findings you rejected and why; the best few suggestions; what looks good; and the paths to both review files.

Leave the run folder in place; it is the re-review starting point.

## 5. Re-review (on the user's word)

When the user says the issues are fixed, pull the fix commits into the checkout, send each reviewer the re-review prompt with the fix commits and the rejected ids, judge again, and report again. After three rounds with the same issue open, say so: the fix loop is not converging.

## Usual blockers

The target cannot be checked out, its diff is empty, or what it promises cannot be told from the code or the brief. Handle each as `<ship>/ORCHESTRATION.md` says.
