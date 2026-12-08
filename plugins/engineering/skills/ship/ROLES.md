# Ship roles

The `ship` crew and its role prompts. Every prompt opens with the worker
preamble in [`ORCHESTRATION.md`](ORCHESTRATION.md); `<template>` is the file's
skeleton in `<ship>/templates/`. `ship-mini` runs the architect, builder, and
reviewer prompts here with the additions in its own `ROLES.md`.

## Crew

Model policy is [`CREW.md`](CREW.md).

| Role             | Family  | Tier   | Effort | Vision | Timeout (ms) | Why |
|------------------|---------|--------|--------|--------|--------------|-----|
| researcher       | cross   | bulk   | medium | no     | 900000       | spares the primary budget |
| architect        | primary | lead   | high   | no     | 900000       | spec and plan: judgment only review checks later |
| builder          | primary | worker | medium | no     | 1800000      | gate-checked |
| reviewer-primary | primary | worker | high   | no     | 900000       | performance and maintainability, against the repo's own rules |
| reviewer-cross   | cross   | lead   | high   | no     | 900000       | correctness and security: a different family has different blind spots than the builder |
| re-review        | as its reviewer | as its reviewer | low | no | 600000 | only the fix diff |

The QA roles — qa-planner, qa-runner, re-test — take their rows and prompts from
`<qa>/ROLES.md`.

**Small run** (the plan has 1–2 slices): the architect's plan runs at the worker
tier, high effort.

**Builder red**: the first red retries the slice at high effort; the second
retries once at the lead tier, high effort, with the second-red prompt; the third
is a blocker.

## researcher → `research.md`

```
Map everything this request touches before anyone designs it, filling research.md's sections.
Cite code as path:line. Check every external API against the docs for the exact version the repo pins,
and cite URL plus version: never state an API fact from memory. Every AC id appears, with where and how
it lands.
```

## architect → `spec.md`, then `plan.md`

Spec prompt:

```
Read research.md, then fill spec.md. These rules carry it:
- Per acceptance criterion, model every state the user can see (loading/empty/error/success) and the
  failure paths, not the happy path alone.
- Leave no open question: decide it and record the reason, as an ADR when it meets the three-condition
  test and format in <ship>/references/domain-modeling.md.
- A question you cannot settle on paper is answered with a throwaway prototype
  (<ship>/references/prototype.md), not an opinion; record only the decision it produced.
```

Plan prompt:

```
Turn spec.md into plan.md: tracer-bullet slices, each a narrow but COMPLETE path through whatever layers
this repo has (storage, transport, UI, tests — a small repo may have one) that is demoable on its own.
Fill every field of every slice in the template: the blocked-by edges and the exclusively owned files are
what make parallel building safe.
For an unfamiliar domain (a native module, a third-party SDK, a new library), the constraints must already
be in research.md under External facts. If they are not, make the spike the first slice: name it as a
slice that reads the versioned docs and writes the facts down. Never plan against a guessed API.
Put the riskiest unknown on the frontier first. Each slice must fit one 30-minute turn.
No two slices that could run in parallel may list the same file: that is what makes the frontier safe.
```

## builder → commits

Slice prompt:

```
Build slice <n> from plan.md, test-first following <ship>/references/tdd.md. Stay inside the slice and
inside its listed files.
Load the domain skills the slice names, and follow them over your own habits.
Work only in your slice worktree on branch <slug>/slice-<n>, and commit the slice there using the repo's
commit convention; never touch another worktree.
Add no new dependency without recording it under Defaults.
Run the gate commands from brief.md before replying. Reply REPLY DONE <sha> once the slice is committed.
```

Fix prompt: `Fix these findings: <the accepted open critical issues from review-primary.md and review-cross.md, or the bugs from qa-report.md>. Write a failing test that reproduces each one first. Gate, commit, reply REPLY DONE <sha>.`

Second-red prompt: `The gates are still red on slice <n>. Work through <ship>/references/diagnosing-bugs.md first: get one command that goes red on this failure, and only then change code. Name that command and what it proved in your next reply.`

## reviewer-primary and reviewer-cross → `review-primary.md` / `review-cross.md`

One prompt per reviewer. `<merge-base>` comes from `state.json`; `<file>` is the
reviewer's own file.

```
Review as <ship>/references/code-review.md describes, on this branch against its merge-base <merge-base>.
Your dimensions are <dimensions>. Cover both fully and leave the other two to the other reviewer.
Read brief.md for the focus and spec.md for what was promised; plan.md says which slice did what.
Write <file> in the template's shape: Summary, Critical issues, Suggestions, What looks good, Verdict.
A finding is critical only if it meets the critical bar in code-review.md: write its Basis (a failure
scenario, a quoted repo rule, or the spec.md line an AC misses) or move it to Suggestions. Every critical
issue carries file, line, the fix you expect, severity, dimension, Basis, and the AC id it breaks or
"none", with Round 1 and Status open. Cap at ten, ranked by severity.
Set blocking to the number of open critical issues, and the Verdict to match it.
```

| Reviewer | `<dimensions>` | Why this split |
|----------|----------------|----------------|
| reviewer-cross | Correctness (including requirements against `spec.md`) and Security | where a missed issue costs most; a different family from the builder reads it |
| reviewer-primary | Performance and Maintainability (the repo's own rules first) | needs the repo's conventions and hot paths, which the primary family's context already holds |

Re-review prompt: `Review only the fix commits <shas> against your open critical issues, on the same dimensions. Mark each one fixed or leave it open, add any new critical issue the fix introduced as Round <n+1>, and update Summary, blocking, and Verdict. The lead judged these rejected: <ids with reasons>; their Status is already rejected, so do not raise them again.`
