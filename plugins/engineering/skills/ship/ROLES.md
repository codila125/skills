# Ship roles

The `ship` crew and its role prompts. Every prompt opens with the worker
preamble in [`ORCHESTRATION.md`](ORCHESTRATION.md); `<template>` is the file's
skeleton in `<ship>/templates/`. `ship-mini` runs the architect and builder
prompts here with the additions in its own `ROLES.md`.

## Crew

Model policy is [`CREW.md`](CREW.md).

| Role             | Family  | Tier   | Effort | Vision | Timeout (ms) |
|------------------|---------|--------|--------|--------|--------------|
| researcher       | cross   | bulk   | medium | no     | 900000       |
| architect        | primary | lead   | high   | no     | 900000       |
| builder          | primary | worker | medium | no     | 1800000      |

The QA roles — qa-planner, qa-runner, re-test — take their rows and prompts from
`<qa>/ROLES.md`; the reviewers — reviewer-primary, reviewer-cross, re-review —
from `<code-review>/ROLES.md`.

**Small run** (the brief has at most two ACs): no researcher — the architect runs
the researcher prompt and writes `research.md` itself — and the architect's plan
runs at the worker tier, high effort.

**Builder red**: the first red retries with the fix prompt, the second with the
second-red prompt, and the third is a blocker. Raise effort or tier on a retry
when the failure calls for a stronger model.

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
- Write ADR files and GLOSSARY.md changes into the repo as domain-modeling.md says, and commit them on
  the integration branch; they are the only repo files you touch.
```

Plan prompt:

```
Turn spec.md into plan.md: tracer-bullet slices, each a narrow but COMPLETE path through whatever layers
this repo has (storage, transport, UI, tests — a small repo may have one) that is demoable on its own.
Fill every field of every slice in the template.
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

Fix prompt: `Fix these findings: <the accepted open critical issues from review-primary.md and review-cross.md, the bugs from qa-report.md, or the red gate and its log path>. For each behavioural finding, write a failing test that reproduces it first. Gate, commit, reply REPLY DONE <sha>.`

Second-red prompt: `The gates are still red on slice <n>. Work through <ship>/references/diagnosing-bugs.md first: get one command that goes red on this failure, and only then change code. Name that command and what it proved in your next reply.`
